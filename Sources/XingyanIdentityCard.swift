import SwiftUI

enum XingyanIdentityVisual {
    static var accent: Color { Color(uiColor: .systemBlue) }
    static var accentSoft: Color {
        Color(uiColor: .systemBlue).opacity(0.12)
    }
    static var primaryInk: Color { Color(uiColor: .label) }
    static var secondaryInk: Color { Color(uiColor: .secondaryLabel) }
    static var tertiaryInk: Color { Color(uiColor: .tertiaryLabel) }
    static var hairline: Color { Color(uiColor: .separator) }
    static let width: CGFloat = ChatMessageSurface.cardWidth
    static let radius: CGFloat = 20
    static let innerRadius: CGFloat = 16
    static let avatarSide: CGFloat = 64
    static let padding: CGFloat = 14
}

struct XingyanIdentityGlyph: View {
    var size: CGFloat = 24

    var body: some View {
        Image(systemName: "person.text.rectangle.fill")
            .font(.system(
                size: size * 0.62,
                weight: .semibold
            ))
            .foregroundStyle(XingyanIdentityVisual.accent)
            .frame(width: size, height: size)
            .background(
                XingyanIdentityVisual.accent.opacity(0.12),
                in: RoundedRectangle(
                    cornerRadius: size * 0.28,
                    style: .continuous
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: size * 0.28,
                    style: .continuous
                )
                .stroke(
                    XingyanIdentityVisual.accent.opacity(0.14),
                    lineWidth: 0.5
                )
            }
            .accessibilityHidden(true)
    }
}

struct MessageContactPortraitFrame: ViewModifier {
    let size: CGFloat

    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay {
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(
                                    scheme == .dark ? 0.38 : 0.94
                                ),
                                Color.white.opacity(
                                    scheme == .dark ? 0.10 : 0.30
                                )
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: max(0.8, size * 0.012)
                    )
            }
            .overlay {
                Circle()
                    .strokeBorder(
                        Color.black.opacity(
                            scheme == .dark ? 0.24 : 0.075
                        ),
                        lineWidth: 0.5
                    )
                    .padding(max(0.7, size * 0.008))
            }
            .shadow(
                color: Color.black.opacity(
                    scheme == .dark ? 0.26 : 0.10
                ),
                radius: max(4, size * 0.09),
                y: max(1.5, size * 0.03)
            )
    }
}

extension View {
    func messageContactPortraitFrame(_ size: CGFloat) -> some View {
        modifier(MessageContactPortraitFrame(size: size))
    }
}

struct XingyanIdentityCompactCard: View {
    let name: String
    let username: String
    let avatar: String
    var footer: String = Tr("查看名片")
    var showsFooter = true
    var ambientGlow = false

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Avatar(
                    path: avatar,
                    size: XingyanIdentityVisual.avatarSide,
                    radius: XingyanIdentityVisual.avatarSide / 2,
                    circle: true,
                    fallbackName: name
                )
                .messageContactPortraitFrame(
                    XingyanIdentityVisual.avatarSide
                )

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        XingyanIdentityGlyph(size: 18)
                        Text(Tr("星言身份"))
                            .font(systemTextFont(
                                11.5,
                                .semibold,
                                relativeTo: .subheadline
                            ))
                            .foregroundStyle(
                                XingyanIdentityVisual.accent
                            )
                            .lineLimit(1)
                    }

                    Text(name.isEmpty ? Tr("星言用户") : name)
                        .font(systemTextFont(
                            17.5,
                            .semibold,
                            relativeTo: .headline
                        ))
                        .tracking(-0.12)
                        .foregroundStyle(XingyanIdentityVisual.primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)

                    HStack(spacing: 5) {
                        Text(Tr("星言号"))
                            .foregroundStyle(
                                XingyanIdentityVisual.tertiaryInk
                            )
                        Text(username.isEmpty ? "—" : username)
                            .foregroundStyle(
                                XingyanIdentityVisual.secondaryInk
                            )
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .font(systemTextFont(
                        12,
                        .regular,
                        relativeTo: .footnote
                    ))
                }

                Spacer(minLength: 0)
            }
            .padding(XingyanIdentityVisual.padding)

            if showsFooter {
                Rectangle()
                    .fill(
                        XingyanIdentityVisual.hairline
                            .opacity(scheme == .dark ? 0.66 : 0.86)
                    )
                    .frame(height: 0.5)
                    .padding(.horizontal, XingyanIdentityVisual.padding)

                HStack(spacing: 6) {
                    Text(footer)
                        .font(systemTextFont(
                            13.5,
                            .semibold,
                            relativeTo: .subheadline
                        ))
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(XingyanIdentityVisual.accent)
                .padding(.horizontal, XingyanIdentityVisual.padding)
                .frame(height: 40)
                .contentShape(Rectangle())
            }
        }
        .frame(width: XingyanIdentityVisual.width)
        .background {
            RoundedRectangle(
                cornerRadius: XingyanIdentityVisual.radius,
                style: .continuous
            )
            .fill(C.cardBg)
        }
        .overlay {
            RoundedRectangle(
                cornerRadius: XingyanIdentityVisual.radius,
                style: .continuous
            )
            .stroke(
                XingyanIdentityVisual.hairline.opacity(
                    scheme == .dark ? 0.76 : 0.90
                ),
                lineWidth: 0.6
            )
        }
        .clipShape(RoundedRectangle(
            cornerRadius: XingyanIdentityVisual.radius,
            style: .continuous
        ))
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.16 : 0.045),
            radius: 7,
            y: 2
        )
        .accessibilityElement(children: .combine)
    }
}
