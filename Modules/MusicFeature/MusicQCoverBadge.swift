import SwiftUI

struct MusicQCoverBadge: View {
    let playing: Bool
    let primary: Color
    let secondary: Color
    let highlight: Color
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                primary.opacity(0.26),
                                secondary.opacity(0.10),
                                .clear
                            ],
                            center: .center,
                            startRadius: 2,
                            endRadius: 29
                        )
                    )

                Image(systemName: "music.note")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [highlight, primary, secondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: primary.opacity(0.62),
                            radius: 4,
                            y: 2)
                    .shadow(color: .black.opacity(0.20),
                            radius: 2,
                            y: 1)

                HStack(spacing: 4) {
                    Circle().fill(Color(hex: 0x17251F)).frame(width: 2.2, height: 2.2)
                    Circle().fill(Color(hex: 0x17251F)).frame(width: 2.2, height: 2.2)
                }
                .offset(x: -5, y: 8)

                Capsule()
                    .fill(Color(hex: 0x17251F).opacity(0.78))
                    .frame(width: 7, height: 1.2)
                    .offset(x: -5, y: 12)

                if playing {
                    Image(systemName: "sparkle")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white.opacity(0.92))
                        .offset(x: 21, y: -18)
                }
            }
            .frame(width: 58, height: 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(playing ? Tr("暂停") : Tr("播放"))
    }
}
