import SwiftUI
import UIKit
import CoreImage

/// Wallpaper images stay pinned independently from the general chat-image
/// LRU. A busy conversation list must not evict the active wallpaper and
/// force a visible placeholder/decode on the next entry.
final class ChatWallpaperMemoryCache {
    static let shared = ChatWallpaperMemoryCache()

    private let cache = NSCache<NSString, UIImage>()

    private init() {
        cache.countLimit = 4
        cache.totalCostLimit = 64 * 1024 * 1024
    }

    func get(_ path: String) -> UIImage? {
        guard !path.isEmpty else { return nil }
        return cache.object(
            forKey: ImageCacheKey.stablePath(path) as NSString
        )
    }

    func put(_ path: String, _ image: UIImage) {
        guard !path.isEmpty else { return }
        let pixels: Int
        if let cg = image.cgImage {
            pixels = max(1, cg.width * cg.height * 4)
        } else {
            pixels = max(
                1,
                Int(image.size.width * image.scale
                    * image.size.height * image.scale * 4)
            )
        }
        cache.setObject(
            image,
            forKey: ImageCacheKey.stablePath(path) as NSString,
            cost: pixels
        )
    }
}

struct ChatDefaultWallpaper: View {
    var preset: ChatAppearancePreset? = nil
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if preset == .whatsapp && scheme == .dark {
            Color(hex: 0x151517)
                .ignoresSafeArea()
        } else {
            ZStack {
            if let preset {
                ChatThemeBackdrop(preset: preset)
            } else if scheme == .light {
                LinearGradient(
                    colors: [
                        Color(hex: 0xFDFDFB),
                        Color(hex: 0xF6F7F4),
                        Color(hex: 0xEBEEEA)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [
                        Color.white.opacity(0.98),
                        Color.white.opacity(0.40),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.14, y: 0.06),
                    startRadius: 2,
                    endRadius: 430
                )

                RadialGradient(
                    colors: [
                        Color(hex: 0xD7E7E4).opacity(0.52),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.92, y: 0.82),
                    startRadius: 8,
                    endRadius: 430
                )

                RadialGradient(
                    colors: [
                        Color(hex: 0xF6EBDD).opacity(0.38),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.12, y: 0.94),
                    startRadius: 8,
                    endRadius: 360
                )

                LinearGradient(
                    colors: [
                        Color.white.opacity(0.32),
                        Color.clear,
                        Color(hex: 0x56635D).opacity(0.045)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            } else {
                LinearGradient(
                    colors: [
                        Color(hex: 0x050505),
                        Color.black,
                        Color.black
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [
                        Color.white.opacity(0.022),
                        Color.white.opacity(0.008),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.15, y: 0.06),
                    startRadius: 2,
                    endRadius: 520
                )

                RadialGradient(
                    colors: [
                        Color(hex: 0x8E8E93).opacity(0.020),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.92, y: 0.84),
                    startRadius: 4,
                    endRadius: 430
                )

                LinearGradient(
                    colors: [
                        Color.white.opacity(0.012),
                        Color.clear,
                        Color.black.opacity(0.10)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

                if scheme == .dark {
                    ChatMaterialGrainOverlay()
                }
            }
            .ignoresSafeArea()
        }
    }
}

/// 每个聊天主题都有独立场景，不是只把消息底色换成一个纯色。
/// 所有图形都是静态 SwiftUI 绘制，不启动动画或额外 CADisplayLink。
struct ChatThemeBackdrop: View {
    let preset: ChatAppearancePreset
    @Environment(\.colorScheme) private var scheme

    private var dark: Bool {
        scheme == .dark && preset != .liquidGlass
    }
    private var conversationCanvas: Color {
        dark ? Color(hex: 0x151517) : C.luminousCanvas
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                preset.canvas
                scene(size: geo.size)
                LinearGradient(
                    colors: [
                        Color.white.opacity(dark ? 0.024 : 0.035),
                        Color.clear,
                        Color.black.opacity(dark ? 0.20 : 0.015)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
    }

    @ViewBuilder
    private func scene(size: CGSize) -> some View {
        switch preset {
        case .whatsapp:
            whatsappScene(size: size)
        case .liquidGlass:
            liquidGlassScene(size: size)
        case .aurora:
            auroraScene(size: size)
        case .porcelain:
            porcelainScene(size: size)
        case .olive:
            oliveScene(size: size)
        case .champagne:
            champagneScene(size: size)
        case .midnight:
            midnightScene(size: size)
        case .rose:
            roseScene(size: size)
        case .ocean:
            oceanScene(size: size)
        case .sage:
            sageScene(size: size)
        case .lavender:
            lavenderScene(size: size)
        case .sunset:
            sunsetScene(size: size)
        case .graphite:
            graphiteScene(size: size)
        case .mint:
            mintScene(size: size)
        case .sand:
            sandScene(size: size)
        }
    }

    /// 无色液态玻璃场景。聊天页和主题预览共用这一张画布：保持高明度
    /// 冷白底，但让折射带、玻璃片和边缘高光有足够明暗差，透明气泡才会
    /// 真正“透”出背后的纹理；全程静态绘制，不启动运行时模糊。
    private func liquidGlassScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: 0xF9FCFD),
                    Color(hex: 0xCDE4EE),
                    Color(hex: 0xF1F7FA)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [
                    Color.white.opacity(0.72),
                    Color.white.opacity(0.24),
                    Color.clear
                ],
                center: UnitPoint(x: 0.16, y: 0.08),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.76
            )

            RadialGradient(
                colors: [
                    Color(hex: 0x7FC4DC).opacity(0.42),
                    Color.clear
                ],
                center: UnitPoint(x: 0.90, y: 0.76),
                startRadius: 8,
                endRadius: max(size.width, size.height) * 0.74
            )

            RadialGradient(
                colors: [
                    Color(hex: 0xB9B5EC).opacity(0.30),
                    Color.clear
                ],
                center: UnitPoint(x: 0.22, y: 0.54),
                startRadius: 20,
                endRadius: max(size.width, size.height) * 0.54
            )

            Canvas { context, canvas in
                let width = canvas.width
                let height = canvas.height
                let unit = max(width, height)

                let upperRibbon = Path { path in
                    path.move(to: CGPoint(x: -0.08 * width,
                                          y: 0.22 * height))
                    path.addCurve(
                        to: CGPoint(x: 0.58 * width,
                                    y: 0.07 * height),
                        control1: CGPoint(x: 0.16 * width,
                                          y: -0.02 * height),
                        control2: CGPoint(x: 0.43 * width,
                                          y: 0.17 * height)
                    )
                    path.addCurve(
                        to: CGPoint(x: 1.07 * width,
                                    y: 0.34 * height),
                        control1: CGPoint(x: 0.75 * width,
                                          y: -0.02 * height),
                        control2: CGPoint(x: 0.94 * width,
                                          y: 0.18 * height)
                    )
                    path.addCurve(
                        to: CGPoint(x: 0.50 * width,
                                    y: 0.36 * height),
                        control1: CGPoint(x: 0.90 * width,
                                          y: 0.46 * height),
                        control2: CGPoint(x: 0.72 * width,
                                          y: 0.29 * height)
                    )
                    path.addCurve(
                        to: CGPoint(x: -0.08 * width,
                                    y: 0.22 * height),
                        control1: CGPoint(x: 0.28 * width,
                                          y: 0.44 * height),
                        control2: CGPoint(x: 0.16 * width,
                                          y: 0.36 * height)
                    )
                    path.closeSubpath()
                }
                liquidRibbon(
                    upperRibbon,
                    from: CGPoint(x: 0, y: 0),
                    to: CGPoint(x: width, y: height * 0.44),
                    tint: Color(hex: 0x8ACCE3),
                    in: &context
                )

                let lowerRibbon = Path { path in
                    path.move(to: CGPoint(x: -0.10 * width,
                                          y: 0.78 * height))
                    path.addCurve(
                        to: CGPoint(x: 0.50 * width,
                                    y: 0.62 * height),
                        control1: CGPoint(x: 0.15 * width,
                                          y: 0.94 * height),
                        control2: CGPoint(x: 0.31 * width,
                                          y: 0.60 * height)
                    )
                    path.addCurve(
                        to: CGPoint(x: 1.08 * width,
                                    y: 0.73 * height),
                        control1: CGPoint(x: 0.68 * width,
                                          y: 0.65 * height),
                        control2: CGPoint(x: 0.88 * width,
                                          y: 0.82 * height)
                    )
                    path.addCurve(
                        to: CGPoint(x: 0.48 * width,
                                    y: 0.89 * height),
                        control1: CGPoint(x: 0.90 * width,
                                          y: 0.88 * height),
                        control2: CGPoint(x: 0.68 * width,
                                          y: 0.80 * height)
                    )
                    path.addCurve(
                        to: CGPoint(x: -0.10 * width,
                                    y: 0.78 * height),
                        control1: CGPoint(x: 0.24 * width,
                                          y: 0.99 * height),
                        control2: CGPoint(x: 0.10 * width,
                                          y: 0.88 * height)
                    )
                    path.closeSubpath()
                }
                liquidRibbon(
                    lowerRibbon,
                    from: CGPoint(x: width,
                                  y: height * 0.58),
                    to: CGPoint(x: 0, y: height),
                    tint: Color(hex: 0xB9B2EA),
                    in: &context
                )

                liquidPane(
                    center: CGPoint(x: width * 0.78,
                                    y: height * 0.22),
                    size: CGSize(
                        width: width * 0.36,
                        height: unit * 0.18
                    ),
                    angle: -17,
                    tint: Color(hex: 0x82C8E2),
                    in: &context
                )

                liquidPane(
                    center: CGPoint(x: width * 0.20,
                                    y: height * 0.70),
                    size: CGSize(
                        width: width * 0.30,
                        height: unit * 0.15
                    ),
                    angle: 15,
                    tint: Color(hex: 0xB2A9E8),
                    in: &context
                )

                for index in 0..<6 {
                    let side = unit * (0.34 + CGFloat(index) * 0.075)
                    let rect = CGRect(
                        x: width * 0.55 - side * 0.5
                            + CGFloat(index % 3) * 18,
                        y: height * 0.36 - side * 0.42
                            + CGFloat(index) * 20,
                        width: side,
                        height: side
                    )
                    context.stroke(
                        Path(ellipseIn: rect),
                        with: .color(
                            index.isMultiple(of: 2)
                                ? Color.white.opacity(0.52)
                                : Color(hex: 0x4F778A).opacity(0.11)
                        ),
                        lineWidth: index.isMultiple(of: 2) ? 0.9 : 0.6
                    )
                }
            }
            .allowsHitTesting(false)

            LinearGradient(
                colors: [
                    Color.white.opacity(0.14),
                    Color.white.opacity(0.02),
                    Color(hex: 0x5E7E8D).opacity(0.03)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .allowsHitTesting(false)
        }
    }

    private func liquidRibbon(
        _ path: Path,
        from startPoint: CGPoint,
        to endPoint: CGPoint,
        tint: Color,
        in context: inout GraphicsContext
    ) {
        context.fill(
            path,
            with: .linearGradient(
                Gradient(colors: [
                    Color.white.opacity(0.66),
                    tint.opacity(0.44),
                    Color.white.opacity(0.10),
                    Color.clear
                ]),
                startPoint: startPoint,
                endPoint: endPoint
            )
        )
        context.stroke(
            path,
            with: .linearGradient(
                Gradient(colors: [
                    Color.white.opacity(0.94),
                    Color.white.opacity(0.26),
                    Color(hex: 0x667F8D).opacity(0.15)
                ]),
                startPoint: startPoint,
                endPoint: endPoint
            ),
            lineWidth: 0.9
        )
    }

    private func liquidPane(
        center: CGPoint,
        size paneSize: CGSize,
        angle: Double,
        tint: Color,
        in context: inout GraphicsContext
    ) {
        context.drawLayer { layer in
            layer.translateBy(x: center.x, y: center.y)
            layer.rotate(by: .degrees(angle))
            let rect = CGRect(
                x: -paneSize.width / 2,
                y: -paneSize.height / 2,
                width: paneSize.width,
                height: paneSize.height
            )
            let pane = RoundedRectangle(
                cornerRadius: min(
                    paneSize.width,
                    paneSize.height
                ) * 0.34,
                style: .continuous
            ).path(in: rect)
            layer.fill(
                pane,
                with: .linearGradient(
                    Gradient(colors: [
                        Color.white.opacity(0.60),
                        tint.opacity(0.30),
                        Color.white.opacity(0.08)
                    ]),
                    startPoint: CGPoint(
                        x: rect.minX,
                        y: rect.minY
                    ),
                    endPoint: CGPoint(
                        x: rect.maxX,
                        y: rect.maxY
                    )
                )
            )
            layer.stroke(
                pane,
                with: .linearGradient(
                    Gradient(colors: [
                        Color.white.opacity(0.96),
                        Color.white.opacity(0.24),
                        Color(hex: 0x607985).opacity(0.16)
                    ]),
                    startPoint: CGPoint(
                        x: rect.minX,
                        y: rect.minY
                    ),
                    endPoint: CGPoint(
                        x: rect.maxX,
                        y: rect.maxY
                    )
                ),
                lineWidth: 1
            )
        }
    }

    private func whatsappScene(size: CGSize) -> some View {
        ZStack {
            if dark {
                conversationCanvas
            } else {
                LinearGradient(
                    colors: [
                        Color(hex: 0xFDFDFB),
                        Color(hex: 0xF8F9F6),
                        Color(hex: 0xEEF1ED)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }

            RadialGradient(
                colors: [
                    Color(hex: 0x25D366).opacity(dark ? 0.040 : 0.044),
                    Color.clear
                ],
                center: dark
                    ? UnitPoint(x: 0.86, y: 0.10)
                    : UnitPoint(x: 0.90, y: 0.14),
                startRadius: dark ? 2 : 10,
                endRadius: max(size.width, size.height)
                    * (dark ? 0.66 : 0.72)
            )

            Canvas { context, canvas in
                let ink = Color(hex: dark ? 0xB8C5BE : 0x5E6B60)
                    .opacity(dark ? 0.030 : 0.034)
                for row in 0..<7 {
                    for column in 0..<4 {
                        let x = CGFloat(column) * canvas.width / 3.35
                            + CGFloat((row % 2) * 38) - 18
                        let y = CGFloat(row) * canvas.height / 6.3
                            + CGFloat(column % 2) * 23

                        var curl = Path()
                        curl.move(to: CGPoint(x: x - 20, y: y + 4))
                        curl.addCurve(
                            to: CGPoint(x: x + 9, y: y - 7),
                            control1: CGPoint(x: x - 8, y: y - 18),
                            control2: CGPoint(x: x + 18, y: y + 13)
                        )
                        context.stroke(curl, with: .color(ink), lineWidth: 0.72)

                        var loop = Path()
                        loop.addEllipse(in: CGRect(
                            x: x + 15,
                            y: y + 17,
                            width: 12,
                            height: 7
                        ))
                        context.stroke(loop, with: .color(ink.opacity(0.72)),
                                       lineWidth: 0.62)

                        if (row + column).isMultiple(of: 3) {
                            var spark = Path()
                            let center = CGPoint(x: x + 42, y: y + 8)
                            spark.move(to: CGPoint(x: center.x, y: center.y - 3.5))
                            spark.addLine(to: CGPoint(x: center.x + 1, y: center.y - 1))
                            spark.addLine(to: CGPoint(x: center.x + 3.5, y: center.y))
                            spark.addLine(to: CGPoint(x: center.x + 1, y: center.y + 1))
                            spark.addLine(to: CGPoint(x: center.x, y: center.y + 3.5))
                            spark.addLine(to: CGPoint(x: center.x - 1, y: center.y + 1))
                            spark.addLine(to: CGPoint(x: center.x - 3.5, y: center.y))
                            spark.addLine(to: CGPoint(x: center.x - 1, y: center.y - 1))
                            spark.closeSubpath()
                            context.stroke(
                                spark,
                                with: .color(ink.opacity(0.58)),
                                lineWidth: 0.58
                            )
                        }
                    }
                }
            }
            .opacity(0.92)

            LinearGradient(
                colors: dark
                    ? [Color.white.opacity(0.010), Color.clear]
                    : [
                        Color.white.opacity(0.36),
                        Color.white.opacity(0.08),
                        Color.clear
                    ],
                startPoint: .topLeading,
                endPoint: .center
            )
        }
    }

    private func auroraScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x03100F), Color(hex: 0x071B1D), Color(hex: 0x09060F)]
                    : [Color(hex: 0xF7FCFB), Color(hex: 0xEAF5F3), Color(hex: 0xF1EDFA)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color(hex: 0x2DD4BF).opacity(dark ? 0.24 : 0.20), Color.clear],
                center: UnitPoint(x: 0.78, y: 0.12),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.72
            )

            RadialGradient(
                colors: [Color(hex: 0x8B7CF6).opacity(dark ? 0.20 : 0.13), Color.clear],
                center: UnitPoint(x: 0.12, y: 0.72),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.62
            )

            Canvas { context, canvas in
                let teal = Color(hex: dark ? 0x5EEAD4 : 0x34A99F)
                    .opacity(dark ? 0.16 : 0.12)
                let violet = Color(hex: dark ? 0xB9A8FF : 0x8B7CF6)
                    .opacity(dark ? 0.12 : 0.08)
                for index in 0..<4 {
                    let offset = CGFloat(index) * 54
                    var ribbon = Path()
                    ribbon.move(to: CGPoint(x: -30, y: canvas.height * 0.24 + offset))
                    ribbon.addCurve(
                        to: CGPoint(x: canvas.width + 30,
                                    y: canvas.height * 0.42 + offset * 0.45),
                        control1: CGPoint(x: canvas.width * 0.28,
                                          y: canvas.height * 0.08 + offset),
                        control2: CGPoint(x: canvas.width * 0.68,
                                          y: canvas.height * 0.58 + offset)
                    )
                    context.stroke(
                        ribbon,
                        with: .color(index.isMultiple(of: 2) ? teal : violet),
                        lineWidth: index == 1 ? 1.15 : 0.72
                    )
                }
            }
        }
    }

    private func porcelainScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x060708), Color(hex: 0x101316), Color(hex: 0x070809)]
                    : [Color(hex: 0xFCFDFD), Color(hex: 0xF0F3F4), Color(hex: 0xE7ECEF)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color.white.opacity(dark ? 0.09 : 0.46), Color.clear],
                center: UnitPoint(x: 0.18, y: 0.06),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.70
            )

            RadialGradient(
                colors: [Color(hex: 0x7393A6).opacity(dark ? 0.09 : 0.10), Color.clear],
                center: UnitPoint(x: 0.86, y: 0.88),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.66
            )

            Canvas { context, canvas in
                let ink = Color(hex: dark ? 0xD7E0E6 : 0x65737C)
                    .opacity(dark ? 0.035 : 0.055)
                for index in 0..<7 {
                    let y = canvas.height * (0.18 + CGFloat(index) * 0.115)
                    var line = Path()
                    line.move(to: CGPoint(x: 0, y: y))
                    line.addLine(to: CGPoint(x: canvas.width, y: y - 18))
                    context.stroke(line, with: .color(ink), lineWidth: 0.55)
                }
            }
            .blendMode(.softLight)
        }
    }

    private func oliveScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x070804), Color(hex: 0x11140B), Color(hex: 0x080905)]
                    : [Color(hex: 0xFCFBF5), Color(hex: 0xF0EFE5), Color(hex: 0xE6E6D9)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color(hex: 0xA7B576).opacity(dark ? 0.13 : 0.18), Color.clear],
                center: UnitPoint(x: 0.82, y: 0.14),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.68
            )

            ForEach(0..<8, id: \.self) { index in
                Capsule(style: .continuous)
                    .fill(
                        Color(hex: index.isMultiple(of: 2) ? 0x5E6A3D : 0xA7B576)
                            .opacity(dark ? 0.055 : 0.075)
                    )
                    .frame(
                        width: CGFloat(20 + index % 3 * 9),
                        height: CGFloat(104 + index * 9)
                    )
                    .rotationEffect(.degrees(Double(index * 29 - 74)))
                    .position(
                        x: CGFloat((index * 31 + 7) % 93) / 100 * size.width,
                        y: CGFloat((index * 19 + 15) % 88) / 100 * size.height
                    )
            }
        }
    }

    private func champagneScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x030302), Color(hex: 0x0E0C08), Color(hex: 0x050403)]
                    : [Color(hex: 0xFFFCF5), Color(hex: 0xF5EFE2), Color(hex: 0xEBE2D1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color(hex: 0xD6B86A).opacity(dark ? 0.20 : 0.22), Color.clear],
                center: UnitPoint(x: 0.82, y: 0.10),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.70
            )

            AngularGradient(
                colors: [
                    Color(hex: 0xD6B86A).opacity(dark ? 0.06 : 0.08),
                    Color.clear,
                    Color.white.opacity(dark ? 0.035 : 0.20),
                    Color.clear
                ],
                center: UnitPoint(x: 0.72, y: 0.24),
                startAngle: .degrees(0),
                endAngle: .degrees(360)
            )

            Canvas { context, canvas in
                let ink = Color(hex: 0xD6B86A).opacity(dark ? 0.075 : 0.10)
                for index in 0..<9 {
                    let x = CGFloat(index) * 42 - canvas.height * 0.18
                    var path = Path()
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x + canvas.height * 0.72, y: canvas.height))
                    context.stroke(path, with: .color(ink), lineWidth: 0.62)
                }
            }
            .blendMode(.softLight)
        }
    }

    private func midnightScene(size: CGSize) -> some View {
        ZStack {
            midnightBase(size: size)
            midnightStars(size: size)
        }
    }

    private func midnightBase(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x000105), Color(hex: 0x020711), Color(hex: 0x000000)]
                    : [Color(hex: 0xF7F8FC), Color(hex: 0xEDF2FA), Color(hex: 0xE9EDF6)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color(hex: 0x0A84FF).opacity(dark ? 0.19 : 0.15), Color.clear],
                center: UnitPoint(x: 0.84, y: 0.10),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.78
            )

            RadialGradient(
                colors: [Color(hex: 0x4C4FA8).opacity(dark ? 0.12 : 0.07), Color.clear],
                center: UnitPoint(x: 0.08, y: 0.92),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.65
            )
        }
    }

    private func midnightStars(size: CGSize) -> some View {
        MidnightStarField()
            .fill(Color.white.opacity(dark ? 0.25 : 0.30))
            .frame(width: size.width, height: size.height)
    }

    private func roseScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x080405), Color(hex: 0x12090D), Color(hex: 0x090607)]
                    : [Color(hex: 0xFCF7F8), Color(hex: 0xF7E9EE), Color(hex: 0xF2E3E8)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(RadialGradient(
                    colors: [Color(hex: 0xD94A6A).opacity(dark ? 0.21 : 0.18), Color.clear],
                    center: .center,
                    startRadius: 2,
                    endRadius: size.width * 0.58
                ))
                .frame(width: size.width * 1.18, height: size.width * 1.18)
                .position(x: size.width * 0.86, y: size.height * 0.16)

            Circle()
                .fill(RadialGradient(
                    colors: [Color(hex: 0xF0A7B7).opacity(dark ? 0.08 : 0.24), Color.clear],
                    center: .center,
                    startRadius: 2,
                    endRadius: size.width * 0.52
                ))
                .frame(width: size.width, height: size.width)
                .position(x: size.width * 0.14, y: size.height * 0.82)

            Ellipse()
                .stroke(Color.white.opacity(dark ? 0.035 : 0.32), lineWidth: 0.8)
                .frame(width: size.width * 0.82, height: size.width * 0.42)
                .rotationEffect(.degrees(-24))
                .position(x: size.width * 0.62, y: size.height * 0.62)
        }
    }

    private func oceanScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x001521), Color(hex: 0x002A38), Color(hex: 0x001018)]
                    : [Color(hex: 0xF2FAFF), Color(hex: 0xE3F3FB), Color(hex: 0xD7EDF7)],
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [Color(hex: 0x40C7F4).opacity(dark ? 0.15 : 0.20), Color.clear],
                center: UnitPoint(x: 0.15, y: 0.08),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.60
            )

            Canvas { context, canvas in
                let ink = Color(hex: dark ? 0x8DDCF1 : 0x2D9FC0)
                    .opacity(dark ? 0.075 : 0.12)
                for line in 0..<6 {
                    let baseline = canvas.height * (0.34 + CGFloat(line) * 0.105)
                    var path = Path()
                    path.move(to: CGPoint(x: -20, y: baseline))
                    for x in stride(from: CGFloat(-20), through: canvas.width + 20, by: 14) {
                        let y = baseline
                            + sin((x + CGFloat(line) * 31) / 54) * 8
                            + sin((x - CGFloat(line) * 17) / 27) * 3
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                    context.stroke(path, with: .color(ink), lineWidth: line == 0 ? 1 : 0.7)
                }
            }
        }
    }

    private func sageScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x061009), Color(hex: 0x0B1810), Color(hex: 0x07100A)]
                    : [Color(hex: 0xF8FBF6), Color(hex: 0xECF3EA), Color(hex: 0xE1EBDD)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color(hex: 0x7FAE86).opacity(dark ? 0.12 : 0.16), Color.clear],
                center: UnitPoint(x: 0.86, y: 0.16),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.70
            )

            ForEach(0..<7, id: \.self) { index in
                Capsule(style: .continuous)
                    .fill(Color(hex: index % 2 == 0 ? 0x5B8C6E : 0xA7C6A0)
                        .opacity(dark ? 0.055 : 0.09))
                    .frame(width: CGFloat(22 + index % 3 * 8),
                           height: CGFloat(86 + index * 7))
                    .rotationEffect(.degrees(Double(index * 37 - 82)))
                    .position(
                        x: CGFloat((index * 29 + 8) % 91) / 100 * size.width,
                        y: CGFloat((index * 23 + 12) % 87) / 100 * size.height
                    )
            }
        }
    }

    private func lavenderScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x07050B), Color(hex: 0x100A18), Color(hex: 0x08060C)]
                    : [Color(hex: 0xFBF9FF), Color(hex: 0xF1ECFA), Color(hex: 0xEAE5F6)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color(hex: 0x9B88EA).opacity(dark ? 0.18 : 0.20), Color.clear],
                center: UnitPoint(x: 0.80, y: 0.18),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.72
            )

            Canvas { context, canvas in
                let ink = Color(hex: dark ? 0xD9CFFF : 0x7867C9)
                    .opacity(dark ? 0.16 : 0.14)
                for index in 0..<22 {
                    let x = CGFloat((index * 43 + 9) % 97) / 96 * canvas.width
                    let y = CGFloat((index * 67 + 21) % 93) / 92 * canvas.height
                    let radius = CGFloat(index % 3 == 0 ? 4.2 : 2.4)
                    var star = Path()
                    star.move(to: CGPoint(x: x, y: y - radius))
                    star.addLine(to: CGPoint(x: x + radius * 0.32, y: y - radius * 0.32))
                    star.addLine(to: CGPoint(x: x + radius, y: y))
                    star.addLine(to: CGPoint(x: x + radius * 0.32, y: y + radius * 0.32))
                    star.addLine(to: CGPoint(x: x, y: y + radius))
                    star.addLine(to: CGPoint(x: x - radius * 0.32, y: y + radius * 0.32))
                    star.addLine(to: CGPoint(x: x - radius, y: y))
                    star.addLine(to: CGPoint(x: x - radius * 0.32, y: y - radius * 0.32))
                    star.closeSubpath()
                    context.fill(star, with: .color(ink))
                }
            }
        }
    }

    private func sunsetScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                stops: [
                    .init(color: dark ? Color(hex: 0x130705) : Color(hex: 0xFFF8EE), location: 0),
                    .init(color: dark ? Color(hex: 0x2A1008) : Color(hex: 0xF8DFC9), location: 0.46),
                    .init(color: dark ? Color(hex: 0x0A0504) : Color(hex: 0xE9C8B5), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            Circle()
                .fill(RadialGradient(
                    colors: [
                        Color(hex: 0xFFB35C).opacity(dark ? 0.38 : 0.46),
                        Color(hex: 0xE06B42).opacity(dark ? 0.13 : 0.15),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 3,
                    endRadius: size.width * 0.34
                ))
                .frame(width: size.width * 0.82, height: size.width * 0.82)
                .position(x: size.width * 0.74, y: size.height * 0.34)

            LinearGradient(
                colors: [
                    Color.clear,
                    Color(hex: 0xC75B45).opacity(dark ? 0.09 : 0.10),
                    Color(hex: 0x5B2A20).opacity(dark ? 0.17 : 0.045)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: size.height * 0.52)
            .position(x: size.width * 0.5, y: size.height * 0.78)
        }
    }

    private func graphiteScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x050505), Color(hex: 0x111214), Color(hex: 0x000000)]
                    : [Color(hex: 0xF9F9F8), Color(hex: 0xECEEEE), Color(hex: 0xE2E4E4)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color.white.opacity(dark ? 0.065 : 0.30), Color.clear],
                center: UnitPoint(x: 0.80, y: 0.08),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.65
            )

            Canvas { context, canvas in
                let ink = Color(hex: dark ? 0xFFFFFF : 0x50555C)
                    .opacity(dark ? 0.025 : 0.035)
                for index in 0..<18 {
                    let x = CGFloat(index) * 34 - canvas.height * 0.35
                    var path = Path()
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x + canvas.height * 0.54, y: canvas.height))
                    context.stroke(path, with: .color(ink), lineWidth: 0.7)
                }
            }
            .blendMode(.softLight)
        }
    }

    private func mintScene(size: CGSize) -> some View {
        ZStack {
            mintBase(size: size)
            mintRings(size: size)
        }
    }

    private func mintBase(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x03100D), Color(hex: 0x071A16), Color(hex: 0x03100D)]
                    : [Color(hex: 0xF8FFFC), Color(hex: 0xE6F7F1), Color(hex: 0xDDF1EA)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color(hex: 0x61E1C0).opacity(dark ? 0.13 : 0.20), Color.clear],
                center: UnitPoint(x: 0.82, y: 0.14),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.72
            )
        }
    }

    private func mintRings(size: CGSize) -> some View {
        MintRingField()
            .stroke(Color.white.opacity(dark ? 0.06 : 0.28), lineWidth: 0.8)
            .frame(width: size.width, height: size.height)
    }

    private func sandScene(size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(hex: 0x100B06), Color(hex: 0x21170E), Color(hex: 0x100B06)]
                    : [Color(hex: 0xFFFBF2), Color(hex: 0xF4EBDD), Color(hex: 0xE9DDCD)],
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [Color(hex: 0xE5B878).opacity(dark ? 0.16 : 0.24), Color.clear],
                center: UnitPoint(x: 0.82, y: 0.16),
                startRadius: 2,
                endRadius: max(size.width, size.height) * 0.62
            )

            Ellipse()
                .fill(Color(hex: dark ? 0x5A3A20 : 0xD6B28A)
                    .opacity(dark ? 0.10 : 0.20))
                .frame(width: size.width * 1.65, height: size.height * 0.62)
                .position(x: size.width * 0.12, y: size.height * 0.92)

            Ellipse()
                .fill(Color(hex: dark ? 0x8A5B2F : 0xE7CAA7)
                    .opacity(dark ? 0.07 : 0.22))
                .frame(width: size.width * 1.55, height: size.height * 0.50)
                .position(x: size.width * 0.90, y: size.height * 1.04)
        }
    }
}

private struct MidnightStarField: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for index in 0..<44 {
            let x = CGFloat((index * 47 + 11) % 101) / 100 * rect.width
            let y = CGFloat((index * 71 + 19) % 97) / 96 * rect.height
            let side: CGFloat = index % 3 == 0 ? 1.7 : 1.1
            path.addEllipse(in: CGRect(
                x: x - side / 2,
                y: y - side / 2,
                width: side,
                height: side
            ))
        }
        return path
    }
}

private struct MintRingField: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for index in 0..<5 {
            let x = rect.width * (index % 2 == 0 ? 0.18 : 0.82)
            let y = rect.height * (0.24 + CGFloat(index) * 0.15)
            let side = CGFloat(94 + index * 54)
            path.addEllipse(in: CGRect(
                x: x - side / 2,
                y: y - side / 2,
                width: side,
                height: side
            ))
        }
        return path
    }
}

final class ChatWallpaperEffectRenderer {
    static let shared = ChatWallpaperEffectRenderer()

    private let cache = NSCache<NSString, UIImage>()
    private let sourceCache = NSCache<NSString, UIImage>()
    private let context = CIContext(options: [
        .cacheIntermediates: true,
        .workingColorSpace: CGColorSpace(name: CGColorSpace.extendedSRGB) as Any,
        .outputColorSpace: CGColorSpace(name: CGColorSpace.extendedSRGB) as Any
    ])

    private init() {
        cache.countLimit = 12
        cache.totalCostLimit = 64 * 1024 * 1024
        sourceCache.countLimit = 6
        sourceCache.totalCostLimit = 32 * 1024 * 1024
    }

    func image(path: String,
               effect: ChatBackgroundEffect,
               target: CGSize) async -> UIImage? {
        guard effect != .original, effect != .auto,
              target.width > 1, target.height > 1 else { return nil }
        let nativeWidth = target.width * UIScreen.main.scale
        let width = max(960, min(2048, nativeWidth))
        let height = max(1, width * target.height / target.width)
        let key = [
            path,
            effect.rawValue,
            String(Int(width.rounded())),
            String(Int(height.rounded()))
        ].joined(separator: "#") as NSString

        if let hit = cache.object(forKey: key) { return hit }
        let diskKey = "wallpaper-effect:"
            + ImageCacheKey.stablePath(path)
            + ":" + effect.rawValue
            + ":\(Int(width.rounded()))x\(Int(height.rounded()))"
        if let memory = ImageStore.shared.get(diskKey) {
            cache.setObject(
                memory,
                forKey: key,
                cost: Int(memory.size.width * memory.size.height * 4)
            )
            return memory
        }
        if let data = await Task.detached(priority: .userInitiated, operation: {
            ImageStore.shared.diskRead(diskKey)
        }).value, let disk = UIImage(data: data) {
            ImageStore.shared.put(diskKey, disk)
            cache.setObject(
                disk,
                forKey: key,
                cost: Int(disk.size.width * disk.size.height * 4)
            )
            return disk
        }
        guard let source = await sourceImage(path) else { return nil }
        guard !Task.isCancelled else { return nil }

        let output = await Task.detached(priority: .userInitiated) { [context] in
            Self.render(source: source,
                        effect: effect,
                        target: CGSize(width: width, height: height),
                        context: context)
        }.value
        if let output {
            cache.setObject(output,
                            forKey: key,
                            cost: Int(output.size.width * output.size.height * 4))
            ImageStore.shared.put(diskKey, output)
            Task.detached(priority: .utility) {
                if let data = output.pngData() {
                    ImageStore.shared.diskWrite(diskKey, data)
                }
            }
        }
        return output
    }

    /// 液态玻璃主题专用壁纸底图。先把任意来源压到适合黑字与透明玻璃的
    /// 高明度冷白中间调，再保留少量原始纹理，结果进入与其它壁纸相同的
    /// 内存/磁盘缓存，不依赖运行时模糊。
    func liquidGlassImage(path: String,
                          target: CGSize) async -> UIImage? {
        guard target.width > 1, target.height > 1 else { return nil }
        let nativeWidth = target.width * UIScreen.main.scale
        let width = max(960, min(2048, nativeWidth))
        let height = max(1, width * target.height / target.width)
        let key = [
            path,
            "liquid-glass",
            String(Int(width.rounded())),
            String(Int(height.rounded()))
        ].joined(separator: "#") as NSString

        if let hit = cache.object(forKey: key) { return hit }
        let diskKey = "wallpaper-liquid-glass:"
            + ImageCacheKey.stablePath(path)
            + ":\(Int(width.rounded()))x\(Int(height.rounded()))"
        if let memory = ImageStore.shared.get(diskKey) {
            cache.setObject(
                memory,
                forKey: key,
                cost: Int(memory.size.width * memory.size.height * 4)
            )
            return memory
        }
        if let data = await Task.detached(priority: .userInitiated, operation: {
            ImageStore.shared.diskRead(diskKey)
        }).value, let disk = UIImage(data: data) {
            ImageStore.shared.put(diskKey, disk)
            cache.setObject(
                disk,
                forKey: key,
                cost: Int(disk.size.width * disk.size.height * 4)
            )
            return disk
        }

        guard let source = await sourceImage(path) else { return nil }
        guard !Task.isCancelled else { return nil }
        let output = await Task.detached(priority: .userInitiated) { [context] in
            Self.renderLiquidGlass(
                source: source,
                target: CGSize(width: width, height: height),
                context: context
            )
        }.value
        if let output {
            cache.setObject(
                output,
                forKey: key,
                cost: Int(output.size.width * output.size.height * 4)
            )
            ImageStore.shared.put(diskKey, output)
            Task.detached(priority: .utility) {
                if let data = output.pngData() {
                    ImageStore.shared.diskWrite(diskKey, data)
                }
            }
        }
        return output
    }

    private func sourceImage(_ path: String) async -> UIImage? {
        let maxSide = max(2400, chatWallpaperDecodeSide())
        let key = "wallpaper-source:"
            + ImageCacheKey.stablePath(path)
            + ":\(Int(maxSide))"
        if let hit = sourceCache.object(forKey: key as NSString) {
            return hit
        }
        if path.hasPrefix("data:"),
           let comma = path.firstIndex(of: ","),
           let data = Data(base64Encoded: String(path[path.index(after: comma)...]),
                           options: .ignoreUnknownCharacters) {
            guard let image = RemoteImage.downsampled(data, maxSide: maxSide) else {
                return nil
            }
            sourceCache.setObject(image, forKey: key as NSString)
            return image
        }
        if let direct = ImageStore.shared.getBestAvailable(path) {
            sourceCache.setObject(direct, forKey: key as NSString)
            ChatWallpaperMemoryCache.shared.put(path, direct)
            return direct
        }
        if let direct = ChatWallpaperMemoryCache.shared.get(path) {
            sourceCache.setObject(direct, forKey: key as NSString)
            return direct
        }
        let stable = ImageCacheKey.stablePath(path)
        if let data = await Task.detached(priority: .userInitiated, operation: {
            ImageStore.shared.diskRead(stable) ?? LocalStore.read(stable)
        }).value, let image = RemoteImage.downsampled(data, maxSide: maxSide) {
            sourceCache.setObject(image, forKey: key as NSString)
            ChatWallpaperMemoryCache.shared.put(path, image)
            return image
        }
        if let url = API.shared.assetURL(path) {
            guard let data = try? await API.shared.assetData(url),
                  let image = await Task.detached(priority: .userInitiated, operation: {
                      RemoteImage.downsampled(data, maxSide: maxSide)
                  }).value else { return nil }
            sourceCache.setObject(image, forKey: key as NSString)
            ChatWallpaperMemoryCache.shared.put(path, image)
            Task.detached(priority: .utility) {
                ImageStore.shared.diskWrite(stable, data)
                LocalStore.keep(stable, data: data)
            }
            return image
        }
        return nil
    }

    private static func render(source: UIImage,
                               effect: ChatBackgroundEffect,
                               target: CGSize,
                               context: CIContext) -> UIImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .extended
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        let cropped = renderer.image { _ in
            let scale = max(target.width / source.size.width,
                            target.height / source.size.height)
            let drawSize = CGSize(width: source.size.width * scale,
                                  height: source.size.height * scale)
            let origin = CGPoint(x: (target.width - drawSize.width) * 0.5,
                                 y: (target.height - drawSize.height) * 0.5)
            source.draw(in: CGRect(origin: origin, size: drawSize))
        }
        guard let input = CIImage(image: cropped)?
            .applyingFilter("CINoiseReduction", parameters: [
                "inputNoiseLevel": 0.018,
                "inputSharpness": 0.36
            ]) else { return nil }

        let radius = max(22, min(48, target.width * 0.033))
        let blurred = input
            .clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [
                kCIInputRadiusKey: radius
            ])
            .cropped(to: input.extent)

        let black = effect == .blackBlur
        let toned = blurred.applyingFilter("CIColorControls", parameters: [
            kCIInputSaturationKey: black ? 0.93 : 0.96,
            kCIInputContrastKey: black ? 1.025 : 1.012,
            kCIInputBrightnessKey: black ? -0.006 : 0.012
        ])
        let exposed = toned.applyingFilter("CIExposureAdjust", parameters: [
            kCIInputEVKey: black ? -0.12 : 0.09
        ])
        let vibrant = exposed.applyingFilter("CIVibrance", parameters: [
            "inputAmount": black ? 0.015 : 0.042
        ])
        let vignetted = vibrant.applyingFilter("CIVignette", parameters: [
            kCIInputIntensityKey: black ? 0.16 : 0.065,
            kCIInputRadiusKey: 1.65
        ])
        guard let cg = context.createCGImage(vignetted, from: input.extent) else {
            return nil
        }
        return UIImage(cgImage: cg)
    }

    private static func renderLiquidGlass(source: UIImage,
                                          target: CGSize,
                                          context: CIContext) -> UIImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .extended
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        let cropped = renderer.image { _ in
            let scale = max(target.width / source.size.width,
                            target.height / source.size.height)
            let drawSize = CGSize(width: source.size.width * scale,
                                  height: source.size.height * scale)
            let origin = CGPoint(
                x: (target.width - drawSize.width) * 0.5,
                y: (target.height - drawSize.height) * 0.5
            )
            source.draw(in: CGRect(origin: origin, size: drawSize))
        }
        guard let input = CIImage(image: cropped) else { return nil }

        // 只做一次轻度预处理：保留壁纸的纹理与折射层次，避免把任意
        // 图片压成一层发灰的奶白底；聊天时不再做任何运行时模糊。
        let radius = max(4, min(10, target.width * 0.0075))
        let softened = input
            .clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [
                kCIInputRadiusKey: radius
            ])
            .cropped(to: input.extent)
        let neutral = softened.applyingFilter(
            "CIColorControls",
            parameters: [
                kCIInputSaturationKey: 0.52,
                kCIInputContrastKey: 0.94,
                kCIInputBrightnessKey: 0.02
            ]
        )

        // 把亮度托到约 50%–98%：黑字对比度仍然充足，又保留原图一半
        // 以上的纹理信息，透明玻璃气泡能透出真实明暗，而不是全屏泛白。
        let glass = neutral.applyingFilter(
            "CIColorMatrix",
            parameters: [
                "inputRVector": CIVector(x: 0.52, y: 0, z: 0, w: 0),
                "inputGVector": CIVector(x: 0, y: 0.52, z: 0, w: 0),
                "inputBVector": CIVector(x: 0, y: 0, z: 0.52, w: 0),
                "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
                "inputBiasVector": CIVector(x: 0.46, y: 0.48,
                                            z: 0.50, w: 0)
            ]
        )
        guard let cg = context.createCGImage(glass, from: input.extent) else {
            return nil
        }
        return UIImage(cgImage: cg)
    }
}

struct ChatWallpaperEffectImage: View {
    let path: String
    let effect: ChatBackgroundEffect
    var renderSize: CGSize? = nil
    var displayAlignment: Alignment = .center
    @Environment(\.colorScheme) private var scheme
    @State private var image: UIImage?

    var body: some View {
        GeometryReader { proxy in
            let resolved = effect.resolved(for: scheme)
            let target = renderSize ?? proxy.size
            let widthBucket = max(1, Int((target.width / 80).rounded()))
            ZStack(alignment: displayAlignment) {
                (resolved == .blackBlur
                 ? Color(hex: 0x101110)
                 : Color(hex: 0xF2F2F7))
                    .frame(width: target.width, height: target.height)
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fill)
                        .frame(width: target.width, height: target.height)
                        .transition(.opacity)
                }
                ChatWallpaperToneOverlay(dark: resolved == .blackBlur)
                if resolved == .blackBlur {
                    ChatMaterialGrainOverlay()
                }
            }
            .frame(width: proxy.size.width,
                   height: proxy.size.height,
                   alignment: displayAlignment)
            .clipped()
            .task(id: "\(path)#\(resolved.rawValue)#\(widthBucket)") {
                image = await ChatWallpaperEffectRenderer.shared.image(
                    path: path,
                    effect: resolved,
                    target: target
                )
            }
            .animation(.easeOut(duration: 0.24), value: image != nil)
        }
    }
}

/// 液态玻璃主题的自定义壁纸。底图先在后台完成亮度归一化并落盘缓存，
/// 运行期间只显示一张静态图；加载时也只露出同主题的冷白玻璃底色。
struct ChatLiquidGlassWallpaperImage: View {
    let path: String
    var renderSize: CGSize? = nil
    @State private var image: UIImage?

    var body: some View {
        GeometryReader { proxy in
            let target = renderSize ?? proxy.size
            let widthBucket = max(1, Int((target.width / 80).rounded()))
            ZStack {
                Color(hex: 0xE7F0F4)

                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .interpolation(.high)
                        .antialiased(true)
                        .aspectRatio(contentMode: .fill)
                        .frame(
                            width: target.width,
                            height: target.height
                        )
                        .transition(.opacity)
                }

                LinearGradient(
                    colors: [
                        Color.white.opacity(0.12),
                        Color.white.opacity(0.015),
                        Color(hex: 0x7895A2).opacity(0.02)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [
                        Color.white.opacity(0.10),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.18, y: 0.10),
                    startRadius: 2,
                    endRadius: max(
                        target.width,
                        target.height
                    ) * 0.62
                )
            }
            .frame(
                width: proxy.size.width,
                height: proxy.size.height
            )
            .clipped()
            .allowsHitTesting(false)
            .task(id: "\(path)#liquid-glass#\(widthBucket)") {
                image = await ChatWallpaperEffectRenderer.shared
                    .liquidGlassImage(path: path, target: target)
            }
            .animation(.easeOut(duration: 0.22), value: image != nil)
        }
    }
}

/// 液态玻璃主题的统一背景入口：没有自定义图片或选择纯色时继续使用
/// 主题自己的光学画布，普通图片则进入本地预处理，不改变其它主题。
struct ChatLiquidGlassBackdrop: View {
    let path: String
    var renderSize: CGSize? = nil

    var body: some View {
        if path.isEmpty || chatBackgroundSolidColor(path) != nil {
            ChatDefaultWallpaper(preset: .liquidGlass)
        } else {
            ChatLiquidGlassWallpaperImage(
                path: path,
                renderSize: renderSize
            )
            .id(path + "#liquid-glass")
        }
    }
}

private struct ChatWallpaperToneOverlay: View {
    let dark: Bool

    var body: some View {
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color.white.opacity(0.018),
                       Color.clear,
                       Color.black.opacity(0.10)]
                    : [Color.white.opacity(0.035),
                       Color.clear,
                       Color(hex: 0x5D5548).opacity(0.012)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: dark
                    ? [Color.white.opacity(0.018), Color.clear]
                    : [Color.white.opacity(0.024), Color.clear],
                center: UnitPoint(x: 0.22, y: 0.08),
                startRadius: 1,
                endRadius: 360
            )
        }
        .blendMode(.softLight)
        .allowsHitTesting(false)
    }
}

private enum ChatMaterialGrain {
    static let texture: UIImage? = {
        let side = 128
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { context in
            var state: UInt64 = 0x9E3779B97F4A7C15
            func next() -> UInt64 {
                state ^= state << 13
                state ^= state >> 7
                state ^= state << 17
                return state
            }
            for y in 0..<side {
                for x in 0..<side {
                    let value = Double(next() & 0xFF) / 255
                    let tone = 0.34 + value * 0.32
                    context.cgContext.setFillColor(
                        UIColor(white: tone, alpha: 0.085).cgColor
                    )
                    context.cgContext.fill(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
        }
    }()
}

struct ChatMaterialGrainOverlay: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if let texture = ChatMaterialGrain.texture {
            Image(uiImage: texture)
                .resizable(resizingMode: .tile)
                .opacity(scheme == .dark ? 0.045 : 0.032)
                .blendMode(.overlay)
                .allowsHitTesting(false)
        }
    }
}
