import SwiftUI

struct StarPayMoneyIcon: View {
    let size: CGFloat

    private let graphiteHighlight = Color(hex: 0x35353A)
    private let graphite = Color(hex: 0x19191C)
    private let graphiteDepth = Color(hex: 0x08080A)
    private let premiumInk = Color(hex: 0xF5F5F7)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            graphiteHighlight,
                            graphite,
                            graphiteDepth
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.18),
                            Color(hex: 0x28282D),
                            graphiteDepth
                        ],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: size * 0.42
                    )
                )
                .overlay {
                    Circle()
                        .stroke(
                            Color.white.opacity(0.16),
                            lineWidth: size * 0.040
                        )
                }
                .padding(size * 0.17)

            Text("¥")
                .font(.system(size: size * 0.48, weight: .black, design: .rounded))
                .foregroundStyle(premiumInk)
                .shadow(color: Color.black.opacity(0.72), radius: 0.8, y: 0.7)

            Capsule()
                .fill(Color.white.opacity(0.14))
                .frame(width: size * 0.44, height: size * 0.075)
                .rotationEffect(.degrees(-22))
                .offset(x: -size * 0.10, y: -size * 0.31)
        }
        .frame(width: size, height: size)
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.28),
                            Color.white.opacity(0.07)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.6
                )
        }
        .shadow(color: Color.black.opacity(0.26), radius: 2.4, y: 1.2)
        .accessibilityHidden(true)
    }
}
