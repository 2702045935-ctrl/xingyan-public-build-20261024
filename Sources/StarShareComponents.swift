import SwiftUI

struct StarRouteBackdrop: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            ZStack {
                OrbitTheme.canvas

                RadialGradient(
                    colors: [
                        OrbitTheme.jade.opacity(scheme == .dark ? 0.13 : 0.10),
                        Color.clear
                    ],
                    center: .topTrailing,
                    startRadius: 0,
                    endRadius: max(260, geo.size.width * 0.92)
                )

                Circle()
                    .stroke(OrbitTheme.jade.opacity(scheme == .dark ? 0.13 : 0.09),
                            style: StrokeStyle(lineWidth: 0.8, dash: [2, 7]))
                    .frame(width: 310, height: 310)
                    .offset(x: geo.size.width * 0.42, y: -geo.size.height * 0.28)

                Circle()
                    .stroke(OrbitTheme.gold.opacity(scheme == .dark ? 0.10 : 0.08),
                            lineWidth: 0.8)
                    .frame(width: 220, height: 220)
                    .offset(x: -geo.size.width * 0.44, y: geo.size.height * 0.25)

                Circle()
                    .fill(OrbitTheme.jade.opacity(0.55))
                    .frame(width: 4, height: 4)
                    .offset(x: geo.size.width * 0.31, y: -geo.size.height * 0.20)

                Circle()
                    .fill(OrbitTheme.gold.opacity(0.48))
                    .frame(width: 3, height: 3)
                    .offset(x: -geo.size.width * 0.30, y: geo.size.height * 0.18)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct StarForwardHero: View {
    let symbol: String
    let kicker: String
    let title: String
    let subtitle: String
    var badge: String = ""

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.dyn(0x167B55, 0x0C3D2B),
                            Color.dyn(0x2FCD86, 0x176B4A)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            GeometryReader { geo in
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.15),
                                style: StrokeStyle(lineWidth: 0.9, dash: [2, 6]))
                        .frame(width: 150, height: 150)
                        .position(x: geo.size.width - 8, y: -2)

                    Circle()
                        .stroke(Color.white.opacity(0.09), lineWidth: 1)
                        .frame(width: 102, height: 102)
                        .position(x: geo.size.width - 2, y: 10)

                    Circle()
                        .fill(Color.white.opacity(0.62))
                        .frame(width: 4, height: 4)
                        .position(x: geo.size.width - 54, y: 20)
                }
            }
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 7) {
                    Image(systemName: "point.3.connected.trianglepath.dotted")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text(kicker)
                        .font(pfStyled(size: 9.5, weight: .bold))
                        .tracking(1.15)
                    Spacer(minLength: 10)

                    if !badge.isEmpty {
                        Text(badge)
                            .font(pfStyled(size: 10, weight: .semibold))
                            .padding(.horizontal, 9)
                            .frame(height: 23)
                            .background(Capsule().fill(Color.white.opacity(0.13)))
                            .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 0.6))
                    }
                }
                .foregroundStyle(Color.white.opacity(0.78))

                HStack(alignment: .bottom, spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(title)
                            .font(pfStyled(size: 23, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text(subtitle)
                            .font(pfStyled(size: 12, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.72))
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: symbol)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(Color.white.opacity(0.13)))
                        .overlay(Circle().stroke(Color.white.opacity(0.20), lineWidth: 0.8))
                }
            }
            .padding(16)
        }
        .frame(height: 148)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.11), lineWidth: 0.8)
        }
        .shadow(color: OrbitTheme.jade.opacity(0.13), radius: 18, y: 8)
    }
}

struct StarForwardSearch: View {
    let placeholder: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(ShareSheetTheme.secondaryInk(.light))
            TextField(placeholder, text: $text)
                .font(pf(15))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(C.searchIcon2)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
        .background(
            C.searchBg,
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
    }
}

struct StarForwardQuickTarget: View {
    let name: String
    let avatar: String
    let isGroup: Bool
    let selected: Bool

    var body: some View {
        VStack(spacing: 6) {
            ZStack(alignment: .bottomTrailing) {
                Avatar(
                    path: avatar,
                    size: 48,
                    radius: isGroup ? 10 : 24,
                    circle: !isGroup,
                    group: isGroup
                )
                if selected {
                    Circle()
                        .fill(ShareSheetTheme.wechatGreen)
                        .frame(width: 18, height: 18)
                        .overlay {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .overlay(Circle().stroke(C.pageBg, lineWidth: 2))
                        .offset(x: 3, y: 3)
                }
            }

            Text(name)
                .font(pf(11, selected ? .medium : .regular))
                .foregroundStyle(C.label)
                .lineLimit(1)
                .frame(width: 62)
        }
        .contentShape(Rectangle())
    }
}

struct StarForwardTargetRow: View {
    let name: String
    let subtitle: String
    let avatar: String
    let isGroup: Bool
    let selected: Bool
    var selecting: Bool = true
    var loading: Bool = false
    var countBadge: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            Avatar(path: avatar,
                   size: 48,
                   radius: isGroup ? 10 : 24,
                   circle: !isGroup,
                   group: isGroup)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(name)
                        .font(pf(16))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    if let countBadge, !countBadge.isEmpty {
                        Text(countBadge)
                            .font(pf(10.5))
                            .foregroundStyle(C.subLabel)
                    }
                }
                Text(subtitle)
                    .font(pf(12.5))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if loading {
                ProgressView()
                    .tint(ShareSheetTheme.wechatGreen)
                    .scaleEffect(0.82)
                    .frame(width: 28, height: 28)
            } else if selecting {
                SelectionCheck(
                    selected: selected,
                    size: 22,
                    tint: ShareSheetTheme.wechatGreen
                )
            } else {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(C.subLabel)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(C.controlSurface))
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 64)
        .background(C.cardBg)
        .contentShape(Rectangle())
    }
}

struct StarForwardEmpty: View {
    let text: String

    var body: some View {
        Text(text)
            .font(pf(14))
            .foregroundStyle(C.subLabel)
            .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 54)
    }
}
