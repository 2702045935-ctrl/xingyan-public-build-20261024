import SwiftUI

struct StarPayMoneyIcon: View {
    let size: CGFloat

    private let lightGold = Color(red: 1.00, green: 0.86, blue: 0.32)
    private let richGold = Color(red: 1.00, green: 0.66, blue: 0.02)
    private let deepGold = Color(red: 0.72, green: 0.37, blue: 0.00)
    private let engravedInk = Color(red: 0.35, green: 0.17, blue: 0.00)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [lightGold, richGold, deepGold],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white.opacity(0.50), lightGold, richGold],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: size * 0.42
                    )
                )
                .overlay {
                    Circle()
                        .stroke(deepGold.opacity(0.70), lineWidth: size * 0.045)
                }
                .padding(size * 0.17)

            Text("¥")
                .font(.system(size: size * 0.48, weight: .black, design: .rounded))
                .foregroundStyle(engravedInk)
                .shadow(color: Color.white.opacity(0.38), radius: 0, y: 0.6)

            Capsule()
                .fill(Color.white.opacity(0.30))
                .frame(width: size * 0.44, height: size * 0.075)
                .rotationEffect(.degrees(-22))
                .offset(x: -size * 0.10, y: -size * 0.31)
        }
        .frame(width: size, height: size)
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .stroke(Color.white.opacity(0.42), lineWidth: 0.55)
        }
        .shadow(color: deepGold.opacity(0.32), radius: 2.2, y: 1.2)
        .accessibilityHidden(true)
    }
}
