import SwiftUI
import UIKit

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
        let tileHeight = XDesign.Layout.plusTile
        let tileGap = XDesign.Space.xs
        let gridPad = XDesign.Space.md
        let rowHeight = tileHeight + tileGap + 28
        return gridPad * 2 + rowHeight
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
        collectionView.isPagingEnabled = false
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

        dots.isHidden = true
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
        collectionView.frame = CGRect(
            x: 0,
            y: 0,
            width: bounds.width,
            height: bounds.height
        )
        if abs(lastLayoutWidth - bounds.width) > 0.5 {
            lastLayoutWidth = bounds.width
            collectionView.collectionViewLayout.invalidateLayout()
        }
        dots.isHidden = true
        if currentPage >= pages.count {
            currentPage = max(0, pages.count - 1)
        }
        if collectionView.isPagingEnabled,
           !collectionView.isDragging,
           !collectionView.isDecelerating {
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
        pages = items.isEmpty ? [] : [items]
        currentPage = min(currentPage, max(0, pages.count - 1))
        collectionView.isScrollEnabled = items.count > 4
        collectionView.alwaysBounceHorizontal = items.count > 4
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
        dots.isHidden = true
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
            collectionView.isScrollEnabled = items.count > 4
            dragActions?.onEnded(
                gesture.translation(in: self).y,
                gesture.velocity(in: self).y,
                false
            )
        case .cancelled, .failed:
            collectionView.isScrollEnabled = items.count > 4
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
        return (0..<count)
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
        let gridPad = XDesign.Space.md
        let gridGap = XDesign.Space.sm
        let tileGap = XDesign.Space.xs
        let tileHeight = XDesign.Layout.plusTile
        let rowHeight = tileHeight + tileGap + 28
        let topInset = max(
            0,
            (collectionView.bounds.height - rowHeight) / 2
        )
        let usable = max(1, width - gridPad * 2 - gridGap * 3)
        let tileWidth = usable / 4
        attributes.frame = CGRect(
            x: gridPad + CGFloat(indexPath.item) * (tileWidth + gridGap),
            y: topInset,
            width: tileWidth,
            height: rowHeight
        )
        return attributes
    }

    override var collectionViewContentSize: CGSize {
        guard let collectionView else { return .zero }
        let width = max(1, collectionView.bounds.width)
        let count = max(0, collectionView.numberOfItems(inSection: 0))
        let gridPad = XDesign.Space.md
        let gridGap = XDesign.Space.sm
        let usable = max(1, width - gridPad * 2 - gridGap * 3)
        let tileWidth = usable / 4
        let contentWidth = gridPad * 2
            + CGFloat(count) * tileWidth
            + CGFloat(max(0, count - 1)) * gridGap
        return CGSize(
            width: max(width, contentWidth),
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
    private let iconTile = UIView()
    private let icon = UIImageView()
    private let label = UILabel()
    private let selectionFeedback = UISelectionFeedbackGenerator()

    init(item: PlusItem) {
        self.item = item
        super.init(frame: .zero)
        backgroundColor = .clear

        iconTile.isUserInteractionEnabled = false
        iconTile.layer.cornerRadius = 14
        iconTile.layer.cornerCurve = .continuous
        iconTile.layer.borderWidth = 0.5
        iconTile.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
        addSubview(iconTile)

        icon.contentMode = .scaleAspectFit
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(
            pointSize: L.v(22, 7, 24),
            weight: .semibold
        )
        icon.image = UIImage(systemName: NativePlusTileView.symbol(for: item.action))
        icon.isUserInteractionEnabled = false
        iconTile.addSubview(icon)

        label.text = chatEntryLabel(item.label, action: item.action)
        label.font = .systemFont(ofSize: L.v(11.5, 3.5, 13), weight: .medium)
        label.textColor = UIColor.label.withAlphaComponent(0.78)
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
            50,
            max(42, bounds.width - 18)
        )
        iconTile.frame = CGRect(
            x: (bounds.width - iconSide) / 2,
            y: 0,
            width: iconSide,
            height: iconSide
        )
        let glyphSide = iconSide * 0.48
        icon.frame = CGRect(
            x: (iconSide - glyphSide) / 2,
            y: (iconSide - glyphSide) / 2,
            width: glyphSide,
            height: glyphSide
        )
        label.frame = CGRect(
            x: 2,
            y: iconTile.frame.maxY + 4,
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
        case "handwriting": return "scribble.variable"
        case "doodle": return "paintbrush.pointed.fill"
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
        case "handwriting", "doodle":
            return UIColor(red: 0.18, green: 0.36, blue: 0.92, alpha: 1)
        case "location", "liveshare", "voice", "voicecall":
            return UIColor(red: 0.13, green: 0.79, blue: 0.63, alpha: 1)
        case "card", "contact":
            return UIColor(red: 0.11, green: 0.63, blue: 0.86, alpha: 1)
        case "file", "screenshare", "screen":
            return UIColor(red: 0.51, green: 0.42, blue: 0.97, alpha: 1)
        case "vote", "favorite", "star", "starlight":
            return UIColor(red: 0.86, green: 0.58, blue: 0.16, alpha: 1)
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
        iconTile.backgroundColor = NativePlusTileView.tint(for: item.action)
        icon.tintColor = .white
    }
}
