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
    var glassTint: UIColor? = nil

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
        if #available(iOS 26.0, *) {
            button.usesNativeMenu = !items.isEmpty
            button.menu = items.isEmpty
                ? nil
                : Self.nativeMenu(items)
            button.showsMenuAsPrimaryAction = !items.isEmpty
        } else {
            button.usesNativeMenu = false
            button.menu = nil
            button.showsMenuAsPrimaryAction = false
        }
        button.accessibilityLabel = title
        button.accessibilityHint = Tr("轻点打开菜单")
        button.setGlassAppearance(
            enabled: showsGlassBackground,
            tint: glassTint
        )
    }

    static func dismantleUIView(_ button: NativeNavMenuControl,
                                coordinator: Coordinator) {
        button.onOpen = nil
        button.usesNativeMenu = false
        button.menu = nil
        button.showsMenuAsPrimaryAction = false
        coordinator.dismissImmediately()
    }

    private static func nativeMenu(
        _ items: [NativeNavMenuAction]
    ) -> UIMenu {
        let actions = items.map { item in
            UIAction(
                title: item.title,
                image: UIImage(systemName: item.symbol),
                attributes: item.destructive
                    ? UIAction.Attributes.destructive
                    : UIAction.Attributes()
            ) { _ in
                SystemHaptics.selection()
                item.action()
            }
        }
        return UIMenu(children: actions)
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
        button.usesNativeMenu = false
        button.menu = nil
        button.showsMenuAsPrimaryAction = false
        button.normalTint = tint
        button.setPressHighlight(pressHighlight)
        var configuration = UIButton.Configuration.plain()
        configuration.contentInsets = .zero
        configuration.image = NativeNavMenuGlyph.image(for: symbol)
        configuration.baseForegroundColor = button.isHighlighted
            ? pressHighlight
            : tint
        configuration.preferredSymbolConfigurationForImage =
            UIImage.SymbolConfiguration(pointSize: 20, weight: .medium)
        button.configuration = configuration
        button.accessibilityLabel = title
        button.accessibilityHint = nil
        button.setGlassBackground(true)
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

final class NativeNavMenuControl: UIButton {
    private let glassView = UIVisualEffectView(effect: nil)
    private let pressHighlightView = UIView()
    private let pressHighlightGradient = CAGradientLayer()
    private var wantsGlass = false
    private var pressHighlightColor: UIColor?
    private var glassTintColor: UIColor?
    private var menuPresentationActive = false
    var normalTint: UIColor = .label
    var menuItems: [NativeNavMenuAction] = []
    var usesNativeMenu = false
    var onOpen: (() -> Void)?
    var onTap: (() -> Void)?

    override var isHighlighted: Bool {
        didSet {
            if pressHighlightColor != nil {
                let highlighted = isHighlighted
                updateTint(highlighted)
                pressHighlightView.isHidden = false
                UIView.animate(
                    withDuration: highlighted ? 0.12 : 0.30,
                    delay: 0,
                    usingSpringWithDamping: highlighted ? 0.82 : 0.68,
                    initialSpringVelocity: 0.38,
                    options: [
                        .allowUserInteraction,
                        .beginFromCurrentState
                    ]
                ) {
                self.alpha = 1
                self.transform = highlighted
                        ? CGAffineTransform(scaleX: 0.90, y: 0.90)
                        : .identity
                self.pressHighlightView.alpha = highlighted ? 1 : 0
                    self.layer.shadowOpacity = highlighted ? 0.46 : 0
                }
                return
            }
            UIView.animate(
                withDuration: 0.12,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction]
            ) {
                self.alpha = self.isHighlighted ? 0.76 : 1
                self.transform = self.isHighlighted
                    ? CGAffineTransform(scaleX: 0.96, y: 0.96)
                    : .identity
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
        addSubview(pressHighlightView)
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
        if usesNativeMenu, !menuItems.isEmpty {
            return
        }
        SystemHaptics.light()
        if menuItems.isEmpty {
            pulsePressHighlight()
            onTap?()
        } else {
            onOpen?()
        }
    }

    func setMenuPresentationActive(_ active: Bool) {
        guard menuPresentationActive != active else { return }
        menuPresentationActive = active
        if UIAccessibility.isReduceMotionEnabled {
            transform = active
                ? CGAffineTransform(scaleX: 0.94, y: 0.94)
                : .identity
            pressHighlightView.alpha = active ? 1 : 0
            layer.shadowOpacity = active ? 0.34 : 0
            return
        }
        UIView.animate(
            withDuration: active ? 0.16 : 0.38,
            delay: 0,
            usingSpringWithDamping: active ? 0.82 : 0.68,
            initialSpringVelocity: active ? 0.12 : 0.32,
            options: [
                .beginFromCurrentState,
                .allowUserInteraction
            ]
        ) {
            self.transform = active
                ? CGAffineTransform(scaleX: 0.90, y: 0.90)
                : .identity
            if self.pressHighlightColor != nil {
                if active {
                    self.pressHighlightView.isHidden = false
                }
                self.pressHighlightView.alpha = active ? 1 : 0
            }
            self.layer.shadowOpacity = active ? 0.40 : 0
        } completion: { _ in
            guard !self.menuPresentationActive else { return }
            self.pressHighlightView.isHidden = true
        }
    }

    func setGlassBackground(_ enabled: Bool) {
        setGlassAppearance(enabled: enabled, tint: glassTintColor)
    }

    func setGlassTint(_ color: UIColor?) {
        setGlassAppearance(enabled: wantsGlass, tint: color)
    }

    func setGlassAppearance(enabled: Bool, tint: UIColor?) {
        let tintChanged: Bool
        switch (glassTintColor, tint) {
        case (nil, nil):
            tintChanged = false
        case let (current?, next?):
            tintChanged = !current.isEqual(next)
        default:
            tintChanged = true
        }
        let changed = wantsGlass != enabled || tintChanged
        wantsGlass = enabled
        glassTintColor = tint
        glassView.isHidden = !enabled
        guard changed else { return }
        updateGlassEffect()
        setNeedsLayout()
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
        glassView.frame = bounds.insetBy(dx: 4, dy: 4)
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
        let shadowPath = UIBezierPath(
            ovalIn: bounds.insetBy(dx: 5, dy: 5)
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
            dark: traitCollection.userInterfaceStyle == .dark,
            tint: glassTintColor
        )
    }

    private func updateTint(_ highlighted: Bool) {
        guard var configuration else { return }
        configuration.baseForegroundColor = highlighted
            ? (pressHighlightColor ?? normalTint)
            : normalTint
        self.configuration = configuration
    }

    private func pulsePressHighlight() {
        guard pressHighlightColor != nil,
              !UIAccessibility.isReduceMotionEnabled else {
            return
        }
        updateTint(false)
        pressHighlightView.isHidden = false
        pressHighlightView.alpha = 1
        layer.shadowOpacity = 0.38
        UIView.animate(
            withDuration: 0.30,
            delay: 0.015,
            options: [
                .allowUserInteraction,
                .curveEaseOut,
                .beginFromCurrentState
            ]
        ) {
            self.transform = .identity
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
    private var entranceAnimators: [UIViewPropertyAnimator] = []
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

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        setSourceMenuPresentationActive(false)
    }

    func animateInIfNeeded() {
        guard viewIfLoaded?.window != nil, !didAnimateIn else { return }
        didAnimateIn = true
        setSourceMenuPresentationActive(true)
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

        let origin = menuOriginTransform()
        cardView.alpha = 0
        cardView.transform = origin
        cardView.layer.shadowOpacity = 0
        dimView.alpha = 0
        rows.forEach { row in
            row.alpha = 0
            row.transform = CGAffineTransform(
                translationX: 0,
                y: 7
            ).scaledBy(x: 0.985, y: 0.985)
        }
        separators.forEach { $0.alpha = 0 }

        let targetShadow: Float =
            traitCollection.userInterfaceStyle == .dark
                ? 0.32
                : 0.14
        let cardTiming = UISpringTimingParameters(
            dampingRatio: 0.76,
            initialVelocity: CGVector(dx: 0, dy: 0.18)
        )
        let cardAnimator = UIViewPropertyAnimator(
            duration: 0.44,
            timingParameters: cardTiming
        )
        cardAnimator.addAnimations {
            self.cardView.alpha = 1
            self.cardView.transform = .identity
            self.dimView.alpha = targetDim
            self.cardView.layer.shadowOpacity = targetShadow
            self.separators.forEach { $0.alpha = 1 }
        }
        cardAnimator.addCompletion { _ in
            self.announceMenu()
        }
        entranceAnimators.append(cardAnimator)
        cardAnimator.startAnimation()

        for (index, row) in rows.enumerated() {
            let rowTiming = UISpringTimingParameters(
                dampingRatio: 0.80,
                initialVelocity: CGVector(dx: 0, dy: 0.10)
            )
            let animator = UIViewPropertyAnimator(
                duration: 0.34,
                timingParameters: rowTiming
            )
            animator.addAnimations {
                row.alpha = 1
                row.transform = .identity
            }
            entranceAnimators.append(animator)
            animator.startAnimation(
                afterDelay: 0.052 + Double(index) * 0.020
            )
        }
    }

    override func dismiss(
        animated: Bool = true,
        completion: (() -> Void)? = nil
    ) {
        guard !isDismissing else { return }
        isDismissing = true
        setSourceMenuPresentationActive(false)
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
        let origin = menuOriginTransform()
        let timing = UISpringTimingParameters(
            dampingRatio: 0.90,
            initialVelocity: CGVector(dx: 0, dy: -0.08)
        )
        let animator = UIViewPropertyAnimator(
            duration: 0.26,
            timingParameters: timing
        )
        animator.addAnimations {
            self.cardView.alpha = 0
            self.cardView.transform = origin
            self.dimView.alpha = 0
            self.cardView.layer.shadowOpacity = 0
            self.rows.forEach { row in
                row.alpha = 0
                row.transform = CGAffineTransform(
                    translationX: 0,
                    y: 4
                )
            }
            self.separators.forEach { $0.alpha = 0 }
        }
        animator.addCompletion { _ in
            self.presentingViewController?.dismiss(animated: false,
                                                   completion: finish)
        }
        animator.startAnimation()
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

    private func setSourceMenuPresentationActive(_ active: Bool) {
        (sourceView as? NativeNavMenuControl)?
            .setMenuPresentationActive(active)
    }

    private func menuOriginTransform() -> CGAffineTransform {
        guard cardView.bounds.width > 1,
              cardView.bounds.height > 1 else {
            return CGAffineTransform(scaleX: 0.78, y: 0.78)
        }
        let origin: CGRect
        if let sourceView, sourceView.window != nil {
            origin = view.convert(
                sourceView.bounds,
                from: sourceView
            )
        } else {
            origin = anchorRect
        }
        let cardCenter = CGPoint(
            x: cardView.frame.midX,
            y: cardView.frame.midY
        )
        let dx = (origin.midX - cardCenter.x) * 0.68
        let dy = (origin.midY - cardCenter.y) * 0.68
        return CGAffineTransform(
            translationX: dx,
            y: dy
        ).scaledBy(x: 0.74, y: 0.74)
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
