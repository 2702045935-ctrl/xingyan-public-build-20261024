import SwiftUI
import UIKit

private let nativeStaticRowDrawingBleed: CGFloat = 0.75

struct NativeStaticItem: Identifiable, Equatable {
    let id: String
    let signature: String
}

private final class NativeStaticHostCell: UICollectionViewCell {
    override func prepareForReuse() {
        super.prepareForReuse()
        contentConfiguration = nil
    }

    func setRootView(_ rootView: AnyView) {
        clipsToBounds = false
        contentView.clipsToBounds = false
        layer.masksToBounds = false
        contentView.layer.masksToBounds = false
        contentConfiguration = UIHostingConfiguration { rootView }
            .margins(.all, 0)
            .background(.clear)
    }
}

/// Places item 0 at the bottom edge and grows toward the top without rotating
/// either the collection view or its cells. Chat uses this so newest-first
/// paging can append history without transforming text or scroll coordinates.
private final class NativeBottomAlignedVerticalLayout: UICollectionViewLayout {
    private var cachedAttributes: [UICollectionViewLayoutAttributes] = []
    private var contentHeight: CGFloat = 0

    override func prepare() {
        super.prepare()
        guard let collectionView, collectionView.numberOfSections > 0 else {
            cachedAttributes = []
            contentHeight = 0
            return
        }

        let itemCount = collectionView.numberOfItems(inSection: 0)
        let width = max(1, collectionView.bounds.width)
        let delegate = collectionView.delegate as? UICollectionViewDelegateFlowLayout
        var sizes = Array(repeating: CGSize.zero, count: itemCount)
        var totalHeight: CGFloat = 0
        for item in 0..<itemCount {
            let indexPath = IndexPath(item: item, section: 0)
            let size = delegate?.collectionView(
                collectionView,
                layout: self,
                sizeForItemAt: indexPath
            ) ?? .zero
            sizes[item] = size
            totalHeight += size.height
        }

        // Keep short conversations visually pinned to the bottom by giving
        // them a viewport-sized content canvas.
        contentHeight = max(totalHeight, collectionView.bounds.height)
        var attributes: [UICollectionViewLayoutAttributes] = []
        attributes.reserveCapacity(itemCount)
        var cursor = contentHeight
        for item in 0..<itemCount {
            let indexPath = IndexPath(item: item, section: 0)
            let itemHeight = sizes[item].height
            cursor -= itemHeight
            let frame = CGRect(
                x: 0,
                y: cursor,
                width: width,
                height: itemHeight
            )
            let value = UICollectionViewLayoutAttributes(forCellWith: indexPath)
            value.frame = frame
            value.zIndex = 0
            attributes.append(value)
        }
        cachedAttributes = attributes
    }

    override var collectionViewContentSize: CGSize {
        guard let collectionView else { return .zero }
        return CGSize(width: collectionView.bounds.width, height: contentHeight)
    }

    override func layoutAttributesForElements(in rect: CGRect)
        -> [UICollectionViewLayoutAttributes]? {
        cachedAttributes
            .filter { $0.frame.intersects(rect) }
            .sorted { $0.frame.minY < $1.frame.minY }
    }

    override func layoutAttributesForItem(at indexPath: IndexPath)
        -> UICollectionViewLayoutAttributes? {
        guard indexPath.section == 0,
              cachedAttributes.indices.contains(indexPath.item) else { return nil }
        return cachedAttributes[indexPath.item]
    }

    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool {
        guard let collectionView else { return false }
        return abs(newBounds.width - collectionView.bounds.width) > 0.5
            || abs(newBounds.height - collectionView.bounds.height) > 0.5
    }
}

final class NativeStaticListController {
    fileprivate var scrollToIDHandler: ((String, UICollectionView.ScrollPosition, Bool) -> Bool)?
    fileprivate var scrollToBottomHandler: ((Bool) -> Bool)?
    fileprivate var prepareForOutgoingTailAppendHandler: ((String) -> Void)?
    fileprivate var olderPageRequestFinishedHandler: ((Int) -> Void)?
    fileprivate var newerPageRequestFinishedHandler: ((Int) -> Void)?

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
        prepareForOutgoingTailAppendHandler?(id)
    }

    func finishOlderPageRequest(consumed: Int = 0) {
        olderPageRequestFinishedHandler?(consumed)
    }

    func finishNewerPageRequest(consumed: Int = 0) {
        newerPageRequestFinishedHandler?(consumed)
    }

    fileprivate func clear() {
        scrollToIDHandler = nil
        scrollToBottomHandler = nil
        prepareForOutgoingTailAppendHandler = nil
        olderPageRequestFinishedHandler = nil
        newerPageRequestFinishedHandler = nil
    }
}

struct NativeStaticList<Item: Identifiable & Equatable, Row: View>: UIViewControllerRepresentable
where Item.ID: Hashable {
    let items: [Item]
    let controller: NativeStaticListController?
    let dark: Bool?
    let reservedTopInset: CGFloat
    let bottomAligned: Bool
    let onScrollViewReady: ((UIScrollView) -> Void)?
    let onScrollStateChange: ((Bool) -> Void)?
    let onScrollOffset: ((CGFloat) -> Void)?
    let onApproachingStart: (() -> Void)?
    let onApproachingEnd: (() -> Void)?
    let onSizeChange: (() -> Void)?
    let initiallyPinnedToBottom: Bool
    let signature: (Item) -> String
    let prependDetector: (([Item], [Item]) -> Bool)?
    @ViewBuilder let row: (Item) -> Row

    init(items: [Item],
         controller: NativeStaticListController? = nil,
         dark: Bool? = nil,
         reservedTopInset: CGFloat = 0,
         bottomAligned: Bool = false,
         onScrollViewReady: ((UIScrollView) -> Void)? = nil,
         onScrollStateChange: ((Bool) -> Void)? = nil,
         onScrollOffset: ((CGFloat) -> Void)? = nil,
         onApproachingStart: (() -> Void)? = nil,
         onApproachingEnd: (() -> Void)? = nil,
         onSizeChange: (() -> Void)? = nil,
         initiallyPinnedToBottom: Bool = false,
         signature: @escaping (Item) -> String,
         prependDetector: (([Item], [Item]) -> Bool)? = nil,
         @ViewBuilder row: @escaping (Item) -> Row) {
        self.items = items
        self.controller = controller
        self.dark = dark
        self.reservedTopInset = reservedTopInset
        self.bottomAligned = bottomAligned
        self.onScrollViewReady = onScrollViewReady
        self.onScrollStateChange = onScrollStateChange
        self.onScrollOffset = onScrollOffset
        self.onApproachingStart = onApproachingStart
        self.onApproachingEnd = onApproachingEnd
        self.onSizeChange = onSizeChange
        self.initiallyPinnedToBottom = initiallyPinnedToBottom
        self.signature = signature
        self.prependDetector = prependDetector
        self.row = row
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller,
                    bottomAligned: bottomAligned,
                    onScrollViewReady: onScrollViewReady,
                    onScrollStateChange: onScrollStateChange,
                    onScrollOffset: onScrollOffset,
                    onApproachingStart: onApproachingStart,
                    onApproachingEnd: onApproachingEnd,
                    onSizeChange: onSizeChange,
                    initiallyPinnedToBottom: initiallyPinnedToBottom,
                    signature: signature,
                    prependDetector: prependDetector,
                    row: row)
    }

    func makeUIViewController(context: Context) -> UICollectionViewController {
        let layout: UICollectionViewLayout
        if bottomAligned {
            layout = NativeBottomAlignedVerticalLayout()
        } else {
            let flow = UICollectionViewFlowLayout()
            flow.scrollDirection = .vertical
            flow.minimumLineSpacing = 0
            flow.minimumInteritemSpacing = 0
            flow.estimatedItemSize = .zero
            layout = flow
        }

        let controller = UICollectionViewController(collectionViewLayout: layout)
        controller.view.backgroundColor = .clear
        let collection = controller.collectionView!
        let interfaceStyle = dark.map { $0 ? UIUserInterfaceStyle.dark : .light }
        controller.overrideUserInterfaceStyle = interfaceStyle ?? .unspecified
        collection.overrideUserInterfaceStyle = interfaceStyle ?? .unspecified
        collection.backgroundColor = .clear
        collection.alwaysBounceVertical = false
        collection.alwaysBounceHorizontal = false
        collection.isDirectionalLockEnabled = true
        collection.showsVerticalScrollIndicator = true
        collection.contentInsetAdjustmentBehavior = .never
        collection.contentInset.top = bottomAligned ? 0 : reservedTopInset
        collection.contentInset.bottom = bottomAligned ? reservedTopInset : 0
        collection.verticalScrollIndicatorInsets.top = bottomAligned ? 0 : reservedTopInset
        collection.verticalScrollIndicatorInsets.bottom = bottomAligned ? reservedTopInset : 0
        collection.keyboardDismissMode = .interactive
        collection.delaysContentTouches = false
        collection.canCancelContentTouches = true
        collection.scrollsToTop = true
        collection.isPrefetchingEnabled = true
        collection.alpha = initiallyPinnedToBottom ? 0 : 1
        collection.delegate = context.coordinator
        collection.prefetchDataSource = context.coordinator

        let registration = UICollectionView.CellRegistration<NativeStaticHostCell, Item.ID> {
            [weak coordinator = context.coordinator] cell, _, id in
            guard let coordinator,
                  let item = coordinator.lookup[id],
                  let rootView = coordinator.rootView(for: item) else { return }
            cell.setRootView(rootView)
            cell.backgroundConfiguration = .clear()
            cell.backgroundColor = .clear
            cell.clipsToBounds = false
            cell.contentView.clipsToBounds = false
        }

        let dataSource = UICollectionViewDiffableDataSource<Int, Item.ID>(
            collectionView: collection
        ) { collectionView, indexPath, id in
            collectionView.dequeueConfiguredReusableCell(
                using: registration,
                for: indexPath,
                item: id
            )
        }
        context.coordinator.dataSource = dataSource
        context.coordinator.collection = collection
        context.coordinator.attachController()
        context.coordinator.attachScroll(collection)
        context.coordinator.apply(items, animated: false)
        return controller
    }

    func updateUIViewController(_ controller: UICollectionViewController,
                                context: Context) {
        context.coordinator.row = row
        if let dark {
            let style: UIUserInterfaceStyle = dark ? .dark : .light
            controller.overrideUserInterfaceStyle = style
            controller.collectionView?.overrideUserInterfaceStyle = style
            context.coordinator.measurementHost.overrideUserInterfaceStyle = style
        }
        context.coordinator.signature = signature
        context.coordinator.onScrollViewReady = onScrollViewReady
        context.coordinator.onScrollStateChange = onScrollStateChange
        context.coordinator.onScrollOffset = onScrollOffset
        context.coordinator.onApproachingStart = onApproachingStart
        context.coordinator.onApproachingEnd = onApproachingEnd
        context.coordinator.onSizeChange = onSizeChange
        context.coordinator.prependDetector = prependDetector
        context.coordinator.attachController()
        if let collection = controller.collectionView {
            collection.contentInset.top = context.coordinator.bottomAligned ? 0 : reservedTopInset
            collection.contentInset.bottom = context.coordinator.bottomAligned ? reservedTopInset : 0
            collection.verticalScrollIndicatorInsets.top = context.coordinator.bottomAligned ? 0 : reservedTopInset
            collection.verticalScrollIndicatorInsets.bottom = context.coordinator.bottomAligned ? reservedTopInset : 0
            context.coordinator.attachScroll(collection)
        }
        context.coordinator.apply(items, animated: false)
    }

    final class Coordinator: NSObject, UICollectionViewDelegateFlowLayout,
                             UICollectionViewDataSourcePrefetching {
        var lookup: [Item.ID: Item] = [:]
        var row: (Item) -> Row
        var signature: (Item) -> String
        weak var collection: UICollectionView?
        var dataSource: UICollectionViewDiffableDataSource<Int, Item.ID>?
        let controller: NativeStaticListController?
        let bottomAligned: Bool
        var onScrollViewReady: ((UIScrollView) -> Void)?
        var onScrollStateChange: ((Bool) -> Void)?
        var onScrollOffset: ((CGFloat) -> Void)?
        var onApproachingStart: (() -> Void)?
        var onApproachingEnd: (() -> Void)?
        var onSizeChange: (() -> Void)?
        var initiallyPinnedToBottom: Bool
        var prependDetector: (([Item], [Item]) -> Bool)?
        private var waitsForInitialBottom = false
        private var sizeObservation: NSKeyValueObservation?
        private var lastScrollState: Bool?
        private var order: [Item.ID] = []
        private var signatures: [Item.ID: String] = [:]
        private var heights: [Item.ID: CGFloat] = [:]
        private var width: CGFloat = 0
        private var pending: [Item]?
        private var pendingOutgoingTailID: String?
        private var applyGeneration = 0
        private var sizeChangeScheduled = false
        private var olderRequestInFlight = false
        private var newerRequestInFlight = false
        private var olderPageAwaitingApply = false
        private var olderRunwayCheckPending = false
        private let olderPrefetchRows = 40
        fileprivate lazy var measurementHost: UIHostingController<AnyView> = {
            let host = UIHostingController(rootView: AnyView(Color.clear))
            host.view.backgroundColor = .clear
            return host
        }()

        init(controller: NativeStaticListController?,
             bottomAligned: Bool,
             onScrollViewReady: ((UIScrollView) -> Void)?,
             onScrollStateChange: ((Bool) -> Void)?,
             onScrollOffset: ((CGFloat) -> Void)?,
             onApproachingStart: (() -> Void)?,
             onApproachingEnd: (() -> Void)?,
             onSizeChange: (() -> Void)?,
             initiallyPinnedToBottom: Bool,
             signature: @escaping (Item) -> String,
             prependDetector: (([Item], [Item]) -> Bool)?,
             row: @escaping (Item) -> Row) {
            self.controller = controller
            self.bottomAligned = bottomAligned
            self.onScrollViewReady = onScrollViewReady
            self.onScrollStateChange = onScrollStateChange
            self.onScrollOffset = onScrollOffset
            self.onApproachingStart = onApproachingStart
            self.onApproachingEnd = onApproachingEnd
            self.onSizeChange = onSizeChange
            self.initiallyPinnedToBottom = initiallyPinnedToBottom
            self.waitsForInitialBottom = initiallyPinnedToBottom
            self.signature = signature
            self.prependDetector = prependDetector
            self.row = row
            super.init()
        }

        deinit {
            sizeObservation?.invalidate()
        }

        func attachScroll(_ scrollView: UIScrollView) {
            onScrollViewReady?(scrollView)
            if sizeObservation == nil {
                sizeObservation = scrollView.observe(\.contentSize, options: [.new]) {
                    [weak self] _, _ in
                    guard let self else { return }
                    guard !self.sizeChangeScheduled else { return }
                    self.sizeChangeScheduled = true
                    DispatchQueue.main.async { [weak self] in
                        guard let self, let scrollView = self.collection else { return }
                        self.sizeChangeScheduled = false
                        if self.waitsForInitialBottom {
                            self.completeInitialBottom(scrollView)
                        }
                        self.updateBouncePolicy(for: scrollView)
                        self.onSizeChange?()
                    }
                }
            }
            publishScrollState(
                scrollView.isDragging || scrollView.isDecelerating || scrollView.isTracking
            )
        }

        func publishScrollState(_ active: Bool) {
            guard lastScrollState != active else { return }
            lastScrollState = active
            onScrollStateChange?(active)
        }

        func attachController() {
            guard let controller else { return }
            controller.scrollToIDHandler = { [weak self] id, position, animated in
                guard let self, let collection = self.collection else { return false }
                self.flush()
                collection.layoutIfNeeded()
                guard let index = self.order.firstIndex(where: {
                    String(describing: $0) == id
                }) else { return false }
                collection.scrollToItem(
                    at: IndexPath(item: index, section: 0),
                    at: position,
                    animated: animated
                )
                return true
            }
            controller.scrollToBottomHandler = { [weak self] animated in
                guard let self, let collection = self.collection else { return false }
                self.flush()
                collection.layoutIfNeeded()
                self.setBottom(collection, animated: animated)
                return true
            }
            controller.prepareForOutgoingTailAppendHandler = { [weak self] tailID in
                guard let self, let collection = self.collection else { return }
                if collection.isDecelerating {
                    collection.setContentOffset(collection.contentOffset, animated: false)
                }
                self.pendingOutgoingTailID = tailID
                self.flush()
                collection.layoutIfNeeded()
            }
            controller.olderPageRequestFinishedHandler = { [weak self] consumed in
                guard let self else { return }
                self.olderRequestInFlight = false
                guard consumed > 0 else {
                    self.olderPageAwaitingApply = false
                    self.olderRunwayCheckPending = false
                    return
                }
                if self.olderPageAwaitingApply {
                    self.olderRunwayCheckPending = true
                } else {
                    DispatchQueue.main.async { [weak self] in
                        self?.requestOlderPageIfNearStart()
                    }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                    guard let self, self.olderPageAwaitingApply else { return }
                    self.olderPageAwaitingApply = false
                    self.olderRunwayCheckPending = false
                    self.requestOlderPageIfNearStart()
                }
            }
            controller.newerPageRequestFinishedHandler = { [weak self] _ in
                self?.newerRequestInFlight = false
            }
        }

        private func setBottom(_ collection: UICollectionView, animated: Bool) {
            let minimumY = -collection.adjustedContentInset.top
            let maximumY = max(
                minimumY,
                collection.contentSize.height - collection.bounds.height
                    + collection.adjustedContentInset.bottom
            )
            collection.setContentOffset(CGPoint(x: 0, y: maximumY), animated: animated)
        }

        func apply(_ next: [Item], animated: Bool) {
            guard let collection, let dataSource else { return }
            var seenIDs = Set<Item.ID>()
            let uniqueNext = next.filter { seenIDs.insert($0.id).inserted }
            let nextOrder = uniqueNext.map(\.id)
            let isPureAppend = !order.isEmpty
                && uniqueNext.count > order.count
                && uniqueNext.prefix(order.count).enumerated().allSatisfy { index, item in
                    order[index] == item.id && lookup[item.id] == item
                }
            // The first item is often a permanent history sentinel. Detect a
            // prepend from any existing row that moved down, rather than only
            // checking item zero, otherwise the atomic offset compensation is
            // skipped and a loaded page can flash in one frame later.
            let isPrepending: Bool
            if isPureAppend {
                isPrepending = false
            } else if let prependDetector {
                isPrepending = prependDetector(
                    order.compactMap { lookup[$0] },
                    uniqueNext
                )
            } else {
                let nextPositions = Dictionary(
                    nextOrder.enumerated().map { ($1, $0) },
                    uniquingKeysWith: { _, latest in latest }
                )
                isPrepending = order.enumerated().contains { oldPosition, id in
                    guard let nextPosition = nextPositions[id] else { return false }
                    return nextPosition > oldPosition
                }
            }
            let nextIDs = Set(nextOrder)
            var nextSignatures = signatures.filter { nextIDs.contains($0.key) }
            if isPrepending, !order.isEmpty {
                let known = Set(order)
                let firstExisting = nextOrder.firstIndex { known.contains($0) }
                    ?? nextOrder.startIndex
                let recalcEnd = nextOrder.index(
                    firstExisting,
                    offsetBy: min(8, nextOrder.count - firstExisting),
                    limitedBy: nextOrder.endIndex
                ) ?? nextOrder.endIndex
                let recalc = Set(nextOrder[firstExisting..<recalcEnd])
                for item in uniqueNext where nextSignatures[item.id] == nil
                    || recalc.contains(item.id) {
                    nextSignatures[item.id] = signature(item)
                }
            } else {
                for item in uniqueNext {
                    if let old = lookup[item.id],
                       old == item,
                       let existing = signatures[item.id] {
                        nextSignatures[item.id] = existing
                    } else {
                        nextSignatures[item.id] = signature(item)
                    }
                }
            }
            if nextOrder == order && nextSignatures == signatures {
                pending = nil
                return
            }
            let oldIDSet = Set(order)
            let nextIDSet = Set(nextOrder)
            let removedIDs = oldIDSet.subtracting(nextIDSet)
            let insertedIDs = nextIDSet.subtracting(oldIDSet)
            let isSlidingWindow = !isPureAppend
                && !isPrepending
                && order.count == nextOrder.count
                && !removedIDs.isEmpty
                && !insertedIDs.isEmpty
                && (bottomAligned || order.first != nextOrder.first)
            if !order.isEmpty,
               collection.isDragging || collection.isTracking || collection.isDecelerating {
                let commonOrder = nextOrder.filter { oldIDSet.contains($0) }
                if !isPrepending,
                   !isSlidingWindow,
                   (commonOrder != order || nextSignatures != signatures) {
                    pending = uniqueNext
                    return
                }
            }
            let nextLookup = Dictionary(
                uniqueNext.map { ($0.id, $0) },
                uniquingKeysWith: { _, latest in latest }
            )
            let changed = nextOrder.filter { signatures[$0] != nextSignatures[$0] }
            for id in changed { heights[id] = nil }
            let widthChanged = collection.bounds.width > 1
                && abs(collection.bounds.width - width) > 0.5
            if widthChanged {
                width = collection.bounds.width
                heights.removeAll(keepingCapacity: true)
            }
            let knownOld = order
            lookup = nextLookup
            signatures = nextSignatures
            order = nextOrder
            pending = nil
            let addedIDs = nextOrder.filter { !knownOld.contains($0) }
            premeasure(widthChanged
                ? nextOrder
                : Array(Set(changed).union(addedIDs)))
            let previousOffset = collection.contentOffset
            let bottomHistoryAnchor: (id: Item.ID, delta: CGFloat)?
            if bottomAligned,
               let indexPath = collection.indexPathsForVisibleItems.min(by: {
                   $0.item < $1.item
               }),
               let id = dataSource.itemIdentifier(for: indexPath),
               nextOrder.contains(id),
               let attributes = collection.collectionViewLayout
                   .layoutAttributesForItem(at: indexPath) {
                bottomHistoryAnchor = (
                    id,
                    attributes.frame.minY - collection.contentOffset.y
                )
            } else {
                bottomHistoryAnchor = nil
            }
            let prependAnchor: (id: Item.ID, delta: CGFloat)?
            if isPrepending,
               let indexPath = collection.indexPathsForVisibleItems.min(by: {
                   $0.item < $1.item
               }),
               let id = dataSource.itemIdentifier(for: indexPath),
               let attributes = collection.collectionViewLayout
                   .layoutAttributesForItem(at: indexPath) {
                prependAnchor = (
                    id,
                    attributes.frame.minY - collection.contentOffset.y
                )
            } else {
                prependAnchor = nil
            }
            let slidingAnchor: (id: Item.ID, delta: CGFloat)?
            if isSlidingWindow,
               let indexPath = collection.indexPathsForVisibleItems.min(by: {
                   $0.item < $1.item
               }),
               let id = dataSource.itemIdentifier(for: indexPath),
               nextOrder.contains(id),
               let attributes = collection.collectionViewLayout
                   .layoutAttributesForItem(at: indexPath) {
                slidingAnchor = (
                    id,
                    attributes.frame.minY - collection.contentOffset.y
                )
            } else {
                slidingAnchor = nil
            }
            applyGeneration += 1
            let generation = applyGeneration
            if isPrepending
                || (bottomAligned && (isPureAppend || isSlidingWindow)) {
                olderPageAwaitingApply = false
                if olderRunwayCheckPending {
                    olderRunwayCheckPending = false
                    DispatchQueue.main.async { [weak self] in
                        self?.requestOlderPageIfNearStart()
                    }
                }
            }
            if isPrepending {
                let oldSet = Set(knownOld)
                let nextSet = Set(nextOrder)
                let added = nextOrder.filter { !oldSet.contains($0) }
                let removed = knownOld.filter { !nextSet.contains($0) }
                let reloaded = changed.filter { oldSet.contains($0) && nextSet.contains($0) }
                var snapshot = dataSource.snapshot()
                if widthChanged {
                    collection.collectionViewLayout.invalidateLayout()
                }
                if !added.isEmpty {
                    if let anchor = nextOrder.first(where: { oldSet.contains($0) }) {
                        snapshot.insertItems(added, beforeItem: anchor)
                    } else {
                        snapshot.appendItems(added)
                    }
                }
                if !removed.isEmpty { snapshot.deleteItems(removed) }
                if !reloaded.isEmpty { snapshot.reloadItems(reloaded) }
                dataSource.apply(snapshot, animatingDifferences: false) {
                    guard generation == self.applyGeneration,
                          self.collection === collection else { return }
                    collection.layoutIfNeeded()
                    if self.completeOutgoingTailFollowIfNeeded(collection) {
                        return
                    }
                    if let anchor = prependAnchor,
                       let indexPath = dataSource.indexPath(for: anchor.id),
                       let attributes = collection.collectionViewLayout
                           .layoutAttributesForItem(at: indexPath) {
                        collection.setContentOffset(
                            CGPoint(
                                x: previousOffset.x,
                                y: attributes.frame.minY - anchor.delta
                            ),
                            animated: false
                        )
                        ChatScrollHandle.shared.clearPendingPrepend()
                        return
                    }
                    _ = ChatScrollHandle.shared.compensatePendingPrepend()
                }
                return
            }
            var snapshot = NSDiffableDataSourceSnapshot<Int, Item.ID>()
            snapshot.appendSections([0])
            snapshot.appendItems(nextOrder)
            if !changed.isEmpty { snapshot.reloadItems(changed) }
            if widthChanged {
                collection.collectionViewLayout.invalidateLayout()
            }
            dataSource.apply(snapshot, animatingDifferences: animated) {
                guard generation == self.applyGeneration,
                      self.collection === collection else { return }
                collection.layoutIfNeeded()
                if self.completeOutgoingTailFollowIfNeeded(collection) {
                    return
                }
                if let anchor = slidingAnchor,
                   let indexPath = dataSource.indexPath(for: anchor.id),
                   let attributes = collection.collectionViewLayout
                       .layoutAttributesForItem(at: indexPath) {
                    collection.setContentOffset(
                        CGPoint(
                            x: previousOffset.x,
                            y: attributes.frame.minY - anchor.delta
                        ),
                        animated: false
                    )
                    ChatScrollHandle.shared.clearPendingPrepend()
                    return
                }
                if bottomAligned,
                   isPureAppend,
                   let anchor = bottomHistoryAnchor,
                   let indexPath = dataSource.indexPath(for: anchor.id),
                   let attributes = collection.collectionViewLayout
                       .layoutAttributesForItem(at: indexPath) {
                    collection.setContentOffset(
                        CGPoint(
                            x: previousOffset.x,
                            y: attributes.frame.minY - anchor.delta
                        ),
                        animated: false
                    )
                    ChatScrollHandle.shared.clearPendingPrepend()
                    return
                }
                if isPrepending {
                    if let anchor = prependAnchor,
                       let indexPath = dataSource.indexPath(for: anchor.id),
                       let attributes = collection.collectionViewLayout
                           .layoutAttributesForItem(at: indexPath) {
                        collection.setContentOffset(
                            CGPoint(
                                x: previousOffset.x,
                                y: attributes.frame.minY - anchor.delta
                            ),
                            animated: false
                        )
                        ChatScrollHandle.shared.clearPendingPrepend()
                        return
                    }
                    _ = ChatScrollHandle.shared.compensatePendingPrepend()
                    return
                }
                guard !collection.isTracking,
                      !collection.isDragging,
                      !collection.isDecelerating else { return }
                if self.waitsForInitialBottom {
                    self.completeInitialBottom(collection)
                    return
                }
                let minimumY = -collection.adjustedContentInset.top
                let maximumY = max(
                    minimumY,
                    collection.contentSize.height - collection.bounds.height
                        + collection.adjustedContentInset.bottom
                )
                var target = previousOffset
                target.y = min(max(target.y, minimumY), maximumY)
                collection.setContentOffset(target, animated: false)
            }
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

        @discardableResult
        private func completeOutgoingTailFollowIfNeeded(
            _ collection: UICollectionView
        ) -> Bool {
            guard let tailID = pendingOutgoingTailID,
                  order.contains(where: { String(describing: $0) == tailID }) else {
                return false
            }
            pendingOutgoingTailID = nil
            setBottom(collection, animated: false)
            return true
        }

        func collectionView(_ collectionView: UICollectionView,
                            layout collectionViewLayout: UICollectionViewLayout,
                            sizeForItemAt indexPath: IndexPath) -> CGSize {
            let resolved = dataSource?.itemIdentifier(for: indexPath)
            let fallback = indexPath.item < order.count ? order[indexPath.item] : nil
            guard let id = resolved ?? fallback, let item = lookup[id] else { return .zero }
            let width = max(1, collectionView.bounds.width)
            let height = heights[id] ?? measuredHeight(item, width: width)
            heights[id] = height
            return CGSize(width: width, height: height)
        }

        func scrollViewDidEndDragging(_ scrollView: UIScrollView,
                                      willDecelerate decelerate: Bool) {
            publishScrollState(decelerate)
            if !decelerate { flush() }
        }

        func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            ChatScrollHandle.shared.noteUserMotion()
            waitsForInitialBottom = false
            scrollView.alpha = 1
            publishScrollState(true)
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            publishScrollState(false)
            flush()
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            updateBouncePolicy(for: scrollView)
            let active = scrollView.isDragging
                || scrollView.isTracking
                || scrollView.isDecelerating
            if active {
                ChatScrollHandle.shared.noteUserMotion()
            }
            onScrollOffset?(scrollView.contentOffset.y)
            publishScrollState(active)
            if active { requestOlderPageIfNearStart() }
        }

        func collectionView(_ collectionView: UICollectionView,
                            prefetchItemsAt indexPaths: [IndexPath]) {
            let minimum = indexPaths.map(\.item).min()
            let maximum = indexPaths.map(\.item).max()
            let olderNear = bottomAligned
                ? maximum.map {
                    $0 >= max(0, order.count - olderPrefetchRows - 1)
                } == true
                : minimum.map { $0 <= olderPrefetchRows } == true
            if olderNear {
                requestOlderPage()
            }
            let newerNear = bottomAligned
                ? minimum.map { $0 <= 25 } == true
                : maximum.map { $0 >= max(0, order.count - 25) } == true
            if newerNear {
                requestNewerPage()
            }
        }

        func collectionView(_ collectionView: UICollectionView,
                            cancelPrefetchingForItemsAt indexPaths: [IndexPath]) {}

        func collectionView(_ collectionView: UICollectionView,
                            willDisplay cell: UICollectionViewCell,
                            forItemAt indexPath: IndexPath) {}

        private func requestOlderPageIfNearStart() {
            guard !olderRequestInFlight,
                  !olderPageAwaitingApply,
                  !olderRunwayCheckPending,
                  let collection else { return }
            let indices = collection.indexPathsForVisibleItems.map(\.item)
            let near = bottomAligned
                ? indices.max().map {
                    $0 >= max(0, order.count - olderPrefetchRows - 1)
                } == true
                : indices.min().map { $0 <= olderPrefetchRows } == true
            guard near else { return }
            requestOlderPage()
        }

        private func requestOlderPage() {
            guard !olderRequestInFlight,
                  !olderPageAwaitingApply,
                  !olderRunwayCheckPending else { return }
            olderRequestInFlight = true
            olderPageAwaitingApply = true
            DispatchQueue.main.async { [weak self] in
                self?.onApproachingStart?()
            }
        }

        private func requestNewerPage() {
            guard !newerRequestInFlight else { return }
            newerRequestInFlight = true
            DispatchQueue.main.async { [weak self] in
                self?.onApproachingEnd?()
            }
        }

        private func updateBouncePolicy(for scrollView: UIScrollView) {
            let scrollRange = max(
                0,
                scrollView.contentSize.height
                    + scrollView.adjustedContentInset.top
                    + scrollView.adjustedContentInset.bottom
                    - scrollView.bounds.height
            )
            let hasFullSecondScreen = scrollRange >= scrollView.bounds.height
            if scrollView.alwaysBounceVertical != hasFullSecondScreen {
                scrollView.alwaysBounceVertical = hasFullSecondScreen
            }
            if scrollView.bounces != hasFullSecondScreen {
                scrollView.bounces = hasFullSecondScreen
            }
        }

        private func premeasure(_ ids: [Item.ID]) {
            let measured = collection?.bounds.width ?? 0
            let width = measured > 1 ? measured : UIScreen.main.bounds.width
            guard width > 1 else { return }
            let started = CFAbsoluteTimeGetCurrent()
            var measuredCount = 0
            for id in ids where heights[id] == nil {
                guard let item = lookup[id] else { continue }
                heights[id] = measuredHeight(item, width: width)
                measuredCount += 1
            }
            let elapsed = CFAbsoluteTimeGetCurrent() - started
            if measuredCount > 0, elapsed > 0.012 {
                ChatScrollDiag.shared.note(
                    "行高预测量 \(measuredCount) 行 \(Int(elapsed * 1_000))ms"
                )
            }
        }

        private func measuredHeight(_ item: Item, width: CGFloat) -> CGFloat {
            let host = measurementHost
            host.rootView = AnyView(
                row(item)
                    .frame(width: width)
                    .padding(.vertical, nativeStaticRowDrawingBleed)
            )
            host.view.frame = CGRect(x: 0, y: 0, width: width, height: 240)
            host.view.setNeedsLayout()
            host.view.layoutIfNeeded()
            let size = host.sizeThatFits(
                in: CGSize(width: width, height: .greatestFiniteMagnitude)
            )
            return max(1, ceil(size.height.isFinite ? size.height : 240))
        }

        func rootView(for item: Item) -> AnyView? {
            AnyView(
                row(item)
                    .frame(maxWidth: .infinity, alignment: .top)
                    .padding(.vertical, nativeStaticRowDrawingBleed)
            )
        }

        private func flush() {
            guard let pending else { return }
            self.pending = nil
            apply(pending, animated: false)
        }
    }
}
