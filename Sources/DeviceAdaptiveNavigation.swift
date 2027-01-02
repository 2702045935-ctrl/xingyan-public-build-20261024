import SwiftUI
import UIKit

enum DeviceAdaptiveMetrics {
    static let padRailWidth: CGFloat = 76
}

enum DeviceAdaptiveCapabilities {
    static var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    /// True only while the root landscape shell is genuinely showing the
    /// floating rail. A presented sheet/full-screen cover owns its navigation
    /// hierarchy, so it must keep its own back button instead of hiding it
    /// behind the cover.
    static var isLandscapeRailReturnAvailable: Bool {
        guard L.width > L.height,
              isPad || L.width >= 600 else {
            return false
        }
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        let scene = scenes.first {
            $0.activationState == .foregroundActive
        } ?? scenes.first
        guard let root = (
            scene?.windows.first(where: { $0.isKeyWindow })
                ?? scene?.windows.first
        )?.rootViewController else {
            return true
        }
        var presented = root.presentedViewController
        while let next = presented?.presentedViewController,
              !(presented?.isBeingDismissed ?? false) {
            presented = next
        }
        return presented == nil || (presented?.isBeingDismissed ?? false)
    }
}

private struct DeviceNavigationTabKey: EnvironmentKey {
    static let defaultValue: Int? = nil
}

private struct DeviceNavigationTabActiveKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    /// The mounted root tab that owns this view. This deliberately carries
    /// only context; modal presentation is detected separately so sheets do
    /// not lose their own navigation controls.
    var deviceNavigationTab: Int? {
        get { self[DeviceNavigationTabKey.self] }
        set { self[DeviceNavigationTabKey.self] = newValue }
    }

    /// Mounted tabs stay alive at opacity zero. A hidden tab must not keep
    /// suppressing the active tab's portrait dock through stale modifiers.
    var deviceNavigationTabIsActive: Bool {
        get { self[DeviceNavigationTabActiveKey.self] }
        set { self[DeviceNavigationTabActiveKey.self] = newValue }
    }
}

@MainActor
final class DeviceLandscapeReturnCenter: ObservableObject {
    static let shared = DeviceLandscapeReturnCenter()

    private struct Registration {
        let owner: UUID
        var tab: Int
        var action: () -> Void
    }

    @Published private(set) var action: (() -> Void)?
    @Published private(set) var tab: Int?
    private var registrations: [Registration] = []

    func set(
        owner: UUID,
        tab: Int = 0,
        action: @escaping () -> Void
    ) {
        if let index = registrations.firstIndex(where: {
            $0.owner == owner
        }) {
            registrations[index].tab = tab
            registrations[index].action = action
        } else {
            registrations.append(
                Registration(
                    owner: owner,
                    tab: tab,
                    action: action
                )
            )
        }
        publishTop()
    }

    func clear(owner: UUID) {
        guard let index = registrations.firstIndex(where: {
            $0.owner == owner
        }) else { return }
        registrations.remove(at: index)
        publishTop()
    }

    private func publishTop() {
        let top = registrations.last
        tab = top?.tab
        action = top?.action
    }
}

private struct DeviceLandscapeBackDockModifier: ViewModifier {
    let tab: Int?
    let enabled: Bool
    let signature: String
    let action: () -> Void

    @State private var owner = UUID()

    func body(content: Content) -> some View {
        content
            .onAppear { synchronize() }
            .onChange(of: tab) { _ in synchronize() }
            .onChange(of: enabled) { _ in synchronize() }
            .onChange(of: signature) { _ in synchronize() }
            .onDisappear {
                DeviceLandscapeReturnCenter.shared.clear(owner: owner)
            }
    }

    private func synchronize() {
        let center = DeviceLandscapeReturnCenter.shared
        guard enabled, let tab else {
            center.clear(owner: owner)
            return
        }
        center.set(owner: owner, tab: tab, action: action)
    }
}

extension View {
    /// Registers a page-level back action in the single landscape rail slot.
    /// The action remains active only while the root landscape rail is the
    /// topmost presentation.
    func deviceLandscapeBackDock(
        tab: Int?,
        enabled: Bool,
        signature: String = "",
        action: @escaping () -> Void
    ) -> some View {
        modifier(
            DeviceLandscapeBackDockModifier(
                tab: tab,
                enabled: enabled,
                signature: signature,
                action: action
            )
        )
    }
}

/// Regular-width iPad navigation uses a compact system rail instead of the
/// floating iPhone dock. The chat list, chat detail, composer and scroll
/// kernels are deliberately hosted unchanged inside the remaining content
/// column.
struct DeviceNavigationRail: View {
    let selection: Int
    let unreadChats: Int
    let contactsDot: Bool
    let worldDot: Bool
    let avatarPath: String
    var onVideoPreview: ((Bool) -> Void)? = nil
    var onUnreadLongPress: (() -> Void)? = nil
    let onSelect: (Int) -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var returnCenter =
        DeviceLandscapeReturnCenter.shared
    @State private var pressedIndex: Int?
    @State private var slideTarget: Int?
    @State private var longPressIndex: Int?
    @State private var longPressTask: Task<Void, Never>?
    @State private var lastLongPressAt = Date.distantPast

    private struct Item {
        let symbol: String
        let selectedSymbol: String
        let title: String
    }

    private var items: [Item] {
        [
            Item(symbol: "message", selectedSymbol: "message.fill", title: C.tabText0),
            Item(symbol: "person.2", selectedSymbol: "person.2.fill", title: C.tabText1),
            Item(symbol: "play.rectangle", selectedSymbol: "play.rectangle.fill", title: C.tabTextVideo),
            Item(symbol: "globe.americas", selectedSymbol: "globe.americas.fill", title: C.tabText2),
            Item(symbol: "person.crop.circle", selectedSymbol: "person.crop.circle.fill", title: C.tabText3)
        ]
    }

    private var railFill: Color {
        scheme == .dark
            ? Color(hex: 0x101214)
            : Color(hex: 0xF7F7FA)
    }

    private var selectionFill: Color {
        Color(uiColor: .systemBlue).opacity(
            scheme == .dark ? 0.20 : 0.12
        )
    }

    private var selectionStroke: Color {
        Color(uiColor: .systemBlue).opacity(
            scheme == .dark ? 0.30 : 0.20
        )
    }

    private var activeInk: Color {
        Color(uiColor: .systemBlue)
    }

    private var inactiveInk: Color {
        scheme == .dark
            ? Color.white.opacity(0.58)
            : Color(hex: 0x74777D)
    }

    private var capsuleTint: Color {
        scheme == .dark
            ? Color.white.opacity(0.055)
            : Color.white.opacity(0.16)
    }

    var body: some View {
        VStack(spacing: 3) {
            railItems

            if returnCenter.tab == selection,
               let back = returnCenter.action {
                Rectangle()
                    .fill(
                        scheme == .dark
                            ? Color.white.opacity(0.10)
                            : Color.black.opacity(0.08)
                    )
                    .frame(width: 32, height: 0.5)
                    .padding(.vertical, 2)
                    .accessibilityHidden(true)

                railBackButton(action: back)
            }
        }
        .padding(6)
        .frame(width: 68)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(
                        cornerRadius: 34,
                        style: .continuous
                    )
                ),
                interactive: false,
                showsEdge: true,
                clear: true,
                tint: capsuleTint,
                veilStrength: 0.18
            )
        }
        .clipShape(
            RoundedRectangle(
                cornerRadius: 34,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: 34,
                style: .continuous
            )
            .stroke(
                LinearGradient(
                    colors: [
                        Color.white.opacity(
                            scheme == .dark ? 0.24 : 0.86
                        ),
                        Color.white.opacity(
                            scheme == .dark ? 0.045 : 0.16
                        )
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.72
            )
        }
        .shadow(
            color: Color.black.opacity(
                scheme == .dark ? 0.30 : 0.15
            ),
            radius: 18,
            y: 9
        )
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .leading
        )
        .accessibilityElement(children: .contain)
        .onDisappear {
            longPressTask?.cancel()
            longPressTask = nil
            if longPressIndex == 2 {
                onVideoPreview?(false)
            }
            longPressIndex = nil
            pressedIndex = nil
            slideTarget = nil
        }
    }

    private var activeSelection: Int {
        slideTarget ?? selection
    }

    private var railItems: some View {
        VStack(spacing: 3) {
            ForEach(Array(items.enumerated()), id: \.offset) {
                index, item in
                railButton(
                    index: index,
                    item: item,
                    selected: activeSelection == index,
                    pressed: pressedIndex == index && !reduceMotion
                )
            }
        }
        .contentShape(Rectangle())
        .overlay {
            Color.clear
                .contentShape(Rectangle())
                .gesture(railDragGesture)
        }
    }

    private var railDragGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let index = dockIndex(atY: value.location.y)
                if pressedIndex == nil {
                    lastLongPressAt = .distantPast
                    withAnimation(.easeOut(duration: 0.065)) {
                        pressedIndex = index
                    }
                    scheduleLongPress(index)
                }
                if longPressIndex == nil,
                   abs(value.translation.height) >= 10,
                   slideTarget != index {
                    longPressTask?.cancel()
                    withAnimation(.easeOut(duration: 0.10)) {
                        pressedIndex = index
                        slideTarget = index
                    }
                }
            }
            .onEnded { value in
                longPressTask?.cancel()
                longPressTask = nil
                let target = slideTarget ?? dockIndex(atY: value.location.y)
                let heldIndex = longPressIndex
                if heldIndex == 2 {
                    onVideoPreview?(false)
                }
                longPressIndex = nil
                let blockSelection =
                    Date().timeIntervalSince(lastLongPressAt) <= 0.35
                if !blockSelection, heldIndex == nil {
                    SystemHaptics.selection()
                    onSelect(target)
                }
                if reduceMotion {
                    pressedIndex = nil
                    slideTarget = nil
                } else {
                    withAnimation(
                        .interactiveSpring(
                            response: 0.42,
                            dampingFraction: 0.47,
                            blendDuration: 0.02
                        )
                    ) {
                        pressedIndex = nil
                        slideTarget = nil
                    }
                }
            }
    }

    private func scheduleLongPress(_ index: Int) {
        longPressTask?.cancel()
        let candidate = index
        longPressTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 420_000_000)
            guard !Task.isCancelled,
                  pressedIndex == candidate,
                  slideTarget == nil else { return }
            lastLongPressAt = Date()
            longPressIndex = candidate
            if candidate == 0 {
                SystemHaptics.light()
                onUnreadLongPress?()
            } else if candidate == 2 {
                SystemHaptics.selection()
                onVideoPreview?(true)
            }
        }
    }

    private func dockIndex(atY y: CGFloat) -> Int {
        let pitch: CGFloat = 59
        return min(
            max(0, Int(y / pitch)),
            max(0, items.count - 1)
        )
    }

    private func railBackButton(
        action: @escaping () -> Void
    ) -> some View {
        Button {
            SystemHaptics.selection()
            action()
        } label: {
            VStack(spacing: 3) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 19, weight: .semibold))
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(activeInk)
                    .frame(width: 28, height: 28)

                Text(Tr("返回"))
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(activeInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background {
                ZStack {
                    RoundedRectangle(
                        cornerRadius: 18,
                        style: .continuous
                    )
                    .fill(selectionFill)
                    NativeMediaGlassSurface(
                        shape: AnyShape(
                            RoundedRectangle(
                                cornerRadius: 18,
                                style: .continuous
                            )
                        ),
                        interactive: false,
                        showsEdge: true,
                        clear: true,
                        tint: activeInk.opacity(
                            scheme == .dark ? 0.10 : 0.055
                        ),
                        veilStrength: 0.12
                    )
                }
                .overlay {
                    RoundedRectangle(
                        cornerRadius: 18,
                        style: .continuous
                    )
                    .stroke(selectionStroke, lineWidth: 0.7)
                }
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
        }
        .buttonStyle(DeviceNavigationRailPressStyle())
        .accessibilityLabel(Tr("返回"))
    }

    private func railButton(
        index: Int,
        item: Item,
        selected: Bool,
        pressed: Bool
    ) -> some View {
        return Button {
            guard Date().timeIntervalSince(lastLongPressAt) > 0.35 else {
                return
            }
            SystemHaptics.selection()
            onSelect(index)
        } label: {
            VStack(spacing: 4) {
                ZStack(alignment: .topTrailing) {
                    Group {
                        if index == 4, !avatarPath.isEmpty {
                            RemoteImage(
                                path: avatarPath,
                                icon: selected
                                    ? "person.crop.circle.fill"
                                    : "person.crop.circle",
                                mode: .fill,
                                maxSide: 96
                            )
                            .frame(width: 30, height: 30)
                            .clipShape(Circle())
                            .overlay {
                                Circle()
                                    .stroke(
                                        selected
                                            ? activeInk.opacity(0.62)
                                            : Color.primary.opacity(0.08),
                                        lineWidth: selected ? 1.15 : 0.8
                                    )
                            }
                        } else {
                            Image(systemName: selected
                                  ? item.selectedSymbol
                                  : item.symbol)
                                .font(.system(
                                    size: 21,
                                    weight: selected ? .semibold : .medium
                                ))
                                .symbolRenderingMode(.monochrome)
                                .foregroundStyle(
                                    selected ? activeInk : inactiveInk
                                )
                                .frame(width: 30, height: 30)
                        }
                    }

                    if index == 0, unreadChats > 0 {
                        Text(unreadChats > 99 ? "99+" : "\(unreadChats)")
                            .font(.system(
                                size: unreadChats > 99 ? 8 : 9.5,
                                weight: .bold
                            ))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .padding(.horizontal, unreadChats > 9 ? 4 : 0)
                            .frame(
                                minWidth: ChatBadgeMetrics.minSide,
                                minHeight: ChatBadgeMetrics.minSide
                            )
                            .background(
                                Capsule(style: .continuous)
                                    .fill(ChatNotificationVisual.gradient)
                            )
                            .overlay {
                                Capsule(style: .continuous)
                                    .stroke(
                                        railFill,
                                        lineWidth: ChatBadgeMetrics.ring
                                    )
                            }
                            .offset(
                                x: ChatBadgeMetrics.iconBadgeOffsetX,
                                y: ChatBadgeMetrics.iconBadgeOffsetY
                            )
                    } else if (index == 1 && contactsDot)
                                || (index == 3 && worldDot) {
                        ZStack {
                            Circle()
                                .fill(ChatNotificationVisual.color)
                                .frame(
                                    width: ChatBadgeMetrics.dot,
                                    height: ChatBadgeMetrics.dot
                                )
                                .overlay {
                                    Circle()
                                        .stroke(
                                            railFill,
                                            lineWidth: ChatBadgeMetrics.ring
                                        )
                                        .padding(-ChatBadgeMetrics.ring)
                                }
                        }
                        .frame(
                            width: ChatBadgeMetrics.minSide,
                            height: ChatBadgeMetrics.minSide
                        )
                        .offset(
                            x: ChatBadgeMetrics.iconBadgeOffsetX,
                            y: ChatBadgeMetrics.iconBadgeOffsetY
                        )
                    }
                }

                Text(item.title)
                    .font(.system(
                        size: 10.5,
                        weight: selected ? .semibold : .medium
                    ))
                    .foregroundStyle(selected ? activeInk : inactiveInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background {
                if selected {
                    ZStack {
                        RoundedRectangle(
                            cornerRadius: 18,
                            style: .continuous
                        )
                        .fill(selectionFill)
                        NativeMediaGlassSurface(
                            shape: AnyShape(
                                RoundedRectangle(
                                    cornerRadius: 18,
                                    style: .continuous
                                )
                            ),
                            interactive: false,
                            showsEdge: true,
                            clear: true,
                            tint: activeInk.opacity(
                                scheme == .dark ? 0.10 : 0.055
                            ),
                            veilStrength: 0.12
                        )
                    }
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 18,
                            style: .continuous
                        )
                        .stroke(selectionStroke, lineWidth: 0.7)
                    }
                    .shadow(
                        color: activeInk.opacity(
                            scheme == .dark ? 0.24 : 0.16
                        ),
                        radius: 8,
                        y: 3
                    )
                }
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .scaleEffect(
                x: pressed ? 0.92 : 1,
                y: pressed ? 0.86 : 1,
                anchor: .center
            )
            .offset(y: pressed ? 1.5 : 0)
            .opacity(pressed ? 0.78 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .animation(
            .interactiveSpring(
                response: 0.32,
                dampingFraction: 0.78,
                blendDuration: 0.04
            ),
            value: selected
        )
    }
}

private struct DeviceNavigationRailPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.90 : 1)
            .offset(y: configuration.isPressed ? 1.5 : 0)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .brightness(configuration.isPressed ? 0.045 : 0)
            .animation(
                .interactiveSpring(
                    response: 0.26,
                    dampingFraction: 0.62,
                    blendDuration: 0.02
                ),
                value: configuration.isPressed
            )
    }
}
