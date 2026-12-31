import SwiftUI
import UIKit

enum DeviceAdaptiveMetrics {
    static let padRailWidth: CGFloat = 76
    static let padRailButtonHeightMax: CGFloat = 52
    static let padRailButtonHeightMin: CGFloat = 44
    static let padRailButtonSpacing: CGFloat = 4
    static let padRailPadding: CGFloat = 6
    static let sideReturnHeight: CGFloat = 40
    static let sideReturnGap: CGFloat = 8
    static let sideAccessoryBottomGap: CGFloat = 6

    static func padRailTopInset(safeTop: CGFloat) -> CGFloat {
        max(10, safeTop + 8)
    }

    /// iPhone Duo and older short landscape phones must keep all five dock
    /// destinations plus the return control inside the live viewport.
    static func padRailButtonHeight(
        viewportHeight: CGFloat,
        safeTop: CGFloat
    ) -> CGFloat {
        let fixed =
            padRailTopInset(safeTop: safeTop)
            + sideReturnHeight
            + sideReturnGap
            + sideAccessoryBottomGap
            + padRailButtonSpacing * 4
            + padRailPadding * 2
        let available = max(
            0,
            viewportHeight - fixed
        )
        return min(
            padRailButtonHeightMax,
            max(
                padRailButtonHeightMin,
                available / 5
            )
        )
    }

    static func padRailHeight(
        viewportHeight: CGFloat,
        safeTop: CGFloat
    ) -> CGFloat {
        padRailButtonHeight(
            viewportHeight: viewportHeight,
            safeTop: safeTop
        ) * 5
            + padRailButtonSpacing * 4
            + padRailPadding * 2
    }
}

enum DeviceAdaptiveCapabilities {
    static var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    /// Only an unfolded book-style iPhone grows both viewport dimensions past
    /// the tablet rail breakpoint while still reporting the phone idiom.
    /// Regular iPhones keep their existing portrait and landscape layouts.
    static func isBookPhoneViewport(_ size: CGSize) -> Bool {
        !isPad && min(size.width, size.height) >= 600
    }
}

/// The foldable-phone landscape return control. It deliberately shares the
/// side URBar's glass tint, edge, optical size and press spring so it reads as
/// one navigation system rather than a page-specific floating button.
struct DeviceSideNavigationBackButton: View {
    let action: () -> Void

    @Environment(\.colorScheme) private var scheme

    private var capsuleTint: Color {
        scheme == .dark
            ? Color(hex: 0x151517).opacity(0.42)
            : Color.white.opacity(0.18)
    }

    private var activeInk: Color {
        scheme == .dark ? Color(hex: 0x0A84FF) : Color(hex: 0x111113)
    }

    var body: some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 16.5, weight: .semibold))
                .foregroundStyle(activeInk)
                .frame(width: 40, height: 40)
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        interactive: true,
                        showsEdge: true,
                        clear: true,
                        tint: capsuleTint,
                        veilStrength: 0.14
                    )
                }
                .contentShape(Circle())
        }
        .buttonStyle(DeviceNavigationRailPressStyle())
        .accessibilityLabel(Tr("返回"))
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
        VStack(spacing: DeviceAdaptiveMetrics.padRailButtonSpacing) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                railButton(index: index, item: item)
            }
        }
        .padding(DeviceAdaptiveMetrics.padRailPadding)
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
        .padding(
            .top,
            DeviceAdaptiveMetrics.padRailTopInset(
                safeTop: L.safeTop
            )
        )
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
        .accessibilityElement(children: .contain)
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
            .frame(
                height: DeviceAdaptiveMetrics.padRailButtonHeight(
                    viewportHeight: L.height,
                    safeTop: L.safeTop
                )
            )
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

struct DeviceNavigationRailPressStyle: ButtonStyle {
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
