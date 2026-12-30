import SwiftUI

enum XingyanIdentityVisual {
    static var accent: Color { Color(uiColor: .systemBlue) }
    static var accentSoft: Color {
        Color(uiColor: .systemBlue).opacity(0.12)
    }
    static var primaryInk: Color { Color.dyn(0x171B19, 0xFFFFFF) }
    static var secondaryInk: Color {
        Color.dyn(0x59635D, 0xFFFFFF).opacity(0.96)
    }
    static var tertiaryInk: Color {
        Color.dyn(0x7D8781, 0xFFFFFF).opacity(0.66)
    }
    static var hairline: Color { Color.dyn(0xE1E7E3, 0x2B312E) }
    static var chipFill: Color { Color.dyn(0xF2F5F3, 0x202623) }
    static var top: Color { Color.dyn(0xFFFFFF, 0x171C19) }
    static var bottom: Color { Color.dyn(0xEFF4F0, 0x080B09) }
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
                .frame(
                    width: XingyanIdentityVisual.avatarSide,
                    height: XingyanIdentityVisual.avatarSide
                )
                .overlay {
                    Circle()
                        .stroke(
                            Color.primary.opacity(
                                scheme == .dark ? 0.16 : 0.065
                            ),
                            lineWidth: 0.6
                        )
                }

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
