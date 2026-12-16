import SwiftUI
import UIKit

private final class ChatRefreshControl: UIRefreshControl {
    private let trackLayer = CAShapeLayer()
    private let progressLayer = CAShapeLayer()
    private let orbitLayer = CAShapeLayer()
    private let coreLayer = CAShapeLayer()
    private var dark = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        tintColor = .clear
        attributedTitle = nil
        for item in [trackLayer, progressLayer, orbitLayer, coreLayer] {
            item.fillColor = UIColor.clear.cgColor
            layer.addSublayer(item)
        }
        trackLayer.lineWidth = 0.8
        progressLayer.lineWidth = 1.6
        orbitLayer.lineWidth = 2.1
        progressLayer.lineCap = .round
        orbitLayer.lineCap = .round
        coreLayer.fillColor = UIColor(
            red: 0.25,
            green: 0.84,
            blue: 0.53,
            alpha: 0.90
        ).cgColor
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        subviews.forEach { $0.alpha = 0 }
        let side = max(1, min(30, min(bounds.width, bounds.height)))
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let frame = CGRect(
            x: center.x - side / 2,
            y: center.y - side / 2,
            width: side,
            height: side
        )
        let radius = max(1, side / 2 - 4)
        let circle = UIBezierPath(
            arcCenter: CGPoint(x: side / 2, y: side / 2),
            radius: radius,
            startAngle: -.pi / 2,
            endAngle: .pi * 1.5,
            clockwise: true
        )
        for item in [trackLayer, progressLayer, orbitLayer] {
            item.frame = frame
            item.path = circle.cgPath
        }
        coreLayer.frame = frame
        coreLayer.path = UIBezierPath(
            ovalIn: CGRect(
                x: side / 2 - 1.7,
                y: side / 2 - 1.7,
                width: 3.4,
                height: 3.4
            )
        ).cgPath
        apply(dark: dark)
    }

    func apply(dark: Bool) {
        self.dark = dark
        trackLayer.strokeColor = UIColor(
            white: dark ? 1 : 0,
            alpha: dark ? 0.13 : 0.075
        ).cgColor
        progressLayer.strokeColor = UIColor(
            red: 0.31,
            green: 0.86,
            blue: 0.55,
            alpha: dark ? 0.52 : 0.38
        ).cgColor
        orbitLayer.strokeColor = UIColor(
            red: 0.38,
            green: 0.94,
            blue: 0.62,
            alpha: dark ? 0.98 : 0.88
        ).cgColor
    }

    func update(progress: CGFloat) {
        let p = min(1, max(0, progress))
        progressLayer.strokeEnd = 0.14 + p * 0.86
        progressLayer.opacity = Float(0.35 + p * 0.65)
        orbitLayer.opacity = Float(0.72 + p * 0.28)
    }

    override func beginRefreshing() {
        super.beginRefreshing()
        progressLayer.strokeEnd = 1
        progressLayer.opacity = 1
        orbitLayer.strokeEnd = 0.72
        orbitLayer.opacity = 1
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = 0
        spin.toValue = CGFloat.pi * 2
        spin.duration = 1.05
        spin.repeatCount = .infinity
        spin.timingFunction = CAMediaTimingFunction(name: .linear)
        orbitLayer.add(spin, forKey: "xingyan.refresh.spin")
    }

    override func endRefreshing() {
        orbitLayer.removeAnimation(forKey: "xingyan.refresh.spin")
        orbitLayer.strokeEnd = 0.72
        orbitLayer.opacity = 0.72
        progressLayer.strokeEnd = 0.14
        progressLayer.opacity = 0.35
        super.endRefreshing()
    }
}

final class NativeChatListScrollRegistry {
    static let shared = NativeChatListScrollRegistry()
    weak var chats: UIScrollView?
}

private enum NativeChatCellIdentifier {
    static let nativeRow = "NativeChatRowCell"
    static let hostingRow = "NativeChatHostingCell"
}

private enum NativeChatSwipeGlyph {
    static func image(_ symbol: String,
                      ink: UIColor,
                      ringAlpha: CGFloat) -> UIImage? {
        guard let source = UIImage(systemName: symbol)?
            .withTintColor(ink, renderingMode: .alwaysOriginal) else {
            return nil
        }
        let side: CGFloat = 25
        let format = UIGraphicsImageRendererFormat()
        format.scale = 0
        format.opaque = false
        return UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { _ in
            let ring = UIBezierPath(
                ovalIn: CGRect(x: 1.4, y: 1.4,
                               width: side - 2.8,
                               height: side - 2.8)
            )
            ink.withAlphaComponent(ringAlpha).setStroke()
            ring.lineWidth = 0.8
            ring.stroke()
            let maxSide: CGFloat = 14.5
            let ratio = min(maxSide / max(1, source.size.width),
                            maxSide / max(1, source.size.height))
            let size = CGSize(
                width: source.size.width * ratio,
                height: source.size.height * ratio
            )
            source.draw(in: CGRect(
                x: (side - size.width) / 2,
                y: (side - size.height) / 2,
                width: size.width,
                height: size.height
            ))
        }
    }
}

func nativeChatSwipeText(_ zh: String, _ en: String, _ ru: String) -> String {
    if Lang.isRussian { return ru }
    if Lang.isEnglish { return en }
    return zh
}

private func presentNativeChatDeleteConfirmation(
    from view: UIView?,
    onCancel: @escaping () -> Void,
    onConfirm: @escaping () -> Void
) {
    guard let view,
          var presenter = view.window?.rootViewController else {
        onCancel()
        return
    }
    while let presented = presenter.presentedViewController {
        presenter = presented
    }
    SystemHaptics.warning()
    let alert = UIAlertController(
        title: Tr("删除这个会话？"),
        message: Tr("删除后，这个会话会从你的列表中移除。"),
        preferredStyle: .alert
    )
    alert.addAction(UIAlertAction(
        title: Tr("取消"),
        style: .cancel
    ) { _ in
        onCancel()
    })
    alert.addAction(UIAlertAction(
        title: Tr("确认删除"),
        style: .destructive
    ) { _ in
        onConfirm()
    })
    presenter.present(alert, animated: true)
}

/// 会话页使用 UITableView 的系统 edit action。UITableView 的滑动识别比
/// 自定义 collection cell 更稳定，点击、高亮、预取和行高仍使用原生列表实现。
struct NativeChatList<Item: Identifiable & Equatable, Row: View>: UIViewControllerRepresentable
where Item.ID: Hashable {
    let items: [Item]
    let revision: Int
    let dark: Bool
    let height: (Item) -> CGFloat
    let nativeRow: ((Item) -> NativeChatRowConfiguration?)?
    let onOffsetChange: (CGFloat) -> Void
    let onZoneChange: (Int) -> Void
    let onApproachingStart: () -> Void
    let onApproachingEnd: () -> Void
    let onRefresh: () -> Void
    let allowInsertionDuringScroll: Bool
    @ViewBuilder let row: (Item) -> Row

    func makeCoordinator() -> Coordinator {
        Coordinator(dark: dark,
                    onOffsetChange: onOffsetChange,
                    onZoneChange: onZoneChange,
                    onApproachingStart: onApproachingStart,
                    onApproachingEnd: onApproachingEnd,
                    onRefresh: onRefresh,
                    allowInsertionDuringScroll: allowInsertionDuringScroll,
                    height: height,
                    nativeRow: nativeRow,
                    row: row)
    }

    func makeUIViewController(context: Context) -> UITableViewController {
        let controller = UITableViewController(style: .plain)
        controller.view.backgroundColor = .clear
        let table = controller.tableView!
        table.backgroundColor = .clear
        table.overrideUserInterfaceStyle = dark ? .dark : .light
        table.alpha = 0
        table.separatorStyle = .none
        table.rowHeight = NativeChatRowMetrics.rowHeight
        table.estimatedRowHeight = 0
        table.alwaysBounceVertical = false
        table.bounces = false
        table.alwaysBounceHorizontal = false
        table.showsVerticalScrollIndicator = true
        table.contentInsetAdjustmentBehavior = .never
        table.keyboardDismissMode = .interactive
        table.scrollsToTop = true
        table.allowsSelection = true
        table.allowsSelectionDuringEditing = false
        table.allowsMultipleSelection = false
        table.sectionHeaderTopPadding = 0
        if #available(iOS 26.0, *) {
            table.topEdgeEffect.style = .hard
            table.topEdgeEffect.isHidden = true
            table.bottomEdgeEffect.style = .hard
            table.bottomEdgeEffect.isHidden = true
        }
        NativeChatListScrollRegistry.shared.chats = table
        table.delegate = context.coordinator
        table.prefetchDataSource = context.coordinator
        table.register(NativeChatRowCell.self,
                       forCellReuseIdentifier: NativeChatCellIdentifier.nativeRow)
        table.register(UITableViewCell.self,
                       forCellReuseIdentifier: NativeChatCellIdentifier.hostingRow)

        let dataSource = UITableViewDiffableDataSource<Int, Item.ID>(
            tableView: table
        ) { tableView, indexPath, id in
            let coordinator = context.coordinator
            if let entry = coordinator.lookup[id],
               let configuration = coordinator.nativeRow?(entry) {
                let cell = tableView.dequeueReusableCell(
                    withIdentifier: NativeChatCellIdentifier.nativeRow,
                    for: indexPath
                ) as! NativeChatRowCell
                UIView.performWithoutAnimation {
                    cell.configure(configuration)
                }
                return cell
            }
            let cell = tableView.dequeueReusableCell(
                withIdentifier: NativeChatCellIdentifier.hostingRow,
                for: indexPath
            )
            cell.backgroundColor = .clear
            cell.contentView.backgroundColor = .clear
            cell.selectionStyle = .none
            if let entry = coordinator.lookup[id] {
                cell.contentConfiguration = UIHostingConfiguration {
                    coordinator.row(entry)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .margins(.all, 0)
                .background(.clear)
            }
            return cell
        }
        context.coordinator.dataSource = dataSource
        context.coordinator.table = table
        context.coordinator.itemsRevision = revision
        context.coordinator.apply(items, animated: false)
        return controller
    }

    func updateUIViewController(_ controller: UITableViewController,
                                context: Context) {
        context.coordinator.row = row
        context.coordinator.height = height
        context.coordinator.nativeRow = nativeRow
        controller.tableView.overrideUserInterfaceStyle = dark ? .dark : .light
        if context.coordinator.dark != dark {
            context.coordinator.dark = dark
            UIView.performWithoutAnimation {
                context.coordinator.refreshVisibleRowsAfterThemeChange()
                (controller.tableView.refreshControl as? ChatRefreshControl)?
                    .apply(dark: dark)
            }
        }
        if context.coordinator.itemsRevision != revision {
            context.coordinator.itemsRevision = revision
            context.coordinator.apply(items, animated: false)
        }
        context.coordinator.onOffsetChange = onOffsetChange
        context.coordinator.onZoneChange = onZoneChange
        context.coordinator.onApproachingStart = onApproachingStart
        context.coordinator.onApproachingEnd = onApproachingEnd
        context.coordinator.onRefresh = onRefresh
        context.coordinator.allowInsertionDuringScroll = allowInsertionDuringScroll
        if #available(iOS 26.0, *) {
            controller.tableView.topEdgeEffect.style = .hard
            controller.tableView.topEdgeEffect.isHidden = true
            controller.tableView.bottomEdgeEffect.style = .hard
            controller.tableView.bottomEdgeEffect.isHidden = true
        }
        context.coordinator.scheduleScrollPrewarm(
            on: controller.tableView
        )
    }

    final class Coordinator: NSObject,
                             UITableViewDelegate,
                             UITableViewDataSourcePrefetching {
        var dark: Bool
        var lookup: [Item.ID: Item] = [:]
        var row: (Item) -> Row
        var height: (Item) -> CGFloat
        var nativeRow: ((Item) -> NativeChatRowConfiguration?)?
        var itemsRevision = -1
        var onOffsetChange: (CGFloat) -> Void
        var onZoneChange: (Int) -> Void
        var onApproachingStart: () -> Void
        var onApproachingEnd: () -> Void
        var onRefresh: () -> Void
        var allowInsertionDuringScroll: Bool
        weak var table: UITableView?
        var dataSource: UITableViewDiffableDataSource<Int, Item.ID>?
        private var order: [Item.ID] = []
        private var lastZone = -1
        private var pendingZone = 0
        private var zoneFlushScheduled = false
        private var lastReportedTopState: CGFloat = -1
        private var pendingItems: [Item]?
        private var applyGeneration = 0
        private var endRequestInFlight = false
        private var startRequestInFlight = false
        private var lastRefreshProgress: CGFloat = 0
        private var appliedItemCount = 0
        private var hasCompletedInitialApply = false
        private var heightCache: [Item.ID: CGFloat] = [:]
        private var heightCacheWidth: CGFloat = 0
        private var layoutObservers: [NSObjectProtocol] = []
        init(dark: Bool,
             onOffsetChange: @escaping (CGFloat) -> Void,
             onZoneChange: @escaping (Int) -> Void,
             onApproachingStart: @escaping () -> Void,
             onApproachingEnd: @escaping () -> Void,
             onRefresh: @escaping () -> Void,
             allowInsertionDuringScroll: Bool,
             height: @escaping (Item) -> CGFloat,
             nativeRow: ((Item) -> NativeChatRowConfiguration?)?,
             row: @escaping (Item) -> Row) {
            self.dark = dark
            self.onOffsetChange = onOffsetChange
            self.onZoneChange = onZoneChange
            self.onApproachingStart = onApproachingStart
            self.onApproachingEnd = onApproachingEnd
            self.onRefresh = onRefresh
            self.allowInsertionDuringScroll = allowInsertionDuringScroll
            self.height = height
            self.nativeRow = nativeRow
            self.row = row
            super.init()
            let center = NotificationCenter.default
            for name in [UIContentSizeCategory.didChangeNotification,
                         Notification.Name.chrisUIPrefsChanged] {
                layoutObservers.append(center.addObserver(
                    forName: name,
                    object: nil,
                    queue: .main
                ) { [weak self] _ in
                    self?.refreshMetrics()
                })
            }
            layoutObservers.append(center.addObserver(
                forName: UIApplication.didBecomeActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                self?.refreshAfterForeground()
            })
        }

        deinit {
            let center = NotificationCenter.default
            layoutObservers.forEach { center.removeObserver($0) }
        }

        private func refreshAfterForeground() {
            guard let table, let dataSource else { return }
            DispatchQueue.main.async { [weak self, weak table] in
                guard let self, let table, self.table === table else { return }
                self.flushPendingItems()
                table.layoutIfNeeded()
                let previousOffset = table.contentOffset
                let visible = table.indexPathsForVisibleRows ?? []
                var snapshot = dataSource.snapshot()
                let ids = visible.isEmpty
                    ? snapshot.itemIdentifiers
                    : visible.compactMap { dataSource.itemIdentifier(for: $0) }
                guard !ids.isEmpty else { return }
                snapshot.reloadItems(ids)
                dataSource.apply(snapshot, animatingDifferences: false) {
                    table.layoutIfNeeded()
                    table.setContentOffset(previousOffset, animated: false)
                }
            }
        }

        func apply(_ next: [Item], animated: Bool) {
            guard let dataSource, let table else { return }
            var next = next
            let nextIDs = next.map(\.id)
            if Set(nextIDs).count != nextIDs.count {
                var seen = Set<Item.ID>()
                next = next.filter { seen.insert($0.id).inserted }
            }
            let isScrolling = table.isDragging || table.isTracking || table.isDecelerating
            if !order.isEmpty, isScrolling {
                let oldCount = order.count
                let sameBoundaries = next.count >= oldCount
                    && next.first?.id == order.first
                    && next[oldCount - 1].id == order[oldCount - 1]
                if allowInsertionDuringScroll,
                   next.count == oldCount,
                   prependWindowDuringScroll(next) {
                    return
                }
                if allowInsertionDuringScroll,
                   next.count == oldCount,
                   slideWindowDuringScroll(next) {
                    return
                }
                if next.count == oldCount {
                    /* 滚动期间不为未变化的 13k+ 行做全量相等比较。
                       可见行状态变化在手指停止后统一 flush。 */
                    pendingItems = next
                    return
                }
                if allowInsertionDuringScroll,
                   next.count > oldCount,
                   sameBoundaries,
                   appendPureTail(next, from: oldCount, keepPending: true) {
                    return
                }
                pendingItems = next
                return
            }
            let nextOrder = next.map(\.id)
            let isPureAppend = !order.isEmpty
                && next.count > order.count
                && next.prefix(order.count).allSatisfy { lookup[$0.id] == $0 }
            if isPureAppend {
                _ = appendPureTail(next, from: order.count, keepPending: false)
                return
            }
            let nextLookup = Dictionary(
                next.map { ($0.id, $0) },
                uniquingKeysWith: { _, latest in latest }
            )
            if nextOrder == order && next.allSatisfy({ lookup[$0.id] == $0 }) {
                pendingItems = nil
                return
            }
            let reload = next.compactMap { item -> Item.ID? in
                guard let old = lookup[item.id] else { return nil }
                return old == item ? nil : item.id
            }
            /* Most updates only change text, badges, presence or unread state.
               Reapplying a diffable snapshot for those updates can make an
               otherwise fixed row hop for one frame. Reconfigure visible
               rows in place instead; the order never leaves this transaction. */
            if nextOrder == order {
                pendingItems = nil
                for id in reload {
                    heightCache.removeValue(forKey: id)
                }
                lookup = nextLookup
                refreshVisibleRows(ids: Set(reload))
                return
            }
            var commonPrefix = 0
            while commonPrefix < order.count,
                  commonPrefix < nextOrder.count,
                  order[commonPrefix] == nextOrder[commonPrefix] {
                commonPrefix += 1
            }
            let offsetAdjustment: CGFloat
            if commonPrefix < order.count,
               commonPrefix < nextOrder.count,
               let oldIDPosition = nextOrder.firstIndex(of: order[commonPrefix]),
               oldIDPosition > commonPrefix {
                offsetAdjustment = nextOrder[commonPrefix..<oldIDPosition].reduce(CGFloat(0)) {
                    partial, id in
                    partial + (nextLookup[id].map { height($0) } ?? 0)
                }
            } else if commonPrefix < order.count,
                      commonPrefix < nextOrder.count,
                      let newIDPosition = order.firstIndex(of: nextOrder[commonPrefix]),
                      newIDPosition > commonPrefix {
                offsetAdjustment = -order[commonPrefix..<newIDPosition].reduce(CGFloat(0)) {
                    partial, id in
                    partial + (lookup[id].map { height($0) } ?? 0)
                }
            } else {
                offsetAdjustment = 0
            }
            for id in reload {
                heightCache.removeValue(forKey: id)
            }
            let previousOffset = table.contentOffset
            let minimumYBeforeApply = -table.adjustedContentInset.top
            let keepsTopAnchor = previousOffset.y <= minimumYBeforeApply + 2
            let visibleAnchor = visibleOrderAnchor(in: table, dataSource: dataSource)
            applyGeneration += 1
            let generation = applyGeneration
            lookup = nextLookup

            var snapshot = NSDiffableDataSourceSnapshot<Int, Item.ID>()
            snapshot.appendSections([0])
            snapshot.appendItems(nextOrder, toSection: 0)
            if !reload.isEmpty {
                snapshot.reloadItems(reload)
            }
            order = nextOrder
            appliedItemCount = nextOrder.count
            endRequestInFlight = false
            pendingItems = nil
            let applyCompletion: () -> Void = { [weak self, weak table] in
                guard let self, let table else { return }
                guard generation == self.applyGeneration,
                      self.table === table else { return }
                table.layoutIfNeeded()
                self.revealInitialTableIfNeeded(table)
                self.prefetchEndRunwayIfNeeded(table)
                self.restoreViewport(
                    previousOffset: previousOffset,
                    keepsTopAnchor: keepsTopAnchor,
                    visibleAnchor: visibleAnchor,
                    offsetAdjustment: offsetAdjustment
                )
                self.scheduleScrollPrewarm(on: table)
            }
            UIView.performWithoutAnimation {
                dataSource.apply(snapshot, animatingDifferences: animated) {
                    applyCompletion()
                }
                if !animated {
                    table.layoutIfNeeded()
                    applyCompletion()
                }
            }
        }

        private func restoreViewport(
            previousOffset: CGPoint,
            keepsTopAnchor: Bool,
            visibleAnchor: (id: Item.ID, offset: CGFloat)?,
            offsetAdjustment: CGFloat
        ) {
            guard let table, let dataSource,
                  !table.isTracking,
                  !table.isDragging,
                  !table.isDecelerating else { return }
            let minimumY = -table.adjustedContentInset.top
            let maximumY = max(
                minimumY,
                table.contentSize.height - table.bounds.height
                    + table.adjustedContentInset.bottom
            )
            var target = previousOffset
            if keepsTopAnchor {
                target.y = minimumY
            } else if let visibleAnchor,
                      let indexPath = dataSource.indexPath(for: visibleAnchor.id) {
                table.layoutIfNeeded()
                target.y = table.rectForRow(at: indexPath).minY
                    - visibleAnchor.offset
            } else {
                target.y += offsetAdjustment
            }
            target.y = min(max(target.y, minimumY), maximumY)
            if abs(table.contentOffset.y - target.y) > 0.25
                || abs(table.contentOffset.x - target.x) > 0.25 {
                table.setContentOffset(target, animated: false)
            }
        }

        private func refreshVisibleRows(ids: Set<Item.ID>) {
            guard !ids.isEmpty, let table, let dataSource else { return }
            let previousOffset = table.contentOffset
            UIView.performWithoutAnimation {
                for indexPath in table.indexPathsForVisibleRows ?? [] {
                    guard let id = dataSource.itemIdentifier(for: indexPath),
                          ids.contains(id),
                          let entry = lookup[id],
                          let cell = table.cellForRow(at: indexPath) else {
                        continue
                    }
                    if let nativeCell = cell as? NativeChatRowCell,
                       let configuration = nativeRow?(entry) {
                        nativeCell.configure(configuration)
                        nativeCell.layoutIfNeeded()
                    } else {
                        cell.contentConfiguration = UIHostingConfiguration {
                            row(entry)
                                .frame(maxWidth: .infinity,
                                       alignment: .leading)
                        }
                        .margins(.all, 0)
                        .background(.clear)
                    }
                }
                table.layoutIfNeeded()
                if table.contentOffset != previousOffset {
                    table.setContentOffset(previousOffset, animated: false)
                }
            }
        }

        /// Keep the conversation row the user is actually looking at fixed
        /// while rows above it are inserted or reordered. Anchoring the common
        /// prefix is correct mathematically but can be far outside the viewport
        /// and lets layout/polish differences accumulate into a visible hop.
        private func visibleOrderAnchor(
            in table: UITableView,
            dataSource: UITableViewDiffableDataSource<Int, Item.ID>
        ) -> (id: Item.ID, offset: CGFloat)? {
            let visible = (table.indexPathsForVisibleRows ?? []).sorted()
            guard let indexPath = visible.first(where: { $0.row >= 2 }),
                  let id = dataSource.itemIdentifier(for: indexPath) else {
                return nil
            }
            let offset = table.rectForRow(at: indexPath).minY
                - table.contentOffset.y
            return (id, offset)
        }

        @discardableResult
        private func appendPureTail(_ next: [Item],
                                    from start: Int,
                                    keepPending: Bool) -> Bool {
            guard start >= 0, start < next.count,
                  let dataSource, let table else { return false }
            let added = Array(next[start...])
            let addedIDs = added.map(\.id)
            let previousOffset = table.contentOffset
            let minimumYBeforeApply = -table.adjustedContentInset.top
            let keepsTopAnchor = previousOffset.y <= minimumYBeforeApply + 2
            for item in added { lookup[item.id] = item }
            order.append(contentsOf: addedIDs)
            appliedItemCount = order.count
            endRequestInFlight = false
            pendingItems = keepPending ? next : nil
            applyGeneration += 1
            let generation = applyGeneration
            var snapshot = dataSource.snapshot()
            snapshot.appendItems(addedIDs, toSection: 0)
            dataSource.apply(snapshot, animatingDifferences: false) { [weak self, weak table] in
                guard let self, let table else { return }
                guard generation == self.applyGeneration,
                      self.table === table else { return }
                table.layoutIfNeeded()
                self.revealInitialTableIfNeeded(table)
                self.prefetchEndRunwayIfNeeded(table)
                guard !table.isTracking,
                      !table.isDragging,
                      !table.isDecelerating else { return }
                let minimumY = -table.adjustedContentInset.top
                let maximumY = max(
                    minimumY,
                    table.contentSize.height - table.bounds.height
                        + table.adjustedContentInset.bottom
                )
                var target = previousOffset
                target.y = keepsTopAnchor ? minimumY : previousOffset.y
                target.y = min(max(target.y, minimumY), maximumY)
                table.setContentOffset(target, animated: false)
                self.scheduleScrollPrewarm(on: table)
            }
            return true
        }

        func scheduleScrollPrewarm(on table: UITableView) {
            let first = order.first.map { String(describing: $0) } ?? ""
            NativeScrollPrewarmer.schedule(
                table,
                fingerprint: "chat:\(order.count):\(first):\(dark)",
                runway: { [weak self, weak table] in
                    guard let self, let table else { return }
                    self.warmAvatarRunway(in: table)
                }
            )
        }

        private func warmAvatarRunway(in table: UITableView) {
            guard !order.isEmpty else { return }
            let visible = table.indexPathsForVisibleRows ?? []
            let first = max(0, visible.first?.row ?? 0)
            let lastVisible = visible.last?.row ?? first
            let last = min(
                order.count - 1,
                max(first, lastVisible) + 14
            )
            guard first <= last else { return }
            let paths = (first...last).map {
                IndexPath(row: $0, section: 0)
            }
            tableView(table, prefetchRowsAt: paths)
        }

        @discardableResult
        private func prependWindowDuringScroll(_ next: [Item]) -> Bool {
            guard next.count == order.count,
                  let oldFirst = order.first,
                  let insertedCount = next.firstIndex(where: { $0.id == oldFirst }),
                  insertedCount > 0,
                  let dataSource,
                  let table else { return false }

            let nextOrder = next.map(\.id)
            let retainedCount = nextOrder.count - insertedCount
            guard retainedCount > 0,
                  nextOrder[insertedCount...].elementsEqual(order.prefix(retainedCount))
            else { return false }

            let added = Array(next.prefix(insertedCount))
            let addedIDs = added.map(\.id)
            let removedIDs = Array(order.suffix(insertedCount))
            let retainedFirst = nextOrder[insertedCount]
            let visibleRow = table.indexPathsForVisibleRows?.min()
            let visibleID = visibleRow.flatMap { dataSource.itemIdentifier(for: $0) }
            let visibleDelta = visibleRow.map {
                table.rectForRow(at: $0).minY - table.contentOffset.y
            }
            let previousOffset = table.contentOffset
            for id in removedIDs { lookup.removeValue(forKey: id) }
            for item in added { lookup[item.id] = item }
            order = nextOrder
            appliedItemCount = order.count
            endRequestInFlight = false
            pendingItems = nil
            applyGeneration += 1
            let generation = applyGeneration

            var snapshot = dataSource.snapshot()
            snapshot.insertItems(addedIDs, beforeItem: retainedFirst)
            snapshot.deleteItems(removedIDs)
            dataSource.apply(snapshot, animatingDifferences: false) {
                [weak self, weak table] in
                guard let self, let table,
                      generation == self.applyGeneration,
                      self.table === table else { return }
                table.layoutIfNeeded()
                self.revealInitialTableIfNeeded(table)
                self.prefetchEndRunwayIfNeeded(table)
                if let visibleID, let indexPath = dataSource.indexPath(for: visibleID),
                   let delta = visibleDelta {
                    let targetY = table.rectForRow(at: indexPath).minY - delta
                    table.setContentOffset(
                        CGPoint(x: previousOffset.x, y: targetY),
                        animated: false
                    )
                }
            }
            return true
        }

        @discardableResult
        private func slideWindowDuringScroll(_ next: [Item]) -> Bool {
            guard next.count == order.count,
                  let nextFirst = next.first?.id,
                  nextFirst != order.first,
                  let removedCount = order.firstIndex(of: nextFirst),
                  removedCount > 0,
                  let dataSource,
                  let table else { return false }

            let nextOrder = next.map(\.id)
            let retained = order[removedCount...]
            guard nextOrder.count >= retained.count,
                  nextOrder.prefix(retained.count).elementsEqual(retained) else {
                return false
            }
            let removedIDs = Array(order.prefix(removedCount))
            let addedIDs = Array(nextOrder.suffix(removedCount))
            let added = Array(next.suffix(removedCount))
            guard !addedIDs.isEmpty else { return false }

            let visibleRow = table.indexPathsForVisibleRows?.min()
            let visibleID = visibleRow.flatMap { dataSource.itemIdentifier(for: $0) }
            let visibleDelta = visibleRow.map {
                table.rectForRow(at: $0).minY - table.contentOffset.y
            }
            let previousOffset = table.contentOffset
            for id in removedIDs { lookup.removeValue(forKey: id) }
            for item in added { lookup[item.id] = item }
            order = nextOrder
            appliedItemCount = order.count
            endRequestInFlight = false
            pendingItems = nil
            applyGeneration += 1
            let generation = applyGeneration

            var snapshot = dataSource.snapshot()
            snapshot.deleteItems(removedIDs)
            snapshot.appendItems(addedIDs, toSection: 0)
            dataSource.apply(snapshot, animatingDifferences: false) {
                [weak self, weak table] in
                guard let self, let table,
                      generation == self.applyGeneration,
                      self.table === table else { return }
                table.layoutIfNeeded()
                self.revealInitialTableIfNeeded(table)
                self.prefetchEndRunwayIfNeeded(table)
                if let visibleID, let indexPath = dataSource.indexPath(for: visibleID),
                   let delta = visibleDelta {
                    let targetY = table.rectForRow(at: indexPath).minY - delta
                    table.setContentOffset(
                        CGPoint(x: previousOffset.x, y: targetY),
                        animated: false
                    )
                }
            }
            return true
        }

        private func revealInitialTableIfNeeded(_ table: UITableView) {
            guard !hasCompletedInitialApply else { return }
            hasCompletedInitialApply = true
            UIView.performWithoutAnimation {
                if table.refreshControl == nil {
                    let refresh = ChatRefreshControl(frame: .zero)
                    refresh.apply(dark: dark)
                    refresh.addTarget(self,
                                      action: #selector(refreshPulled(_:)),
                                      for: .valueChanged)
                    table.refreshControl = refresh
                }
                table.alpha = 1
            }
        }

        func tableView(_ tableView: UITableView,
                       heightForRowAt indexPath: IndexPath) -> CGFloat {
            let resolvedId = dataSource?.itemIdentifier(for: indexPath)
            let fallbackId = indexPath.row >= 0 && indexPath.row < order.count
                ? order[indexPath.row] : nil
            guard let id = resolvedId ?? fallbackId,
                  let item = lookup[id] else { return 1 }
            let width = max(1, tableView.bounds.width)
            if abs(width - heightCacheWidth) > 0.5 {
                heightCacheWidth = width
                heightCache.removeAll(keepingCapacity: true)
            }
            if let cached = heightCache[id] { return cached }
            let measured = max(1, height(item))
            heightCache[id] = measured
            return measured
        }

        @objc func refreshPulled(_ sender: UIRefreshControl) {
            onRefresh()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                sender.endRefreshing()
            }
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            updateBouncePolicy(for: scrollView)
            let y = scrollView.contentOffset.y
            let pullDistance = max(
                0,
                -(y + scrollView.adjustedContentInset.top)
            )
            let refreshProgress = min(1, pullDistance / 72)
            if abs(refreshProgress - lastRefreshProgress) >= 0.01
                || (refreshProgress == 0 && lastRefreshProgress != 0) {
                lastRefreshProgress = refreshProgress
                (scrollView as? UITableView).flatMap {
                    $0.refreshControl as? ChatRefreshControl
                }?.update(progress: refreshProgress)
            }
            let topState: CGFloat = y > 8 ? 1 : 0
            if topState != lastReportedTopState {
                lastReportedTopState = topState
                onOffsetChange(max(0, y))
            }
            let remaining = scrollView.contentSize.height
                - scrollView.bounds.height
                - y
                + scrollView.adjustedContentInset.bottom
            let fromTop = y + scrollView.adjustedContentInset.top
            /* 会话列表按“一页跑道”提前补下一页。触发点保持两屏半左右，
               让 320 行夹具在用户接近尾部前完成追加；endRequestInFlight
               保证同一时间最多只有一个下一页请求，不会插两页。 */
            if !startRequestInFlight,
               !order.isEmpty,
               (scrollView.isDragging || scrollView.isDecelerating),
               fromTop < max(1_600, scrollView.bounds.height * 1.5) {
                startRequestInFlight = true
                DispatchQueue.main.async { [weak self] in
                    self?.onApproachingStart()
                }
            }
            prefetchEndRunwayIfNeeded(scrollView)
            let zone: Int
            if y < 1 { zone = 0 }
            else if y <= 8 { zone = 1 }
            else if y <= 14 { zone = 2 }
            else { zone = 3 }
            guard zone != lastZone else { return }
            lastZone = zone
            pendingZone = zone
            guard !zoneFlushScheduled else { return }
            zoneFlushScheduled = true
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.zoneFlushScheduled = false
                self.onZoneChange(self.pendingZone)
            }
        }

        private func prefetchEndRunwayIfNeeded(_ scrollView: UIScrollView) {
            guard !endRequestInFlight, !order.isEmpty else { return }
            let remaining = scrollView.contentSize.height
                - scrollView.bounds.height
                - scrollView.contentOffset.y
                + scrollView.adjustedContentInset.bottom
            let prefetchLead = max(4_200, scrollView.bounds.height * 3.5)
            guard remaining < prefetchLead else { return }
            endRequestInFlight = true
            DispatchQueue.main.async { [weak self] in
                self?.onApproachingEnd()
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

        func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            updateBouncePolicy(for: scrollView)
            lastReportedTopState = scrollView.contentOffset.y > 8 ? 1 : 0
            // A no-op end request can leave this latch set when the caller is
            // processing a stale SwiftUI snapshot. Every new physical gesture
            // must get one fresh runway opportunity; otherwise the list stops
            // permanently at an arbitrary loaded boundary.
            endRequestInFlight = false
            startRequestInFlight = false
            applyGeneration += 1
        }

        func scrollViewDidEndDragging(_ scrollView: UIScrollView,
                                      willDecelerate decelerate: Bool) {
            if !decelerate {
                endRequestInFlight = false
                startRequestInFlight = false
                flushPendingItems()
            }
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            endRequestInFlight = false
            startRequestInFlight = false
            flushPendingItems()
        }

        func tableView(_ tableView: UITableView,
                       didSelectRowAt indexPath: IndexPath) {
            tableView.deselectRow(at: indexPath, animated: false)
            guard let id = dataSource?.itemIdentifier(for: indexPath),
                  let entry = lookup[id],
                  let configuration = nativeRow?(entry) else { return }
            if let cell = tableView.cellForRow(at: indexPath) as? NativeChatRowCell,
               cell.openFromSelection() {
                return
            }
            configuration.onOpen()
        }

        func tableView(_ tableView: UITableView,
                       willSelectRowAt indexPath: IndexPath) -> IndexPath? {
            if let cell = tableView.cellForRow(at: indexPath), cell.isEditing {
                cell.setEditing(false, animated: true)
                return nil
            }

            let pan = tableView.panGestureRecognizer
            let translation = pan.translation(in: tableView)
            let velocity = pan.velocity(in: tableView)
            let movedHorizontally = abs(translation.x) >= 6
                && abs(translation.x) >= abs(translation.y) * 1.15
            let flickedHorizontally = abs(velocity.x) >= 60
                && abs(velocity.x) >= abs(velocity.y) * 1.15
            guard !movedHorizontally, !flickedHorizontally else {
                return nil
            }
            return indexPath
        }

        func tableView(_ tableView: UITableView,
                       prefetchRowsAt indexPaths: [IndexPath]) {
            for indexPath in indexPaths {
                guard let id = dataSource?.itemIdentifier(for: indexPath),
                      let entry = lookup[id],
                      let configuration = nativeRow?(entry) else { continue }
                NativeChatAvatarPrefetcher.prefetch(configuration)
            }
        }

        func tableView(_ tableView: UITableView,
                       cancelPrefetchingForRowsAt indexPaths: [IndexPath]) {}

        func tableView(_ tableView: UITableView,
                       willDisplay cell: UITableViewCell,
                       forRowAt indexPath: IndexPath) {
            UIView.performWithoutAnimation {
                cell.transform = .identity
                cell.contentView.transform = .identity
                cell.layer.removeAllAnimations()
                cell.contentView.layer.removeAllAnimations()
            }
        }

        func tableView(_ tableView: UITableView,
                       didEndDisplaying cell: UITableViewCell,
                       forRowAt indexPath: IndexPath) {
            cell.layer.removeAllAnimations()
            cell.contentView.layer.removeAllAnimations()
        }

        func tableView(
            _ tableView: UITableView,
            trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
        ) -> UISwipeActionsConfiguration? {
            guard let id = dataSource?.itemIdentifier(for: indexPath),
                  let entry = lookup[id],
                  let configuration = nativeRow?(entry) else { return nil }
            var actions: [UIContextualAction] = []
            let deleteAction = UIContextualAction(
                style: .destructive,
                title: nativeChatSwipeText("删除", "Delete", "Удалить")
            ) { [weak tableView] _, _, complete in
                presentNativeChatDeleteConfirmation(
                    from: tableView,
                    onCancel: { complete(false) },
                    onConfirm: {
                        configuration.onDelete()
                        complete(true)
                    }
                )
            }
            deleteAction.image = NativeChatSwipeGlyph.image(
                "trash.fill",
                ink: .white,
                ringAlpha: 0.28
            )
            deleteAction.backgroundColor = UIColor(hex: 0xFF453A)
            actions.append(deleteAction)

            let hideAction = UIContextualAction(
                style: .normal,
                title: nativeChatSwipeText("不显示", "Hide", "Скрыть")
            ) { _, _, complete in
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                configuration.onHide()
                complete(true)
            }
            hideAction.image = NativeChatSwipeGlyph.image(
                "eye.slash.fill",
                ink: .black,
                ringAlpha: 0.18
            )
            hideAction.backgroundColor = UIColor(hex: 0xFFD60A)
            actions.append(hideAction)

            let unreadAction = UIContextualAction(
                style: .normal,
                title: nativeChatSwipeText(
                    configuration.isManuallyUnread
                        ? "取消未读" : "标为未读",
                    configuration.isManuallyUnread
                        ? "Mark read" : "Mark unread",
                    configuration.isManuallyUnread
                        ? "Прочитано" : "Не прочитано"
                )
            ) { _, _, complete in
                UISelectionFeedbackGenerator().selectionChanged()
                if configuration.isManuallyUnread {
                    configuration.onRead()
                } else {
                    configuration.onUnread()
                }
                complete(true)
            }
            unreadAction.image = NativeChatSwipeGlyph.image(
                configuration.isManuallyUnread
                    ? "bell.slash.fill" : "bell.fill",
                ink: .white,
                ringAlpha: 0.30
            )
            unreadAction.backgroundColor = UIColor(hex: 0xB58CFF)
            actions.append(unreadAction)

            let swipe = UISwipeActionsConfiguration(actions: actions)
            swipe.performsFirstActionWithFullSwipe = false
            return swipe
        }

        func tableView(
            _ tableView: UITableView,
            leadingSwipeActionsConfigurationForRowAt indexPath: IndexPath
        ) -> UISwipeActionsConfiguration? {
            // Conversation rows intentionally expose no leading actions.
            nil
        }

        private func refreshMetrics() {
            guard let table, let dataSource else { return }
            NativeChatRowMetrics.invalidateScaleCache()
            heightCache.removeAll(keepingCapacity: true)
            let previousOffset = table.contentOffset
            var snapshot = dataSource.snapshot()
            guard !snapshot.itemIdentifiers.isEmpty else { return }
            snapshot.reloadItems(snapshot.itemIdentifiers)
            dataSource.apply(snapshot, animatingDifferences: false) {
                table.layoutIfNeeded()
                table.setContentOffset(previousOffset, animated: false)
            }
        }

        fileprivate func refreshVisibleRowsAfterThemeChange() {
            guard let table, let dataSource else { return }
            let previousOffset = table.contentOffset
            UIView.performWithoutAnimation {
                for indexPath in table.indexPathsForVisibleRows ?? [] {
                    guard let id = dataSource.itemIdentifier(for: indexPath),
                          let entry = lookup[id],
                          let cell = table.cellForRow(at: indexPath) else {
                        continue
                    }
                    if let nativeCell = cell as? NativeChatRowCell,
                       let configuration = nativeRow?(entry) {
                        // Reconfigure in place. Submitting a UITableView reload
                        // here can race the snapshot/prefetch transaction.
                        nativeCell.configure(configuration)
                        nativeCell.layoutIfNeeded()
                    } else {
                        cell.backgroundColor = .clear
                        cell.contentView.backgroundColor = .clear
                        cell.contentConfiguration = UIHostingConfiguration {
                            row(entry)
                                .frame(maxWidth: .infinity,
                                       alignment: .leading)
                        }
                        .margins(.all, 0)
                        .background(.clear)
                    }
                }
                table.layoutIfNeeded()
                if table.contentOffset != previousOffset {
                    table.setContentOffset(previousOffset, animated: false)
                }
            }
        }

        private func flushPendingItems() {
            guard let pendingItems else { return }
            self.pendingItems = nil
            apply(pendingItems, animated: false)
        }
    }
}
