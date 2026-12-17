import SwiftUI
import UIKit

final class PlusDrawerMotionModel: ObservableObject {
    @Published var height: CGFloat = 0
}

final class PlusDrawerFeedback {
    private let selection = UISelectionFeedbackGenerator()
    private let impact = UIImpactFeedbackGenerator(style: .soft)

    func prepare() {
        selection.prepare()
        impact.prepare()
    }

    func detentChanged() {
        selection.selectionChanged()
        selection.prepare()
    }

    func settle() {
        impact.impactOccurred(intensity: 0.68)
        impact.prepare()
    }
}

struct NativePlusDrawerDragActions {
    let canBegin: (_ verticalVelocity: CGFloat) -> Bool
    let onBegan: () -> Void
    let onChanged: (_ translationY: CGFloat, _ velocityY: CGFloat) -> Void
    let onEnded: (
        _ translationY: CGFloat,
        _ velocityY: CGFloat,
        _ cancelled: Bool
    ) -> Void
}

struct NativePlusPanel: UIViewRepresentable {
    let items: [PlusItem]
    let onTap: (PlusItem) -> Void
    let onLongPress: ((PlusItem) -> Bool)?
    let dragActions: NativePlusDrawerDragActions?

    init(items: [PlusItem],
         onTap: @escaping (PlusItem) -> Void,
         onLongPress: ((PlusItem) -> Bool)? = nil,
         dragActions: NativePlusDrawerDragActions? = nil) {
        self.items = items
        self.onTap = onTap
        self.onLongPress = onLongPress
        self.dragActions = dragActions
    }

    static func requiredHeight(for items: [PlusItem]) -> CGFloat {
        let rows = CGFloat(max(1, Int(ceil(Double(min(items.count, 8)) / 4.0))))
        let tileHeight = XDesign.Layout.plusTile
        let tileGap = XDesign.Space.xs
        let gridPad = XDesign.Space.md
        let gridGap = XDesign.Space.sm
        let dotsHeight = L.v(22, 6, 26)
        let needed = gridPad * 2
            + rows * (tileHeight + tileGap + 28)
            + max(0, rows - 1) * gridGap
            + dotsHeight
        return max(panelH, needed)
    }

    func makeUIView(context: Context) -> NativePlusPanelView {
        let view = NativePlusPanelView()
        view.update(
            items: items,
            onTap: onTap,
            onLongPress: onLongPress,
            dragActions: dragActions
        )
        return view
    }

    func updateUIView(_ view: NativePlusPanelView, context: Context) {
        view.update(
            items: items,
            onTap: onTap,
            onLongPress: onLongPress,
            dragActions: dragActions
        )
    }
}

/// UIKit gesture bridge for the drawer's visible grabber. Keeping the
/// recognizer and accessibility actions in UIKit avoids a second competing
/// SwiftUI gesture state when the feature tray below is being dragged.
struct NativePlusDrawerDragHandle: UIViewRepresentable {
    let actions: NativePlusDrawerDragActions?
    let title: String
    let onTap: () -> Void
    let onAccessibilityStep: (Int) -> Void

    func makeUIView(context: Context) -> NativePlusDrawerDragHandleView {
        let view = NativePlusDrawerDragHandleView()
        configure(view)
        return view
    }

    func updateUIView(_ view: NativePlusDrawerDragHandleView, context: Context) {
        configure(view)
    }

    private func configure(_ view: NativePlusDrawerDragHandleView) {
        view.actions = actions
        view.onTap = onTap
        view.onAccessibilityStep = onAccessibilityStep
        view.accessibilityLabel = title
    }
}

final class NativePlusDrawerDragHandleView: UIView {
    var actions: NativePlusDrawerDragActions?
    var onTap: (() -> Void)?
    var onAccessibilityStep: ((Int) -> Void)?

    private let grip = UIView()
    private lazy var pan = UIPanGestureRecognizer(
        target: self,
        action: #selector(handlePan(_:))
    )
    private lazy var tap = UITapGestureRecognizer(
        target: self,
        action: #selector(handleTap(_:))
    )

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isAccessibilityElement = true
        accessibilityTraits = .adjustable

        grip.translatesAutoresizingMaskIntoConstraints = false
        grip.isUserInteractionEnabled = false
        grip.layer.cornerRadius = 2.5
        grip.layer.cornerCurve = .continuous
        addSubview(grip)
        NSLayoutConstraint.activate([
            grip.centerXAnchor.constraint(equalTo: centerXAnchor),
            grip.centerYAnchor.constraint(equalTo: centerYAnchor),
            grip.widthAnchor.constraint(equalToConstant: 40),
            grip.heightAnchor.constraint(equalToConstant: 5)
        ])
        updateGripColor()

        pan.maximumNumberOfTouches = 1
        addGestureRecognizer(pan)

        tap.require(toFail: pan)
        addGestureRecognizer(tap)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateGripColor()
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard traitCollection.userInterfaceStyle
            != previousTraitCollection?.userInterfaceStyle else {
            return
        }
        updateGripColor()
    }

    override func accessibilityIncrement() {
        onAccessibilityStep?(1)
    }

    override func accessibilityDecrement() {
        onAccessibilityStep?(-1)
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        switch gesture.state {
        case .began:
            actions?.onBegan()
        case .changed:
            actions?.onChanged(
                gesture.translation(in: self).y,
                gesture.velocity(in: self).y
            )
        case .ended:
            actions?.onEnded(
                gesture.translation(in: self).y,
                gesture.velocity(in: self).y,
                false
            )
        case .cancelled, .failed:
            actions?.onEnded(
                gesture.translation(in: self).y,
                0,
                true
            )
        default:
            break
        }
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended else { return }
        onTap?()
    }

    private func updateGripColor() {
        grip.backgroundColor = UIColor(C.label).withAlphaComponent(
            traitCollection.userInterfaceStyle == .dark ? 0.38 : 0.26
        )
    }
}

/// Native interaction layer for the floating plus control. Taps still behave
/// like a button, while an upward pan begins the same drawer motion without
/// adding a second SwiftUI gesture recognizer to the composer hierarchy.
struct NativePlusPullGestureSurface: UIViewRepresentable {
    let accessibilityLabel: String
    let accessibilityHint: String
    let onTap: () -> Void
    let onPressedChange: (Bool) -> Void
    let onPullBegan: () -> Void
    let onPullChanged: (_ pull: CGFloat, _ velocity: CGFloat) -> Void
    let onPullEnded: (
        _ pull: CGFloat,
        _ velocity: CGFloat,
        _ cancelled: Bool
    ) -> Void

    func makeUIView(context: Context) -> NativePlusPullGestureView {
        let view = NativePlusPullGestureView()
        configure(view)
        return view
    }

    func updateUIView(_ view: NativePlusPullGestureView, context: Context) {
        configure(view)
    }

    private func configure(_ view: NativePlusPullGestureView) {
        view.accessibilityLabel = accessibilityLabel
        view.accessibilityHint = accessibilityHint
        view.onTap = onTap
        view.onPressedChange = onPressedChange
        view.onPullBegan = onPullBegan
        view.onPullChanged = onPullChanged
        view.onPullEnded = onPullEnded
    }
}

final class NativePlusPullGestureView: UIView, UIGestureRecognizerDelegate {
    var onTap: (() -> Void)?
    var onPressedChange: ((Bool) -> Void)?
    var onPullBegan: (() -> Void)?
    var onPullChanged: ((CGFloat, CGFloat) -> Void)?
    var onPullEnded: ((CGFloat, CGFloat, Bool) -> Void)?

    private lazy var pan = UIPanGestureRecognizer(
        target: self,
        action: #selector(handlePan(_:))
    )
    private lazy var tap = UITapGestureRecognizer(
        target: self,
        action: #selector(handleTap(_:))
    )

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isAccessibilityElement = true
        accessibilityTraits = .button

        pan.delegate = self
        pan.maximumNumberOfTouches = 1
        pan.cancelsTouchesInView = false
        pan.delaysTouchesBegan = false
        pan.delaysTouchesEnded = false
        addGestureRecognizer(pan)

        tap.cancelsTouchesInView = false
        tap.require(toFail: pan)
        addGestureRecognizer(tap)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func touchesBegan(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        super.touchesBegan(touches, with: event)
        onPressedChange?(true)
    }

    override func touchesEnded(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        super.touchesEnded(touches, with: event)
        onPressedChange?(false)
    }

    override func touchesCancelled(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        super.touchesCancelled(touches, with: event)
        onPressedChange?(false)
    }

    override func accessibilityActivate() -> Bool {
        onTap?()
        return true
    }

    override func gestureRecognizerShouldBegin(
        _ gestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        guard gestureRecognizer === pan else { return true }
        let velocity = pan.velocity(in: self)
        return velocity.y < -12
            && abs(velocity.y) > abs(velocity.x) * 1.15
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: self)
        let velocity = -gesture.velocity(in: self).y
        let pull = max(0, -translation.y)
        switch gesture.state {
        case .began:
            onPullBegan?()
        case .changed:
            onPullChanged?(pull, velocity)
        case .ended:
            onPullEnded?(pull, velocity, false)
        case .cancelled, .failed:
            onPullEnded?(pull, 0, true)
        default:
            break
        }
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended else { return }
        onTap?()
    }
}

/// Interactive in-chat attachment drawer. Unlike a modal sheet, its height
/// follows the drag continuously from the composer or the grabber, snaps
/// between the WhatsApp-style resting height and the expanded height, and
/// dismisses when pulled far enough down.
struct PlusDrawerOverlay: View {
    @ObservedObject var motion: PlusDrawerMotionModel
    let restingHeight: CGFloat
    let expandedHeight: CGFloat
    let bottomInset: CGFloat
    let items: [PlusItem]
    @ObservedObject var store: RecentPhotoStore
    let onTap: (PlusItem) -> Void
    let onLongPress: (PlusItem) -> Bool
    let onPickPhoto: (UIImage) -> Void
    let onOpenLibrary: () -> Void
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragStartHeight: CGFloat?
    @State private var dragLastDetent = 0
    @State private var feedback = PlusDrawerFeedback()

    private var visibleHeight: CGFloat {
        max(0, motion.height)
    }

    private var reveal: CGFloat {
        min(1, max(0, visibleHeight / max(1, restingHeight)))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black
                .opacity(0.18 * reveal)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { onDismiss() }

            drawerSurface
                .frame(height: visibleHeight, alignment: .top)
                .frame(maxWidth: .infinity, alignment: .bottom)
                .clipShape(TopRounded(radius: 30))
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(C.hairline.opacity(0.68))
                        .frame(height: 0.5)
                }
                .shadow(
                    color: Color.black.opacity(0.24 * reveal),
                    radius: 24,
                    y: -8
                )
                .offset(y: max(0, restingHeight - visibleHeight) * 0.04)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .ignoresSafeArea()
        .onChange(of: expandedHeight) { next in
            guard visibleHeight > 1 else { return }
            motion.height = min(max(motion.height, restingHeight), next)
        }
        .accessibilityAction(.escape) {
            onDismiss()
        }
    }

    private var drawerSurface: some View {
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
                    onTap: toggleDrawerDetent,
                    onAccessibilityStep: stepDrawerDetent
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
    }

    private var plusPanelHeight: CGFloat {
        NativePlusPanel.requiredHeight(for: items)
    }

    /// 功能区不是独立卡片，而是压在整张照片库上沿的一层柔焦过渡。
    /// 照片网格从下面一直延伸，并可在固定功能区背后滚动。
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

    private var drawerDragActions: NativePlusDrawerDragActions {
        NativePlusDrawerDragActions(
            canBegin: { verticalVelocity in
                guard visibleHeight > 1 else { return false }
                if visibleHeight >= expandedHeight - 2, verticalVelocity < 0 {
                    return false
                }
                return dragStartHeight == nil
            },
            onBegan: beginDrawerDrag,
            onChanged: updateDrawerDrag,
            onEnded: endDrawerDrag
        )
    }

    private func beginDrawerDrag() {
        guard visibleHeight > 1 else { return }
        dragStartHeight = visibleHeight
        dragLastDetent = visibleHeight
            > (restingHeight + expandedHeight) / 2 ? 1 : 0
        feedback.prepare()
    }

    private func updateDrawerDrag(
        translationY: CGFloat,
        velocityY: CGFloat
    ) {
        let start = dragStartHeight ?? visibleHeight
        let raw = start - translationY
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            motion.height = resistedDrawerHeight(raw)
        }
        let detent = motion.height
            > (restingHeight + expandedHeight) / 2 ? 1 : 0
        if detent != dragLastDetent {
            dragLastDetent = detent
            feedback.detentChanged()
        }
    }

    private func endDrawerDrag(
        translationY: CGFloat,
        velocityY: CGFloat,
        cancelled: Bool
    ) {
        defer { dragStartHeight = nil }
        let current = max(0, motion.height)
        let projected = current - velocityY * 0.17
        let resting = restingHeight
        let expanded = expandedHeight

        if !cancelled,
           (projected < resting * 0.44
                || current < resting * 0.60
                || (velocityY > 760 && current < expanded * 0.72)) {
            onDismiss()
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

        let distance = max(1, abs(target - current))
        let normalizedVelocity = min(
            4,
            max(-4, -velocityY / distance)
        )
        feedback.settle()
        withAnimation(
            reduceMotion
                ? nil
                : .interpolatingSpring(
                    mass: 2.8,
                    stiffness: 390,
                    damping: 34,
                    initialVelocity: normalizedVelocity
                )
        ) {
            motion.height = target
        }
    }

    private func resistedDrawerHeight(_ raw: CGFloat) -> CGFloat {
        let upper = expandedHeight
        guard raw > upper else { return raw }
        let overflow = raw - upper
        return upper + 26 * (1 - 1 / (overflow * 0.018 + 1))
    }

    private func toggleDrawerDetent() {
        let expanded = visibleHeight > (restingHeight + expandedHeight) / 2
        let target = expanded ? restingHeight : expandedHeight
        feedback.detentChanged()
        withAnimation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.38,
                    dampingFraction: 0.86,
                    blendDuration: 0.04
                )
        ) {
            motion.height = target
        }
    }

    private func stepDrawerDetent(_ delta: Int) {
        if delta < 0, visibleHeight <= restingHeight + 18 {
            onDismiss()
            return
        }
        let target = delta > 0 ? expandedHeight : restingHeight
        feedback.detentChanged()
        withAnimation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.38,
                    dampingFraction: 0.86,
                    blendDuration: 0.04
                )
        ) {
            motion.height = target
        }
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

final class NativePlusPanelView: UIView, UICollectionViewDataSource,
    UICollectionViewDelegate, UIGestureRecognizerDelegate {
    private let collectionView: UICollectionView
    private let dots = UIStackView()
    private lazy var drawerPan = UIPanGestureRecognizer(
        target: self,
        action: #selector(handleDrawerPan(_:))
    )
    private var items: [PlusItem] = []
    private var pages: [[PlusItem]] = []
    private var onTap: ((PlusItem) -> Void)?
    private var onLongPress: ((PlusItem) -> Bool)?
    private var dragActions: NativePlusDrawerDragActions?
    private var currentPage = 0
    private var lastLayoutWidth: CGFloat = 0
    private let pageFeedback = UISelectionFeedbackGenerator()

    override init(frame: CGRect) {
        collectionView = UICollectionView(
            frame: .zero,
            collectionViewLayout: NativePlusPagedGridLayout()
        )
        super.init(frame: frame)
        backgroundColor = .clear
        clipsToBounds = true

        collectionView.backgroundColor = .clear
        collectionView.isPagingEnabled = true
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.showsVerticalScrollIndicator = false
        collectionView.alwaysBounceVertical = false
        collectionView.alwaysBounceHorizontal = true
        collectionView.decelerationRate = .fast
        collectionView.isPrefetchingEnabled = false
        collectionView.contentInsetAdjustmentBehavior = .never
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(
            NativePlusCollectionCell.self,
            forCellWithReuseIdentifier: NativePlusCollectionCell.reuseIdentifier
        )
        addSubview(collectionView)

        dots.axis = .horizontal
        dots.alignment = .center
        dots.distribution = .fill
        dots.spacing = L.v(5, 1.6, 7)
        addSubview(dots)

        drawerPan.maximumNumberOfTouches = 1
        drawerPan.cancelsTouchesInView = true
        drawerPan.delegate = self
        addGestureRecognizer(drawerPan)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(items: [PlusItem],
                onTap: @escaping (PlusItem) -> Void,
                onLongPress: ((PlusItem) -> Bool)?,
                dragActions: NativePlusDrawerDragActions?) {
        self.onTap = onTap
        self.onLongPress = onLongPress
        self.dragActions = dragActions
        guard self.items != items else { return }
        self.items = items
        rebuildPages()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let dotsHeight = L.v(22, 6, 26)
        collectionView.frame = CGRect(
            x: 0,
            y: 0,
            width: bounds.width,
            height: max(0, bounds.height - dotsHeight)
        )
        if abs(lastLayoutWidth - bounds.width) > 0.5 {
            lastLayoutWidth = bounds.width
            collectionView.collectionViewLayout.invalidateLayout()
        }
        layoutDots(height: dotsHeight)
        if currentPage >= pages.count {
            currentPage = max(0, pages.count - 1)
        }
        if !collectionView.isDragging, !collectionView.isDecelerating {
            let target = CGPoint(
                x: CGFloat(currentPage) * bounds.width,
                y: 0
            )
            if abs(collectionView.contentOffset.x - target.x) > 0.5 {
                collectionView.contentOffset = target
            }
        }
    }

    private func rebuildPages() {
        pages = stride(from: 0, to: max(1, items.count), by: 8).map { start in
            Array(items[start..<min(start + 8, items.count)])
        }
        currentPage = min(currentPage, max(0, pages.count - 1))
        collectionView.isScrollEnabled = pages.count > 1
        collectionView.alwaysBounceHorizontal = pages.count > 1
        collectionView.reloadData()
        collectionView.collectionViewLayout.invalidateLayout()
        rebuildDots()
        setNeedsLayout()
    }

    func numberOfSections(in collectionView: UICollectionView) -> Int { 1 }

    func collectionView(_ collectionView: UICollectionView,
                        numberOfItemsInSection section: Int) -> Int {
        items.count
    }

    func collectionView(_ collectionView: UICollectionView,
                        cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: NativePlusCollectionCell.reuseIdentifier,
            for: indexPath
        ) as? NativePlusCollectionCell,
              items.indices.contains(indexPath.item) else {
            return UICollectionViewCell()
        }
        let item = items[indexPath.item]
        cell.configure(item: item) { [weak self] in
            self?.onTap?(item)
        } onLongPress: { [weak self] in
            guard let self else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            if self.onLongPress?(item) == true { return }
            self.onTap?(item)
        }
        return cell
    }

    private func rebuildDots() {
        dots.arrangedSubviews.forEach {
            dots.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        dots.isHidden = pages.count <= 1
        guard pages.count > 1 else { return }
        for index in pages.indices {
            let dot = NativePlusDotView()
            dot.backgroundColor = index == currentPage
                ? UIColor.label.withAlphaComponent(0.72)
                : UIColor.tertiaryLabel.withAlphaComponent(0.42)
            dot.tag = index
            dots.addArrangedSubview(dot)
        }
        updateDotSizes()
    }

    private func updateDotSizes() {
        let height = L.v(6, 1.8, 7)
        for (index, dot) in dots.arrangedSubviews.enumerated() {
            let width = index == currentPage ? L.v(14, 4, 16) : height
            (dot as? NativePlusDotView)?.dotSize = CGSize(width: width, height: height)
            dot.backgroundColor = index == currentPage
                ? UIColor.label.withAlphaComponent(0.72)
                : UIColor.tertiaryLabel.withAlphaComponent(0.42)
        }
        dots.setNeedsLayout()
        dots.invalidateIntrinsicContentSize()
    }

    private func layoutDots(height: CGFloat) {
        if dots.isHidden {
            dots.frame = CGRect(
                x: 0,
                y: bounds.height - L.v(10, 3, 12),
                width: bounds.width,
                height: 0
            )
            return
        }
        let height = L.v(6, 1.8, 7)
        let widths = pages.indices.map { index in
            index == currentPage ? L.v(14, 4, 16) : height
        }
        let width = widths.reduce(CGFloat(0), +)
            + CGFloat(max(0, widths.count - 1)) * dots.spacing
        dots.frame = CGRect(
            x: (bounds.width - width) / 2,
            y: bounds.height - height,
            width: width,
            height: height
        )
    }

    func scrollViewWillEndDragging(_ scrollView: UIScrollView,
                                   withVelocity velocity: CGPoint,
                                   targetContentOffset: UnsafeMutablePointer<CGPoint>) {
        guard bounds.width > 0, pages.count > 1 else { return }
        let delta = targetContentOffset.pointee.x / bounds.width - CGFloat(currentPage)
        var next = currentPage
        if delta > 0.12 || velocity.x > 80 {
            next += 1
        } else if delta < -0.12 || velocity.x < -80 {
            next -= 1
        }
        next = max(0, min(pages.count - 1, next))
        targetContentOffset.pointee.x = CGFloat(next) * bounds.width
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        settlePage()
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView,
                                  willDecelerate decelerate: Bool) {
        if !decelerate { settlePage() }
    }

    override func gestureRecognizerShouldBegin(
        _ gestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        guard gestureRecognizer === drawerPan else { return true }
        guard let dragActions else { return false }
        let velocity = drawerPan.velocity(in: self)
        guard abs(velocity.y) > 24,
              abs(velocity.y) > abs(velocity.x) * 1.12 else {
            return false
        }
        return dragActions.canBegin(velocity.y)
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer:
            UIGestureRecognizer
    ) -> Bool {
        gestureRecognizer === drawerPan
            && otherGestureRecognizer === collectionView.panGestureRecognizer
    }

    @objc private func handleDrawerPan(_ gesture: UIPanGestureRecognizer) {
        switch gesture.state {
        case .began:
            collectionView.isScrollEnabled = false
            dragActions?.onBegan()
        case .changed:
            dragActions?.onChanged(
                gesture.translation(in: self).y,
                gesture.velocity(in: self).y
            )
        case .ended:
            collectionView.isScrollEnabled = pages.count > 1
            dragActions?.onEnded(
                gesture.translation(in: self).y,
                gesture.velocity(in: self).y,
                false
            )
        case .cancelled, .failed:
            collectionView.isScrollEnabled = pages.count > 1
            dragActions?.onEnded(
                gesture.translation(in: self).y,
                0,
                true
            )
        default:
            break
        }
    }

    private func settlePage() {
        guard bounds.width > 0 else { return }
        let nextPage = max(0, min(pages.count - 1,
                                  Int(round(collectionView.contentOffset.x / bounds.width))))
        guard nextPage != currentPage else { return }
        currentPage = nextPage
        pageFeedback.prepare()
        pageFeedback.selectionChanged()
        updateDotSizes()
    }
}

private final class NativePlusCollectionCell: UICollectionViewCell {
    static let reuseIdentifier = "NativePlusCollectionCell"
    private var tile: NativePlusTileView?

    override func prepareForReuse() {
        super.prepareForReuse()
        tile?.removeFromSuperview()
        tile = nil
    }

    func configure(item: PlusItem,
                   onTap: @escaping () -> Void,
                   onLongPress: @escaping () -> Void) {
        tile?.removeFromSuperview()
        let tile = NativePlusTileView(item: item)
        tile.onTap = onTap
        tile.onLongPress = onLongPress
        tile.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(tile)
        NSLayoutConstraint.activate([
            tile.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            tile.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            tile.topAnchor.constraint(equalTo: contentView.topAnchor),
            tile.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
        self.tile = tile
    }
}

private final class NativePlusPagedGridLayout: UICollectionViewFlowLayout {
    private let itemsPerPage = 8
    private let columns = 4

    override init() {
        super.init()
        scrollDirection = .horizontal
        minimumLineSpacing = 0
        minimumInteritemSpacing = 0
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepare() {
        super.prepare()
        minimumLineSpacing = 0
        minimumInteritemSpacing = 0
        sectionInset = .zero
    }

    override func layoutAttributesForElements(in rect: CGRect)
        -> [UICollectionViewLayoutAttributes]? {
        guard let collectionView else { return [] }
        let count = collectionView.numberOfItems(inSection: 0)
        guard count > 0, collectionView.bounds.width > 0 else { return [] }
        let width = collectionView.bounds.width
        let firstPage = max(0, Int(floor(rect.minX / width)))
        let lastPage = max(
            firstPage,
            Int(floor(max(rect.minX, rect.maxX - 1) / width))
        )
        let first = min(count - 1, firstPage * itemsPerPage)
        let last = min(count, (lastPage + 1) * itemsPerPage)
        guard first < last else { return [] }
        return (first..<last)
            .compactMap {
                layoutAttributesForItem(at: IndexPath(item: $0, section: 0))
            }
            .filter { $0.frame.intersects(rect) }
    }

    override func layoutAttributesForItem(at indexPath: IndexPath)
        -> UICollectionViewLayoutAttributes? {
        guard let collectionView else { return nil }
        let attributes = UICollectionViewLayoutAttributes(forCellWith: indexPath)
        let width = max(1, collectionView.bounds.width)
        let count = max(1, collectionView.numberOfItems(inSection: 0))
        let gridPad = XDesign.Space.md
        let gridGap = XDesign.Space.sm
        let rowGap = XDesign.Space.sm
        let tileGap = XDesign.Space.xs
        let tileHeight = XDesign.Layout.plusTile
        let rowHeight = tileHeight + tileGap + 28
        let rows = max(
            1,
            Int(ceil(Double(min(count, itemsPerPage)) / Double(columns)))
        )
        let contentHeight = CGFloat(rows) * rowHeight
            + CGFloat(max(0, rows - 1)) * rowGap
        let topInset = max(
            gridPad,
            (collectionView.bounds.height - contentHeight) / 2
        )
        let usable = max(1, width - gridPad * 2 - gridGap * 3)
        let tileWidth = usable / 4
        let page = indexPath.item / itemsPerPage
        let local = indexPath.item % itemsPerPage
        let row = local / columns
        let column = local % columns
        attributes.frame = CGRect(
            x: CGFloat(page) * width + gridPad
                + CGFloat(column) * (tileWidth + gridGap),
            y: topInset + CGFloat(row) * (rowHeight + rowGap),
            width: tileWidth,
            height: rowHeight
        )
        return attributes
    }

    override var collectionViewContentSize: CGSize {
        guard let collectionView else { return .zero }
        let pageCount = max(
            1,
            Int(ceil(Double(collectionView.numberOfItems(inSection: 0))
                / Double(itemsPerPage)))
        )
        return CGSize(
            width: collectionView.bounds.width * CGFloat(pageCount),
            height: collectionView.bounds.height
        )
    }
}

private final class NativePlusDotView: UIView {
    var dotSize = CGSize(width: 6, height: 6) {
        didSet {
            invalidateIntrinsicContentSize()
            setNeedsLayout()
        }
    }

    override var intrinsicContentSize: CGSize { dotSize }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }
}

private final class NativePlusTileView: UIControl {
    var onTap: (() -> Void)?
    var onLongPress: (() -> Void)?
    private let item: PlusItem
    private let icon = UIImageView()
    private let label = UILabel()
    private let selectionFeedback = UISelectionFeedbackGenerator()

    init(item: PlusItem) {
        self.item = item
        super.init(frame: .zero)
        backgroundColor = .clear

        icon.contentMode = .scaleAspectFit
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(
            pointSize: L.v(26, 8, 29),
            weight: .semibold
        )
        icon.image = UIImage(systemName: NativePlusTileView.symbol(for: item.action))
        icon.isUserInteractionEnabled = false
        addSubview(icon)

        label.text = chatEntryLabel(item.label, action: item.action)
        label.font = .systemFont(ofSize: L.v(12.5, 3.8, 14), weight: .medium)
        label.textColor = UIColor.label.withAlphaComponent(0.84)
        label.textAlignment = .center
        label.lineBreakMode = .byTruncatingTail
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.78
        label.isUserInteractionEnabled = false
        addSubview(label)

        applySymbolTint()
        alpha = item.enabled == false ? 0.45 : 1
        isAccessibilityElement = true
        accessibilityLabel = label.text
        accessibilityTraits = item.enabled == false ? [.button, .notEnabled] : .button
        addTarget(self, action: #selector(triggerTap), for: .touchUpInside)
        addGestureRecognizer(UILongPressGestureRecognizer(
            target: self,
            action: #selector(handleLongPress(_:))
        ))
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let iconSide = min(
            46,
            max(38, bounds.width - 20)
        )
        icon.frame = CGRect(
            x: (bounds.width - iconSide) / 2,
            y: 1,
            width: iconSide,
            height: iconSide
        )
        label.frame = CGRect(
            x: 2,
            y: icon.frame.maxY + 4,
            width: bounds.width - 4,
            height: 17
        )
    }

    override var isHighlighted: Bool {
        didSet {
            UIViewPropertyAnimator.runningPropertyAnimator(
                withDuration: isHighlighted
                    ? XDesign.Motion.press
                    : 0.16,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction]
            ) {
                self.transform = self.isHighlighted
                    ? CGAffineTransform(scaleX: 0.93, y: 0.93)
                    : .identity
                self.alpha = self.isHighlighted ? 0.72 : 1
            }
        }
    }

    @objc private func triggerTap() {
        guard item.enabled != false else { return }
        selectionFeedback.prepare()
        selectionFeedback.selectionChanged()
        onTap?()
    }

    @objc private func handleLongPress(_ recognizer: UILongPressGestureRecognizer) {
        guard item.enabled != false else { return }
        switch recognizer.state {
        case .began:
            isHighlighted = true
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            if let onLongPress {
                onLongPress()
            } else {
                onTap?()
            }
        case .ended, .cancelled, .failed:
            isHighlighted = false
        default:
            break
        }
    }

    private static func symbol(for action: String?) -> String {
        switch (action ?? "").lowercased() {
        case "photo": return "photo.fill"
        case "camera": return "camera.fill"
        case "video", "videocall": return "video.fill"
        case "voice", "voicecall": return "phone.fill"
        case "location": return "location.fill"
        case "liveshare": return "location.circle.fill"
        case "file": return "doc.fill"
        case "card", "contact": return "person.crop.circle.fill"
        case "redpacket": return "envelope.fill"
        case "transfer": return "arrow.left.arrow.right"
        case "gift": return "gift.fill"
        case "starlight": return "sparkles"
        case "music": return "music.note"
        case "screenshare", "screen": return "rectangle.on.rectangle"
        case "favorite", "star": return "star.fill"
        case "coupon": return "ticket.fill"
        case "vote": return "chart.bar.fill"
        case "chain", "link": return "link"
        case "feedback": return "bubble.left.and.bubble.right.fill"
        default: return "plus.circle.fill"
        }
    }

    private static func tint(for action: String?) -> UIColor {
        switch (action ?? "").lowercased() {
        case "photo", "chain", "link":
            return UIColor(red: 0.14, green: 0.52, blue: 0.91, alpha: 1)
        case "camera":
            return UIColor(red: 0.93, green: 0.25, blue: 0.48, alpha: 1)
        case "location", "liveshare", "voice", "voicecall":
            return UIColor(red: 0.13, green: 0.79, blue: 0.63, alpha: 1)
        case "card", "contact":
            return UIColor(red: 0.11, green: 0.63, blue: 0.86, alpha: 1)
        case "file", "screenshare", "screen":
            return UIColor(red: 0.51, green: 0.42, blue: 0.97, alpha: 1)
        case "vote", "favorite", "star", "starlight":
            return UIColor(red: 0.97, green: 0.77, blue: 0.32, alpha: 1)
        case "video", "videocall", "transfer", "coupon":
            return UIColor(red: 0.98, green: 0.48, blue: 0.22, alpha: 1)
        case "redpacket", "gift":
            return UIColor(red: 0.94, green: 0.28, blue: 0.40, alpha: 1)
        case "music":
            return UIColor(red: 0.91, green: 0.30, blue: 0.55, alpha: 1)
        case "feedback":
            return UIColor(red: 0.43, green: 0.55, blue: 1.0, alpha: 1)
        default:
            return UIColor(red: 0.14, green: 0.52, blue: 0.91, alpha: 1)
        }
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard traitCollection.userInterfaceStyle
            != previousTraitCollection?.userInterfaceStyle else {
            return
        }
        applySymbolTint()
    }

    private func applySymbolTint() {
        icon.tintColor = NativePlusTileView.tint(for: item.action)
    }
}
