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
    @Published var isEmpty = true

    var strokes: [HandwritingStroke] = []
    var inkColor = UIColor(red: 0.08, green: 0.09, blue: 0.11, alpha: 1)
    var inkWidth: CGFloat = 5.5
    weak var canvas: HandwritingCanvasView?

    func undo() {
        canvas?.removeLastStroke()
    }

    func clear() {
        canvas?.clearCanvas()
        strokes.removeAll(keepingCapacity: true)
        refreshState()
    }

    func refreshState() {
        canUndo = !strokes.isEmpty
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
        layer.strokeColor = draft.inkColor.cgColor
        layer.lineWidth = draft.inkWidth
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
            color: draft.inkColor,
            width: draft.inkWidth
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
            color: draft.inkColor,
            width: draft.inkWidth
        )
        draft.strokes.append(stroke)
        currentPoints.removeAll(keepingCapacity: true)
        currentLayer = nil
        draft.refreshState()
    }

    func removeLastStroke() {
        guard let layer = strokeLayers.popLast() else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.removeFromSuperlayer()
        CATransaction.commit()
        draft?.strokes.removeLast()
        draft?.refreshState()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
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
    case blue
    case rose
    case sunlight

    var id: String {
        switch self {
        case .graphite: return "graphite"
        case .blue: return "blue"
        case .rose: return "rose"
        case .sunlight: return "sunlight"
        }
    }

    var title: String {
        switch self {
        case .graphite:
            return Tr("石墨")
        case .blue:
            return Tr("短信蓝")
        case .rose:
            return Tr("玫瑰")
        case .sunlight:
            return Tr("暖阳")
        }
    }

    func color(dark: Bool) -> UIColor {
        switch self {
        case .graphite:
            return dark
                ? UIColor(red: 0.96, green: 0.97, blue: 0.99, alpha: 1)
                : UIColor(red: 0.08, green: 0.09, blue: 0.11, alpha: 1)
        case .blue:
            return UIColor(red: 0.04, green: 0.48, blue: 1.0, alpha: 1)
        case .rose:
            return UIColor(red: 1.0, green: 0.23, blue: 0.42, alpha: 1)
        case .sunlight:
            return UIColor(red: 1.0, green: 0.66, blue: 0.12, alpha: 1)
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

struct MessageHandwritingPadView: View {
    let dark: Bool
    let onCancel: () -> Void
    let onSend: (UIImage) -> Void

    @StateObject private var draft = HandwritingDraft()
    @State private var ink: HandwritingInk = .graphite
    @State private var penWidth: CGFloat = 5.5

    private var canvasBackground: UIColor {
        dark
            ? UIColor(red: 0.055, green: 0.060, blue: 0.071, alpha: 1)
            : UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1)
    }

    private var pageBackground: Color {
        dark ? Color(hex: 0x070709) : Color(hex: 0xF4F4F7)
    }

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                topBar

                ZStack {
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .fill(Color(uiColor: canvasBackground))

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
                            Text(Tr("用手指写字或涂鸦"))
                                .font(systemTextFont(
                                    16,
                                    .medium,
                                    relativeTo: .body
                                ))
                            Text(Tr("松手后可继续写，也可以撤回"))
                                .font(systemTextFont(
                                    12.5,
                                    .regular,
                                    relativeTo: .footnote
                                ))
                                .foregroundStyle(C.subLabel)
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
                .padding(.top, 10)
                .padding(.bottom, 14)

                toolBar
            }
            .frame(
                width: proxy.size.width,
                height: proxy.size.height
            )
        }
        .background(pageBackground.ignoresSafeArea())
        .preferredColorScheme(dark ? .dark : .light)
        .onAppear {
            draft.inkColor = ink.color(dark: dark)
            draft.inkWidth = penWidth
        }
        .statusBarHidden(true)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button(action: onCancel) {
                Text(Tr("取消"))
                    .font(systemTextFont(
                        16,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(C.label)
                    .frame(height: 44)
                    .padding(.horizontal, 4)
            }
            .buttonStyle(XDesignPressStyle())
            .accessibilityLabel(Tr("取消"))

            Spacer(minLength: 0)

            VStack(spacing: 1) {
                Text(Tr("手写"))
                    .font(systemTextFont(
                        17,
                        .semibold,
                        relativeTo: .headline
                    ))
                    .foregroundStyle(C.label)
                Text(Tr("涂鸦"))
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
                Text(Tr("发送"))
                    .font(systemTextFont(
                        15.5,
                        .semibold,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .frame(height: 36)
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
        .padding(.top, max(8, L.safeTop))
        .padding(.bottom, 2)
    }

    private var toolBar: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                ForEach(HandwritingInk.allCases) { item in
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        ink = item
                        draft.inkColor = item.color(dark: dark)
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
                    .buttonStyle(XDesignPressStyle())
                    .accessibilityLabel(item.title)
                    .accessibilityAddTraits(
                        ink == item ? .isSelected : []
                    )
                }

                Spacer(minLength: 0)

                ForEach(HandwritingPenSize.all) { item in
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        penWidth = item.width
                        draft.inkWidth = item.width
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
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(XDesignPressStyle())
                    .accessibilityLabel(item.title)
                    .accessibilityAddTraits(
                        penWidth == item.width ? .isSelected : []
                    )
                }
            }

            HStack(spacing: 12) {
                Button {
                    draft.undo()
                } label: {
                    Label(Tr("撤回一笔"), systemImage: "arrow.uturn.backward")
                        .font(systemTextFont(
                            14,
                            .medium,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.label)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(
                            RoundedRectangle(
                                cornerRadius: 14,
                                style: .continuous
                            )
                            .fill(Color.primary.opacity(0.055))
                        )
                }
                .buttonStyle(XDesignPressStyle())
                .disabled(!draft.canUndo)
                .opacity(draft.canUndo ? 1 : 0.38)

                Button {
                    draft.clear()
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Label(Tr("清空"), systemImage: "trash")
                        .font(systemTextFont(
                            14,
                            .medium,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(Color(uiColor: .systemRed))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(
                            RoundedRectangle(
                                cornerRadius: 14,
                                style: .continuous
                            )
                            .fill(Color(uiColor: .systemRed).opacity(0.09))
                        )
                }
                .buttonStyle(XDesignPressStyle())
                .disabled(draft.isEmpty)
                .opacity(draft.isEmpty ? 0.38 : 1)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, max(12, L.safeBottom + 4))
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
