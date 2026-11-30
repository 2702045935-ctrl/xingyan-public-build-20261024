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
            var lat = DDCity.shared.lat
            var lon = DDCity.shared.lon
            var preciseLocation: CLLocation?
            if !DDCity.shared.manual || lat == 0 || lon == 0 {
                preciseLocation = await OneShotLocation.shared.current()
                if let loc = preciseLocation {
                    lat = loc.coordinate.latitude
                    lon = loc.coordinate.longitude
                }
            }
            w = await API.shared.weather(
                city: picked.isEmpty ? nil : picked,
                lat: lat == 0 ? nil : lat,
                lon: lon == 0 ? nil : lon
            )
            if picked.isEmpty,
               let loc = preciseLocation,
               let here = await API.shared.cityHere(
                   lat: loc.coordinate.latitude,
                   lon: loc.coordinate.longitude
               ) {
                DDCity.shared.adopt(name: here.name,
                                    lat: loc.coordinate.latitude,
                                    lon: loc.coordinate.longitude)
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

                    if !picked.isEmpty, let c = w.city, !c.isEmpty {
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

private struct WeatherNativeSkyGradient: View {
    let phase: MallSkyPhase

    private var colors: [Color] {
        switch phase {
        case .dawn:
            return [
                Color(hex: 0x222956), Color(hex: 0x4B477A), Color(hex: 0x8C6585),
                Color(hex: 0x7B5079), Color(hex: 0xD17D70), Color(hex: 0xF2A275),
                Color(hex: 0xFFC68E), Color(hex: 0xFFE1B9), Color(hex: 0xFFEBCF)
            ]
        case .day:
            return [
                Color(hex: 0x237BC8), Color(hex: 0x3E96DE), Color(hex: 0x67B5ED),
                Color(hex: 0x4B9EDC), Color(hex: 0x88C8F4), Color(hex: 0xB9E1FA),
                Color(hex: 0xBFE4FA), Color(hex: 0xE3F4FF), Color(hex: 0xF5FBFF)
            ]
        case .dusk:
            return [
                Color(hex: 0x172149), Color(hex: 0x31295F), Color(hex: 0x673B72),
                Color(hex: 0x4D3568), Color(hex: 0x99516E), Color(hex: 0xDB744E),
                Color(hex: 0xEF9A62), Color(hex: 0xFFC18A), Color(hex: 0xFFDEB4)
            ]
        case .night:
            return [
                Color(hex: 0x030511), Color(hex: 0x06091A), Color(hex: 0x0A0F27),
                Color(hex: 0x090D24), Color(hex: 0x111831), Color(hex: 0x1B2643),
                Color(hex: 0x1B2745), Color(hex: 0x2A3B5A), Color(hex: 0x354A68)
            ]
        }
    }

    var body: some View {
        if #available(iOS 18.0, *) {
            MeshGradient(
                width: 3,
                height: 3,
                points: [
                    SIMD2<Float>(0.00, 0.00), SIMD2<Float>(0.52, 0.00), SIMD2<Float>(1.00, 0.00),
                    SIMD2<Float>(0.00, 0.46), SIMD2<Float>(0.47, 0.54), SIMD2<Float>(1.00, 0.43),
                    SIMD2<Float>(0.00, 1.00), SIMD2<Float>(0.54, 0.94), SIMD2<Float>(1.00, 1.00)
                ],
                colors: colors,
                smoothsColors: true
            )
        } else {
            LinearGradient(
                colors: [colors[0], colors[4], colors[8]],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
}

private struct WeatherDeepStarField: View {
    let visibility: Double
    let time: Double
    var count = 520

    var body: some View {
        Canvas { context, size in
            for index in 0..<count {
                let star = makeStar(index: index, size: size)
                if let glow = star.glow {
                    context.fill(
                        Path(ellipseIn: glow),
                        with: .color(star.color.opacity(star.alpha * 0.13))
                    )
                }
                context.fill(
                    Path(ellipseIn: star.core),
                    with: .color(star.color.opacity(star.alpha))
                )
            }
        }
    }

    private func makeStar(index: Int, size: CGSize)
        -> (core: CGRect, glow: CGRect?, color: Color, alpha: Double) {
        let depth = index % 10
        let xSeed = noise(index, salt: 1.73)
        let ySeed = noise(index, salt: 5.17)
        let sizeSeed = noise(index, salt: 9.41)
        let warmth = noise(index, salt: 14.83)
        let twinkleSeed = noise(index, salt: 21.29)

        let x = xSeed * size.width
        let y = size.height * (0.018 + pow(ySeed, 1.12) * 0.70)
        let isNear = depth == 0 || depth == 7
        let isMid = depth <= 3
        let diameter: CGFloat = isNear
            ? 0.9 + sizeSeed * 1.55
            : (isMid ? 0.62 + sizeSeed * 0.92 : 0.38 + sizeSeed * 0.64)

        let slow = 0.5 + 0.5 * sin(
            time * (0.52 + Double(index % 11) * 0.045)
                + twinkleSeed * Double.pi * 2
        )
        let bright = 0.5 + 0.5 * sin(
            time * (1.55 + Double(index % 7) * 0.17)
                + warmth * 4.8
        )
        let shimmer = 0.78 * slow + 0.22 * bright
        let baseAlpha = (isNear ? 0.82 : (isMid ? 0.62 : 0.40))
            + (isNear ? 0.15 * shimmer : 0.18 * shimmer)

        let color: Color
        if warmth < 0.18 {
            color = Color(hex: 0xFFE7C2)
        } else if warmth > 0.78 {
            color = Color(hex: 0xD8E8FF)
        } else {
            color = Color(hex: 0xF7F8FF)
        }

        let core = CGRect(
            x: x - diameter / 2,
            y: y - diameter / 2,
            width: diameter,
            height: diameter
        )
        let glow = isNear
            ? CGRect(
                x: x - diameter * 2.1,
                y: y - diameter * 2.1,
                width: diameter * 4.2,
                height: diameter * 4.2
            )
            : nil
        return (core, glow, color, baseAlpha * visibility)
    }

    private func noise(_ index: Int, salt: Double) -> CGFloat {
        let value = sin(Double(index) * 12.9898 + salt * 78.233) * 43758.5453
        return CGFloat(value - floor(value))
    }
}

private struct WeatherForegroundStarField: View {
    let visibility: Double
    let time: Double
    var count = 24

    var body: some View {
        Canvas { context, size in
            for index in 0..<count {
                let star = makeStar(index: index, size: size)
                context.fill(
                    Path(ellipseIn: star.glow),
                    with: .color(Color(hex: 0xDDEAFF).opacity(star.alpha * 0.10))
                )
                context.fill(
                    Path(ellipseIn: star.core),
                    with: .color(Color.white.opacity(star.alpha))
                )
            }
        }
    }

    private func makeStar(index: Int, size: CGSize)
        -> (core: CGRect, glow: CGRect, alpha: Double) {
        let x = noise(index, salt: 31.7) * size.width
        let y = size.height
            * (0.035 + pow(noise(index, salt: 37.1), 1.18) * 0.58)
        let pulse = 0.5 + 0.5 * sin(
            time * (1.1 + Double(index % 5) * 0.23)
                + noise(index, salt: 44.3) * Double.pi * 2
        )
        let radius = 1.45 + noise(index, salt: 51.9) * 1.25
        let alpha = (0.48 + 0.48 * pulse) * visibility
        let core = CGRect(
            x: x - radius / 2,
            y: y - radius / 2,
            width: radius,
            height: radius
        )
        let glow = CGRect(
            x: x - radius * 2.8,
            y: y - radius * 2.8,
            width: radius * 5.6,
            height: radius * 5.6
        )
        return (core, glow, alpha)
    }

    private func noise(_ index: Int, salt: Double) -> CGFloat {
        let value = sin(Double(index) * 12.9898 + salt * 78.233) * 43758.5453
        return CGFloat(value - floor(value))
    }
}

struct MallSkyBackground: View {
    let look: MallWeatherLook
    var lightweight = false
    var paused = false

    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
    private var phase: MallSkyPhase { look.phase }

    var body: some View {
        TimelineView(.animation(
            minimumInterval: lightweight ? 1.0 / 8.0 : 1.0 / 12.0,
            paused: paused || !surfaceMotionActive
        )) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            GeometryReader { geometry in
                ZStack {
                    legacySkyGradient
                    if phase.isNight {
                        legacyStars(size: geometry.size, time: time)
                        legacyMoon(size: geometry.size, time: time)
                    } else {
                        legacySun(size: geometry.size, time: time)
                    }
                    legacyClouds(size: geometry.size, time: time)
                    if look.isFog || look.isOvercast {
                        legacyFog(size: geometry.size, time: time)
                    }
                    if look.isWet {
                        legacyRain(size: geometry.size, time: time)
                    }
                    if look.isSnow {
                        legacySnow(size: geometry.size, time: time)
                    }
                    if look.isThunder,
                       time.truncatingRemainder(dividingBy: 6.5) < 0.16 {
                        Color.white.opacity(0.42)
                    }
                }
            }
            .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private var legacySkyGradient: some View {
        ZStack {
            switch phase {
            case .dawn:
                LinearGradient(
                    colors: [Color(hex: 0x2A2E63), Color(hex: 0x8A5A86),
                             Color(hex: 0xF09A6A), Color(hex: 0xFFD9A8)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            case .day:
                LinearGradient(
                    colors: [Color(hex: 0x2E86E0), Color(hex: 0x63B4F2),
                             Color(hex: 0xBFE3FF), Color(hex: 0xEAF6FF)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            case .dusk:
                LinearGradient(
                    colors: [Color(hex: 0x1E2A5A), Color(hex: 0x6B3A78),
                             Color(hex: 0xE2603A), Color(hex: 0xFFC178)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            case .night:
                LinearGradient(
                    colors: [Color(hex: 0x070B1E), Color(hex: 0x141C46),
                             Color(hex: 0x2A2159), Color(hex: 0x120E2A)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

            if look.overcastAmt > 0.05 {
                Color(hex: 0x465064).opacity(look.overcastAmt * 0.42)
            }
        }
    }

    private func legacyStars(size: CGSize, time: Double) -> some View {
        Canvas(opaque: false, rendersAsynchronously: true) { context, canvasSize in
            let visibility = max(0, 1 - look.overcastAmt * 0.85)
            for index in 0..<(lightweight ? 28 : 40) {
                let star = legacyStarGeometry(index: index,
                                              canvasSize: canvasSize,
                                              time: time,
                                              visibility: visibility)
                context.fill(
                    Path(ellipseIn: star.rect),
                    with: .color(Color.white.opacity(star.opacity))
                )
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
    }

    private func legacyStarGeometry(
        index: Int,
        canvasSize: CGSize,
        time: Double,
        visibility: Double
    ) -> (rect: CGRect, opacity: Double) {
        let x = unitNoise(index, salt: 1.7) * canvasSize.width
        let y = unitNoise(index, salt: 5.3) * canvasSize.height * 0.68
        let speed = 0.7 + Double(index % 5) * 0.11
        let phase = unitNoise(index, salt: 8.9) * Double.pi * 2
        let pulse = 0.5 + 0.5 * sin(time * speed + phase)
        let radius = CGFloat(0.7 + unitNoise(index, salt: 11.2) * 1.4)
        let rect = CGRect(
            x: x - radius,
            y: y - radius,
            width: radius * 2,
            height: radius * 2
        )
        return (rect, (0.28 + pulse * 0.58) * visibility)
    }

    private func legacyMoon(size: CGSize, time: Double) -> some View {
        let breath = 0.5 + 0.5 * sin(time * 0.8)
        return ZStack {
            Circle()
                .fill(Color(hex: 0xFFF2C4).opacity(0.10 + breath * 0.06))
                .frame(width: 96, height: 96)
                .blur(radius: 10)
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xFFF9E2), Color(hex: 0xE8DCB0)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 58, height: 58)
        }
        .position(x: size.width * 0.78, y: size.height * 0.15)
        .opacity(max(0, 1 - look.overcastAmt * 0.8))
        .allowsHitTesting(false)
    }

    private func legacySun(size: CGSize, time: Double) -> some View {
        let breath = 0.5 + 0.5 * sin(time * 0.65)
        let color = phase == .dusk
            ? Color(hex: 0xFF9A3C)
            : (phase == .dawn ? Color(hex: 0xFFC46B) : Color(hex: 0xFFF3B0))
        return ZStack {
            Circle()
                .fill(color.opacity(0.16 + breath * 0.08))
                .frame(width: 112, height: 112)
                .blur(radius: 14)
            Circle()
                .fill(color)
                .frame(width: 56, height: 56)
        }
        .position(
            x: size.width * 0.76,
            y: size.height * (phase == .dawn ? 0.30 : (phase == .day ? 0.14 : 0.34))
        )
        .opacity(max(0, 1 - look.overcastAmt * 0.85))
        .allowsHitTesting(false)
    }

    private func legacyClouds(size: CGSize, time: Double) -> some View {
        let amount = look.overcastAmt
        let driftA = sin(time / 11) * size.width * 0.12
        let driftB = cos(time / 15) * size.width * 0.10
        let ink = look.isWet || look.isOvercast
            ? Color(hex: 0x5B6478)
            : (phase.isNight ? Color(hex: 0x2A3252) : Color.white)
        return ZStack {
            Capsule()
                .fill(ink.opacity(0.18 + amount * 0.30))
                .frame(width: size.width * 0.52, height: 28)
                .blur(radius: 7)
                .position(x: size.width * 0.48 + driftA, y: size.height * 0.25)
            Capsule()
                .fill(ink.opacity(0.14 + amount * 0.28))
                .frame(width: size.width * 0.38, height: 22)
                .blur(radius: 6)
                .position(x: size.width * 0.35 + driftB, y: size.height * 0.40)
            if amount > 0.45 {
                Capsule()
                    .fill(ink.opacity(0.12 + amount * 0.24))
                    .frame(width: size.width * 0.62, height: 20)
                    .blur(radius: 8)
                    .position(x: size.width * 0.58 + driftB, y: size.height * 0.58)
            }
        }
        .allowsHitTesting(false)
    }

    private func legacyFog(size: CGSize, time: Double) -> some View {
        let drift = sin(time / 12) * size.width * 0.08
        return ZStack {
            Capsule()
                .fill(Color.white.opacity(0.10))
                .frame(width: size.width * 1.12, height: 72)
                .blur(radius: 18)
                .position(x: size.width * 0.5 + drift, y: size.height * 0.66)
            Capsule()
                .fill(Color.white.opacity(0.07))
                .frame(width: size.width * 1.08, height: 54)
                .blur(radius: 16)
                .position(x: size.width * 0.5 - drift, y: size.height * 0.82)
        }
        .allowsHitTesting(false)
    }

    private func legacyRain(size: CGSize, time: Double) -> some View {
        Canvas(opaque: false, rendersAsynchronously: true) { context, canvasSize in
            for index in 0..<32 {
                let x = unitNoise(index, salt: 3.1) * canvasSize.width
                let speed = 0.78 + unitNoise(index, salt: 7.4) * 0.44
                let phase = (time * speed + unitNoise(index, salt: 11.8))
                    .truncatingRemainder(dividingBy: 1)
                let y = CGFloat(phase) * (canvasSize.height + 36) - 18
                var path = Path()
                path.move(to: CGPoint(x: x, y: y))
                path.addLine(to: CGPoint(x: x - 2.5, y: y + 13))
                context.stroke(
                    path,
                    with: .color(Color.white.opacity(0.34)),
                    style: StrokeStyle(lineWidth: 1.2, lineCap: .round)
                )
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
    }

    private func legacySnow(size: CGSize, time: Double) -> some View {
        Canvas(opaque: false, rendersAsynchronously: true) { context, canvasSize in
            for index in 0..<30 {
                let baseX = unitNoise(index, salt: 5.6) * canvasSize.width
                let phase = (
                    time * (0.045 + unitNoise(index, salt: 9.2) * 0.035)
                        + unitNoise(index, salt: 13.1)
                ).truncatingRemainder(dividingBy: 1)
                let y = CGFloat(phase) * (canvasSize.height + 30) - 15
                let x = baseX + CGFloat(sin(time * 0.45 + Double(index))) * 7
                let radius = CGFloat(1.2 + unitNoise(index, salt: 17.7) * 1.4)
                context.fill(
                    Path(ellipseIn: CGRect(
                        x: x - radius,
                        y: y - radius,
                        width: radius * 2,
                        height: radius * 2
                    )),
                    with: .color(Color.white.opacity(0.78))
                )
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
    }

    private func wave(_ t: Double, period: Double, mid: Double, amp: Double) -> CGFloat {
        CGFloat(mid + amp * cos(2 * Double.pi * t / (period * 2)))
    }

    private func breathe(_ t: Double, period: Double) -> Double {
        0.5 + 0.5 * cos(2 * Double.pi * t / period)
    }

    private func thunderPulse(_ t: Double) -> Double {
        let cycle = t.truncatingRemainder(dividingBy: 7.4)
        if cycle < 0.095 {
            return 1 - cycle / 0.095
        }
        if cycle > 0.19 && cycle < 0.255 {
            return (1 - (cycle - 0.19) / 0.065) * 0.54
        }
        return 0
    }

    @ViewBuilder private var sky: some View {
        let grey = look.overcastAmt
        ZStack {
            WeatherNativeSkyGradient(phase: phase)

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
        let blockingCloud = look.isFog ? 0.92 : look.overcastAmt
        let visibility = max(0, 1 - blockingCloud * 1.12)

        ZStack {
            if visibility > 0.01 {
                WeatherDeepStarField(
                    visibility: visibility,
                    time: t,
                    count: lightweight ? 160 : 520
                )
                WeatherForegroundStarField(
                    visibility: visibility,
                    time: t,
                    count: lightweight ? 8 : 24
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
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(hex: 0xFFF4C9).opacity(0.24 + k * 0.05),
                            Color(hex: 0xD9E0F6).opacity(0.08),
                            .clear
                        ],
                        center: .center,
                        startRadius: 8,
                        endRadius: 84
                    )
                )
                .frame(width: 168, height: 168)
                .blur(radius: 18)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            stops: [
                                .init(color: Color(hex: 0xFFFFF5), location: 0),
                                .init(color: Color(hex: 0xF3ECC9), location: 0.45),
                                .init(color: Color(hex: 0xCFC6A5), location: 0.83),
                                .init(color: Color(hex: 0x9E987F), location: 1)
                            ],
                            center: UnitPoint(x: 0.37, y: 0.32),
                            startRadius: 0,
                            endRadius: 38
                        )
                    )

                Ellipse()
                    .fill(Color(hex: 0xAFA988).opacity(0.18))
                    .frame(width: 18, height: 12)
                    .blur(radius: 2.4)
                    .offset(x: -10, y: -7)
                Ellipse()
                    .fill(Color(hex: 0xAAA385).opacity(0.15))
                    .frame(width: 12, height: 17)
                    .blur(radius: 2.8)
                    .offset(x: 10, y: 9)
                Ellipse()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: 18, height: 8)
                    .blur(radius: 3.2)
                    .offset(x: -9, y: -17)
            }
            .frame(width: 62, height: 62)
            .clipShape(Circle())
            .overlay {
                Circle().stroke(Color.white.opacity(0.22), lineWidth: 0.55)
            }
            .shadow(color: Color(hex: 0xFFF1C0).opacity(0.25 + 0.20 * k),
                    radius: 20)
        }
        .position(x: w * 0.78, y: h * 0.15)
        .opacity(max(0, 1 - look.overcastAmt * 1.22))
    }

    @ViewBuilder private func thunderFlash(w: CGFloat, h: CGFloat, t: Double) -> some View {
        let pulse = thunderPulse(t)
        Canvas(opaque: false, rendersAsynchronously: true) { context, size in
            guard pulse > 0.01 else { return }

            context.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .radialGradient(
                    Gradient(colors: [
                        Color(hex: 0xE9F2FF).opacity(0.31 * pulse),
                        Color(hex: 0xAEC7F2).opacity(0.13 * pulse),
                        .clear
                    ]),
                    center: CGPoint(x: size.width * 0.64, y: size.height * 0.09),
                    startRadius: 0,
                    endRadius: size.width * 0.92
                )
            )

            var bolt = Path()
            bolt.move(to: CGPoint(x: size.width * 0.66, y: size.height * 0.07))
            bolt.addLine(to: CGPoint(x: size.width * 0.61, y: size.height * 0.20))
            bolt.addLine(to: CGPoint(x: size.width * 0.65, y: size.height * 0.19))
            bolt.addLine(to: CGPoint(x: size.width * 0.58, y: size.height * 0.36))
            context.stroke(
                bolt,
                with: .color(Color(hex: 0xD8E8FF).opacity(0.48 * pulse)),
                style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round)
            )
            context.stroke(
                bolt,
                with: .color(Color.white.opacity(0.85 * pulse)),
                style: StrokeStyle(lineWidth: 0.85, lineCap: .round, lineJoin: .round)
            )

            var branch = Path()
            branch.move(to: CGPoint(x: size.width * 0.615, y: size.height * 0.205))
            branch.addLine(to: CGPoint(x: size.width * 0.55, y: size.height * 0.265))
            context.stroke(
                branch,
                with: .color(Color(hex: 0xDDEBFF).opacity(0.38 * pulse)),
                style: StrokeStyle(lineWidth: 1.15, lineCap: .round)
            )
        }
        .frame(width: w, height: h)
        .blendMode(.screen)
        .allowsHitTesting(false)
    }

    @ViewBuilder private func orb(w: CGFloat, h: CGFloat, t: Double) -> some View {
        let y: CGFloat = phase == .dawn ? 0.30 : (phase == .day ? 0.14 : 0.34)
        let sunSize: CGFloat = phase == .day ? 64 : 58

        WeatherSkySun(phase: phase, time: t, size: sunSize)
        .position(x: w * 0.76, y: h * y)
        .opacity(max(0.18, 1 - look.overcastAmt * 0.82))
    }

    private var cloudPalette: (light: Color, middle: Color, shadow: Color) {
        if look.isThunder {
            return (
                Color(hex: phase.isNight ? 0x8593AA : 0xB8C1CC),
                Color(hex: phase.isNight ? 0x44506A : 0x68778A),
                Color(hex: phase.isNight ? 0x121B2D : 0x2D3A4B)
            )
        }
        if look.isRain || look.isDrizzle || look.isOvercast {
            return (
                Color(hex: phase.isNight ? 0x8D9AB2 : 0xC5CDD6),
                Color(hex: phase.isNight ? 0x4C5B75 : 0x748395),
                Color(hex: phase.isNight ? 0x1A263A : 0x354456)
            )
        }
        if phase.isNight {
            return (
                Color(hex: 0x8F9DBB),
                Color(hex: 0x566684),
                Color(hex: 0x293650)
            )
        }
        return (
            Color(hex: 0xFFFFFF),
            Color(hex: 0xE1EAF4),
            Color(hex: 0x9FB2C5)
        )
    }

    @ViewBuilder private func clouds(w: CGFloat, h: CGFloat, t: Double) -> some View {
        let amt = look.overcastAmt
        let stormSpeed = look.isThunder ? 1.62 : (look.isRain ? 1.38 : 1.0)
        let farX = wave(t * stormSpeed, period: 26, mid: 0.20, amp: 0.44)
        let middleX = wave(t * stormSpeed, period: 19, mid: 0.68, amp: 0.34)
        let mainX = wave(t * stormSpeed, period: 13, mid: 0.36, amp: 0.30)
        let nearX = wave(t * stormSpeed, period: 9.5, mid: 0.62, amp: 0.34)
        let verticalPulse = CGFloat(sin(t * (look.isThunder ? 0.22 : 0.13)) * 0.006)
        let palette = cloudPalette

        ZStack {
            if amt > 0.06 && (!lightweight || amt > 0.32) {
                WeatherCloudBank(
                    width: w * 0.58,
                    height: 34,
                    light: palette.light.opacity(0.72),
                    middle: palette.middle.opacity(0.74),
                    shadow: palette.shadow,
                    opacity: 0.10 + amt * 0.26,
                    blur: 6.5,
                    mirrored: true
                )
                .position(x: w * farX, y: h * (0.18 + verticalPulse * 0.4))
            }

            if amt > 0.13 && (!lightweight || amt > 0.50) {
                WeatherCloudBank(
                    width: w * 0.50,
                    height: 42,
                    light: palette.light,
                    middle: palette.middle,
                    shadow: palette.shadow,
                    opacity: 0.14 + amt * 0.33,
                    blur: 3.8
                )
                .position(x: w * middleX, y: h * (0.32 + verticalPulse))
            }

            if amt > 0.20 && !lightweight {
                WeatherCloudBank(
                    width: w * 0.66,
                    height: 61,
                    light: palette.light,
                    middle: palette.middle,
                    shadow: palette.shadow,
                    opacity: 0.18 + amt * 0.41,
                    blur: 1.45,
                    mirrored: true
                )
                .position(x: w * mainX, y: h * (0.49 - verticalPulse * 0.7))
            }

            if amt > 0.26 && !lightweight {
                WeatherCloudBank(
                    width: w * 0.83,
                    height: 78,
                    light: palette.light,
                    middle: palette.middle,
                    shadow: palette.shadow,
                    opacity: 0.18 + amt * 0.40,
                    blur: 0.65
                )
                .position(x: w * nearX, y: h * (0.68 + verticalPulse * 0.5))
            }
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder private func fog(w: CGFloat, h: CGFloat, t: Double) -> some View {
        let strength = look.isFog ? 1.0 : 0.34
        Canvas(opaque: false, rendersAsynchronously: true) { context, size in
            for index in 0..<11 {
                let xSeed = unitNoise(index, salt: 4.3)
                let ySeed = unitNoise(index, salt: 9.7)
                let phase = unitNoise(index, salt: 15.1) * Double.pi * 2
                let speed = 0.035 + Double(index % 4) * 0.012
                let drift = CGFloat(sin(t * speed + phase))
                let width = size.width * CGFloat(0.46 + unitNoise(index, salt: 20.5) * 0.62)
                let height = size.height * CGFloat(0.045 + unitNoise(index, salt: 25.9) * 0.075)
                let x = size.width * xSeed + drift * size.width * 0.12
                let y = size.height * (0.44 + ySeed * 0.44)
                let rect = CGRect(
                    x: x - width / 2,
                    y: y - height / 2,
                    width: width,
                    height: height
                )
                context.fill(
                    Path(ellipseIn: rect),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color.white.opacity(0.13 * strength),
                            Color(hex: 0xD5E0ED).opacity(0.065 * strength),
                            .clear
                        ]),
                        center: CGPoint(x: rect.midX, y: rect.midY),
                        startRadius: 0,
                        endRadius: max(rect.width * 0.52, 1)
                    )
                )
            }
        }
        .frame(width: w, height: h)
        .drawingGroup(opaque: false, colorMode: .linear)
        .allowsHitTesting(false)
    }

    @ViewBuilder private func rain(w: CGFloat, h: CGFloat, t: Double) -> some View {
        Canvas(opaque: false, rendersAsynchronously: true) { context, size in
            let heavy = look.isThunder || look.isRain
            let counts: [Int]
            if lightweight {
                counts = heavy ? [36, 22, 10] : [24, 14, 8]
            } else {
                counts = heavy ? [72, 48, 24] : [42, 28, 14]
            }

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
        Canvas(opaque: false, rendersAsynchronously: true) { context, size in
            for index in 0..<(lightweight ? 90 : 140) {
                let layer = index % 3
                let xSeed = unitNoise(index, salt: 2.3)
                let ySeed = unitNoise(index, salt: 7.1)
                let sizeSeed = unitNoise(index, salt: 12.9)
                let speed = (layer == 0 ? 0.036 : (layer == 1 ? 0.060 : 0.092))
                    + sizeSeed * 0.012
                let fall = (t * speed + ySeed).truncatingRemainder(dividingBy: 1)
                let wind = CGFloat(sin(t * (0.34 + sizeSeed * 0.20)
                                         + Double(index) * 0.61))
                let radius: CGFloat = layer == 0
                    ? 0.55 + sizeSeed * 0.7
                    : (layer == 1 ? 1.0 + sizeSeed * 1.15 : 1.8 + sizeSeed * 2.0)
                let x = xSeed * size.width + wind * (6 + CGFloat(layer) * 7)
                let y = CGFloat(fall) * (size.height + 34) - 17
                let alpha: Double = layer == 0 ? 0.42 : (layer == 1 ? 0.70 : 0.92)
                let flake = CGRect(
                    x: x - radius,
                    y: y - radius,
                    width: radius * 2,
                    height: radius * 2
                )
                context.fill(
                    Path(ellipseIn: flake),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color.white.opacity(alpha),
                            Color(hex: 0xE8F3FF).opacity(alpha * 0.72),
                            Color(hex: 0xBFD2EB).opacity(alpha * 0.14)
                        ]),
                        center: CGPoint(x: flake.midX - radius * 0.25,
                                        y: flake.midY - radius * 0.25),
                        startRadius: 0,
                        endRadius: max(radius, 0.6)
                    )
                )

                if layer == 2 && index % 7 == 0 {
                    let arm = radius * 2.5
                    for angle in [0.0, Double.pi / 3, Double.pi * 2 / 3] {
                        let dx = CGFloat(cos(angle)) * arm
                        let dy = CGFloat(sin(angle)) * arm
                        var path = Path()
                        path.move(to: CGPoint(x: x - dx, y: y - dy))
                        path.addLine(to: CGPoint(x: x + dx, y: y + dy))
                        context.stroke(
                            path,
                            with: .color(Color.white.opacity(alpha * 0.36)),
                            style: StrokeStyle(lineWidth: 0.45, lineCap: .round)
                        )
                    }
                }
            }
        }
        .frame(width: w, height: h)
        .drawingGroup(opaque: false, colorMode: .linear)
        .allowsHitTesting(false)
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
            MallSkyBackground(look: L2, lightweight: true)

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
