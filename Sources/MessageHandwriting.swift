import SwiftUI
import UIKit

private struct HandwritingStroke {
    var points: [CGPoint]
    var color: UIColor
    var width: CGFloat
}

private enum HandwritingStrokeRenderer {
    static func path(for stroke: HandwritingStroke) -> UIBezierPath {
        let path = UIBezierPath()
        let points = stroke.points
        guard let first = points.first else { return path }
        path.move(to: first)
        guard points.count > 1 else {
            path.addLine(
                to: CGPoint(x: first.x + 0.1, y: first.y + 0.1)
            )
            return path
        }
        if points.count == 2 {
            path.addLine(to: points[1])
            return path
        }
        for index in 1..<(points.count - 1) {
            let control = points[index]
            let next = points[index + 1]
            let midpoint = CGPoint(
                x: (control.x + next.x) / 2,
                y: (control.y + next.y) / 2
            )
            path.addQuadCurve(to: midpoint, controlPoint: control)
        }
        if let last = points.last {
            path.addQuadCurve(
                to: last,
                controlPoint: points[points.count - 2]
            )
        }
        return path
    }

    static func draw(
        _ stroke: HandwritingStroke,
        in context: CGContext
    ) {
        context.saveGState()
        let path = path(for: stroke)
        context.setStrokeColor(stroke.color.cgColor)
        context.setFillColor(stroke.color.cgColor)
        context.setLineWidth(stroke.width)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.addPath(path.cgPath)
        context.strokePath()
        if stroke.points.count == 1, let first = stroke.points.first {
            context.fillEllipse(
                in: CGRect(
                    x: first.x - stroke.width / 2,
                    y: first.y - stroke.width / 2,
                    width: stroke.width,
                    height: stroke.width
                )
            )
        }
        context.restoreGState()
    }
}

private final class HandwritingDraft: ObservableObject {
    @Published var canUndo = false
    @Published var canRedo = false
    @Published var isEmpty = true

    var strokes: [HandwritingStroke] = []
    private var redoStack: [HandwritingStroke] = []
    var strokeColor = UIColor(red: 0.08, green: 0.09, blue: 0.11, alpha: 1)
    var strokeWidth: CGFloat = 5.5
    weak var canvas: HandwritingCanvasView?

    func finishStroke(_ stroke: HandwritingStroke) {
        strokes.append(stroke)
        redoStack.removeAll(keepingCapacity: true)
        refreshState()
    }

    func undo() {
        guard let last = strokes.popLast() else { return }
        redoStack.append(last)
        canvas?.reloadStrokes(strokes)
        refreshState()
    }

    func redo() {
        guard let restored = redoStack.popLast() else { return }
        strokes.append(restored)
        canvas?.reloadStrokes(strokes)
        refreshState()
    }

    func clear() {
        guard !strokes.isEmpty else { return }
        canvas?.clearCanvas()
        redoStack = Array(strokes.reversed())
        strokes.removeAll(keepingCapacity: true)
        refreshState()
    }

    func refreshState() {
        canUndo = !strokes.isEmpty
        canRedo = !redoStack.isEmpty
        isEmpty = strokes.isEmpty
    }

    func render(on background: UIColor) -> UIImage? {
        guard let canvas else { return nil }
        return canvas.renderImage(
            strokes: strokes,
            background: background
        )
    }
}

private struct HandwritingCanvasRepresentable: UIViewRepresentable {
    @ObservedObject var draft: HandwritingDraft

    func makeUIView(context: Context) -> HandwritingCanvasView {
        let view = HandwritingCanvasView(frame: .zero)
        view.backgroundColor = .clear
        view.draft = draft
        draft.canvas = view
        return view
    }

    func updateUIView(
        _ uiView: HandwritingCanvasView,
        context: Context
    ) {
        if uiView.draft !== draft {
            uiView.draft = draft
            draft.canvas = uiView
        }
    }
}

private final class HandwritingCanvasView: UIView {
    weak var draft: HandwritingDraft?
    private var strokeLayers: [CAShapeLayer] = []
    private var currentPoints: [CGPoint] = []
    private var currentLayer: CAShapeLayer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        backgroundColor = .clear
        clipsToBounds = true
        isMultipleTouchEnabled = false
        contentMode = .redraw
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        strokeLayers.forEach { $0.frame = bounds }
        currentLayer?.frame = bounds
        CATransaction.commit()
    }

    override func touchesBegan(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        guard let touch = touches.first, let draft else { return }
        currentPoints = [touch.location(in: self)]
        let layer = CAShapeLayer()
        layer.frame = bounds
        layer.fillColor = UIColor.clear.cgColor
        layer.strokeColor = draft.strokeColor.cgColor
        layer.lineWidth = draft.strokeWidth
        layer.lineCap = .round
        layer.lineJoin = .round
        self.layer.addSublayer(layer)
        currentLayer = layer
        strokeLayers.append(layer)
        updateCurrentPath()
        UISelectionFeedbackGenerator().selectionChanged()
    }

    override func touchesMoved(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        guard let touch = touches.first else { return }
        let samples = event?.coalescedTouches(for: touch) ?? [touch]
        for sample in samples {
            let point = sample.location(in: self)
            guard let last = currentPoints.last,
                  hypot(point.x - last.x, point.y - last.y) > 0.35
            else { continue }
            currentPoints.append(point)
        }
        updateCurrentPath()
    }

    override func touchesEnded(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        finishCurrentStroke()
    }

    override func touchesCancelled(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        finishCurrentStroke()
    }

    private func updateCurrentPath() {
        guard let layer = currentLayer, let draft else { return }
        let stroke = HandwritingStroke(
            points: currentPoints,
            color: draft.strokeColor,
            width: draft.strokeWidth
        )
        layer.path = HandwritingStrokeRenderer.path(for: stroke).cgPath
    }

    private func finishCurrentStroke() {
        guard let draft, !currentPoints.isEmpty else {
            currentPoints.removeAll(keepingCapacity: true)
            currentLayer = nil
            return
        }
        let stroke = HandwritingStroke(
            points: currentPoints,
            color: draft.strokeColor,
            width: draft.strokeWidth
        )
        draft.finishStroke(stroke)
        currentPoints.removeAll(keepingCapacity: true)
        currentLayer = nil
    }

    func reloadStrokes(_ strokes: [HandwritingStroke]) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        strokeLayers.forEach { $0.removeFromSuperlayer() }
        currentLayer?.removeFromSuperlayer()
        strokeLayers.removeAll(keepingCapacity: true)
        currentLayer = nil
        currentPoints.removeAll(keepingCapacity: true)
        for stroke in strokes {
            let layer = CAShapeLayer()
            layer.frame = bounds
            layer.fillColor = UIColor.clear.cgColor
            layer.strokeColor = stroke.color.cgColor
            layer.lineWidth = stroke.width
            layer.lineCap = .round
            layer.lineJoin = .round
            layer.path = HandwritingStrokeRenderer.path(
                for: stroke
            ).cgPath
            self.layer.addSublayer(layer)
            strokeLayers.append(layer)
        }
        CATransaction.commit()
    }

    func clearCanvas() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        strokeLayers.forEach { $0.removeFromSuperlayer() }
        currentLayer?.removeFromSuperlayer()
        strokeLayers.removeAll(keepingCapacity: true)
        currentLayer = nil
        currentPoints.removeAll(keepingCapacity: true)
        CATransaction.commit()
    }

    func renderImage(
        strokes: [HandwritingStroke],
        background: UIColor
    ) -> UIImage? {
        guard bounds.width > 1,
              bounds.height > 1,
              !strokes.isEmpty else { return nil }
        let scale = min(1080 / bounds.width, 1440 / bounds.height)
        let outputSize = CGSize(
            width: floor(bounds.width * scale),
            height: floor(bounds.height * scale)
        )
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = true
        format.scale = 1
        return UIGraphicsImageRenderer(
            size: outputSize,
            format: format
        ).image { rendererContext in
            let context = rendererContext.cgContext
            background.setFill()
            context.fill(CGRect(origin: .zero, size: outputSize))
            context.scaleBy(x: scale, y: scale)
            for stroke in strokes {
                HandwritingStrokeRenderer.draw(stroke, in: context)
            }
        }
    }
}

private enum HandwritingInk: CaseIterable, Identifiable {
    case graphite
    case slate
    case red
    case blue
    case mint
    case teal
    case indigo
    case violet
    case rose
    case coral
    case orange
    case sunlight
    case custom

    static var presets: [HandwritingInk] {
        allCases.filter { $0 != .custom }
    }

    var id: String {
        switch self {
        case .graphite: return "graphite"
        case .slate: return "slate"
        case .red: return "red"
        case .blue: return "blue"
        case .mint: return "mint"
        case .teal: return "teal"
        case .indigo: return "indigo"
        case .violet: return "violet"
        case .rose: return "rose"
        case .coral: return "coral"
        case .orange: return "orange"
        case .sunlight: return "sunlight"
        case .custom: return "custom"
        }
    }

    var title: String {
        switch self {
        case .graphite:
            return Tr("石墨")
        case .slate:
            return Tr("岩灰")
        case .red:
            return Tr("朱红")
        case .blue:
            return Tr("短信蓝")
        case .mint:
            return Tr("薄荷")
        case .teal:
            return Tr("青蓝")
        case .indigo:
            return Tr("靛蓝")
        case .violet:
            return Tr("紫罗兰")
        case .rose:
            return Tr("玫瑰")
        case .coral:
            return Tr("珊瑚")
        case .orange:
            return Tr("暖橙")
        case .sunlight:
            return Tr("暖阳")
        case .custom:
            return Tr("自选")
        }
    }

    func color(dark: Bool) -> UIColor {
        switch self {
        case .graphite:
            return dark
                ? UIColor(red: 0.96, green: 0.97, blue: 0.99, alpha: 1)
                : UIColor(red: 0.08, green: 0.09, blue: 0.11, alpha: 1)
        case .slate:
            return dark
                ? UIColor(red: 0.72, green: 0.73, blue: 0.76, alpha: 1)
                : UIColor(red: 0.38, green: 0.39, blue: 0.42, alpha: 1)
        case .red:
            return UIColor(red: 1.0, green: 0.23, blue: 0.19, alpha: 1)
        case .blue:
            return UIColor(red: 0.04, green: 0.48, blue: 1.0, alpha: 1)
        case .mint:
            return UIColor(red: 0.20, green: 0.78, blue: 0.35, alpha: 1)
        case .teal:
            return UIColor(red: 0.20, green: 0.68, blue: 0.90, alpha: 1)
        case .indigo:
            return UIColor(red: 0.35, green: 0.34, blue: 0.84, alpha: 1)
        case .violet:
            return UIColor(red: 0.69, green: 0.32, blue: 0.87, alpha: 1)
        case .rose:
            return UIColor(red: 1.0, green: 0.18, blue: 0.33, alpha: 1)
        case .coral:
            return UIColor(red: 1.0, green: 0.36, blue: 0.26, alpha: 1)
        case .orange:
            return UIColor(red: 1.0, green: 0.52, blue: 0.10, alpha: 1)
        case .sunlight:
            return UIColor(red: 0.96, green: 0.72, blue: 0.08, alpha: 1)
        case .custom:
            return .systemBlue
        }
    }
}

private enum HandwritingTool: CaseIterable, Identifiable {
    case pen
    case highlighter
    case eraser

    var id: String { title }

    var title: String {
        switch self {
        case .pen: return Tr("画笔")
        case .highlighter: return Tr("荧光笔")
        case .eraser: return Tr("橡皮")
        }
    }

    var symbol: String {
        switch self {
        case .pen: return "pencil.tip"
        case .highlighter: return "highlighter"
        case .eraser: return "eraser"
        }
    }
}

private struct HandwritingPenSize: Identifiable {
    let width: CGFloat
    let title: String

    var id: CGFloat { width }

    static let all: [HandwritingPenSize] = [
        HandwritingPenSize(width: 3.8, title: Tr("细")),
        HandwritingPenSize(width: 5.5, title: Tr("中")),
        HandwritingPenSize(width: 8.0, title: Tr("粗"))
    ]
}

enum MessageHandwritingMode: Equatable {
    case handwriting
    case doodle

    var defaultTitle: String {
        switch self {
        case .handwriting: return Tr("手写")
        case .doodle: return Tr("涂鸦")
        }
    }

    var defaultSubtitle: String {
        switch self {
        case .handwriting: return Tr("手写消息")
        case .doodle: return Tr("画笔")
        }
    }
}

struct MessageHandwritingPadView: View {
    let dark: Bool
    var mode: MessageHandwritingMode = .handwriting
    var title: String? = nil
    var subtitle: String? = nil
    var sendTitle: String = Tr("发送")
    let onCancel: () -> Void
    let onSend: (UIImage) -> Void

    @StateObject private var draft = HandwritingDraft()
    @State private var ink: HandwritingInk = .graphite
    @State private var tool: HandwritingTool = .pen
    @State private var penWidth: CGFloat = 5.5
    @State private var customColor = Color(
        red: 0.04,
        green: 0.48,
        blue: 1.0
    )

    private var selectedInkColor: UIColor {
        ink == .custom ? UIColor(customColor) : ink.color(dark: dark)
    }

    private var canvasBackground: UIColor {
        dark
            ? UIColor(red: 0.055, green: 0.060, blue: 0.071, alpha: 1)
            : UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1)
    }

    private var pageBackground: Color {
        dark ? Color(hex: 0x070709) : Color(hex: 0xF4F4F7)
    }

    private var displayTitle: String {
        title ?? mode.defaultTitle
    }

    private var displaySubtitle: String {
        subtitle ?? mode.defaultSubtitle
    }

    var body: some View {
        GeometryReader { proxy in
            let landscape = proxy.size.width > proxy.size.height
            VStack(spacing: 0) {
                topBar(compact: landscape)

                ZStack {
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .fill(Color(uiColor: canvasBackground))

                    if mode == .handwriting {
                        VStack(spacing: 0) {
                            ForEach(0..<4, id: \.self) { _ in
                                Spacer(minLength: 0)
                                Rectangle()
                                    .fill(
                                        (dark
                                         ? Color.white
                                         : Color.black)
                                            .opacity(0.055)
                                    )
                                    .frame(height: 0.6)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 28)
                        .allowsHitTesting(false)
                    }

                    HandwritingCanvasRepresentable(draft: draft)
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 30,
                                style: .continuous
                            )
                        )

                    if draft.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "scribble.variable")
                                .font(.system(size: 31, weight: .light))
                                .symbolRenderingMode(.hierarchical)
                            Text(
                                mode == .handwriting
                                    ? Tr("用手指写字")
                                    : Tr("用手指涂鸦")
                            )
                                .font(systemTextFont(
                                    16,
                                    .medium,
                                    relativeTo: .body
                                ))
                            Text(
                                mode == .handwriting
                                    ? Tr("笔迹会按原样发送")
                                    : Tr("松手后可继续画，也可以撤回")
                            )
                                .font(systemTextFont(
                                    12.5,
                                    .regular,
                                    relativeTo: .footnote
                                ))
                                .foregroundStyle(C.subLabel)
                            if mode == .doodle {
                                Text(Tr("支持荧光笔、橡皮、重做与更多颜色"))
                                    .font(systemTextFont(
                                        11.5,
                                        .regular,
                                        relativeTo: .caption1
                                    ))
                                    .foregroundStyle(
                                        C.subLabel.opacity(0.82)
                                    )
                            }
                        }
                        .foregroundStyle(C.subLabel)
                        .allowsHitTesting(false)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay {
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(
                            Color.primary.opacity(dark ? 0.10 : 0.07),
                            lineWidth: 0.7
                        )
                }
                .shadow(
                    color: Color.black.opacity(dark ? 0.32 : 0.08),
                    radius: 24,
                    y: 10
                )
                .padding(.horizontal, 16)
                .padding(.top, landscape ? 6 : 10)
                .padding(.bottom, landscape ? 8 : 14)

                if landscape {
                    compactToolBar
                } else {
                    toolBar
                }
            }
            .frame(
                width: proxy.size.width,
                height: proxy.size.height
            )
        }
        .background(pageBackground.ignoresSafeArea())
        .preferredColorScheme(dark ? .dark : .light)
        .onAppear {
            if mode == .handwriting {
                ink = .graphite
                tool = .pen
                penWidth = 5.5
            }
            applyDrawingStyle()
        }
        .statusBarHidden(true)
    }

    private func topBar(compact: Bool) -> some View {
        HStack(spacing: 12) {
            Button(action: onCancel) {
                Text(Tr("取消"))
                    .font(systemTextFont(
                        16,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(C.label)
                    .frame(height: compact ? 40 : 44)
                    .padding(.horizontal, 4)
            }
            .buttonStyle(XDesignPressStyle())
            .accessibilityLabel(Tr("取消"))

            Spacer(minLength: 0)

            VStack(spacing: 1) {
                Text(Tr(displayTitle))
                    .font(systemTextFont(
                        17,
                        .semibold,
                        relativeTo: .headline
                    ))
                    .foregroundStyle(C.label)
                Text(Tr(displaySubtitle))
                    .font(systemTextFont(
                        10.5,
                        .medium,
                        relativeTo: .caption2
                    ))
                    .tracking(0.8)
                    .foregroundStyle(C.subLabel)
            }

            Spacer(minLength: 0)

            Button(action: send) {
                Text(Tr(sendTitle))
                    .font(systemTextFont(
                        15.5,
                        .semibold,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: compact ? 34 : 36)
                    .background(
                        Capsule().fill(
                            draft.isEmpty
                                ? Color(uiColor: .systemBlue).opacity(0.34)
                                : Color(uiColor: .systemBlue)
                        )
                    )
            }
            .buttonStyle(XDesignPressStyle())
            .disabled(draft.isEmpty)
            .accessibilityLabel(Tr("发送手写"))
        }
        .padding(.horizontal, 16)
        .padding(.top, max(compact ? 4 : 8, L.safeTop))
        .padding(.bottom, compact ? 0 : 2)
    }

    @ViewBuilder
    private var toolBar: some View {
        if mode == .handwriting {
            handwritingToolBar
        } else {
            doodleToolBar
        }
    }

    private var handwritingToolBar: some View {
        VStack(spacing: 9) {
            Text(Tr("手写模式 · 笔迹原样发送"))
                .font(systemTextFont(
                    12,
                    .medium,
                    relativeTo: .footnote
                ))
                .foregroundStyle(C.subLabel)

            HStack(spacing: 8) {
                toolActionButton(
                    title: Tr("撤回"),
                    symbol: "arrow.uturn.backward",
                    enabled: draft.canUndo
                ) {
                    draft.undo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
                toolActionButton(
                    title: Tr("重做"),
                    symbol: "arrow.uturn.forward",
                    enabled: draft.canRedo
                ) {
                    draft.redo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
                toolActionButton(
                    title: Tr("清空"),
                    symbol: "trash",
                    tint: Color(uiColor: .systemRed),
                    enabled: !draft.isEmpty
                ) {
                    draft.clear()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
            }
            .padding(.horizontal, 18)
        }
        .padding(.top, 12)
        .padding(.bottom, max(12, L.safeBottom + 4))
    }

    private var doodleToolBar: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(HandwritingInk.presets) { item in
                        inkButton(item)
                    }

                    ColorPicker(
                        "",
                        selection: Binding(
                            get: { customColor },
                            set: { value in
                                customColor = value
                                ink = .custom
                                if tool == .eraser {
                                    tool = .pen
                                }
                                UISelectionFeedbackGenerator()
                                    .selectionChanged()
                                applyDrawingStyle()
                            }
                        ),
                        supportsOpacity: true
                    )
                    .labelsHidden()
                    .frame(width: 36, height: 36)
                    .overlay {
                        if ink == .custom {
                            Circle()
                                .stroke(
                                    Color(uiColor: .systemBlue),
                                    lineWidth: 2.6
                                )
                                .frame(width: 32, height: 32)
                        }
                    }
                    .accessibilityLabel(Tr("自选颜色"))
                }
                .padding(.horizontal, 18)
            }

            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    ForEach(HandwritingTool.allCases) { item in
                        Button {
                            UISelectionFeedbackGenerator()
                                .selectionChanged()
                            tool = item
                            applyDrawingStyle()
                        } label: {
                            VStack(spacing: 2) {
                                Image(systemName: item.symbol)
                                    .font(.system(
                                        size: 13,
                                        weight: .semibold
                                    ))
                                Text(item.title)
                                    .font(systemTextFont(
                                        10.5,
                                        .medium,
                                        relativeTo: .caption2
                                    ))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                            }
                            .foregroundStyle(
                                tool == item
                                    ? Color(uiColor: .systemBlue)
                                    : C.label
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(
                                tool == item
                                    ? Color(uiColor: .systemBlue)
                                        .opacity(0.12)
                                    : Color.primary.opacity(0.045),
                                in: RoundedRectangle(
                                    cornerRadius: 13,
                                    style: .continuous
                                )
                            )
                            .overlay {
                                RoundedRectangle(
                                    cornerRadius: 13,
                                    style: .continuous
                                )
                                .stroke(
                                    tool == item
                                        ? Color(uiColor: .systemBlue)
                                            .opacity(0.24)
                                        : Color.primary.opacity(0.06),
                                    lineWidth: 0.6
                                )
                            }
                        }
                        .buttonStyle(XDesignPressStyle())
                        .accessibilityLabel(item.title)
                        .accessibilityAddTraits(
                            tool == item ? .isSelected : []
                        )
                    }
                }
                .frame(maxWidth: .infinity)

                HStack(spacing: 4) {
                    ForEach(HandwritingPenSize.all) { item in
                        Button {
                            UISelectionFeedbackGenerator()
                                .selectionChanged()
                            penWidth = item.width
                            applyDrawingStyle()
                        } label: {
                            Circle()
                                .fill(
                                    penWidth == item.width
                                        ? Color(uiColor: .systemBlue)
                                        : C.subLabel
                                )
                                .frame(
                                    width: item.width + 8,
                                    height: item.width + 8
                                )
                                .frame(width: 34, height: 42)
                        }
                        .buttonStyle(XDesignPressStyle())
                        .accessibilityLabel(item.title)
                        .accessibilityAddTraits(
                            penWidth == item.width ? .isSelected : []
                        )
                    }
                }
            }
            .padding(.horizontal, 18)

            HStack(spacing: 8) {
                toolActionButton(
                    title: Tr("撤回"),
                    symbol: "arrow.uturn.backward",
                    enabled: draft.canUndo
                ) {
                    draft.undo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }

                toolActionButton(
                    title: Tr("重做"),
                    symbol: "arrow.uturn.forward",
                    enabled: draft.canRedo
                ) {
                    draft.redo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }

                toolActionButton(
                    title: Tr("清空"),
                    symbol: "trash",
                    tint: Color(uiColor: .systemRed),
                    enabled: !draft.isEmpty
                ) {
                    draft.clear()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
            }
            .padding(.horizontal, 18)
        }
        .padding(.top, 12)
        .padding(.bottom, max(12, L.safeBottom + 4))
    }

    @ViewBuilder
    private var compactToolBar: some View {
        if mode == .handwriting {
            HStack(spacing: 8) {
                Text(Tr("手写模式 · 笔迹原样发送"))
                    .font(systemTextFont(
                        12,
                        .medium,
                        relativeTo: .footnote
                    ))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .foregroundStyle(C.subLabel)

                Spacer(minLength: 8)

                compactToolActionButton(
                    title: Tr("撤回"),
                    symbol: "arrow.uturn.backward",
                    enabled: draft.canUndo
                ) {
                    draft.undo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
                compactToolActionButton(
                    title: Tr("重做"),
                    symbol: "arrow.uturn.forward",
                    enabled: draft.canRedo
                ) {
                    draft.redo()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
                compactToolActionButton(
                    title: Tr("清空"),
                    symbol: "trash",
                    tint: Color(uiColor: .systemRed),
                    enabled: !draft.isEmpty
                ) {
                    draft.clear()
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 7)
            .padding(.bottom, max(7, L.safeBottom + 2))
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(HandwritingInk.presets) { item in
                        inkButton(item)
                    }

                    customColorPicker

                    Rectangle()
                        .fill(Color.primary.opacity(0.10))
                        .frame(width: 0.5, height: 26)
                        .padding(.horizontal, 2)

                    ForEach(HandwritingTool.allCases) { item in
                        compactToolSelectionButton(item)
                    }

                    Rectangle()
                        .fill(Color.primary.opacity(0.10))
                        .frame(width: 0.5, height: 26)
                        .padding(.horizontal, 2)

                    ForEach(HandwritingPenSize.all) { item in
                        compactPenSizeButton(item)
                    }

                    Rectangle()
                        .fill(Color.primary.opacity(0.10))
                        .frame(width: 0.5, height: 26)
                        .padding(.horizontal, 2)

                    compactToolActionButton(
                        title: Tr("撤回"),
                        symbol: "arrow.uturn.backward",
                        enabled: draft.canUndo
                    ) {
                        draft.undo()
                        UIImpactFeedbackGenerator(style: .light)
                            .impactOccurred()
                    }
                    compactToolActionButton(
                        title: Tr("重做"),
                        symbol: "arrow.uturn.forward",
                        enabled: draft.canRedo
                    ) {
                        draft.redo()
                        UIImpactFeedbackGenerator(style: .light)
                            .impactOccurred()
                    }
                    compactToolActionButton(
                        title: Tr("清空"),
                        symbol: "trash",
                        tint: Color(uiColor: .systemRed),
                        enabled: !draft.isEmpty
                    ) {
                        draft.clear()
                        UIImpactFeedbackGenerator(style: .light)
                            .impactOccurred()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
            }
            .padding(.bottom, max(0, L.safeBottom - 2))
        }
    }

    private var customColorPicker: some View {
        ColorPicker(
            "",
            selection: Binding(
                get: { customColor },
                set: { value in
                    customColor = value
                    ink = .custom
                    if tool == .eraser {
                        tool = .pen
                    }
                    UISelectionFeedbackGenerator()
                        .selectionChanged()
                    applyDrawingStyle()
                }
            ),
            supportsOpacity: true
        )
        .labelsHidden()
        .frame(width: 36, height: 36)
        .overlay {
            if ink == .custom {
                Circle()
                    .stroke(
                        Color(uiColor: .systemBlue),
                        lineWidth: 2.6
                    )
                    .frame(width: 32, height: 32)
            }
        }
        .accessibilityLabel(Tr("自选颜色"))
    }

    private func compactToolSelectionButton(
        _ item: HandwritingTool
    ) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            tool = item
            applyDrawingStyle()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: item.symbol)
                    .font(.system(size: 12.5, weight: .semibold))
                Text(item.title)
                    .font(systemTextFont(
                        11.5,
                        .medium,
                        relativeTo: .caption1
                    ))
                    .lineLimit(1)
            }
            .foregroundStyle(
                tool == item
                    ? Color(uiColor: .systemBlue)
                    : C.label
            )
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background(
                tool == item
                    ? Color(uiColor: .systemBlue).opacity(0.12)
                    : Color.primary.opacity(0.045),
                in: RoundedRectangle(
                    cornerRadius: 11,
                    style: .continuous
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: 11,
                    style: .continuous
                )
                .stroke(
                    tool == item
                        ? Color(uiColor: .systemBlue).opacity(0.24)
                        : Color.primary.opacity(0.06),
                    lineWidth: 0.6
                )
            }
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(
            tool == item ? .isSelected : []
        )
    }

    private func compactPenSizeButton(
        _ item: HandwritingPenSize
    ) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            penWidth = item.width
            applyDrawingStyle()
        } label: {
            Circle()
                .fill(
                    penWidth == item.width
                        ? Color(uiColor: .systemBlue)
                        : C.subLabel
                )
                .frame(
                    width: item.width + 8,
                    height: item.width + 8
                )
                .frame(width: 34, height: 36)
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(
            penWidth == item.width ? .isSelected : []
        )
    }

    private func compactToolActionButton(
        title: String,
        symbol: String,
        tint: Color = C.label,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(systemTextFont(
                    12.5,
                    .medium,
                    relativeTo: .caption1
                ))
                .foregroundStyle(tint)
                .padding(.horizontal, 11)
                .frame(height: 36)
                .background(
                    Color.primary.opacity(0.055),
                    in: RoundedRectangle(
                        cornerRadius: 11,
                        style: .continuous
                    )
                )
        }
        .buttonStyle(XDesignPressStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.36)
    }

    private func inkButton(_ item: HandwritingInk) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            ink = item
            if tool == .eraser {
                tool = .pen
            }
            applyDrawingStyle()
        } label: {
            Circle()
                .fill(Color(uiColor: item.color(dark: dark)))
                .frame(width: 26, height: 26)
                .overlay {
                    Circle()
                        .stroke(
                            ink == item
                                ? Color(uiColor: .systemBlue)
                                : Color.primary.opacity(0.10),
                            lineWidth: ink == item ? 2.6 : 0.8
                        )
                        .padding(-3.5)
                }
                .frame(width: 36, height: 36)
        }
        .buttonStyle(XDesignPressStyle(scale: 0.92))
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(
            ink == item ? .isSelected : []
        )
    }

    private func toolActionButton(
        title: String,
        symbol: String,
        tint: Color = C.label,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(systemTextFont(
                    13.5,
                    .medium,
                    relativeTo: .subheadline
                ))
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(
                    Color.primary.opacity(0.055),
                    in: RoundedRectangle(
                        cornerRadius: 13,
                        style: .continuous
                    )
                )
        }
        .buttonStyle(XDesignPressStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.36)
    }

    private func applyDrawingStyle() {
        if mode == .handwriting {
            draft.strokeColor = HandwritingInk.graphite.color(dark: dark)
            draft.strokeWidth = 5.5
            return
        }
        switch tool {
        case .pen:
            draft.strokeColor = selectedInkColor
            draft.strokeWidth = penWidth
        case .highlighter:
            draft.strokeColor = selectedInkColor
                .withAlphaComponent(0.38)
            draft.strokeWidth = penWidth * 2.35
        case .eraser:
            draft.strokeColor = canvasBackground
            draft.strokeWidth = penWidth * 2.25
        }
    }

    private func send() {
        guard let image = draft.render(on: canvasBackground) else {
            return
        }
        UIImpactFeedbackGenerator(style: .medium)
            .impactOccurred(intensity: 0.86)
        onSend(image)
    }
}
