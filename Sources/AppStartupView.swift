import SwiftUI
import UIKit

struct AppStartupView: View {
    let ready: Bool
    let onFinished: () -> Void

    /// Kept behind one switch so the branded launch gate can be restored
    /// later without changing the app shell.
    private static let experienceEnabled = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var minimumElapsed = false
    @State private var leaving = false
    @State private var finished = false
    @State private var entered = false
    @State private var auraDrift = false
    @State private var eyeBlink: CGFloat = 0
    @State private var eyeLookX: CGFloat = 0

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

    private var startupExperience: some View {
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

                    StartupOrbitRing(
                        size: min(geo.size.width, 390) * 0.74,
                        animate: !reduceMotion
                    )
                    .opacity(entered ? (leaving ? 0 : 1) : 0)
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .scaleEffect(auraDrift ? 1.10 : 0.94)
                .opacity(entered ? 1 : 0)
            }
            .allowsHitTesting(false)

            startupLogo
                .frame(width: 132, height: 132)
                .shadow(color: Color(hex: 0x43D8B7).opacity(0.20), radius: 22)
                .scaleEffect(
                    leaving
                        ? 1.12
                        : (entered ? 1 : 0.91)
                )
                .opacity(entered ? 1 : 0)
                .accessibilityLabel(Tr("星言"))
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .opacity(leaving ? 0 : 1)
        .allowsHitTesting(false)
        .task {
            AppBackgroundTransitionCoordinator.shared.start()
            if reduceMotion {
                entered = true
                auraDrift = true
            } else {
                withAnimation(
                    .spring(
                        response: 0.68,
                        dampingFraction: 0.82,
                        blendDuration: 0.04
                    )
                ) {
                    entered = true
                }
                withAnimation(
                    .easeOut(duration: 1.15)
                ) {
                    auraDrift = true
                }
            }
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
        .task(id: reduceMotion) {
            guard !reduceMotion else {
                withAnimation(.easeOut(duration: 0.15)) {
                    eyeBlink = 0
                    eyeLookX = 0
                }
                return
            }
            await runEyeLoops()
        }
    }

    private var startupLogo: some View {
        StartupStarMark(
            size: 132,
            blink: eyeBlink,
            lookX: eyeLookX,
            animate: !reduceMotion
        )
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

    private func runEyeLoops() async {
        async let blinking: Void = blinkLoop()
        async let glancing: Void = glanceLoop()
        _ = await (blinking, glancing)
    }

    private func blinkLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(
                nanoseconds: UInt64(
                    Double.random(in: 1.15...2.25) * 1_000_000_000
                )
            )
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.075)) {
                eyeBlink = 1
            }
            try? await Task.sleep(nanoseconds: 92_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.12)) {
                eyeBlink = 0
            }
        }
    }

    private func glanceLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 780_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.34)) {
                eyeLookX = [CGFloat(-1), 1].randomElement() ?? 1
            }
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

        withAnimation(.easeInOut(duration: 0.34)) {
            leaving = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            onFinished()
        }
    }
}

private struct StartupStarMark: View {
    let size: CGFloat
    let blink: CGFloat
    let lookX: CGFloat
    let animate: Bool

    @State private var breathe = false
    @State private var sweep = false

    var body: some View {
        ZStack {
            StartupStarShape()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0x9AF4D7),
                            Color(hex: 0x39C7A1),
                            Color(hex: 0x16795F)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    StartupStarShape()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.28),
                                    .clear,
                                    Color.black.opacity(0.13)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .overlay {
                    StartupStarShape()
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.62),
                                    Color(hex: 0x91FFE5).opacity(0.28),
                                    Color.black.opacity(0.20)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: size * 0.012
                        )
                }
                .overlay {
                    StartupStarShape()
                        .fill(
                            LinearGradient(
                                colors: [
                                    .clear,
                                    Color.white.opacity(0.46),
                                    .clear
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .offset(
                            x: sweep
                                ? size * 0.92
                                : -size * 0.92
                        )
                        .mask(StartupStarShape())
                        .blendMode(.screen)
                        .allowsHitTesting(false)
                }

            HStack(spacing: size * 0.12) {
                startupEye
                startupEye
            }
            .offset(y: size * 0.025)

            startupGlasses
                .offset(y: size * 0.022)

            Circle()
                .fill(Color.white.opacity(0.22))
                .frame(width: size * 0.055, height: size * 0.055)
                .offset(x: -size * 0.25, y: -size * 0.24)
        }
        .frame(width: size, height: size)
        .scaleEffect(breathe ? 1.012 : 0.988)
        .shadow(color: Color(hex: 0x3BDFC0).opacity(0.30),
                radius: size * 0.14,
                y: size * 0.055)
        .onAppear {
            guard animate else { return }
            withAnimation(
                .easeOut(duration: 0.72)
            ) {
                breathe = true
            }
            withAnimation(
                .easeInOut(duration: 0.95)
                    .delay(0.10)
            ) {
                sweep = true
            }
        }
        .accessibilityHidden(true)
    }

    private var startupEye: some View {
        RoundedRectangle(cornerRadius: size * 0.036,
                         style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(hex: 0x163B34),
                        Color(hex: 0x08231F)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: size * 0.075,
                   height: size * 0.112)
            .scaleEffect(y: max(0.10, 1 - blink * 0.92))
            .overlay(alignment: .topLeading) {
                Circle()
                    .fill(Color.white.opacity(0.82))
                    .frame(width: size * 0.022,
                           height: size * 0.022)
                    .offset(x: size * 0.015,
                            y: size * 0.018)
                    .opacity(blink > 0.72 ? 0 : 1)
            }
            .offset(x: lookX * size * 0.010)
    }

    private var startupGlasses: some View {
        HStack(spacing: size * 0.032) {
            startupLens
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0xF5D98A),
                            Color(hex: 0xA77B2F)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: size * 0.070,
                       height: max(1.1, size * 0.012))
            startupLens
        }
        .overlay {
            HStack {
                Capsule()
                    .fill(Color(hex: 0xD5AD58).opacity(0.72))
                    .frame(width: size * 0.035, height: max(1, size * 0.010))
                    .offset(x: -size * 0.185)
                Spacer()
                Capsule()
                    .fill(Color(hex: 0xD5AD58).opacity(0.72))
                    .frame(width: size * 0.035, height: max(1, size * 0.010))
                    .offset(x: size * 0.185)
            }
            .padding(.horizontal, size * 0.16)
        }
    }

    private var startupLens: some View {
        RoundedRectangle(cornerRadius: size * 0.052,
                         style: .continuous)
            .fill(Color.black.opacity(0.10))
            .frame(width: size * 0.185,
                   height: size * 0.135)
            .overlay {
                RoundedRectangle(cornerRadius: size * 0.052,
                                 style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color(hex: 0xFFE6A1),
                                Color(hex: 0xA87B2E)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: max(1.1, size * 0.014)
                    )
            }
            .overlay(alignment: .topLeading) {
                Capsule()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: size * 0.075,
                           height: max(1.2, size * 0.012))
                    .rotationEffect(.degrees(-24))
                    .offset(x: size * 0.032, y: size * 0.025)
            }
    }
}

private struct StartupOrbitRing: View {
    let size: CGFloat
    let animate: Bool

    @State private var rotated = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(
                    Color.white.opacity(0.065),
                    lineWidth: 0.8
                )
            Circle()
                .trim(from: 0.06, to: 0.32)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color(hex: 0x9AF4D7).opacity(0),
                            Color(hex: 0x9AF4D7).opacity(0.82),
                            Color.white.opacity(0.16)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(
                        lineWidth: 1.35,
                        lineCap: .round
                    )
                )
                .rotationEffect(
                    .degrees(rotated ? 86 : -18)
                )
            Circle()
                .trim(from: 0.55, to: 0.72)
                .stroke(
                    Color(hex: 0x74B8FF).opacity(0.34),
                    style: StrokeStyle(
                        lineWidth: 0.8,
                        lineCap: .round
                    )
                )
                .rotationEffect(
                    .degrees(rotated ? -58 : 16)
                )
        }
        .frame(width: size, height: size)
        .onAppear {
            guard animate else { return }
            withAnimation(
                .easeOut(duration: 1.25)
            ) {
                rotated = true
            }
        }
        .allowsHitTesting(false)
    }
}

private struct StartupStarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) * 0.48
        let inner = outer * 0.36
        let points = [
            CGPoint(x: center.x, y: center.y - outer),
            CGPoint(x: center.x + inner, y: center.y - inner),
            CGPoint(x: center.x + outer * 0.84, y: center.y),
            CGPoint(x: center.x + inner, y: center.y + inner),
            CGPoint(x: center.x, y: center.y + outer),
            CGPoint(x: center.x - inner, y: center.y + inner),
            CGPoint(x: center.x - outer * 0.84, y: center.y),
            CGPoint(x: center.x - inner, y: center.y - inner)
        ]
        var path = Path()
        path.move(to: points[0])
        for index in 0..<points.count {
            let p0 = points[(index - 1 + points.count) % points.count]
            let p1 = points[index]
            let p2 = points[(index + 1) % points.count]
            let p3 = points[(index + 2) % points.count]
            let c1 = CGPoint(
                x: p1.x + (p2.x - p0.x) / 6,
                y: p1.y + (p2.y - p0.y) / 6
            )
            let c2 = CGPoint(
                x: p2.x - (p3.x - p1.x) / 6,
                y: p2.y - (p3.y - p1.y) / 6
            )
            path.addCurve(to: p2, control1: c1, control2: c2)
        }
        path.closeSubpath()
        return path
    }
}
