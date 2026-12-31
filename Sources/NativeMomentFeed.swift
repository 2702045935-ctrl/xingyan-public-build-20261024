import SwiftUI
import UIKit

private let nativeMomentFeedVirtualSourceThreshold = 20_000

private final class NativeMomentViewportBlurView: UIView {
    let effectView = UIVisualEffectView(effect: nil)

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isOpaque = false
        backgroundColor = .clear
        effectView.isUserInteractionEnabled = false
        effectView.isOpaque = false
        effectView.backgroundColor = .clear
        effectView.contentView.isOpaque = false
        effectView.contentView.backgroundColor = .clear
        addSubview(effectView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        effectView.frame = bounds
        CATransaction.commit()
    }

    func apply(effect: UIVisualEffect?, fill: UIColor) {
        effectView.effect = effect
        effectView.contentView.backgroundColor = fill
    }
}

struct MomentFeedHeaderRoot<Content: View>: View {
    let content: Content

    var body: some View {
        ZStack(alignment: .top) {
            content
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea(edges: .top)
    }
}

private final class NativeMomentEmptyFooterView: UIView {
    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        autoresizingMask = [.flexibleWidth]

        label.numberOfLines = 0
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.adjustsFontForContentSizeCategory = true
        label.font = UIFontMetrics(forTextStyle: .body).scaledFont(
            for: .systemFont(ofSize: 15.5, weight: .regular)
        )
        addSubview(label)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setText(_ text: String) {
        label.text = text
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = CGRect(
            x: 30,
            y: 28,
            width: max(0, bounds.width - 60),
            height: max(0, bounds.height - 56)
        )
    }
}

struct NativeMomentFeedItem {
    let id: String
    let moment: Moment
    let dayText: String
    let isFirst: Bool
    let isLast: Bool
}

struct MomentFeedScrollRequest: Equatable {
    let token: UUID
    let momentID: String
}

/// Native scrolling kernel for the Moments timeline. The feed uses one
/// diffable data source for cell reuse, native prefetching, page consumption
/// and the cover header, so no SwiftUI list or on-appear paging path is needed.
struct NativeMomentFeed<Header: View>: UIViewControllerRepresentable {
    let moments: [Moment]
    let revision: Int
    let dark: Bool
    var feedSurface: UIColor? = nil
    var socialSurface: UIColor? = nil
    var feedDivider: UIColor? = nil
    let mineOnly: Bool
    let dayKey: String
    let headerHeight: CGFloat
    let collapseOffset: CGFloat
    let onScrollActive: (Bool) -> Void
    let onCollapseChange: (Bool) -> Void
    let onPullChange: (CGFloat) -> Void
    let onPullEnd: (CGFloat) -> Void
    let onApproachingEnd: () -> Void
    let actions: NativeMomentActions
    let stressText: String?
    let footerText: String?
    let footerWaiting: Bool
    var virtualMomentCount: Int? = nil
    var virtualMomentAt: ((Int) -> Moment?)? = nil
    let dayLabel: (Moment) -> String
    var onVisibleMomentChange: ((Moment) -> Void)? = nil
    var scrollRequest: MomentFeedScrollRequest? = nil
    var emptyStateText: String? = nil
    @ViewBuilder let header: (CGFloat) -> Header

    func makeCoordinator() -> Coordinator {
        Coordinator(
            moments: moments,
            revision: revision,
            dark: dark,
            feedSurface: feedSurface,
            socialSurface: socialSurface,
            feedDivider: feedDivider,
            mineOnly: mineOnly,
            dayKey: dayKey,
            headerHeight: headerHeight,
            collapseOffset: collapseOffset,
            onScrollActive: onScrollActive,
            onCollapseChange: onCollapseChange,
            onPullChange: onPullChange,
            onPullEnd: onPullEnd,
            onApproachingEnd: onApproachingEnd,
            actions: actions,
            stressText: stressText,
            footerText: footerText,
            footerWaiting: footerWaiting,
            virtualMomentCount: virtualMomentCount,
            virtualMomentAt: virtualMomentAt,
            dayLabel: dayLabel,
            onVisibleMomentChange: onVisibleMomentChange,
            emptyStateText: emptyStateText,
            header: header
        )
    }

    func makeUIViewController(context: Context) -> UITableViewController {
        let controller = UITableViewController(style: .plain)
        controller.view.backgroundColor = .clear
        let interfaceStyle: UIUserInterfaceStyle = dark ? .dark : .light
        controller.overrideUserInterfaceStyle = interfaceStyle

        let table = controller.tableView!
        table.overrideUserInterfaceStyle = interfaceStyle
        table.backgroundColor = .clear
        table.separatorStyle = .none
        table.rowHeight = 1
        table.estimatedRowHeight = 0
        table.contentInsetAdjustmentBehavior = .never
        table.keyboardDismissMode = .interactive
        table.delaysContentTouches = true
        table.canCancelContentTouches = true
        table.isDirectionalLockEnabled = true
        table.panGestureRecognizer.cancelsTouchesInView = true
        table.decelerationRate = .normal
        table.sectionHeaderTopPadding = 0
        table.showsVerticalScrollIndicator = true
        table.indicatorStyle = dark ? .white : .black
        table.verticalScrollIndicatorInsets.top = headerHeight
        if #available(iOS 26.0, *) {
            table.topEdgeEffect.style = .hard
            table.topEdgeEffect.isHidden = true
            table.bottomEdgeEffect.style = .hard
            table.bottomEdgeEffect.isHidden = true
        }
        table.register(NativeMomentRowCell.self,
                       forCellReuseIdentifier: NativeMomentRowCell.reuseIdentifier)

        let depthBlurView = NativeMomentViewportBlurView()
        depthBlurView.alpha = 0
        depthBlurView.layer.mask = context.coordinator.depthBlurMask
        depthBlurView.layer.zPosition = 10_000
        table.addSubview(depthBlurView)

        let bottomBlurView = NativeMomentViewportBlurView()
        bottomBlurView.alpha = 0
        bottomBlurView.layer.mask = context.coordinator.bottomBlurMask
        bottomBlurView.layer.zPosition = 10_001
        table.addSubview(bottomBlurView)

        let headerContainer = UIView()
        headerContainer.backgroundColor = .clear
        headerContainer.clipsToBounds = false
        let headerHost = UIHostingController(
            rootView: MomentFeedHeaderRoot(content: header(0))
        )
        headerHost.overrideUserInterfaceStyle = interfaceStyle
        headerHost.view.backgroundColor = .clear
        headerHost.view.clipsToBounds = false
        headerHost.view.insetsLayoutMarginsFromSafeArea = false
        headerContainer.addSubview(headerHost.view)
        controller.addChild(headerHost)
        headerHost.didMove(toParent: controller)
        table.tableHeaderView = headerContainer

        context.coordinator.table = table
        context.coordinator.depthBlurView = depthBlurView
        context.coordinator.bottomBlurView = bottomBlurView
        context.coordinator.headerContainer = headerContainer
        context.coordinator.headerHost = headerHost
        context.coordinator.requestEnd = { [weak coordinator = context.coordinator] in
            coordinator?.requestNextPage()
        }
        context.coordinator.install(in: table)
        context.coordinator.updateDepthBlurAppearance(
            dark: dark,
            surface: feedSurface
        )
        context.coordinator.updateBottomBlurAppearance(
            dark: dark,
            surface: feedSurface
        )
        context.coordinator.layoutHeader(in: table, pull: 0)
        context.coordinator.applyIfNeeded(
            moments: moments,
            revision: revision,
            mineOnly: mineOnly,
            dayKey: dayKey
        )
        context.coordinator.updateEmptyStateFooter(
            in: table,
            isEmpty: moments.isEmpty
                && (virtualMomentCount ?? 0) == 0
        )
        NativeScrollPrewarmer.schedule(
            table,
            fingerprint: "moments:\(moments.count):\(revision):\(mineOnly)",
            runway: { [weak coordinator = context.coordinator,
                       weak table] in
                coordinator?.prewarmFirstDragRunway(in: table)
            }
        )
        DispatchQueue.main.async {
            context.coordinator.scheduleVideoActivation(
                in: controller.tableView,
                delay: 0
            )
        }
        return controller
    }

    func updateUIViewController(_ controller: UITableViewController,
                                context: Context) {
        let coordinator = context.coordinator
        let interfaceStyle: UIUserInterfaceStyle = dark ? .dark : .light
        controller.overrideUserInterfaceStyle = interfaceStyle
        controller.tableView.overrideUserInterfaceStyle = interfaceStyle
        controller.tableView.indicatorStyle = dark ? .white : .black
        coordinator.headerHost?.overrideUserInterfaceStyle = interfaceStyle
        coordinator.updateSurfaceStyle(
            feedSurface: feedSurface,
            socialSurface: socialSurface,
            divider: feedDivider
        )
        coordinator.updateDepthBlurAppearance(
            dark: dark,
            surface: feedSurface
        )
        coordinator.updateBottomBlurAppearance(
            dark: dark,
            surface: feedSurface
        )
        coordinator.header = header
        coordinator.dayLabel = dayLabel
        coordinator.onScrollActive = onScrollActive
        coordinator.onCollapseChange = onCollapseChange
        coordinator.onPullChange = onPullChange
        coordinator.onPullEnd = onPullEnd
        coordinator.onApproachingEnd = onApproachingEnd
        coordinator.actions = actions
        coordinator.stressText = stressText
        coordinator.footerText = footerText
        coordinator.footerWaiting = footerWaiting
        coordinator.virtualMomentCount = virtualMomentCount
        coordinator.virtualMomentAt = virtualMomentAt
        coordinator.onVisibleMomentChange = onVisibleMomentChange
        coordinator.emptyStateText = emptyStateText
        coordinator.requestEnd = { [weak coordinator] in
            coordinator?.requestNextPage()
        }
        coordinator.updateHeaderHeight(
            headerHeight,
            in: controller.tableView
        )
        coordinator.layoutHeader(
            in: controller.tableView,
            pull: max(0, coordinator.lastPullValue)
        )
        coordinator.applyIfNeeded(
            moments: moments,
            revision: revision,
            mineOnly: mineOnly,
            dayKey: dayKey
        )
        coordinator.updateEmptyStateFooter(
            in: controller.tableView,
            isEmpty: moments.isEmpty
                && (virtualMomentCount ?? 0) == 0
        )
        NativeScrollPrewarmer.schedule(
            controller.tableView,
            fingerprint: "moments:\(moments.count):\(revision):\(mineOnly)",
            runway: { [weak coordinator, weak table = controller.tableView] in
                coordinator?.prewarmFirstDragRunway(in: table)
            }
        )
        DispatchQueue.main.async {
            coordinator.scheduleVideoActivation(
                in: controller.tableView,
                delay: 0
            )
        }
        coordinator.applyScrollRequest(scrollRequest, in: controller.tableView)
        coordinator.refreshFooterIfNeeded()
    }

    final class Coordinator: NSObject, UITableViewDelegate,
                             UITableViewDataSource,
                             UITableViewDataSourcePrefetching {
        weak var table: UITableView?
        weak var headerContainer: UIView?
        fileprivate weak var depthBlurView: NativeMomentViewportBlurView?
        fileprivate weak var bottomBlurView: NativeMomentViewportBlurView?
        var headerHost: UIHostingController<MomentFeedHeaderRoot<Header>>?
        var dataSource: UITableViewDiffableDataSource<Int, String>?
        var header: (CGFloat) -> Header
        var dayLabel: (Moment) -> String
        var onScrollActive: (Bool) -> Void
        var onCollapseChange: (Bool) -> Void
        var onPullChange: (CGFloat) -> Void
        var onPullEnd: (CGFloat) -> Void
        var onApproachingEnd: () -> Void
        var actions: NativeMomentActions
        var stressText: String?
        var footerText: String?
        var footerWaiting: Bool
        var virtualMomentCount: Int?
        var virtualMomentAt: ((Int) -> Moment?)?
        var onVisibleMomentChange: ((Moment) -> Void)?
        var emptyStateText: String?
        var requestEnd: (() -> Void)?
        var feedSurface: UIColor?
        var socialSurface: UIColor?
        var feedDivider: UIColor?
        private var surfaceStyleSignature = ""
        private let sizingCell = NativeMomentRowCell(
            style: .default,
            reuseIdentifier: nil
        )
        private var rowHeightCache: [String: CGFloat] = [:]
        private var rowHeightWidth: CGFloat = 0
        private var rowMomentOverrides: [String: Moment] = [:]

        private(set) var items: [NativeMomentFeedItem] = []
        private var sourceMomentCount = 0
        private var sourceFirstMomentID: String?
        private var sourceLastMomentID: String?
        private var sourceRevision = Int.min
        private var sourceMineOnly = false
        private var sourceDayKey = ""
        private var usingVirtualSource = false
        private var virtualMoments: [Moment] = []
        private var virtualDayText: [String: String] = [:]
        private var virtualProviderRevision = Int.min
        private var virtualProviderDayKey = ""
        private var virtualProviderMineOnly = false
        private var footerSignature = ""
        private var emptyFooterSignature = ""
        private let baseHeaderHeight: CGFloat
        private var headerHeight: CGFloat
        private var collapseOffset: CGFloat
        private var lastCollapsed = false
        private var lastScrollActive = false
        private var lastPull: CGFloat = -1
        private var lastVisibleDay = ""
        private var lastContentY: CGFloat?
        private var bottomBlurVisible = false
        private var endRequestInFlight = false
        private var lastScrollRequestToken: UUID?
        private var playbackActivationWorkItem: DispatchWorkItem?
        private var playbackActivationGeneration = 0
        private var expandedMomentIDs = Set<String>()
        let depthBlurMask: CAGradientLayer = {
            let mask = CAGradientLayer()
            mask.colors = [
                UIColor.black.withAlphaComponent(0.92).cgColor,
                UIColor.black.withAlphaComponent(0.58).cgColor,
                UIColor.clear.cgColor
            ]
            mask.locations = [0, 0.48, 1]
            mask.startPoint = CGPoint(x: 0.5, y: 0)
            mask.endPoint = CGPoint(x: 0.5, y: 1)
            return mask
        }()
        let bottomBlurMask: CAGradientLayer = {
            let mask = CAGradientLayer()
            mask.colors = [
                UIColor.clear.cgColor,
                UIColor.black.withAlphaComponent(0.32).cgColor,
                UIColor.black.withAlphaComponent(0.86).cgColor,
                UIColor.black.cgColor
            ]
            mask.locations = [0, 0.32, 0.76, 1]
            mask.startPoint = CGPoint(x: 0.5, y: 0)
            mask.endPoint = CGPoint(x: 0.5, y: 1)
            return mask
        }()

        var lastPullValue: CGFloat { max(0, lastPull) }

        init(moments: [Moment],
             revision: Int,
             dark: Bool,
             feedSurface: UIColor?,
             socialSurface: UIColor?,
             feedDivider: UIColor?,
             mineOnly: Bool,
             dayKey: String,
             headerHeight: CGFloat,
             collapseOffset: CGFloat,
             onScrollActive: @escaping (Bool) -> Void,
             onCollapseChange: @escaping (Bool) -> Void,
             onPullChange: @escaping (CGFloat) -> Void,
             onPullEnd: @escaping (CGFloat) -> Void,
             onApproachingEnd: @escaping () -> Void,
             actions: NativeMomentActions,
             stressText: String?,
             footerText: String?,
             footerWaiting: Bool,
             virtualMomentCount: Int?,
             virtualMomentAt: ((Int) -> Moment?)?,
             dayLabel: @escaping (Moment) -> String,
             onVisibleMomentChange: ((Moment) -> Void)?,
             emptyStateText: String?,
             header: @escaping (CGFloat) -> Header) {
            _ = moments
            _ = revision
            _ = dark
            _ = mineOnly
            _ = dayKey
            self.feedSurface = feedSurface
            self.socialSurface = socialSurface
            self.feedDivider = feedDivider
            let normalizedHeaderHeight = max(1, headerHeight)
            self.baseHeaderHeight = normalizedHeaderHeight
            self.headerHeight = normalizedHeaderHeight
            self.collapseOffset = max(0, collapseOffset)
            self.onScrollActive = onScrollActive
            self.onCollapseChange = onCollapseChange
            self.onPullChange = onPullChange
            self.onPullEnd = onPullEnd
            self.onApproachingEnd = onApproachingEnd
            self.actions = actions
            self.stressText = stressText
            self.footerText = footerText
            self.footerWaiting = footerWaiting
            self.virtualMomentCount = virtualMomentCount
            self.virtualMomentAt = virtualMomentAt
            self.onVisibleMomentChange = onVisibleMomentChange
            self.emptyStateText = emptyStateText
            self.lastScrollRequestToken = nil
            self.dayLabel = dayLabel
            self.header = header
            super.init()
        }

        func applyScrollRequest(_ request: MomentFeedScrollRequest?,
                                in table: UITableView) {
            guard let request,
                  request.token != lastScrollRequestToken else { return }
            lastScrollRequestToken = request.token
            let row: Int?
            if usingVirtualSource {
                row = (0..<virtualRowCount).first { index in
                    let moment = virtualMomentAt?(index)
                        ?? (virtualMoments.indices.contains(index)
                            ? virtualMoments[index]
                            : nil)
                    return moment?.id == request.momentID
                }
            } else {
                row = items.firstIndex {
                    $0.moment.id == request.momentID
                }
            }
            guard let row else { return }
            table.scrollToRow(
                at: IndexPath(row: row, section: 0),
                at: .middle,
                animated: true
            )
        }

        func prewarmFirstDragRunway(in table: UITableView?) {
            guard let table else { return }
            let visible = table.indexPathsForVisibleRows ?? []
            guard let firstVisible = visible.first?.row else { return }
            let count = usingVirtualSource ? virtualRowCount : items.count
            guard count > 0 else { return }
            let start = max(0, firstVisible - 1)
            let lastVisible = visible.last?.row ?? firstVisible
            let end = min(count - 1, lastVisible + 2)
            guard start <= end else { return }
            let width = max(1, table.bounds.width)
            for row in start...end {
                let item: NativeMomentFeedItem?
                if usingVirtualSource {
                    item = virtualItem(at: row)
                } else {
                    item = items.indices.contains(row) ? items[row] : nil
                }
                guard let item else { continue }
                let key = rowHeightKey(item)
                if rowHeightCache[key] == nil {
                    rowHeightCache[key] = measuredHeight(
                        for: item,
                        width: width
                    )
                }
                NativeMomentRowCell.prefetch(item.moment)
            }
        }

        private func reportVisibleMoment(in table: UITableView) {
            guard let indexPath = table.indexPathsForVisibleRows?.min() else {
                return
            }
            let item: NativeMomentFeedItem?
            if usingVirtualSource {
                item = virtualItem(at: indexPath.row)
            } else {
                item = items.indices.contains(indexPath.row)
                    ? items[indexPath.row]
                    : nil
            }
            guard let item, item.dayText != lastVisibleDay else { return }
            lastVisibleDay = item.dayText
            onVisibleMomentChange?(item.moment)
        }

        func install(in table: UITableView) {
            self.table = table
            table.delegate = self
            table.prefetchDataSource = self
            let source = UITableViewDiffableDataSource<Int, String>(
                tableView: table
            ) { [weak self] tableView, indexPath, _ in
                guard let self, self.items.indices.contains(indexPath.row) else {
                    return UITableViewCell()
                }
                let item = self.items[indexPath.row]
                guard let cell = tableView.dequeueReusableCell(
                    withIdentifier: NativeMomentRowCell.reuseIdentifier,
                    for: indexPath
                ) as? NativeMomentRowCell else {
                    return UITableViewCell()
                }
                UIView.performWithoutAnimation {
                    cell.configure(
                        item: item,
                        actions: self.actions(for: tableView),
                        feedSurface: self.feedSurface,
                        socialSurface: self.socialSurface,
                        divider: self.feedDivider,
                        stressText: item.isFirst ? self.stressText : nil,
                        footerText: item.isLast ? self.footerText : nil,
                        footerWaiting: item.isLast && self.footerWaiting,
                        bodyExpanded: self.expandedMomentIDs.contains(item.id),
                        onToggleBodyExpanded: { [weak self, weak tableView] in
                            guard let self, let tableView else { return }
                            self.toggleBodyExpansion(
                                item.id,
                                at: indexPath.row,
                                in: tableView
                            )
                        },
                        layoutWidth: tableView.bounds.width
                    )
                }
                return cell
            }
            dataSource = source
        }

        func updateEmptyStateFooter(
            in table: UITableView,
            isEmpty: Bool
        ) {
            let text = (emptyStateText ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let shouldShow = isEmpty && !text.isEmpty
            if !shouldShow {
                guard emptyFooterSignature.isEmpty else {
                    emptyFooterSignature = ""
                    table.tableFooterView = nil
                    return
                }
                return
            }
            let width = max(1, table.bounds.width > 20
                ? table.bounds.width
                : L.width)
            let signature = "\(text)|\(Int(width.rounded()))"
            if signature == emptyFooterSignature,
               table.tableFooterView is NativeMomentEmptyFooterView {
                return
            }
            emptyFooterSignature = signature
            let footer: NativeMomentEmptyFooterView
            if let existing = table.tableFooterView
                as? NativeMomentEmptyFooterView {
                footer = existing
            } else {
                footer = NativeMomentEmptyFooterView(frame: .zero)
            }
            footer.setText(text)
            footer.frame = CGRect(
                x: 0,
                y: 0,
                width: width,
                height: 230
            )
            table.tableFooterView = footer
        }

        private func toggleBodyExpansion(_ id: String,
                                         at row: Int,
                                         in table: UITableView) {
            let expanded: Bool
            if expandedMomentIDs.contains(id) {
                expandedMomentIDs.remove(id)
                expanded = false
            } else {
                expandedMomentIDs.insert(id)
                expanded = true
            }
            let indexPath = IndexPath(row: row, section: 0)
            if let cell = table.cellForRow(at: indexPath) as? NativeMomentRowCell {
                cell.setBodyExpanded(expanded)
            }
            invalidateRowHeight(for: id)
            UIView.performWithoutAnimation {
                table.beginUpdates()
                table.endUpdates()
            }
        }

        func applyIfNeeded(moments: [Moment],
                           revision: Int,
                           mineOnly: Bool,
                           dayKey: String) {
            let signatureChanged = revision != sourceRevision
                || mineOnly != sourceMineOnly
                || dayKey != sourceDayKey
            if let virtualMomentCount, virtualMomentAt != nil {
                guard signatureChanged
                    || virtualProviderRevision != revision
                    || virtualProviderMineOnly != mineOnly
                    || virtualProviderDayKey != dayKey else { return }
                applyVirtualProvider(
                    count: virtualMomentCount,
                    revision: revision,
                    mineOnly: mineOnly,
                    dayKey: dayKey
                )
                return
            }
            guard signatureChanged else {
                reconcileUpdatedMoments(moments)
                return
            }
            let isPureAppend = moments.count > sourceMomentCount
                && sourceMomentCount > 0
                && moments.first?.id == sourceFirstMomentID
                && moments[sourceMomentCount - 1].id == sourceLastMomentID
            // Personal Moments can keep its measured row heights across page
            // appends. The main Moments path intentionally keeps its existing
            // cache-invalidation behavior.
            let preserveHeightsOnPersonalAppend = mineOnly
                && sourceMineOnly
                && dayKey == sourceDayKey
                && isPureAppend
            if !preserveHeightsOnPersonalAppend {
                invalidateAllRowHeights()
            }
            table?.estimatedRowHeight = 0

            if usingVirtualSource
                || moments.count > nativeMomentFeedVirtualSourceThreshold {
                applyVirtual(
                    moments: moments,
                    revision: revision,
                    mineOnly: mineOnly,
                    dayKey: dayKey
                )
                return
            }

            guard let dataSource else { return }
            let previousItemCount = items.count
            let previousLastID = items.last?.id
            let start = isPureAppend ? sourceMomentCount : 0
            let previousIDs = isPureAppend ? [] : Set(items.lazy.map(\.id))

            if !isPureAppend {
                items.removeAll(keepingCapacity: true)
            } else if let previous = items.last {
                let updated = NativeMomentFeedItem(
                    id: previous.id,
                    moment: previous.moment,
                    dayText: previous.dayText,
                    isFirst: previous.isFirst,
                    isLast: false
                )
                items[items.count - 1] = updated
            }

            var seen = isPureAppend ? previousIDs : []
            for index in start..<moments.count {
                let moment = moments[index]
                let id = "moment:\(moment.id)"
                guard seen.insert(id).inserted else { continue }
                let item = NativeMomentFeedItem(
                    id: id,
                    moment: moment,
                    dayText: dayLabel(moment),
                    isFirst: index == 0,
                    isLast: index == moments.count - 1
                )
                items.append(item)
            }

            sourceMomentCount = moments.count
            sourceFirstMomentID = moments.first?.id
            sourceLastMomentID = moments.last?.id
            sourceRevision = revision
            sourceMineOnly = mineOnly
            sourceDayKey = dayKey
            endRequestInFlight = false
            let nextFooterSignature = [
                stressText ?? "",
                footerText ?? "",
                footerWaiting ? "1" : "0"
            ].joined(separator: "|")
            if nextFooterSignature != footerSignature {
                footerSignature = nextFooterSignature
            }

            if isPureAppend {
                let added = items.dropFirst(previousItemCount).map(\.id)
                guard !added.isEmpty else { return }
                var snapshot = dataSource.snapshot()
                if snapshot.numberOfSections == 0 {
                    snapshot.appendSections([0])
                }
                if let previousLastID {
                    snapshot.reloadItems([previousLastID])
                }
                snapshot.appendItems(added, toSection: 0)
                dataSource.apply(snapshot, animatingDifferences: false)
            } else {
                let nextIDs = items.map(\.id)
                let visible = table?.indexPathsForVisibleRows?.min()
                let visibleID = visible.flatMap { dataSource.itemIdentifier(for: $0) }
                var visibleDelta: CGFloat?
                if let table, let visible {
                    visibleDelta = table.rectForRow(at: visible).minY
                        - table.contentOffset.y
                }
                var snapshot = NSDiffableDataSourceSnapshot<Int, String>()
                snapshot.appendSections([0])
                snapshot.appendItems(nextIDs, toSection: 0)
                if !nextIDs.isEmpty {
                    snapshot.reloadItems(nextIDs)
                }
                dataSource.apply(snapshot, animatingDifferences: false) {
                    [weak self] in
                    guard let self, let table = self.table,
                          let visibleID,
                          let indexPath = dataSource.indexPath(for: visibleID)
                    else { return }
                    if let visibleDelta {
                        let targetY = table.rectForRow(at: indexPath).minY - visibleDelta
                        table.setContentOffset(
                            CGPoint(x: table.contentOffset.x, y: targetY),
                            animated: false
                        )
                    } else {
                        table.scrollToRow(at: indexPath, at: .top, animated: false)
                    }
                }
            }
        }

        /// Like and comment counters can change without rebuilding the feed.
        /// Keep the native item cache current so reused cells inherit the
        /// confirmed state, while visible cells keep their local optimistic
        /// presentation and no diffable reload or layout jump happens.
        private func reconcileUpdatedMoments(_ moments: [Moment]) {
            guard !usingVirtualSource,
                  moments.count == sourceMomentCount,
                  moments.count == items.count else { return }
            for index in moments.indices {
                let moment = moments[index]
                let id = "moment:\(moment.id)"
                guard items[index].id == id else { return }
                guard items[index].moment != moment else { continue }
                let previous = items[index]
                if let override = rowMomentOverrides[id],
                   override.likedByMe == moment.likedByMe,
                   (override.likes?.count ?? 0) == (moment.likes?.count ?? 0) {
                    rowMomentOverrides.removeValue(forKey: id)
                }
                items[index] = NativeMomentFeedItem(
                    id: id,
                    moment: moment,
                    dayText: previous.dayText,
                    isFirst: previous.isFirst,
                    isLast: previous.isLast
                )
            }
        }

        private func applyVirtualProvider(count: Int,
                                          revision: Int,
                                          mineOnly: Bool,
                                          dayKey: String) {
            guard let table else { return }
            table.estimatedRowHeight = 340
            invalidateAllRowHeights()
            usingVirtualSource = true
            virtualMoments.removeAll(keepingCapacity: true)
            virtualDayText.removeAll(keepingCapacity: true)
            items.removeAll(keepingCapacity: true)
            sourceMomentCount = max(0, count)
            sourceFirstMomentID = nil
            sourceLastMomentID = nil
            sourceRevision = revision
            sourceMineOnly = mineOnly
            sourceDayKey = dayKey
            virtualProviderRevision = revision
            virtualProviderMineOnly = mineOnly
            virtualProviderDayKey = dayKey
            endRequestInFlight = false
            dataSource = nil
            table.dataSource = self
            table.reloadData()
        }

        private func applyVirtual(moments: [Moment],
                                  revision: Int,
                                  mineOnly: Bool,
                                  dayKey: String) {
            guard let table else { return }
            invalidateAllRowHeights()
            let wasVirtual = usingVirtualSource
            let previousCount = virtualMoments.count
            let previousFirstID = virtualMoments.first?.id
            let previousLastID = virtualMoments.last?.id
            let visible = table.indexPathsForVisibleRows?.min()
            let visibleID: String? = visible.flatMap {
                virtualMoments.indices.contains($0.row)
                    ? virtualMoments[$0.row].id
                    : nil
            }
            let visibleDelta: CGFloat? = visible.flatMap {
                table.rectForRow(at: $0).minY - table.contentOffset.y
            }
            let isPureAppend = previousCount > 0
                && moments.count > previousCount
                && moments.first?.id == previousFirstID
                && moments[previousCount - 1].id == previousLastID

            virtualMoments = moments
            virtualDayText.removeAll(keepingCapacity: true)
            sourceMomentCount = moments.count
            sourceFirstMomentID = moments.first?.id
            sourceLastMomentID = moments.last?.id
            sourceRevision = revision
            sourceMineOnly = mineOnly
            sourceDayKey = dayKey
            endRequestInFlight = false

            if !wasVirtual {
                usingVirtualSource = true
                table.estimatedRowHeight = 340
                items.removeAll(keepingCapacity: true)
                dataSource = nil
                table.dataSource = self
                table.reloadData()
                return
            }

            if isPureAppend {
                let rows = (previousCount..<moments.count).map {
                    IndexPath(row: $0, section: 0)
                }
                table.performBatchUpdates {
                    table.insertRows(at: rows, with: .none)
                } completion: { _ in
                    self.reloadVirtualBoundaryRows()
                }
                return
            }

            table.reloadData()
            guard let visibleID,
                  let index = moments.firstIndex(where: { $0.id == visibleID })
            else { return }
            table.scrollToRow(
                at: IndexPath(row: index, section: 0),
                at: .top,
                animated: false
            )
            if let visibleDelta {
                table.contentOffset.y -= visibleDelta
            }
        }

        private func virtualItem(at index: Int) -> NativeMomentFeedItem? {
            let sourceMoment: Moment
            if let virtualMomentAt {
                guard index >= 0, index < max(0, virtualMomentCount ?? 0),
                      let value = virtualMomentAt(index) else { return nil }
                sourceMoment = value
            } else {
                guard virtualMoments.indices.contains(index) else { return nil }
                sourceMoment = virtualMoments[index]
            }
            let id = "moment:\(sourceMoment.id)"
            let moment = rowMomentOverrides[id] ?? sourceMoment
            return NativeMomentFeedItem(
                id: id,
                moment: moment,
                dayText: virtualDayText(for: moment),
                isFirst: index == 0,
                isLast: index == virtualRowCount - 1
            )
        }

        private var virtualRowCount: Int {
            virtualMomentAt == nil ? virtualMoments.count : max(0, virtualMomentCount ?? 0)
        }

        private func virtualDayText(for moment: Moment) -> String {
            let key = moment.createdAt ?? ""
            if let hit = virtualDayText[key] { return hit }
            let value = dayLabel(moment)
            if virtualDayText.count >= 512 {
                virtualDayText.removeAll(keepingCapacity: true)
            }
            virtualDayText[key] = value
            return value
        }

        private func reloadVirtualBoundaryRows() {
            guard let table, usingVirtualSource, virtualRowCount > 0 else {
                return
            }
            if let first = virtualItem(at: 0) {
                invalidateRowHeight(for: first.id)
            }
            if virtualRowCount > 1, let last = virtualItem(at: virtualRowCount - 1) {
                invalidateRowHeight(for: last.id)
            }
            var rows = [IndexPath(row: 0, section: 0)]
            if virtualRowCount > 1 {
                rows.append(IndexPath(row: virtualRowCount - 1, section: 0))
            }
            table.reloadRows(at: rows, with: .none)
        }

        func numberOfSections(in tableView: UITableView) -> Int {
            usingVirtualSource ? 1 : 0
        }

        func tableView(_ tableView: UITableView,
                       numberOfRowsInSection section: Int) -> Int {
            usingVirtualSource ? virtualRowCount : 0
        }

        func tableView(_ tableView: UITableView,
                       cellForRowAt indexPath: IndexPath) -> UITableViewCell {
            guard usingVirtualSource,
                  let item = virtualItem(at: indexPath.row),
                  let cell = tableView.dequeueReusableCell(
                    withIdentifier: NativeMomentRowCell.reuseIdentifier,
                    for: indexPath
                  ) as? NativeMomentRowCell else {
                return UITableViewCell()
            }
            UIView.performWithoutAnimation {
                cell.configure(
                    item: item,
                    actions: actions(for: tableView),
                    feedSurface: feedSurface,
                    socialSurface: socialSurface,
                    divider: feedDivider,
                    stressText: item.isFirst ? stressText : nil,
                    footerText: item.isLast ? footerText : nil,
                    footerWaiting: item.isLast && footerWaiting,
                    bodyExpanded: expandedMomentIDs.contains(item.id),
                    onToggleBodyExpanded: { [weak self, weak tableView] in
                        guard let self, let tableView else { return }
                        self.toggleBodyExpansion(
                            item.id,
                            at: indexPath.row,
                            in: tableView
                        )
                    },
                    layoutWidth: tableView.bounds.width
                )
            }
            return cell
        }

        func tableView(_ tableView: UITableView,
                       heightForRowAt indexPath: IndexPath) -> CGFloat {
            guard let item = item(at: indexPath) else {
                return max(44, tableView.rowHeight)
            }
            let width = max(1, tableView.bounds.width)
            if abs(width - rowHeightWidth) > 0.5 {
                rowHeightWidth = width
                rowHeightCache.removeAll(keepingCapacity: true)
            }
            let key = rowHeightKey(item)
            if let cached = rowHeightCache[key] {
                return cached
            }
            let height = measuredHeight(for: item, width: width)
            if rowHeightCache.count >= 4_096 {
                rowHeightCache.removeAll(keepingCapacity: true)
            }
            rowHeightCache[key] = height
            return height
        }

        private func item(at indexPath: IndexPath) -> NativeMomentFeedItem? {
            if usingVirtualSource {
                return virtualItem(at: indexPath.row)
            }
            return items.indices.contains(indexPath.row)
                ? items[indexPath.row]
                : nil
        }

        private func rowHeightKey(_ item: NativeMomentFeedItem) -> String {
            let expanded = expandedMomentIDs.contains(item.id)
                ? "expanded"
                : "collapsed"
            let footer = item.isLast
                ? [footerText ?? "", footerWaiting ? "waiting" : "ready"]
                    .joined(separator: "|")
                : ""
            return [
                item.id,
                expanded,
                item.isFirst ? "first" : "row",
                item.isLast ? "last" : "row",
                footer
            ].joined(separator: "|")
        }

        private func measuredHeight(for item: NativeMomentFeedItem,
                                    width: CGFloat) -> CGFloat {
            let effective = rowMomentOverrides[item.id].map {
                NativeMomentFeedItem(
                    id: item.id,
                    moment: $0,
                    dayText: item.dayText,
                    isFirst: item.isFirst,
                    isLast: item.isLast
                )
            } ?? item
            sizingCell.bounds = CGRect(x: 0, y: 0, width: width, height: 4_096)
            sizingCell.contentView.bounds = CGRect(
                x: 0,
                y: 0,
                width: width,
                height: 4_096
            )
            UIView.performWithoutAnimation {
                sizingCell.configure(
                    item: effective,
                    actions: actions,
                    stressText: item.isFirst ? stressText : nil,
                    footerText: item.isLast ? footerText : nil,
                    footerWaiting: item.isLast && footerWaiting,
                    bodyExpanded: expandedMomentIDs.contains(item.id),
                    layoutWidth: width
                )
                sizingCell.setNeedsLayout()
                sizingCell.layoutIfNeeded()
            }
            let fitting = sizingCell.contentView.systemLayoutSizeFitting(
                CGSize(
                    width: width,
                    height: UIView.layoutFittingCompressedSize.height
                ),
                withHorizontalFittingPriority: UILayoutPriority.required,
                verticalFittingPriority: UILayoutPriority.fittingSizeLevel
            )
            return max(1, ceil(fitting.height))
        }

        private func invalidateRowHeight(for id: String) {
            let prefix = id + "|"
            rowHeightCache = rowHeightCache.filter {
                !$0.key.hasPrefix(prefix)
            }
        }

        private func actions(for table: UITableView) -> NativeMomentActions {
            var live = actions
            live.contentHeightChanged = { [weak self, weak table] moment in
                guard let self, let table else { return }
                let rowID = "moment:\(moment.id)"
                self.rowMomentOverrides[rowID] = moment
                self.invalidateRowHeight(for: rowID)
                UIView.performWithoutAnimation {
                    table.beginUpdates()
                    table.endUpdates()
                }
            }
            return live
        }

        private func invalidateAllRowHeights() {
            rowHeightCache.removeAll(keepingCapacity: true)
            rowMomentOverrides.removeAll(keepingCapacity: true)
        }

        func refreshFooterIfNeeded() {
            guard let table else { return }
            let signature = [
                stressText ?? "",
                footerText ?? "",
                footerWaiting ? "1" : "0"
            ].joined(separator: "|")
            guard signature != footerSignature else { return }
            footerSignature = signature
            if usingVirtualSource {
                if let first = virtualItem(at: 0) {
                    invalidateRowHeight(for: first.id)
                }
                if virtualRowCount > 1,
                   let last = virtualItem(at: virtualRowCount - 1) {
                    invalidateRowHeight(for: last.id)
                }
                var rows = [IndexPath(row: 0, section: 0)]
                if virtualRowCount > 1 {
                    rows.append(IndexPath(row: virtualRowCount - 1, section: 0))
                }
                guard virtualRowCount > 0 else { return }
                table.reloadRows(at: rows.filter { $0.row < virtualRowCount }, with: .none)
                return
            }
            guard let dataSource, !items.isEmpty else { return }
            if let first = items.first {
                invalidateRowHeight(for: first.id)
            }
            if let last = items.last {
                invalidateRowHeight(for: last.id)
            }
            var snapshot = dataSource.snapshot()
            var ids: [String] = [items[0].id]
            if items.count > 1 { ids.append(items.last!.id) }
            snapshot.reloadItems(ids)
            dataSource.apply(snapshot, animatingDifferences: false)
        }

        func requestNextPage() {
            guard !endRequestInFlight else { return }
            endRequestInFlight = true
            DispatchQueue.main.async { [weak self] in
                self?.onApproachingEnd()
            }
        }

        func updateHeaderHeight(_ height: CGFloat, in table: UITableView) {
            let next = max(1, height)
            guard abs(headerHeight - next) > 0.5 else { return }
            headerHeight = next
            layoutHeader(in: table, pull: max(0, lastPull))
        }

        func layoutHeader(in table: UITableView, pull: CGFloat) {
            guard let headerContainer, let headerHost else { return }
            let extra = max(0, pull)
            let targetHeight = headerHeight + extra
            var frame = CGRect(
                x: 0,
                y: 0,
                width: max(1, table.bounds.width),
                height: targetHeight
            )
            if abs(headerContainer.frame.height - targetHeight) > 0.5
                || abs(headerContainer.frame.width - frame.width) > 0.5 {
                headerContainer.frame = frame
                table.tableHeaderView = headerContainer
            }
            headerHost.view.frame = CGRect(
                x: 0,
                y: 0,
                width: frame.width,
                height: targetHeight
            )
            if !headerContainer.bounds.isEmpty {
                headerContainer.frame = frame
            }
            headerHost.rootView = MomentFeedHeaderRoot(content: header(extra))
            layoutDepthBlur(in: table, pull: extra)
        }

        func updateSurfaceStyle(
            feedSurface: UIColor?,
            socialSurface: UIColor?,
            divider: UIColor?
        ) {
            let signature = [
                feedSurface?.description ?? "",
                socialSurface?.description ?? "",
                divider?.description ?? ""
            ].joined(separator: "|")
            self.feedSurface = feedSurface
            self.socialSurface = socialSurface
            self.feedDivider = divider
            guard signature != surfaceStyleSignature else { return }
            surfaceStyleSignature = signature
            table?.visibleCells
                .compactMap { $0 as? NativeMomentRowCell }
                .forEach {
                    $0.updateFeedSurfaceStyle(
                        feedSurface: feedSurface,
                        socialSurface: socialSurface,
                        divider: divider
                    )
                }
        }

        func updateDepthBlurAppearance(
            dark: Bool,
            surface: UIColor? = nil
        ) {
            guard let depthBlurView else { return }
            let reduced = UIAccessibility.isReduceTransparencyEnabled
            let fill = surface ?? UIColor(C.momentsBg)
            depthBlurView.apply(
                effect: reduced
                    ? nil
                    : UIBlurEffect(style: dark
                        ? .systemUltraThinMaterialDark
                        : .systemUltraThinMaterialLight),
                fill: reduced
                    ? fill.withAlphaComponent(0.82)
                    : .clear
            )
        }

        func updateBottomBlurAppearance(
            dark: Bool,
            surface: UIColor? = nil
        ) {
            guard let bottomBlurView else { return }
            let reduced = UIAccessibility.isReduceTransparencyEnabled
            let fill = surface ?? UIColor(C.momentsBg)
            bottomBlurView.apply(
                effect: reduced
                    ? nil
                    : UIBlurEffect(style: dark
                        ? .systemUltraThinMaterialDark
                        : .systemUltraThinMaterialLight),
                fill: reduced
                    ? fill.withAlphaComponent(0.64)
                    : .clear
            )
        }

        private func layoutDepthBlur(in table: UITableView, pull: CGFloat) {
            guard let depthBlurView else { return }
            let expansion = max(0, headerHeight - baseHeaderHeight)
                + max(0, pull)
            let alpha = min(0.86, max(0, (expansion - 8) / 96))
            let top = headerHeight + pull - 2
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            defer { CATransaction.commit() }
            depthBlurView.frame = CGRect(
                x: 0,
                y: top,
                width: max(1, table.bounds.width),
                height: 64
            )
            if depthBlurMask.frame != depthBlurView.bounds {
                depthBlurMask.frame = depthBlurView.bounds
            }
            depthBlurView.alpha = alpha
            depthBlurView.isHidden = alpha < 0.01
            table.bringSubviewToFront(depthBlurView)
        }

        private func layoutBottomBlur(in table: UITableView) {
            guard let bottomBlurView else { return }
            let height = min(104, max(68, table.bounds.height * 0.13))
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            defer { CATransaction.commit() }
            bottomBlurView.frame = CGRect(
                x: table.contentOffset.x,
                y: table.contentOffset.y
                    + max(0, table.bounds.height - height),
                width: max(1, table.bounds.width),
                height: height
            )
            if bottomBlurMask.frame != bottomBlurView.bounds {
                bottomBlurMask.frame = bottomBlurView.bounds
            }
        }

        private func setBottomBlurVisible(_ visible: Bool) {
            guard visible != bottomBlurVisible else { return }
            bottomBlurVisible = visible
            UIView.animate(
                withDuration: visible ? 0.20 : 0.26,
                delay: 0,
                options: [.curveEaseOut, .beginFromCurrentState,
                          .allowUserInteraction]
            ) {
                self.bottomBlurView?.alpha = visible ? 0.52 : 0
            }
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            let pull = max(0, -scrollView.contentOffset.y)
            let offset = max(0, scrollView.contentOffset.y)
            let releaseOffset = max(0, collapseOffset - 24)
            let collapsed = lastCollapsed
                ? offset > releaseOffset
                : offset > collapseOffset
            if collapsed != lastCollapsed {
                lastCollapsed = collapsed
                onCollapseChange(collapsed)
            }
            let active = scrollView.isDragging
                || scrollView.isTracking
                || scrollView.isDecelerating
            if active != lastScrollActive {
                lastScrollActive = active
                if active, let table = scrollView as? UITableView {
                    table.flashScrollIndicators()
                }
                onScrollActive(active)
            }
            if let table = scrollView as? UITableView {
                reportVisibleMoment(in: table)
                layoutBottomBlur(in: table)
                let currentY = scrollView.contentOffset.y
                if active {
                    if let lastContentY {
                        if currentY - lastContentY > 0.2 {
                            setBottomBlurVisible(true)
                        } else if lastContentY - currentY > 0.2 {
                            setBottomBlurVisible(false)
                        }
                    }
                    lastContentY = currentY
                } else {
                    lastContentY = nil
                    setBottomBlurVisible(false)
                }
            }
            let quantizedPull = (pull / 2).rounded() * 2
            if abs(quantizedPull - lastPull) >= 2 {
                lastPull = quantizedPull
                onPullChange(quantizedPull)
                if let table = scrollView as? UITableView {
                    layoutHeader(in: table, pull: quantizedPull)
                }
            }
            let remaining = scrollView.contentSize.height
                - scrollView.bounds.height
                - scrollView.contentOffset.y
            if scrollView.isDragging || scrollView.isDecelerating,
               remaining < max(2_400, scrollView.bounds.height * 4) {
                requestNextPage()
            }
            if let table = scrollView as? UITableView,
               !scrollView.isDragging,
               !scrollView.isDecelerating {
                scheduleVideoActivation(in: table)
            }
        }

        func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            if let table = scrollView as? UITableView {
                for cell in table.visibleCells {
                    (cell as? NativeMomentRowCell)?
                        .clearScrollPresentationAnimations()
                }
            }
            endRequestInFlight = false
        }

        func scrollViewDidEndDragging(_ scrollView: UIScrollView,
                                      willDecelerate decelerate: Bool) {
            onPullEnd(max(0, lastPull))
            if !decelerate {
                endRequestInFlight = false
                if let table = scrollView as? UITableView {
                    scheduleVideoActivation(in: table, delay: 0.04)
                }
                if lastScrollActive {
                    lastScrollActive = false
                    onScrollActive(false)
                }
                lastContentY = nil
                setBottomBlurVisible(false)
            }
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            endRequestInFlight = false
            if let table = scrollView as? UITableView {
                scheduleVideoActivation(in: table, delay: 0.04)
            }
            if lastScrollActive {
                lastScrollActive = false
                onScrollActive(false)
            }
            lastContentY = nil
            setBottomBlurVisible(false)
        }

        func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
            guard let table = scrollView as? UITableView else { return }
            scheduleVideoActivation(in: table, delay: 0.04)
        }

        func tableView(_ tableView: UITableView,
                       prefetchRowsAt indexPaths: [IndexPath]) {
            let width = max(1, tableView.bounds.width)
            if abs(width - rowHeightWidth) > 0.5 {
                rowHeightWidth = width
                rowHeightCache.removeAll(keepingCapacity: true)
            }
            if usingVirtualSource {
                for indexPath in indexPaths {
                    if let item = virtualItem(at: indexPath.row) {
                        let key = rowHeightKey(item)
                        if rowHeightCache[key] == nil {
                            rowHeightCache[key] = measuredHeight(
                                for: item,
                                width: width
                            )
                        }
                    }
                    let moment = virtualMomentAt?(indexPath.row)
                        ?? (virtualMoments.indices.contains(indexPath.row)
                            ? virtualMoments[indexPath.row]
                            : nil)
                    guard let moment else { continue }
                    NativeMomentRowCell.prefetch(moment)
                }
                guard let maximum = indexPaths.map(\.row).max() else { return }
                if maximum >= max(0, virtualRowCount - 40) {
                    requestNextPage()
                }
                return
            }
            for indexPath in indexPaths where items.indices.contains(indexPath.row) {
                let item = items[indexPath.row]
                let key = rowHeightKey(item)
                if rowHeightCache[key] == nil {
                    rowHeightCache[key] = measuredHeight(
                        for: item,
                        width: width
                    )
                }
                NativeMomentRowCell.prefetch(item.moment)
            }
            guard let maximum = indexPaths.map(\.row).max() else { return }
            if maximum >= max(0, items.count - 40) {
                requestNextPage()
            }
        }

        func tableView(_ tableView: UITableView,
                       cancelPrefetchingForRowsAt indexPaths: [IndexPath]) {}

        func tableView(_ tableView: UITableView,
                       willDisplay cell: UITableViewCell,
                       forRowAt indexPath: IndexPath) {
            (cell as? NativeMomentRowCell)?.clearScrollPresentationAnimations()
            DispatchQueue.main.async { [weak self, weak tableView] in
                guard let self, let tableView else { return }
                self.scheduleVideoActivation(in: tableView, delay: 0.04)
            }
            reportVisibleMoment(in: tableView)
            let count = usingVirtualSource ? virtualRowCount : items.count
            if indexPath.row >= max(0, count - 24) {
                requestNextPage()
            }
        }

        func tableView(_ tableView: UITableView,
                       didEndDisplaying cell: UITableViewCell,
                       forRowAt indexPath: IndexPath) {
            cell.layer.removeAllAnimations()
            cell.contentView.layer.removeAllAnimations()
            (cell as? NativeMomentRowCell)?.setPlaybackActive(false)
        }

        private func activateMostVisibleVideo(in table: UITableView) {
            table.layoutIfNeeded()
            let cells = table.visibleCells.compactMap {
                $0 as? NativeMomentRowCell
            }
            var winner: NativeMomentRowCell?
            var best: NativeMomentVideoPlaybackCandidate?
            for cell in cells {
                guard let candidate = cell.playbackCandidate(in: table) else {
                    continue
                }
                if candidate.visibleArea > (best?.visibleArea ?? 0) {
                    best = candidate
                    winner = cell
                }
            }
            guard let best,
                  best.visibility >= 0.20,
                  best.visibleHeight >= 44,
                  best.visibleArea >= 44 * 88,
                  let winner else {
                cells.forEach { $0.setPlaybackActive(false) }
                return
            }
            for cell in cells where cell !== winner {
                cell.setPlaybackActive(false)
            }
            winner.setPlaybackActive(true)
        }

        func scheduleVideoActivation(in table: UITableView,
                                     delay: TimeInterval = 0.06) {
            playbackActivationWorkItem?.cancel()
            playbackActivationGeneration &+= 1
            let generation = playbackActivationGeneration
            let work = DispatchWorkItem {
                [weak self, weak table] in
                guard let self, let table,
                      self.playbackActivationGeneration == generation else {
                    return
                }
                self.activateMostVisibleVideo(in: table)
            }
            playbackActivationWorkItem = work
            for offset in [delay, delay + 0.12, delay + 0.36] {
                DispatchQueue.main.asyncAfter(
                    deadline: .now() + offset,
                    execute: work
                )
            }
        }
    }
}
