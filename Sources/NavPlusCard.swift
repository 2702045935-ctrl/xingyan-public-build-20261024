import SwiftUI
import UIKit

struct NativeNavMenuAction {
    let id: String
    let title: String
    let symbol: String
    let destructive: Bool
    let action: () -> Void

    init(id: String,
         title: String,
         symbol: String,
         destructive: Bool = false,
         action: @escaping () -> Void) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.destructive = destructive
        self.action = action
    }
}

struct NativeNavMenuButton: UIViewRepresentable {
    let title: String
    let symbol: String
    let tint: UIColor
    let items: [NativeNavMenuAction]
    var showsGlassBackground = true
    var pressHighlight: UIColor? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> NativeNavMenuControl {
        let button = NativeNavMenuControl()
        button.accessibilityLabel = title
        button.accessibilityHint = Tr("轻点打开菜单")
        button.onOpen = { [weak coordinator = context.coordinator,
                           weak button] in
            guard let button else { return }
            coordinator?.present(from: button)
        }
        return button
    }

    func updateUIView(_ button: NativeNavMenuControl, context: Context) {
        button.normalTint = tint
        button.setPressHighlight(pressHighlight)
        var configuration = UIButton.Configuration.plain()
        configuration.contentInsets = .zero
        configuration.image = NativeNavMenuGlyph.image(for: symbol)
        configuration.baseForegroundColor = button.isHighlighted
            ? (pressHighlight ?? tint)
            : tint
        configuration.preferredSymbolConfigurationForImage =
            UIImage.SymbolConfiguration(pointSize: 20, weight: .medium)
        button.configuration = configuration
        button.menuItems = items
        button.accessibilityLabel = title
        button.accessibilityHint = Tr("轻点打开菜单")
        button.setGlassBackground(showsGlassBackground)
    }

    static func dismantleUIView(_ button: NativeNavMenuControl,
                                coordinator: Coordinator) {
        button.onOpen = nil
        coordinator.dismissImmediately()
    }

    final class Coordinator {
        private weak var presentedMenu: NativeNavMenuViewController?

        func present(from button: NativeNavMenuControl) {
            guard presentedMenu == nil,
                  let window = button.window,
                  let root = window.rootViewController else {
                return
            }
            let presenter = Self.topPresenter(from: root)
            let anchor = presenter.view.convert(button.bounds, from: button)
            let controller = NativeNavMenuViewController(
                items: button.menuItems,
                anchorRect: anchor,
                interfaceStyle: button.traitCollection.userInterfaceStyle
            )
            controller.sourceView = button
            controller.onDismiss = { [weak self, weak button] in
                self?.presentedMenu = nil
                if let button {
                    UIAccessibility.post(
                        notification: .layoutChanged,
                        argument: button
                    )
                }
            }
            presentedMenu = controller
            controller.modalPresentationStyle = .overFullScreen
            controller.modalTransitionStyle = .crossDissolve
            presenter.present(controller, animated: false) {
                controller.animateInIfNeeded()
            }
        }

        func dismissImmediately() {
            guard let menu = presentedMenu else { return }
            menu.dismiss(animated: false)
        }

        private static func topPresenter(
            from controller: UIViewController
        ) -> UIViewController {
            var current = controller
            while let presented = current.presentedViewController,
                  !presented.isBeingDismissed {
                current = presented
            }
            if let navigation = current as? UINavigationController,
               let visible = navigation.visibleViewController {
                return topPresenter(from: visible)
            }
            if let tab = current as? UITabBarController,
               let selected = tab.selectedViewController {
                return topPresenter(from: selected)
            }
            return current
        }
    }
}

struct NativeGlassActionButton: UIViewRepresentable {
    let title: String
    let symbol: String
    let tint: UIColor
    let pressHighlight: UIColor
    let action: () -> Void
    let contextActions: [NativeNavMenuAction]

    init(
        title: String,
        symbol: String,
        tint: UIColor,
        pressHighlight: UIColor,
        action: @escaping () -> Void,
        contextActions: [NativeNavMenuAction] = []
    ) {
        self.title = title
        self.symbol = symbol
        self.tint = tint
        self.pressHighlight = pressHighlight
        self.action = action
        self.contextActions = contextActions
    }

    func makeUIView(context: Context) -> NativeNavMenuControl {
        let button = NativeNavMenuControl()
        button.accessibilityLabel = title
        button.onTap = action
        return button
    }

    func updateUIView(_ button: NativeNavMenuControl,
                      context: Context) {
        button.onTap = action
        button.menuItems = []
        button.setContextMenuActions(contextActions)
        button.normalTint = tint
        let image = NativeNavMenuGlyph.image(for: symbol)
        if #available(iOS 26.0, *) {
            button.setPressHighlight(nil)
            var configuration = UIButton.Configuration.glass()
            configuration.image = image
            configuration.baseForegroundColor = tint
            configuration.preferredSymbolConfigurationForImage =
                UIImage.SymbolConfiguration(
                    pointSize: 20,
                    weight: .medium
                )
            button.configuration = configuration
            button.setGlassBackground(false)
        } else {
            button.setPressHighlight(pressHighlight)
            var configuration = UIButton.Configuration.plain()
            configuration.contentInsets = .zero
            configuration.image = image
            configuration.baseForegroundColor = button.isHighlighted
                ? pressHighlight
                : tint
            configuration.preferredSymbolConfigurationForImage =
                UIImage.SymbolConfiguration(
                    pointSize: 20,
                    weight: .medium
                )
            button.configuration = configuration
            button.setGlassBackground(true)
        }
        button.accessibilityLabel = title
        button.accessibilityHint = nil
    }

}

struct NativeGlassHostingButton<Label: View>: UIViewRepresentable {
    let title: String
    let tint: UIColor
    let pressHighlight: UIColor?
    let maxWidth: CGFloat
    let showsGlassBackground: Bool
    let glassInset: CGFloat
    let action: () -> Void
    let label: Label

    init(
        title: String,
        tint: UIColor,
        pressHighlight: UIColor? = nil,
        maxWidth: CGFloat,
        showsGlassBackground: Bool = false,
        glassInset: CGFloat = 0,
        action: @escaping () -> Void,
        @ViewBuilder label: () -> Label
    ) {
        self.title = title
        self.tint = tint
        self.pressHighlight = pressHighlight
        self.maxWidth = maxWidth
        self.showsGlassBackground = showsGlassBackground
        self.glassInset = glassInset
        self.action = action
        self.label = label()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(label: label)
    }

    func makeUIView(context: Context) -> NativeNavMenuControl {
        let button = NativeNavMenuControl()
        button.accessibilityLabel = title
        button.onTap = action
        button.setHostedContent(
            context.coordinator.host.view,
            intrinsicSize: measuredSize(context.coordinator)
        )
        return button
    }

    func updateUIView(
        _ button: NativeNavMenuControl,
        context: Context
    ) {
        context.coordinator.host.rootView = label
        button.onTap = action
        button.menuItems = []
        button.setContextMenuActions([])
        button.normalTint = tint
        button.setGlassInset(glassInset)
        if #available(iOS 26.0, *), showsGlassBackground {
            button.setPressHighlight(nil)
            var configuration = UIButton.Configuration.glass()
            configuration.baseForegroundColor = tint
            button.configuration = configuration
            button.setGlassBackground(false)
        } else {
            button.setPressHighlight(pressHighlight)
            var configuration = UIButton.Configuration.plain()
            configuration.contentInsets = .zero
            configuration.baseForegroundColor = tint
            button.configuration = configuration
            button.setGlassBackground(showsGlassBackground)
        }
        button.accessibilityLabel = title
        button.accessibilityHint = nil
        button.setHostedContent(
            context.coordinator.host.view,
            intrinsicSize: measuredSize(context.coordinator)
        )
    }

    static func dismantleUIView(
        _ button: NativeNavMenuControl,
        coordinator: Coordinator
    ) {
        button.setHostedContent(nil, intrinsicSize: .zero)
        button.onTap = nil
    }

    private func measuredSize(_ coordinator: Coordinator) -> CGSize {
        let fitted = coordinator.host.sizeThatFits(
            in: CGSize(width: maxWidth, height: 120)
        )
        return CGSize(
            width: max(1, ceil(fitted.width)),
            height: max(1, ceil(fitted.height))
        )
    }

    final class Coordinator {
        let host: UIHostingController<Label>

        init(label: Label) {
            host = UIHostingController(rootView: label)
            host.view.backgroundColor = .clear
            host.view.isUserInteractionEnabled = false
        }
    }
}

private enum NativeNavMenuGlyph {
    static func image(for symbol: String) -> UIImage? {
        guard symbol == "line.3.horizontal" else {
            return UIImage(systemName: symbol)
        }
        let side: CGFloat = 20
        let format = UIGraphicsImageRendererFormat()
        format.scale = 0
        format.opaque = false
        return UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { _ in
            UIColor.black.setStroke()
            let path = UIBezierPath()
            path.lineWidth = 1.8
            path.lineCapStyle = .round
            for y in [5.2, 10.0, 14.8] {
                path.move(to: CGPoint(x: 2.5, y: y))
                path.addLine(to: CGPoint(x: 17.5, y: y))
            }
            path.stroke()
        }.withRenderingMode(.alwaysTemplate)
    }
}

final class NativeNavMenuControl: UIButton,
                                  UIContextMenuInteractionDelegate {
    private let glassView = UIVisualEffectView(effect: nil)
    private let pressHighlightView = UIView()
    private let pressHighlightGradient = CAGradientLayer()
    private let pressRippleLayer = CAShapeLayer()
    private weak var hostedContentView: UIView?
    private var hostedIntrinsicSize: CGSize = .zero
    private var glassInset: CGFloat = 4
    private var contextMenuActions: [NativeNavMenuAction] = []
    private lazy var contextInteraction = UIContextMenuInteraction(
        delegate: self
    )
    private var wantsGlass = false
    private var pressHighlightColor: UIColor?
    var normalTint: UIColor = .label
    var menuItems: [NativeNavMenuAction] = []
    var onOpen: (() -> Void)?
    var onTap: (() -> Void)?

    override var intrinsicContentSize: CGSize {
        hostedIntrinsicSize == .zero
            ? super.intrinsicContentSize
            : hostedIntrinsicSize
    }

    override var isHighlighted: Bool {
        didSet {
            let highlighted = isHighlighted
            let reduceMotion = UIAccessibility.isReduceMotionEnabled
            let pressedTransform = reduceMotion
                ? CGAffineTransform(scaleX: 0.98, y: 0.98)
                : CGAffineTransform(
                    scaleX: 0.955,
                    y: 0.82
                ).translatedBy(x: 0, y: 0.9)
            if pressHighlightColor != nil {
                updateTint(highlighted)
                pressHighlightView.isHidden = false
                if highlighted {
                    UIView.animate(
                        withDuration: 0.12,
                        delay: 0,
                        usingSpringWithDamping: 0.86,
                        initialSpringVelocity: 0.24,
                        options: [
                            .allowUserInteraction,
                            .beginFromCurrentState
                        ]
                    ) {
                        self.alpha = 1
                        self.transform = pressedTransform
                        self.pressHighlightView.alpha = 1
                        self.pressHighlightView.transform = reduceMotion
                            ? CGAffineTransform(scaleX: 0.98, y: 0.98)
                            : CGAffineTransform(
                                scaleX: 0.955,
                                y: 0.84
                            )
                        self.layer.shadowOpacity = 0.34
                    }
                } else {
                    UIView.animate(
                        withDuration: reduceMotion ? 0.16 : 0.44,
                        delay: 0,
                        usingSpringWithDamping: reduceMotion ? 0.88 : 0.45,
                        initialSpringVelocity: reduceMotion ? 0.18 : 0.66,
                        options: [
                            .allowUserInteraction,
                            .beginFromCurrentState
                        ]
                    ) {
                        self.transform = .identity
                    }
                    UIView.animate(
                        withDuration: reduceMotion ? 0.14 : 0.34,
                        delay: reduceMotion ? 0 : 0.025,
                        usingSpringWithDamping: 0.56,
                        initialSpringVelocity: 0.44,
                        options: [
                            .allowUserInteraction,
                            .beginFromCurrentState
                        ]
                    ) {
                        self.pressHighlightView.transform = .identity
                    }
                    UIView.animate(
                        withDuration: 0.24,
                        delay: reduceMotion ? 0 : 0.04,
                        options: [
                            .allowUserInteraction,
                            .beginFromCurrentState,
                            .curveEaseOut
                        ]
                    ) {
                        self.pressHighlightView.alpha = 0
                        self.layer.shadowOpacity = 0
                    }
                }
                return
            }
            UIView.animate(
                withDuration: highlighted ? 0.12 : 0.36,
                delay: 0,
                usingSpringWithDamping: highlighted ? 0.86 : 0.56,
                initialSpringVelocity: highlighted ? 0.24 : 0.52,
                options: [.beginFromCurrentState, .allowUserInteraction]
            ) {
                self.alpha = highlighted ? 0.76 : 1
                self.transform = highlighted ? pressedTransform : .identity
            }
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        glassView.isUserInteractionEnabled = false
        glassView.isAccessibilityElement = false
        glassView.clipsToBounds = true
        glassView.layer.cornerCurve = .continuous
        insertSubview(glassView, at: 0)
        pressHighlightView.isUserInteractionEnabled = false
        pressHighlightView.isHidden = true
        pressHighlightView.alpha = 0
        pressHighlightView.backgroundColor = .clear
        pressHighlightView.layer.cornerCurve = .continuous
        pressHighlightGradient.startPoint = CGPoint(x: 0.16, y: 0.08)
        pressHighlightGradient.endPoint = CGPoint(x: 0.84, y: 0.94)
        pressHighlightView.layer.addSublayer(pressHighlightGradient)
        pressRippleLayer.fillColor = UIColor.clear.cgColor
        pressRippleLayer.strokeColor = UIColor.white
            .withAlphaComponent(0.42).cgColor
        pressRippleLayer.lineWidth = 1.0
        pressRippleLayer.opacity = 0
        pressHighlightView.layer.addSublayer(pressRippleLayer)
        addSubview(pressHighlightView)
        addInteraction(contextInteraction)
        layer.shadowRadius = 8
        layer.shadowOffset = .zero
        addTarget(self, action: #selector(openMenu), for: .touchUpInside)
        updateGlassEffect()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func openMenu() {
        guard isEnabled else { return }
        SystemHaptics.light()
        pulsePressHighlight()
        if menuItems.isEmpty {
            onTap?()
        } else {
            onOpen?()
        }
    }

    func setGlassBackground(_ enabled: Bool) {
        wantsGlass = enabled
        glassView.isHidden = !enabled
        updateGlassEffect()
        setNeedsLayout()
    }

    func setGlassInset(_ inset: CGFloat) {
        let next = max(0, inset)
        guard abs(glassInset - next) > 0.01 else { return }
        glassInset = next
        setNeedsLayout()
    }

    func setHostedContent(
        _ view: UIView?,
        intrinsicSize: CGSize
    ) {
        if hostedContentView !== view {
            hostedContentView?.removeFromSuperview()
            hostedContentView = view
            if let view {
                view.isUserInteractionEnabled = false
                view.backgroundColor = .clear
                insertSubview(view, belowSubview: pressHighlightView)
            }
        }
        let nextSize = CGSize(
            width: max(1, ceil(intrinsicSize.width)),
            height: max(1, ceil(intrinsicSize.height))
        )
        if abs(hostedIntrinsicSize.width - nextSize.width) > 0.5
            || abs(hostedIntrinsicSize.height - nextSize.height) > 0.5 {
            hostedIntrinsicSize = nextSize
            invalidateIntrinsicContentSize()
        }
        setNeedsLayout()
    }

    func setContextMenuActions(_ actions: [NativeNavMenuAction]) {
        contextMenuActions = actions
    }

    func setPressHighlight(_ color: UIColor?) {
        pressHighlightColor = color
        pressHighlightView.isHidden = color == nil
        if let color {
            pressHighlightGradient.colors = [
                UIColor.white.withAlphaComponent(0.34).cgColor,
                color.withAlphaComponent(0.26).cgColor,
                color.withAlphaComponent(0.08).cgColor
            ]
            pressHighlightGradient.locations = [0, 0.46, 1]
        } else {
            pressHighlightGradient.colors = []
        }
        layer.shadowColor = color?.cgColor
        if color == nil {
            pressHighlightView.alpha = 0
            layer.shadowOpacity = 0
        }
        updateTint(isHighlighted)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        hostedContentView?.frame = bounds
        glassView.frame = bounds.insetBy(
            dx: glassInset,
            dy: glassInset
        )
        glassView.layer.cornerRadius = min(glassView.bounds.width,
                                           glassView.bounds.height) / 2
        pressHighlightView.frame = bounds.insetBy(dx: 1, dy: 1)
        pressHighlightView.layer.cornerRadius = min(
            pressHighlightView.bounds.width,
            pressHighlightView.bounds.height
        ) / 2
        pressHighlightGradient.frame = pressHighlightView.bounds
        pressHighlightGradient.cornerRadius =
            pressHighlightView.layer.cornerRadius
        pressHighlightGradient.cornerCurve = .continuous
        pressRippleLayer.frame = pressHighlightView.bounds
        pressRippleLayer.path = UIBezierPath(
            ovalIn: pressHighlightView.bounds.insetBy(dx: 2.5, dy: 2.5)
        ).cgPath
        let shadowPath = UIBezierPath(
            ovalIn: bounds.insetBy(
                dx: glassInset + 1,
                dy: glassInset + 1
            )
        ).cgPath
        layer.shadowPath = shadowPath
        sendSubviewToBack(glassView)
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.userInterfaceStyle
            != traitCollection.userInterfaceStyle {
            updateGlassEffect()
        }
    }

    private func updateGlassEffect() {
        guard wantsGlass else {
            glassView.effect = nil
            return
        }
        glassView.effect = nativeSystemGlassEffect(
            interactive: true,
            dark: traitCollection.userInterfaceStyle == .dark
        )
    }

    private func updateTint(_ highlighted: Bool) {
        guard var configuration else { return }
        configuration.baseForegroundColor = highlighted
            ? (pressHighlightColor ?? normalTint)
            : normalTint
        self.configuration = configuration
    }

    func contextMenuInteraction(
        _ interaction: UIContextMenuInteraction,
        configurationForMenuAtLocation location: CGPoint
    ) -> UIContextMenuConfiguration? {
        guard !contextMenuActions.isEmpty else { return nil }
        let actions = contextMenuActions
        return UIContextMenuConfiguration(
            identifier: nil,
            previewProvider: nil
        ) { _ in
            UIMenu(
                children: actions.map { item in
                    UIAction(
                        title: item.title,
                        image: UIImage(systemName: item.symbol),
                        attributes: item.destructive
                            ? [.destructive]
                            : []
                    ) { _ in
                        item.action()
                    }
                }
            )
        }
    }

    private func pulsePressHighlight() {
        guard pressHighlightColor != nil,
              !UIAccessibility.isReduceMotionEnabled else {
            return
        }
        updateTint(false)
        pressHighlightView.isHidden = false
        pressRippleLayer.removeAllAnimations()
        pressRippleLayer.opacity = 0
        let opacity = CAKeyframeAnimation(keyPath: "opacity")
        opacity.values = [0, 0.44, 0]
        opacity.keyTimes = [0, 0.20, 1]
        opacity.duration = 0.38
        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.80, 1.02, 1.12]
        scale.keyTimes = [0, 0.56, 1]
        scale.duration = 0.38
        let group = CAAnimationGroup()
        group.animations = [opacity, scale]
        group.duration = 0.38
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        group.isRemovedOnCompletion = true
        pressRippleLayer.add(group, forKey: "xingyan.nav.droplet-ripple")
        UIView.animate(
            withDuration: 0.22,
            delay: 0.02,
            options: [
                .allowUserInteraction,
                .curveEaseOut,
                .beginFromCurrentState
            ]
        ) {
            self.pressHighlightView.alpha = 0
            self.layer.shadowOpacity = 0
        }
    }
}

private final class NativeNavMenuViewController: UIViewController,
                                               UIGestureRecognizerDelegate {
    private let items: [NativeNavMenuAction]
    private let anchorRect: CGRect
    private let preferredInterfaceStyle: UIUserInterfaceStyle
    private let reduceMotion = UIAccessibility.isReduceMotionEnabled
    private let reduceTransparency =
        UIAccessibility.isReduceTransparencyEnabled

    private let dimView = UIView()
    private let cardView = UIView()
    private let glassView = UIVisualEffectView(effect: nil)
    private let veilView = UIView()
    private let borderView = UIView()
    private let contentView = UIView()
    private var rows: [NativeNavMenuRowButton] = []
    private var separators: [UIView] = []
    private var rowHeight: CGFloat = 44
    private var cardWidth: CGFloat = 156
    private var intrinsicCardWidth: CGFloat = 148
    private var cardHeight: CGFloat = 0

    private var didAnimateIn = false
    private var isDismissing = false
    weak var sourceView: UIView?
    var onDismiss: (() -> Void)?

    init(items: [NativeNavMenuAction],
         anchorRect: CGRect,
         interfaceStyle: UIUserInterfaceStyle) {
        self.items = items
        self.anchorRect = anchorRect
        self.preferredInterfaceStyle = interfaceStyle
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.overrideUserInterfaceStyle = preferredInterfaceStyle

        dimView.backgroundColor = .black
        dimView.alpha = 0
        let tap = UITapGestureRecognizer(
            target: self,
            action: #selector(dimTapped)
        )
        tap.delegate = self
        dimView.addGestureRecognizer(tap)
        view.addSubview(dimView)

        cardView.backgroundColor = .clear
        cardView.layer.cornerRadius = 18
        cardView.layer.cornerCurve = .continuous
        cardView.layer.shadowColor = UIColor.black.cgColor
        cardView.layer.shadowOpacity =
            traitCollection.userInterfaceStyle == .dark ? 0.32 : 0.14
        cardView.layer.shadowRadius = 22
        cardView.layer.shadowOffset = CGSize(width: 0, height: 10)
        cardView.layer.shouldRasterize = false
        view.addSubview(cardView)

        glassView.isUserInteractionEnabled = false
        glassView.clipsToBounds = true
        glassView.layer.cornerRadius = 18
        glassView.layer.cornerCurve = .continuous
        cardView.addSubview(glassView)

        veilView.isUserInteractionEnabled = false
        veilView.clipsToBounds = true
        veilView.layer.cornerRadius = 18
        veilView.layer.cornerCurve = .continuous
        cardView.addSubview(veilView)

        borderView.isUserInteractionEnabled = false
        borderView.layer.cornerRadius = 18
        borderView.layer.cornerCurve = .continuous
        borderView.layer.borderWidth = 0.6
        cardView.addSubview(borderView)

        contentView.isUserInteractionEnabled = true
        cardView.addSubview(contentView)

        buildRows()
        updateAppearance()
        view.accessibilityViewIsModal = true
        cardView.accessibilityViewIsModal = true
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        dimView.frame = view.bounds
        layoutCard()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        animateInIfNeeded()
    }

    func animateInIfNeeded() {
        guard viewIfLoaded?.window != nil, !didAnimateIn else { return }
        didAnimateIn = true
        let targetDim = traitCollection.userInterfaceStyle == .dark
            ? 0.12
            : 0.055
        if reduceMotion {
            cardView.alpha = 0
            cardView.transform = .identity
            UIView.animate(withDuration: 0.12,
                           delay: 0,
                           options: [.beginFromCurrentState, .curveEaseOut]) {
                self.cardView.alpha = 1
                self.dimView.alpha = targetDim
            } completion: { _ in
                self.announceMenu()
            }
            return
        }

        /* The pre-2026-11-22 Contacts plus card opened from a 0.42
           top-trailing anchor with a small upward pull and fading veil.
           Recreate that exact spatial transition on the native glass card. */
        view.setNeedsLayout()
        view.layoutIfNeeded()
        cardView.alpha = 0
        cardView.transform = topTrailingTransform(
            scale: 0.42,
            offsetY: -10
        )
        UIView.animate(
            withDuration: 0.40,
            delay: 0,
            usingSpringWithDamping: 0.72,
            initialSpringVelocity: 0.38,
            options: [.beginFromCurrentState, .allowUserInteraction]
        ) {
            self.cardView.alpha = 1
            self.cardView.transform = .identity
            self.dimView.alpha = targetDim
        } completion: { _ in
            self.announceMenu()
        }
    }

    override func dismiss(
        animated: Bool = true,
        completion: (() -> Void)? = nil
    ) {
        guard !isDismissing else { return }
        isDismissing = true
        let finish: () -> Void = { [weak self] in
            let onDismiss = self?.onDismiss
            onDismiss?()
            completion?()
        }
        guard animated, !reduceMotion else {
            presentingViewController?.dismiss(animated: false,
                                              completion: finish)
            return
        }
        UIView.animate(
            withDuration: 0.17,
            delay: 0,
            options: [.beginFromCurrentState, .curveEaseIn]
        ) {
            self.cardView.alpha = 0
            self.cardView.transform = self.topTrailingTransform(
                scale: 0.92
            )
            self.dimView.alpha = 0
        } completion: { _ in
            self.presentingViewController?.dismiss(animated: false,
                                                   completion: finish)
        }
    }

    override func accessibilityPerformEscape() -> Bool {
        dismiss()
        return true
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.userInterfaceStyle
            != traitCollection.userInterfaceStyle {
            updateAppearance()
        }
    }

    private func buildRows() {
        let titleFont = NativeNavMenuTypography.titleFont
        let longest = items.map {
            ($0.title as NSString).size(withAttributes: [.font: titleFont]).width
        }.max() ?? 0
        intrinsicCardWidth = max(148, ceil(longest + 64))
        rowHeight = max(
            44,
            ceil(titleFont.lineHeight + 14)
        )
        let separatorHeight = 1 / max(2, UIScreen.main.scale)
        cardHeight = 8
            + rowHeight * CGFloat(items.count)
            + separatorHeight * CGFloat(max(0, items.count - 1))

        for (index, item) in items.enumerated() {
            let row = NativeNavMenuRowButton(
                item: item,
                font: titleFont,
                reduceMotion: reduceMotion
            )
            row.addAction(UIAction { [weak self] _ in
                self?.activate(item)
            }, for: .touchUpInside)
            contentView.addSubview(row)
            rows.append(row)

            if index < items.count - 1 {
                let separator = UIView()
                separator.isUserInteractionEnabled = false
                contentView.addSubview(separator)
                separators.append(separator)
            }
        }
    }

    private func layoutCard() {
        let bounds = view.bounds
        guard bounds.width > 0, bounds.height > 0 else { return }
        let safe = view.safeAreaInsets
        let sideMargin: CGFloat = 12
        let verticalGap: CGFloat = 7
        let anchor = sourceView.flatMap { source -> CGRect? in
            guard source.window != nil else { return nil }
            return view.convert(source.bounds, from: source)
        } ?? anchorRect
        cardWidth = min(
            max(148, bounds.width - safe.left - safe.right - sideMargin * 2),
            min(224, intrinsicCardWidth)
        )

        let rightEdge = min(
            bounds.width - safe.right - sideMargin,
            max(safe.left + sideMargin + cardWidth, anchor.maxX)
        )
        let x = max(
            safe.left + sideMargin,
            min(rightEdge - cardWidth,
                bounds.width - safe.right - sideMargin - cardWidth)
        )

        let maximalY = bounds.height - safe.bottom - sideMargin - cardHeight
        let belowY = anchor.maxY + verticalGap
        let aboveY = anchor.minY - verticalGap - cardHeight
        let y: CGFloat
        if belowY <= maximalY {
            y = max(safe.top + sideMargin, belowY)
        } else if aboveY >= safe.top + sideMargin {
            y = aboveY
        } else {
            y = max(safe.top + sideMargin, min(belowY, maximalY))
        }

        cardView.frame = CGRect(x: x, y: y, width: cardWidth, height: cardHeight)
        glassView.frame = cardView.bounds
        veilView.frame = cardView.bounds
        borderView.frame = cardView.bounds
        contentView.frame = cardView.bounds
        cardView.layer.shadowPath = UIBezierPath(
            roundedRect: cardView.bounds,
            cornerRadius: 18
        ).cgPath

        let separatorHeight = 1 / max(2, UIScreen.main.scale)
        var cursorY: CGFloat = 4
        for (index, row) in rows.enumerated() {
            row.frame = CGRect(
                x: 4,
                y: cursorY,
                width: cardWidth - 8,
                height: rowHeight
            )
            cursorY += rowHeight
            if index < separators.count {
                separators[index].frame = CGRect(
                    x: 43,
                    y: cursorY,
                    width: max(0, cardWidth - 55),
                    height: separatorHeight
                )
                cursorY += separatorHeight
            }
        }
    }

    private func updateAppearance() {
        let dark = traitCollection.userInterfaceStyle == .dark
        dimView.backgroundColor = .black
        cardView.layer.shadowOpacity = dark ? 0.32 : 0.14
        glassView.isHidden = reduceTransparency
        if reduceTransparency {
            cardView.backgroundColor = .secondarySystemGroupedBackground
            veilView.backgroundColor = .clear
            glassView.effect = nil
        } else {
            cardView.backgroundColor = .clear
            glassView.effect = nativeSystemGlassEffect(
                interactive: true,
                dark: dark
            )
            veilView.backgroundColor = dark
                ? UIColor(hex: 0x080A0C).withAlphaComponent(0.22)
                : UIColor.white.withAlphaComponent(0.045)
        }
        borderView.layer.borderColor = (
            dark
                ? UIColor.white.withAlphaComponent(0.13)
                : UIColor.black.withAlphaComponent(0.075)
        ).cgColor
        let separatorColor = UIColor.separator.withAlphaComponent(
            dark ? 0.38 : 0.42
        )
        separators.forEach { $0.backgroundColor = separatorColor }
    }

    private func topTrailingTransform(
        scale: CGFloat,
        offsetY: CGFloat = 0
    ) -> CGAffineTransform {
        let width = cardView.bounds.width
        let height = cardView.bounds.height
        let tx = (1 - scale) * width / 2
        let ty = -(1 - scale) * height / 2 + offsetY
        return CGAffineTransform(
            a: scale,
            b: 0,
            c: 0,
            d: scale,
            tx: tx,
            ty: ty
        )
    }

    private func activate(_ item: NativeNavMenuAction) {
        SystemHaptics.selection()
        dismiss(animated: true) {
            item.action()
        }
    }

    @objc private func dimTapped() {
        dismiss()
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldReceive touch: UITouch
    ) -> Bool {
        !cardView.frame.contains(touch.location(in: view))
    }

    private func announceMenu() {
        guard !rows.isEmpty else { return }
        UIAccessibility.post(notification: .screenChanged,
                             argument: rows[0])
    }
}

private enum NativeNavMenuTypography {
    static var titleFont: UIFont {
        let base = UIFont.systemFont(ofSize: 15.5, weight: .medium)
        return UIFontMetrics(forTextStyle: .body).scaledFont(
            for: base,
            maximumPointSize: 22
        )
    }
}

private final class NativeNavMenuRowButton: UIButton {
    private let iconView = UIImageView()
    private let titleTextLabel = UILabel()
    private let highlightView = UIView()
    private let reduceMotion: Bool

    init(item: NativeNavMenuAction,
         font: UIFont,
         reduceMotion: Bool) {
        self.reduceMotion = reduceMotion
        super.init(frame: .zero)
        backgroundColor = .clear
        clipsToBounds = false
        adjustsImageWhenHighlighted = false
        accessibilityLabel = item.title
        accessibilityTraits = [.button]
        isAccessibilityElement = true

        highlightView.isUserInteractionEnabled = false
        highlightView.alpha = 0
        highlightView.backgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor.white.withAlphaComponent(0.085)
                : UIColor.black.withAlphaComponent(0.052)
        }
        highlightView.layer.cornerRadius = 13
        highlightView.layer.cornerCurve = .continuous
        addSubview(highlightView)

        let pointSize = min(17, font.pointSize + 1)
        let symbolConfiguration = UIImage.SymbolConfiguration(
            pointSize: pointSize,
            weight: .semibold
        )
        iconView.image = UIImage(
            systemName: item.symbol,
            withConfiguration: symbolConfiguration
        )?.withRenderingMode(.alwaysTemplate)
        iconView.contentMode = .scaleAspectFit
        iconView.tintColor = item.destructive
            ? .systemRed
            : UIColor { traits in
                traits.userInterfaceStyle == .dark
                    ? UIColor(hex: 0xFFFFFF).withAlphaComponent(0.92)
                    : UIColor(hex: 0x1C1C1E).withAlphaComponent(0.90)
            }
        iconView.isUserInteractionEnabled = false
        addSubview(iconView)

        titleTextLabel.text = item.title
        titleTextLabel.font = font
        titleTextLabel.adjustsFontForContentSizeCategory = true
        titleTextLabel.textColor = item.destructive
            ? .systemRed
            : .label
        titleTextLabel.numberOfLines = 1
        titleTextLabel.lineBreakMode = .byTruncatingTail
        titleTextLabel.isUserInteractionEnabled = false
        addSubview(titleTextLabel)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet {
            guard oldValue != isHighlighted else { return }
            let active = isHighlighted
            if reduceMotion {
                highlightView.alpha = active ? 1 : 0
                return
            }
            if active {
                UIView.animate(
                    withDuration: 0.065,
                    delay: 0,
                    options: [
                        .beginFromCurrentState,
                        .allowUserInteraction,
                        .curveEaseOut
                    ]
                ) {
                    self.highlightView.alpha = 1
                    self.transform = CGAffineTransform(
                        scaleX: 0.986,
                        y: 0.986
                    )
                }
            } else {
                UIView.animate(
                    withDuration: 0.26,
                    delay: 0,
                    usingSpringWithDamping: 0.72,
                    initialSpringVelocity: 0.18,
                    options: [
                        .beginFromCurrentState,
                        .allowUserInteraction
                    ]
                ) {
                    self.highlightView.alpha = 0
                    self.transform = .identity
                }
            }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        highlightView.frame = bounds.insetBy(dx: 1, dy: 1)
        let iconSide: CGFloat = 22
        iconView.frame = CGRect(
            x: 8,
            y: floor((bounds.height - iconSide) / 2),
            width: iconSide,
            height: iconSide
        )
        let textX = iconView.frame.maxX + 9
        titleTextLabel.frame = CGRect(
            x: textX,
            y: 0,
            width: max(0, bounds.width - textX - 10),
            height: bounds.height
        )
    }
}
