import SwiftUI
import UIKit
import Photos
import PhotosUI
import UniformTypeIdentifiers

struct NativePlusPanel: UIViewRepresentable {
    let items: [PlusItem]
    let onTap: (PlusItem) -> Void
    let onLongPress: ((PlusItem) -> Bool)?
    let onVerticalDrag: ((CGFloat, Bool) -> Void)?

    static func requiredHeight(for items: [PlusItem]) -> CGFloat {
        let rows = CGFloat(max(
            1,
            Int(ceil(
                Double(min(items.count, 8))
                    / Double(NativePlusPanelMetrics.columns)
            ))
        ))
        let gridPad = NativePlusPanelMetrics.gridPadding
        let gridGap = NativePlusPanelMetrics.rowGap
        let needed = gridPad * 2
            + rows * NativePlusPanelMetrics.rowHeight
            + max(0, rows - 1) * gridGap
            + NativePlusPanelMetrics.dotsHeight
        return max(panelH, needed)
    }

    func makeUIView(context: Context) -> NativePlusPanelView {
        let view = NativePlusPanelView()
        view.update(
            items: items,
            onTap: onTap,
            onLongPress: onLongPress,
            onVerticalDrag: onVerticalDrag
        )
        return view
    }

    func updateUIView(_ view: NativePlusPanelView, context: Context) {
        view.update(
            items: items,
            onTap: onTap,
            onLongPress: onLongPress,
            onVerticalDrag: onVerticalDrag
        )
    }
}

/// Native pull-up drawer for the chat "+" panel. It shares the aggregate
/// sheet's detents and drag affordance while retaining the existing
/// `ChatPlusPanelMaterial` glass surface.
struct PlusDrawerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    let items: [PlusItem]
    @ObservedObject var store: RecentPhotoStore
    let onTap: (PlusItem) -> Void
    let onLongPress: (PlusItem) -> Bool
    let onPickPhoto: (UIImage) -> Void
    let onOpenLibrary: () -> Void
    @State private var selectedDetent: PresentationDetent = .fraction(0.44)

    private var standardDetent: PresentationDetent {
        verticalSizeClass == .compact
            ? .fraction(0.72)
            : .fraction(0.44)
    }

    var body: some View {
        GeometryReader { proxy in
            let plusHeight = NativePlusPanel.requiredHeight(for: items)
            let landscape = proxy.size.width > proxy.size.height
            let topInset: CGFloat = 12
            let safeBottom = max(0, proxy.safeAreaInsets.bottom)
            let contentHeight = max(
                1,
                proxy.size.height - topInset - safeBottom
            )
            let railWidth = min(
                324,
                max(248, proxy.size.width * 0.36)
            )
            ZStack(
                alignment: landscape ? .trailing : .bottom
            ) {
                // 相册铺满同一张玻璃，缩进只给功能浮层让出触摸区，
                // 不创建第二个背景，也不产生独立分区。
                NativePlusAlbumPicker(
                    onPick: onPickPhoto,
                    onCancel: { dismiss() }
                )
                .frame(
                    width: proxy.size.width,
                    height: contentHeight
                )

                if landscape {
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(
                                color: bottomFade.opacity(0.72),
                                location: 0.45
                            ),
                            .init(
                                color: bottomFade.opacity(0.96),
                                location: 1
                            )
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: railWidth + 46)
                    .frame(maxHeight: .infinity)
                    .allowsHitTesting(false)
                } else {
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(
                                color: bottomFade.opacity(0.72),
                                location: 0.42
                            ),
                            .init(
                                color: bottomFade.opacity(0.96),
                                location: 1
                            )
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: plusHeight + 36)
                    .frame(maxWidth: .infinity)
                    .allowsHitTesting(false)
                }

                NativePlusPanel(
                    items: items,
                    onTap: onTap,
                    onLongPress: onLongPress,
                    onVerticalDrag: handleDrawerDrag
                )
                .frame(
                    width: landscape ? railWidth : nil,
                    height: landscape ? contentHeight : plusHeight
                )
                .frame(
                    maxWidth: landscape ? nil : .infinity,
                    alignment: landscape ? .trailing : .bottom
                )
            }
            .frame(
                width: proxy.size.width,
                height: contentHeight,
                alignment: landscape ? .trailing : .bottom
            )
            .padding(.top, topInset)
            .padding(.bottom, safeBottom)
            .frame(
                width: proxy.size.width,
                height: proxy.size.height,
                alignment: .center
            )
            .background {
                ChatPlusPanelMaterial()
                    .ignoresSafeArea(edges: .bottom)
            }
        }
        .overlay(alignment: .top) {
            plusDrawerDragRail
        }
        .modifier(
            PlusDrawerPresentationModifier(selection: $selectedDetent)
        )
        .onChange(of: verticalSizeClass) { _ in
            if selectedDetent != .large {
                selectedDetent = standardDetent
            }
        }
    }

    private var bottomFade: Color {
        Color(
            uiColor: scheme == .dark
                ? .systemBackground
                : .secondarySystemBackground
        )
    }

    /// Native sheets already draw the grabber. This transparent rail sits
    /// above PHPicker so dragging that visible grabber never gets swallowed
    /// by the embedded photo browser's scroll view.
    private var plusDrawerDragRail: some View {
        Color.clear
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .contentShape(RoundedRectangle(cornerRadius: 0))
            .highPriorityGesture(
                DragGesture(minimumDistance: 2, coordinateSpace: .global)
                    .onChanged { value in
                        handleDrawerDrag(
                            value.translation.height,
                            ended: false
                        )
                    }
                    .onEnded { value in
                        handleDrawerDrag(
                            value.translation.height,
                            ended: true
                        )
                    }
            )
            .accessibilityHidden(true)
    }

    private func handleDrawerDrag(_ dy: CGFloat, ended: Bool) {
        if dy < -30, selectedDetent != .large {
            selectedDetent = .large
        } else if dy > 34, selectedDetent == .large {
            selectedDetent = standardDetent
        }
        if ended {
            if dy > 82, selectedDetent != .large {
                dismiss()
            } else if dy < -24 {
                selectedDetent = .large
            } else if dy > 24 {
                selectedDetent = standardDetent
            }
        }
    }
}

/// System Photos picker embedded beneath the attachment shortcuts. It keeps
/// the album browser, search, limited-library controls and iCloud delivery
/// entirely in Apple's out-of-process PHPicker UI.
struct NativePlusAlbumPicker: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick, onCancel: onCancel)
    }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        configuration.preferredAssetRepresentationMode = .current
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        picker.view.backgroundColor = .clear
        Self.makeSeamless(picker.view)
        DispatchQueue.main.async { [weak view = picker.view] in
            Self.makeSeamless(view)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
            [weak view = picker.view] in
            Self.makeSeamless(view)
        }
        return picker
    }

    func updateUIViewController(_ controller: PHPickerViewController,
                                context: Context) {
        context.coordinator.onPick = onPick
        context.coordinator.onCancel = onCancel
        Self.makeSeamless(controller.view)
    }

    private static func makeSeamless(_ root: UIView?) {
        guard let root else { return }
        func clear(_ view: UIView) {
            let name = String(describing: type(of: view))
            if view === root
                || view is UIScrollView
                || name.contains("CollectionView")
                || name.contains("ScrollView") {
                view.backgroundColor = .clear
                view.isOpaque = false
                view.layer.isOpaque = false
                if let collection = view as? UICollectionView {
                    collection.backgroundView = nil
                }
            }
            view.subviews.forEach(clear)
        }
        clear(root)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        var onPick: (UIImage) -> Void
        var onCancel: () -> Void
        private var loading = false

        init(onPick: @escaping (UIImage) -> Void,
             onCancel: @escaping () -> Void) {
            self.onPick = onPick
            self.onCancel = onCancel
        }

        func picker(_ picker: PHPickerViewController,
                    didFinishPicking results: [PHPickerResult]) {
            guard let result = results.first else {
                onCancel()
                return
            }
            guard !loading else { return }
            loading = true
            let provider = result.itemProvider
            let type = provider.registeredTypeIdentifiers.first {
                UTType($0)?.conforms(to: .image) == true
            } ?? UTType.image.identifier
            provider.loadDataRepresentation(forTypeIdentifier: type) {
                [weak self] data, _ in
                guard let self else { return }
                if let data {
                    DispatchQueue.global(qos: .userInitiated).async {
                        let image = RemoteImage.downsampled(
                            data,
                            maxSide: 2400
                        )
                        DispatchQueue.main.async {
                            self.loading = false
                            if let image {
                                self.onPick(image)
                            } else {
                                UIAccessibility.post(
                                    notification: .announcement,
                                    argument: Tr("照片读取失败")
                                )
                            }
                        }
                    }
                    return
                }
                guard provider.canLoadObject(ofClass: UIImage.self) else {
                    DispatchQueue.main.async {
                        self.loading = false
                        UIAccessibility.post(
                            notification: .announcement,
                            argument: Tr("照片读取失败")
                        )
                    }
                    return
                }
                provider.loadObject(ofClass: UIImage.self) { object, _ in
                    DispatchQueue.main.async {
                        self.loading = false
                        if let image = object as? UIImage {
                            self.onPick(image)
                        } else {
                            UIAccessibility.post(
                                notification: .announcement,
                                argument: Tr("照片读取失败")
                            )
                        }
                    }
                }
            }
        }
    }
}

private enum NativePlusPanelMetrics {
    static let columns = 4
    static let gridPadding = XDesign.Space.xs
    static let rowGap = XDesign.Space.xs
    static let rowLabelSpace: CGFloat = 22

    static var rowHeight: CGFloat {
        XDesign.Layout.plusTile + XDesign.Space.xs + rowLabelSpace
    }

    static var dotsHeight: CGFloat {
        L.v(20, 5.6, 24)
    }
}

private struct PlusDrawerPresentationModifier: ViewModifier {
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    let selection: Binding<PresentationDetent>

    private var detents: Set<PresentationDetent> {
        verticalSizeClass == .compact
            ? [.fraction(0.72), .large]
            : [.fraction(0.44), .large]
    }

    private var backgroundInteractionLimit: PresentationDetent {
        verticalSizeClass == .compact
            ? .fraction(0.78)
            : .fraction(0.52)
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16.4, *) {
            content
                .presentationDetents(detents, selection: selection)
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.clear)
                .presentationBackgroundInteraction(
                    .enabled(upThrough: backgroundInteractionLimit)
                )
                .presentationCornerRadius(XDesign.Radius.sheet + 2)
        } else {
            content
                .presentationDetents(
                    [.medium, .large],
                    selection: selection
                )
                .presentationDragIndicator(.visible)
        }
    }
}

final class NativePlusPanelView: UIView, UICollectionViewDataSource, UICollectionViewDelegate, UIGestureRecognizerDelegate {
    private let collectionView: UICollectionView
    private let dots = UIStackView()
    private var items: [PlusItem] = []
    private var pages: [[PlusItem]] = []
    private var onTap: ((PlusItem) -> Void)?
    private var onLongPress: ((PlusItem) -> Bool)?
    private var onVerticalDrag: ((CGFloat, Bool) -> Void)?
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

        let drawerPan = UIPanGestureRecognizer(
            target: self,
            action: #selector(handleDrawerPan(_:))
        )
        drawerPan.delegate = self
        drawerPan.cancelsTouchesInView = false
        addGestureRecognizer(drawerPan)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(items: [PlusItem],
                onTap: @escaping (PlusItem) -> Void,
                onLongPress: ((PlusItem) -> Bool)?,
                onVerticalDrag: ((CGFloat, Bool) -> Void)? = nil) {
        self.onTap = onTap
        self.onLongPress = onLongPress
        self.onVerticalDrag = onVerticalDrag
        guard self.items != items else { return }
        self.items = items
        rebuildPages()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let dotsHeight = NativePlusPanelMetrics.dotsHeight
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

    @objc private func handleDrawerPan(_ gesture: UIPanGestureRecognizer) {
        let dy = gesture.translation(in: window).y
        switch gesture.state {
        case .changed:
            onVerticalDrag?(dy, false)
        case .ended:
            onVerticalDrag?(dy, true)
        default:
            break
        }
    }

    override func gestureRecognizerShouldBegin(
        _ gestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else {
            return true
        }
        let translation = pan.translation(in: window)
        return abs(translation.y) > 9
            && abs(translation.y) > abs(translation.x) * 1.25
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer:
            UIGestureRecognizer
    ) -> Bool {
        true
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
    private let columns = NativePlusPanelMetrics.columns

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
        let gridPad = NativePlusPanelMetrics.gridPadding
        let gridGap = XDesign.Space.xs
        let rowGap = NativePlusPanelMetrics.rowGap
        let rowHeight = NativePlusPanelMetrics.rowHeight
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
        let usable = max(
            1,
            width
                - gridPad * 2
                - gridGap * CGFloat(max(0, columns - 1))
        )
        let tileWidth = usable / CGFloat(columns)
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
    private let box = UIView()
    private let icon = UIImageView()
    private let label = UILabel()
    private let fillGradient = CAGradientLayer()
    private let selectionFeedback = UISelectionFeedbackGenerator()

    init(item: PlusItem) {
        self.item = item
        super.init(frame: .zero)
        backgroundColor = .clear

        box.isUserInteractionEnabled = false
        box.backgroundColor = .clear
        box.layer.cornerCurve = .continuous
        box.layer.insertSublayer(fillGradient, at: 0)
        fillGradient.startPoint = CGPoint(x: 0.5, y: 0)
        fillGradient.endPoint = CGPoint(x: 0.5, y: 1)
        addSubview(box)

        icon.contentMode = .scaleAspectFit
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(
            pointSize: L.v(24, 7.2, 27),
            weight: .semibold
        )
        icon.image = UIImage(systemName: NativePlusTileView.symbol(for: item.action))
        icon.isUserInteractionEnabled = false
        addSubview(icon)

        label.text = chatEntryLabel(item.label, action: item.action)
        label.font = .systemFont(ofSize: L.v(12.5, 3.8, 14), weight: .medium)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.lineBreakMode = .byTruncatingTail
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.78
        label.isUserInteractionEnabled = false
        addSubview(label)

        applyNeutralSurface()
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
        let tileGap = XDesign.Space.xs
        let tileSide: CGFloat = 48
        box.frame = CGRect(
            x: (bounds.width - tileSide) / 2,
            y: 4,
            width: tileSide,
            height: tileSide
        )
        box.layer.cornerRadius = 16
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fillGradient.frame = box.bounds
        fillGradient.cornerRadius = box.layer.cornerRadius
        fillGradient.cornerCurve = box.layer.cornerCurve
        CATransaction.commit()
        let iconSide: CGFloat = 21
        icon.frame = CGRect(
            x: box.frame.midX - iconSide / 2,
            y: box.frame.midY - iconSide / 2,
            width: iconSide,
            height: iconSide
        )
        label.frame = CGRect(
            x: 2,
            y: box.frame.maxY + tileGap,
            width: bounds.width - 4,
            height: 17
        )
    }

    override var isHighlighted: Bool {
        didSet {
            let animator = UIViewPropertyAnimator(
                duration: isHighlighted ? 0.12 : 0.30,
                dampingRatio: isHighlighted ? 0.90 : 0.68
            ) {
                self.box.transform = self.isHighlighted
                    ? CGAffineTransform(scaleX: 0.94, y: 0.94)
                    : .identity
                self.box.alpha = self.isHighlighted ? 0.78 : 1
            }
            animator.startAnimation()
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
        case "photo": return "photo.on.rectangle.angled"
        case "camera": return "camera.fill"
        case "video", "videocall": return "video.fill"
        case "voice", "voicecall": return "phone.fill"
        case "location": return "location.fill"
        case "liveshare": return "location.circle.fill"
        case "file": return "doc.fill"
        case "card", "contact": return "person.crop.rectangle"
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

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        guard traitCollection.userInterfaceStyle
            != previousTraitCollection?.userInterfaceStyle else {
            return
        }
        applyNeutralSurface()
    }

    private func applyNeutralSurface() {
        let isDark = traitCollection.userInterfaceStyle == .dark
        let top = isDark
            ? UIColor(white: 0.29, alpha: 0.97)
            : UIColor(white: 0.985, alpha: 0.99)
        let bottom = isDark
            ? UIColor(white: 0.21, alpha: 0.97)
            : UIColor(white: 0.91, alpha: 0.99)
        fillGradient.colors = [top.cgColor, bottom.cgColor]
        box.layer.borderWidth = 0.6
        box.layer.borderColor = (
            isDark
                ? UIColor.white.withAlphaComponent(0.11)
                : UIColor.black.withAlphaComponent(0.055)
        ).cgColor
        icon.tintColor = isDark
            ? UIColor.white.withAlphaComponent(0.90)
            : UIColor(white: 0.17, alpha: 0.90)
    }
}
