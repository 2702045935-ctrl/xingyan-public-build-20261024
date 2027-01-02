import SwiftUI

import SwiftUI
import UIKit
import QuartzCore

struct TopScrollKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct TopGlassBar: View {
    var scrolled: CGFloat

    var fallback: Color

    var offset: CGFloat = 80

    var always: Bool = false
    var matchFallback: Bool = false
    var matchDarkBackground: Bool = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let blur = UIConfig.num("chatsNavGlassAlpha", 1)

        let mask = UIConfig.num("chatsNavMaskAlpha", 0)

        let raw = min(1, max(0, scrolled / max(1, offset)))

        let t = always ? 1 : pow(raw, 0.8)
        if t > 0.01 {

            Group {
                if matchFallback || (matchDarkBackground && scheme == .dark) {
                    fallback
                } else {
                    ZStack {
                        NativePremiumGlassMaterial(dark: scheme == .dark)
                            .opacity(max(0.72, min(1, blur)) * t)
                        fallback.opacity(0.08 * t)
                        if let maskColor = UIConfig.colorIfSet("chatsNavMaskColor") {
                            maskColor.opacity(max(0, min(1, mask)) * t)
                        }
                    }
                }
            }
            .ignoresSafeArea(edges: .top)

            .allowsHitTesting(false)
        }
    }
}

#if canImport(UIKit)
struct NativePremiumGlassMaterial: UIViewRepresentable {
    let dark: Bool

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = UIColor(hex: dark ? 0x1C1C1E : 0xF7F7FA)
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        view.backgroundColor = UIColor(hex: dark ? 0x000000 : 0xF7F7FA)
    }
}

struct NativeGlassHeaderMaterial: UIViewRepresentable {
    var forcedDark: Bool? = nil

    @Environment(\.colorScheme) private var scheme

    func makeUIView(context: Context) -> UIView {
        let dark = forcedDark ?? (scheme == .dark)
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = UIColor(hex: dark ? 0x101412 : 0xF7F7FA)
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        let dark = forcedDark ?? (scheme == .dark)
        view.backgroundColor = UIColor(hex: dark ? 0x101412 : 0xF7F7FA)
    }
}
#endif

#if canImport(UIKit)
/// 顶栏的可靠磨砂层。Liquid Glass 在部分自定义导航容器里几乎透明，
/// 这里直接使用系统材质模糊，保证内容进入标题区后确实被遮住。
struct NativeFrostedHeaderMaterial: UIViewRepresentable {
    var chrome = false
    @Environment(\.colorScheme) private var scheme

    func makeUIView(context: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: effect)
        view.isUserInteractionEnabled = false
        view.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
        return view
    }

    func updateUIView(_ view: UIVisualEffectView, context: Context) {
        view.effect = effect
        view.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
    }

    private var effect: UIVisualEffect {
        let style: UIBlurEffect.Style
        if scheme == .dark {
            style = chrome
                ? .systemChromeMaterialDark
                : .systemThinMaterialDark
        } else {
            style = .systemThinMaterialLight
        }
        return UIBlurEffect(style: style)
    }
}
#endif

#if canImport(UIKit)
/// 聊天输入条专用的系统磨砂层。输入区需要比顶栏更轻的模糊，
/// 既要让壁纸透出来，又不能把文字和控件压成实色底板。
struct NativeComposerFrostedMaterial: UIViewRepresentable {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func makeUIView(context: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: effect)
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: UIVisualEffectView, context: Context) {
        view.effect = effect
    }

    private var effect: UIVisualEffect? {
        guard !reduceTransparency else { return nil }
        return UIBlurEffect(style: scheme == .dark
                            ? .systemUltraThinMaterialDark
                            : .systemUltraThinMaterialLight)
    }
}

/// Shared chat chrome material. iOS 26/27 uses the native clear Liquid Glass
/// effect; earlier systems keep the same ultra-thin system frost.
struct NativeUltraThinFrostedSurface: View {
    var shape: AnyShape = AnyShape(Rectangle())
    var showsEdge = true
    var edgeColor: Color? = nil
    var interactive = false
    var adaptiveLight = false

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        Group {
            if reduceTransparency {
                shape.fill(C.controlSurface)
            } else if #available(iOS 26.0, *),
                      adaptiveLight,
                      scheme == .light {
                NativeMediaGlassMaterial(
                    interactive: interactive,
                    clear: false,
                    tint: nil
                )
                .clipShape(shape)
            } else if #available(iOS 26.0, *) {
                NativeMediaGlassMaterial(
                    interactive: interactive,
                    clear: true,
                    tint: nil
                )
                .clipShape(shape)
            } else {
                NativeComposerFrostedMaterial()
                    .clipShape(shape)
            }
        }
        .overlay {
            if showsEdge && !adaptiveLight {
                shape.stroke(
                    edgeColor
                        ?? (scheme == .dark
                            ? Color.white.opacity(0.11)
                            : Color.black.opacity(0.065)),
                    lineWidth: 0.5
                )
            }
        }
        .allowsHitTesting(false)
    }
}
#endif

#if canImport(UIKit)
func nativeSystemGlassEffect(interactive: Bool,
                             dark: Bool,
                             clear: Bool = false,
                             tint: UIColor? = nil,
                             liquid: Bool = true) -> UIVisualEffect {
    if liquid, #available(iOS 26.0, *) {
        let glass = UIGlassEffect(style: clear ? .clear : .regular)
        glass.isInteractive = interactive
        glass.tintColor = tint
        return glass
    }
    _ = interactive
    _ = tint
    if clear {
        return UIBlurEffect(style: dark
                            ? .systemUltraThinMaterialDark
                            : .systemUltraThinMaterialLight)
    }
    return UIBlurEffect(style: dark
                        ? .systemThinMaterialDark
                        : .systemThinMaterialLight)
}

struct NativeMediaGlassMaterial: UIViewRepresentable {
    var interactive = false
    var clear = false
    var tint: Color? = nil
    var liquid = true

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: nil)
        view.isUserInteractionEnabled = false
        updateUIView(view, context: context)
        return view
    }

    func updateUIView(_ view: UIVisualEffectView, context: Context) {
        let dark = scheme == .dark
        let nextTint = tint.map(UIColor.init)
        if context.coordinator.needsUpdate(
            dark: dark,
            clear: clear,
            interactive: interactive,
            reduced: reduceTransparency,
            tint: nextTint,
            liquid: liquid
        ) {
            view.effect = effect
            context.coordinator.record(
                dark: dark,
                clear: clear,
                interactive: interactive,
                reduced: reduceTransparency,
                tint: nextTint,
                liquid: liquid
            )
        }
        let style: UIUserInterfaceStyle = dark ? .dark : .light
        if view.overrideUserInterfaceStyle != style {
            view.overrideUserInterfaceStyle = style
        }
    }

    private var effect: UIVisualEffect? {
        guard !reduceTransparency else { return nil }
        return nativeSystemGlassEffect(interactive: interactive,
                                       dark: scheme == .dark,
                                       clear: clear,
                                       tint: tint.map(UIColor.init),
                                       liquid: liquid)
    }

    final class Coordinator {
        private var dark: Bool?
        private var clear: Bool?
        private var interactive: Bool?
        private var reduced: Bool?
        private var tint: UIColor?
        private var liquid: Bool?

        func needsUpdate(dark: Bool,
                         clear: Bool,
                         interactive: Bool,
                         reduced: Bool,
                         tint: UIColor?,
                         liquid: Bool) -> Bool {
            self.dark != dark
                || self.clear != clear
                || self.interactive != interactive
                || self.reduced != reduced
                || self.liquid != liquid
                || !sameColor(self.tint, tint)
        }

        func record(dark: Bool,
                    clear: Bool,
                    interactive: Bool,
                    reduced: Bool,
                    tint: UIColor?,
                    liquid: Bool) {
            self.dark = dark
            self.clear = clear
            self.interactive = interactive
            self.reduced = reduced
            self.tint = tint
            self.liquid = liquid
        }

        private func sameColor(_ lhs: UIColor?, _ rhs: UIColor?) -> Bool {
            switch (lhs, rhs) {
            case (nil, nil):
                return true
            case let (lhs?, rhs?):
                return lhs.isEqual(rhs)
            default:
                return false
            }
        }
    }
}
#endif

enum IOS27SearchControlMetrics {
    static let compactHeight: CGFloat = 44
    static let expandedHeight: CGFloat = 48
    static let compactMinWidth: CGFloat = 184
    static let compactMaxWidth: CGFloat = 264
    static let expandedMinWidth: CGFloat = 280
    static let prominentHeight: CGFloat = 50
}

enum IOS27SearchPresentation {
    case compact
    case expanded
    case prominent

    var height: CGFloat {
        switch self {
        case .compact: return IOS27SearchControlMetrics.compactHeight
        case .expanded: return IOS27SearchControlMetrics.expandedHeight
        case .prominent: return IOS27SearchControlMetrics.prominentHeight
        }
    }

    var iconSize: CGFloat {
        switch self {
        case .compact: return 16.5
        case .expanded: return 17.5
        case .prominent: return 18
        }
    }

    var textSize: CGFloat {
        switch self {
        case .compact: return 15.5
        case .expanded: return 16.5
        case .prominent: return 17
        }
    }

    var textWeight: Font.Weight {
        switch self {
        case .compact: return .regular
        case .expanded, .prominent: return .medium
        }
    }

    var horizontalPadding: CGFloat {
        switch self {
        case .compact: return 15
        case .expanded: return 17
        case .prominent: return 16
        }
    }

    var usesClearGlass: Bool {
        self == .compact
    }
}

struct NativeMediaGlassSurface: View {
    var shape: AnyShape = AnyShape(Capsule(style: .continuous))
    var interactive = false
    var showsEdge = true
    var clear = false
    var tint: Color? = nil
    var veilStrength: Double = 0.26
    var liquid = true

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        materialSurface
    }

    private var usesLiquidGlass: Bool {
        if #available(iOS 26.0, *) {
            return liquid
        }
        return false
    }

    /// Every glass control uses Apple's real Liquid Glass on iOS 26 and newer.
    /// Older systems use the native UIBlurEffect material; scrolling masks and
    /// frosted navigation chrome remain separate blur-only surfaces.
    private var materialSurface: some View {
        Group {
            if reduceTransparency {
                shape.fill(C.controlSurface)
            } else {
                NativeMediaGlassMaterial(
                    interactive: interactive,
                    clear: clear,
                    tint: usesLiquidGlass ? tint : nil,
                    liquid: usesLiquidGlass
                )
                .clipShape(shape)
            }
        }
        .overlay {
            if showsEdge {
                shape.stroke(
                    scheme == .dark
                        ? Color.white.opacity(0.10)
                        : Color.black.opacity(0.07),
                    lineWidth: 0.5
                )
            }
        }
        .allowsHitTesting(false)
    }
}

struct NativeMediaGlassCircleBackground: View {
    var body: some View {
        NativeMediaGlassSurface(
            shape: AnyShape(Circle()),
            interactive: true
        )
    }
}

struct NativeTopGlassMask: View {
    var active: Bool
    var base: Color = C.pageBg
    var messagesStyle = false
    var baseFrosted = false
    var matchesBaseSurface = false
    var dockMaterial = false
    var materialStrength: Double = 1
    var washStrength: Double = 1

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var materialOpacity: Double {
        max(0.04, min(1, materialStrength))
    }

    private var washOpacity: Double {
        max(0.02, min(1, washStrength))
    }

    var body: some View {
        Group {
            if messagesStyle {
                if active {
                    if matchesBaseSurface {
                        base
                    } else {
                        ZStack {
                            if scheme == .dark {
                                ZStack {
                                    if !reduceTransparency {
                                        if dockMaterial {
                                            NativeComposerFrostedMaterial()
                                                .opacity(materialOpacity)
                                        } else {
                                            NativeFrostedHeaderMaterial(
                                                chrome: baseFrosted
                                            )
                                                .opacity(materialOpacity)
                                        }
                                    }
                                    if reduceTransparency {
                                        base
                                    } else if baseFrosted {
                                        // Dark conversation scroll mask: let the
                                        // native chrome material carry the strong
                                        // blur while a thin deep-lunar wash and
                                        // cool specular keep the glass airy.
                                        LinearGradient(
                                            stops: [
                                                .init(color: base.opacity(0.36),
                                                      location: 0),
                                                .init(color: base.opacity(0.28),
                                                      location: 0.58),
                                                .init(color: base.opacity(0.20),
                                                      location: 0.88),
                                                .init(color: base.opacity(0.14),
                                                      location: 1)
                                            ],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                        .overlay(alignment: .top) {
                                            LinearGradient(
                                                colors: [
                                                    Color.white.opacity(0.06),
                                                    Color.clear
                                                ],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                            .frame(height: 28)
                                        }
                                        .opacity(washOpacity)
                                    } else {
                                        LinearGradient(
                                            stops: [
                                                .init(color: base.opacity(0.58),
                                                      location: 0),
                                                .init(color: base.opacity(0.24),
                                                      location: 0.62),
                                                .init(color: .clear, location: 1)
                                            ],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                        .opacity(washOpacity)
                                    }
                                }
                            } else {
                                Group {
                                    if baseFrosted {
                                        NativeFrostedHeaderMaterial()
                                    } else {
                                        NativeComposerFrostedMaterial()
                                    }
                                }
                                .opacity(
                                    reduceTransparency
                                        ? 1
                                        : (baseFrosted ? 1.0 : 0.78)
                                            * materialOpacity
                                )
                            }
                            if scheme != .dark && !reduceTransparency {
                                LinearGradient(
                                    stops: [
                                        .init(
                                            color: base.opacity(baseFrosted ? 0.72 : 0.10),
                                            location: 0
                                        ),
                                        .init(
                                            color: base.opacity(baseFrosted ? 0.44 : 0.04),
                                            location: 0.62
                                        ),
                                        .init(
                                            color: base.opacity(baseFrosted ? 0.16 : 0.015),
                                            location: 0.86
                                        ),
                                        .init(color: .clear, location: 1)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                                .opacity(washOpacity)
                            }
                        }
                        .overlay(alignment: .bottom) {
                            if baseFrosted {
                                Rectangle()
                                    .fill(C.hairline.opacity(0.72))
                                    .frame(height: 0.5)
                            }
                        }
                    }
                } else {
                    Color.clear
                }
            } else {
                if !active {
                    Color.clear
                } else if matchesBaseSurface {
                    base
                } else {
                    ZStack {
                        if !reduceTransparency {
                            NativeFrostedHeaderMaterial()
                                .opacity(materialOpacity)
                        }
                        if reduceTransparency {
                            base
                        } else {
                            LinearGradient(
                                stops: scheme == .dark
                                    ? [
                                        .init(color: base.opacity(0.64), location: 0),
                                        .init(color: base.opacity(0.52), location: 0.50),
                                        .init(color: base.opacity(0.24), location: 0.80),
                                        .init(color: .clear, location: 1)
                                    ]
                                    : [
                                        .init(color: base.opacity(0.56), location: 0),
                                        .init(color: base.opacity(0.46), location: 0.50),
                                        .init(color: base.opacity(0.20), location: 0.80),
                                        .init(color: .clear, location: 1)
                                    ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .opacity(washOpacity)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.16),
                   value: active)
    }
}

#if canImport(UIKit)
final class NativeTopBlurMaskView: UIView {
    private let blurView = UIVisualEffectView(effect: nil)
    private let tintView = UIView()
    private let depthGradient = CAGradientLayer()
    private let veilView = UIView()
    private let fadeMask = CAGradientLayer()
    var bottomOverscan: CGFloat = 0 {
        didSet {
            guard abs(oldValue - bottomOverscan) > 0.5 else { return }
            setNeedsLayout()
        }
    }
    private var appliedDark: Bool?
    private var appliedReducedTransparency: Bool?
    private var appliedActive: Bool?
    private var appliedProgress: CGFloat?
    private var appliedSameBaseVeil: Bool?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        blurView.isUserInteractionEnabled = false
        blurView.backgroundColor = .clear
        addSubview(blurView)
        tintView.isUserInteractionEnabled = false
        tintView.backgroundColor = .clear
        blurView.contentView.addSubview(tintView)
        depthGradient.startPoint = CGPoint(x: 0.5, y: 0)
        depthGradient.endPoint = CGPoint(x: 0.5, y: 1)
        depthGradient.locations = [0, 0.44, 1]
        depthGradient.opacity = 0
        blurView.contentView.layer.addSublayer(depthGradient)
        veilView.isUserInteractionEnabled = false
        veilView.backgroundColor = .clear
        veilView.isHidden = true
        addSubview(veilView)

        fadeMask.startPoint = CGPoint(x: 0.5, y: 0)
        fadeMask.endPoint = CGPoint(x: 0.5, y: 1)
        fadeMask.locations = [0, 0.32, 0.64, 0.86, 1]
        fadeMask.colors = [
            UIColor.black.cgColor,
            UIColor.black.withAlphaComponent(0.98).cgColor,
            UIColor.black.withAlphaComponent(0.80).cgColor,
            UIColor.black.withAlphaComponent(0.34).cgColor,
            UIColor.clear.cgColor
        ]
        layer.mask = fadeMask
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(
        dark: Bool,
        reduceTransparency: Bool,
        active: Bool,
        progress: CGFloat? = nil,
        sameBaseVeil: Bool = false
    ) {
        let nextProgress = min(
            1,
            max(0, progress ?? (active ? 1 : 0))
        )
        guard appliedDark != dark
                || appliedReducedTransparency != reduceTransparency
                || appliedActive != active
                || abs((appliedProgress ?? -1) - nextProgress) > 0.002
                || appliedSameBaseVeil != sameBaseVeil else {
            return
        }
        let animated = progress == nil && appliedDark != nil
        let previousProgress = appliedProgress
        let canAnimate = appliedDark != nil
            && appliedReducedTransparency == reduceTransparency
        appliedDark = dark
        appliedReducedTransparency = reduceTransparency
        appliedActive = active
        appliedProgress = nextProgress
        appliedSameBaseVeil = sameBaseVeil
        if reduceTransparency {
            blurView.effect = nil
            blurView.alpha = 0
            veilView.isHidden = true
            veilView.alpha = 0
            isHidden = true
            return
        }
        isHidden = false
        blurView.overrideUserInterfaceStyle = dark ? .dark : .light
        tintView.backgroundColor = dark && sameBaseVeil
            ? UIColor(hex: 0x101012).withAlphaComponent(0.18)
            : .clear
        tintView.alpha = nextProgress
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        depthGradient.colors = dark
            ? [
                UIColor.white.withAlphaComponent(0.055).cgColor,
                UIColor.clear.cgColor,
                UIColor.black.withAlphaComponent(0.085).cgColor
            ]
            : [
                UIColor.white.withAlphaComponent(0.12).cgColor,
                UIColor.clear.cgColor,
                UIColor.black.withAlphaComponent(0.045).cgColor
            ]
        depthGradient.opacity = Float(
            nextProgress * (sameBaseVeil ? 0.40 : 1)
        )
        CATransaction.commit()
        veilView.isHidden = !sameBaseVeil
        veilView.backgroundColor = dark
            ? UIColor(hex: 0x101012).withAlphaComponent(0.28)
            : UIColor.systemGroupedBackground.withAlphaComponent(0.34)
        veilView.alpha = nextProgress
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if sameBaseVeil {
            fadeMask.locations = [0, 0.36, 0.72, 0.92, 1]
            fadeMask.colors = [
                UIColor.black.cgColor,
                UIColor.black.withAlphaComponent(0.96).cgColor,
                UIColor.black.withAlphaComponent(0.72).cgColor,
                UIColor.black.withAlphaComponent(0.28).cgColor,
                UIColor.clear.cgColor
            ]
        } else {
            fadeMask.locations = [0, 0.32, 0.64, 0.86, 1]
            fadeMask.colors = [
                UIColor.black.cgColor,
                UIColor.black.withAlphaComponent(0.98).cgColor,
                UIColor.black.withAlphaComponent(0.80).cgColor,
                UIColor.black.withAlphaComponent(0.34).cgColor,
                UIColor.clear.cgColor
            ]
        }
        CATransaction.commit()
        if nextProgress > 0.001 {
            // Messages uses the navigation-bar chrome material without a
            // heavy wash. Keep the conversation header one step lighter so
            // rows remain recognizable as they pass underneath.
            if blurView.effect == nil {
                let style: UIBlurEffect.Style = dark
                    ? (sameBaseVeil
                        ? .systemThinMaterialDark
                        : .systemChromeMaterialDark)
                    : (sameBaseVeil
                        ? .systemThinMaterialLight
                        : .systemChromeMaterialLight)
                blurView.effect = UIBlurEffect(style: style)
            }
            if animated, canAnimate {
                blurView.alpha = previousProgress ?? 0
                UIView.animate(
                    withDuration: 0.16,
                    delay: 0,
                    options: [.allowUserInteraction, .beginFromCurrentState]
                ) {
                    self.blurView.alpha = nextProgress
                }
            } else {
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                blurView.alpha = nextProgress
                CATransaction.commit()
            }
        } else if animated, canAnimate {
            UIView.animate(
                withDuration: 0.14,
                delay: 0,
                options: [.allowUserInteraction, .beginFromCurrentState]
            ) {
                self.blurView.alpha = 0
            } completion: { _ in
                guard self.appliedProgress == 0 else { return }
                self.blurView.effect = nil
            }
        } else {
            blurView.alpha = 0
            blurView.effect = nil
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let visualFrame = CGRect(
            x: bounds.minX,
            y: bounds.minY,
            width: bounds.width,
            height: bounds.height + max(0, bottomOverscan)
        )
        blurView.frame = visualFrame
        tintView.frame = blurView.contentView.bounds
        depthGradient.frame = blurView.contentView.bounds
        veilView.frame = visualFrame
        fadeMask.frame = visualFrame
        CATransaction.commit()
    }
}

/// Navigation-bar scroll-edge blur only. It has no base color, wash,
/// hairline or interactive panel: content stays sharp until it moves under
/// the feathered native material.
struct NativeTopBlurMask: UIViewRepresentable {
    var active: Bool
    var progress: CGFloat? = nil
    var tracksChatListScroll: Bool = false
    var scrollDistance: CGFloat = 24
    var sameBaseVeil: Bool = false
    var bottomOverscan: CGFloat = 0

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> NativeTopBlurMaskView {
        let view = NativeTopBlurMaskView(frame: .zero)
        view.bottomOverscan = max(0, bottomOverscan)
        context.coordinator.update(
            view: view,
            dark: scheme == .dark,
            reduceTransparency: reduceTransparency,
            active: active,
            progress: progress,
            tracksChatListScroll: tracksChatListScroll,
            scrollDistance: scrollDistance,
            sameBaseVeil: sameBaseVeil
        )
        return view
    }

    func updateUIView(_ view: NativeTopBlurMaskView, context: Context) {
        view.bottomOverscan = max(0, bottomOverscan)
        context.coordinator.update(
            view: view,
            dark: scheme == .dark,
            reduceTransparency: reduceTransparency,
            active: active,
            progress: progress,
            tracksChatListScroll: tracksChatListScroll,
            scrollDistance: scrollDistance,
            sameBaseVeil: sameBaseVeil
        )
    }

    static func dismantleUIView(
        _ view: NativeTopBlurMaskView,
        coordinator: Coordinator
    ) {
        coordinator.stop()
    }

    final class Coordinator {
        private weak var view: NativeTopBlurMaskView?
        private weak var scroll: UIScrollView?
        private var observation: NSKeyValueObservation?
        private var retryScheduled = false
        private var retries = 40
        private var dark = false
        private var reduceTransparency = false
        private var active = false
        private var progress: CGFloat?
        private var tracksChatListScroll = false
        private var scrollDistance: CGFloat = 24
        private var sameBaseVeil = false

        func update(
            view: NativeTopBlurMaskView,
            dark: Bool,
            reduceTransparency: Bool,
            active: Bool,
            progress: CGFloat?,
            tracksChatListScroll: Bool,
            scrollDistance: CGFloat,
            sameBaseVeil: Bool
        ) {
            self.view = view
            self.dark = dark
            self.reduceTransparency = reduceTransparency
            self.active = active
            self.progress = progress
            self.tracksChatListScroll = tracksChatListScroll
            self.scrollDistance = max(1, scrollDistance)
            self.sameBaseVeil = sameBaseVeil
            guard tracksChatListScroll else {
                observation = nil
                scroll = nil
                view.apply(
                    dark: dark,
                    reduceTransparency: reduceTransparency,
                    active: active,
                    progress: progress,
                    sameBaseVeil: sameBaseVeil
                )
                return
            }
            attachIfNeeded()
            publish()
        }

        func stop() {
            observation = nil
            scroll = nil
            view = nil
            retries = 0
            retryScheduled = false
        }

        private func attachIfNeeded() {
            if let current = NativeChatListScrollRegistry.shared.chats,
               current.window != nil,
               current !== scroll {
                observation = nil
                scroll = current
                observeIfNeeded()
                return
            }
            if let scroll, scroll.window != nil {
                observeIfNeeded()
                return
            }
            if let current = NativeChatListScrollRegistry.shared.chats,
               current.window != nil {
                scroll = current
                observeIfNeeded()
                return
            }
            guard !retryScheduled, retries > 0 else { return }
            retries -= 1
            retryScheduled = true
            DispatchQueue.main.asyncAfter(
                deadline: .now() + 0.08
            ) { [weak self] in
                guard let self else { return }
                self.retryScheduled = false
                self.attachIfNeeded()
                self.publish()
            }
        }

        private func observeIfNeeded() {
            guard let scroll, observation == nil else { return }
            observation = scroll.observe(
                \.contentOffset,
                options: [.new]
            ) { [weak self] _, _ in
                if Thread.isMainThread {
                    self?.publish()
                } else {
                    DispatchQueue.main.async {
                        self?.publish()
                    }
                }
            }
        }

        private func publish() {
            guard let view else { return }
            guard tracksChatListScroll, let scroll else {
                view.apply(
                    dark: dark,
                    reduceTransparency: reduceTransparency,
                    active: active,
                    progress: progress,
                    sameBaseVeil: sameBaseVeil
                )
                return
            }
            let offset = max(
                0,
                scroll.contentOffset.y
                    + scroll.adjustedContentInset.top
            )
            let next = min(
                1,
                max(0, offset / max(1, scrollDistance))
            )
            view.apply(
                dark: dark,
                reduceTransparency: reduceTransparency,
                active: next > 0.001,
                progress: next,
                sameBaseVeil: sameBaseVeil
            )
        }
    }
}
#endif

final class NativeTopScrollRegistry {
    static let shared = NativeTopScrollRegistry()
    weak var contacts: UIScrollView?
    weak var discover: UIScrollView?
}

#if canImport(UIKit)
struct NativeScrollEdgeElementBridge: UIViewRepresentable {
    let scrollView: () -> UIScrollView?

    final class Coordinator {
        var retryScheduled = false
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        let edgeShape = UIView()
        edgeShape.backgroundColor = .clear
        edgeShape.isUserInteractionEnabled = false
        edgeShape.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(edgeShape)
        NSLayoutConstraint.activate([
            edgeShape.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            edgeShape.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            edgeShape.topAnchor.constraint(equalTo: view.topAnchor),
            edgeShape.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        attach(to: view, coordinator: context.coordinator)
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        attach(to: view, coordinator: context.coordinator)
    }

    private func attach(to view: UIView, coordinator: Coordinator) {
        guard #available(iOS 26.0, *) else { return }

        let interaction: UIScrollEdgeElementContainerInteraction
        if let current = view.interactions.compactMap({
            $0 as? UIScrollEdgeElementContainerInteraction
        }).first {
            interaction = current
        } else {
            interaction = UIScrollEdgeElementContainerInteraction()
            interaction.edge = .top
            view.addInteraction(interaction)
        }

        interaction.scrollView = scrollView()
        guard interaction.scrollView == nil, !coordinator.retryScheduled else { return }
        coordinator.retryScheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            coordinator.retryScheduled = false
            guard view.window != nil else { return }
            attach(to: view, coordinator: coordinator)
        }
    }
}
#endif

#if canImport(UIKit)
/// SwiftUI 的 GeometryReader 偏好值在隐藏原生导航栏的页面里偶尔不会随滚动刷新。
/// 顶栏玻璃直接观察实际的 UIScrollView，保证三个主页面使用同一条可靠状态。
struct NativeTopScrollObserver: UIViewRepresentable {
    var onChange: ((CGFloat) -> Void)? = nil
    var onScrollViewReady: ((UIScrollView) -> Void)? = nil

    final class Coordinator {
        weak var scroll: UIScrollView?
        var observation: NSKeyValueObservation?
        var retries = 80
        var onChange: ((CGFloat) -> Void)? = nil
        var onScrollViewReady: ((UIScrollView) -> Void)? = nil

        func attach(_ view: UIView) {
            if let scroll, scroll.window != nil {
                observeIfNeeded()
                publish(scroll)
                return
            }
            guard let scroll = Self.findScroll(view) else {
                guard retries > 0 else { return }
                retries -= 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self, weak view] in
                    guard let self, let view else { return }
                    self.attach(view)
                }
                return
            }
            observation = nil
            self.scroll = scroll
            onScrollViewReady?(scroll)
            NativeScrollPrewarmer.schedule(
                scroll,
                fingerprint: "top-scroll-observer"
            )
            observeIfNeeded()
            publish(scroll)
        }

        func observeIfNeeded() {
            guard observation == nil,
                  onChange != nil,
                  let scroll,
                  scroll.window != nil else { return }
            observation = scroll.observe(\.contentOffset, options: [.new]) {
                [weak self] scroll, _ in
                self?.publish(scroll)
            }
        }

        private func publish(_ scroll: UIScrollView) {
            guard onChange != nil else { return }
            let y = max(0, scroll.contentOffset.y)
            if Thread.isMainThread {
                onChange?(y)
            } else {
                DispatchQueue.main.async { [weak self] in
                    self?.onChange?(y)
                }
            }
        }

        private static func findScroll(_ view: UIView) -> UIScrollView? {
            guard let window = view.window else { return nil }
            let reference = view.convert(view.bounds, to: window)
            var best: UIScrollView?
            var bestScore: CGFloat = 0
            var bestContentHeight: CGFloat = 0

            func isEffectivelyVisible(_ candidate: UIView) -> Bool {
                var current: UIView? = candidate
                while let node = current {
                    if node.isHidden || node.alpha <= 0.01 { return false }
                    current = node.superview
                }
                return true
            }

            func inspect(_ candidate: UIView) {
                if let scroll = candidate as? UIScrollView,
                   scroll.window === window,
                   isEffectivelyVisible(scroll) {
                    let frame = scroll.convert(scroll.bounds, to: window)
                    let area = scroll.bounds.width * scroll.bounds.height
                    let overlap = frame.intersection(reference)
                    let score = overlap.isNull
                        ? 0
                        : overlap.width * overlap.height
                    if score > bestScore ||
                        (score == bestScore && area > 0 &&
                         scroll.contentSize.height > bestContentHeight) {
                        best = scroll
                        bestScore = score
                        bestContentHeight = scroll.contentSize.height
                    }
                }
                for child in candidate.subviews {
                    inspect(child)
                }
            }
            inspect(window)
            return best
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
        context.coordinator.onChange = onChange
        context.coordinator.onScrollViewReady = onScrollViewReady
        context.coordinator.attach(view)
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        context.coordinator.onChange = onChange
        context.coordinator.onScrollViewReady = onScrollViewReady
        if context.coordinator.scroll == nil {
            context.coordinator.retries = max(
                1,
                context.coordinator.retries
            )
        }
        context.coordinator.attach(view)
    }
}
#endif

struct ScrollActiveGlassMask: View {
    let base: Color
    let active: Bool
    var activeBaseOpacity: Double? = nil

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack(alignment: .bottom) {
            base
                .opacity(active && !reduceTransparency ? 0 : 1)

            if !reduceTransparency {
                NativeUltraThinFrostedSurface(
                    shape: AnyShape(Rectangle()),
                    showsEdge: false
                )
                .overlay {
                    (
                        scheme == .dark
                            ? Color.black.opacity(0.16)
                            : Color.white.opacity(0.07)
                    )
                    .opacity(
                        activeBaseOpacity
                            ?? (scheme == .dark ? 0.90 : 0.74)
                    )
                }
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black.opacity(0.92), location: 0.56),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .opacity(active ? 1 : 0)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: active ? 0.18 : 0.22),
                   value: active)
        .allowsHitTesting(false)
    }
}

struct NativeChromeMaterial: View {
    var opacity: Double = 1
    var liquid: Bool = false

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        fallback
    }

    private var reducedSurface: some View {
        Rectangle()
            .fill(UIConfig.fixedDark("glassReducedSurface", 0xF7F7FA, 0x1C1C1E))
            .overlay {
                Rectangle()
                    .stroke(C.hairline.opacity(scheme == .dark ? 0.72 : 0.55),
                            lineWidth: 0.5)
            }
            .opacity(max(0, min(1, opacity)))
            .allowsHitTesting(false)
    }

    private var fallback: some View {
        Rectangle()
            .fill(C.navBg)
            .opacity(max(0, min(1, opacity)))
            .allowsHitTesting(false)
    }
}

struct TopGlassLine: View {
    var scrolled: CGFloat
    var body: some View {
        Rectangle()
            .fill(C.navLine)
            .frame(height: 0.5)
            .opacity(scrolled > 6 ? 1 : 0)
    }
}

struct NavPlusGlassBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let base = UIConfig.color("navPlusBg", 0x51A969, 0x51A969)
        ZStack {
            Circle().fill(base)
            Circle()
                .stroke(C.hairline, lineWidth: 0.5)
        }
        .shadow(color: Color.black.opacity(scheme == .dark ? 0.18 : 0.10),
                radius: 4, y: 2)
    }
}

struct NativeGlassCircleBackground: View {
    var body: some View {
        NativeGlassControlMaterial(
            shape: AnyShape(Circle()),
            interactive: true
        )
    }
}

struct NativeGlassControlMaterial: View {
    var shape: AnyShape = AnyShape(Capsule(style: .continuous))
    var interactive = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NativeMediaGlassSurface(
            shape: shape,
            interactive: interactive,
            tint: scheme == .dark
                ? Color.black.opacity(interactive ? 0.34 : 0.28)
                : nil
        )
    }
}

struct NativeGlassPlusButton: View {
    let action: () -> Void

    var body: some View {
        NativeGlassIconButton(symbol: "plus", label: Tr("更多"), action: action)
    }
}

struct NativeGlassIconButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16.5, weight: .semibold))
                .foregroundStyle(Color(hex: 0x34C759))
                .frame(width: 38, height: 38)
                .contentShape(Circle())
        }
        .buttonStyle(NavPlusPressStyle())
        .background { NativeGlassCircleBackground() }
        .accessibilityLabel(label)
    }
}

struct TopScrollProbe: View {
    var space: String
    var body: some View {
        GeometryReader { g in
            Color.clear.preference(key: TopScrollKey.self,
                                   value: -g.frame(in: .named(space)).minY)
        }
    }
}

extension View {
    func topScrollTracking(_ scrolled: Binding<CGFloat>, space: String) -> some View {
        self
            .coordinateSpace(name: space)
            .onPreferenceChange(TopScrollKey.self) { v in
                let s = max(0, v)
                let current = scrolled.wrappedValue
                if s < 1, current != 0 {
                    scrolled.wrappedValue = 0
                } else if abs(s - current) >= 8 || (current < 8 && s >= 8) {
                    scrolled.wrappedValue = s
                }
            }
    }
}
