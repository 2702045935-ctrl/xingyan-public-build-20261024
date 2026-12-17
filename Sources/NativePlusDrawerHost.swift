import SwiftUI
import UIKit

protocol NativePlusDrawerNativeDriving: AnyObject {
    func prepareCollapsed()
    func present()
    func beginExternalDrag(at height: CGFloat)
    func setExternalDragHeight(_ height: CGFloat)
    func settleExternalDrag(to target: CGFloat, heightVelocity: CGFloat)
    func dismiss(completion: (() -> Void)?)
    func canBeginDrag(verticalVelocity: CGFloat) -> Bool
    func beginDrag()
    func updateDrag(translationY: CGFloat, velocityY: CGFloat)
    func endDrag(
        translationY: CGFloat,
        velocityY: CGFloat,
        cancelled: Bool
    )
    func toggleDetent()
    func stepDetent(_ delta: Int)
}

final class PlusDrawerMotionModel: ObservableObject {
    @Published var height: CGFloat = 0

    fileprivate weak var nativeDriver: NativePlusDrawerNativeDriving?
    fileprivate var pendingPresentation = false
    fileprivate var isExternalDragActive = false

    fileprivate func attach(_ driver: NativePlusDrawerNativeDriving) {
        nativeDriver = driver
    }

    fileprivate func detach(_ driver: NativePlusDrawerNativeDriving) {
        guard nativeDriver === driver else { return }
        nativeDriver = nil
    }

    func prepareToPresent() {
        height = 0
        pendingPresentation = true
        nativeDriver?.prepareCollapsed()
    }

    func present() {
        guard let nativeDriver else {
            pendingPresentation = true
            return
        }
        pendingPresentation = false
        nativeDriver.present()
    }

    func beginExternalPull() {
        isExternalDragActive = true
        nativeDriver?.beginExternalDrag(at: max(0, height))
    }

    func setExternalPullHeight(_ height: CGFloat) {
        let next = max(0, height)
        if let nativeDriver {
            nativeDriver.setExternalDragHeight(next)
        } else {
            self.height = next
        }
    }

    func settleExternalPull(
        to target: CGFloat,
        heightVelocity: CGFloat
    ) {
        isExternalDragActive = false
        if let nativeDriver {
            nativeDriver.settleExternalDrag(
                to: target,
                heightVelocity: heightVelocity
            )
        } else {
            height = target
        }
    }

    func cancelExternalPull() {
        isExternalDragActive = false
    }

    func requestDismiss(completion: @escaping () -> Void) {
        isExternalDragActive = false
        if let nativeDriver {
            nativeDriver.dismiss(completion: completion)
        } else {
            height = 0
            completion()
        }
    }

    func canBeginNativeDrag(verticalVelocity: CGFloat) -> Bool {
        nativeDriver?.canBeginDrag(verticalVelocity: verticalVelocity) ?? false
    }

    func beginNativeDrag() {
        nativeDriver?.beginDrag()
    }

    func updateNativeDrag(
        translationY: CGFloat,
        velocityY: CGFloat
    ) {
        nativeDriver?.updateDrag(
            translationY: translationY,
            velocityY: velocityY
        )
    }

    func endNativeDrag(
        translationY: CGFloat,
        velocityY: CGFloat,
        cancelled: Bool
    ) {
        nativeDriver?.endDrag(
            translationY: translationY,
            velocityY: velocityY,
            cancelled: cancelled
        )
    }

    func toggleNativeDetent() {
        nativeDriver?.toggleDetent()
    }

    func stepNativeDetent(_ delta: Int) {
        nativeDriver?.stepDetent(delta)
    }
}

struct PlusDrawerComposerLiftModifier: ViewModifier {
    @ObservedObject var motion: PlusDrawerMotionModel
    let safeBottom: CGFloat

    func body(content: Content) -> some View {
        content.padding(
            .bottom,
            max(0, motion.height - safeBottom - 10)
        )
    }
}

/// Native UIKit drawer host. Motion, detents, corner clipping, shadow and
/// dismissal are owned by UIKit; SwiftUI only supplies the drawer contents.
struct NativePlusDrawerHost: UIViewControllerRepresentable {
    let motion: PlusDrawerMotionModel
    let restingHeight: CGFloat
    let expandedHeight: CGFloat
    let reduceMotion: Bool
    let colorScheme: ColorScheme
    let onDismiss: () -> Void
    let content: NativePlusDrawerSurface

    func makeUIViewController(context: Context) -> NativePlusDrawerHostController {
        let controller = NativePlusDrawerHostController(motion: motion)
        configure(controller)
        return controller
    }

    func updateUIViewController(
        _ controller: NativePlusDrawerHostController,
        context: Context
    ) {
        configure(controller)
    }

    private func configure(_ controller: NativePlusDrawerHostController) {
        controller.configure(
            restingHeight: restingHeight,
            expandedHeight: expandedHeight,
            reduceMotion: reduceMotion,
            colorScheme: colorScheme,
            content: content,
            onDismiss: onDismiss
        )
    }
}

private final class NativePlusDrawerRootView: UIView {
    weak var drawerHitView: UIView?

    override func hitTest(
        _ point: CGPoint,
        with event: UIEvent?
    ) -> UIView? {
        guard let drawerHitView else { return nil }
        let drawerPoint = drawerHitView.convert(point, from: self)
        guard drawerHitView.bounds.contains(drawerPoint) else { return nil }
        return drawerHitView.hitTest(drawerPoint, with: event)
    }
}

final class NativePlusDrawerHostController: UIViewController,
    NativePlusDrawerNativeDriving {

    private let motion: PlusDrawerMotionModel
    private let shadowView = UIView()
    private let drawerView = UIView()
    private let hosting = UIHostingController(
        rootView: AnyView(EmptyView())
    )

    private let selectionFeedback = UISelectionFeedbackGenerator()
    private let snapFeedback = UIImpactFeedbackGenerator(style: .soft)

    private var restingHeight: CGFloat = 0
    private var expandedHeight: CGFloat = 0
    private var currentHeight: CGFloat = 0
    private var hostingHeight: CGFloat = 0
    private var dragStartHeight: CGFloat = 0
    private var isDragging = false
    private var lastDetentBucket = 0
    private var reduceMotion = false
    private var onDismissRequest: (() -> Void)?
    private var pendingInitialPresentation = false
    private var pendingDismissCompletion: (() -> Void)?
    private var animator: UIViewPropertyAnimator?
    private var displayLink: CADisplayLink?
    private var animationGeneration = 0

    init(motion: PlusDrawerMotionModel) {
        self.motion = motion
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        displayLink?.invalidate()
        animator?.stopAnimation(true)
        motion.detach(self)
    }

    override func loadView() {
        let root = NativePlusDrawerRootView()
        root.backgroundColor = .clear
        root.isOpaque = false
        view = root
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isOpaque = false

        shadowView.isUserInteractionEnabled = false
        shadowView.backgroundColor = .clear
        shadowView.layer.shadowColor = UIColor.black.cgColor
        shadowView.layer.shadowRadius = 24
        shadowView.layer.shadowOffset = CGSize(width: 0, height: -8)
        shadowView.layer.shadowOpacity = 0
        view.addSubview(shadowView)

        drawerView.backgroundColor = .clear
        drawerView.clipsToBounds = true
        drawerView.layer.cornerCurve = .continuous
        drawerView.layer.maskedCorners = [
            .layerMinXMinYCorner,
            .layerMaxXMinYCorner
        ]
        drawerView.isHidden = true
        shadowView.isHidden = true
        view.addSubview(drawerView)

        addChild(hosting)
        hosting.view.backgroundColor = .clear
        hosting.view.isOpaque = false
        hosting.view.insetsLayoutMarginsFromSafeArea = false
        hosting.view.autoresizingMask = [.flexibleWidth]
        drawerView.addSubview(hosting.view)
        hosting.didMove(toParent: self)

        (view as? NativePlusDrawerRootView)?.drawerHitView = drawerView
        motion.attach(self)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if hostingHeight > 0.5 {
            hosting.view.frame = CGRect(
                x: 0,
                y: 0,
                width: max(1, view.bounds.width),
                height: hostingHeight
            )
        }
        if animator == nil, !isDragging {
            applyHeight(currentHeight, publish: false)
        }
        if pendingInitialPresentation,
           view.bounds.width > 1,
           view.bounds.height > 1 {
            pendingInitialPresentation = false
            startPresentationAnimation()
        }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        displayLink?.invalidate()
        displayLink = nil
        animator?.stopAnimation(true)
        animator = nil
    }

    func configure(
        restingHeight: CGFloat,
        expandedHeight: CGFloat,
        reduceMotion: Bool,
        colorScheme: ColorScheme,
        content: NativePlusDrawerSurface,
        onDismiss: @escaping () -> Void
    ) {
        let limitsChanged =
            abs(self.restingHeight - restingHeight) > 0.5
                || abs(self.expandedHeight - expandedHeight) > 0.5
        self.restingHeight = restingHeight
        self.expandedHeight = expandedHeight
        self.reduceMotion = reduceMotion
        self.onDismissRequest = onDismiss
        hosting.rootView = AnyView(content)

        let style: UIUserInterfaceStyle =
            colorScheme == .dark ? .dark : .light
        view.overrideUserInterfaceStyle = style
        hosting.view.overrideUserInterfaceStyle = style
        motion.attach(self)

        if limitsChanged,
           animator == nil,
           !isDragging,
           currentHeight > 1 {
            let clamped = min(
                max(currentHeight, restingHeight),
                max(restingHeight, expandedHeight)
            )
            if abs(clamped - currentHeight) > 0.5 {
                setHostingHeight(max(hostingHeight, clamped))
                applyHeight(clamped, publish: true)
            }
        }

        if motion.pendingPresentation {
            motion.present()
        }
        if motion.isExternalDragActive, !isDragging {
            beginExternalDrag(at: max(0, motion.height))
        }
    }

    func prepareCollapsed() {
        cancelAnimator()
        isDragging = false
        pendingInitialPresentation = false
        pendingDismissCompletion = nil
        setHostingHeight(0)
        applyHeight(0, publish: false)
        motion.height = 0
        drawerView.isHidden = true
        shadowView.isHidden = true
    }

    func present() {
        guard view.bounds.width > 1, view.bounds.height > 1 else {
            pendingInitialPresentation = true
            return
        }
        startPresentationAnimation()
    }

    private func startPresentationAnimation() {
        cancelAnimator()
        isDragging = false
        pendingDismissCompletion = nil
        drawerView.isHidden = false
        shadowView.isHidden = false
        setHostingHeight(restingHeight)
        applyHeight(0, publish: true)
        animate(to: restingHeight, heightVelocity: 0)
    }

    func beginExternalDrag(at height: CGFloat) {
        cancelAnimator()
        isDragging = true
        setHostingHeight(max(restingHeight, currentHeight))
        applyHeight(
            min(max(0, height), max(restingHeight, expandedHeight)),
            publish: true
        )
        snapFeedback.prepare()
    }

    func setExternalDragHeight(_ height: CGFloat) {
        if !isDragging {
            beginExternalDrag(at: currentHeight)
        }
        applyHeight(
            min(max(0, height), max(restingHeight, expandedHeight)),
            publish: true
        )
    }

    func settleExternalDrag(
        to target: CGFloat,
        heightVelocity: CGFloat
    ) {
        isDragging = false
        if target <= 0.5 {
            onDismissRequest?()
            return
        }
        snapFeedback.impactOccurred(intensity: 0.68)
        animate(to: target, heightVelocity: heightVelocity)
    }

    func dismiss(completion: (() -> Void)?) {
        cancelAnimator()
        isDragging = false
        pendingDismissCompletion = completion
        if currentHeight <= 1 {
            finishCollapsed()
            let finish = pendingDismissCompletion
            pendingDismissCompletion = nil
            finish?()
            return
        }
        animate(to: 0, heightVelocity: 0)
    }

    func canBeginDrag(verticalVelocity: CGFloat) -> Bool {
        guard currentHeight > 1, !isDragging else { return false }
        if currentHeight >= expandedHeight - 2, verticalVelocity < 0 {
            return false
        }
        return true
    }

    func beginDrag() {
        cancelAnimator()
        guard currentHeight > 1 else { return }
        isDragging = true
        setHostingHeight(max(expandedHeight, currentHeight))
        dragStartHeight = currentHeight
        lastDetentBucket = currentHeight > midpoint ? 1 : 0
        selectionFeedback.prepare()
        snapFeedback.prepare()
    }

    func updateDrag(
        translationY: CGFloat,
        velocityY: CGFloat
    ) {
        guard isDragging else { return }
        let raw = dragStartHeight - translationY
        let next = resistedHeight(raw)
        applyHeight(next, publish: true)
        let bucket = next > midpoint ? 1 : 0
        if bucket != lastDetentBucket {
            lastDetentBucket = bucket
            selectionFeedback.selectionChanged()
            selectionFeedback.prepare()
        }
    }

    func endDrag(
        translationY: CGFloat,
        velocityY: CGFloat,
        cancelled: Bool
    ) {
        guard isDragging else { return }
        isDragging = false
        let current = max(0, currentHeight)
        let projected = current - velocityY * 0.17
        let resting = max(1, restingHeight)
        let expanded = max(resting, expandedHeight)

        if !cancelled,
           (projected < resting * 0.44
                || current < resting * 0.60
                || (velocityY > 760 && current < expanded * 0.72)) {
            onDismissRequest?()
            return
        }

        let target: CGFloat
        if velocityY > 620, current < expanded - 24 {
            target = resting
        } else if velocityY < -620 {
            target = expanded
        } else if projected > (resting + expanded) / 2 {
            target = expanded
        } else {
            target = resting
        }
        snapFeedback.impactOccurred(intensity: 0.68)
        animate(to: target, heightVelocity: -velocityY)
    }

    func toggleDetent() {
        cancelAnimator()
        guard currentHeight > 1 else { return }
        let target = currentHeight > midpoint
            ? restingHeight
            : expandedHeight
        selectionFeedback.selectionChanged()
        animate(to: target, heightVelocity: 0)
    }

    func stepDetent(_ delta: Int) {
        guard currentHeight > 1 else { return }
        if delta < 0, currentHeight <= restingHeight + 18 {
            onDismissRequest?()
            return
        }
        selectionFeedback.selectionChanged()
        animate(
            to: delta > 0 ? expandedHeight : restingHeight,
            heightVelocity: 0
        )
    }

    private var midpoint: CGFloat {
        (restingHeight + expandedHeight) / 2
    }

    private func resistedHeight(_ raw: CGFloat) -> CGFloat {
        let upper = max(restingHeight, expandedHeight)
        guard raw > upper else { return max(0, raw) }
        let overflow = raw - upper
        return upper + 26 * (1 - 1 / (overflow * 0.018 + 1))
    }

    private func animate(
        to target: CGFloat,
        heightVelocity: CGFloat
    ) {
        cancelAnimator()
        let start = currentHeight
        if reduceMotion || abs(target - start) < 0.5 {
            if target > 0.5 {
                setHostingHeight(target)
            }
            applyHeight(target, publish: true)
            if target <= 0.5 { finishCollapsed() }
            return
        }

        // Layout the SwiftUI content once at its destination height, then
        // reveal it through the native clipping container. This avoids
        // re-running the photo grid's layout on every animation frame.
        if target > hostingHeight + 0.5 {
            setHostingHeight(target)
        }

        let distance = max(1, abs(target - start))
        let normalized = min(
            5,
            max(-5, heightVelocity / distance)
        )
        let timing: UISpringTimingParameters
        if target <= 0.5 {
            timing = UISpringTimingParameters(
                dampingRatio: 0.90,
                initialVelocity: .zero
            )
        } else if abs(heightVelocity) > 1 {
            timing = UISpringTimingParameters(
                mass: 2.8,
                stiffness: 390,
                damping: 34,
                initialVelocity: CGVector(dx: 0, dy: normalized)
            )
        } else {
            timing = UISpringTimingParameters(
                dampingRatio: 0.88,
                initialVelocity: .zero
            )
        }

        animationGeneration &+= 1
        let generation = animationGeneration
        let animation = UIViewPropertyAnimator(
            duration: 0,
            timingParameters: timing
        )
        animation.addAnimations { [weak self] in
            self?.applyHeight(target, publish: false)
        }
        animation.addCompletion { [weak self] position in
            guard let self, generation == self.animationGeneration else {
                return
            }
            self.animator = nil
            self.stopDisplayLink()
            self.applyHeight(target, publish: true)
            if target <= 0.5 {
                self.finishCollapsed()
                if position == .end {
                    let completion = self.pendingDismissCompletion
                    self.pendingDismissCompletion = nil
                    completion?()
                }
            } else {
                self.setHostingHeight(target)
            }
        }
        animator = animation
        startDisplayLink()
        animation.startAnimation()
    }

    private func cancelAnimator() {
        let visible = drawerView.layer.presentation()?.bounds.height
            ?? currentHeight
        animationGeneration &+= 1
        if let animator {
            animator.stopAnimation(false)
            animator.finishAnimation(at: .current)
            self.animator = nil
        }
        stopDisplayLink()
        if currentHeight > 0.5 || visible > 0.5 {
            applyHeight(visible, publish: true)
        }
    }

    private func finishCollapsed() {
        motion.height = 0
        currentHeight = 0
        drawerView.isHidden = true
        shadowView.isHidden = true
        setHostingHeight(0)
    }

    private func applyHeight(_ height: CGFloat, publish: Bool) {
        guard view.bounds.width > 1, view.bounds.height > 1 else {
            currentHeight = max(0, height)
            if publish { motion.height = currentHeight }
            return
        }
        let clamped = max(0, min(view.bounds.height, height))
        currentHeight = clamped
        let frame = CGRect(
            x: 0,
            y: view.bounds.height - clamped,
            width: view.bounds.width,
            height: clamped
        )
        drawerView.frame = frame
        shadowView.frame = frame
        let neededHeight = max(hostingHeight, clamped)
        if abs(hosting.view.frame.width - frame.width) > 0.5
            || abs(hosting.view.frame.height - neededHeight) > 0.5 {
            hosting.view.frame = CGRect(
                x: 0,
                y: 0,
                width: frame.width,
                height: neededHeight
            )
        }
        let radius = min(30, clamped / 2)
        drawerView.layer.cornerRadius = radius
        shadowView.layer.cornerRadius = radius
        shadowView.layer.shadowPath = UIBezierPath(
            roundedRect: shadowView.bounds,
            byRoundingCorners: [.topLeft, .topRight],
            cornerRadii: CGSize(width: radius, height: radius)
        ).cgPath
        let reveal = min(1, max(0, clamped / max(1, restingHeight)))
        shadowView.layer.shadowOpacity = Float(0.24 * reveal)
        if publish {
            motion.height = clamped
        }
    }

    private func setHostingHeight(_ height: CGFloat) {
        let next = max(1, height)
        guard abs(next - hostingHeight) > 0.5
            || hosting.view.frame.height < 1 else {
            return
        }
        hostingHeight = next
        guard view.bounds.width > 1 else { return }
        hosting.view.frame = CGRect(
            x: 0,
            y: 0,
            width: view.bounds.width,
            height: next
        )
    }

    private func startDisplayLink() {
        stopDisplayLink()
        let link = CADisplayLink(
            target: self,
            selector: #selector(displayTick)
        )
        link.preferredFrameRateRange = CAFrameRateRange(
            minimum: 60,
            maximum: 60,
            preferred: 60
        )
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    @objc private func displayTick() {
        let hiddenHeight = drawerView.layer.presentation()?.bounds.height
            ?? currentHeight
        let next = max(0, min(view.bounds.height, hiddenHeight))
        if abs(next - motion.height) > 0.15 {
            motion.height = next
        }
    }
}

struct PlusDrawerOverlay: View {
    let motion: PlusDrawerMotionModel
    let restingHeight: CGFloat
    let expandedHeight: CGFloat
    let bottomInset: CGFloat
    let items: [PlusItem]
    let store: RecentPhotoStore
    let onTap: (PlusItem) -> Void
    let onLongPress: (PlusItem) -> Bool
    let onPickPhoto: (UIImage) -> Void
    let onOpenLibrary: () -> Void
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack(alignment: .bottom) {
            PlusDrawerScrim(
                motion: motion,
                restingHeight: restingHeight,
                onDismiss: onDismiss
            )
            NativePlusDrawerHost(
                motion: motion,
                restingHeight: restingHeight,
                expandedHeight: expandedHeight,
                reduceMotion: reduceMotion,
                colorScheme: scheme,
                onDismiss: onDismiss,
                content: NativePlusDrawerSurface(
                    motion: motion,
                    bottomInset: bottomInset,
                    items: items,
                    store: store,
                    onTap: onTap,
                    onLongPress: onLongPress,
                    onPickPhoto: onPickPhoto,
                    onOpenLibrary: onOpenLibrary
                )
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .ignoresSafeArea()
        .accessibilityAction(.escape) {
            onDismiss()
        }
    }
}

private struct PlusDrawerScrim: View {
    @ObservedObject var motion: PlusDrawerMotionModel
    let restingHeight: CGFloat
    let onDismiss: () -> Void

    private var reveal: CGFloat {
        min(1, max(0, motion.height / max(1, restingHeight)))
    }

    var body: some View {
        Color.black
            .opacity(0.18 * reveal)
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture {
                onDismiss()
            }
    }
}

struct NativePlusDrawerSurface: View {
    let motion: PlusDrawerMotionModel
    let bottomInset: CGFloat
    let items: [PlusItem]
    @ObservedObject var store: RecentPhotoStore
    let onTap: (PlusItem) -> Void
    let onLongPress: (PlusItem) -> Bool
    let onPickPhoto: (UIImage) -> Void
    let onOpenLibrary: () -> Void

    private var plusPanelHeight: CGFloat {
        NativePlusPanel.requiredHeight(for: items)
    }

    var body: some View {
        ZStack(alignment: .top) {
            ChatPhotoAlbumGrid(
                store: store,
                onPick: onPickPhoto,
                onOpenLibrary: onOpenLibrary,
                topInset: 32 + plusPanelHeight + 6,
                bottomInset: max(14, bottomInset + 18),
                showsLibraryTile: false
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            drawerHeaderFade

            VStack(spacing: 0) {
                NativePlusDrawerDragHandle(
                    actions: drawerDragActions,
                    title: Tr("拖动附件面板"),
                    onTap: {
                        motion.toggleNativeDetent()
                    },
                    onAccessibilityStep: { delta in
                        motion.stepNativeDetent(delta)
                    }
                )
                .frame(height: 32)

                NativePlusPanel(
                    items: items,
                    onTap: onTap,
                    onLongPress: onLongPress,
                    dragActions: drawerDragActions
                )
                .frame(height: plusPanelHeight)
            }
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .background {
            ChatPlusPanelMaterial()
                .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(C.hairline.opacity(0.68))
                .frame(height: 0.5)
        }
        .ignoresSafeArea()
    }

    private var drawerDragActions: NativePlusDrawerDragActions {
        NativePlusDrawerDragActions(
            canBegin: { verticalVelocity in
                motion.canBeginNativeDrag(
                    verticalVelocity: verticalVelocity
                )
            },
            onBegan: {
                motion.beginNativeDrag()
            },
            onChanged: { translationY, velocityY in
                motion.updateNativeDrag(
                    translationY: translationY,
                    velocityY: velocityY
                )
            },
            onEnded: { translationY, velocityY, cancelled in
                motion.endNativeDrag(
                    translationY: translationY,
                    velocityY: velocityY,
                    cancelled: cancelled
                )
            }
        )
    }

    private var drawerHeaderFade: some View {
        LinearGradient(
            stops: [
                .init(color: drawerHeaderColor.opacity(0.98), location: 0),
                .init(color: drawerHeaderColor.opacity(0.96), location: 0.64),
                .init(color: drawerHeaderColor.opacity(0.82), location: 0.84),
                .init(color: Color.clear, location: 1)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .frame(height: 32 + plusPanelHeight + 30)
        .frame(maxWidth: .infinity, alignment: .top)
        .allowsHitTesting(false)
    }

    private var drawerHeaderColor: Color {
        Color(uiColor: .systemBackground)
    }
}
