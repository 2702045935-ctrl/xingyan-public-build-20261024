import SwiftUI
import UIKit

struct NativePlusPanel: UIViewRepresentable {
    let items: [PlusItem]
    let onTap: (PlusItem) -> Void
    let onLongPress: ((PlusItem) -> Bool)?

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
        view.update(items: items, onTap: onTap, onLongPress: onLongPress)
        return view
    }

    func updateUIView(_ view: NativePlusPanelView, context: Context) {
        view.update(items: items, onTap: onTap, onLongPress: onLongPress)
    }
}

final class NativePlusPanelView: UIView, UICollectionViewDataSource, UICollectionViewDelegate {
    private let collectionView: UICollectionView
    private let dots = UIStackView()
    private let hairline = UIView()
    private var items: [PlusItem] = []
    private var pages: [[PlusItem]] = []
    private var onTap: ((PlusItem) -> Void)?
    private var onLongPress: ((PlusItem) -> Bool)?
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

        hairline.backgroundColor = UIColor(C.hairline)
        addSubview(hairline)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(items: [PlusItem],
                onTap: @escaping (PlusItem) -> Void,
                onLongPress: ((PlusItem) -> Bool)?) {
        self.onTap = onTap
        self.onLongPress = onLongPress
        guard self.items != items else { return }
        self.items = items
        rebuildPages()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        hairline.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 0.5)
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
    private let box = UIView()
    private let icon = UIImageView()
    private let label = UILabel()
    private let fillGradient = CAGradientLayer()
    private let selectionFeedback = UISelectionFeedbackGenerator()

    init(item: PlusItem) {
        self.item = item
        super.init(frame: .zero)
        backgroundColor = .clear

        let tileHeight = XDesign.Layout.plusTile
        box.isUserInteractionEnabled = false
        box.backgroundColor = .clear
        box.layer.cornerRadius = XDesign.Radius.card
        box.layer.cornerCurve = .continuous
        box.layer.insertSublayer(fillGradient, at: 0)
        fillGradient.startPoint = CGPoint(x: 0.16, y: 0.04)
        fillGradient.endPoint = CGPoint(x: 0.86, y: 1)
        addSubview(box)

        let base = NativePlusTileView.color(for: item.action)
        fillGradient.colors = [
            NativePlusTileView.adjusted(base, brightness: 0.12).cgColor,
            NativePlusTileView.adjusted(base, brightness: -0.08).cgColor
        ]
        icon.contentMode = .scaleAspectFit
        icon.tintColor = .white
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
        let tileHeight = XDesign.Layout.plusTile
        let tileGap = XDesign.Space.xs
        box.frame = CGRect(
            x: (bounds.width - tileHeight) / 2,
            y: 6,
            width: tileHeight,
            height: tileHeight
        )
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fillGradient.frame = box.bounds
        fillGradient.cornerRadius = box.layer.cornerRadius
        fillGradient.cornerCurve = box.layer.cornerCurve
        CATransaction.commit()
        icon.frame = box.frame.insetBy(dx: tileHeight * 0.18,
                                       dy: tileHeight * 0.18)
        label.frame = CGRect(
            x: 2,
            y: box.frame.maxY + tileGap,
            width: bounds.width - 4,
            height: 17
        )
    }

    override var isHighlighted: Bool {
        didSet {
            UIViewPropertyAnimator.runningPropertyAnimator(
                withDuration: isHighlighted
                    ? XDesign.Motion.press
                    : XDesign.Motion.control,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction]
            ) {
                self.box.transform = self.isHighlighted
                    ? CGAffineTransform(scaleX: 0.94, y: 0.94)
                    : .identity
                self.box.alpha = self.isHighlighted ? 0.72 : 1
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

    private static func color(for action: String?) -> UIColor {
        switch (action ?? "").lowercased() {
        case "photo", "camera": return UIColor(C.green)
        case "video", "videocall": return UIColor(hex: 0xFF8A73)
        case "voice", "voicecall": return UIColor(hex: 0x64B5F6)
        case "location", "liveshare": return UIColor(hex: 0x4ECDC4)
        case "redpacket": return UIColor(hex: 0xF4634A)
        case "gift": return UIColor(hex: 0xFFC85C)
        case "starlight": return UIColor(hex: 0x9F7AFF)
        case "transfer": return UIColor(hex: 0xFFC24B)
        case "file": return UIColor(hex: 0x8A93FF)
        case "card": return UIColor(hex: 0xA0A4AE)
        case "favorite", "star": return UIColor(hex: 0xFFD34B)
        case "coupon": return UIColor(hex: 0xFF9F6B)
        case "music": return UIColor(hex: 0xB98CFF)
        case "screen": return UIColor(hex: 0x7FA6E8)
        case "chain", "link": return UIColor(hex: 0x74C0FC)
        case "vote": return UIColor(hex: 0x6FD3A8)
        default: return UIColor(hex: 0xA8ACB6)
        }
    }

    private static func adjusted(_ color: UIColor,
                                 brightness delta: CGFloat) -> UIColor {
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        guard color.getHue(&hue,
                           saturation: &saturation,
                           brightness: &brightness,
                           alpha: &alpha) else {
            return color
        }
        return UIColor(
            hue: hue,
            saturation: max(0, min(1, saturation - abs(delta) * 0.06)),
            brightness: max(0, min(1, brightness + delta)),
            alpha: alpha
        )
    }
}
