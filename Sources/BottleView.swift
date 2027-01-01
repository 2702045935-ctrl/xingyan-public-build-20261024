import SwiftUI

struct BottlePageView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.deviceNavigationTab) private var deviceNavigationTab

    @State private var total = 0
    @State private var showThrow = false
    @State private var picking = false
    @State private var picked: API.APIBottle?
    @State private var emptyNote = ""

    @State private var fx = 0

    @State private var fxAt = Date()

    private var usesLandscapeRailBack: Bool {
        deviceNavigationTab != nil
            && DeviceAdaptiveCapabilities.isLandscapeRailReturnAvailable
    }

    var body: some View {
        ZStack {
            BottleSea(mode: fx, actionAt: fxAt, active: scenePhase == .active)
                .ignoresSafeArea()

            LinearGradient(
                stops: [
                    .init(color: Color.black.opacity(0.44), location: 0),
                    .init(color: .clear, location: 0.28),
                    .init(color: .clear, location: 0.58),
                    .init(color: Color(hex: 0x021021).opacity(0.72), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                header
                statusChip
                    .padding(.top, 12)

                Spacer(minLength: 0)

                if let b = picked {
                    bottleLetter(b)
                        .padding(.horizontal, 22)
                        .padding(.bottom, 18)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if !emptyNote.isEmpty {
                    Text(emptyNote)
                        .font(pf(12.5, .medium))
                        .foregroundColor(.white.opacity(0.78))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                        .padding(.bottom, 14)
                        .transition(.opacity)
                }

                pickDock
            }
        }
        .background(Color(hex: 0x020A17).ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .statusBar(hidden: true)
        .deviceLandscapeBackDock(
            tab: deviceNavigationTab,
            enabled: usesLandscapeRailBack,
            action: { dismiss() }
        )
        .task {
            total = await API.shared.bottleCount()
            netOK = total > 0

            AppLog.error("漂流瓶", "打开页面，海里数量=" + String(total))
        }
        .sheet(isPresented: $showThrow) {
            ThrowBottleSheet { t in

                fxAt = Date()
                fx = 1
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                try? await Task.sleep(nanoseconds: 900_000_000)
                let ok = await API.shared.throwBottle(text: t)
                if ok {
                    total += 1
                    emptyNote = ""
                    app.show(Tr("瓶子已经扔进海里"))
                }
                fx = 0
                return ok
            }
            .environmentObject(app)
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.84), value: picked)
    }

    private var header: some View {
        HStack(spacing: 10) {
            if !usesLandscapeRailBack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Color.black.opacity(0.22), in: Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 0.7))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("返回"))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(Tr("漂流瓶"))
                    .font(pf(20, .semibold))
                    .foregroundColor(.white)
                Text(Tr("让心事顺着海流走"))
                    .font(pf(11.5))
                    .foregroundColor(.white.opacity(0.58))
            }

            Spacer(minLength: 0)

            Button { showThrow = true } label: {
                Label(Tr("写一封"), systemImage: "square.and.pencil")
                    .font(pf(13, .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 13)
                    .frame(height: 38)
                    .background(Color.white.opacity(0.12), in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.20), lineWidth: 0.7))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, max(10, L.safeTop + 6))
    }

    private var statusChip: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(Color(hex: 0x78E7D5))
                .frame(width: 5, height: 5)
                .shadow(color: Color(hex: 0x78E7D5).opacity(0.75), radius: 4)
            Text(total > 0
                 ? Tr("\(total) 个瓶子正在海面漂流")
                 : Tr("海面很安静，写下第一封吧"))
                .font(pf(12, .medium))
                .foregroundColor(.white.opacity(0.78))
        }
        .padding(.horizontal, 12)
        .frame(height: 30)
        .background(Color.black.opacity(0.22), in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 0.6))
    }

    private func bottleLetter(_ b: API.APIBottle) -> some View {
        let ink = Color(hex: 0x342D24)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "waterbottle.fill")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(Color(hex: 0x1D7890))
                    .frame(width: 34, height: 34)
                    .background(Color(hex: 0xD6ECE9), in: Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text((b.fromName ?? "").isEmpty ? Tr("海面上的陌生人") : (b.fromName ?? ""))
                        .font(pf(14, .semibold))
                        .foregroundColor(ink)
                    Text(shortTime(b.at ?? ""))
                        .font(pf(11.5))
                        .foregroundColor(ink.opacity(0.52))
                }

                Spacer(minLength: 8)

                Button { picked = nil } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(ink.opacity(0.55))
                        .frame(width: 30, height: 30)
                        .background(ink.opacity(0.06), in: Circle())
                }
                .buttonStyle(.plain)
            }

            Rectangle().fill(ink.opacity(0.12)).frame(height: 0.7)

            Text(b.text)
                .font(pf(16.5))
                .foregroundColor(ink)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 5) {
                Image(systemName: "water.waves")
                    .font(.system(size: 11, weight: .medium))
                Text(Tr("从海面上捞起"))
                    .font(pf(11.5, .medium))
            }
            .foregroundColor(ink.opacity(0.45))
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color(hex: 0xFFFAF0),
                         Color(hex: 0xF7F0DF),
                         Color(hex: 0xE8DECB)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.54), lineWidth: 0.8)
        }
        .shadow(color: .black.opacity(0.32), radius: 24, y: 12)
    }

    private var pickDock: some View {
        VStack(spacing: 10) {
            Text(pickerHint)
                .font(pf(11.5, .medium))
                .foregroundColor(.white.opacity(0.56))

            Button {
                Task { await pick() }
            } label: {
                HStack(spacing: 9) {
                    if picking {
                        ProgressView().tint(.white).scaleEffect(0.82)
                    } else {
                        Image(systemName: "water.waves.and.arrow.down")
                            .font(.system(size: 17, weight: .semibold))
                    }
                    Text(picking ? Tr("正在听海面的声音…")
                                 : (picked == nil ? Tr("捞一个漂流瓶") : Tr("再捞一个")))
                        .font(pf(16.5, .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    LinearGradient(
                        colors: [Color(hex: 0x50D8E8), Color(hex: 0x1979D8)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: Capsule(style: .continuous)
                )
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(Color.white.opacity(0.28), lineWidth: 0.8)
                }
                .shadow(color: Color(hex: 0x1677D1).opacity(0.48),
                        radius: 18, y: 8)
            }
            .buttonStyle(.plain)
            .disabled(picking)
        }
        .padding(.horizontal, 24)
        .padding(.top, 10)
        .padding(.bottom, max(24, L.safeBottom + 12))
    }

    private var pickerHint: String {
        if picked != nil { return Tr("每只瓶子都可能改变今天") }
        if total == 0 { return Tr("写一封放进海里，等一个人捡到") }
        return Tr("轻点按钮，听一段陌生人的心事")
    }

    private func pick() async {
        picking = true
        emptyNote = ""
        picked = nil

        fxAt = Date()
        fx = 2
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let r = await API.shared.pickBottle()
        try? await Task.sleep(nanoseconds: 500_000_000)
        fx = 0
        total = r.total
        netOK = total > 0 || r.bottle != nil
        picking = false
        if let b = r.bottle {
            AppLog.error("漂流瓶", "捞到了 " + b.id + "（海里 " + String(total) + " 个）")
            withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) { picked = b }
        } else {
            AppLog.error("漂流瓶", "捞到空的（total=" + String(total) + "，netOK=" + (netOK ? "1" : "0") + "）")

            if total == 0 && !netOK {
                emptyNote = Tr("连不上服务器（捞不出来）—— 检查一下网络，或稍后再试")
            } else {
                emptyNote = Tr("海里暂时没有别人的瓶子，先扔一个吧")
            }
        }
    }

    @State private var netOK = false

    private func shortTime(_ at: String) -> String {

        let f = ISO8601DateFormatter()
        guard let d = f.date(from: at) else { return "" }
        let o = DateFormatter()
        o.dateFormat = "MM-dd HH:mm"
        return o.string(from: d)
    }
}

struct BottleSea: View {

    var mode: Int

    var actionAt: Date
    var active: Bool

    @State private var ripples: [Date] = []

    private func clamp01(_ x: Double) -> Double { max(0, min(1, x)) }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0,
                                paused: !active)) { ctx in
            let now = ctx.date
            let t = now.timeIntervalSinceReferenceDate
            Canvas(
                opaque: false,
                colorMode: .linear,
                rendersAsynchronously: true
            ) { g, size in
                drawSea(&g, size, t)
                drawRipples(&g, size, now)
                drawBottle(&g, size, t, now)
            }
        }

        .onChange(of: actionAt) { _ in
            ripples.append(Date())
            if ripples.count > 6 { ripples.removeFirst(ripples.count - 6) }
        }
    }

    private func drawSea(_ g: inout GraphicsContext, _ size: CGSize, _ t: Double) {

        let horizon = size.height * 0.36

        g.fill(Path(CGRect(origin: .zero, size: size)),
               with: .linearGradient(Gradient(colors: [Color(hex: 0x050B1A),
                                                       Color(hex: 0x0A1B36),
                                                       Color(hex: 0x123A63),
                                                       Color(hex: 0x1E5A8C)]),
                                     startPoint: .zero,
                                     endPoint: CGPoint(x: 0, y: horizon)))

        for i in 0..<24 {
            let fx = Double((i * 37) % 100) / 100.0
            let fy = Double((i * 61) % 34) / 100.0
            let r = 0.9 + Double((i * 13) % 10) / 10.0 * 1.1
            let tw = 0.5 + 0.5 * sin(t * 0.9 + Double(i) * 1.7)
            let rect = CGRect(x: CGFloat(fx) * size.width, y: CGFloat(fy) * size.height,
                              width: CGFloat(r), height: CGFloat(r))
            g.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.18 + 0.34 * tw)))
        }

        let moon = CGPoint(x: size.width * 0.78, y: size.height * 0.13)
        g.fill(Path(ellipseIn: CGRect(x: moon.x - 78, y: moon.y - 78, width: 156, height: 156)),
               with: .radialGradient(Gradient(colors: [Color(hex: 0xFFF2D0).opacity(0.26), Color.clear]),
                                     center: moon, startRadius: 8, endRadius: 78))
        g.fill(Path(ellipseIn: CGRect(x: moon.x - 13, y: moon.y - 13, width: 26, height: 26)),
               with: .color(Color(hex: 0xFFF7E6).opacity(0.94)))

        g.fill(Path(CGRect(x: 0, y: horizon, width: size.width, height: size.height - horizon)),
               with: .linearGradient(Gradient(colors: [Color(hex: 0x1C5FA0),
                                                       Color(hex: 0x0A2B52),
                                                       Color(hex: 0x04132A)]),
                                     startPoint: CGPoint(x: 0, y: horizon),
                                     endPoint: CGPoint(x: 0, y: size.height)))

        g.fill(Path(CGRect(x: moon.x - 30, y: horizon, width: 60, height: size.height - horizon)),
               with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF2D0).opacity(0.18),
                                                       Color(hex: 0xFFF2D0).opacity(0.05),
                                                       Color.clear]),
                                     startPoint: CGPoint(x: 0, y: horizon),
                                     endPoint: CGPoint(x: 0, y: size.height * 0.92)))

        for layer in 0..<3 {
            let l = Double(layer)
            let amp = 5.0 + l * 4.5
            let speed = (0.34 + l * 0.20) * (layer % 2 == 0 ? 1 : -1)
            let yBase = Double(size.height) * (0.40 + l * 0.10)
            var path = Path()
            path.move(to: CGPoint(x: 0, y: yBase))
            var x: CGFloat = 0
            while x <= size.width {
                let xd = Double(x)
                let y = yBase
                    + sin(xd / 92.0 + t * speed + l) * amp
                    + sin(xd / 37.0 - t * speed * 1.5) * amp * 0.42
                path.addLine(to: CGPoint(x: x, y: y))
                x += 14
            }
            path.addLine(to: CGPoint(x: size.width, y: size.height))
            path.addLine(to: CGPoint(x: 0, y: size.height))
            path.closeSubpath()
            g.fill(path, with: .color(Color(hex: 0x1C5FA0)
                .opacity(0.34 + l * 0.17)))
        }

        let haze = CGRect(
            x: 0,
            y: horizon - 18,
            width: size.width,
            height: 46
        )
        g.fill(
            Path(haze),
            with: .linearGradient(
                Gradient(colors: [
                    Color(hex: 0x8DB8DD).opacity(0),
                    Color(hex: 0x8DB8DD).opacity(0.10),
                    Color(hex: 0x8DB8DD).opacity(0)
                ]),
                startPoint: CGPoint(x: 0, y: haze.minY),
                endPoint: CGPoint(x: 0, y: haze.maxY)
            )
        )

        for index in 0..<9 {
            let width = size.width * (0.20 + CGFloat(index) * 0.055)
            let y = horizon + CGFloat(16 + index * 15)
            let drift = sin(t * 0.42 + Double(index)) * 7
            let rect = CGRect(
                x: moon.x - width / 2 + CGFloat(drift),
                y: y,
                width: width,
                height: 1.1
            )
            g.fill(
                Path(roundedRect: rect, cornerRadius: 0.55),
                with: .color(
                    Color(hex: 0xFFF2D0)
                        .opacity(0.20 - Double(index) * 0.014)
                )
            )
        }
    }

    private func drawRipples(_ g: inout GraphicsContext, _ size: CGSize, _ now: Date) {
        let cx = size.width / 2
        let cy = size.height * 0.66
        for r in ripples {
            let age = now.timeIntervalSince(r)
            guard age >= 0, age < 2.0 else { continue }
            let p = age / 2.0
            for k in 0..<2 {
                let pk = clamp01((p - Double(k) * 0.18) / (1 - 0.18 * Double(k)))
                let w = 40 + pk * 165
                let rect = CGRect(x: cx - w, y: cy - w * 0.30, width: w * 2, height: w * 0.60)
                g.stroke(Path(ellipseIn: rect),
                         with: .color(Color.white.opacity((1 - pk) * 0.34)),
                         lineWidth: 1.4)
            }
        }
    }

    private func drawBottle(_ g: inout GraphicsContext, _ size: CGSize, _ t: Double, _ now: Date) {

        let baseX = size.width / 2
        let baseY = size.height * 0.60

        var dx: Double = sin(t * 0.62) * 10
        var dy: Double = sin(t * 0.95) * 7
        var rot: Double = sin(t * 0.72) * 7
        var alpha: Double = 1

        if mode == 1 {
            let p = clamp01(now.timeIntervalSince(actionAt) / 0.95)
            dx += p * 46
            dy -= sin(p * Double.pi) * 148
            rot += p * 540
            alpha = 1 - clamp01((p - 0.72) / 0.28) * 0.85
        } else if mode == 2 {
            let p = clamp01(now.timeIntervalSince(actionAt) / 0.9)
            dy += (1 - p) * 40
            rot += (1 - p) * -14
            alpha = 0.35 + p * 0.65
        }

        var ctx = g
        ctx.translateBy(x: baseX + dx, y: baseY + dy)
        ctx.rotate(by: .degrees(rot))
        ctx.opacity = alpha

        let w: CGFloat = 56
        ctx.fill(
            Path(ellipseIn: CGRect(
                x: -w * 1.18,
                y: -82,
                width: w * 2.36,
                height: 196
            )),
            with: .radialGradient(
                Gradient(colors: [
                    Color(hex: 0x9FE0FF).opacity(0.20),
                    Color(hex: 0x4DAECC).opacity(0.08),
                    Color.clear
                ]),
                center: .zero,
                startRadius: 5,
                endRadius: w * 1.15
            )
        )

        ctx.fill(
            Path(ellipseIn: CGRect(
                x: -34,
                y: 42,
                width: 68,
                height: 14
            )),
            with: .radialGradient(
                Gradient(colors: [
                    Color(hex: 0x0B2949).opacity(0.60),
                    Color.clear
                ]),
                center: CGPoint(x: 0, y: 49),
                startRadius: 2,
                endRadius: 35
            )
        )

        var glass = Path()
        glass.move(to: CGPoint(x: -16, y: -38))
        glass.addCurve(
            to: CGPoint(x: -7, y: -49),
            control1: CGPoint(x: -13, y: -41),
            control2: CGPoint(x: -9, y: -45)
        )
        glass.addLine(to: CGPoint(x: -7, y: -62))
        glass.addLine(to: CGPoint(x: 7, y: -62))
        glass.addLine(to: CGPoint(x: 7, y: -49))
        glass.addCurve(
            to: CGPoint(x: 16, y: -38),
            control1: CGPoint(x: 9, y: -45),
            control2: CGPoint(x: 13, y: -41)
        )
        glass.addCurve(
            to: CGPoint(x: 24, y: -16),
            control1: CGPoint(x: 20, y: -31),
            control2: CGPoint(x: 24, y: -25)
        )
        glass.addLine(to: CGPoint(x: 24, y: 35))
        glass.addCurve(
            to: CGPoint(x: 14, y: 49),
            control1: CGPoint(x: 24, y: 45),
            control2: CGPoint(x: 20, y: 49)
        )
        glass.addLine(to: CGPoint(x: -14, y: 49))
        glass.addCurve(
            to: CGPoint(x: -24, y: 35),
            control1: CGPoint(x: -20, y: 49),
            control2: CGPoint(x: -24, y: 45)
        )
        glass.addLine(to: CGPoint(x: -24, y: -16))
        glass.addCurve(
            to: CGPoint(x: -16, y: -38),
            control1: CGPoint(x: -24, y: -25),
            control2: CGPoint(x: -20, y: -31)
        )
        glass.closeSubpath()

        ctx.fill(
            glass,
            with: .linearGradient(
                Gradient(colors: [
                    Color.white.opacity(0.34),
                    Color(hex: 0xC9F2FF).opacity(0.17),
                    Color(hex: 0x78BCD9).opacity(0.12),
                    Color.white.opacity(0.24)
                ]),
                startPoint: CGPoint(x: -24, y: -50),
                endPoint: CGPoint(x: 24, y: 50)
            )
        )
        ctx.stroke(
            glass,
            with: .color(Color.white.opacity(0.20)),
            lineWidth: 3.2
        )
        ctx.stroke(
            glass,
            with: .color(Color.white.opacity(0.72)),
            lineWidth: 1.1
        )

        var inside = ctx
        inside.clip(to: glass)
        inside.fill(
            Path(CGRect(x: -24, y: -34, width: 7.5, height: 75)),
            with: .linearGradient(
                Gradient(colors: [
                    Color.white.opacity(0.48),
                    Color.white.opacity(0.06)
                ]),
                startPoint: CGPoint(x: -24, y: 0),
                endPoint: CGPoint(x: -16.5, y: 0)
            )
        )
        inside.fill(
            Path(CGRect(x: -25, y: 20, width: 50, height: 30)),
            with: .color(Color(hex: 0x2E9DC1).opacity(0.10))
        )

        let paper = CGRect(x: -13, y: -13, width: 26, height: 45)
        ctx.fill(
            Path(roundedRect: paper, cornerRadius: 5,
                 style: .continuous),
            with: .linearGradient(
                Gradient(colors: [
                    Color(hex: 0xFFFCF2).opacity(0.96),
                    Color(hex: 0xE9DFC8).opacity(0.92)
                ]),
                startPoint: CGPoint(x: paper.minX, y: paper.minY),
                endPoint: CGPoint(x: paper.maxX, y: paper.maxY)
            )
        )
        for offset in stride(from: CGFloat(0), through: 24, by: 6) {
            ctx.stroke(
                Path { path in
                    path.move(to: CGPoint(x: -8, y: -4 + offset))
                    path.addLine(to: CGPoint(x: 7, y: -5 + offset))
                },
                with: .color(Color(hex: 0x8A765B).opacity(0.22)),
                lineWidth: 0.55
            )
        }

        let cork = CGRect(x: -9, y: -73, width: 18, height: 13)
        ctx.fill(
            Path(roundedRect: cork, cornerRadius: 3.2,
                 style: .continuous),
            with: .linearGradient(
                Gradient(colors: [
                    Color(hex: 0xE0B06A),
                    Color(hex: 0xA86B31)
                ]),
                startPoint: CGPoint(x: cork.minX, y: cork.minY),
                endPoint: CGPoint(x: cork.maxX, y: cork.maxY)
            )
        )

        for k in 0..<2 {
            let y = cork.minY + 3.5 + CGFloat(k) * 4
            ctx.stroke(Path { p in
                p.move(to: CGPoint(x: cork.minX + 2, y: y))
                p.addLine(to: CGPoint(x: cork.maxX - 2, y: y))
            }, with: .color(Color(hex: 0x8A5C2B).opacity(0.7)), lineWidth: 0.8)
        }

        for index in 0..<4 {
            let radius = CGFloat(1.5 + Double(index % 2))
            let bubble = CGRect(
                x: -10 + CGFloat(index) * 6,
                y: 4 + CGFloat((index * 7) % 22),
                width: radius * 2,
                height: radius * 2
            )
            ctx.fill(
                Path(ellipseIn: bubble),
                with: .color(Color.white.opacity(0.24))
            )
        }

        ctx.fill(
            Path(roundedRect: CGRect(
                x: 15,
                y: -14,
                width: 3.2,
                height: 34
            ), cornerRadius: 1.6, style: .continuous),
            with: .color(Color.white.opacity(0.26))
        )
    }
}

struct ThrowBottleSheet: View {
    @Environment(\.dismiss) private var dismiss
    var onThrow: (String) async -> Bool

    @State private var text = ""
    @State private var busy = false
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x061326),
                         Color(hex: 0x0B3154),
                         Color(hex: 0x06101E)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 38, height: 38)
                            .background(Color.white.opacity(0.10), in: Circle())
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(Tr("写一封漂流信"))
                            .font(pf(18, .semibold))
                            .foregroundColor(.white)
                        Text(Tr("封好后，它会替你消失在海里"))
                            .font(pf(11.5))
                            .foregroundColor(.white.opacity(0.52))
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.top, max(10, L.safeTop + 4))

                Spacer(minLength: 18)

                ZStack(alignment: .topLeading) {
                    LinearGradient(
                        colors: [Color(hex: 0xFFFAEE), Color(hex: 0xF0E5D1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label(Tr("写给海里的人"), systemImage: "envelope.open")
                                .font(pf(12.5, .medium))
                                .foregroundColor(Color(hex: 0x6B5E4E))
                            Spacer(minLength: 0)
                            Text("\(text.count)/200")
                                .font(pf(11.5, .medium))
                                .foregroundColor(text.count > 180
                                                 ? Color(hex: 0xB14E38)
                                                 : Color(hex: 0x8E806D))
                        }

                        ZStack(alignment: .topLeading) {
                            if text.isEmpty {
                                Text(Tr("写下一件想说、但不方便让认识的人看到的事……"))
                                    .font(pf(16))
                                    .foregroundColor(Color(hex: 0x9A8D7B))
                                    .padding(.top, 8)
                                    .padding(.leading, 5)
                            }
                            TextEditor(text: $text)
                                .focused($focused)
                                .font(pf(16.5))
                                .foregroundColor(Color(hex: 0x3B3228))
                                .tint(Color(hex: 0x1D7890))
                                .scrollContentBackground(.hidden)
                                .background(Color.clear)
                                .frame(minHeight: 210)
                        }
                    }
                    .padding(18)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.white.opacity(0.52), lineWidth: 0.8)
                }
                .shadow(color: .black.opacity(0.28), radius: 24, y: 12)
                .padding(.horizontal, 20)

                Spacer(minLength: 16)

                Button {
                    Task {
                        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !t.isEmpty else { return }
                        busy = true
                        let ok = await onThrow(t)
                        busy = false
                        if ok { dismiss() }
                    }
                } label: {
                    HStack(spacing: 8) {
                        if busy {
                            ProgressView().tint(.white).scaleEffect(0.82)
                        } else {
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        Text(busy ? Tr("正在封瓶…") : Tr("封进瓶子，扔向海面"))
                            .font(pf(16, .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(
                        LinearGradient(
                            colors: [Color(hex: 0x51D9E9), Color(hex: 0x1978D7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Capsule(style: .continuous)
                    )
                    .opacity(canSend ? 1 : 0.42)
                }
                .buttonStyle(.plain)
                .disabled(!canSend || busy)
                .padding(.horizontal, 24)
                .padding(.bottom, max(22, L.safeBottom + 10))
            }
        }
        .onAppear { focused = true }
        .swipeBack { dismiss() }
        .onChange(of: text) { v in if v.count > 200 { text = String(v.prefix(200)) } }
    }

    private var canSend: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
