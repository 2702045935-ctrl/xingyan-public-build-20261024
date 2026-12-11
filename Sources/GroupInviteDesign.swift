import SwiftUI

enum GroupInviteVisual {
    static let accent = Color(hex: 0x19B978)
    static let accentDeep = Color(hex: 0x087B58)
    static let pageFill = Color.dyn(0xF3F7F5, 0x101815)
}

struct GroupInviteHero: View {
    let kicker: String
    let title: String
    let subtitle: String
    let symbol: String
    var badge: String = ""

    var body: some View {
        HStack(spacing: 15) {
            ZStack {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(.white.opacity(0.13))
                Image(systemName: symbol)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 56, height: 56)
            .overlay {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .stroke(.white.opacity(0.13), lineWidth: 0.7)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(kicker)
                    .font(pf(10, .semibold))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.48))
                Text(title)
                    .font(pf(21, .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(subtitle)
                    .font(pf(11.5, .medium))
                    .foregroundStyle(.white.opacity(0.64))
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if !badge.isEmpty {
                Text(badge)
                    .font(pf(10.5, .semibold))
                    .foregroundStyle(.white.opacity(0.86))
                    .padding(.horizontal, 9)
                    .frame(height: 25)
                    .background(.white.opacity(0.10), in: Capsule())
            }
        }
        .padding(16)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x174A3E),
                                     Color(hex: 0x0F211C)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Circle()
                    .fill(GroupInviteVisual.accent.opacity(0.23))
                    .frame(width: 150, height: 150)
                    .blur(radius: 44)
                    .offset(x: 124, y: -72)
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .stroke(.white.opacity(0.10), lineWidth: 0.7)
            }
        }
        .shadow(color: .black.opacity(0.15), radius: 18, y: 9)
    }
}

struct GroupInvitePrimaryButton: View {
    let title: String
    var busy = false
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if busy {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.72)
                } else {
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                }
                Text(title)
                    .font(pf(15.5, .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                LinearGradient(
                    colors: enabled
                        ? [GroupInviteVisual.accent, GroupInviteVisual.accentDeep]
                        : [C.subLabel.opacity(0.46), C.subLabel.opacity(0.30)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 15, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .stroke(.white.opacity(enabled ? 0.15 : 0.05),
                            lineWidth: 0.7)
            }
            .shadow(color: enabled
                    ? GroupInviteVisual.accent.opacity(0.28)
                    : .clear,
                    radius: 12, y: 6)
        }
        .buttonStyle(.plain)
        .disabled(!enabled || busy)
    }
}
