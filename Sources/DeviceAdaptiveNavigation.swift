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
    let onSelect: (Int) -> Void

    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var returnCenter =
        DeviceLandscapeReturnCenter.shared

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
            ? Color(hex: 0x151517)
            : Color(hex: 0xF7F7FA)
    }

    private var selectionFill: Color {
        scheme == .dark
            ? Color.white.opacity(0.082)
            : Color.white.opacity(0.76)
    }

    private var selectionStroke: Color {
        scheme == .dark
            ? Color.white.opacity(0.095)
            : Color.black.opacity(0.065)
    }

    private var activeInk: Color {
        scheme == .dark ? Color(hex: 0x0A84FF) : Color(hex: 0x111113)
    }

    private var inactiveInk: Color {
        scheme == .dark ? Color.white.opacity(0.63) : Color(hex: 0x6E6E73)
    }

    private var capsuleTint: Color {
        scheme == .dark
            ? Color(hex: 0x151517).opacity(0.42)
            : Color.white.opacity(0.18)
    }

    var body: some View {
        VStack(spacing: 4) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                railButton(index: index, item: item)
            }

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
        .frame(width: 62)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(
                        cornerRadius: 28,
                        style: .continuous
                    )
                ),
                interactive: false,
                showsEdge: true,
                clear: true,
                tint: capsuleTint,
                veilStrength: 0.14
            )
        }
        .clipShape(
            RoundedRectangle(
                cornerRadius: 28,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: 28,
                style: .continuous
            )
            .stroke(
                scheme == .dark
                    ? Color.white.opacity(0.11)
                    : Color.white.opacity(0.72),
                lineWidth: 0.55
            )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.24 : 0.12),
            radius: 14,
            y: 7
        )
        .padding(.top, max(10, L.safeTop + 8))
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
        .accessibilityElement(children: .contain)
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
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(activeInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background {
                RoundedRectangle(
                    cornerRadius: 16,
                    style: .continuous
                )
                .fill(selectionFill)
                .overlay {
                    RoundedRectangle(
                        cornerRadius: 16,
                        style: .continuous
                    )
                    .stroke(selectionStroke, lineWidth: 0.7)
                }
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
        }
        .buttonStyle(DeviceNavigationRailPressStyle())
        .accessibilityLabel(Tr("返回"))
    }

    private func railButton(index: Int, item: Item) -> some View {
        let selected = selection == index
        return Button {
            SystemHaptics.selection()
            onSelect(index)
        } label: {
            VStack(spacing: 3) {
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
                            .frame(width: 28, height: 28)
                            .clipShape(Circle())
                            .overlay {
                                Circle()
                                    .stroke(
                                        selected
                                            ? activeInk.opacity(0.42)
                                            : Color.primary.opacity(0.08),
                                        lineWidth: 0.8
                                    )
                            }
                        } else {
                            Image(systemName: selected
                                  ? item.selectedSymbol
                                  : item.symbol)
                                .font(.system(
                                    size: 20,
                                    weight: selected ? .semibold : .medium
                                ))
                                .symbolRenderingMode(.monochrome)
                                .foregroundStyle(
                                    selected ? activeInk : inactiveInk
                                )
                                .frame(width: 28, height: 28)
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
                        size: 10,
                        weight: selected ? .semibold : .medium
                    ))
                    .foregroundStyle(selected ? activeInk : inactiveInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background {
                if selected {
                    RoundedRectangle(
                        cornerRadius: 16,
                        style: .continuous
                    )
                    .fill(selectionFill)
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                        )
                        .stroke(selectionStroke, lineWidth: 0.7)
                    }
                    .shadow(
                        color: Color.black.opacity(
                            scheme == .dark ? 0 : 0.07
                        ),
                        radius: 7,
                        y: 2
                    )
                }
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
        }
        .buttonStyle(DeviceNavigationRailPressStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct DeviceNavigationRailPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(configuration.isPressed ? 0.82 : 1)
            .brightness(configuration.isPressed ? 0.06 : 0)
            .animation(
                .interactiveSpring(
                    response: 0.28,
                    dampingFraction: 0.72,
                    blendDuration: 0.03
                ),
                value: configuration.isPressed
            )
    }
}
