import SwiftUI
import UIKit

private final class NativeGameHallImageLoader {
    static let shared = NativeGameHallImageLoader()

    private let cache = NSCache<NSString, UIImage>()
    private let lock = NSLock()
    private var inFlight: [String: Task<UIImage?, Never>] = [:]

    private init() {
        cache.countLimit = 320
        cache.totalCostLimit = 48 * 1024 * 1024
    }

    func cached(path: String) -> UIImage? {
        guard !path.isEmpty else { return nil }
        return cache.object(forKey: key(path) as NSString)
    }

    func image(path: String) async -> UIImage? {
        guard !path.isEmpty else { return nil }
        let cacheKey = key(path)
        if let hit = cache.object(forKey: cacheKey as NSString) {
            return hit
        }

        lock.lock()
        if let task = inFlight[cacheKey] {
            lock.unlock()
            return await task.value
        }
        let task = Task<UIImage?, Never> {
            let stable = ImageCacheKey.stablePath(path)
            var data = await Task.detached(priority: .utility) {
                ImageStore.shared.diskRead(stable)
            }.value
            if data == nil, path.hasPrefix("data:"),
               let comma = path.firstIndex(of: ",") {
                let payload = String(path[path.index(after: comma)...])
                    .split(separator: "#", maxSplits: 1)[0]
                data = Data(
                    base64Encoded: String(payload),
                    options: .ignoreUnknownCharacters
                )
            }
            if data == nil, let url = API.shared.assetURL(path) {
                data = try? await API.shared.imageData(url)
            }
            guard let data else { return nil }
            return await Task.detached(priority: .userInitiated) {
                RemoteImage.downsampled(data, maxSide: 520)
            }.value
        }
        inFlight[cacheKey] = task
        lock.unlock()

        let image = await task.value
        lock.lock()
        inFlight.removeValue(forKey: cacheKey)
        lock.unlock()
        if let image {
            cache.setObject(
                image,
                forKey: cacheKey as NSString,
                cost: Int(image.size.width * image.size.height * 4)
            )
        }
        return image
    }

    func prefetch(_ path: String) {
        guard !path.isEmpty, cached(path: path) == nil else { return }
        Task(priority: .utility) {
            _ = await image(path: path)
        }
    }

    private func key(_ path: String) -> String {
        ImageCacheKey.stablePath(path) + "#game-hall-520"
    }
}

private final class NativeGameHallCell: UICollectionViewCell {
    static let reuseID = "NativeGameHallCell"
    static let itemHeight: CGFloat = 220

    private let shell = UIView()
    private let header = UIView()
    private let headerGradient = CAGradientLayer()
    private let playLabel = UILabel()
    private let nameLabel = UILabel()
    private let liveDot = UIView()
    private let screen = UIImageView()
    private let screenShade = UIView()
    private let screenGradient = CAGradientLayer()
    private let iconBackdrop = UIView()
    private let iconGradient = CAGradientLayer()
    private let iconLabel = UILabel()
    private let descriptionLabel = UILabel()
    private let cueLabel = UILabel()
    private let playCircle = UIView()
    private let playImage = UIImageView(
        image: UIImage(systemName: "play.fill")
    )
    private var imageTask: Task<Void, Never>?
    private var imageToken = UUID()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityTraits = .button

        shell.backgroundColor = UIColor(hex: 0x0C1018)
        shell.layer.cornerRadius = 18
        shell.layer.cornerCurve = .continuous
        shell.layer.borderWidth = 0.7
        shell.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
        shell.layer.shadowColor = UIColor.black.cgColor
        shell.layer.shadowOpacity = 0.24
        shell.layer.shadowRadius = 8
        shell.layer.shadowOffset = CGSize(width: 0, height: 5)
        contentView.addSubview(shell)

        headerGradient.colors = [
            UIColor(hex: 0x191D2A).cgColor,
            UIColor(hex: 0x0D1018).cgColor
        ]
        header.layer.addSublayer(headerGradient)
        shell.addSubview(header)

        playLabel.text = "PLAY"
        playLabel.font = .systemFont(ofSize: 8.5, weight: .black)
        playLabel.textColor = UIColor(hex: 0x7FF5DF)

        nameLabel.font = pfUIFont(13.5, .bold)
        nameLabel.textColor = UIColor.white.withAlphaComponent(0.94)
        nameLabel.lineBreakMode = .byTruncatingTail

        liveDot.backgroundColor = UIColor(hex: 0x62F0C6)
        liveDot.layer.cornerRadius = 2.5

        [playLabel, nameLabel, liveDot].forEach { header.addSubview($0) }

        screen.backgroundColor = UIColor(hex: 0x05070C)
        screen.contentMode = .scaleAspectFill
        screen.clipsToBounds = true
        screen.layer.cornerRadius = 10
        screen.layer.cornerCurve = .continuous
        shell.addSubview(screen)

        screenGradient.colors = [
            UIColor.white.withAlphaComponent(0.10).cgColor,
            UIColor.clear.cgColor,
            UIColor.black.withAlphaComponent(0.24).cgColor
        ]
        screenShade.layer.addSublayer(screenGradient)
        screenShade.isUserInteractionEnabled = false
        shell.addSubview(screenShade)

        iconGradient.colors = [
            UIColor(hex: 0x28345E).cgColor,
            UIColor(hex: 0x0B101A).cgColor
        ]
        iconBackdrop.layer.addSublayer(iconGradient)
        iconBackdrop.layer.cornerRadius = 14
        iconBackdrop.layer.cornerCurve = .continuous
        iconBackdrop.isUserInteractionEnabled = false
        screen.addSubview(iconBackdrop)

        iconLabel.font = .systemFont(ofSize: 42)
        iconLabel.textAlignment = .center
        iconBackdrop.addSubview(iconLabel)

        descriptionLabel.font = pfUIFont(9.5, .medium)
        descriptionLabel.textColor = UIColor.white.withAlphaComponent(0.66)
        descriptionLabel.lineBreakMode = .byTruncatingTail
        shell.addSubview(descriptionLabel)

        cueLabel.text = Tr("轻点进入")
        cueLabel.font = pfUIFont(8.5, .regular)
        cueLabel.textColor = UIColor.white.withAlphaComponent(0.34)
        shell.addSubview(cueLabel)

        playCircle.backgroundColor = UIColor(hex: 0x7357FF)
        playCircle.layer.cornerRadius = 12.5
        shell.addSubview(playCircle)

        playImage.tintColor = .white
        playImage.contentMode = .scaleAspectFit
        playCircle.addSubview(playImage)
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        imageTask?.cancel()
        imageTask = nil
        imageToken = UUID()
        screen.image = nil
        accessibilityLabel = nil
    }

    func configure(_ game: MiniApp) {
        nameLabel.text = game.name
        descriptionLabel.text = (game.desc?.isEmpty == false)
            ? game.desc
            : Tr("小游戏")
        iconLabel.text = game.iconText
        accessibilityLabel = game.name + "，" + Tr("轻点进入，按住试玩")

        let path = game.cover ?? ""
        iconBackdrop.isHidden = false
        if let cached = NativeGameHallImageLoader.shared.cached(path: path) {
            screen.image = cached
            iconBackdrop.isHidden = true
            imageTask = nil
        } else {
            let token = UUID()
            imageToken = token
            imageTask = Task { [weak self] in
                let image = await NativeGameHallImageLoader.shared.image(
                    path: path
                )
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    guard let self, self.imageToken == token else { return }
                    self.screen.image = image
                    self.iconBackdrop.isHidden = image != nil
                }
            }
        }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = contentView.bounds.width
        let height = contentView.bounds.height
        shell.frame = contentView.bounds
        header.frame = CGRect(x: 0, y: 0, width: width, height: 31)
        headerGradient.frame = header.bounds
        playLabel.frame = CGRect(x: 10, y: 7, width: 34, height: 17)
        nameLabel.frame = CGRect(
            x: 46,
            y: 7,
            width: max(44, width - 68),
            height: 17
        )
        liveDot.frame = CGRect(x: width - 12, y: 13.5, width: 5, height: 5)

        screen.frame = CGRect(
            x: 8,
            y: 38,
            width: width - 16,
            height: 133
        )
        screenShade.frame = screen.frame
        screenGradient.frame = screenShade.bounds
        iconBackdrop.frame = CGRect(
            x: (screen.bounds.width - 68) / 2,
            y: (screen.bounds.height - 68) / 2,
            width: 68,
            height: 68
        )
        iconGradient.frame = iconBackdrop.bounds
        iconLabel.frame = iconBackdrop.bounds

        descriptionLabel.frame = CGRect(
            x: 10,
            y: height - 39,
            width: max(50, width - 58),
            height: 15
        )
        cueLabel.frame = CGRect(
            x: 10,
            y: height - 22,
            width: max(50, width - 58),
            height: 13
        )
        playCircle.frame = CGRect(
            x: width - 37,
            y: height - 37,
            width: 25,
            height: 25
        )
        playImage.frame = playCircle.bounds.insetBy(dx: 7, dy: 7)
    }
}

private final class NativeGameHallCoordinator: NSObject,
                                                UICollectionViewDataSource,
                                                UICollectionViewDelegate,
                                                UICollectionViewDataSourcePrefetching {
    var count = 0
    var gameAt: (Int) -> MiniApp? = { _ in nil }
    var onOpen: ((MiniApp) -> Void)?
    var onPreview: ((MiniApp) -> Void)?
    var onScrollActiveChange: ((Bool) -> Void)?

    func collectionView(_ collectionView: UICollectionView,
                        numberOfItemsInSection section: Int) -> Int {
        count
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cellForItemAt indexPath: IndexPath
    ) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: NativeGameHallCell.reuseID,
            for: indexPath
        )
        if let cell = cell as? NativeGameHallCell,
           let game = gameAt(indexPath.item) {
            cell.configure(game)
        }
        return cell
    }

    func collectionView(
        _ collectionView: UICollectionView,
        didSelectItemAt indexPath: IndexPath
    ) {
        guard let game = gameAt(indexPath.item) else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        onOpen?(game)
    }

    func collectionView(
        _ collectionView: UICollectionView,
        prefetchItemsAt indexPaths: [IndexPath]
    ) {
        for indexPath in indexPaths {
            if let path = gameAt(indexPath.item)?.cover {
                NativeGameHallImageLoader.shared.prefetch(path)
            }
        }
    }

    func collectionView(
        _ collectionView: UICollectionView,
        cancelPrefetchingForItemsAt indexPaths: [IndexPath]
    ) {}

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        onScrollActiveChange?(true)
    }

    func scrollViewDidEndDragging(
        _ scrollView: UIScrollView,
        willDecelerate decelerate: Bool
    ) {
        if !decelerate {
            onScrollActiveChange?(false)
        }
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        onScrollActiveChange?(false)
    }

    @objc func longPressed(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began,
              let collection = gesture.view as? UICollectionView else { return }
        let point = gesture.location(in: collection)
        guard let indexPath = collection.indexPathForItem(at: point),
              let game = gameAt(indexPath.item) else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        onPreview?(game)
    }
}

struct NativeGameHallGrid: UIViewRepresentable {
    let count: Int
    let gameAt: (Int) -> MiniApp?
    let onOpen: (MiniApp) -> Void
    let onPreview: (MiniApp) -> Void
    let onScrollActiveChange: (Bool) -> Void

    fileprivate func makeCoordinator() -> NativeGameHallCoordinator {
        NativeGameHallCoordinator()
    }

    func makeUIView(context: Context) -> UICollectionView {
        let item = NSCollectionLayoutItem(
            layoutSize: NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(0.5),
                heightDimension: .fractionalHeight(1)
            )
        )
        item.contentInsets = NSDirectionalEdgeInsets(
            top: 5,
            leading: 5,
            bottom: 5,
            trailing: 5
        )
        let group = NSCollectionLayoutGroup.horizontal(
            layoutSize: NSCollectionLayoutSize(
                widthDimension: .fractionalWidth(1),
                heightDimension: .absolute(NativeGameHallCell.itemHeight)
            ),
            subitems: [item]
        )
        let section = NSCollectionLayoutSection(group: group)
        section.contentInsets = NSDirectionalEdgeInsets(
            top: 8,
            leading: 9,
            bottom: 24,
            trailing: 9
        )
        let layout = UICollectionViewCompositionalLayout(section: section)
        let collection = UICollectionView(
            frame: .zero,
            collectionViewLayout: layout
        )
        collection.backgroundColor = .clear
        collection.contentInsetAdjustmentBehavior = .never
        collection.contentInset.top = L.safeTop + L.navH + 24
        collection.verticalScrollIndicatorInsets.top =
            L.safeTop + L.navH + 18
        collection.contentInset.bottom = max(24, L.safeBottom + 18)
        collection.showsVerticalScrollIndicator = true
        collection.indicatorStyle = .white
        collection.alwaysBounceVertical = true
        collection.prefetchDataSource = context.coordinator
        collection.delegate = context.coordinator
        collection.dataSource = context.coordinator
        collection.register(
            NativeGameHallCell.self,
            forCellWithReuseIdentifier: NativeGameHallCell.reuseID
        )
        let longPress = UILongPressGestureRecognizer(
            target: context.coordinator,
            action: #selector(NativeGameHallCoordinator.longPressed(_:))
        )
        longPress.minimumPressDuration = 0.32
        longPress.cancelsTouchesInView = true
        collection.addGestureRecognizer(longPress)
        context.coordinator.count = count
        context.coordinator.gameAt = gameAt
        context.coordinator.onOpen = onOpen
        context.coordinator.onPreview = onPreview
        context.coordinator.onScrollActiveChange = onScrollActiveChange
        return collection
    }

    func updateUIView(
        _ collectionView: UICollectionView,
        context: Context
    ) {
        let coordinator = context.coordinator
        coordinator.gameAt = gameAt
        coordinator.onOpen = onOpen
        coordinator.onPreview = onPreview
        coordinator.onScrollActiveChange = onScrollActiveChange
        guard coordinator.count != count else { return }
        coordinator.count = count
        collectionView.reloadData()
    }
}
