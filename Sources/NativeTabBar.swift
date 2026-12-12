import SwiftUI
import UIKit

private enum NativeTabBarVisual {
    static var normalInk: Color { Color.dyn(0x757D78, 0x8E8E93) }
    static var normalGlyphInk: Color { Color.dyn(0x111111, 0xF2F2F7) }
    static var selectedInk: Color { Color.dyn(0x117A58, 0x42C693) }
    static let badge = ChatNotificationVisual.ui
}

private struct SelectedChatMouths: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var open = false

    var body: some View {
        HStack(spacing: 3.2) {
            Capsule(style: .continuous)
                .fill(Color.white)
                .frame(width: 3.2, height: open ? 7 : 2.8)
            Capsule(style: .continuous)
                .fill(Color.white)
                .frame(width: 3.2, height: open ? 2.8 : 6.2)
        }
        .frame(width: 10, height: 8)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(
                .easeInOut(duration: 0.72)
                    .repeatForever(autoreverses: true)
            ) {
                open = true
            }
        }
    }
}

private struct SelectedWorldOrbitMotion: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 1.0 / 30.0,
                paused: reduceMotion || !surfaceMotionActive
            )
        ) { timeline in
            Canvas(opaque: false,
                   rendersAsynchronously: true) { context, size in
                let center = CGPoint(x: size.width / 2,
                                     y: size.height / 2)
                let radiusX = size.width * 0.49
                let radiusY = size.height * 0.17
                let tilt = CGFloat(-20 * Double.pi / 180)
                let transform = CGAffineTransform(
                    translationX: center.x,
                    y: center.y
                ).rotated(by: tilt)

                let orbit = Path(
                    ellipseIn: CGRect(
                        x: -radiusX,
                        y: -radiusY,
                        width: radiusX * 2,
                        height: radiusY * 2
                    )
                ).applying(transform)
                context.stroke(
                    orbit,
                    with: .color(
                        NativeTabBarVisual.selectedInk.opacity(0.38)
                    ),
                    style: StrokeStyle(
                        lineWidth: 0.8,
                        lineCap: .round
                    )
                )

                let seconds = timeline.date.timeIntervalSinceReferenceDate
                let phase = reduceMotion
                    ? CGFloat(2.05)
                    : CGFloat(seconds.truncatingRemainder(
                        dividingBy: 8.5
                    ) / 8.5 * Double.pi * 2)
                let local = CGPoint(
                    x: cos(phase) * radiusX,
                    y: sin(phase) * radiusY
                )
                let turned = local.applying(
                    CGAffineTransform(rotationAngle: tilt)
                )
                let ball = CGRect(
                    x: center.x + turned.x - 1.55,
                    y: center.y + turned.y - 1.55,
                    width: 3.1,
                    height: 3.1
                )
                context.fill(
                    Path(ellipseIn: ball),
                    with: .color(NativeTabBarVisual.selectedInk)
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private enum NativeTabGlyph {
    /// Xingyan's native tab language: 25-unit optical grid, one rounded
    /// 1.55pt stroke family, circular nodes and solid selected silhouettes.
    private enum Spec {
        static let designSide: CGFloat = 25
        static let stroke: CGFloat = 1.55
        static let fineStroke: CGFloat = 1.35
        static let node: CGFloat = 2.1
        static let smallNode: CGFloat = 1.7
    }

    static let selectedRingStroke = Spec.stroke

    static func image(index: Int, selected: Bool) -> UIImage? {
        guard (0...4).contains(index) else { return nil }
        let side = L.tabIcon
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = UIScreen.main.scale
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { renderer in
            let context = renderer.cgContext
            context.setAllowsAntialiasing(true)
            context.setShouldAntialias(true)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            context.saveGState()
            context.scaleBy(
                x: side / Spec.designSide,
                y: side / Spec.designSide
            )
            let ink = UIColor.black
            ink.setStroke()
            ink.setFill()
            switch index {
            case 0:
                conversation(context, selected: selected)
            case 1:
                contacts(context, selected: selected)
            case 2:
                video(context, selected: selected)
            case 3:
                world(context, selected: selected)
            default:
                profile(context, selected: selected)
            }
            context.restoreGState()
        }
        return image.withRenderingMode(
            index == 3 ? .alwaysOriginal : .alwaysTemplate
        )
    }

    private static func conversation(_ context: CGContext, selected: Bool) {
        let bubble = UIBezierPath(
            roundedRect: CGRect(x: 2.4, y: 3.5, width: 20.2, height: 15),
            cornerRadius: 4.8
        )
        let tail = UIBezierPath()
        tail.move(to: CGPoint(x: 7.1, y: 18.1))
        tail.addLine(to: CGPoint(x: 5.4, y: 21))
        tail.addLine(to: CGPoint(x: 10.2, y: 18.4))
        bubble.append(tail)
        if selected {
            bubble.fill()
        } else {
            bubble.lineWidth = Spec.stroke
            bubble.stroke()
            for x in [7.7, 12.5, 17.3] {
                UIBezierPath(
                    ovalIn: CGRect(
                        x: x - 0.85,
                        y: 10.1,
                        width: Spec.smallNode,
                        height: Spec.smallNode
                    )
                ).fill()
            }
        }
    }

    private static func contacts(_ context: CGContext, selected: Bool) {
        let frontHead = UIBezierPath(
            ovalIn: CGRect(x: 5.2, y: 4.2, width: 7.6, height: 7.6)
        )
        let backHead = UIBezierPath(
            ovalIn: CGRect(x: 13.2, y: 5.2, width: 6.4, height: 6.4)
        )
        let frontBody = UIBezierPath()
        frontBody.move(to: CGPoint(x: 2.8, y: 20.4))
        frontBody.addCurve(
            to: CGPoint(x: 15.2, y: 20.4),
            controlPoint1: CGPoint(x: 3.7, y: 13.7),
            controlPoint2: CGPoint(x: 14.2, y: 13.7)
        )
        let backBody = UIBezierPath()
        backBody.move(to: CGPoint(x: 13.8, y: 19.3))
        backBody.addCurve(
            to: CGPoint(x: 21.2, y: 18.7),
            controlPoint1: CGPoint(x: 15.2, y: 14.2),
            controlPoint2: CGPoint(x: 20.7, y: 14.4)
        )
        if selected {
            frontHead.fill()
            backHead.fill()
            frontBody.lineWidth = 4.1
            frontBody.stroke()
            backBody.lineWidth = 2.25
            backBody.stroke()
        } else {
            for path in [frontHead, backHead, frontBody, backBody] {
                path.lineWidth = Spec.stroke
                path.stroke()
            }
        }
    }

    private static func video(_ context: CGContext, selected: Bool) {
        let frame = UIBezierPath(
            roundedRect: CGRect(x: 2.5, y: 4.5, width: 20, height: 16),
            cornerRadius: 5.1
        )
        let play = UIBezierPath()
        play.move(to: CGPoint(x: 10.4, y: 9))
        play.addLine(to: CGPoint(x: 10.4, y: 16))
        play.addLine(to: CGPoint(x: 16.2, y: 12.5))
        play.close()
        if selected {
            frame.fill()
            context.setBlendMode(.clear)
            play.fill()
            context.setBlendMode(.normal)
        } else {
            frame.lineWidth = Spec.stroke
            frame.stroke()
            play.fill()
        }
    }

    private static func world(_ context: CGContext, selected: Bool) {
        let globeRect = CGRect(x: 2.35, y: 2.35, width: 20.3, height: 20.3)
        let globe = UIBezierPath(ovalIn: globeRect)

        context.saveGState()
        globe.addClip()
        drawGradient(
            context,
            colors: selected
                ? [UIColor(hex: 0x51C7FF), UIColor(hex: 0x126AB8),
                   UIColor(hex: 0x073B78)]
                : [UIColor(hex: 0x75A7C4), UIColor(hex: 0x2E6B98),
                   UIColor(hex: 0x194A72)],
            from: CGPoint(x: 4, y: 3),
            to: CGPoint(x: 21, y: 22)
        )

        let landColors = selected
            ? [UIColor(hex: 0xA8E168), UIColor(hex: 0x3A9D68),
               UIColor(hex: 0x1E704F)]
            : [UIColor(hex: 0x9DB681), UIColor(hex: 0x52785C),
               UIColor(hex: 0x365B4A)]

        let northAmerica = landPath([
            (5.2, 6.1), (6.4, 4.3), (8.2, 4.0), (10.5, 4.8),
            (10.0, 6.4), (11.2, 8.1), (9.3, 9.7), (8.4, 11.2),
            (7.0, 9.8), (5.3, 8.5)
        ])
        let southAmerica = landPath([
            (8.1, 10.8), (10.1, 11.7), (10.9, 13.7), (10.1, 16.1),
            (8.8, 19.9), (7.5, 18.1), (7.7, 15.3), (6.8, 13.1),
            (7.1, 11.6)
        ])
        let eurasia = landPath([
            (11.5, 4.2), (14.6, 4.7), (17.5, 4.1), (21.6, 6.1),
            (22.3, 8.8), (20.4, 10.5), (18.0, 9.8), (16.7, 11.1),
            (14.2, 10.5), (12.4, 8.5), (10.9, 7.3)
        ])
        let africa = landPath([
            (12.0, 10.1), (15.7, 9.7), (17.5, 11.2), (16.8, 14.2),
            (15.1, 18.1), (12.8, 17.3), (11.7, 14.4), (11.8, 12.1)
        ])
        let australia = landPath([
            (18.2, 16.1), (21.4, 16.2), (21.8, 18.0), (19.8, 19.5),
            (17.7, 18.2)
        ])

        for land in [northAmerica, southAmerica, eurasia,
                     africa, australia] {
            context.saveGState()
            land.addClip()
            drawGradient(
                context,
                colors: landColors,
                from: CGPoint(x: 5, y: 4),
                to: CGPoint(x: 22, y: 20)
            )
            land.lineWidth = 0.35
            UIColor.white.withAlphaComponent(0.18).setStroke()
            land.stroke()
            context.restoreGState()
        }

        let cloud = UIBezierPath()
        cloud.move(to: CGPoint(x: 3.8, y: 8.1))
        cloud.addCurve(
            to: CGPoint(x: 21.2, y: 10.6),
            controlPoint1: CGPoint(x: 8.0, y: 5.4),
            controlPoint2: CGPoint(x: 15.7, y: 12.6)
        )
        cloud.lineWidth = 1.25
        UIColor.white.withAlphaComponent(
            selected ? 0.24 : 0.14
        ).setStroke()
        cloud.stroke()

        let cloud2 = UIBezierPath()
        cloud2.move(to: CGPoint(x: 5.2, y: 16.3))
        cloud2.addCurve(
            to: CGPoint(x: 19.4, y: 6.6),
            controlPoint1: CGPoint(x: 9.2, y: 18.1),
            controlPoint2: CGPoint(x: 15.1, y: 7.1)
        )
        cloud2.lineWidth = 0.8
        UIColor.white.withAlphaComponent(
            selected ? 0.16 : 0.09
        ).setStroke()
        cloud2.stroke()

        if let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [
                UIColor.white.withAlphaComponent(
                    selected ? 0.34 : 0.20
                ).cgColor,
                UIColor.white.withAlphaComponent(0).cgColor
            ] as CFArray,
            locations: [0, 1]
        ) {
            context.drawRadialGradient(
                gradient,
                startCenter: CGPoint(x: 7.3, y: 6.4),
                startRadius: 0.2,
                endCenter: CGPoint(x: 7.3, y: 6.4),
                endRadius: 8.2,
                options: []
            )
        }
        context.restoreGState()

        context.saveGState()
        if selected {
            context.setShadow(
                offset: .zero,
                blur: 2.8,
                color: UIColor(hex: 0x55E5C1).withAlphaComponent(0.58).cgColor
            )
        }
        globe.lineWidth = selected ? 1.45 : 1.05
        (selected
            ? UIColor(hex: 0x6CEBC8)
            : UIColor(hex: 0xA6BBC7).withAlphaComponent(0.80)).setStroke()
        globe.stroke()
        context.restoreGState()
    }

    private static func landPath(
        _ points: [(CGFloat, CGFloat)]
    ) -> UIBezierPath {
        let path = UIBezierPath()
        guard let first = points.first else { return path }
        path.move(to: CGPoint(x: first.0, y: first.1))
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: point.0, y: point.1))
        }
        path.close()
        return path
    }

    private static func drawGradient(
        _ context: CGContext,
        colors: [UIColor],
        from start: CGPoint,
        to end: CGPoint
    ) {
        guard let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors.map(\.cgColor) as CFArray,
            locations: nil
        ) else { return }
        context.drawLinearGradient(
            gradient,
            start: start,
            end: end,
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
        )
    }

    private static func profile(_ context: CGContext, selected: Bool) {
        let orbit = UIBezierPath()
        orbit.addArc(
            withCenter: CGPoint(x: 12, y: 12),
            radius: 10.2,
            startAngle: 198 * .pi / 180,
            endAngle: 474 * .pi / 180,
            clockwise: true
        )
        orbit.lineWidth = Spec.fineStroke
        orbit.stroke()
        let head = UIBezierPath(
            ovalIn: CGRect(x: 8.4, y: 4.2, width: 8.2, height: 8.2)
        )
        let body = UIBezierPath()
        body.move(to: CGPoint(x: 3.6, y: 21.1))
        body.addCurve(
            to: CGPoint(x: 21.4, y: 21.1),
            controlPoint1: CGPoint(x: 5.1, y: 13.8),
            controlPoint2: CGPoint(x: 19.9, y: 13.8)
        )
        if selected {
            head.fill()
            body.lineWidth = 4.1
            body.stroke()
        } else {
            head.lineWidth = Spec.stroke
            head.stroke()
            body.lineWidth = Spec.stroke
            body.stroke()
        }
        UIBezierPath(
            ovalIn: CGRect(x: 20, y: 4.8, width: 2.7, height: 2.7)
        ).fill()
    }
}

private final class CompactDotTabBar: UITabBar {
    var clearsNativeBackdrop = false {
        didSet { updateNativeBackdropVisibility() }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateNativeBackdropVisibility()
    }

    private func updateNativeBackdropVisibility() {
        /* 原生 TabBar 背板负责系统玻璃，不覆盖图标内容。 */
        for child in subviews {
            let typeName = String(describing: type(of: child))
            guard typeName.contains("BarBackground") else { continue }
            child.isHidden = clearsNativeBackdrop
        }
    }
}

private struct RaisedVideoDockSurface: View {
    let selected: Bool
    let surface: Color
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: scheme == .dark
                            ? [
                                Color.white.opacity(selected ? 0.16 : 0.11),
                                surface.opacity(0.74),
                                Color.black.opacity(0.32)
                            ]
                            : [
                                Color.white.opacity(selected ? 0.80 : 0.66),
                                surface.opacity(0.72),
                                Color.black.opacity(0.10)
                            ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.24 : 0.72),
                            Color.white.opacity(0.06)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.65
                )

            Ellipse()
                .fill(Color.white.opacity(scheme == .dark ? 0.13 : 0.32))
                .frame(width: 27, height: 7)
                .blur(radius: 1.6)
                .offset(y: -11)
                .allowsHitTesting(false)

            Rectangle()
                .fill(Color.white.opacity(scheme == .dark ? 0.05 : 0.18))
                .frame(width: 7, height: 44)
                .rotationEffect(.degrees(19))
                .offset(x: 12, y: -12)
                .mask {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                }
                .allowsHitTesting(false)

            if selected {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        NativeTabBarVisual.selectedInk.opacity(0.19),
                        lineWidth: 0.7
                    )
            }
        }
        .frame(width: 44, height: 38)
        .shadow(color: .black.opacity(scheme == .dark ? 0.34 : 0.14),
                radius: 15, y: 8)
        .shadow(color: NativeTabBarVisual.selectedInk.opacity(selected ? 0.22 : 0),
                radius: 15)
    }
}

@MainActor
fileprivate final class TabAvatarLoader: ObservableObject {
    static let shared = TabAvatarLoader()

    @Published private(set) var revision = 0

    private var images: [String: UIImage] = [:]
    private var inFlight: Set<String> = []
    private var retryTasks: [String: Task<Void, Never>] = [:]

    private init() {}

    func image(for value: String) -> UIImage? {
        if let image = images[value] { return image }
        guard let cached = ImageStore.shared.get(value) else { return nil }
        images[value] = cached
        return cached
    }

    func prepare(_ value: String) {
        guard !value.isEmpty, images[value] == nil, !inFlight.contains(value) else { return }
        if let cached = ImageStore.shared.get(value) {
            images[value] = cached
            revision &+= 1
            return
        }
        guard let url = API.shared.assetURL(value) else { return }
        inFlight.insert(value)
        Task { @MainActor [weak self] in
            guard let self else { return }
            defer { self.inFlight.remove(value) }
            do {
                let data = try await API.shared.assetData(url)
                guard !Task.isCancelled, let image = UIImage(data: data) else {
                    self.scheduleRetry(value)
                    return
                }
                ImageStore.shared.put(value, image)
                ImageStore.shared.diskWrite(value, data)
                self.images[value] = image
                self.revision &+= 1
            } catch {
                self.scheduleRetry(value)
            }
        }
    }

    private func scheduleRetry(_ value: String) {
        retryTasks[value]?.cancel()
        retryTasks[value] = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 12_000_000_000)
            guard let self, !Task.isCancelled else { return }
            self.retryTasks.removeValue(forKey: value)
            self.prepare(value)
        }
    }
}

/// Fixed, ordinary bottom dock. iOS 26 always adds a Liquid Glass layer to
/// UITabBar, even when its tab-bar appearance is configured as opaque, so the
/// product dock is drawn as a regular SwiftUI control instead.
struct SolidNativeTabBar: View {
    static let standardHeight: CGFloat = 49

    @Binding var selection: Int
    @Environment(\.colorScheme) private var scheme
    @StateObject private var avatarLoader = TabAvatarLoader.shared

    let badge: Int
    let contactsDot: Bool
    let momentsDot: Bool
    let meDot: Bool
    let avatarPath: String
    let surface: Color
    var onVideoPreview: ((Bool) -> Void)? = nil

    @State private var videoPreviewHeld = false
    @State private var suppressVideoTap = false

    private var titles: [String] {
        [C.tabText0, C.tabText1, C.tabTextVideo, C.tabText2, C.tabText3]
    }

    private var hasAvatarImage: Bool {
        !avatarPath.isEmpty && avatarLoader.image(for: avatarPath) != nil
    }

    var body: some View {
        ZStack(alignment: .top) {
            NativeMediaGlassSurface(
                shape: AnyShape(Rectangle()),
                interactive: false,
                showsEdge: false,
                clear: true,
                tint: surface
            )
                .ignoresSafeArea(edges: .bottom)

            HStack(spacing: 0) {
                ForEach(titles.indices, id: \.self) { index in
                    tabButton(index)
                }
            }
            .frame(height: Self.standardHeight)
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(C.hairline.opacity(0.72))
                .frame(height: 0.5)
        }
        .onAppear { avatarLoader.prepare(avatarPath) }
        .onChange(of: avatarPath) { path in avatarLoader.prepare(path) }
    }

    @ViewBuilder
    private func tabButton(_ index: Int) -> some View {
        let selected = selection == index
        if index == 2 {
            Button {
                if suppressVideoTap {
                    suppressVideoTap = false
                    return
                }
                SystemHaptics.selection()
                selection = index
            } label: {
                VStack(spacing: 1) {
                    ZStack {
                        RaisedVideoDockSurface(selected: selected,
                                               surface: surface)
                        tabGlyph(index, selected: selected)
                    }
                    .frame(width: L.tabIcon + 16,
                           height: L.tabIcon + 2)
                    .offset(y: -7)

                    Text(titles[index])
                        .font(.system(size: L.tabLabel,
                                      weight: selected ? .semibold : .regular))
                        .foregroundStyle(selected
                                         ? NativeTabBarVisual.selectedInk
                                         : NativeTabBarVisual.normalGlyphInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                        .frame(height: max(12, L.tabLabel + 2))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onLongPressGesture(
                minimumDuration: 0.35,
                maximumDistance: 34,
                pressing: { pressing in
                    guard !pressing, videoPreviewHeld else { return }
                    videoPreviewHeld = false
                    onVideoPreview?(false)
                },
                perform: {
                    videoPreviewHeld = true
                    suppressVideoTap = true
                    SystemHaptics.selection()
                    onVideoPreview?(true)
                }
            )
            .accessibilityLabel(titles[index])
            .accessibilityAddTraits(selected ? .isSelected : [])
        } else {
            Button {
                SystemHaptics.selection()
                selection = index
            } label: {
                VStack(spacing: 2) {
                    ZStack(alignment: .topTrailing) {
                        tabGlyph(index, selected: selected)

                        badgeView(index)
                    }
                    .frame(width: L.tabIcon + 16, height: L.tabIcon + 2)

                    Text(titles[index])
                        .font(.system(size: L.tabLabel,
                                      weight: selected ? .semibold : .regular))
                        .foregroundStyle(selected
                                         ? NativeTabBarVisual.selectedInk
                                         : NativeTabBarVisual.normalGlyphInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                        .frame(height: max(12, L.tabLabel + 2))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(titles[index])
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
    }

    private func icon(_ index: Int, selected: Bool) -> UIImage {
        if index == 0 {
            let name = selected ? "message.fill" : "message"
            return UIImage(systemName: name)?
                .withRenderingMode(.alwaysTemplate)
                ?? UIImage()
        }
        if index == 4, !avatarPath.isEmpty,
           let avatar = avatarLoader.image(for: avatarPath) {
            return Self.circularAvatar(avatar, selected: selected)
        }
        return NativeTabGlyph.image(index: index, selected: selected) ?? UIImage()
    }

    private func glyphStyle(_ selected: Bool) -> AnyShapeStyle {
        if selected {
            return AnyShapeStyle(NativeTabBarVisual.selectedInk)
        }
        if scheme == .dark {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [
                        Color(hex: 0xFFFFFF),
                        Color(hex: 0xD9DDE2)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        return AnyShapeStyle(
            LinearGradient(
                colors: [
                    Color(hex: 0x080808),
                    Color(hex: 0x313131)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private func tabGlyph(_ index: Int, selected: Bool) -> some View {
        let selectedWorld = index == 3 && selected
        let usesOriginalArtwork = index == 3
            || (index == 4 && hasAvatarImage)
        return ZStack {
            Image(uiImage: icon(index, selected: selected))
                .renderingMode(usesOriginalArtwork ? .original : .template)
                .foregroundStyle(glyphStyle(selected))
                .scaleEffect(selectedWorld ? 0.78 : 1)

            if index == 0 && selected {
                SelectedChatMouths()
                    .blendMode(.destinationOut)
            }

            if selectedWorld {
                SelectedWorldOrbitMotion()
            }
        }
        .compositingGroup()
        .frame(width: L.tabIcon, height: L.tabIcon)
    }

    @ViewBuilder
    private func badgeView(_ index: Int) -> some View {
        if index == 0, badge > 0 {
            Text(badge > 99 ? "99+" : "\(badge)")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 4)
                .frame(minWidth: 15, minHeight: 15)
                .background(Capsule().fill(Color(uiColor: NativeTabBarVisual.badge)))
                .offset(x: 7, y: -4)
        } else if (index == 1 && contactsDot)
                    || (index == 3 && momentsDot)
                    || (index == 4 && meDot) {
            Circle()
                .fill(Color(uiColor: NativeTabBarVisual.badge))
                .frame(width: 7, height: 7)
                .offset(x: 3, y: -1)
        }
    }

    private static func circularAvatar(_ image: UIImage, selected: Bool) -> UIImage {
        let side = L.tabIcon
        let size = CGSize(width: side, height: side)
        return UIGraphicsImageRenderer(size: size).image { context in
            let inset: CGFloat = selected ? 1.4 : 0
            let imageRect = CGRect(origin: .zero, size: size)
                .insetBy(dx: inset, dy: inset)
            let path = UIBezierPath(ovalIn: imageRect)
            context.cgContext.saveGState()
            path.addClip()
            let scale = max(imageRect.width / max(1, image.size.width),
                            imageRect.height / max(1, image.size.height))
            let drawSize = CGSize(width: image.size.width * scale,
                                  height: image.size.height * scale)
            image.draw(in: CGRect(x: imageRect.midX - drawSize.width / 2,
                                  y: imageRect.midY - drawSize.height / 2,
                                  width: drawSize.width,
                                  height: drawSize.height))
            context.cgContext.restoreGState()
            if selected {
                let ring = UIBezierPath(
                    ovalIn: CGRect(origin: .zero, size: size)
                        .insetBy(dx: 0.75, dy: 0.75)
                )
                UIColor(NativeTabBarVisual.selectedInk).setStroke()
                ring.lineWidth = NativeTabGlyph.selectedRingStroke
                ring.stroke()
            }
        }
    }
}

/// Legacy UIKit dock retained only as a source-compatible fallback. MainTab
/// renders SolidNativeTabBar so iOS 26 cannot inject its Liquid Glass layer.
struct NativeTabBar: UIViewRepresentable {
    static let standardHeight: CGFloat = 49

    @Binding var selection: Int
    @Environment(\.colorScheme) private var scheme
    @StateObject private var avatarLoader = TabAvatarLoader.shared
    let badge: Int
    let contactsDot: Bool
    let momentsDot: Bool
    let meDot: Bool
    let avatarPath: String

    func makeCoordinator() -> Coordinator {
        Coordinator(selection: $selection)
    }

    func makeUIView(context: Context) -> UITabBar {
        let bar = CompactDotTabBar()
        bar.delegate = context.coordinator
        bar.itemPositioning = .fill
        bar.items = [
            UITabBarItem(title: C.tabText0,
                         image: UIImage(systemName: "message")?
                            .withRenderingMode(.alwaysTemplate),
                         selectedImage: UIImage(systemName: "message.fill")?
                            .withRenderingMode(.alwaysTemplate)),
            UITabBarItem(title: C.tabText1,
                         image: NativeTabGlyph.image(index: 1, selected: false),
                         selectedImage: NativeTabGlyph.image(index: 1, selected: true)),
            UITabBarItem(title: C.tabTextVideo,
                         image: NativeTabGlyph.image(index: 2, selected: false),
                         selectedImage: NativeTabGlyph.image(index: 2, selected: true)),
            UITabBarItem(title: C.tabText2,
                         image: NativeTabGlyph.image(index: 3, selected: false),
                         selectedImage: NativeTabGlyph.image(index: 3, selected: true)),
            UITabBarItem(title: C.tabText3,
                         image: NativeTabGlyph.image(index: 4, selected: false),
                         selectedImage: NativeTabGlyph.image(index: 4, selected: true))
        ]
        applyColors(bar)
        refresh(bar)
        return bar
    }

    func updateUIView(_ bar: UITabBar, context: Context) {
        context.coordinator.selection = $selection
        applyColors(bar)
        let titles = [C.tabText0, C.tabText1, C.tabTextVideo, C.tabText2, C.tabText3]
        if let items = bar.items, items.count == titles.count {
            for index in titles.indices where items[index].title != titles[index] {
                items[index].title = titles[index]
            }
            bar.setNeedsLayout()
        }
        if let item = bar.items?[safe: selection], bar.selectedItem !== item {
            bar.selectedItem = item
        }
        avatarLoader.prepare(avatarPath)
        context.coordinator.applyAvatar(
            in: bar,
            loader: avatarLoader,
            revision: avatarLoader.revision,
            avatarPath: avatarPath,
            selected: selection == 4
        )
        refresh(bar)
    }

    private func applyColors(_ bar: UITabBar) {
        bar.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        bar.tintColor = UIColor(NativeTabBarVisual.selectedInk)
        bar.unselectedItemTintColor = UIColor(NativeTabBarVisual.normalGlyphInk)

        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundEffect = nil
        let themed = UIConfig.colorIfSet("tabBarColor")
            ?? UIConfig.colorIfSet("tabBg")
            ?? C.tabBg
        appearance.backgroundColor = UIColor(themed)
        bar.isOpaque = true
        let normalTitle: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor(NativeTabBarVisual.normalGlyphInk),
            .font: XDesign.uiFont(.tab)
        ]
        let selectedTitle: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor(NativeTabBarVisual.selectedInk),
            .font: XDesign.uiFont(.tab)
        ]
        let selectedMyTitle: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor(NativeTabBarVisual.selectedInk),
            .font: XDesign.uiFont(.tab)
        ]
        let normalIcon = UIColor(NativeTabBarVisual.normalGlyphInk)
        let selectedIcon = UIColor(NativeTabBarVisual.selectedInk)
        for itemAppearance in [
            appearance.stackedLayoutAppearance,
            appearance.inlineLayoutAppearance,
            appearance.compactInlineLayoutAppearance
        ] {
            itemAppearance.normal.iconColor = normalIcon
            itemAppearance.normal.titleTextAttributes = normalTitle
            itemAppearance.selected.iconColor = selectedIcon
            itemAppearance.selected.titleTextAttributes = selectedTitle
        }
        appearance.stackedLayoutAppearance.normal.badgeBackgroundColor = NativeTabBarVisual.badge
        appearance.stackedLayoutAppearance.selected.badgeBackgroundColor = NativeTabBarVisual.badge
        appearance.inlineLayoutAppearance.normal.badgeBackgroundColor = NativeTabBarVisual.badge
        appearance.inlineLayoutAppearance.selected.badgeBackgroundColor = NativeTabBarVisual.badge
        appearance.compactInlineLayoutAppearance.normal.badgeBackgroundColor = NativeTabBarVisual.badge
        appearance.compactInlineLayoutAppearance.selected.badgeBackgroundColor = NativeTabBarVisual.badge
        appearance.shadowColor = UIColor.separator.withAlphaComponent(0.28)
        if let items = bar.items, items.count == 5 {
            items[4].setTitleTextAttributes(normalTitle, for: .normal)
            items[4].setTitleTextAttributes(selectedMyTitle, for: .selected)
        }
        if scheme == .dark {
            appearance.selectionIndicatorImage = UIImage()
            bar.selectionIndicatorImage = UIImage()
        }
        if #available(iOS 26.0, *) {
            if #unavailable(iOS 27.0) {
                let offset = UIOffset(horizontal: 0, vertical: 8)
                appearance.stackedLayoutAppearance.selected.titlePositionAdjustment = offset
                appearance.inlineLayoutAppearance.selected.titlePositionAdjustment = offset
                appearance.compactInlineLayoutAppearance.selected.titlePositionAdjustment = offset
            }
        }
        bar.standardAppearance = appearance
        bar.scrollEdgeAppearance = appearance
        bar.isTranslucent = false
        bar.backgroundColor = .clear
        (bar as? CompactDotTabBar)?.clearsNativeBackdrop = false
    }

    private func refresh(_ bar: UITabBar) {
        guard let items = bar.items, items.count == 5 else { return }
        items[0].badgeValue = badge > 0 ? (badge > 99 ? "99+" : "\(badge)") : nil
        items[1].badgeValue = contactsDot ? "" : nil
        items[2].badgeValue = nil
        items[3].badgeValue = momentsDot ? "" : nil
        items[4].badgeValue = meDot ? "" : nil
        items.forEach { $0.badgeColor = NativeTabBarVisual.badge }
    }

    final class Coordinator: NSObject, UITabBarDelegate {
        var selection: Binding<Int>
        private var appliedAvatarKey = ""
        private let systemMyImage = NativeTabGlyph.image(index: 4, selected: false)
        private let systemMySelected = NativeTabGlyph.image(index: 4, selected: true)

        init(selection: Binding<Int>) {
            self.selection = selection
        }

        func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
            guard let index = tabBar.items?.firstIndex(where: { $0 === item }) else { return }
            SystemHaptics.selection()
            selection.wrappedValue = index
        }

        fileprivate func applyAvatar(in bar: UITabBar, loader: TabAvatarLoader,
                                     revision: Int, avatarPath: String,
                                     selected: Bool) {
            guard let items = bar.items, items.count == 5 else { return }
            let key = "\(revision)|\(avatarPath)|\(selected ? 1 : 0)"
            guard key != appliedAvatarKey else { return }

            guard !avatarPath.isEmpty, let avatar = loader.image(for: avatarPath) else {
                if avatarPath.isEmpty {
                    items[4].image = systemMyImage
                    items[4].selectedImage = systemMySelected
                    appliedAvatarKey = key
                }
                return
            }

            let circled = circularAvatar(avatar, selected: selected)
            items[4].image = circled.withRenderingMode(.alwaysOriginal)
            items[4].selectedImage = circled.withRenderingMode(.alwaysOriginal)
            appliedAvatarKey = key
        }

        private func circularAvatar(_ image: UIImage, selected: Bool) -> UIImage {
            let side = L.tabIcon
            let size = CGSize(width: side, height: side)
            return UIGraphicsImageRenderer(size: size).image { context in
                let inset: CGFloat = selected ? 1.4 : 0
                let imageRect = CGRect(origin: .zero, size: size)
                    .insetBy(dx: inset, dy: inset)
                let path = UIBezierPath(ovalIn: imageRect)
                context.cgContext.saveGState()
                path.addClip()
                let scale = max(imageRect.width / max(1, image.size.width),
                                imageRect.height / max(1, image.size.height))
                let drawSize = CGSize(width: image.size.width * scale,
                                      height: image.size.height * scale)
                image.draw(in: CGRect(x: imageRect.midX - drawSize.width / 2,
                                      y: imageRect.midY - drawSize.height / 2,
                                      width: drawSize.width,
                                      height: drawSize.height))
                context.cgContext.restoreGState()
                if selected {
                    let ring = UIBezierPath(
                        ovalIn: CGRect(origin: .zero, size: size)
                            .insetBy(dx: 0.75, dy: 0.75)
                    )
                    UIColor(NativeTabBarVisual.selectedInk).setStroke()
                    ring.lineWidth = NativeTabGlyph.selectedRingStroke
                    ring.stroke()
                }
            }
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
