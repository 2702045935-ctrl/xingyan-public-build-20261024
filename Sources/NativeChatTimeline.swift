import SwiftUI
import UIKit

private enum NativeChatEdgeBlurSide {
    case top
    case bottom
}

private final class NativeChatEdgeBlurView: UIView {
    private let blurView = UIVisualEffectView(
        effect: UIBlurEffect(style: .systemUltraThinMaterial)
    )
    private let gradientMask = CAGradientLayer()
    private let side: NativeChatEdgeBlurSide
    private var appliedDark: Bool?

    init(side: NativeChatEdgeBlurSide) {
        self.side = side
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isOpaque = false
        backgroundColor = .clear
        blurView.isUserInteractionEnabled = false
        blurView.isOpaque = false
        blurView.backgroundColor = .clear
        blurView.contentView.isOpaque = false
        blurView.contentView.backgroundColor = .clear
        addSubview(blurView)
        gradientMask.type = .axial
        gradientMask.startPoint = CGPoint(x: 0.5, y: 0)
        gradientMask.endPoint = CGPoint(x: 0.5, y: 1)
        layer.mask = gradientMask
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(dark: Bool) {
        guard appliedDark != dark else { return }
        appliedDark = dark
        overrideUserInterfaceStyle = dark ? .dark : .light
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        blurView.frame = bounds
        gradientMask.frame = bounds
        let clear = UIColor.white.withAlphaComponent(0).cgColor
        let soft = UIColor.white.withAlphaComponent(0.24).cgColor
        let midStrong = UIColor.white.withAlphaComponent(0.72).cgColor
        let strong = UIColor.white.withAlphaComponent(0.94).cgColor
        // WeChat-style native edge mask: solid enough over the navigation
        // controls to keep text quiet underneath, then one continuous feather
        // back to the untouched readability surface. No opaque page strip.
        gradientMask.colors = side == .top
            ? [strong, midStrong, soft, clear]
            : [clear, soft, midStrong, strong]
        gradientMask.locations = [0, 0.34, 0.74, 1]
        CATransaction.commit()
    }
}

/// The collection controller's root view is the scroll view itself. Host it in
/// a plain container so edge masks stay fixed in viewport coordinates instead
/// of becoming scrolling content subviews of the collection view.
final class NativeChatTimelineHostController: UIViewController {
    let collectionController: UICollectionViewController

    init(layout: UICollectionViewLayout) {
        collectionController = UICollectionViewController(
            collectionViewLayout: layout
        )
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        addChild(collectionController)
        let collectionView = collectionController.view!
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collectionView)
        NSLayoutConstraint.activate([
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        collectionController.didMove(toParent: self)
    }
}

final class NativeChatTimelineController {
    fileprivate var scrollToIDHandler: ((String,
                                        UICollectionView.ScrollPosition,
                                        Bool) -> Bool)?
    fileprivate var scrollToBottomHandler: ((Bool) -> Bool)?
    fileprivate var outgoingTailHandler: ((String) -> Void)?
    fileprivate var olderFinishedHandler: ((Int) -> Void)?
    fileprivate var newerFinishedHandler: ((Int) -> Void)?
    fileprivate var invalidateSizeHandler: ((String) -> Void)?
    fileprivate var selectionHandler: ((String, Bool) -> Void)?
    fileprivate var selectionModeHandler: ((Bool) -> Void)?
    fileprivate var reactionHandler: ((String, String) -> Void)?
    fileprivate var frameInWindowHandler: ((String) -> CGRect?)?
    fileprivate var avatarFrameInWindowHandler: ((String) -> CGRect?)?
    fileprivate var bubbleFrameInWindowHandler: ((String) -> CGRect?)?
    fileprivate var bubbleSendEffectVisibilityHandler: ((String, Bool) -> Void)?

    @discardableResult
    func scrollToID(_ id: String,
                    at position: UICollectionView.ScrollPosition = .centeredVertically,
                    animated: Bool = true) -> Bool {
        scrollToIDHandler?(id, position, animated) ?? false
    }

    @discardableResult
    func scrollToBottom(animated: Bool = false) -> Bool {
        scrollToBottomHandler?(animated) ?? false
    }

    func prepareForOutgoingTailAppend(following id: String) {
        outgoingTailHandler?(id)
    }

    func finishOlderPageRequest(consumed: Int = 0) {
        olderFinishedHandler?(consumed)
    }

    func finishNewerPageRequest(consumed: Int = 0) {
        newerFinishedHandler?(consumed)
    }

    func invalidateSize(for id: String) {
        invalidateSizeHandler?(id)
    }

    func updateSelection(id: String, selected: Bool) {
        selectionHandler?(id, selected)
    }

    func setSelectionMode(_ enabled: Bool) {
        selectionModeHandler?(enabled)
    }

    func updateReaction(id: String, reaction: String) {
        reactionHandler?(id, reaction)
    }

    func frameInWindow(for id: String) -> CGRect? {
        frameInWindowHandler?(id)
    }

    func avatarFrameInWindow(for id: String) -> CGRect? {
        avatarFrameInWindowHandler?(id)
    }

    func bubbleFrameInWindow(for id: String) -> CGRect? {
        bubbleFrameInWindowHandler?(id)
    }

    func setBubbleSendEffectVisibility(for id: String, visible: Bool) {
        bubbleSendEffectVisibilityHandler?(id, visible)
    }

    fileprivate func bind(
        scrollToID: @escaping (String, UICollectionView.ScrollPosition,
                               Bool) -> Bool,
        scrollToBottom: @escaping (Bool) -> Bool,
        outgoingTail: @escaping (String) -> Void,
        olderFinished: @escaping (Int) -> Void,
        newerFinished: @escaping (Int) -> Void,
        invalidateSize: @escaping (String) -> Void,
        updateSelection: @escaping (String, Bool) -> Void,
        selectionMode: @escaping (Bool) -> Void,
        updateReaction: @escaping (String, String) -> Void,
        frameInWindow: @escaping (String) -> CGRect?,
        avatarFrameInWindow: @escaping (String) -> CGRect?,
        bubbleFrameInWindow: @escaping (String) -> CGRect?,
        bubbleSendEffectVisibility: @escaping (String, Bool) -> Void
    ) {
        scrollToIDHandler = scrollToID
        scrollToBottomHandler = scrollToBottom
        outgoingTailHandler = outgoingTail
        olderFinishedHandler = olderFinished
        newerFinishedHandler = newerFinished
        invalidateSizeHandler = invalidateSize
        selectionHandler = updateSelection
        selectionModeHandler = selectionMode
        reactionHandler = updateReaction
        frameInWindowHandler = frameInWindow
        avatarFrameInWindowHandler = avatarFrameInWindow
        bubbleFrameInWindowHandler = bubbleFrameInWindow
        bubbleSendEffectVisibilityHandler = bubbleSendEffectVisibility
    }
}

struct NativeChatTimeline<Item: Identifiable & Equatable>:
    UIViewControllerRepresentable where Item.ID: Hashable {
    let items: [Item]
    let controller: NativeChatTimelineController?
    let dark: Bool?
    let reservedTopInset: CGFloat
    let reservedBottomInset: CGFloat
    let onScrollViewReady: ((UIScrollView) -> Void)?
    let onScrollStateChange: ((Bool) -> Void)?
    let onScrollOffset: ((CGFloat) -> Void)?
    let onVisibleRange: ((Item.ID, Item.ID) -> Void)?
    let onApproachingStart: (() -> Void)?
    let onApproachingEnd: (() -> Void)?
    let onSizeChange: (() -> Void)?
    let hasNewer: Bool
    let initiallyPinnedToBottom: Bool
    let desiredPageSize: Int
    let prefetchRows: Int
    let signature: (Item) -> String
    let prependDetector: (([Item], [Item]) -> Bool)?
    let nativeCellRegistration: ((UICollectionView) -> Void)?
    let nativeCell: (UICollectionView, IndexPath, Item) -> UICollectionViewCell?
    let nativeSize: (Item, CGFloat) -> CGSize?
    let dragInteractionEnabled: Bool
    let dragSelectionItemIDs: ((Item.ID) -> [String])?
    let onDragStateChange: ((Bool) -> Void)?

    init(items: [Item],
         controller: NativeChatTimelineController? = nil,
         dark: Bool? = nil,
         reservedTopInset: CGFloat = 0,
         reservedBottomInset: CGFloat = 0,
         onScrollViewReady: ((UIScrollView) -> Void)? = nil,
         onScrollStateChange: ((Bool) -> Void)? = nil,
         onScrollOffset: ((CGFloat) -> Void)? = nil,
         onVisibleRange: ((Item.ID, Item.ID) -> Void)? = nil,
         onApproachingStart: (() -> Void)? = nil,
         onApproachingEnd: (() -> Void)? = nil,
         onSizeChange: (() -> Void)? = nil,
         hasNewer: Bool = false,
         initiallyPinnedToBottom: Bool = false,
         desiredPageSize: Int = 120,
         prefetchRows: Int = 40,
         signature: @escaping (Item) -> String,
         prependDetector: (([Item], [Item]) -> Bool)? = nil,
         nativeCellRegistration: ((UICollectionView) -> Void)? = nil,
         nativeCell: @escaping (UICollectionView, IndexPath, Item) -> UICollectionViewCell?,
         nativeSize: @escaping (Item, CGFloat) -> CGSize?,
         dragInteractionEnabled: Bool = false,
         dragSelectionItemIDs: ((Item.ID) -> [String])? = nil,
         onDragStateChange: ((Bool) -> Void)? = nil) {
        self.items = items
        self.controller = controller
        self.dark = dark
        self.reservedTopInset = reservedTopInset
        self.reservedBottomInset = reservedBottomInset
        self.onScrollViewReady = onScrollViewReady
        self.onScrollStateChange = onScrollStateChange
        self.onScrollOffset = onScrollOffset
        self.onVisibleRange = onVisibleRange
        self.onApproachingStart = onApproachingStart
        self.onApproachingEnd = onApproachingEnd
        self.onSizeChange = onSizeChange
        self.hasNewer = hasNewer
        self.initiallyPinnedToBottom = initiallyPinnedToBottom
        self.desiredPageSize = max(1, desiredPageSize)
        self.prefetchRows = max(1, prefetchRows)
        self.signature = signature
        self.prependDetector = prependDetector
        self.nativeCellRegistration = nativeCellRegistration
        self.nativeCell = nativeCell
        self.nativeSize = nativeSize
        self.dragInteractionEnabled = dragInteractionEnabled
        self.dragSelectionItemIDs = dragSelectionItemIDs
        self.onDragStateChange = onDragStateChange
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> NativeChatTimelineHostController {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 0
        layout.minimumInteritemSpacing = 0
        layout.estimatedItemSize = .zero

        let host = NativeChatTimelineHostController(layout: layout)
        let controller = host.collectionController
        controller.view.backgroundColor = .clear
        let collection = controller.collectionView!
        let style = dark.map { $0 ? UIUserInterfaceStyle.dark : .light }
        controller.overrideUserInterfaceStyle = style ?? .unspecified
        collection.overrideUserInterfaceStyle = style ?? .unspecified
        collection.backgroundColor = .clear
        collection.alwaysBounceVertical = false
        collection.alwaysBounceHorizontal = false
        collection.isDirectionalLockEnabled = true
        collection.showsVerticalScrollIndicator = false
        collection.indicatorStyle = dark == true ? .white : .black
        collection.contentInsetAdjustmentBehavior = .never
        collection.contentInset.top = reservedTopInset
        collection.verticalScrollIndicatorInsets.top = reservedTopInset
        collection.keyboardDismissMode = .interactive
        collection.delaysContentTouches = false
        collection.canCancelContentTouches = true
        collection.allowsSelection = false
        collection.scrollsToTop = true
        collection.isPrefetchingEnabled = true
        collection.alpha = initiallyPinnedToBottom ? 0 : 1
        configureChatEdgeEffects(collection)
        collection.delegate = context.coordinator
        collection.prefetchDataSource = context.coordinator
        if dragInteractionEnabled && dragSelectionItemIDs != nil {
            collection.dragDelegate = context.coordinator
            collection.dragInteractionEnabled = true
        } else {
            collection.dragDelegate = nil
            collection.dragInteractionEnabled = false
        }
        nativeCellRegistration?(collection)

        let dataSource = UICollectionViewDiffableDataSource<Int, Item.ID>(
            collectionView: collection
        ) { collectionView, indexPath, id in
            guard let item = context.coordinator.lookup[id] else {
                return NativeChatTimelineEmptyCell(frame: .zero)
            }
            return context.coordinator.parent.nativeCell(
                collectionView, indexPath, item
            ) ?? NativeChatTimelineEmptyCell(frame: .zero)
        }
        context.coordinator.dataSource = dataSource
        context.coordinator.collection = collection
        context.coordinator.attachController()
        context.coordinator.attachScroll(collection)
        context.coordinator.attachEdgeBlur(
            host: host.view,
            scroll: collection,
            dark: dark == true
        )
        context.coordinator.attachScrollIndicator(
            to: collection,
            dark: dark == true
        )
        context.coordinator.apply(items, animated: false)
        return host
    }

    private func configureChatEdgeEffects(_ collection: UICollectionView) {
        guard #available(iOS 26.0, *) else { return }
        // Chat chrome already floats in its own glass capsules. Keep the
        // wallpaper and message pixels continuous instead of adding an
        // opaque system edge layer across the full width.
        collection.topEdgeEffect.style = .soft
        collection.bottomEdgeEffect.style = .soft
        collection.topEdgeEffect.isHidden = true
        collection.bottomEdgeEffect.isHidden = true
    }

    func updateUIViewController(_ controller: NativeChatTimelineHostController,
                                context: Context) {
        context.coordinator.parent = self
        if let dark {
            let style: UIUserInterfaceStyle = dark ? .dark : .light
            controller.overrideUserInterfaceStyle = style
            controller.collectionController.collectionView?.overrideUserInterfaceStyle = style
        }
        if let collection = controller.collectionController.collectionView {
            collection.indicatorStyle = dark == true ? .white : .black
            collection.showsVerticalScrollIndicator = false
            collection.contentInset.top = reservedTopInset
            collection.verticalScrollIndicatorInsets.top = reservedTopInset
            if dragInteractionEnabled && dragSelectionItemIDs != nil {
                collection.dragDelegate = context.coordinator
                collection.dragInteractionEnabled = true
            } else {
                collection.dragDelegate = nil
                collection.dragInteractionEnabled = false
            }
            configureChatEdgeEffects(collection)
            context.coordinator.attachScroll(collection)
            context.coordinator.attachEdgeBlur(
                host: controller.view,
                scroll: collection,
                dark: dark == true
            )
            context.coordinator.attachScrollIndicator(
                to: collection,
                dark: dark == true
            )
        }
        context.coordinator.attachController()
        context.coordinator.apply(items, animated: false)
    }

    final class Coordinator: NSObject, UICollectionViewDelegateFlowLayout,
                             UICollectionViewDataSourcePrefetching,
                             UICollectionViewDragDelegate {
        var parent: NativeChatTimeline
        var lookup: [Item.ID: Item] = [:]
        var order: [Item.ID] = []
        var signatures: [Item.ID: String] = [:]
        let rowSizes = NativeChatRowSizeStore<Item.ID>()
        var dataSource: UICollectionViewDiffableDataSource<Int, Item.ID>?
        weak var collection: UICollectionView?

        private var pending: [Item]?
        private var pendingTailID: String?
        private var applyGeneration = 0
        private var width: CGFloat = 0
        private var sizeObservation: NSKeyValueObservation?
        private var contentSizeObservation: NSObjectProtocol?
        private var sizeChangeScheduled = false
        private var waitsForInitialBottom = false
        private var followsInitialTail = false
        private var lastScrollState: Bool?
        private var lastVisibleFirstID: Item.ID?
        private var lastVisibleLastID: Item.ID?
        private var olderInFlight = false
        private var newerInFlight = false
        private var olderAwaitingApply = false
        private var olderRunwayPending = false
        private var newerAwaitingApply = false
        private var newerRunwayPending = false
        private let topEdgeBlur = NativeChatEdgeBlurView(side: .top)
        private let bottomEdgeBlur = NativeChatEdgeBlurView(side: .bottom)
        private var topEdgeBlurHeight: NSLayoutConstraint?
        private var bottomEdgeBlurHeight: NSLayoutConstraint?
        private var topEdgeBlurShown = false
        private var bottomEdgeBlurShown = false
        private var edgeScrollDirection = 0
        private var lastEdgeScrollOffset: CGFloat?
        private var scrollIndicator: NativeChatScrollIndicatorView?
        private var chatScrollMotionActive = false

        init(parent: NativeChatTimeline) {
            self.parent = parent
            self.waitsForInitialBottom = parent.initiallyPinnedToBottom
            self.followsInitialTail = parent.initiallyPinnedToBottom
            super.init()
            contentSizeObservation = NotificationCenter.default.addObserver(
                forName: UIContentSizeCategory.didChangeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                guard let self, let collection = self.collection else { return }
                self.rowSizes.removeAll()
                collection.collectionViewLayout.invalidateLayout()
            }
        }

        deinit {
            sizeObservation?.invalidate()
            if let contentSizeObservation {
                NotificationCenter.default.removeObserver(contentSizeObservation)
            }
        }

        func attachController() {
            parent.controller?.bind(
                scrollToID: { [weak self] id, position, animated in
                    self?.scrollToID(id, position: position,
                                     animated: animated) ?? false
                },
                scrollToBottom: { [weak self] animated in
                    self?.scrollToBottom(animated: animated) ?? false
                },
                outgoingTail: { [weak self] id in
                    self?.prepareOutgoingTail(id)
                },
                olderFinished: { [weak self] count in
                    self?.finishOlderPage(consumed: count)
                },
                newerFinished: { [weak self] count in
                    self?.finishNewerPage(consumed: count)
                },
                invalidateSize: { [weak self] id in
                    self?.invalidateSize(for: id)
                },
                updateSelection: { [weak self] id, selected in
                    self?.reflectSelection(id: id, selected: selected)
                },
                selectionMode: { [weak self] enabled in
                    self?.reflectSelectionMode(enabled)
                },
                updateReaction: { [weak self] id, reaction in
                    self?.reflectReaction(id: id, reaction: reaction)
                },
                frameInWindow: { [weak self] id in
                    self?.frameInWindow(for: id)
                },
                avatarFrameInWindow: { [weak self] id in
                    self?.avatarFrameInWindow(for: id)
                },
                bubbleFrameInWindow: { [weak self] id in
                    self?.bubbleFrameInWindow(for: id)
                },
                bubbleSendEffectVisibility: { [weak self] id, visible in
                    self?.setBubbleSendEffectVisibility(
                        for: id,
                        visible: visible
                    )
                }
            )
        }

        func attachScroll(_ scroll: UIScrollView) {
            parent.onScrollViewReady?(scroll)
            if sizeObservation == nil {
                sizeObservation = scroll.observe(
                    \.contentSize,
                    options: [.new]
                ) { [weak self] _, _ in
                    guard let self, !self.sizeChangeScheduled else { return }
                    self.sizeChangeScheduled = true
                    DispatchQueue.main.async { [weak self] in
                        guard let self, let collection = self.collection else {
                            return
                        }
                        self.sizeChangeScheduled = false
                        if self.waitsForInitialBottom {
                            self.completeInitialBottom(collection)
                        }
                        self.updateBouncePolicy(collection)
                        self.parent.onSizeChange?()
                    }
                }
            }
            publishScrollState(
                scroll.isDragging || scroll.isDecelerating || scroll.isTracking
            )
        }

        func attachScrollIndicator(to scroll: UIScrollView, dark: Bool) {
            let indicator = scrollIndicator ?? NativeChatScrollIndicatorView()
            if indicator.superview !== scroll {
                indicator.removeFromSuperview()
                scroll.addSubview(indicator)
            }
            indicator.setDark(dark)
            scrollIndicator = indicator
        }

        private func updateScrollIndicator(in scrollView: UIScrollView,
                                           reveal: Bool) {
            guard let indicator = scrollIndicator else { return }
            let insets = scrollView.adjustedContentInset
            let visibleHeight = scrollView.bounds.height
                - insets.top
                - insets.bottom
            let minimumY = -insets.top
            let maximumY = max(
                minimumY,
                scrollView.contentSize.height
                    - scrollView.bounds.height
                    + insets.bottom
            )
            let scrollable = maximumY - minimumY
            guard visibleHeight > 1, scrollable > 0.5 else {
                indicator.hideImmediately()
                return
            }
            let width: CGFloat = 3.4
            let trackInset: CGFloat = 8
            let trackHeight = max(1, visibleHeight - trackInset * 2)
            let thumbHeight = max(
                34,
                min(
                    trackHeight,
                    trackHeight * visibleHeight
                        / max(visibleHeight, scrollView.contentSize.height)
                )
            )
            let progress = min(
                1,
                max(0, (scrollView.contentOffset.y - minimumY) / scrollable)
            )
            let x = scrollView.contentOffset.x
                + scrollView.bounds.width
                - max(insets.right, scrollView.safeAreaInsets.right)
                - 5
                - width
            let y = scrollView.contentOffset.y
                + insets.top
                + trackInset
                + progress * (trackHeight - thumbHeight)
            indicator.frame = CGRect(
                x: x,
                y: y,
                width: width,
                height: thumbHeight
            )
            if reveal {
                indicator.reveal()
            }
        }

        func attachEdgeBlur(host: UIView,
                            scroll: UIScrollView,
                            dark: Bool) {
            // Chat content must meet the top and bottom chrome with no mask,
            // tint or full-width blur layer.
            topEdgeBlur.isHidden = true
            bottomEdgeBlur.isHidden = true
            topEdgeBlur.alpha = 0
            bottomEdgeBlur.alpha = 0
        }

        private func edgeBlurHeight(_ reservedInset: CGFloat,
                                    feather: CGFloat) -> CGFloat {
            min(136, max(48, reservedInset + feather))
        }

        private func updateEdgeBlurVisibility(_ scroll: UIScrollView,
                                              active: Bool? = nil) {
            topEdgeBlur.isHidden = true
            bottomEdgeBlur.isHidden = true
            topEdgeBlur.alpha = 0
            bottomEdgeBlur.alpha = 0
        }

        private func applyEdgeBlur(
            _ view: UIView,
            target: CGFloat,
            shown: inout Bool
        ) {
            if target <= 0.001 {
                let needsFade = shown || view.alpha > 0.001
                shown = false
                guard needsFade else { return }
                UIView.animate(
                    withDuration: 0.18,
                    delay: 0,
                    options: [.beginFromCurrentState,
                              .allowUserInteraction]
                ) {
                    view.alpha = 0
                }
                return
            }
            if !shown {
                shown = true
                UIView.animate(
                    withDuration: 0.12,
                    delay: 0,
                    options: [.beginFromCurrentState,
                              .allowUserInteraction]
                ) {
                    view.alpha = target
                }
            } else {
                view.alpha = target
            }
        }

        func scrollToID(_ id: String,
                        position: UICollectionView.ScrollPosition,
                        animated: Bool) -> Bool {
            guard let collection else { return false }
            flush()
            collection.layoutIfNeeded()
            guard let index = order.firstIndex(where: {
                String(describing: $0) == id
            }) else { return false }
            followsInitialTail = false
            collection.scrollToItem(
                at: IndexPath(item: index, section: 0),
                at: position,
                animated: animated
            )
            return true
        }

        func frameInWindow(for externalID: String) -> CGRect? {
            guard let collection else { return nil }
            flush()
            collection.layoutIfNeeded()
            guard let index = order.firstIndex(where: {
                String(describing: $0) == externalID
            }) else { return nil }
            let indexPath = IndexPath(item: index, section: 0)
            guard let attributes = collection.collectionViewLayout
                .layoutAttributesForItem(at: indexPath) else { return nil }
            return collection.convert(attributes.frame, to: nil)
        }

        func avatarFrameInWindow(for externalID: String) -> CGRect? {
            guard let collection else { return nil }
            flush()
            collection.layoutIfNeeded()
            guard let index = order.firstIndex(where: {
                String(describing: $0) == externalID
            }) else { return nil }
            let indexPath = IndexPath(item: index, section: 0)
            guard let cell = collection.cellForItem(at: indexPath)
                    as? NativeChatBubbleCell else { return nil }
            return cell.avatarFrameInWindow()
        }

        func bubbleFrameInWindow(for externalID: String) -> CGRect? {
            guard let collection else { return nil }
            flush()
            collection.layoutIfNeeded()
            guard let index = order.firstIndex(where: {
                String(describing: $0) == externalID
            }) else { return nil }
            let indexPath = IndexPath(item: index, section: 0)
            guard let cell = collection.cellForItem(at: indexPath)
                    as? NativeChatBubbleCell else { return nil }
            return cell.bubbleFrameInWindow()
        }

        func setBubbleSendEffectVisibility(for externalID: String,
                                           visible: Bool) {
            guard let collection else { return }
            flush()
            collection.layoutIfNeeded()
            guard let index = order.firstIndex(where: {
                String(describing: $0) == externalID
            }) else { return }
            let indexPath = IndexPath(item: index, section: 0)
            guard let cell = collection.cellForItem(at: indexPath)
                    as? NativeChatBubbleCell else { return }
            cell.setBubbleSendEffectVisibility(visible)
        }

        private func reflectSelection(id: String, selected: Bool) {
            guard let collection else { return }
            for cell in collection.visibleCells.compactMap({
                $0 as? NativeChatBubbleCell
            }) where cell.selectionID == id {
                cell.updateSelection(selected)
            }
        }

        private func reflectSelectionMode(_ enabled: Bool) {
            guard let collection else { return }
            for cell in collection.visibleCells.compactMap({
                $0 as? NativeChatBubbleCell
            }) {
                cell.setSelectionMode(enabled)
            }
            let dragEnabled = enabled && parent.dragSelectionItemIDs != nil
            collection.dragInteractionEnabled = dragEnabled
            if dragEnabled {
                collection.dragDelegate = self
            } else {
                collection.dragDelegate = nil
            }
            collection.layoutIfNeeded()
        }

        private func reflectReaction(id: String, reaction: String) {
            guard let collection else { return }
            for cell in collection.visibleCells.compactMap({
                $0 as? NativeChatBubbleCell
            }) where cell.selectionID == id {
                cell.updateReaction(reaction)
            }
        }

        func collectionView(
            _ collectionView: UICollectionView,
            itemsForBeginning session: UIDragSession,
            at indexPath: IndexPath
        ) -> [UIDragItem] {
            guard let itemID = dataSource?.itemIdentifier(for: indexPath),
                  let selectedIDs = parent.dragSelectionItemIDs?(itemID),
                  !selectedIDs.isEmpty else { return [] }
            let provider = NSItemProvider(
                object: selectedIDs.joined(separator: "\n") as NSString
            )
            let dragItem = UIDragItem(itemProvider: provider)
            dragItem.localObject = selectedIDs
            return [dragItem]
        }

        func collectionView(
            _ collectionView: UICollectionView,
            dragPreviewParametersForItemAt indexPath: IndexPath
        ) -> UIDragPreviewParameters? {
            guard let cell = collectionView.cellForItem(
                at: indexPath
            ) as? NativeChatBubbleCell else { return nil }
            return cell.dragPreviewParameters()
        }

        func collectionView(
            _ collectionView: UICollectionView,
            dragSessionIsRestrictedToDraggingApplication session: UIDragSession
        ) -> Bool {
            true
        }

        func collectionView(
            _ collectionView: UICollectionView,
            dragSessionAllowsMoveOperation session: UIDragSession
        ) -> Bool {
            true
        }

        func collectionView(
            _ collectionView: UICollectionView,
            dragSessionWillBegin session: UIDragSession
        ) {
            parent.onDragStateChange?(true)
        }

        func collectionView(
            _ collectionView: UICollectionView,
            dragSessionDidEnd session: UIDragSession
        ) {
            parent.onDragStateChange?(false)
        }

        func scrollToBottom(animated: Bool) -> Bool {
            guard let collection else { return false }
            flush()
            collection.layoutIfNeeded()
            setBottom(collection, animated: animated)
            return true
        }

        func prepareOutgoingTail(_ id: String) {
            guard let collection else { return }
            if collection.isDecelerating {
                collection.setContentOffset(collection.contentOffset,
                                            animated: false)
            }
            pendingTailID = id
            flush()
            collection.layoutIfNeeded()
        }

        func finishOlderPage(consumed: Int) {
            olderInFlight = false
            guard consumed > 0 else {
                olderAwaitingApply = false
                olderRunwayPending = false
                return
            }
            if olderAwaitingApply {
                olderRunwayPending = true
            } else {
                DispatchQueue.main.async { [weak self] in
                    self?.requestOlderIfNearStart()
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                [weak self] in
                guard let self, self.olderAwaitingApply else { return }
                self.olderAwaitingApply = false
                self.olderRunwayPending = false
                self.requestOlderIfNearStart()
            }
            collection?.collectionViewLayout.invalidateLayout()
        }

        func finishNewerPage(consumed: Int) {
            newerInFlight = false
            guard consumed > 0 else {
                newerAwaitingApply = false
                newerRunwayPending = false
                return
            }
            if newerAwaitingApply {
                newerRunwayPending = true
            } else {
                DispatchQueue.main.async { [weak self] in
                    self?.requestNewerIfNearEnd()
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                [weak self] in
                guard let self, self.newerAwaitingApply else { return }
                self.newerAwaitingApply = false
                self.newerRunwayPending = false
                self.requestNewerIfNearEnd()
            }
            collection?.collectionViewLayout.invalidateLayout()
        }

        func invalidateSize(for externalID: String) {
            guard let collection,
                  let id = order.first(where: {
                      String(describing: $0) == externalID
                  }) else {
                return
            }
            rowSizes.remove([id])
            DispatchQueue.main.async { [weak self, weak collection] in
                guard let self, let collection, self.order.contains(id) else {
                    return
                }
                collection.collectionViewLayout.invalidateLayout()
            }
        }

        func apply(_ next: [Item], animated: Bool) {
            guard let collection, let dataSource else { return }
            let widthChanged = collection.bounds.width > 1
                && abs(collection.bounds.width - width) > 0.5
            if widthChanged {
                width = collection.bounds.width
                rowSizes.removeAll()
                collection.collectionViewLayout.invalidateLayout()
            }
            var seen = Set<Item.ID>()
            let unique = next.filter { seen.insert($0.id).inserted }
            let nextOrder = unique.map(\.id)
            let isAppend = !order.isEmpty
                && unique.count > order.count
                && unique.prefix(order.count).enumerated().allSatisfy {
                    $0.element.id == order[$0.offset]
                }
            let isPrepend = !isAppend && {
                if let detector = parent.prependDetector {
                    return detector(order.compactMap { lookup[$0] }, unique)
                }
                let positions = Dictionary(
                    nextOrder.enumerated().map { ($1, $0) },
                    uniquingKeysWith: { _, latest in latest }
                )
                return order.enumerated().contains { old, id in
                    guard let new = positions[id] else { return false }
                    return new > old
                }
            }()
            let nextIDs = Set(nextOrder)
            var nextSignatures = signatures.filter { nextIDs.contains($0.key) }
            if isPrepend, !order.isEmpty {
                let known = Set(order)
                let firstExisting = nextOrder.firstIndex {
                    known.contains($0)
                } ?? nextOrder.startIndex
                let end = nextOrder.index(
                    firstExisting,
                    offsetBy: min(8, nextOrder.count - firstExisting),
                    limitedBy: nextOrder.endIndex
                ) ?? nextOrder.endIndex
                let recalc = Set(nextOrder[firstExisting..<end])
                for item in unique where nextSignatures[item.id] == nil
                    || recalc.contains(item.id) {
                    nextSignatures[item.id] = parent.signature(item)
                }
            } else {
                for item in unique {
                    if let old = lookup[item.id], old == item,
                       let hit = signatures[item.id] {
                        nextSignatures[item.id] = hit
                    } else {
                        nextSignatures[item.id] = parent.signature(item)
                    }
                }
            }
            // Message row height includes the gap to the following row. A tail
            // append or pending-to-confirmed replacement can therefore change
            // the previous row without changing that row's payload. Recompute
            // only the last two layout signatures in the same update.
            let tailRecalc = Set(nextOrder.suffix(2))
            for item in unique where tailRecalc.contains(item.id) {
                nextSignatures[item.id] = parent.signature(item)
            }
            guard nextOrder != order || nextSignatures != signatures else {
                pending = nil
                if followsInitialTail {
                    collection.layoutIfNeeded()
                    setBottom(collection, animated: false)
                }
                if widthChanged {
                    collection.layoutIfNeeded()
                    collection.visibleCells.forEach { $0.setNeedsLayout() }
                }
                return
            }

            let oldIDs = Set(order)
            let isSliding = !isAppend && !isPrepend
                && order.count == nextOrder.count
                && order.first != nextOrder.first
                && order.last.map(nextIDs.contains) == true
            if !order.isEmpty,
               collection.isDragging || collection.isTracking
                || collection.isDecelerating {
                let common = nextOrder.filter { oldIDs.contains($0) }
                if !isPrepend, !isSliding,
                   common != order || nextSignatures != signatures {
                    pending = unique
                    return
                }
            }

            let changed = nextOrder.filter {
                signatures[$0] != nextSignatures[$0]
            }
            rowSizes.remove(changed)

            let knownOld = order
            let nextLookup = Dictionary(
                unique.map { ($0.id, $0) },
                uniquingKeysWith: { _, latest in latest }
            )
            lookup = nextLookup
            signatures = nextSignatures
            order = nextOrder
            rowSizes.retainOnly(nextIDs)
            pending = nil
            olderInFlight = false

            let previousOffset = collection.contentOffset
            func anchor() -> (Item.ID, CGFloat)? {
                guard let path = collection.indexPathsForVisibleItems.min(
                    by: { $0.item < $1.item }
                ), let id = dataSource.itemIdentifier(for: path),
                   let attrs = collection.collectionViewLayout
                    .layoutAttributesForItem(at: path) else { return nil }
                return (id, attrs.frame.minY - collection.contentOffset.y)
            }
            let oldAnchor = anchor()
            if isPrepend {
                olderAwaitingApply = false
                if olderRunwayPending {
                    olderRunwayPending = false
                    DispatchQueue.main.async { [weak self] in
                        self?.requestOlderIfNearStart()
                    }
                }
            }
            let continueNewerRunway = !isPrepend && newerRunwayPending
            if !isPrepend {
                newerAwaitingApply = false
                if newerRunwayPending {
                    newerRunwayPending = false
                }
            }
            applyGeneration += 1
            let generation = applyGeneration

            var snapshot: NSDiffableDataSourceSnapshot<Int, Item.ID>
            if isPrepend {
                snapshot = dataSource.snapshot()
                let oldSet = Set(knownOld)
                let newSet = Set(nextOrder)
                let inserted = nextOrder.filter { !oldSet.contains($0) }
                let removed = knownOld.filter { !newSet.contains($0) }
                let reloaded = changed.filter {
                    oldSet.contains($0) && newSet.contains($0)
                }
                if !inserted.isEmpty {
                    if let before = nextOrder.first(where: {
                        oldSet.contains($0)
                    }) {
                        snapshot.insertItems(inserted, beforeItem: before)
                    } else {
                        snapshot.appendItems(inserted)
                    }
                }
                if !removed.isEmpty { snapshot.deleteItems(removed) }
                if !reloaded.isEmpty { snapshot.reloadItems(reloaded) }
            } else {
                var full = NSDiffableDataSourceSnapshot<Int, Item.ID>()
                full.appendSections([0])
                full.appendItems(nextOrder)
                if !changed.isEmpty { full.reloadItems(changed) }
                snapshot = full
            }
            if widthChanged {
                collection.collectionViewLayout.invalidateLayout()
            }
            dataSource.apply(
                snapshot,
                /* 追尾消息直接落位；历史分页和多选仍保留原来的差异动画。 */
                animatingDifferences: animated && !isAppend
            ) {
                [weak self] in
                guard let self, generation == self.applyGeneration,
                      self.collection === collection else { return }
                collection.layoutIfNeeded()
                self.prewarmVisibleRunway(collection)
                self.scheduleScrollPrewarm(on: collection)
                self.publishVisibleRange(collection)
                if let tail = self.pendingTailID,
                   self.order.contains(where: {
                       String(describing: $0) == tail
                    }) {
                    self.pendingTailID = nil
                    self.setBottom(collection, animated: false)
                    collection.layoutIfNeeded()
                    if continueNewerRunway {
                        self.requestNewerIfNearEnd()
                    }
                    if let id = self.order.first(where: {
                        String(describing: $0) == tail
                    }), let path = dataSource.indexPath(for: id),
                       let cell = collection.cellForItem(
                           at: path
                       ) as? NativeChatBubbleCell {
                        cell.playOutgoingOrbitArrival()
                    }
                    return
                }
                if self.waitsForInitialBottom {
                    self.completeInitialBottom(collection)
                    return
                }
                if self.followsInitialTail {
                    self.setBottom(collection, animated: false)
                    if isPrepend {
                        ChatScrollHandle.shared.clearPendingPrepend()
                    }
                    return
                }
                if let anchor = oldAnchor,
                   let path = dataSource.indexPath(for: anchor.0),
                   let attrs = collection.collectionViewLayout
                    .layoutAttributesForItem(at: path) {
                    collection.setContentOffset(
                        CGPoint(x: previousOffset.x,
                                y: attrs.frame.minY - anchor.1),
                        animated: false
                    )
                    if continueNewerRunway {
                        self.requestNewerIfNearEnd()
                    }
                    ChatScrollHandle.shared.clearPendingPrepend()
                    return
                }
                if isPrepend {
                    _ = ChatScrollHandle.shared.compensatePendingPrepend()
                    return
                }
                guard !collection.isTracking,
                      !collection.isDragging,
                      !collection.isDecelerating else { return }
                let minY = -collection.adjustedContentInset.top
                let maxY = max(
                    minY,
                    collection.contentSize.height - collection.bounds.height
                        + collection.adjustedContentInset.bottom
                )
                collection.setContentOffset(
                    CGPoint(x: previousOffset.x,
                            y: min(max(previousOffset.y, minY), maxY)),
                    animated: false
                )
                if continueNewerRunway {
                    self.requestNewerIfNearEnd()
                }
            }
        }

        private func setBottom(_ collection: UICollectionView,
                               animated: Bool) {
            let minY = -collection.adjustedContentInset.top
            let maxY = max(
                minY,
                collection.contentSize.height - collection.bounds.height
                    + collection.adjustedContentInset.bottom
            )
            collection.setContentOffset(
                CGPoint(x: collection.contentOffset.x, y: maxY),
                animated: animated
            )
        }

        private func completeInitialBottom(_ collection: UICollectionView) {
            guard waitsForInitialBottom else { return }
            collection.layoutIfNeeded()
            setBottom(collection, animated: false)
            waitsForInitialBottom = false
            UIView.performWithoutAnimation {
                collection.alpha = 1
            }
        }

        func collectionView(_ collectionView: UICollectionView,
                            layout collectionViewLayout: UICollectionViewLayout,
                            sizeForItemAt indexPath: IndexPath) -> CGSize {
            let resolved = dataSource?.itemIdentifier(for: indexPath)
            let fallback = indexPath.item < order.count
                ? order[indexPath.item] : nil
            guard let id = resolved ?? fallback,
                  let item = lookup[id] else { return .zero }
            let width = max(1, collectionView.bounds.width)
            return CGSize(width: width,
                          height: rowHeight(for: item, width: width))
        }

        func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            ChatScrollHandle.shared.noteUserMotion()
            waitsForInitialBottom = false
            followsInitialTail = false
            scrollView.alpha = 1
            edgeScrollDirection = 0
            lastEdgeScrollOffset = scrollView.contentOffset.y
            chatScrollMotionActive = false
            updateEdgeBlurVisibility(scrollView, active: true)
            updateScrollIndicator(in: scrollView, reveal: true)
            publishScrollState(true)
        }

        func scrollViewShouldScrollToTop(_ scrollView: UIScrollView) -> Bool {
            followsInitialTail = false
            return true
        }

        func scrollViewDidEndDragging(_ scrollView: UIScrollView,
                                      willDecelerate decelerate: Bool) {
            publishScrollState(decelerate)
            if !decelerate {
                updateEdgeBlurVisibility(scrollView, active: false)
                scrollIndicator?.fadeOut()
                edgeScrollDirection = 0
                lastEdgeScrollOffset = nil
                settleChatScrollMotion(
                    in: scrollView as? UICollectionView
                )
                flush()
            }
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            updateEdgeBlurVisibility(scrollView, active: false)
            scrollIndicator?.fadeOut()
            edgeScrollDirection = 0
            lastEdgeScrollOffset = nil
            settleChatScrollMotion(
                in: scrollView as? UICollectionView
            )
            publishScrollState(false)
            flush()
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            updateBouncePolicy(scrollView)
            let active = scrollView.isDragging
                || scrollView.isTracking || scrollView.isDecelerating
            if active { ChatScrollHandle.shared.noteUserMotion() }
            if let previous = lastEdgeScrollOffset {
                let delta = scrollView.contentOffset.y - previous
                if delta > 0.15 {
                    edgeScrollDirection = 1
                } else if delta < -0.15 {
                    edgeScrollDirection = -1
                }
            }
            lastEdgeScrollOffset = scrollView.contentOffset.y
            parent.onScrollOffset?(scrollView.contentOffset.y)
            publishScrollState(active)
            if let collection = scrollView as? UICollectionView {
                publishVisibleRange(collection)
                updateEdgeBlurVisibility(scrollView, active: active)
                updateScrollIndicator(in: scrollView, reveal: active)
                if chatScrollMotionActive {
                    updateChatScrollMotion(in: collection)
                }
            }
            if active { requestOlderIfNearStart() }
            if active { requestNewerIfNearEnd() }
        }

        private func updateChatScrollMotion(
            in collection: UICollectionView
        ) {
            UIView.performWithoutAnimation {
                for cell in collection.visibleCells {
                    guard let bubble = cell as? NativeChatBubbleCell else {
                        continue
                    }
                    applyChatScrollMotion(
                        to: bubble,
                        in: collection,
                        animated: false
                    )
                }
            }
        }

        private func applyChatScrollMotion(
            to cell: NativeChatBubbleCell,
            in collection: UICollectionView,
            animated: Bool
        ) {
            guard let indexPath = collection.indexPath(for: cell),
                  let attributes = collection.collectionViewLayout
                    .layoutAttributesForItem(at: indexPath) else {
                return
            }
            let insets = collection.adjustedContentInset
            let minY = collection.bounds.minY + insets.top
            let maxY = collection.bounds.maxY - insets.bottom
            let viewportHeight = max(1, maxY - minY)
            let centerY = (minY + maxY) * 0.5
            let delta = attributes.frame.midY - centerY
            let progress = min(
                1,
                abs(delta) / max(1, viewportHeight * 0.5)
            )
            cell.applyScrollMotion(
                edgeProgress: progress,
                verticalDirection: delta,
                animated: animated
            )
        }

        private func settleChatScrollMotion(
            in collection: UICollectionView?
        ) {
            guard chatScrollMotionActive else { return }
            chatScrollMotionActive = false
            collection?.visibleCells
                .compactMap { $0 as? NativeChatBubbleCell }
                .forEach { $0.settleScrollMotion() }
        }

        func collectionView(
            _ collectionView: UICollectionView,
            willDisplay cell: UICollectionViewCell,
            forItemAt indexPath: IndexPath
        ) {
            // Scrolling never fades text opacity. Depth is expressed only by
            // transform, so contrast stays constant under the wallpaper.
            cell.contentView.alpha = 1
            if let bubble = cell as? NativeChatBubbleCell {
                if chatScrollMotionActive {
                    applyChatScrollMotion(
                        to: bubble,
                        in: collectionView,
                        animated: false
                    )
                } else {
                    bubble.resetScrollMotion()
                }
            }
        }

        func collectionView(
            _ collectionView: UICollectionView,
            didEndDisplaying cell: UICollectionViewCell,
            forItemAt indexPath: IndexPath
        ) {
            cell.contentView.alpha = 1
            (cell as? NativeChatBubbleCell)?.resetScrollMotion()
        }

        func collectionView(_ collectionView: UICollectionView,
                            prefetchItemsAt indexPaths: [IndexPath]) {
            let width = max(1, collectionView.bounds.width)
            for indexPath in indexPaths {
                guard indexPath.item >= 0,
                      indexPath.item < order.count,
                      let item = lookup[order[indexPath.item]] else {
                    continue
                }
                _ = rowHeight(for: item, width: width)
            }
            if let first = indexPaths.map(\.item).min(),
               first <= parent.prefetchRows {
                requestOlder()
            }
            if let last = indexPaths.map(\.item).max(),
               last >= max(0, order.count - 25) {
                requestNewer()
            }
        }

        func collectionView(_ collectionView: UICollectionView,
                            cancelPrefetchingForItemsAt indexPaths: [IndexPath]) {}

        private func requestOlderIfNearStart() {
            guard !olderInFlight, !olderAwaitingApply,
                  !olderRunwayPending,
                  let collection else { return }
            let paths = collection.indexPathsForVisibleItems
            guard paths.map(\.item).min()
                .map({ $0 <= parent.prefetchRows }) == true else {
                return
            }
            requestOlder()
        }

        private func requestOlder() {
            guard !olderInFlight, !olderAwaitingApply,
                  !olderRunwayPending else { return }
            olderInFlight = true
            olderAwaitingApply = true
            DispatchQueue.main.async { [weak self] in
                self?.parent.onApproachingStart?()
            }
        }

        private func requestNewerIfNearEnd() {
            guard parent.hasNewer,
                  !newerInFlight, !newerAwaitingApply,
                  !newerRunwayPending,
                  let collection else { return }
            let paths = collection.indexPathsForVisibleItems
            let triggerRows = max(
                parent.prefetchRows,
                parent.desiredPageSize
            )
            guard paths.map(\.item).max()
                .map({ $0 >= max(0, order.count - triggerRows) }) == true
            else {
                return
            }
            requestNewer()
        }

        private func requestNewer() {
            guard parent.hasNewer,
                  !newerInFlight, !newerAwaitingApply,
                  !newerRunwayPending else { return }
            newerInFlight = true
            newerAwaitingApply = true
            DispatchQueue.main.async { [weak self] in
                self?.parent.onApproachingEnd?()
            }
        }

        private func publishScrollState(_ active: Bool) {
            guard lastScrollState != active else { return }
            lastScrollState = active
            parent.onScrollStateChange?(active)
        }

        private func publishVisibleRange(_ collection: UICollectionView) {
            let paths = collection.indexPathsForVisibleItems
            guard parent.onVisibleRange != nil,
                  let dataSource,
                  !paths.isEmpty else {
                return
            }
            guard let firstPath = paths.min(
                    by: { $0.item < $1.item }
                  ),
                  let lastPath = paths.max(
                    by: { $0.item < $1.item }
                  ),
                  let firstID = dataSource.itemIdentifier(for: firstPath),
                  let lastID = dataSource.itemIdentifier(for: lastPath) else {
                return
            }
            guard firstID != lastVisibleFirstID
                    || lastID != lastVisibleLastID else { return }
            lastVisibleFirstID = firstID
            lastVisibleLastID = lastID
            parent.onVisibleRange?(firstID, lastID)
        }

        /// Warm enough rows on both sides of a short gesture that the first
        /// swipe never reaches an unmeasured bubble. This only fills the size
        /// cache; it does not page, insert, anchor or mutate history.
        private func prewarmVisibleRunway(_ collection: UICollectionView) {
            let visible = collection.indexPathsForVisibleItems
            guard let first = visible.map(\.item).min(),
                  let last = visible.map(\.item).max(),
                  !order.isEmpty else { return }
            let width = max(1, collection.bounds.width)
            let lower = max(0, first - 20)
            let upper = min(order.count - 1, last + 20)
            guard lower <= upper else { return }
            for index in lower...upper {
                guard let item = lookup[order[index]] else { continue }
                _ = rowHeight(for: item, width: width)
            }
        }

        private func scheduleScrollPrewarm(on collection: UICollectionView) {
            let first = order.first.map { String(describing: $0) } ?? ""
            let last = order.last.map { String(describing: $0) } ?? ""
            NativeScrollPrewarmer.schedule(
                collection,
                fingerprint: "chat-timeline:\(order.count):\(first):\(last):\(parent.dark == true)",
                runway: { [weak self, weak collection] in
                    guard let self, let collection else { return }
                    self.prewarmVisibleRunway(collection)
                }
            )
        }

        private func updateBouncePolicy(_ scroll: UIScrollView) {
            let range = max(
                0,
                scroll.contentSize.height + scroll.adjustedContentInset.top
                    + scroll.adjustedContentInset.bottom
                    - scroll.bounds.height
            )
            let enabled = range >= scroll.bounds.height
            scroll.alwaysBounceVertical = enabled
            scroll.bounces = enabled
        }

        private func rowHeight(for item: Item, width: CGFloat) -> CGFloat {
            if let cached = rowSizes.height(for: item.id) {
                return cached
            }
            let height = parent.nativeSize(item, width)?.height ?? 1
            rowSizes.setHeight(height, for: item.id)
            return height
        }

        private func flush() {
            guard let next = pending else { return }
            pending = nil
            apply(next, animated: false)
        }
    }
}

private final class NativeChatTimelineEmptyCell: UICollectionViewCell {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        contentView.clipsToBounds = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
