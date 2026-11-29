import SwiftUI
import CoreLocation

struct DDWeatherNow: Decodable {
    var condition: String?
    var code: Int?
    var isDay: Bool?
    var temp: Double?
    var cloud: Int?
    var wind: Double?
    var at: String?

    var city: String?
    var lat: Double?
    var lon: Double?
}

final class MallWeather: ObservableObject {
    static let shared = MallWeather()

    @Published private(set) var condition: String = "partly"
    @Published private(set) var isDay: Bool = true
    @Published private(set) var temp: Double = 0
    @Published private(set) var cloud: Int = 0
    @Published private(set) var wind: Double = 0
    @Published private(set) var updatedAt: Date? = nil

    @Published private(set) var failed = false

    private var loading = false

    func refresh(force: Bool = false) {
        if loading { return }
        if !force, let t = updatedAt, Date().timeIntervalSince(t) < 600 { return }
        loading = true
        Task {

            let picked = DDCity.shared.name
            var w: DDWeatherNow? = nil
            if !picked.isEmpty {
                w = await API.shared.weather(city: picked)
            } else {
                var lat: Double? = nil
                var lon: Double? = nil
                if let loc = await OneShotLocation.shared.current() {
                    lat = loc.coordinate.latitude
                    lon = loc.coordinate.longitude
                }
                w = await API.shared.weather(lat: lat, lon: lon)
            }
            await MainActor.run {
                if let w {
                    self.condition = (w.condition ?? "partly")
                    self.isDay = (w.isDay ?? true)
                    self.temp = (w.temp ?? 0)
                    self.cloud = max(0, min(100, w.cloud ?? 0))
                    self.wind = max(0, w.wind ?? 0)
                    self.updatedAt = Date()
                    self.failed = false

                    if let c = w.city, !c.isEmpty {
                        DDCity.shared.adopt(name: c, lat: w.lat ?? 0, lon: w.lon ?? 0)
                    }
                } else {
                    self.failed = true
                }
                self.loading = false
            }
        }
    }
}

struct DDFloorOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

enum MallSkyPhase {
    case dawn, day, dusk, night

    static func now() -> MallSkyPhase {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<8:   return .dawn
        case 8..<17:  return .day
        case 17..<20: return .dusk
        default:      return .night
        }
    }

    static func from(isDay: Bool) -> MallSkyPhase {
        let byClock = now()
        if isDay { return byClock == .night ? .day : byClock }
        return (byClock == .dawn || byClock == .day) ? .night : byClock
    }

    var isNight: Bool { self == .night }
    var darkInk: Bool { self == .day }
    var ink: Color { darkInk ? Color(hex: 0x16213B) : .white }
    var inkSoft: Color { ink.opacity(darkInk ? 0.62 : 0.55) }
    var cardFill: Color { Color.white.opacity(darkInk ? 0.62 : (self == .night ? 0.08 : 0.14)) }
    var cardStroke: Color { darkInk ? Color.black.opacity(0.06) : Color.white.opacity(0.12) }
    var accent: Color {
        switch self {
        case .night: return Color(hex: 0xFFD166)
        case .dawn:  return Color(hex: 0xFF7A4D)
        case .day:   return Color(hex: 0xE23B2E)
        case .dusk:  return Color(hex: 0xFF9B3C)
        }
    }
    var badgeInk: Color { self == .day ? .white : Color(hex: 0x101A30) }
}

struct MallWeatherLook {
    var cond: String
    var phase: MallSkyPhase

    static func current(_ w: MallWeather) -> MallWeatherLook {
        let force = UIConfig.text("weatherForce", "").trimmingCharacters(in: .whitespaces)
        let forceNight = UIConfig.num("weatherForceNight", 0) > 0
        guard !force.isEmpty else {
            return MallWeatherLook(cond: w.condition,
                                   phase: MallSkyPhase.from(isDay: w.isDay))
        }
        return MallWeatherLook(cond: force,
                               phase: MallSkyPhase.from(isDay: !forceNight))
    }

    var darkInk: Bool { phase.darkInk }
    var ink: Color { phase.ink }
    var inkSoft: Color { phase.inkSoft }
    var cardFill: Color { phase.cardFill }
    var cardStroke: Color { phase.cardStroke }
    var accent: Color { phase.accent }
    var badgeInk: Color { phase.badgeInk }

    var isClear: Bool { cond == "clear" }
    var isPartly: Bool { cond == "partly" }
    var isCloudy: Bool { cond == "cloudy" }
    var isOvercast: Bool { cond == "overcast" }
    var isFog: Bool { cond == "fog" }
    var isDrizzle: Bool { cond == "drizzle" }
    var isRain: Bool { cond == "rain" }
    var isSnow: Bool { cond == "snow" }
    var isThunder: Bool { cond == "thunder" }
    var isWet: Bool { isDrizzle || isRain || isThunder }

    var overcastAmt: Double {
        if isThunder { return 1.0 }
        if isRain { return 0.85 }
        if isSnow { return 0.7 }
        if isOvercast { return 0.8 }
        if isCloudy { return 0.5 }
        if isPartly { return 0.22 }
        if isClear { return 0.02 }
        return 0.3
    }

    var title: String {
        switch phase {
        case .night: return "今夜特惠"
        case .dawn:  return "清晨好价"
        case .dusk:  return "傍晚精选"
        case .day:   return isWet ? "雨天好价" : (isSnow ? "雪天好价" : "今日热卖")
        }
    }
    var subTitle: String {
        if isThunder { return "雷雨天气 · 快递照常" }
        if isRain || isDrizzle { return "下雨天 · 照常发货" }
        if isSnow { return "下雪了 · 照常发货" }
        if isFog || isOvercast { return "阴天 · 当天发货" }
        switch phase {
        case .night: return "夜里也发货"
        case .dawn:  return "早起的人先挑"
        case .dusk:  return "下单明早发货"
        case .day:   return "下单当天发货"
        }
    }
    var icon: String {
        if isThunder { return "cloud.bolt.rain.fill" }
        if isRain || isDrizzle { return "cloud.rain.fill" }
        if isSnow { return "snowflake" }
        if isFog { return "cloud.fog.fill" }
        if isOvercast || isCloudy { return "cloud.fill" }
        if isPartly { return phase.isNight ? "cloud.moon.fill" : "cloud.sun.fill" }
        return phase.isNight ? "moon.stars.fill" : "sun.max.fill"
    }

    var conditionName: String {
        if isThunder { return Tr("雷阵雨") }
        if isRain { return Tr("雨") }
        if isDrizzle { return Tr("毛毛雨") }
        if isSnow { return Tr("雪") }
        if isFog { return Tr("雾") }
        if isOvercast { return Tr("阴") }
        if isCloudy { return Tr("多云") }
        if isPartly { return Tr("局部多云") }
        return Tr("晴")
    }

    var dayPartName: String {
        switch phase {
        case .dawn: return Tr("清晨")
        case .day: return Tr("白天")
        case .dusk: return Tr("傍晚")
        case .night: return Tr("夜间")
        }
    }
}

private struct WeatherCloudShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + w * x, y: rect.minY + h * y)
        }

        var path = Path()
        path.move(to: point(0.025, 0.77))
        path.addCurve(to: point(0.16, 0.58),
                      control1: point(0.045, 0.71),
                      control2: point(0.085, 0.60))
        path.addCurve(to: point(0.31, 0.60),
                      control1: point(0.215, 0.55),
                      control2: point(0.272, 0.62))
        path.addCurve(to: point(0.43, 0.34),
                      control1: point(0.35, 0.54),
                      control2: point(0.355, 0.37))
        path.addCurve(to: point(0.57, 0.28),
                      control1: point(0.475, 0.22),
                      control2: point(0.538, 0.22))
        path.addCurve(to: point(0.68, 0.45),
                      control1: point(0.615, 0.30),
                      control2: point(0.652, 0.37))
        path.addCurve(to: point(0.81, 0.39),
                      control1: point(0.72, 0.39),
                      control2: point(0.766, 0.35))
        path.addCurve(to: point(0.94, 0.58),
                      control1: point(0.876, 0.38),
                      control2: point(0.926, 0.46))
        path.addCurve(to: point(0.982, 0.76),
                      control1: point(0.970, 0.65),
                      control2: point(0.985, 0.71))
        path.addCurve(to: point(0.78, 0.82),
                      control1: point(0.945, 0.82),
                      control2: point(0.86, 0.82))
        path.addCurve(to: point(0.025, 0.77),
                      control1: point(0.46, 0.80),
                      control2: point(0.19, 0.82))
        path.closeSubpath()
        return path
    }
}

private struct WeatherCloudBank: View {
    let width: CGFloat
    let height: CGFloat
    let light: Color
    let middle: Color
    let shadow: Color
    let opacity: Double
    let blur: CGFloat
    var mirrored = false

    private var shape: WeatherCloudShape { WeatherCloudShape() }

    var body: some View {
        ZStack {
            Ellipse()
                .fill(Color.black.opacity(0.16))
                .frame(width: width * 0.83, height: height * 0.23)
                .blur(radius: max(4, height * 0.11))
                .offset(y: height * 0.31)

            shape
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: light, location: 0),
                            .init(color: middle, location: 0.46),
                            .init(color: shadow, location: 0.80),
                            .init(color: shadow.opacity(0.82), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: width, height: height)

            ZStack {
                Ellipse()
                    .fill(
                        RadialGradient(
                            colors: [light.opacity(0.58), light.opacity(0.15), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: width * 0.22
                        )
                    )
                    .frame(width: width * 0.46, height: height * 0.54)
                    .offset(x: -width * 0.16, y: -height * 0.19)

                Ellipse()
                    .fill(
                        RadialGradient(
                            colors: [light.opacity(0.44), light.opacity(0.08), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: width * 0.17
                        )
                    )
                    .frame(width: width * 0.36, height: height * 0.46)
                    .offset(x: width * 0.13, y: -height * 0.18)

                Ellipse()
                    .fill(
                        RadialGradient(
                            colors: [shadow.opacity(0.34), shadow.opacity(0.10), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: width * 0.28
                        )
                    )
                    .frame(width: width * 0.58, height: height * 0.44)
                    .offset(x: width * 0.10, y: height * 0.22)
            }
            .frame(width: width, height: height)
            .mask(shape.fill(Color.white).frame(width: width, height: height))
            .blendMode(.softLight)

            shape
                .fill(
                    LinearGradient(
                        colors: [light.opacity(0.62), light.opacity(0.08), .clear],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )
                .frame(width: width * 0.94, height: height * 0.70)
                .offset(x: -width * 0.015, y: -height * 0.13)
                .blendMode(.screen)

            Ellipse()
                .fill(light.opacity(0.24))
                .frame(width: width * 0.34, height: height * 0.15)
                .blur(radius: max(3, height * 0.06))
                .offset(x: -width * 0.10, y: -height * 0.30)

            Ellipse()
                .fill(shadow.opacity(0.22))
                .frame(width: width * 0.62, height: height * 0.12)
                .blur(radius: max(5, height * 0.10))
                .offset(y: height * 0.30)

            Capsule()
                .fill(
                    LinearGradient(
                        colors: [.clear, light.opacity(0.22), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: width * 0.68, height: max(2, height * 0.065))
                .blur(radius: max(2, height * 0.04))
                .offset(x: width * 0.10, y: -height * 0.39)
        }
        .frame(width: width, height: height)
        .scaleEffect(x: mirrored ? -1 : 1, y: 1)
        .opacity(opacity)
        .compositingGroup()
        .blur(radius: blur)
        .drawingGroup(opaque: false, colorMode: .linear)
        .allowsHitTesting(false)
    }
}

private struct WeatherSkySun: View {
    let phase: MallSkyPhase
    let time: Double
    var size: CGFloat = 64

    private var core: Color {
        phase == .dusk ? Color(hex: 0xFF9B35)
            : (phase == .dawn ? Color(hex: 0xFFC15D) : Color(hex: 0xFFF1A4))
    }

    private var lower: Color {
        phase == .dusk ? Color(hex: 0xE7681D)
            : (phase == .dawn ? Color(hex: 0xF59A32) : Color(hex: 0xFFC338))
    }

    var body: some View {
        let breath = 0.5 + 0.5 * sin(time * 0.55)

        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: core.opacity(0.44 + breath * 0.06), location: 0),
                            .init(color: core.opacity(0.20), location: 0.24),
                            .init(color: lower.opacity(0.075), location: 0.54),
                            .init(color: .clear, location: 1)
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 1.48
                    )
                )
                .frame(width: size * 3.05, height: size * 3.05)
                .blur(radius: 26)

            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: Color.white.opacity(0.64), location: 0),
                            .init(color: core.opacity(0.42), location: 0.34),
                            .init(color: lower.opacity(0.13), location: 0.72),
                            .init(color: .clear, location: 1)
                        ],
                        center: .center,
                        startRadius: size * 0.20,
                        endRadius: size * 1.05
                    )
                )
                .frame(width: size * 1.95, height: size * 1.95)
                .blur(radius: 9)
                .blendMode(.screen)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: Color(hex: 0xFFFFF2), location: 0),
                                .init(color: core, location: 0.34),
                                .init(color: Color(hex: 0xFFE181), location: 0.63),
                                .init(color: lower, location: 0.91),
                                .init(color: Color(hex: 0xF47D24), location: 1)
                            ],
                            center: UnitPoint(x: 0.42, y: 0.36),
                            startRadius: 0,
                            endRadius: size * 0.64
                        )
                    )

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                .clear,
                                .clear,
                                Color(hex: 0xD45F16).opacity(0.16),
                                Color(hex: 0x9C3C0D).opacity(0.26)
                            ],
                            center: .center,
                            startRadius: size * 0.20,
                            endRadius: size * 0.52
                        )
                    )

                Ellipse()
                    .fill(Color.white.opacity(0.29))
                    .frame(width: size * 0.44, height: size * 0.20)
                    .blur(radius: size * 0.075)
                    .offset(x: -size * 0.17, y: -size * 0.18)

                Ellipse()
                    .fill(core.opacity(0.10))
                    .frame(width: size * 0.30, height: size * 0.13)
                    .blur(radius: size * 0.08)
                    .offset(x: size * 0.19, y: size * 0.15)
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay {
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.36),
                                core.opacity(0.16),
                                lower.opacity(0.24)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.55
                    )
            }
            .shadow(color: lower.opacity(0.42 + breath * 0.08),
                    radius: size * 0.28)

            Capsule()
                .fill(
                    LinearGradient(
                        colors: [.clear, Color(hex: 0xFFF4C7).opacity(0.28), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: size * 3.6, height: max(1.4, size * 0.035))
                .blur(radius: 4.5)
                .blendMode(.screen)
        }
        .frame(width: size * 3.2, height: size * 3.2)
        .compositingGroup()
        .accessibilityHidden(true)
    }
}

struct MallSkyBackground: View {
    let look: MallWeatherLook

    private var phase: MallSkyPhase { look.phase }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                ZStack {
                    sky
                    if phase.isNight {
                        nightAir(w: w, h: h, t: t)
                        stars(w: w, h: h, t: t)
                        moon(w: w, h: h, t: t)
                        if look.isClear { shootingStar(w: w, h: h, t: t) }
                    } else {
                        orb(w: w, h: h, t: t)
                    }
                    clouds(w: w, h: h, t: t)
                    if look.isFog || look.isOvercast { fog(w: w, h: h, t: t) }
                    if look.isWet { rain(w: w, h: h, t: t) }
                    if look.isSnow { snow(w: w, h: h, t: t) }
                    if look.isThunder && thunderOn(t) {
                        Color.white.opacity(0.55)
                    }
                }
            }
            .ignoresSafeArea()
        }
    }

    private func wave(_ t: Double, period: Double, mid: Double, amp: Double) -> CGFloat {
        CGFloat(mid + amp * cos(2 * Double.pi * t / (period * 2)))
    }

    private func drift(_ t: Double) -> CGFloat { wave(t, period: 9, mid: -0.015, amp: 0.235) }
    private func drift2(_ t: Double) -> CGFloat { wave(t, period: 13, mid: 0.05, amp: 0.25) }

    private func fallPhase(_ t: Double, duration: Double, speed: Double) -> CGFloat {
        CGFloat(((t * speed) / duration).truncatingRemainder(dividingBy: 1))
    }

    private func breathe(_ t: Double, period: Double) -> Double {
        0.5 + 0.5 * cos(2 * Double.pi * t / period)
    }

    private func thunderOn(_ t: Double) -> Bool {
        t.truncatingRemainder(dividingBy: 6.5) < 0.16
    }

    @ViewBuilder private var sky: some View {
        let grey = look.overcastAmt
        ZStack {
            switch phase {
            case .dawn:
                LinearGradient(colors: [Color(hex: 0x2A2E63), Color(hex: 0x8A5A86),
                                        Color(hex: 0xF09A6A), Color(hex: 0xFFD9A8)],
                               startPoint: .top, endPoint: .bottom)
            case .day:
                LinearGradient(colors: [Color(hex: 0x2E86E0), Color(hex: 0x63B4F2),
                                        Color(hex: 0xBFE3FF), Color(hex: 0xEAF6FF)],
                               startPoint: .top, endPoint: .bottom)
            case .dusk:
                LinearGradient(colors: [Color(hex: 0x1E2A5A), Color(hex: 0x6B3A78),
                                        Color(hex: 0xE2603A), Color(hex: 0xFFC178)],
                               startPoint: .top, endPoint: .bottom)
            case .night:
                LinearGradient(
                    stops: [
                        .init(color: Color(hex: 0x040614), location: 0),
                        .init(color: Color(hex: 0x090C21), location: 0.30),
                        .init(color: Color(hex: 0x151B36), location: 0.64),
                        .init(color: Color(hex: 0x293957), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

            if grey > 0.05 {
                LinearGradient(colors: [Color(hex: 0x39435A).opacity(grey * 0.85),
                                        Color(hex: 0x6A7488).opacity(grey * 0.55),
                                        Color(hex: 0x9AA3B4).opacity(grey * 0.35)],
                               startPoint: .top, endPoint: .bottom)
            }
            if look.isRain || look.isThunder {
                LinearGradient(
                    stops: [
                        .init(color: Color(hex: phase.isNight ? 0x0B1120 : 0x354255)
                            .opacity(look.isThunder ? 0.76 : 0.58), location: 0),
                        .init(color: Color(hex: phase.isNight ? 0x1B263C : 0x58677A)
                            .opacity(look.isThunder ? 0.58 : 0.42), location: 0.52),
                        .init(color: Color(hex: phase.isNight ? 0x34445F : 0x8C99A8)
                            .opacity(0.30), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            if look.isSnow {
                LinearGradient(colors: [Color(hex: 0xAEBBD0).opacity(0.5),
                                        Color(hex: 0xE6EDF7).opacity(0.4)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
    }

    @ViewBuilder private func nightAir(w: CGFloat, h: CGFloat, t: Double) -> some View {
        let drift = wave(t, period: 18, mid: 0.50, amp: 0.035)
        ZStack {
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(hex: 0xB8C9E8).opacity(0.080),
                            Color(hex: 0x788AB8).opacity(0.035),
                            .clear
                        ],
                        center: .center,
                        startRadius: 2,
                        endRadius: max(90, w * 0.55)
                    )
                )
                .frame(width: w * 1.42, height: h * 0.22)
                .rotationEffect(.degrees(-19))
                .position(x: w * drift, y: h * 0.40)
                .blur(radius: 26)

            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(hex: 0x7F65A8).opacity(0.028),
                            Color(hex: 0x6679AD).opacity(0.018),
                            .clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: max(80, w * 0.42)
                    )
                )
                .frame(width: w * 1.10, height: h * 0.16)
                .rotationEffect(.degrees(-19))
                .position(x: w * (1.0 - drift), y: h * 0.58)
                .blur(radius: 34)

            RadialGradient(
                colors: [
                    Color(hex: 0x5D7195).opacity(0.18),
                    Color(hex: 0x334361).opacity(0.07),
                    .clear
                ],
                center: .bottom,
                startRadius: 0,
                endRadius: max(h * 0.42, w)
            )
            .frame(width: w, height: h)
        }
        .opacity(1 - look.overcastAmt * 0.80)
        .allowsHitTesting(false)
    }

    @ViewBuilder private func stars(w: CGFloat, h: CGFloat, t: Double) -> some View {
        Canvas { context, size in
            let overcastVisibility = max(0, 1 - look.overcastAmt * 0.93)
            guard overcastVisibility > 0.01 else { return }

            // Three visual depths keep the field organic instead of looking
            // like an evenly distributed particle grid.
            for index in 0..<520 {
                let depth = index % 10
                let xSeed = unitNoise(index, salt: 1.73)
                let ySeed = unitNoise(index, salt: 5.17)
                let sizeSeed = unitNoise(index, salt: 9.41)
                let warmth = unitNoise(index, salt: 14.83)
                let twinkleSeed = unitNoise(index, salt: 21.29)

                let x = xSeed * size.width
                let verticalBias = pow(ySeed, 1.12)
                let y = size.height * (0.018 + verticalBias * 0.70)

                let isNear = depth == 0 || depth == 7
                let isMid = depth <= 3
                let diameter = isNear
                    ? CGFloat(0.9 + sizeSeed * 1.55)
                    : (isMid ? CGFloat(0.62 + sizeSeed * 0.92)
                             : CGFloat(0.38 + sizeSeed * 0.64))

                let slow = 0.5 + 0.5 * sin(
                    t * (0.52 + Double(index % 11) * 0.045)
                        + twinkleSeed * Double.pi * 2
                )
                let bright = 0.5 + 0.5 * sin(
                    t * (1.55 + Double(index % 7) * 0.17)
                        + warmth * 4.8
                )
                let shimmer = 0.78 * slow + 0.22 * bright
                let baseAlpha = (isNear ? 0.82 : (isMid ? 0.62 : 0.40))
                    + (isNear ? 0.15 * shimmer : 0.18 * shimmer)
                let alpha = baseAlpha * overcastVisibility

                let starColor: Color
                if warmth < 0.18 {
                    starColor = Color(hex: 0xFFE7C2)
                } else if warmth > 0.78 {
                    starColor = Color(hex: 0xD8E8FF)
                } else {
                    starColor = Color(hex: 0xF7F8FF)
                }

                if isNear {
                    let glow = CGRect(
                        x: x - diameter * 2.1,
                        y: y - diameter * 2.1,
                        width: diameter * 4.2,
                        height: diameter * 4.2
                    )
                    context.fill(
                        Path(ellipseIn: glow),
                        with: .color(starColor.opacity(alpha * 0.13))
                    )
                }

                let core = CGRect(
                    x: x - diameter / 2,
                    y: y - diameter / 2,
                    width: diameter,
                    height: diameter
                )
                context.fill(
                    Path(ellipseIn: core),
                    with: .color(starColor.opacity(alpha))
                )
            }

            // A few foreground stars carry the slow atmospheric shimmer.
            for index in 0..<24 {
                let x = unitNoise(index, salt: 31.7) * size.width
                let y = size.height
                    * (0.035 + pow(unitNoise(index, salt: 37.1), 1.18) * 0.58)
                let pulse = 0.5 + 0.5 * sin(
                    t * (1.1 + Double(index % 5) * 0.23)
                        + unitNoise(index, salt: 44.3) * Double.pi * 2
                )
                let radius = CGFloat(1.45 + unitNoise(index, salt: 51.9) * 1.25)
                let alpha = (0.48 + 0.48 * pulse) * overcastVisibility

                context.fill(
                    Path(ellipseIn: CGRect(
                        x: x - radius * 2.8,
                        y: y - radius * 2.8,
                        width: radius * 5.6,
                        height: radius * 5.6
                    )),
                    with: .color(Color(hex: 0xDDEAFF).opacity(alpha * 0.10))
                )
                context.fill(
                    Path(ellipseIn: CGRect(
                        x: x - radius / 2,
                        y: y - radius / 2,
                        width: radius,
                        height: radius
                    )),
                    with: .color(Color.white.opacity(alpha))
                )
            }
        }
        .frame(width: w, height: h)
        .drawingGroup(opaque: false, colorMode: .linear)
        .allowsHitTesting(false)
    }

    private func unitNoise(_ index: Int, salt: Double) -> CGFloat {
        let value = sin(Double(index) * 12.9898 + salt * 78.233) * 43758.5453
        return CGFloat(value - floor(value))
    }

    @ViewBuilder private func moon(w: CGFloat, h: CGFloat, t: Double) -> some View {
        let k = breathe(t, period: 6.4)
        ZStack {
            Circle().fill(Color(hex: 0xF7EFC6).opacity(0.12 + 0.10 * k))
                .frame(width: 132, height: 132).blur(radius: 14)
            Circle()
                .fill(LinearGradient(colors: [Color(hex: 0xFFF9E2), Color(hex: 0xE8DCB0)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 62, height: 62)
                .overlay(
                    ZStack {
                        Circle().fill(Color(hex: 0xD9CDA2).opacity(0.55)).frame(width: 14, height: 14).offset(x: -9, y: -7)
                        Circle().fill(Color(hex: 0xD9CDA2).opacity(0.45)).frame(width: 9, height: 9).offset(x: 10, y: 8)
                    }
                )
                .shadow(color: Color(hex: 0xFFF1C0).opacity(0.3 + 0.25 * k), radius: 18)
        }
        .position(x: w * 0.78, y: h * 0.15)
        .opacity(1 - look.overcastAmt * 0.8)
    }

    @ViewBuilder private func orb(w: CGFloat, h: CGFloat, t: Double) -> some View {
        let y: CGFloat = phase == .dawn ? 0.30 : (phase == .day ? 0.14 : 0.34)
        let sunSize: CGFloat = phase == .day ? 64 : 58

        WeatherSkySun(phase: phase, time: t, size: sunSize)
        .position(x: w * 0.76, y: h * y)
        .opacity(max(0.18, 1 - look.overcastAmt * 0.82))
    }

    @ViewBuilder private func clouds(w: CGFloat, h: CGFloat, t: Double) -> some View {
        let amt = look.overcastAmt
        let stormSpeed = look.isThunder ? 1.62 : (look.isRain ? 1.38 : 1.0)
        let farX = wave(t * stormSpeed, period: 26, mid: 0.20, amp: 0.44)
        let middleX = wave(t * stormSpeed, period: 19, mid: 0.68, amp: 0.34)
        let mainX = wave(t * stormSpeed, period: 13, mid: 0.36, amp: 0.30)
        let nearX = wave(t * stormSpeed, period: 9.5, mid: 0.62, amp: 0.34)
        let verticalPulse = CGFloat(sin(t * (look.isThunder ? 0.22 : 0.13)) * 0.006)

        let light: Color
        let middle: Color
        let shadow: Color
        if look.isThunder {
            light = Color(hex: phase.isNight ? 0x8593AA : 0xB8C1CC)
            middle = Color(hex: phase.isNight ? 0x44506A : 0x68778A)
            shadow = Color(hex: phase.isNight ? 0x121B2D : 0x2D3A4B)
        } else if look.isRain || look.isDrizzle || look.isOvercast {
            light = Color(hex: phase.isNight ? 0x8D9AB2 : 0xC5CDD6)
            middle = Color(hex: phase.isNight ? 0x4C5B75 : 0x748395)
            shadow = Color(hex: phase.isNight ? 0x1A263A : 0x354456)
        } else if phase.isNight {
            light = Color(hex: 0x8F9DBB)
            middle = Color(hex: 0x566684)
            shadow = Color(hex: 0x293650)
        } else {
            light = Color(hex: 0xFFFFFF)
            middle = Color(hex: 0xE1EAF4)
            shadow = Color(hex: 0x9FB2C5)
        }

        ZStack {
            if amt > 0.06 {
                WeatherCloudBank(
                    width: w * 0.58,
                    height: 34,
                    light: light.opacity(0.72),
                    middle: middle.opacity(0.74),
                    shadow: shadow,
                    opacity: 0.10 + amt * 0.26,
                    blur: 6.5,
                    mirrored: true
                )
                .position(x: w * farX, y: h * (0.18 + verticalPulse * 0.4))
            }

            if amt > 0.13 {
                WeatherCloudBank(
                    width: w * 0.50,
                    height: 42,
                    light: light,
                    middle: middle,
                    shadow: shadow,
                    opacity: 0.14 + amt * 0.33,
                    blur: 3.8
                )
                .position(x: w * middleX, y: h * (0.32 + verticalPulse))
            }

            if amt > 0.20 {
                WeatherCloudBank(
                    width: w * 0.66,
                    height: 61,
                    light: light,
                    middle: middle,
                    shadow: shadow,
                    opacity: 0.18 + amt * 0.41,
                    blur: 1.45,
                    mirrored: true
                )
                .position(x: w * mainX, y: h * (0.49 - verticalPulse * 0.7))
            }

            if amt > 0.26 {
                WeatherCloudBank(
                    width: w * 0.83,
                    height: 78,
                    light: light,
                    middle: middle,
                    shadow: shadow,
                    opacity: 0.18 + amt * 0.40,
                    blur: 0.65
                )
                .position(x: w * nearX, y: h * (0.68 + verticalPulse * 0.5))
            }
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder private func fog(w: CGFloat, h: CGFloat, t: Double) -> some View {
        let d1 = drift(t)
        let d2 = drift2(t)
        ZStack {
            Capsule().fill(Color.white.opacity(0.10))
                .frame(width: w * 1.1, height: 90).blur(radius: 26)
                .position(x: w * (0.5 + d1 * 0.5), y: h * 0.62)
            Capsule().fill(Color.white.opacity(0.08))
                .frame(width: w * 1.1, height: 70).blur(radius: 22)
                .position(x: w * (0.5 + d2 * 0.6), y: h * 0.80)
        }
    }

    @ViewBuilder private func rain(w: CGFloat, h: CGFloat, t: Double) -> some View {
        Canvas { context, size in
            let heavy = look.isThunder || look.isRain
            let counts = heavy ? [104, 82, 44] : [54, 38, 18]

            for layer in 0..<3 {
                for index in 0..<counts[layer] {
                    let seedIndex = index + layer * 1000
                    let xSeed = unitNoise(seedIndex, salt: 3.11)
                    let phaseSeed = unitNoise(seedIndex, salt: 8.47)
                    let lengthSeed = unitNoise(seedIndex, salt: 13.73)
                    let speedSeed = unitNoise(seedIndex, salt: 19.91)
                    let cycle = (0.62 + speedSeed * 0.42) / (1 + Double(layer) * 0.17)
                    let fall = ((t / cycle + phaseSeed).truncatingRemainder(dividingBy: 1))
                    let wind = CGFloat(fall) * size.width * (heavy ? 0.070 : 0.045)
                    let x = xSeed * size.width + wind - size.width * 0.025
                    let length: CGFloat = layer == 0
                        ? 7 + lengthSeed * 9
                        : (layer == 1 ? 15 + lengthSeed * 17 : 27 + lengthSeed * 26)
                    let width: CGFloat = layer == 0
                        ? 0.45 + lengthSeed * 0.30
                        : (layer == 1 ? 0.70 + lengthSeed * 0.48 : 1.05 + lengthSeed * 0.70)
                    let alpha: Double = layer == 0
                        ? 0.24
                        : (layer == 1 ? 0.39 : 0.56)
                    let y = CGFloat(fall) * (size.height + 100) - 60
                    var streak = Path()
                    streak.move(to: CGPoint(x: x, y: y))
                    streak.addLine(to: CGPoint(
                        x: x - length * 0.20,
                        y: y + length
                    ))
                    context.stroke(
                        streak,
                        with: .linearGradient(
                            Gradient(colors: [
                                Color(hex: 0xE4EEFF).opacity(0),
                                Color(hex: 0xE4EEFF).opacity(alpha),
                                Color(hex: 0xFFFFFF).opacity(alpha * 0.66)
                            ]),
                            startPoint: CGPoint(x: x, y: y),
                            endPoint: CGPoint(x: x - length * 0.20, y: y + length)
                        ),
                        style: StrokeStyle(lineWidth: width, lineCap: .round)
                    )
                }
            }
        }
        .frame(width: w, height: h)
        .drawingGroup(opaque: false, colorMode: .linear)
        .allowsHitTesting(false)
    }

    @ViewBuilder private func snow(w: CGFloat, h: CGFloat, t: Double) -> some View {
        ForEach(0..<34, id: \.self) { i in
            let fx = CGFloat((i * 29 + 13) % 100) / 100
            let size = CGFloat(2 + Double(i % 4))
            Circle().fill(Color.white.opacity(0.85))
                .frame(width: size, height: size)
                .position(x: fx * w + drift2(t) * 12, y: ((fallPhase(t, duration: 1.1, speed: 0.5 + Double(i % 3) * 0.12)
                                                        + CGFloat(i) * 0.031).truncatingRemainder(dividingBy: 1)) * (h + 30) - 15)
        }
    }

    @ViewBuilder private func shootingStar(w: CGFloat, h: CGFloat, t: Double) -> some View {

        let m = t.truncatingRemainder(dividingBy: 7)
        let p = min(1, m / 1.1)
        let x = -0.2 + 1.4 * p
        let op: Double = m > 1.35 ? 0
            : (m < 0.25 ? m / 0.25 : (m < 0.9 ? 1 : max(0, 1 - (m - 0.9) / 0.45)))
        Capsule()
            .fill(LinearGradient(colors: [Color.white.opacity(0), Color.white.opacity(0.9)],
                                 startPoint: .leading, endPoint: .trailing))
            .frame(width: 120, height: 1.6)
            .rotationEffect(.degrees(20))
            .position(x: w * CGFloat(x), y: h * CGFloat(0.10 + x * 0.06))
            .opacity(op)
    }
}

struct DDMallFloor: View {
    @EnvironmentObject private var app: AppState
    @ObservedObject private var store = DDStore.shared
    @ObservedObject private var weather = MallWeather.shared

    var onClose: () -> Void
    var onSearch: () -> Void

    var onOrders: (Int) -> Void
    var onFav: () -> Void
    var onViews: () -> Void
    var onCart: () -> Void
    var onOpen: (DDProduct) -> Void

    var onCity: () -> Void

    @State private var rise: CGFloat = 0
    @ObservedObject private var city = DDCity.shared

    private var look: MallWeatherLook {
        MallWeatherLook.current(weather)
    }
    private var pendingPay: Int { store.orders.filter { $0.status == "paying" }.count }
    private var shipping: Int { store.orders.filter { $0.status == "wait" }.count }
    private var receiving: Int { store.orders.filter { $0.status == "shipped" }.count }
    private var tonight: [DDProduct] { Array(store.feed(store.live).prefix(6)) }

    var body: some View {
        let L2 = look
        ZStack {
            MallSkyBackground(look: L2)

            VStack(spacing: 0) {
                Spacer().frame(height: L.safeTop + 6)

                Button { onCity() } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "location.fill").font(.system(size: 11, weight: .semibold))
                        Text(city.display).font(pf(13.5, .medium)).lineLimit(1)
                        Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(L2.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 33)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .offset(y: (1 - rise) * 14).opacity(Double(rise))

                Color.clear.frame(height: 10)

                HStack(spacing: 6) {
                    Spacer(minLength: 0)
                    Image(systemName: "magnifyingglass").font(.system(size: 13.5, weight: .medium))
                    Text(Tr("搜索商品")).font(pf(14.5))
                    Spacer(minLength: 0)
                }
                .foregroundColor(L2.inkSoft)
                .padding(.horizontal, 10)
                .frame(height: 36)
                .background {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(C.controlSurface)
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(L2.cardFill.opacity(0.24))
                    }
                }
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(L2.cardStroke, lineWidth: 0.6))
                .padding(.horizontal, 33)
                .contentShape(Rectangle())
                .onTapGesture { onSearch() }
                .offset(y: (1 - rise) * 16).opacity(Double(rise))

                Color.clear.frame(height: 22)

                nativeWeatherCard(L2)
                .offset(y: (1 - rise) * 18).opacity(Double(rise))

                Color.clear.frame(height: 12)

                floorCard(L2) {
                    HStack {
                        Text(Tr("我的订单")).font(pf(15, .medium)).foregroundColor(L2.ink)
                        Spacer(minLength: 0)
                        Button { onOrders(0) } label: {
                            HStack(spacing: 2) {
                                Text(Tr("全部订单")).font(pf(12.5))
                                Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                            }
                            .foregroundColor(L2.inkSoft)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14).frame(height: 40)
                    HairLine(inset: 14, color: L2.cardStroke)
                    HStack(spacing: 0) {
                        orderCell(L2, Tr("待付款"), pendingPay, "yensign.circle") { onOrders(1) }
                        orderCell(L2, Tr("待发货"), shipping, "shippingbox") { onOrders(2) }
                        orderCell(L2, Tr("待收货"), receiving, "truck.box") { onOrders(3) }
                        orderCell(L2, Tr("我的收藏"), store.favs.count, "heart") { onFav() }
                    }
                    .padding(.vertical, 12)
                }
                .offset(y: (1 - rise) * 26).opacity(Double(rise))

                Color.clear.frame(height: 14)

                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: L2.icon)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(L2.accent)
                        Text(Tr(L2.title)).font(pf(15, .medium)).foregroundColor(L2.ink)
                        Text(Tr(L2.subTitle)).font(pf(11)).foregroundColor(L2.inkSoft)
                        Spacer(minLength: 0)
                        Button { onViews() } label: {
                            Text(Tr("看足迹")).font(pf(12)).foregroundColor(L2.inkSoft)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 14)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(tonight) { p in
                                Button { onOpen(p) } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        DDThumb(em: p.em, size: 84, img: p.img)
                                        Text(p.title)
                                            .font(pf(12)).foregroundColor(L2.ink.opacity(0.9))
                                            .lineLimit(2).frame(width: 84, alignment: .leading)
                                        Text("¥" + moneyFmt(p.price))
                                            .font(pfMoney(13.5, .medium)).foregroundColor(L2.accent)
                                    }
                                    .frame(width: 84, alignment: .leading)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 14)
                    }
                }
                .padding(.vertical, 12)
                .background {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(C.floatingSurface)
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(L2.cardFill.opacity(0.22))
                    }
                }
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(L2.cardStroke.opacity(0.82), lineWidth: 0.6))
                .padding(.horizontal, 14)
                .offset(y: (1 - rise) * 34).opacity(Double(rise))

                Color.clear.frame(height: 14)

                floorCard(L2) {
                    HStack(spacing: 0) {
                        orderCell(L2, Tr("收藏"), store.favs.count, "heart") { onFav() }
                        orderCell(L2, Tr("足迹"), 0, "clock.arrow.circlepath") { onViews() }
                        orderCell(L2, Tr("购物车"), store.cart.count, "cart") { onCart() }
                        orderCell(L2, Tr("全部订单"), 0, "list.bullet.rectangle") { onOrders(0) }
                    }
                    .padding(.vertical, 12)
                }
                .offset(y: (1 - rise) * 40).opacity(Double(rise))

                Spacer(minLength: 0)

                Button { onClose() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "chevron.up").font(.system(size: 12, weight: .semibold))
                        Text(Tr("星言商城")).font(pf(15, .medium))
                        if pendingPay + shipping + receiving > 0 {
                            Text(String(pendingPay + shipping + receiving))
                                .font(pf(12.5, .medium))
                                .foregroundColor(L2.badgeInk)
                                .padding(.horizontal, 6).frame(height: 18)
                                .background(Capsule().fill(L2.accent))
                        }
                    }
                    .foregroundColor(L2.ink.opacity(0.92))
                    .frame(maxWidth: .infinity).frame(height: 54 + L.safeBottom)
                    .background(L2.darkInk ? Color.white.opacity(0.35) : Color.black.opacity(0.18))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .gesture(DragGesture(minimumDistance: 18)
            .onEnded { v in if v.translation.height < -40 { onClose() } })
        .onAppear {
            rise = 0
            MallWeather.shared.refresh()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.82).delay(0.05)) { rise = 1 }
        }
    }

    private func nativeWeatherCard(_ l: MallWeatherLook) -> some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(weather.failed ? "—" : "\(Int(weather.temp.rounded()))°")
                    .font(.system(size: 42, weight: .thin, design: .rounded))
                    .foregroundStyle(l.ink)
                    .monospacedDigit()
                Text(weather.failed ? Tr("天气暂时拿不到") : l.conditionName)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(l.ink.opacity(0.82))
            }

            Spacer(minLength: 8)

            Image(systemName: l.icon)
                .font(.system(size: 34, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(l.ink.opacity(0.92))

            if !weather.failed {
                VStack(alignment: .trailing, spacing: 7) {
                    Text(l.dayPartName)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(l.ink.opacity(0.72))
                    Label("\(weather.cloud)%", systemImage: "cloud.fill")
                    Label(String(format: "%.1f km/h", weather.wind), systemImage: "wind")
                }
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(l.inkSoft)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(C.floatingSurface)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(l.cardFill.opacity(0.20))
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(l.cardStroke.opacity(0.82), lineWidth: 0.6)
        }
        .shadow(color: Color.black.opacity(0.06), radius: 12, y: 4)
        .padding(.horizontal, 33)
    }

    @ViewBuilder private func floorCard<V: View>(_ l: MallWeatherLook,
                                                 @ViewBuilder _ content: () -> V) -> some View {
        VStack(spacing: 0) { content() }
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(C.floatingSurface)
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(l.cardFill.opacity(0.22))
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(l.cardStroke.opacity(0.82), lineWidth: 0.6))
            .padding(.horizontal, 14)
            .shadow(color: Color.black.opacity(0.06), radius: 12, y: 4)
    }

    private func orderCell(_ l: MallWeatherLook, _ title: String, _ n: Int, _ icon: String,
                           _ tap: @escaping () -> Void) -> some View {
        Button { tap() } label: {
            VStack(spacing: 7) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .regular))
                        .foregroundColor(l.ink.opacity(0.86))
                        .frame(width: 28, height: 24)
                    if n > 0 {
                        Text(n > 99 ? "99+" : String(n))
                            .font(pf(10.5, .medium))
                            .foregroundColor(l.badgeInk)
                            .padding(.horizontal, 4).frame(height: 15)
                            .background(Capsule().fill(l.accent))
                            .offset(x: 8, y: -4)
                    }
                }
                Text(title).font(pf(12.5)).foregroundColor(l.ink.opacity(0.78))
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
