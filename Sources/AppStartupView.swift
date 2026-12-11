import SwiftUI
import UIKit

struct AppStartupView: View {
    let ready: Bool
    let onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var minimumElapsed = false
    @State private var leaving = false
    @State private var finished = false

    var body: some View {
        ZStack {
            Color.black

            GeometryReader { geo in
                ZStack {
                    aura(
                        color: Color(hex: 0x4AD9C1),
                        opacity: 0.20,
                        size: min(geo.size.width, 390) * 0.88
                    )
                    .offset(
                        x: -geo.size.width * 0.20,
                        y: -geo.size.height * 0.10
                    )

                    aura(
                        color: Color(hex: 0x579BFF),
                        opacity: 0.17,
                        size: min(geo.size.width, 390) * 0.74
                    )
                    .offset(
                        x: geo.size.width * 0.28,
                        y: -geo.size.height * 0.01
                    )

                    aura(
                        color: Color(hex: 0xF0B85D),
                        opacity: 0.13,
                        size: min(geo.size.width, 390) * 0.66
                    )
                    .offset(
                        x: geo.size.width * 0.03,
                        y: geo.size.height * 0.12
                    )

                    aura(
                        color: Color(hex: 0xFF879C),
                        opacity: 0.09,
                        size: min(geo.size.width, 390) * 0.52
                    )
                    .offset(
                        x: -geo.size.width * 0.28,
                        y: geo.size.height * 0.11
                    )
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .allowsHitTesting(false)

            startupLogo
                .frame(width: 120, height: 120)
                .shadow(color: Color(hex: 0x43D8B7).opacity(0.20), radius: 22)
                .accessibilityLabel(Tr("星言"))
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .opacity(leaving ? 0 : 1)
        .allowsHitTesting(false)
        .task {
            try? await Task.sleep(nanoseconds: 420_000_000)
            guard !Task.isCancelled else { return }
            minimumElapsed = true
            dismissIfReady()

            // 网络启动不能无限挡住首屏；给 boot 留出足够时间后仍要进入应用。
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }
            dismiss()
        }
        .onChange(of: ready) { _ in
            dismissIfReady()
        }
    }

    @ViewBuilder
    private var startupLogo: some View {
        if let image = UIImage(named: "LaunchLogo") {
            Image(uiImage: image)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
        } else if let icon = AppIconImage.image {
            Image(uiImage: icon)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        } else {
            Circle()
                .fill(Color(hex: 0x20C997))
                .overlay {
                    Image(systemName: "sparkles")
                        .font(.system(size: 42, weight: .semibold))
                        .foregroundStyle(.white)
                }
        }
    }

    private func aura(color: Color, opacity: Double, size: CGFloat) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [color.opacity(opacity), color.opacity(0)],
                    center: .center,
                    startRadius: 0,
                    endRadius: size * 0.5
                )
            )
            .frame(width: size, height: size)
    }

    @MainActor
    private func dismissIfReady() {
        guard ready, minimumElapsed else { return }
        dismiss()
    }

    @MainActor
    private func dismiss() {
        guard !finished else { return }
        finished = true

        if reduceMotion {
            leaving = true
            onFinished()
            return
        }

        withAnimation(.easeOut(duration: 0.24)) {
            leaving = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            onFinished()
        }
    }
}
