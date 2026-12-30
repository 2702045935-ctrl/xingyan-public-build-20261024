import SwiftUI
import UIKit

struct AppStartupView: View {
    let ready: Bool
    let onFinished: () -> Void

    private static let experienceEnabled = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var minimumElapsed = false
    @State private var entered = false
    @State private var settled = false
    @State private var sweeping = false
    @State private var pulsing = false
    @State private var leaving = false
    @State private var finished = false

    var body: some View {
        if Self.experienceEnabled {
            startupExperience
        } else {
            Color.clear
                .frame(width: 0, height: 0)
                .onAppear {
                    onFinished()
                }
        }
    }

    /// X-style launch: keep the native launch emblem continuous, add one
    /// restrained lift, a single monochrome gleam and an annular pulse, then
    /// hand straight over to the first app frame. Nothing loops.
    private var startupExperience: some View {
        ZStack {
            Color.black

            StartupLaunchHalo(active: pulsing)
                .frame(width: 286, height: 286)
                .allowsHitTesting(false)

            ZStack {
                Image("LaunchLogo")
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(width: 108, height: 108)
                    .overlay {
                        StartupLaunchGleam(progress: sweeping ? 1 : 0)
                            .mask {
                                Image("LaunchLogo")
                                    .resizable()
                                    .interpolation(.high)
                                    .scaledToFit()
                                    .frame(width: 108, height: 108)
                            }
                            .allowsHitTesting(false)
                    }
                    .shadow(
                        color: Color.white.opacity(entered ? 0.12 : 0),
                        radius: 18
                    )

                StartupLaunchPulse(progress: pulsing ? 1 : 0)
                    .frame(width: 164, height: 164)
                    .allowsHitTesting(false)
            }
            .scaleEffect(
                leaving
                    ? 1.10
                    : (entered && !settled ? 1.045 : 1)
            )
            .opacity(leaving ? 0 : 1)
            .accessibilityLabel(Tr("星言"))
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .compositingGroup()
        .opacity(leaving ? 0 : 1)
        .allowsHitTesting(false)
        .task {
            AppBackgroundTransitionCoordinator.shared.start()
            if reduceMotion {
                entered = true
                settled = true
                sweeping = true
                pulsing = true
            } else {
                withAnimation(
                    .interactiveSpring(
                        response: 0.40,
                        dampingFraction: 0.78,
                        blendDuration: 0.02
                    )
                ) {
                    entered = true
                }
                withAnimation(
                    .easeInOut(duration: 0.88)
                        .delay(0.05)
                ) {
                    sweeping = true
                }
                withAnimation(
                    .easeOut(duration: 0.92)
                ) {
                    pulsing = true
                }
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 190_000_000)
                    guard !Task.isCancelled else { return }
                    withAnimation(
                        .interactiveSpring(
                            response: 0.34,
                            dampingFraction: 0.86,
                            blendDuration: 0.02
                        )
                    ) {
                        settled = true
                    }
                }
            }

            try? await Task.sleep(nanoseconds: 420_000_000)
            guard !Task.isCancelled else { return }
            minimumElapsed = true
            dismissIfReady()

            // Never let a slow network hold the app behind the opening mark.
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }
            dismiss()
        }
        .onChange(of: ready) { _ in
            dismissIfReady()
        }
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

        withAnimation(
            .timingCurve(
                0.22,
                0.82,
                0.20,
                1,
                duration: 0.42
            )
        ) {
            leaving = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.43) {
            onFinished()
        }
    }
}

private struct StartupLaunchHalo: View {
    let active: Bool

    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [
                        Color.white.opacity(active ? 0.075 : 0),
                        Color.white.opacity(active ? 0.022 : 0),
                        .clear
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: 143
                )
            )
            .scaleEffect(active ? 1.12 : 0.84)
            .opacity(active ? 1 : 0)
    }
}

private struct StartupLaunchPulse: View {
    let progress: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(
                    Color.white.opacity(0.22),
                    lineWidth: 0.75
                )
                .scaleEffect(0.68 + progress * 0.42)
                .opacity(0.46 * (1 - progress))
            Circle()
                .stroke(
                    Color.white.opacity(0.11),
                    lineWidth: 0.6
                )
                .scaleEffect(0.54 + progress * 0.34)
                .opacity(0.32 * (1 - progress))
        }
        .compositingGroup()
    }
}

private struct StartupLaunchGleam: View {
    let progress: CGFloat

    var body: some View {
        LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: Color.white.opacity(0.78), location: 0.48),
                .init(color: Color.white.opacity(0.18), location: 0.68),
                .init(color: .clear, location: 1)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(width: 44, height: 132)
        .rotationEffect(.degrees(24))
        .offset(x: -96 + progress * 192)
        .blendMode(.screen)
    }
}
