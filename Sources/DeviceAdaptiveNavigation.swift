import SwiftUI
import UIKit

enum DeviceAdaptiveMetrics {
    static let padRailWidth: CGFloat = 88
}

enum DeviceAdaptiveCapabilities {
    static var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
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
            : Color(uiColor: .secondarySystemGroupedBackground)
    }

    private var selectionFill: Color {
        scheme == .dark
            ? Color.white.opacity(0.082)
            : Color.black.opacity(0.058)
    }

    private var selectionStroke: Color {
        scheme == .dark
            ? Color.white.opacity(0.095)
            : Color.black.opacity(0.055)
    }

    private var activeInk: Color {
        scheme == .dark ? Color(hex: 0x0A84FF) : Color.black
    }

    private var inactiveInk: Color {
        scheme == .dark ? Color.white.opacity(0.63) : Color(hex: 0x6E6E73)
    }

    private var separator: Color {
        scheme == .dark ? Color.white.opacity(0.075) : Color.black.opacity(0.07)
    }

    var body: some View {
        VStack(spacing: 5) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                railButton(index: index, item: item)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .padding(.top, max(18, L.safeTop + 10))
        .padding(.bottom, max(16, L.safeBottom + 10))
        .frame(width: DeviceAdaptiveMetrics.padRailWidth)
        .frame(maxHeight: .infinity)
        .background(railFill.ignoresSafeArea())
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(separator)
                .frame(width: 0.5)
                .ignoresSafeArea()
        }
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
                                minWidth: 17,
                                minHeight: 17
                            )
                            .background(
                                Capsule(style: .continuous)
                                    .fill(ChatNotificationVisual.gradient)
                            )
                            .overlay {
                                Capsule(style: .continuous)
                                    .stroke(
                                        railFill,
                                        lineWidth: 1.6
                                    )
                            }
                            .offset(x: 8, y: -5)
                    } else if (index == 1 && contactsDot)
                                || (index == 3 && worldDot) {
                        Circle()
                            .fill(Color(hex: 0xFF3B30))
                            .frame(width: 8, height: 8)
                            .overlay {
                                Circle()
                                    .stroke(railFill, lineWidth: 1.4)
                            }
                            .offset(x: 5, y: -3)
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
            .frame(height: 58)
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
            .animation(
                .spring(response: 0.22, dampingFraction: 0.76),
                value: configuration.isPressed
            )
    }
}
