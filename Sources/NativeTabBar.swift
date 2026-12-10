import SwiftUI
import UIKit

private enum NativeTabBarVisual {
    static var normalInk: Color { Color.dyn(0x757D78, 0x8E8E93) }
    static var selectedInk: Color { Color.dyn(0x117A58, 0x42C693) }
    static let badge = ChatNotificationVisual.ui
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
        return image.withRenderingMode(.alwaysTemplate)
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
            context.setBlendMode(.clear)
            for x in [7.7, 12.5, 17.3] {
                UIBezierPath(
                    ovalIn: CGRect(
                        x: x - Spec.node / 2,
                        y: 10 - Spec.node / 2,
                        width: Spec.node,
                        height: Spec.node
                    )
                ).fill()
            }
            context.setBlendMode(.normal)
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
        let globe = UIBezierPath(
            ovalIn: CGRect(x: 2.7, y: 2.7, width: 19.6, height: 19.6)
        )
        let meridian = UIBezierPath(
            ovalIn: CGRect(x: 8.8, y: 2.8, width: 7.4, height: 19.4)
        )
        let equator = UIBezierPath()
        equator.move(to: CGPoint(x: 3.3, y: 12.5))
        equator.addCurve(
            to: CGPoint(x: 21.7, y: 12.5),
            controlPoint1: CGPoint(x: 7.1, y: 8.8),
            controlPoint2: CGPoint(x: 17.9, y: 8.8)
        )
        if selected {
            globe.fill()
            context.setBlendMode(.clear)
            meridian.lineWidth = Spec.fineStroke
            meridian.stroke()
            equator.lineWidth = Spec.fineStroke
            equator.stroke()
            context.setBlendMode(.normal)
        } else {
            for path in [globe, meridian, equator] {
                path.lineWidth = Spec.fineStroke
                path.stroke()
            }
        }
        let spark = UIBezierPath(
            ovalIn: CGRect(x: 10.7, y: 10.7, width: 3.6, height: 3.6)
        )
        if selected {
            UIColor.black.setFill()
        }
        spark.fill()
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

/// 只替换底栏；页面、顶栏、导航和键盘布局继续使用 B2103 原实现。
struct NativeTabBar: UIViewRepresentable {
    static let standardHeight: CGFloat = 49
    static let floatingHeight: CGFloat = 58

    @Binding var selection: Int
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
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
        bar.unselectedItemTintColor = UIColor(NativeTabBarVisual.normalInk)

        let appearance = UITabBarAppearance()
        if reduceTransparency {
            appearance.configureWithOpaqueBackground()
            appearance.backgroundEffect = nil
            let themed = UIConfig.colorIfSet("tabBarColor")
                ?? UIConfig.colorIfSet("tabBg")
                ?? C.tabBg
            appearance.backgroundColor = UIColor(themed)
            bar.isOpaque = true
        } else {
            appearance.configureWithDefaultBackground()
            // Use a lighter system material while keeping UIKit's native
            // blur, edge treatment and accessibility behavior intact.
            appearance.backgroundEffect = UIBlurEffect(
                style: .systemUltraThinMaterial
            )
            appearance.backgroundColor = scheme == .dark
                ? UIColor(hex: 0x181C20).withAlphaComponent(0.28)
                : .clear
            bar.isOpaque = false
        }
        let normalTitle: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor(NativeTabBarVisual.normalInk),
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
        let normalIcon = UIColor(NativeTabBarVisual.normalInk)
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
        appearance.shadowColor = UIColor.separator.withAlphaComponent(
            scheme == .dark ? 0.16 : 0.22
        )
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
        bar.isTranslucent = !reduceTransparency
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

struct FloatingNativeTabBar: View {
    static let height: CGFloat = 54

    @Binding var selection: Int
    let badge: Int
    let contactsDot: Bool
    let momentsDot: Bool
    let meDot: Bool
    let avatarPath: String

    @Environment(\.colorScheme) private var scheme

    private var titles: [String] {
        [C.tabText0, C.tabText1, C.tabTextVideo, C.tabText2, C.tabText3]
    }

    private var normalInk: Color {
        NativeTabBarVisual.normalInk
    }

    private var selectedInk: Color {
        NativeTabBarVisual.selectedInk
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<5, id: \.self) { index in
                Button {
                    SystemHaptics.selection()
                    selection = index
                } label: {
                    VStack(spacing: 2) {
                        tabIcon(index, selected: selection == index)
                            .frame(width: L.tabIconBox, height: L.tabIconBox)
                            .overlay(alignment: .topTrailing) {
                                tabBadge(index)
                                    .offset(x: 7, y: -4)
                            }

                        Text(titles[index])
                            .font(XDesign.font(.tab))
                            .foregroundStyle(selection == index ? selectedInk : normalInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(XDesignPressStyle(scale: 0.94))
                .accessibilityLabel(titles[index])
                .accessibilityAddTraits(selection == index ? .isSelected : [])
            }
        }
        .padding(.horizontal, XDesign.Space.xs)
        .frame(height: Self.height)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Capsule(style: .continuous)),
                interactive: false,
                showsEdge: true,
                clear: true,
                tint: scheme == .dark
                    ? Color(hex: 0x111114).opacity(0.18)
                    : Color.white.opacity(0.18)
            )
            .environment(\.colorScheme, scheme)
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.32 : 0.14),
            radius: 18,
            x: 0,
            y: 8
        )
    }

    @ViewBuilder
    private func tabIcon(_ index: Int, selected: Bool) -> some View {
        if index == 4 && !avatarPath.isEmpty {
            Avatar(
                path: avatarPath,
                size: L.tabIcon,
                radius: L.tabIcon / 2,
                circle: true
            )
            .overlay {
                if selected {
                    Circle()
                        .stroke(
                            selectedInk,
                            lineWidth: NativeTabGlyph.selectedRingStroke
                        )
                }
            }
        } else if let image = tabImage(index, selected: selected) {
            Image(uiImage: image)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(selected ? selectedInk : normalInk)
        } else {
            Image(systemName: "circle")
                .font(.system(size: L.tabIcon, weight: .medium))
                .foregroundStyle(selected ? selectedInk : normalInk)
        }
    }

    private func tabImage(_ index: Int, selected: Bool) -> UIImage? {
        if index == 0 {
            return UIImage(
                systemName: selected ? "message.fill" : "message"
            )?.withRenderingMode(.alwaysTemplate)
        }
        return NativeTabGlyph.image(index: index, selected: selected)
    }

    @ViewBuilder
    private func tabBadge(_ index: Int) -> some View {
        if index == 0 && badge > 0 {
            Text(badge > 99 ? "99+" : "\(badge)")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, badge > 9 ? 4 : 0)
                .frame(minWidth: 17, minHeight: 17)
                .background(
                    Color(uiColor: NativeTabBarVisual.badge),
                    in: Capsule()
                )
                .overlay {
                    Capsule()
                        .stroke(C.pageBg.opacity(0.92), lineWidth: 1.2)
                }
        } else if dotVisible(index) {
            Circle()
                .fill(Color(uiColor: NativeTabBarVisual.badge))
                .frame(width: 8, height: 8)
                .overlay {
                    Circle()
                        .stroke(C.pageBg.opacity(0.92), lineWidth: 1)
                }
        }
    }

    private func dotVisible(_ index: Int) -> Bool {
        switch index {
        case 1: return contactsDot
        case 3: return momentsDot
        case 4: return meDot
        default: return false
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
