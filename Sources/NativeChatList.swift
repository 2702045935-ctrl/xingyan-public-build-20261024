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

/// Shared iMessage-style scroll indicator used by chat lists and timelines.
/// Dark mode follows the conversation canvas colour and can be held to widen.
final class NativeChatScrollIndicatorView: UIView, UIGestureRecognizerDelegate {
    private let gradientLayer = CAGradientLayer()
    private var hideWorkItem: DispatchWorkItem?
    private var growGesture: UILongPressGestureRecognizer?
    private var wantsVisible = false
    private var visible = false
    private var dark = false
    private var darkSurface: UIColor?
    private var expanded = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = true
        isOpaque = false
        backgroundColor = .clear
        isHidden = true
        alpha = 0
        isExclusiveTouch = false
        layer.zPosition = 10_000
        layer.masksToBounds = false
        layer.shadowOpacity = 0
        layer.shadowRadius = 0
        layer.shadowOffset = .zero
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1)
        gradientLayer.locations = [0, 1]
        gradientLayer.cornerRadius = 1.5
        gradientLayer.masksToBounds = true
        gradientLayer.borderWidth = 0
        layer.addSublayer(gradientLayer)
        let grow = UILongPressGestureRecognizer(
            target: self,
            action: #selector(handleGrowGesture(_:))
        )
        grow.minimumPressDuration = 0.16
        grow.allowableMovement = 8
        grow.cancelsTouchesInView = false
        grow.delaysTouchesBegan = false
        grow.delegate = self
        addGestureRecognizer(grow)
        growGesture = grow
        applyAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        applyThumbGeometry()
        CATransaction.commit()
    }

    private var thumbFrame: CGRect {
        guard expanded else {
            return bounds.insetBy(dx: 0.2, dy: 0)
        }
        let expandedWidth = max(bounds.width, 7.2)
        let horizontalOverflow = (expandedWidth - bounds.width) / 2
        return bounds.insetBy(dx: -horizontalOverflow, dy: 0)
    }

    override func point(
        inside point: CGPoint,
        with event: UIEvent?
    ) -> Bool {
        guard !isHidden, alpha > 0.05 else { return false }
        return bounds.insetBy(dx: -10, dy: -6).contains(point)
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        otherGestureRecognizer is UIPanGestureRecognizer
    }

    @objc private func handleGrowGesture(
        _ gesture: UILongPressGestureRecognizer
    ) {
        switch gesture.state {
        case .began:
            setExpanded(true)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .ended:
            setExpanded(false)
            fadeOut(after: 0.72)
        case .cancelled, .failed:
            setExpanded(false)
            fadeOut(after: 0.72)
        default:
            break
        }
    }

    private func setExpanded(_ value: Bool) {
        guard expanded != value else { return }
        expanded = value
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        CATransaction.begin()
        CATransaction.setDisableActions(reduceMotion)
        CATransaction.setAnimationDuration(0.15)
        CATransaction.setAnimationTimingFunction(
            CAMediaTimingFunction(name: .easeOut)
        )
        applyThumbGeometry()
        CATransaction.commit()
    }

    private func applyThumbGeometry() {
        gradientLayer.frame = thumbFrame
        gradientLayer.cornerRadius = gradientLayer.bounds.width / 2
    }

    func setDark(_ dark: Bool, surface: UIColor? = nil) {
        guard self.dark != dark || darkSurface != surface else { return }
        self.dark = dark
        darkSurface = surface
        applyAppearance()
    }

    private func applyAppearance() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let ink = dark
            ? (darkSurface ?? UIColor(hex: 0x151517))
            : UIColor.black.withAlphaComponent(0.28)
        gradientLayer.colors = [ink.cgColor, ink.cgColor]
        gradientLayer.borderWidth = 0
        gradientLayer.borderColor = UIColor.clear.cgColor
        layer.shadowOpacity = 0
        layer.shadowRadius = 0
        layer.shadowOffset = .zero
        CATransaction.commit()
    }

    func reveal() {
        hideWorkItem?.cancel()
        hideWorkItem = nil
        wantsVisible = true
        isHidden = false
        visible = true
        layer.removeAllAnimations()
        guard alpha < 0.99 else {
            alpha = 1
            transform = .identity
            return
        }
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        alpha = 0
        transform = .identity
        if reduceMotion {
            alpha = 1
            return
        }
        UIView.animate(
            withDuration: 0.12,
            delay: 0,
            options: [
                .beginFromCurrentState,
                .allowUserInteraction,
                .curveEaseOut
            ]
        ) {
            self.alpha = 1
        }
    }

    func fadeOut(after delay: TimeInterval = 0.46) {
        hideWorkItem?.cancel()
        wantsVisible = false
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            if self.expanded {
                self.hideWorkItem = nil
                self.wantsVisible = true
                self.alpha = 1
                self.visible = true
                self.isHidden = false
                return
            }
            UIView.animate(
                withDuration: UIAccessibility.isReduceMotionEnabled ? 0.01 : 0.24,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction]
            ) {
                self.alpha = 0
            } completion: { _ in
                self.transform = .identity
                self.setExpanded(false)
                if self.wantsVisible {
                    self.alpha = 1
                    self.visible = true
                    self.isHidden = false
                } else {
                    self.visible = false
                    self.isHidden = true
                }
            }
        }
        hideWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    func hideImmediately() {
        hideWorkItem?.cancel()
        hideWorkItem = nil
        wantsVisible = false
        visible = false
        layer.removeAllAnimations()
        alpha = 0
        transform = .identity
        isHidden = true
        if expanded {
            expanded = false
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            applyThumbGeometry()
            CATransaction.commit()
        }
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

private enum NativeChatRemovalEffect: Equatable {
    case hide
    case delete
}

private enum NativeChatParticleAssets {
    static let spark: CGImage? = {
        let size = CGSize(width: 14, height: 14)
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = 2
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { context in
            let cg = context.cgContext
            let center = CGPoint(x: 7, y: 7)
            let colors = [
                UIColor.white.withAlphaComponent(0.78).cgColor,
                UIColor(red: 0.78, green: 0.85, blue: 0.98, alpha: 0.34).cgColor,
                UIColor.clear.cgColor
            ] as CFArray
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 0.44, 1]
            ) {
                cg.drawRadialGradient(
                    gradient,
                    startCenter: center,
                    startRadius: 0,
                    endCenter: center,
                    endRadius: 7,
                    options: []
                )
            }
            let star = UIBezierPath()
            star.move(to: CGPoint(x: 7, y: 1.6))
            star.addQuadCurve(
                to: CGPoint(x: 12.4, y: 7),
                controlPoint: CGPoint(x: 7.75, y: 6.25)
            )
            star.addQuadCurve(
                to: CGPoint(x: 7, y: 12.4),
                controlPoint: CGPoint(x: 7.75, y: 7.75)
            )
            star.addQuadCurve(
                to: CGPoint(x: 1.6, y: 7),
                controlPoint: CGPoint(x: 6.25, y: 7.75)
            )
            star.addQuadCurve(
                to: CGPoint(x: 7, y: 1.6),
                controlPoint: CGPoint(x: 6.25, y: 6.25)
            )
            UIColor.white.withAlphaComponent(0.90).setFill()
            star.fill()
        }.cgImage
    }()
}

func nativeChatMenuText(_ zh: String, _ en: String, _ ru: String) -> String {
    if Lang.isRussian { return ru }
    if Lang.isEnglish { return en }
    if Lang.isJapanese { return Tr(zh) }
    return zh
}

@MainActor
private func presentNativeChatDeleteConfirmation(
    from view: UIView?,
    onCancel: @escaping () -> Void,
    onConfirm: @escaping () -> Void
) {
    guard let view else {
        onCancel()
        return
    }
    SystemHaptics.warning()
    presentNativeChatDeleteCard(
        from: view,
        title: Tr("删除这个会话？"),
        message: Tr("删除后，这个会话会从你的列表中移除。"),
        onCancel: onCancel,
        onConfirm: onConfirm
    )
}

/// 会话页使用 UITableView 的原生点击与长按上下文菜单。行高、预取、选中
/// 和长按预览都由 UIKit 运行时负责，业务操作只走同一套会话状态机。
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
    var allowsContextMenu = true
    var registersScroll = true
    var allowsReorder = false
    var canReorderItem: ((Item) -> Bool)? = nil
    var onReorder: (([Item.ID]) -> Void)? = nil
    var darkSurface: UIColor? = nil
    var selectedItemID: Item.ID? = nil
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
                    allowsContextMenu: allowsContextMenu,
                    registersScroll: registersScroll,
                    allowsReorder: allowsReorder,
                    canReorderItem: canReorderItem,
                    onReorder: onReorder,
                    darkSurface: darkSurface,
                    selectedItemID: selectedItemID,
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
        table.showsVerticalScrollIndicator = false
        table.indicatorStyle = dark ? .white : .black
        table.contentInsetAdjustmentBehavior = .never
        table.keyboardDismissMode = .interactive
        table.scrollsToTop = true
        table.allowsSelection = true
        table.allowsSelectionDuringEditing = false
        table.allowsMultipleSelection = false
        table.sectionHeaderTopPadding = 0
        configureScrollEdgeEffects(for: table)
        if context.coordinator.registersScroll {
            NativeChatListScrollRegistry.shared.chats = table
        }
        table.delegate = context.coordinator
        table.prefetchDataSource = context.coordinator
        configureDragAndDrop(for: table, coordinator: context.coordinator)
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
        let scrollIndicator = NativeChatScrollIndicatorView()
        scrollIndicator.setDark(
            dark,
            surface: context.coordinator.darkSurface
        )
        table.addSubview(scrollIndicator)
        context.coordinator.scrollIndicator = scrollIndicator
        context.coordinator.itemsRevision = revision
        context.coordinator.apply(items, animated: false)
        return controller
    }

    func updateUIViewController(_ controller: UITableViewController,
                                context: Context) {
        context.coordinator.row = row
        context.coordinator.height = height
        context.coordinator.nativeRow = nativeRow
        context.coordinator.allowsContextMenu = allowsContextMenu
        context.coordinator.registersScroll = registersScroll
        context.coordinator.allowsReorder = allowsReorder
        context.coordinator.canReorderItem = canReorderItem
        context.coordinator.onReorder = onReorder
        context.coordinator.darkSurface = darkSurface
        let selectionChanged =
            context.coordinator.selectedItemID != selectedItemID
        context.coordinator.selectedItemID = selectedItemID
        controller.tableView.overrideUserInterfaceStyle = dark ? .dark : .light
        controller.tableView.showsVerticalScrollIndicator = false
        controller.tableView.indicatorStyle = dark ? .white : .black
        configureDragAndDrop(
            for: controller.tableView,
            coordinator: context.coordinator
        )
        context.coordinator.scrollIndicator?.setDark(
            dark,
            surface: darkSurface
        )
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
        if selectionChanged {
            context.coordinator.reconfigureNativeRowsForSelection()
        }
        context.coordinator.onOffsetChange = onOffsetChange
        context.coordinator.onZoneChange = onZoneChange
        context.coordinator.onApproachingStart = onApproachingStart
        context.coordinator.onApproachingEnd = onApproachingEnd
        context.coordinator.onRefresh = onRefresh
        context.coordinator.allowInsertionDuringScroll = allowInsertionDuringScroll
        configureScrollEdgeEffects(for: controller.tableView)
        context.coordinator.scheduleScrollPrewarm(
            on: controller.tableView
        )
    }

    private func configureDragAndDrop(
        for table: UITableView,
        coordinator: Coordinator
    ) {
        table.dragInteractionEnabled = coordinator.allowsReorder
        table.dragDelegate = coordinator.allowsReorder ? coordinator : nil
        table.dropDelegate = coordinator.allowsReorder ? coordinator : nil
    }

    private func configureScrollEdgeEffects(for table: UITableView) {
        guard #available(iOS 26.0, *) else { return }
        table.topEdgeEffect.style = .hard
        table.topEdgeEffect.isHidden = true
        table.bottomEdgeEffect.style = .hard
        table.bottomEdgeEffect.isHidden = true
    }

    final class Coordinator: NSObject,
                             UITableViewDelegate,
                             UITableViewDataSourcePrefetching,
                             UITableViewDragDelegate,
                             UITableViewDropDelegate {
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
        var allowsContextMenu: Bool
        var registersScroll: Bool
        var allowsReorder: Bool
        var canReorderItem: ((Item) -> Bool)?
        var onReorder: (([Item.ID]) -> Void)?
        var darkSurface: UIColor?
        var selectedItemID: Item.ID?
        weak var table: UITableView?
        fileprivate var scrollIndicator: NativeChatScrollIndicatorView?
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
        private var activeDragItemID: Item.ID?
        init(dark: Bool,
             onOffsetChange: @escaping (CGFloat) -> Void,
             onZoneChange: @escaping (Int) -> Void,
             onApproachingStart: @escaping () -> Void,
             onApproachingEnd: @escaping () -> Void,
             onRefresh: @escaping () -> Void,
             allowInsertionDuringScroll: Bool,
             height: @escaping (Item) -> CGFloat,
             nativeRow: ((Item) -> NativeChatRowConfiguration?)?,
             allowsContextMenu: Bool,
             registersScroll: Bool,
             allowsReorder: Bool,
             canReorderItem: ((Item) -> Bool)?,
             onReorder: (([Item.ID]) -> Void)?,
             darkSurface: UIColor?,
             selectedItemID: Item.ID?,
             row: @escaping (Item) -> Row) {
            self.dark = dark
            self.onOffsetChange = onOffsetChange
            self.onZoneChange = onZoneChange
            self.onApproachingStart = onApproachingStart
            self.onApproachingEnd = onApproachingEnd
            self.onRefresh = onRefresh
            self.allowInsertionDuringScroll = allowInsertionDuringScroll
            self.allowsContextMenu = allowsContextMenu
            self.registersScroll = registersScroll
            self.allowsReorder = allowsReorder
            self.canReorderItem = canReorderItem
            self.onReorder = onReorder
            self.darkSurface = darkSurface
            self.selectedItemID = selectedItemID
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
            guard let table else { return }
            DispatchQueue.main.async { [weak self, weak table] in
                guard let self, let table, self.table === table else { return }
                self.flushPendingItems()
                table.layoutIfNeeded()
                self.reconfigureVisibleRowsInPlace()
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
            if activeDragItemID != nil {
                pendingItems = next
                return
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
            let previousOffset = table.contentOffset
            let minimumYBeforeApply = -table.adjustedContentInset.top
            let keepsTopAnchor = previousOffset.y <= minimumYBeforeApply + 2
            let isPurePermutation = nextOrder.count == order.count
                && Set(nextOrder) == Set(order)
            /* WeChat keeps the row under the reader's eye completely rigid.
               A pure activity reorder is only a permutation of the current
               rows, so applying it away from the top cannot add information
               the user needs immediately. Keep the existing list order,
               refresh the same visible cells in place, and commit the new
               order atomically after the reader returns to the top. Structural
               changes such as delete, pin or filter replacement still take
               the anchored snapshot path below. */
            if isPurePermutation, !keepsTopAnchor {
                pendingItems = next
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
            let visibleAnchor = visibleOrderAnchor(
                in: table,
                dataSource: dataSource,
                targetOrder: nextOrder
            )
            applyGeneration += 1
            let generation = applyGeneration
            lookup = nextLookup

            var snapshot = NSDiffableDataSourceSnapshot<Int, Item.ID>()
            snapshot.appendSections([0])
            snapshot.appendItems(nextOrder, toSection: 0)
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
                self.refreshVisibleRows(ids: Set(reload))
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
                /* Diffable completion can land on the next run-loop turn.
                   Restore synchronously as well when UIKit already committed
                   this non-animated snapshot, so no frame is shown at the
                   pre-restore offset. */
                if !table.isTracking,
                   !table.isDragging,
                   !table.isDecelerating {
                    table.layoutIfNeeded()
                    restoreViewport(
                        previousOffset: previousOffset,
                        keepsTopAnchor: keepsTopAnchor,
                        visibleAnchor: visibleAnchor,
                        offsetAdjustment: offsetAdjustment
                    )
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
            }
        }

        /// Keep the conversation row the user is actually looking at fixed
        /// while rows above it are inserted or reordered. Anchoring the common
        /// prefix is correct mathematically but can be far outside the viewport
        /// and lets layout/polish differences accumulate into a visible hop.
        private func visibleOrderAnchor(
            in table: UITableView,
            dataSource: UITableViewDiffableDataSource<Int, Item.ID>,
            targetOrder: [Item.ID]
        ) -> (id: Item.ID, offset: CGFloat)? {
            let visible = (table.indexPathsForVisibleRows ?? []).sorted()
            guard !visible.isEmpty else { return nil }
            let targetPositions = Dictionary(
                uniqueKeysWithValues: targetOrder.enumerated().map {
                    ($0.element, $0.offset)
                }
            )
            let candidates = visible.compactMap { indexPath
                -> (id: Item.ID, offset: CGFloat, shift: Int, row: Int)? in
                guard indexPath.row >= 2,
                      let id = dataSource.itemIdentifier(for: indexPath),
                      let targetRow = targetPositions[id] else {
                    return nil
                }
                let offset = table.rectForRow(at: indexPath).minY
                    - table.contentOffset.y
                return (
                    id,
                    offset,
                    abs(targetRow - indexPath.row),
                    indexPath.row
                )
            }
            /* If one visible chat receives a message and moves to the top,
               anchoring that row would drag the whole viewport with it.
               Keep the calmest visible row fixed instead; purely offscreen
               reorders then pass without any visible hop. */
            guard let anchor = candidates.min(by: { lhs, rhs in
                if lhs.shift != rhs.shift { return lhs.shift < rhs.shift }
                return lhs.row < rhs.row
            }) else { return nil }
            return (anchor.id, anchor.offset)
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
            updateScrollIndicator(
                in: scrollView,
                reveal: scrollView.isDragging || scrollView.isDecelerating
            )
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
                }?.update(progress: pullDistance / 72)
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

        func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            updateBouncePolicy(for: scrollView)
            updateScrollIndicator(in: scrollView, reveal: true)
            lastReportedTopState = scrollView.contentOffset.y > 8 ? 1 : 0
            // A no-op end request can leave this latch set when the caller is
            // processing a stale SwiftUI snapshot. Every new physical gesture
            // must get one fresh runway opportunity; otherwise the list stops
            // permanently at an arbitrary loaded boundary.
            endRequestInFlight = false
            startRequestInFlight = false
        }

        func scrollViewDidEndDragging(_ scrollView: UIScrollView,
                                      willDecelerate decelerate: Bool) {
            if !decelerate {
                scrollIndicator?.fadeOut()
                endRequestInFlight = false
                startRequestInFlight = false
                DispatchQueue.main.async { [weak self] in
                    self?.flushPendingItems()
                }
            }
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            scrollIndicator?.fadeOut()
            endRequestInFlight = false
            startRequestInFlight = false
            DispatchQueue.main.async { [weak self] in
                self?.flushPendingItems()
            }
        }

        func scrollViewDidScrollToTop(_ scrollView: UIScrollView) {
            DispatchQueue.main.async { [weak self] in
                self?.flushPendingItems()
            }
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
                cell.contentView.alpha = 1
                cell.layer.removeAllAnimations()
                cell.contentView.layer.removeAllAnimations()
                (cell as? NativeChatRowCell)?.resetRowPresentation()
            }
        }

        func tableView(_ tableView: UITableView,
                       didEndDisplaying cell: UITableViewCell,
                       forRowAt indexPath: IndexPath) {
            UIView.performWithoutAnimation {
                cell.contentView.alpha = 1
                cell.layer.removeAllAnimations()
                cell.contentView.layer.removeAllAnimations()
                (cell as? NativeChatRowCell)?.resetRowPresentation()
            }
        }

        private func isReorderable(_ id: Item.ID) -> Bool {
            guard allowsReorder,
                  let item = lookup[id],
                  canReorderItem?(item) == true else {
                return false
            }
            return true
        }

        private func reorderableRowIndices() -> [Int] {
            order.indices.filter { isReorderable(order[$0]) }
        }

        /// Converts UIKit's table destination into an insertion slot in the
        /// contiguous reorderable chat run.
        private func reorderInsertionIndex(
            for destination: IndexPath,
            rows: [Int]
        ) -> Int? {
            guard let firstRow = rows.first,
                  let lastRow = rows.last else {
                return nil
            }
            guard destination.row >= firstRow,
                  destination.row <= lastRow + 1 else {
                return nil
            }
            return rows.filter { $0 < destination.row }.count
        }

        func tableView(
            _ tableView: UITableView,
            itemsForBeginning session: UIDragSession,
            at indexPath: IndexPath
        ) -> [UIDragItem] {
            guard allowsReorder,
                  let id = dataSource?.itemIdentifier(for: indexPath),
                  isReorderable(id) else {
                return []
            }
            let provider = NSItemProvider(
                object: String(describing: id) as NSString
            )
            let dragItem = UIDragItem(itemProvider: provider)
            dragItem.localObject = id
            return [dragItem]
        }

        func tableView(
            _ tableView: UITableView,
            dragPreviewParametersForRowAt indexPath: IndexPath
        ) -> UIDragPreviewParameters? {
            guard let cell = tableView.cellForRow(
                at: indexPath
            ) as? NativeChatRowCell else {
                return nil
            }
            return cell.dragPreviewParameters()
        }

        func tableView(
            _ tableView: UITableView,
            dragSessionWillBegin session: UIDragSession
        ) {
            activeDragItemID = session.items.first.flatMap {
                $0.localObject as? Item.ID
            }
            scrollIndicator?.hideImmediately()
        }

        func tableView(
            _ tableView: UITableView,
            dragSessionDidEnd session: UIDragSession
        ) {
            activeDragItemID = nil
            DispatchQueue.main.async { [weak self] in
                self?.flushPendingItems()
            }
        }

        func tableView(
            _ tableView: UITableView,
            dragSessionIsRestrictedToDraggingApplication session: UIDragSession
        ) -> Bool {
            true
        }

        func tableView(
            _ tableView: UITableView,
            dragSessionAllowsMoveOperation session: UIDragSession
        ) -> Bool {
            true
        }

        func tableView(
            _ tableView: UITableView,
            canHandle session: UIDropSession
        ) -> Bool {
            guard allowsReorder,
                  session.localDragSession != nil,
                  session.items.count == 1,
                  let item = session.items.first,
                  let id = item.localObject as? Item.ID else {
                return false
            }
            return isReorderable(id)
        }

        func tableView(
            _ tableView: UITableView,
            dropSessionDidUpdate session: UIDropSession,
            withDestinationIndexPath destinationIndexPath: IndexPath?
        ) -> UITableViewDropProposal {
            guard allowsReorder,
                  session.localDragSession != nil,
                  session.items.count == 1,
                  let destinationIndexPath,
                  let item = session.items.first,
                  let sourceID = item.localObject as? Item.ID,
                  isReorderable(sourceID),
                  reorderInsertionIndex(
                    for: destinationIndexPath,
                    rows: reorderableRowIndices()
                  ) != nil else {
                return UITableViewDropProposal(operation: .forbidden)
            }
            return UITableViewDropProposal(
                operation: .move,
                intent: .insertAtDestinationIndexPath
            )
        }

        func tableView(
            _ tableView: UITableView,
            performDropWith coordinator: UITableViewDropCoordinator
        ) {
            guard let destination = coordinator.items.first else { return }
            let dragItem = destination.dragItem
            let fullRows = reorderableRowIndices()
            guard let sourceID = dragItem.localObject as? Item.ID,
                  isReorderable(sourceID),
                  let destinationIndexPath = coordinator.destinationIndexPath,
                  let insertion = reorderInsertionIndex(
                    for: destinationIndexPath,
                    rows: fullRows
                  ) else {
                return
            }
            let reorderedBeforeMove = fullRows.map { order[$0] }
            guard let sourceReorderIndex = reorderedBeforeMove.firstIndex(
                of: sourceID
            ) else { return }

            var nextReorderable = reorderedBeforeMove
            var destinationIndex = insertion
            if destinationIndex > sourceReorderIndex {
                destinationIndex -= 1
            }
            destinationIndex = max(
                0,
                min(nextReorderable.count - 1, destinationIndex)
            )
            let moved = nextReorderable.remove(at: sourceReorderIndex)
            nextReorderable.insert(moved, at: destinationIndex)

            guard nextReorderable != reorderedBeforeMove,
                  let dataSource else {
                if let sourcePath = destination.sourceIndexPath {
                    coordinator.drop(dragItem, toRowAt: sourcePath)
                }
                return
            }

            var iterator = nextReorderable.makeIterator()
            var nextOrder = order
            for offset in fullRows {
                guard let replacement = iterator.next() else { break }
                nextOrder[offset] = replacement
            }
            guard let finalRow = nextOrder.firstIndex(of: sourceID) else {
                return
            }

            applyGeneration += 1
            order = nextOrder
            appliedItemCount = nextOrder.count
            endRequestInFlight = false
            pendingItems = nil
            var snapshot = NSDiffableDataSourceSnapshot<Int, Item.ID>()
            snapshot.appendSections([0])
            snapshot.appendItems(nextOrder, toSection: 0)
            dataSource.apply(snapshot, animatingDifferences: true)
            coordinator.drop(
                dragItem,
                toRowAt: IndexPath(row: finalRow, section: 0)
            )
            SystemHaptics.selection()
            onReorder?(nextReorderable)
        }

    func tableView(
        _ tableView: UITableView,
        contextMenuConfigurationForRowAt indexPath: IndexPath,
        point: CGPoint
    ) -> UIContextMenuConfiguration? {
        guard allowsContextMenu else { return nil }
        guard let id = dataSource?.itemIdentifier(for: indexPath),
                  let entry = lookup[id],
                  let configuration = nativeRow?(entry) else { return nil }
            return UIContextMenuConfiguration(
                identifier: configuration.chatId as NSString,
                previewProvider: { [weak self, weak tableView] in
                    guard let self, let tableView else { return nil }
                    return self.chatMenuPreview(
                        in: tableView,
                        at: indexPath,
                        chatId: configuration.chatId
                    )
                }
            ) { [weak self, weak tableView] _ in
                guard let self, let tableView else { return nil }
                return self.chatContextMenu(
                    for: configuration,
                    from: tableView,
                    at: indexPath
                )
            }
        }

        private func chatMenuPreview(
            in tableView: UITableView,
            at indexPath: IndexPath,
            chatId: String
        ) -> UIViewController? {
            guard let id = dataSource?.itemIdentifier(for: indexPath),
                  let entry = lookup[id],
                  let current = nativeRow?(entry),
                  current.chatId == chatId else {
                return nil
            }
            let windowBounds = tableView.window?.bounds
                ?? UIScreen.main.bounds
            let compactLandscape = windowBounds.width > windowBounds.height
                && windowBounds.height < 600
            let cardWidth: CGFloat
            let cardHeight: CGFloat
            if compactLandscape {
                cardWidth = min(
                    350,
                    max(268, tableView.bounds.width - 20)
                )
                let idealHeight = min(290, max(250, cardWidth * 0.82))
                let availableHeight = max(248, windowBounds.height - 118)
                cardHeight = min(idealHeight, availableHeight)
            } else {
                cardWidth = min(
                    390,
                    max(296, tableView.bounds.width - 24)
                )
                let idealHeight = max(280, cardWidth * 1.22)
                let availableHeight = max(300, windowBounds.height - 176)
                cardHeight = min(min(470, availableHeight), idealHeight)
            }
            return NativeChatMenuPreviewController(
                model: NativeChatMenuPreviewModel(
                    configuration: current
                ),
                cardSize: CGSize(
                    width: floor(cardWidth),
                    height: floor(cardHeight)
                ),
                dark: dark
            )
        }

        private func chatContextMenu(
            for configuration: NativeChatRowConfiguration,
            from tableView: UITableView,
            at indexPath: IndexPath
        ) -> UIMenu {
            let pin = UIAction(
                title: nativeChatMenuText(
                    configuration.isPinned ? "取消置顶" : "置顶",
                    configuration.isPinned ? "Unpin" : "Pin",
                    configuration.isPinned ? "Открепить" : "Закрепить"
                ),
                image: UIImage(
                    systemName: configuration.isPinned
                        ? "pin.slash" : "pin"
                )
            ) { _ in
                UISelectionFeedbackGenerator().selectionChanged()
                configuration.onPin(!configuration.isPinned)
            }

            let unread = UIAction(
                title: nativeChatMenuText(
                    configuration.isManuallyUnread
                        ? "取消未读" : "标为未读",
                    configuration.isManuallyUnread
                        ? "Mark read" : "Mark unread",
                    configuration.isManuallyUnread
                        ? "Прочитано" : "Не прочитано"
                ),
                image: UIImage(
                    systemName: configuration.isManuallyUnread
                        ? "bell.slash" : "bell"
                )
            ) { _ in
                UISelectionFeedbackGenerator().selectionChanged()
                if configuration.isManuallyUnread {
                    configuration.onRead()
                } else {
                    configuration.onUnread()
                }
            }

            let hide = UIAction(
                title: nativeChatMenuText(
                    "不显示",
                    "Hide",
                    "Скрыть"
                ),
                image: UIImage(systemName: "eye.slash")
            ) { [weak self, weak tableView] _ in
                guard let self, let tableView else {
                    configuration.onHide()
                    return
                }
                self.animateContextRemoval(
                    in: tableView,
                    at: indexPath,
                    chatId: configuration.chatId,
                    effect: .hide
                ) {
                    configuration.onHide()
                }
            }

            let delete = UIAction(
                title: nativeChatMenuText(
                    "删除",
                    "Delete",
                    "Удалить"
                ),
                image: UIImage(systemName: "trash"),
                attributes: .destructive
            ) { [weak self, weak tableView] _ in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    guard let self, let table = tableView else { return }
                    MainActor.assumeIsolated {
                        presentNativeChatDeleteConfirmation(
                            from: table,
                            onCancel: {},
                            onConfirm: {
                                self.animateContextRemoval(
                                    in: table,
                                    at: indexPath,
                                    chatId: configuration.chatId,
                                    effect: .delete
                                ) {
                                    configuration.onDelete()
                                }
                            }
                        )
                    }
                }
            }

            return UIMenu(
                title: "",
                children: [
                    UIMenu(
                        title: "",
                        options: .displayInline,
                        children: [pin, unread]
                    ),
                    UIMenu(
                        title: "",
                        options: .displayInline,
                        children: [hide]
                    ),
                    UIMenu(
                        title: "",
                        options: .displayInline,
                        children: [delete]
                    )
                ]
            )
        }

        /// UIKit's context menu owns the long press, so the removal effect is
        /// layered over the live row instead of mutating the diffable kernel.
        /// The snapshot, frost veil and silver/ember sweep all stay local to
        /// one visible row and disappear as soon as the existing state machine
        /// removes it.
        private func animateContextRemoval(
            in tableView: UITableView,
            at indexPath: IndexPath,
            chatId: String,
            effect: NativeChatRemovalEffect,
            completion: @escaping () -> Void
        ) {
            guard !UIAccessibility.isReduceMotionEnabled,
                  let id = dataSource?.itemIdentifier(for: indexPath),
                  let entry = lookup[id],
                  let current = nativeRow?(entry),
                  current.chatId == chatId,
                  let cell = tableView.cellForRow(at: indexPath) else {
                completion()
                return
            }
            let cellSnapshot = cell.snapshotView(afterScreenUpdates: false)
            let contentSnapshot = cellSnapshot == nil
                ? cell.contentView.snapshotView(afterScreenUpdates: false)
                : nil
            guard let snapshot = cellSnapshot ?? contentSnapshot else {
                completion()
                return
            }

            let host = UIView(frame: cell.frame)
            host.backgroundColor = .clear
            host.clipsToBounds = true
            host.isUserInteractionEnabled = false
            host.layer.zPosition = 9_500
            snapshot.frame = cellSnapshot != nil
                ? cell.bounds
                : cell.contentView.frame
            host.addSubview(snapshot)

            let blur = UIVisualEffectView(
                effect: UIBlurEffect(
                    style: dark
                        ? .systemUltraThinMaterialDark
                        : .systemUltraThinMaterialLight
                )
            )
            blur.frame = host.bounds
            blur.alpha = 0
            blur.isUserInteractionEnabled = false
            host.addSubview(blur)

            let sheen = CAGradientLayer()
            sheen.frame = host.bounds
            let tint: UIColor = effect == .delete
                ? UIColor(red: 1.0, green: 0.30, blue: 0.36, alpha: 1)
                : UIColor(red: 0.74, green: 0.84, blue: 0.94, alpha: 1)
            let duration: TimeInterval = effect == .delete ? 0.34 : 0.27
            sheen.colors = [
                tint.withAlphaComponent(0).cgColor,
                tint.withAlphaComponent(0.05).cgColor,
                tint.withAlphaComponent(effect == .delete ? 0.34 : 0.24).cgColor,
                tint.withAlphaComponent(0.05).cgColor,
                tint.withAlphaComponent(0).cgColor
            ]
            sheen.locations = [0, 0.32, 0.50, 0.68, 1]
            sheen.startPoint = CGPoint(x: 0, y: 0.5)
            sheen.endPoint = CGPoint(x: 1, y: 0.5)
            let sweep = CABasicAnimation(keyPath: "transform.translation.x")
            sweep.fromValue = -host.bounds.width * 0.95
            sweep.toValue = host.bounds.width * 0.95
            sweep.duration = 0.38
            sweep.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            sheen.add(sweep, forKey: "xingyan.chat-removal.sheen")
            host.layer.addSublayer(sheen)

            let contour = CAShapeLayer()
            contour.frame = host.bounds
            contour.path = UIBezierPath(
                roundedRect: host.bounds.insetBy(dx: 1, dy: 1),
                cornerRadius: 13
            ).cgPath
            contour.fillColor = UIColor.clear.cgColor
            contour.strokeColor = tint.withAlphaComponent(
                effect == .delete ? 0.78 : 0.64
            ).cgColor
            contour.lineWidth = 1.2
            contour.shadowColor = tint.cgColor
            contour.shadowOpacity = effect == .delete ? 0.62 : 0.46
            contour.shadowRadius = 10
            contour.shadowOffset = .zero
            contour.opacity = 0
            host.layer.addSublayer(contour)

            let contourScale = CAKeyframeAnimation(
                keyPath: "transform.scale"
            )
            contourScale.values = [1.006, 1.0, 0.94]
            contourScale.keyTimes = [0, 0.32, 1]
            let contourFade = CAKeyframeAnimation(keyPath: "opacity")
            contourFade.values = [
                0,
                effect == .delete ? 0.88 : 0.74,
                0.34,
                0
            ]
            contourFade.keyTimes = [0, 0.16, 0.66, 1]
            let contourGroup = CAAnimationGroup()
            contourGroup.animations = [contourScale, contourFade]
            contourGroup.duration = duration
            contourGroup.timingFunction = CAMediaTimingFunction(
                name: .easeOut
            )
            contourGroup.fillMode = .both
            contourGroup.isRemovedOnCompletion = false
            contour.add(
                contourGroup,
                forKey: "xingyan.chat-removal.contour"
            )

            let peak: CGAffineTransform
            let final: CGAffineTransform
            switch effect {
            case .hide:
                peak = CGAffineTransform(translationX: 8, y: 0)
                    .scaledBy(x: 0.985, y: 0.95)
                final = CGAffineTransform(translationX: 22, y: 0)
                    .scaledBy(x: 0.955, y: 0.86)
                UISelectionFeedbackGenerator().selectionChanged()
            case .delete:
                peak = CGAffineTransform(translationX: 0, y: -1)
                    .scaledBy(x: 0.992, y: 0.985)
                final = CGAffineTransform(translationX: 0, y: -4)
                    .scaledBy(x: 0.972, y: 0.94)
                UIImpactFeedbackGenerator(style: .rigid)
                    .impactOccurred(intensity: 0.82)
            }

            cell.backgroundColor = .clear
            cell.contentView.alpha = 0
            tableView.addSubview(host)
            attachRemovalParticles(
                to: tableView,
                frame: cell.frame,
                effect: effect
            )
            UIView.animateKeyframes(
                withDuration: duration,
                delay: 0,
                options: [
                    .calculationModeCubic,
                    .beginFromCurrentState,
                    .allowUserInteraction
                ]
            ) {
                UIView.addKeyframe(
                    withRelativeStartTime: 0,
                    relativeDuration: 0.40
                ) {
                    host.transform = peak
                    host.layer.cornerRadius = 12
                    blur.alpha = effect == .delete ? 0.42 : 0.44
                }
                UIView.addKeyframe(
                    withRelativeStartTime: 0.26,
                    relativeDuration: 0.74
                ) {
                    host.transform = final
                    host.alpha = 0
                }
            } completion: { _ in
                completion()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                    [weak cell, weak host] in
                    host?.removeFromSuperview()
                    guard let cell, cell.window != nil else { return }
                    cell.backgroundColor = current.rowBackground
                    if cell.contentView.alpha < 0.01 {
                        UIView.animate(withDuration: 0.16) {
                            cell.contentView.alpha = 1
                        }
                    }
                }
            }
        }

        private func attachRemovalParticles(
            to tableView: UITableView,
            frame: CGRect,
            effect: NativeChatRemovalEffect
        ) {
            guard let spark = NativeChatParticleAssets.spark else { return }
            let deleting = effect == .delete
            let emitter = CAEmitterLayer()
            emitter.frame = frame
            emitter.emitterShape = .rectangle
            emitter.emitterMode = .volume
            emitter.emitterPosition = CGPoint(
                x: frame.width * 0.5,
                y: frame.height * 0.54
            )
            emitter.emitterSize = CGSize(
                width: max(1, frame.width - 18),
                height: max(1, frame.height * 0.54)
            )
            emitter.renderMode = dark ? .additive : .unordered
            emitter.zPosition = 9_600
            emitter.name = "xingyan.chat-removal.particles"
            emitter.beginTime = CACurrentMediaTime()
            emitter.birthRate = 1

            let dust = CAEmitterCell()
            dust.contents = spark
            dust.birthRate = deleting ? 1_520 : 920
            dust.lifetime = deleting ? 0.54 : 0.44
            dust.lifetimeRange = deleting ? 0.20 : 0.16
            dust.velocity = deleting ? 34 : 28
            dust.velocityRange = deleting ? 28 : 22
            dust.emissionLongitude = -.pi / 2
            dust.emissionRange = .pi * (deleting ? 1.18 : 1.06)
            dust.xAcceleration = deleting ? 4 : -3
            dust.yAcceleration = deleting ? -16 : -20
            dust.scale = deleting
                ? (dark ? 0.17 : 0.15)
                : (dark ? 0.14 : 0.12)
            dust.scaleRange = deleting ? 0.10 : 0.08
            dust.scaleSpeed = deleting ? -0.16 : -0.13
            dust.alphaRange = 0.28
            dust.alphaSpeed = deleting ? -1.72 : -1.48
            dust.spin = 0.55
            dust.spinRange = 1.8
            dust.color = (
                deleting
                    ? (dark
                        ? UIColor(
                            red: 0.86, green: 0.90,
                            blue: 0.98, alpha: 0.84
                        )
                        : UIColor(
                            red: 0.45, green: 0.52,
                            blue: 0.64, alpha: 0.46
                        ))
                    : (dark
                        ? UIColor(
                            red: 0.68, green: 0.85,
                            blue: 1.0, alpha: 0.82
                        )
                        : UIColor(
                            red: 0.33, green: 0.54,
                            blue: 0.74, alpha: 0.42
                        ))
            ).cgColor

            let ember = CAEmitterCell()
            ember.contents = spark
            ember.birthRate = deleting ? 480 : 300
            ember.lifetime = deleting ? 0.64 : 0.54
            ember.lifetimeRange = deleting ? 0.16 : 0.14
            ember.velocity = deleting ? 52 : 44
            ember.velocityRange = deleting ? 36 : 28
            ember.emissionLongitude = -.pi / 2
            ember.emissionRange = .pi * (deleting ? 1.55 : 1.22)
            ember.yAcceleration = deleting ? -24 : -15
            ember.scale = deleting
                ? (dark ? 0.11 : 0.10)
                : (dark ? 0.09 : 0.08)
            ember.scaleRange = 0.06
            ember.scaleSpeed = -0.12
            ember.alphaSpeed = deleting ? -1.38 : -1.16
            ember.spin = 0.8
            ember.spinRange = 2.4
            ember.color = (
                deleting
                    ? (dark
                        ? UIColor(
                            red: 1.0, green: 0.72,
                            blue: 0.78, alpha: 0.76
                        )
                        : UIColor(
                            red: 0.78, green: 0.46,
                            blue: 0.52, alpha: 0.48
                        ))
                    : (dark
                        ? UIColor(
                            red: 0.62, green: 0.82,
                            blue: 1.0, alpha: 0.70
                        )
                        : UIColor(
                            red: 0.32, green: 0.55,
                            blue: 0.78, alpha: 0.40
                        ))
            ).cgColor

            emitter.emitterCells = [dust, ember]
            tableView.layer.addSublayer(emitter)

            DispatchQueue.main.asyncAfter(
                deadline: .now() + (deleting ? 0.12 : 0.10)
            ) {
                [weak emitter] in
                guard let emitter else { return }
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                emitter.birthRate = 0
                CATransaction.commit()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.96) {
                [weak emitter] in
                emitter?.removeFromSuperlayer()
            }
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
            reconfigureVisibleRowsInPlace()
        }

        fileprivate func reconfigureNativeRowsForSelection() {
            guard let table, let dataSource else { return }
            for indexPath in table.indexPathsForVisibleRows ?? [] {
                guard let id = dataSource.itemIdentifier(
                    for: indexPath
                ),
                let cell = table.cellForRow(
                    at: indexPath
                ) as? NativeChatRowCell
                else { continue }
                cell.updateSelection(
                    selectedItemID == id,
                    animated: true
                )
            }
        }

        private func reconfigureVisibleRowsInPlace() {
            guard let table, let dataSource else { return }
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
            }
        }

        private func flushPendingItems() {
            guard let pendingItems else { return }
            self.pendingItems = nil
            apply(pendingItems, animated: false)
        }
    }
}
