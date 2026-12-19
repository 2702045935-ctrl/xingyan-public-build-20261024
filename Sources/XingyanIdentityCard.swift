import SwiftUI

enum XingyanIdentityVisual {
    static var accent: Color { Color.dyn(0x0F8B65, 0x55DDB5) }
    static var accentSoft: Color { Color.dyn(0xE2F3EA, 0x17352C) }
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
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.29,
                             style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0x16372E),
                            Color(hex: 0x0B1713)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Circle()
                .stroke(
                    XingyanIdentityVisual.accent.opacity(0.82),
                    style: StrokeStyle(
                        lineWidth: max(0.8, size * 0.052),
                        dash: [size * 0.12, size * 0.08]
                    )
                )
                .padding(size * 0.17)
                .rotationEffect(.degrees(-24))
            Circle()
                .fill(XingyanIdentityVisual.accent)
                .frame(width: size * 0.18, height: size * 0.18)
            Circle()
                .fill(Color.white.opacity(0.92))
                .frame(width: size * 0.075, height: size * 0.075)
                .offset(x: size * 0.21, y: -size * 0.16)
        }
        .frame(width: size, height: size)
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.29,
                             style: .continuous)
                .stroke(Color.white.opacity(0.18), lineWidth: 0.6)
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
    var ambientGlow = true

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(
                        cornerRadius: XingyanIdentityVisual.innerRadius + 2,
                        style: .continuous
                    )
                    .fill(
                        LinearGradient(
                            colors: [
                                XingyanIdentityVisual.accent.opacity(
                                    scheme == .dark ? 0.22 : 0.13
                                ),
                                XingyanIdentityVisual.accentSoft
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    Avatar(
                        path: avatar,
                        size: XingyanIdentityVisual.avatarSide,
                        radius: XingyanIdentityVisual.innerRadius
                    )
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: XingyanIdentityVisual.innerRadius,
                            style: .continuous
                        )
                        .stroke(
                            Color.white.opacity(scheme == .dark ? 0.16 : 0.62),
                            lineWidth: 0.7
                        )
                    }
                }
                .frame(width: XingyanIdentityVisual.avatarSide + 4,
                       height: XingyanIdentityVisual.avatarSide + 4)
                .shadow(
                    color: Color.black.opacity(scheme == .dark ? 0.22 : 0.09),
                    radius: 8,
                    y: 4
                )

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        XingyanIdentityGlyph(size: 17)
                        Text("XINGYAN · " + Tr("个人名片"))
                            .font(pfStyled(size: 8.8, weight: .semibold))
                            .tracking(1.05)
                            .foregroundStyle(
                                XingyanIdentityVisual.secondaryInk
                            )
                            .lineLimit(1)
                    }
                    Text(name.isEmpty ? Tr("星言用户") : name)
                        .font(pf(16.5, .semibold))
                        .foregroundStyle(XingyanIdentityVisual.primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                    HStack(spacing: 5) {
                        Text(Tr("星言号"))
                            .font(pf(10.5, .medium))
                            .foregroundStyle(XingyanIdentityVisual.tertiaryInk)
                        Text(username.isEmpty ? "—" : username)
                            .font(pfStyled(
                                size: 11,
                                weight: .medium,
                                design: .monospaced
                            ))
                            .tracking(0.28)
                            .foregroundStyle(XingyanIdentityVisual.secondaryInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(XingyanIdentityVisual.padding)

            if showsFooter {
                Rectangle()
                    .fill(XingyanIdentityVisual.hairline.opacity(0.9))
                    .frame(height: 0.5)
                    .padding(.horizontal, XingyanIdentityVisual.padding)

                HStack(spacing: 6) {
                    XingyanIdentityGlyph(size: 16)
                    Text(footer)
                        .font(pf(11, .medium))
                    Spacer(minLength: 0)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9, weight: .bold))
                }
                .foregroundStyle(XingyanIdentityVisual.secondaryInk)
                .padding(.horizontal, XingyanIdentityVisual.padding)
                .frame(height: 34)
            }
        }
        .frame(width: XingyanIdentityVisual.width)
        .background {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(
                    cornerRadius: XingyanIdentityVisual.radius,
                    style: .continuous
                )
                .fill(
                    LinearGradient(
                        colors: [
                            XingyanIdentityVisual.top,
                            XingyanIdentityVisual.bottom
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                LinearGradient(
                    colors: [
                        Color.white.opacity(scheme == .dark ? 0.10 : 0.66),
                        Color.clear,
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                if ambientGlow {
                    RadialGradient(
                        colors: [
                            XingyanIdentityVisual.accent.opacity(
                                scheme == .dark ? 0.14 : 0.09
                            ),
                            .clear
                        ],
                        center: .topTrailing,
                        startRadius: 4,
                        endRadius: 180
                    )
                    .clipShape(RoundedRectangle(
                        cornerRadius: XingyanIdentityVisual.radius,
                        style: .continuous
                    ))
                }
            }
        }
        .overlay {
            RoundedRectangle(
                cornerRadius: XingyanIdentityVisual.radius,
                style: .continuous
            )
            .stroke(
                LinearGradient(
                    colors: [
                        Color.white.opacity(scheme == .dark ? 0.12 : 0.72),
                        XingyanIdentityVisual.hairline.opacity(0.85)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 0.7
            )
        }
        .clipShape(RoundedRectangle(
            cornerRadius: XingyanIdentityVisual.radius,
            style: .continuous
        ))
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.24 : 0.08),
            radius: 14,
            y: 6
        )
    }
}
