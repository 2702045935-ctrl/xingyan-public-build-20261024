import SwiftUI
import CryptoKit
import UIKit

var panelH: CGFloat { L.v(198, 53, 240) }

struct ChatPanelNativeGlassMaterial: View {
    var body: some View {
        NativeUltraThinFrostedSurface(
            shape: AnyShape(Rectangle()),
            showsEdge: false
        )
    }
}

struct ChatEmojiPanelMaterial: View {
    var shape: AnyShape = AnyShape(Rectangle())
    var interactive = false

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NativeUltraThinFrostedSurface(
            shape: shape,
            showsEdge: true,
            edgeColor: scheme == .dark
                ? Color.white.opacity(interactive ? 0.13 : 0.10)
                : Color.black.opacity(interactive ? 0.075 : 0.06)
        )
    }
}

struct ChatPlusPanelMaterial: View {
    var body: some View {
        NativeUltraThinFrostedSurface(
            shape: AnyShape(Rectangle()),
            showsEdge: false
        )
    }
}

let emojiAll: [String] = [
    "😄", "😖", "😍", "😳", "😎", "😭", "😚", "🤐",
    "😴", "😢", "😅", "😡", "😛", "😁", "😲", "😔",
    "😎", "😰", "😫", "🤢", "🤭", "😊", "🙄", "😤",
    "🤤", "😪", "😱", "😅", "😃", "🫡", "💪", "🤬",

    "🤔", "🤫", "😵", "😩", "😞", "💀", "🔨", "👋",
    "😅", "🤧", "👏", "😳", "😏", "😤", "😤", "🥱",
    "😒", "🥺", "😢", "😏", "😘", "😨", "🥺", "🔪",
    "🍉", "🍺", "🏀", "🏓", "☕", "🍚", "🐷", "🌹",

    "🥀", "😘", "❤️", "💔", "🎂", "⚡", "💣", "🗡️",
    "⚽", "🐞", "💩", "🌙", "☀️", "🎁", "🤗", "👍",
    "👎", "🤝", "✌️", "🙏", "😉", "👊", "👌", "🕺",
    "🥶", "😤", "🌀", "🙇", "🔄", "🏃", "👋", "🤩",

    "👍", "👏", "🙏", "✌️", "❤️", "🌹", "🎁", "🎉",
    "🔥", "⭐", "🌈", "🎵", "☕", "🎂", "🧧", "☀️",
    "🌙", "☁️", "🌧️", "❄️", "🐱", "🐶", "🐼", "🐰",
    "🐷", "🐵", "🐯", "🐟", "🍎", "🍓", "🍉", "🍺"
]

enum EmojiSet {
    static let names = ["smile", "grin", "laugh", "joy", "rofl", "wink", "love", "kiss",
                        "cool", "shy", "smirk", "think", "wow", "doubt", "sweat", "shh",
                        "cry", "sob", "angry", "sleep", "pray", "clap", "ok", "thumb",
                        "heart", "fire", "gift", "redpacket", "party", "money"]
    static var ours: [String] { names }
    static func url(_ i: Int) -> String { "/uploads/emj2-" + names[max(0, min(i, names.count - 1))] + ".png" }
}

private actor StickerDecodeGate {
    static let shared = StickerDecodeGate()
    private let limit = 2
    private var active = 0
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func acquire() async {
        if active < limit {
            active += 1
            return
        }
        await withCheckedContinuation { waiters.append($0) }
    }

    func release() {
        active = max(0, active - 1)
        guard !waiters.isEmpty, active < limit else { return }
        active += 1
        waiters.removeFirst().resume()
    }
}

@MainActor
final class StickerImageCache {
    static let shared = StickerImageCache()
    private var store: [String: UIImage] = [:]
    private var animatedStore: [String: UIImage] = [:]
    private var storeBytes = 0
    private var animatedBytes = 0
    private let storeLimit = 32 * 1024 * 1024
    private let animatedLimit = 24 * 1024 * 1024

    nonisolated static func decodeAsync(_ data: Data,
                                        animated: Bool) async -> UIImage? {
        await StickerDecodeGate.shared.acquire()
        let image = await Task.detached(
            priority: animated ? .userInitiated : .utility
        ) {
            decode(data, animated: animated)
        }.value
        await StickerDecodeGate.shared.release()
        return image
    }

    nonisolated static func decode(_ data: Data, animated: Bool) -> UIImage? {
        guard animated,
              let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return UIImage(data: data)
        }

        let count = CGImageSourceGetCount(source)
        guard count > 1 else { return UIImage(data: data) }

        var frames: [UIImage] = []
        frames.reserveCapacity(count)
        var duration = 0.0

        for index in 0..<count {
            guard let cg = CGImageSourceCreateImageAtIndex(source, index, nil) else { continue }
            frames.append(squareGifFrame(cg))

            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
            let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            let delay = (gif?[kCGImagePropertyGIFUnclampedDelayTime] as? NSNumber)?.doubleValue
                ?? (gif?[kCGImagePropertyGIFDelayTime] as? NSNumber)?.doubleValue
                ?? 0.08
            duration += max(0.02, delay)
        }

        guard !frames.isEmpty else { return UIImage(data: data) }
        return UIImage.animatedImage(with: frames, duration: max(0.2, duration)) ?? frames[0]
    }

    nonisolated private static func squareGifFrame(_ image: CGImage) -> UIImage {
        let side: CGFloat = 128
        let source = UIImage(cgImage: image)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        )
        return renderer.image { _ in
            let scale = min(side / max(1, source.size.width),
                            side / max(1, source.size.height))
            let drawSize = CGSize(width: source.size.width * scale,
                                  height: source.size.height * scale)
            source.draw(in: CGRect(
                x: (side - drawSize.width) / 2,
                y: (side - drawSize.height) / 2,
                width: drawSize.width,
                height: drawSize.height
            ))
        }
    }

    func get(_ key: String) -> UIImage? { store[key] }

    func getAnimated(_ key: String) -> UIImage? { animatedStore[key] }

    func put(_ key: String, _ image: UIImage, animated: Bool = false) {
        if let old = store.removeValue(forKey: key) {
            storeBytes -= Self.cost(old)
        }
        store[key] = image
        storeBytes += Self.cost(image)
        while storeBytes > storeLimit, store.count > 8 {
            let first = store.keys.first!
            if let old = store.removeValue(forKey: first) {
                storeBytes -= Self.cost(old)
            }
        }
        if animated {
            if let old = animatedStore.removeValue(forKey: key) {
                animatedBytes -= Self.cost(old)
            }
            animatedStore[key] = image
            animatedBytes += Self.cost(image)
            while animatedBytes > animatedLimit, animatedStore.count > 4 {
                let first = animatedStore.keys.first!
                if let old = animatedStore.removeValue(forKey: first) {
                    animatedBytes -= Self.cost(old)
                }
            }
        }
    }

    nonisolated private static func cost(_ image: UIImage) -> Int {
        if let frames = image.images, !frames.isEmpty {
            return frames.reduce(0) { $0 + cost($1) }
        }
        guard let cg = image.cgImage else {
            return max(1, Int(image.size.width * image.size.height * 16))
        }
        return max(1, cg.bytesPerRow * cg.height)
    }
}

final class StickerDiskCache {
    static let shared = StickerDiskCache()
    private let fileManager = FileManager.default
    private let directory: URL
    private var lastPruneAt = Date.distantPast

    private init() {
        let base = fileManager.urls(for: .cachesDirectory,
                                    in: .userDomainMask).first!
        directory = base.appendingPathComponent("StickerAssets", isDirectory: true)
        try? fileManager.createDirectory(at: directory,
                                         withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var mutable = directory
        try? mutable.setResourceValues(values)
    }

    func data(for key: String) -> Data? {
        let url = fileURL(key)
        guard let data = try? Data(contentsOf: url) else { return nil }
        guard !data.isEmpty else {
            try? fileManager.removeItem(at: url)
            return nil
        }
        try? fileManager.setAttributes(
            [.modificationDate: Date()],
            ofItemAtPath: url.path
        )
        return data
    }

    func store(_ data: Data, for key: String) {
        guard !data.isEmpty else { return }
        let url = fileURL(key)
        try? data.write(to: url, options: .atomic)
        pruneIfNeeded()
    }

    func remove(for key: String) {
        try? fileManager.removeItem(at: fileURL(key))
    }

    private func fileURL(_ key: String) -> URL {
        let digest = SHA256.hash(data: Data(key.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
        return directory.appendingPathComponent(digest + ".bin")
    }

    private func pruneIfNeeded() {
        let now = Date()
        guard now.timeIntervalSince(lastPruneAt) > 300 else { return }
        lastPruneAt = now
        guard let urls = try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return }
        let rows = urls.compactMap { url -> (URL, Int, Date)? in
            guard let values = try? url.resourceValues(
                forKeys: [.fileSizeKey, .contentModificationDateKey]
            ) else { return nil }
            return (url, values.fileSize ?? 0,
                    values.contentModificationDate ?? .distantPast)
        }
        var total = rows.reduce(0) { $0 + $1.1 }
        guard total > 200 * 1024 * 1024 else { return }
        for row in rows.sorted(by: { $0.2 < $1.2 }) {
            try? fileManager.removeItem(at: row.0)
            total -= row.1
            if total <= 160 * 1024 * 1024 { break }
        }
    }
}

final class VisibilityAwareAnimatedImageView: UIImageView {
    private weak var observedScrollView: UIScrollView?
    private var scrollObservation: NSKeyValueObservation?
    private var scrollStateObservations: [NSKeyValueObservation] = []

    override func didMoveToWindow() {
        super.didMoveToWindow()
        DispatchQueue.main.async { [weak self] in
            self?.attachToNearestScrollView()
            self?.refreshPlayback()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        refreshPlayback()
    }

    func refreshPlayback() {
        if observedScrollView?.isDragging == true
            || observedScrollView?.isDecelerating == true {
            StickerAnimationBudget.shared.release(self)
            stopAnimating()
            return
        }
        guard let window, !bounds.isEmpty,
              let frames = animationImages, frames.count > 1 else {
            StickerAnimationBudget.shared.release(self)
            stopAnimating()
            return
        }
        let visibleRect = convert(bounds, to: window)
            .insetBy(dx: -12, dy: -64)
        if window.bounds.intersects(visibleRect) {
            if StickerAnimationBudget.shared.acquire(self), !isAnimating {
                startAnimating()
            } else if !StickerAnimationBudget.shared.contains(self) {
                stopAnimating()
            }
        } else {
            StickerAnimationBudget.shared.release(self)
            stopAnimating()
        }
    }

    private func attachToNearestScrollView() {
        var candidate = superview
        while let current = candidate {
            if let scroll = current as? UIScrollView {
                if let observedScrollView, observedScrollView === scroll {
                    refreshPlayback()
                    return
                }
                detachScrollObserver()
                observedScrollView = scroll
                scrollObservation = scroll.observe(\.contentOffset,
                                                   options: [.new]) { [weak self] _, _ in
                    self?.refreshPlayback()
                }
                scrollStateObservations = [
                    scroll.observe(\.isDragging, options: [.new]) { [weak self] _, _ in
                        self?.refreshPlayback()
                    },
                    scroll.observe(\.isDecelerating, options: [.new]) { [weak self] _, _ in
                        self?.refreshPlayback()
                    }
                ]
                refreshPlayback()
                return
            }
            candidate = current.superview
        }
        detachScrollObserver()
        refreshPlayback()
    }

    private func detachScrollObserver() {
        scrollObservation?.invalidate()
        scrollObservation = nil
        scrollStateObservations.forEach { $0.invalidate() }
        scrollStateObservations.removeAll()
        observedScrollView = nil
    }

    deinit {
        detachScrollObserver()
    }
}

@MainActor
private final class StickerAnimationBudget {
    static let shared = StickerAnimationBudget()
    private let limit = 4
    private var active: Set<ObjectIdentifier> = []

    func contains(_ owner: AnyObject) -> Bool {
        active.contains(ObjectIdentifier(owner))
    }

    func acquire(_ owner: AnyObject) -> Bool {
        let id = ObjectIdentifier(owner)
        if active.contains(id) { return true }
        guard active.count < limit else { return false }
        active.insert(id)
        return true
    }

    func release(_ owner: AnyObject) {
        active.remove(ObjectIdentifier(owner))
    }
}

struct AnimatedStickerView: UIViewRepresentable {
    let image: UIImage
    var contentMode: UIView.ContentMode = .scaleAspectFit

    func makeUIView(context: Context) -> VisibilityAwareAnimatedImageView {
        let view = VisibilityAwareAnimatedImageView()
        view.contentMode = contentMode
        view.clipsToBounds = true
        view.backgroundColor = .clear
        apply(image, to: view)
        return view
    }

    func updateUIView(_ view: VisibilityAwareAnimatedImageView, context: Context) {
        view.contentMode = contentMode
        apply(image, to: view)
        view.refreshPlayback()
    }

    static func dismantleUIView(_ view: VisibilityAwareAnimatedImageView,
                                coordinator: Void) {
        StickerAnimationBudget.shared.release(view)
        view.stopAnimating()
        view.animationImages = nil
    }

    private func apply(_ image: UIImage,
                       to view: VisibilityAwareAnimatedImageView) {
        guard let frames = image.images, frames.count > 1 else {
            StickerAnimationBudget.shared.release(view)
            view.stopAnimating()
            view.animationImages = nil
            view.image = image
            return
        }
        view.image = frames[0]
        if view.animationImages?.first !== frames.first {
            view.animationImages = frames
            view.animationDuration = max(0.2, image.duration)
            view.animationRepeatCount = 0
        }
        if !view.isAnimating {
            view.refreshPlayback()
        }
    }
}

struct StickerThumb: View {
    let url: String
    var fillsFrame = false
    @State private var image: UIImage?
    @State private var failed = false

    private var isAnimated: Bool {
        url.lowercased().hasSuffix(".gif")
    }

    var body: some View {
        Group {
            if let image = image {
                if isAnimated {
                    AnimatedStickerView(
                        image: image,
                        contentMode: fillsFrame ? .scaleAspectFill : .scaleAspectFit
                    )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    if fillsFrame {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .clipped()
                    } else {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                    }
                }
            } else {
                if failed {
                    Image(systemName: "photo.badge.exclamationmark")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(C.subLabel.opacity(0.55))
                } else {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(C.subLabel)
                }
            }
        }
        .task(id: url) {
            failed = false
            if isAnimated, let cached = StickerImageCache.shared.getAnimated(url) {
                image = cached
                return
            }
            if !isAnimated, let cached = StickerImageCache.shared.get(url) {
                image = cached
                return
            }
            let candidates = StickerAssetSource.candidates(for: url)
            guard !candidates.isEmpty else {
                failed = true
                return
            }
            if candidates.contains(where: { !$0.isFileURL }),
               let cachedData = await Task.detached(priority: .utility, operation: {
                   StickerDiskCache.shared.data(for: url)
               }).value,
               let cached = await StickerImageCache.decodeAsync(
                   cachedData,
                   animated: isAnimated
               ) {
                StickerImageCache.shared.put(url, cached, animated: isAnimated)
                image = cached
                return
            }
            for attempt in 0..<2 {
                for candidate in candidates {
                    do {
                        let data = try await API.shared.assetData(candidate)
                        if let img = await StickerImageCache.decodeAsync(
                            data,
                            animated: isAnimated
                        ) {
                            StickerImageCache.shared.put(url, img, animated: isAnimated)
                            if !candidate.isFileURL {
                                Task.detached(priority: .utility) {
                                    StickerDiskCache.shared.store(data, for: url)
                                }
                            }
                            image = img
                            failed = false
                            return
                        }
                        StickerDiskCache.shared.remove(for: url)
                        AppLog.error("表情加载", "图片解码失败 \(candidate)")
                    } catch {
                        AppLog.error(
                            "表情加载",
                            "第 \(attempt + 1) 次失败 \(candidate)：\(error.localizedDescription)"
                        )
                    }
                }
                if attempt == 0 {
                    try? await Task.sleep(nanoseconds: 450_000_000)
                }
            }
            failed = true
        }
    }
}

struct NativePanelResizeHandle: UIViewRepresentable {
    @Binding var height: CGFloat
    let minimumHeight: CGFloat
    let standardHeight: CGFloat
    let maximumHeight: CGFloat
    let accessibilityTitle: String

    func makeUIView(context: Context) -> NativePanelResizeHandleView {
        let view = NativePanelResizeHandleView()
        configure(view)
        return view
    }

    func updateUIView(_ view: NativePanelResizeHandleView,
                      context: Context) {
        configure(view)
    }

    private func configure(_ view: NativePanelResizeHandleView) {
        view.minimumHeight = minimumHeight
        view.standardHeight = standardHeight
        view.maximumHeight = maximumHeight
        view.accessibilityLabel = accessibilityTitle
        view.currentHeight = height
        view.onHeightChange = { next, animated in
            if animated {
                withAnimation(
                    .interactiveSpring(
                        response: 0.27,
                        dampingFraction: 0.88,
                        blendDuration: 0.12
                    )
                ) {
                    height = next
                }
            } else {
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    height = next
                }
            }
        }
    }
}

final class NativePanelResizeHandleView: UIView {
    var minimumHeight: CGFloat = 0
    var standardHeight: CGFloat = 0
    var maximumHeight: CGFloat = 0
    var currentHeight: CGFloat = 0 {
        didSet {
            accessibilityValue = "\(Int(clampedHeight.rounded())) pt"
        }
    }
    var onHeightChange: ((CGFloat, Bool) -> Void)?

    private let grip = UIView()
    private let selectionFeedback = UISelectionFeedbackGenerator()
    private let snapFeedback = UIImpactFeedbackGenerator(style: .light)
    private var dragStartHeight: CGFloat = 0
    private var lastDetentIndex = -1

    private var detents: [CGFloat] {
        [minimumHeight, standardHeight, maximumHeight]
            .sorted()
            .reduce(into: [CGFloat]()) { result, value in
                if result.last.map({ abs($0 - value) > 0.5 }) ?? true {
                    result.append(value)
                }
            }
    }

    private var clampedHeight: CGFloat {
        min(max(currentHeight == 0 ? standardHeight : currentHeight,
                minimumHeight),
            maximumHeight)
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityTraits = .adjustable
        backgroundColor = .clear
        isOpaque = false

        grip.translatesAutoresizingMaskIntoConstraints = false
        grip.layer.cornerRadius = 2
        grip.isUserInteractionEnabled = false
        addSubview(grip)
        NSLayoutConstraint.activate([
            grip.centerXAnchor.constraint(equalTo: centerXAnchor),
            grip.centerYAnchor.constraint(equalTo: centerYAnchor),
            grip.widthAnchor.constraint(equalToConstant: 36),
            grip.heightAnchor.constraint(equalToConstant: 4)
        ])
        updateGripColor()

        let pan = UIPanGestureRecognizer(
            target: self,
            action: #selector(handlePan(_:))
        )
        pan.maximumNumberOfTouches = 1
        addGestureRecognizer(pan)

        let tap = UITapGestureRecognizer(
            target: self,
            action: #selector(handleTap(_:))
        )
        tap.require(toFail: pan)
        addGestureRecognizer(tap)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func traitCollectionDidChange(
        _ previousTraitCollection: UITraitCollection?
    ) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateGripColor()
    }

    override func accessibilityIncrement() {
        moveDetent(by: 1)
    }

    override func accessibilityDecrement() {
        moveDetent(by: -1)
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        switch gesture.state {
        case .began:
            dragStartHeight = clampedHeight
            lastDetentIndex = nearestDetentIndex(to: dragStartHeight)
            selectionFeedback.prepare()
            snapFeedback.prepare()
        case .changed:
            let translation = gesture.translation(in: self).y
            let next = min(
                maximumHeight,
                max(minimumHeight, dragStartHeight - translation)
            )
            currentHeight = next
            onHeightChange?(next, false)
            let index = nearestDetentIndex(to: next)
            if index != lastDetentIndex {
                lastDetentIndex = index
                selectionFeedback.selectionChanged()
            }
        case .ended, .cancelled:
            let velocity = gesture.velocity(in: self).y
            let projected = min(
                maximumHeight,
                max(
                    minimumHeight,
                    dragStartHeight
                        - gesture.translation(in: self).y
                        - velocity * 0.12
                )
            )
            let target = detents.min {
                abs($0 - projected) < abs($1 - projected)
            } ?? standardHeight
            currentHeight = target
            onHeightChange?(target, true)
            snapFeedback.impactOccurred(intensity: 0.72)
            dragStartHeight = 0
            lastDetentIndex = -1
        default:
            break
        }
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        let target = clampedHeight > standardHeight + 18
            ? standardHeight
            : maximumHeight
        currentHeight = target
        onHeightChange?(target, true)
        selectionFeedback.selectionChanged()
    }

    private func moveDetent(by delta: Int) {
        let values = detents
        guard !values.isEmpty else { return }
        let index = nearestDetentIndex(to: clampedHeight)
        let next = min(values.count - 1, max(0, index + delta))
        currentHeight = values[next]
        onHeightChange?(values[next], true)
        selectionFeedback.selectionChanged()
    }

    private func nearestDetentIndex(to value: CGFloat) -> Int {
        detents.enumerated().min {
            abs($0.element - value) < abs($1.element - value)
        }?.offset ?? 0
    }

    private func updateGripColor() {
        grip.backgroundColor = UIColor(C.subLabel).withAlphaComponent(0.34)
    }
}

private struct EmojiPanelGlyphPose: Equatable {
    var scaleX: CGFloat = 1
    var scaleY: CGFloat = 1
    var rotation: CGFloat = 0
    var pitch: CGFloat = 0
    var flip: CGFloat = 0
    var offsetX: CGFloat = 0
    var offsetY: CGFloat = 0
    var opacity: Double = 1

    static let identity = EmojiPanelGlyphPose()
}

private struct EmojiPanelGlyphStep {
    let delay: UInt64
    let pose: EmojiPanelGlyphPose
    let animation: Animation
}

/// A small motion-specific trail behind the pressed emoji. It never replaces
/// the semantic 3D choreography; it only leaves one readable gesture trace:
/// a blade cut, a lightning fold, a ground ripple, an orbit or a snow crystal.
private struct EmojiPanelMotionTrail: View {
    let motion: StickerEmojiEffect.Motion
    let trigger: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: CGFloat = 0
    @State private var active = true

    var body: some View {
        EmojiPanelMotionTrace(motion: motion)
            .stroke(
                Color(uiColor: motion.accentColor)
                    .opacity(active ? 0 : 0.82),
                style: StrokeStyle(
                    lineWidth: motion == .lightning || motion == .slash
                        ? 1.55
                        : 1.15,
                    lineCap: .round,
                    lineJoin: .round
                )
            )
            .frame(width: 52, height: 52)
            .scaleEffect(
                0.72
                    + progress * (0.28 + motion.impactStrength * 0.14)
            )
            .shadow(
                color: Color(uiColor: motion.accentColor)
                    .opacity(active ? 0 : 0.46),
                radius: 5
            )
            .allowsHitTesting(false)
            .onChange(of: trigger) { oldValue, newValue in
                guard newValue > oldValue else { return }
                play()
            }
    }

    private func play() {
        guard !reduceMotion else {
            active = true
            return
        }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            progress = 0
            active = false
        }
        DispatchQueue.main.async {
            withAnimation(
                .easeOut(
                    duration: 0.52 - Double(motion.impactStrength) * 0.10
                )
            ) {
                progress = 1
                active = true
            }
        }
    }
}

private struct EmojiPanelMotionTrace: Shape {
    let motion: StickerEmojiEffect.Motion

    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var path = Path()
        switch motion {
        case .bounce:
            path.addEllipse(
                in: CGRect(x: w * 0.20, y: h * 0.74, width: w * 0.60, height: h * 0.15)
            )
            path.move(to: CGPoint(x: w * 0.50, y: h * 0.14))
            path.addLine(to: CGPoint(x: w * 0.43, y: h * 0.28))
            path.move(to: CGPoint(x: w * 0.50, y: h * 0.14))
            path.addLine(to: CGPoint(x: w * 0.57, y: h * 0.28))
        case .pulse:
            path.addEllipse(in: rect.insetBy(dx: w * 0.23, dy: h * 0.23))
            path.addEllipse(in: rect.insetBy(dx: w * 0.36, dy: h * 0.36))
        case .press:
            for index in 0..<7 {
                let x = w * (0.20 + CGFloat(index) * 0.10)
                path.move(to: CGPoint(x: x, y: h * 0.64))
                path.addLine(to: CGPoint(x: x, y: h * 0.84))
            }
        case .swing:
            path.move(to: CGPoint(x: w * 0.13, y: h * 0.74))
            path.addQuadCurve(
                to: CGPoint(x: w * 0.87, y: h * 0.74),
                control: CGPoint(x: w * 0.50, y: h * 0.03)
            )
        case .glide:
            for index in 0..<3 {
                let y = h * (0.34 + CGFloat(index) * 0.16)
                path.move(to: CGPoint(x: w * 0.12, y: y))
                path.addLine(to: CGPoint(x: w * 0.88, y: y))
            }
        case .drift:
            for index in 0..<3 {
                let x = w * (0.24 + CGFloat(index) * 0.25)
                let y = h * (0.70 - CGFloat(index) * 0.15)
                path.addEllipse(
                    in: CGRect(x: x - 1.8, y: y - 1.8, width: 3.6, height: 3.6)
                )
            }
        case .drop:
            path.addEllipse(
                in: CGRect(x: w * 0.15, y: h * 0.68, width: w * 0.70, height: h * 0.22)
            )
            path.move(to: CGPoint(x: w * 0.50, y: h * 0.10))
            path.addLine(to: CGPoint(x: w * 0.50, y: h * 0.42))
        case .sparkle:
            for angle in [0.0, Double.pi / 2] {
                path.move(to: CGPoint(
                    x: w * 0.50 + CGFloat(cos(angle)) * w * 0.30,
                    y: h * 0.50 + CGFloat(sin(angle)) * h * 0.30
                ))
                path.addLine(to: CGPoint(
                    x: w * 0.50 - CGFloat(cos(angle)) * w * 0.30,
                    y: h * 0.50 - CGFloat(sin(angle)) * h * 0.30
                ))
            }
        case .flip:
            path.addEllipse(
                in: CGRect(x: w * 0.19, y: h * 0.17, width: w * 0.62, height: h * 0.66)
            )
            path.move(to: CGPoint(x: w * 0.50, y: h * 0.08))
            path.addLine(to: CGPoint(x: w * 0.50, y: h * 0.92))
        case .spin:
            path.addArc(
                center: CGPoint(x: w * 0.5, y: h * 0.5),
                radius: w * 0.34,
                startAngle: .degrees(-150),
                endAngle: .degrees(-20),
                clockwise: false
            )
            path.addArc(
                center: CGPoint(x: w * 0.5, y: h * 0.5),
                radius: w * 0.34,
                startAngle: .degrees(35),
                endAngle: .degrees(165),
                clockwise: false
            )
        case .tremble:
            let yParts: [CGFloat] = [0.25, 0.75]
            for yPart in yParts {
                path.move(to: CGPoint(x: w * 0.16, y: h * yPart))
                path.addLine(to: CGPoint(x: w * 0.30, y: h * (yPart - 0.10)))
                path.addLine(to: CGPoint(x: w * 0.43, y: h * (yPart + 0.08)))
                path.addLine(to: CGPoint(x: w * 0.58, y: h * (yPart - 0.08)))
                path.addLine(to: CGPoint(x: w * 0.72, y: h * (yPart + 0.10)))
                path.addLine(to: CGPoint(x: w * 0.86, y: h * yPart))
            }
        case .sink:
            for index in 0..<2 {
                let inset = CGFloat(index) * w * 0.10
                path.addEllipse(
                    in: CGRect(
                        x: w * 0.18 + inset,
                        y: h * 0.67 + inset * 0.12,
                        width: w * 0.64 - inset * 2,
                        height: h * 0.16 - inset * 0.12
                    )
                )
            }
        case .pop:
            for index in 0..<8 {
                let angle = Double(index) * .pi / 4
                path.move(to: CGPoint(
                    x: w * 0.50 + CGFloat(cos(angle)) * w * 0.24,
                    y: h * 0.50 + CGFloat(sin(angle)) * h * 0.24
                ))
                path.addLine(to: CGPoint(
                    x: w * 0.50 + CGFloat(cos(angle)) * w * 0.46,
                    y: h * 0.50 + CGFloat(sin(angle)) * h * 0.46
                ))
            }
        case .lunar:
            path.addEllipse(
                in: CGRect(x: w * 0.10, y: h * 0.28, width: w * 0.80, height: h * 0.44)
            )
            path.addEllipse(
                in: CGRect(x: w * 0.42, y: h * 0.42, width: w * 0.16, height: h * 0.16)
            )
        case .solar:
            for index in 0..<10 {
                let angle = Double(index) * .pi * 2 / 10
                path.move(to: CGPoint(
                    x: w * 0.50 + CGFloat(cos(angle)) * w * 0.27,
                    y: h * 0.50 + CGFloat(sin(angle)) * h * 0.27
                ))
                path.addLine(to: CGPoint(
                    x: w * 0.50 + CGFloat(cos(angle)) * w
                        * (index.isMultiple(of: 2) ? 0.46 : 0.40),
                    y: h * 0.50 + CGFloat(sin(angle)) * h
                        * (index.isMultiple(of: 2) ? 0.46 : 0.40)
                ))
            }
        case .slash:
            path.move(to: CGPoint(x: w * 0.08, y: h * 0.80))
            path.addQuadCurve(
                to: CGPoint(x: w * 0.92, y: h * 0.18),
                control: CGPoint(x: w * 0.46, y: h * 0.43)
            )
            path.move(to: CGPoint(x: w * 0.18, y: h * 0.88))
            path.addLine(to: CGPoint(x: w * 0.82, y: h * 0.30))
        case .heartbreak:
            path.move(to: CGPoint(x: w * 0.54, y: h * 0.08))
            path.addLine(to: CGPoint(x: w * 0.46, y: h * 0.29))
            path.addLine(to: CGPoint(x: w * 0.58, y: h * 0.48))
            path.addLine(to: CGPoint(x: w * 0.45, y: h * 0.68))
            path.addLine(to: CGPoint(x: w * 0.52, y: h * 0.92))
        case .cold:
            for index in 0..<6 {
                let angle = Double(index) * .pi / 3
                let center = CGPoint(x: w * 0.5, y: h * 0.5)
                let tip = CGPoint(
                    x: center.x + CGFloat(cos(angle)) * w * 0.40,
                    y: center.y + CGFloat(sin(angle)) * h * 0.40
                )
                path.move(to: center)
                path.addLine(to: tip)
                let branch = CGPoint(
                    x: center.x + CGFloat(cos(angle)) * w * 0.29,
                    y: center.y + CGFloat(sin(angle)) * h * 0.29
                )
                for delta in [-0.65, 0.65] {
                    path.move(to: branch)
                    path.addLine(to: CGPoint(
                        x: branch.x + CGFloat(cos(angle + delta)) * w * 0.10,
                        y: branch.y + CGFloat(sin(angle + delta)) * h * 0.10
                    ))
                }
            }
        case .lightning:
            path.move(to: CGPoint(x: w * 0.34, y: h * 0.02))
            path.addLine(to: CGPoint(x: w * 0.57, y: h * 0.24))
            path.addLine(to: CGPoint(x: w * 0.43, y: h * 0.42))
            path.addLine(to: CGPoint(x: w * 0.62, y: h * 0.60))
            path.addLine(to: CGPoint(x: w * 0.46, y: h * 0.98))
            path.move(to: CGPoint(x: w * 0.53, y: h * 0.33))
            path.addLine(to: CGPoint(x: w * 0.80, y: h * 0.46))
            path.addLine(to: CGPoint(x: w * 0.68, y: h * 0.65))
        }
        return path
    }
}

private struct EmojiPanelGlyphTile: View {
    let glyph: String
    let dimension: CGFloat
    let onTap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pose = EmojiPanelGlyphPose.identity
    @State private var motionTask: Task<Void, Never>?
    @State private var traceTrigger = 0

    private var motion: StickerEmojiEffect.Motion {
        StickerEmojiEffect.detect(in: glyph)?.motion ?? .bounce
    }

    var body: some View {
        Button {
            traceTrigger &+= 1
            onTap()
            playSemanticMotion()
        } label: {
            Group {
                if XingyanEmojiArtwork.isClassic(glyph) {
                    Image(
                        uiImage: XingyanEmojiArtwork.image(
                            for: glyph,
                            size: dimension
                        )
                    )
                    .interpolation(.high)
                    .resizable()
                    .scaledToFit()
                    .frame(width: dimension, height: dimension)
                } else {
                    Text(glyph)
                        .font(pf(L.v(29, 8.2, 32)))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: dimension + 8)
            .background {
                EmojiPanelMotionTrail(
                    motion: motion,
                    trigger: traceTrigger
                )
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(EmojiPanelTilePressStyle())
        .scaleEffect(x: pose.scaleX, y: pose.scaleY)
        .rotationEffect(.radians(pose.rotation))
        .rotation3DEffect(
            .degrees(pose.pitch),
            axis: (x: 1, y: 0, z: 0),
            perspective: 0.55
        )
        .rotation3DEffect(
            .degrees(pose.flip),
            axis: (x: 0, y: 1, z: 0),
            perspective: 0.55
        )
        .offset(x: pose.offsetX, y: pose.offsetY)
        .opacity(pose.opacity)
        .onDisappear {
            motionTask?.cancel()
            motionTask = nil
            pose = .identity
        }
    }

    private func playSemanticMotion() {
        motionTask?.cancel()
        motionTask = nil
        guard !reduceMotion else {
            pose = .identity
            return
        }

        let plan = Self.plan(for: motion)
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            pose = plan.start
        }
        motionTask = Task { @MainActor in
            await Task.yield()
            for step in plan.steps {
                try? await Task.sleep(nanoseconds: step.delay)
                guard !Task.isCancelled else { return }
                withAnimation(step.animation) {
                    pose = step.pose
                }
            }
        }
    }

    private static func plan(
        for motion: StickerEmojiEffect.Motion
    ) -> (start: EmojiPanelGlyphPose, steps: [EmojiPanelGlyphStep]) {
        let launch = Animation.spring(response: 0.17, dampingFraction: 0.54)
        let impact = Animation.spring(response: 0.22, dampingFraction: 0.66)
        let rebound = Animation.spring(response: 0.24, dampingFraction: 0.78)
        let settle = Animation.spring(response: 0.32, dampingFraction: 0.86)
        let quick = Animation.easeOut(duration: 0.12)

        func step(
            _ delay: UInt64,
            _ pose: EmojiPanelGlyphPose,
            _ animation: Animation
        ) -> EmojiPanelGlyphStep {
            EmojiPanelGlyphStep(
                delay: delay,
                pose: pose,
                animation: animation
            )
        }

        func fourBeat(
            _ start: EmojiPanelGlyphPose,
            _ rise: EmojiPanelGlyphPose,
            _ hit: EmojiPanelGlyphPose,
            _ recoil: EmojiPanelGlyphPose,
            settleDelay: UInt64 = 96_000_000
        ) -> (start: EmojiPanelGlyphPose, steps: [EmojiPanelGlyphStep]) {
            (
                start,
                [
                    step(18_000_000, rise, launch),
                    step(94_000_000, hit, impact),
                    step(80_000_000, recoil, rebound),
                    step(settleDelay, .identity, settle)
                ]
            )
        }

        switch motion {
        case .bounce:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.86, scaleY: 0.78, pitch: 14, offsetY: 3
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.02, scaleY: 1.11, pitch: -10, offsetY: -7
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.08, scaleY: 0.92, pitch: 8, offsetY: 1
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.985, scaleY: 1.02, pitch: -3, offsetY: -2
                )
            )
        case .pulse:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.85, scaleY: 0.85, pitch: -5
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.12, scaleY: 0.98, pitch: 5, flip: -8
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.95, scaleY: 1.02, pitch: -3, flip: 5
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.06, scaleY: 1.03, pitch: 3, offsetY: -4
                )
            )
        case .press:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 1.02, scaleY: 0.78, pitch: 9, offsetY: 1
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.12, scaleY: 1.09, pitch: -13, offsetY: -3
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.96, scaleY: 0.99, pitch: 7
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.04, scaleY: 1.04, pitch: -3, offsetY: -1
                )
            )
        case .swing:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.94,
                    scaleY: 0.94,
                    rotation: -0.20,
                    pitch: -12,
                    flip: -9
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.05,
                    scaleY: 1.05,
                    rotation: 0.16,
                    pitch: 8,
                    flip: 15
                ),
                EmojiPanelGlyphPose(
                    rotation: -0.10,
                    pitch: -5,
                    flip: -10
                ),
                EmojiPanelGlyphPose(
                    rotation: 0.04,
                    pitch: 2,
                    flip: 4
                )
            )
        case .glide:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.90,
                    scaleY: 0.90,
                    rotation: -0.12,
                    pitch: 8,
                    flip: -22,
                    offsetX: -7,
                    offsetY: 3
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.06,
                    scaleY: 1.05,
                    rotation: -0.05,
                    pitch: -10,
                    flip: 16,
                    offsetX: 6,
                    offsetY: -5
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.985,
                    scaleY: 0.985,
                    rotation: 0.035,
                    pitch: 4,
                    flip: -8,
                    offsetX: -3,
                    offsetY: -2
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.01,
                    scaleY: 1.01,
                    pitch: -1,
                    flip: 2
                )
            )
        case .drift:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.90,
                    scaleY: 0.90,
                    rotation: -0.06,
                    pitch: 10,
                    flip: -13,
                    offsetY: 4
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.04,
                    scaleY: 1.04,
                    rotation: 0.05,
                    pitch: -8,
                    flip: 14,
                    offsetY: -6
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.985,
                    scaleY: 0.985,
                    rotation: -0.025,
                    pitch: 5,
                    flip: -6,
                    offsetY: -3
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.01,
                    scaleY: 1.01,
                    pitch: -2,
                    flip: 2
                )
            )
        case .drop:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.94, scaleY: 1.08, pitch: -14, offsetY: -7
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.10, scaleY: 0.80, pitch: 13, offsetY: 2
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.96, scaleY: 1.09, pitch: -8, offsetY: -4
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.99, scaleY: 0.985, pitch: 2, offsetY: 1
                )
            )
        case .sparkle:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.78,
                    scaleY: 0.78,
                    rotation: -0.15,
                    pitch: -10,
                    flip: -28
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.12,
                    scaleY: 1.12,
                    rotation: 0.10,
                    pitch: 8,
                    flip: 30
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.94,
                    scaleY: 0.94,
                    rotation: -0.04,
                    pitch: -4,
                    flip: -12
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.05,
                    scaleY: 1.05,
                    rotation: 0.02,
                    pitch: 2,
                    flip: 6
                )
            )
        case .flip:
            return (
                EmojiPanelGlyphPose(
                    scaleX: 0.90, scaleY: 0.90, pitch: 10, flip: -28
                ),
                [
                    step(
                        18_000_000,
                        EmojiPanelGlyphPose(
                            scaleX: 1.08,
                            scaleY: 1.08,
                            pitch: -14,
                            flip: 76
                        ),
                        launch
                    ),
                    step(
                        92_000_000,
                        EmojiPanelGlyphPose(
                            scaleX: 0.96,
                            scaleY: 0.96,
                            pitch: 10,
                            flip: 188
                        ),
                        impact
                    ),
                    step(
                        88_000_000,
                        EmojiPanelGlyphPose(
                            scaleX: 1.02,
                            scaleY: 1.02,
                            pitch: -4,
                            flip: 320
                        ),
                        rebound
                    ),
                    step(
                        100_000_000,
                        EmojiPanelGlyphPose(flip: 360),
                        settle
                    )
                ]
            )
        case .spin:
            return (
                EmojiPanelGlyphPose(
                    scaleX: 0.90,
                    scaleY: 0.90,
                    rotation: -0.36,
                    pitch: 12,
                    flip: -12
                ),
                [
                    step(
                        18_000_000,
                        EmojiPanelGlyphPose(
                            scaleX: 1.08,
                            scaleY: 1.08,
                            rotation: 1.08,
                            pitch: -8,
                            flip: 12
                        ),
                        launch
                    ),
                    step(
                        98_000_000,
                        EmojiPanelGlyphPose(
                            scaleX: 1.02,
                            scaleY: 1.02,
                            rotation: 3.08,
                            pitch: 10,
                            flip: -8
                        ),
                        impact
                    ),
                    step(
                        108_000_000,
                        EmojiPanelGlyphPose(
                            scaleX: 0.985,
                            scaleY: 0.985,
                            rotation: 5.10,
                            pitch: -4,
                            flip: 4
                        ),
                        rebound
                    ),
                    step(
                        118_000_000,
                        EmojiPanelGlyphPose(rotation: .pi * 2),
                        settle
                    )
                ]
            )
        case .tremble:
            return (
                EmojiPanelGlyphPose(
                    rotation: -0.04,
                    pitch: -4,
                    flip: -5,
                    offsetX: -3
                ),
                [
                    step(
                        16_000_000,
                        EmojiPanelGlyphPose(
                            rotation: 0.06,
                            pitch: 5,
                            flip: 5,
                            offsetX: 4
                        ),
                        quick
                    ),
                    step(
                        48_000_000,
                        EmojiPanelGlyphPose(
                            scaleX: 1.04,
                            scaleY: 1.04,
                            rotation: -0.05,
                            pitch: -4,
                            flip: -4,
                            offsetX: -3
                        ),
                        quick
                    ),
                    step(
                        48_000_000,
                        EmojiPanelGlyphPose(
                            rotation: 0.04,
                            pitch: 3,
                            flip: 3,
                            offsetX: 2
                        ),
                        quick
                    ),
                    step(
                        52_000_000,
                        EmojiPanelGlyphPose(
                            rotation: -0.025,
                            pitch: -2,
                            flip: -2,
                            offsetX: -1
                        ),
                        quick
                    ),
                    step(84_000_000, .identity, settle)
                ]
            )
        case .sink:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.94, scaleY: 0.94, pitch: -18, offsetY: -4
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.04, scaleY: 1.04, pitch: 8
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.93,
                    scaleY: 0.93,
                    pitch: 25,
                    flip: -10,
                    offsetY: 8,
                    opacity: 0.78
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.97,
                    scaleY: 0.97,
                    pitch: 12,
                    flip: -4,
                    offsetY: 4,
                    opacity: 0.90
                ),
                settleDelay: 110_000_000
            )
        case .pop:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.68, scaleY: 0.82, pitch: -8, offsetY: 1
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.18,
                    scaleY: 1.18,
                    pitch: 10,
                    flip: 10,
                    offsetY: -5
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.92,
                    scaleY: 0.92,
                    pitch: -6,
                    flip: -7
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.07,
                    scaleY: 1.07,
                    pitch: 3,
                    flip: 3,
                    offsetY: -2
                ),
                settleDelay: 104_000_000
            )
        case .lunar:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.92,
                    scaleY: 0.92,
                    rotation: -0.16,
                    pitch: -14,
                    flip: -16,
                    offsetY: 3
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.05,
                    scaleY: 1.05,
                    rotation: 0.10,
                    pitch: 10,
                    flip: 16,
                    offsetY: -5
                ),
                EmojiPanelGlyphPose(
                    rotation: -0.04,
                    pitch: -6,
                    flip: -8,
                    offsetY: -9
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.02,
                    scaleY: 1.02,
                    rotation: 0.02,
                    pitch: 3,
                    flip: 4,
                    offsetY: -4
                ),
                settleDelay: 112_000_000
            )
        case .solar:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.88,
                    scaleY: 0.88,
                    rotation: -0.16,
                    pitch: -10,
                    flip: -18
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.12,
                    scaleY: 1.12,
                    rotation: 0.16,
                    pitch: 10,
                    flip: 18,
                    offsetY: -3
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.97,
                    scaleY: 0.97,
                    rotation: -0.06,
                    pitch: -4,
                    flip: -8
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.05,
                    scaleY: 1.05,
                    rotation: 0.04,
                    pitch: 2,
                    flip: 4,
                    offsetY: -4
                ),
                settleDelay: 108_000_000
            )
        case .slash:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.90,
                    scaleY: 0.90,
                    rotation: -0.75,
                    pitch: -18,
                    flip: -28,
                    offsetX: -6,
                    offsetY: 4
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.08,
                    scaleY: 1.08,
                    rotation: 0.50,
                    pitch: 16,
                    flip: 22,
                    offsetY: -4
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.97,
                    scaleY: 0.97,
                    rotation: -0.18,
                    pitch: -8,
                    flip: -12
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.02,
                    scaleY: 1.02,
                    rotation: 0.06,
                    pitch: 3,
                    flip: 4
                )
            )
        case .heartbreak:
            return fourBeat(
                EmojiPanelGlyphPose(
                    rotation: -0.08,
                    pitch: -10,
                    flip: -8,
                    offsetX: -3
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.05,
                    scaleY: 1.05,
                    rotation: 0.08,
                    pitch: 8,
                    flip: 8,
                    offsetY: -3
                ),
                EmojiPanelGlyphPose(
                    rotation: -0.06,
                    pitch: -12,
                    flip: -22,
                    offsetY: 4
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.96,
                    scaleY: 0.96,
                    rotation: 0.06,
                    pitch: 15,
                    flip: -32,
                    offsetY: 9,
                    opacity: 0.76
                ),
                settleDelay: 120_000_000
            )
        case .cold:
            return (
                EmojiPanelGlyphPose(
                    scaleX: 0.94,
                    scaleY: 0.94,
                    rotation: -0.04,
                    pitch: -6,
                    flip: -5,
                    offsetX: -2
                ),
                [
                    step(
                        16_000_000,
                        EmojiPanelGlyphPose(
                            scaleX: 1.06,
                            scaleY: 1.06,
                            rotation: 0.04,
                            pitch: 6,
                            flip: 5,
                            offsetX: 2
                        ),
                        launch
                    ),
                    step(
                        56_000_000,
                        EmojiPanelGlyphPose(
                            rotation: -0.03,
                            pitch: -4,
                            flip: -3,
                            offsetX: -1
                        ),
                        quick
                    ),
                    step(
                        56_000_000,
                        EmojiPanelGlyphPose(
                            rotation: 0.02,
                            pitch: 3,
                            flip: 2,
                            offsetX: 1
                        ),
                        quick
                    ),
                    step(98_000_000, .identity, settle)
                ]
            )
        case .lightning:
            return fourBeat(
                EmojiPanelGlyphPose(
                    scaleX: 0.76,
                    scaleY: 0.76,
                    rotation: -0.08,
                    pitch: 26,
                    flip: -4
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.18,
                    scaleY: 1.18,
                    rotation: 0.07,
                    pitch: -16,
                    flip: 14,
                    offsetY: -7
                ),
                EmojiPanelGlyphPose(
                    scaleX: 0.92,
                    scaleY: 0.92,
                    rotation: -0.05,
                    pitch: 18,
                    flip: -18,
                    offsetY: 2
                ),
                EmojiPanelGlyphPose(
                    scaleX: 1.05,
                    scaleY: 1.05,
                    rotation: 0.025,
                    pitch: -6,
                    flip: 8,
                    offsetY: -3
                ),
                settleDelay: 96_000_000
            )
        }
    }

    private static func _legacyPlan(
        for motion: StickerEmojiEffect.Motion
    ) -> (start: EmojiPanelGlyphPose, steps: [EmojiPanelGlyphStep]) {
        let snap = Animation.spring(response: 0.20, dampingFraction: 0.62)
        let settle = Animation.spring(response: 0.28, dampingFraction: 0.80)
        let ease = Animation.easeOut(duration: 0.18)
        let identity = EmojiPanelGlyphPose.identity

        switch motion {
        case .bounce:
            return (
                EmojiPanelGlyphPose(scaleX: 0.90, scaleY: 0.90),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.09, scaleY: 1.07,
                                                    offsetY: -4),
                          animation: snap),
                    .init(delay: 120_000_000, pose: identity, animation: settle)
                ]
            )
        case .pulse:
            return (
                EmojiPanelGlyphPose(scaleX: 0.88, scaleY: 0.88),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.11, scaleY: 1.11,
                                                    offsetY: -1),
                          animation: snap),
                    .init(delay: 110_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 0.97, scaleY: 0.97),
                          animation: settle),
                    .init(delay: 100_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.06, scaleY: 1.06,
                                                    offsetY: -4),
                          animation: snap),
                    .init(delay: 130_000_000, pose: identity, animation: settle)
                ]
            )
        case .press:
            return (
                EmojiPanelGlyphPose(scaleX: 0.96, scaleY: 0.86, offsetY: 1),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.09, scaleY: 1.09,
                                                    offsetY: -2),
                          animation: snap),
                    .init(delay: 100_000_000, pose: identity, animation: settle)
                ]
            )
        case .swing:
            return (
                EmojiPanelGlyphPose(scaleX: 0.94, scaleY: 0.94, rotation: -0.12),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.04, scaleY: 1.04,
                                                    rotation: 0.10),
                          animation: snap),
                    .init(delay: 100_000_000,
                          pose: EmojiPanelGlyphPose(rotation: -0.04),
                          animation: settle),
                    .init(delay: 100_000_000, pose: identity, animation: settle)
                ]
            )
        case .glide:
            return (
                EmojiPanelGlyphPose(scaleX: 0.92, scaleY: 0.92,
                                    offsetX: -5, offsetY: 2),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.05, scaleY: 1.05,
                                                    rotation: 0.04,
                                                    offsetX: 3, offsetY: -3),
                          animation: snap),
                    .init(delay: 150_000_000, pose: identity, animation: settle)
                ]
            )
        case .drift:
            return (
                EmojiPanelGlyphPose(scaleX: 0.92, scaleY: 0.92, offsetY: 3),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.04, scaleY: 1.04,
                                                    offsetY: -4),
                          animation: snap),
                    .init(delay: 170_000_000, pose: identity, animation: settle)
                ]
            )
        case .drop:
            return (
                EmojiPanelGlyphPose(scaleX: 0.88, scaleY: 0.88, offsetY: -6),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.07, scaleY: 0.94,
                                                    offsetY: 1),
                          animation: snap),
                    .init(delay: 110_000_000, pose: identity, animation: settle)
                ]
            )
        case .sparkle:
            return (
                EmojiPanelGlyphPose(scaleX: 0.86, scaleY: 0.86, rotation: -0.08),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.08, scaleY: 1.08,
                                                    rotation: 0.06),
                          animation: snap),
                    .init(delay: 100_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 0.98, scaleY: 0.98,
                                                    rotation: -0.02),
                          animation: settle),
                    .init(delay: 120_000_000, pose: identity, animation: ease)
                ]
            )
        case .flip:
            return (
                EmojiPanelGlyphPose(scaleX: 0.94, scaleY: 0.94, flip: -18),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.04, scaleY: 1.04,
                                                    flip: 42),
                          animation: snap),
                    .init(delay: 150_000_000, pose: identity, animation: settle)
                ]
            )
        case .spin:
            return (
                EmojiPanelGlyphPose(scaleX: 0.90, scaleY: 0.90, rotation: -0.25),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.06, scaleY: 1.06,
                                                    rotation: 1.4),
                          animation: snap),
                    .init(delay: 220_000_000,
                          pose: EmojiPanelGlyphPose(rotation: 4.2),
                          animation: ease),
                    .init(delay: 160_000_000,
                          pose: EmojiPanelGlyphPose(rotation: .pi * 2),
                          animation: ease)
                ]
            )
        case .tremble:
            return (
                EmojiPanelGlyphPose(rotation: -0.03, offsetX: -2),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(rotation: 0.04, offsetX: 3),
                          animation: ease),
                    .init(delay: 55_000_000,
                          pose: EmojiPanelGlyphPose(rotation: -0.03, offsetX: -2),
                          animation: ease),
                    .init(delay: 55_000_000,
                          pose: EmojiPanelGlyphPose(rotation: 0.02, offsetX: 2),
                          animation: ease),
                    .init(delay: 90_000_000, pose: identity, animation: settle)
                ]
            )
        case .sink:
            return (
                EmojiPanelGlyphPose(scaleX: 0.94, scaleY: 0.94, offsetY: -2),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 0.93, scaleY: 0.93,
                                                    offsetY: 3, opacity: 0.82),
                          animation: settle),
                    .init(delay: 220_000_000, pose: identity, animation: settle)
                ]
            )
        case .pop:
            return (
                EmojiPanelGlyphPose(scaleX: 0.78, scaleY: 0.78),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.14, scaleY: 1.14,
                                                    offsetY: -3),
                          animation: snap),
                    .init(delay: 90_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 0.95, scaleY: 0.95),
                          animation: settle),
                    .init(delay: 90_000_000, pose: identity, animation: settle)
                ]
            )
        case .lunar:
            return (
                EmojiPanelGlyphPose(scaleX: 0.94, scaleY: 0.94,
                                    rotation: -0.16, offsetY: 2),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.04, scaleY: 1.04,
                                                    rotation: 0.10, offsetY: -4),
                          animation: snap),
                    .init(delay: 170_000_000, pose: identity, animation: settle)
                ]
            )
        case .solar:
            return (
                EmojiPanelGlyphPose(scaleX: 0.88, scaleY: 0.88, rotation: -0.12),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.10, scaleY: 1.10,
                                                    rotation: 0.10),
                          animation: snap),
                    .init(delay: 170_000_000, pose: identity, animation: settle)
                ]
            )
        case .slash:
            return (
                EmojiPanelGlyphPose(scaleX: 0.88, scaleY: 0.88, rotation: -0.55),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.07, scaleY: 1.07,
                                                    rotation: 0.28),
                          animation: snap),
                    .init(delay: 130_000_000, pose: identity, animation: settle)
                ]
            )
        case .heartbreak:
            return (
                EmojiPanelGlyphPose(rotation: -0.04, offsetX: -3, offsetY: -1),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(scaleX: 1.04, scaleY: 1.04,
                                                    rotation: 0.06,
                                                    offsetX: 3, offsetY: 3),
                          animation: snap),
                    .init(delay: 150_000_000,
                          pose: EmojiPanelGlyphPose(offsetY: 4, opacity: 0.82),
                          animation: settle),
                    .init(delay: 100_000_000, pose: identity, animation: settle)
                ]
            )
        case .cold:
            return (
                EmojiPanelGlyphPose(rotation: -0.03, offsetX: -2),
                [
                    .init(delay: 16_000_000,
                          pose: EmojiPanelGlyphPose(rotation: 0.03, offsetX: 2),
                          animation: ease),
                    .init(delay: 60_000_000,
                          pose: EmojiPanelGlyphPose(rotation: -0.02, offsetX: -1),
                          animation: ease),
                    .init(delay: 100_000_000, pose: identity, animation: settle)
                ]
            )
        case .lightning:
            return (
                EmojiPanelGlyphPose(scaleX: 0.78, scaleY: 0.78, pitch: 22),
                [
                    .init(
                        delay: 16_000_000,
                        pose: EmojiPanelGlyphPose(
                            scaleX: 1.16,
                            scaleY: 1.16,
                            pitch: -14,
                            flip: 12,
                            offsetY: -6
                        ),
                        animation: snap
                    ),
                    .init(
                        delay: 90_000_000,
                        pose: identity,
                        animation: settle
                    )
                ]
            )
        }
    }
}

private struct EmojiPanelTilePressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        Color.primary.opacity(
                            configuration.isPressed ? 0.075 : 0
                        )
                    )
            }
            .scaleEffect(
                configuration.isPressed && !reduceMotion ? 0.90 : 1
            )
            .animation(
                configuration.isPressed
                    ? .easeOut(duration: 0.06)
                    : .interactiveSpring(
                        response: 0.28,
                        dampingFraction: 0.72,
                        blendDuration: 0.03
                    ),
                value: configuration.isPressed
            )
    }
}

struct EmojiPanel: View {
    @Binding var draft: String
    var onSend: () -> Void
    var onDelete: () -> Void

    var onInsert: ((String) -> Void)? = nil

    var onSendSticker: ((String) -> Void)? = nil

    var onOpenStore: (() -> Void)? = nil

    var onCaptureSticker: (() -> Void)? = nil

    var mine: StickerMine? = nil
    var onExpandedChange: ((Bool) -> Void)? = nil
    var availableHeight: CGFloat? = nil

    @State private var tab = 1

    @State private var recent: [String] = EmojiPanel.loadRecent()
    @State private var emojiSearch = ""
    @FocusState private var searchFocused: Bool

    @State private var installed: [PanelPack] = []

    @ObservedObject private var catalog = StickerCatalog.shared
    @State private var panelHeight: CGFloat = 0
    @Environment(\.colorScheme) private var scheme

    private var packTabs: [PanelPack] {
        var seen = Set<String>()
        var list: [PanelPack] = []
        for pack in installed where seen.insert(pack.id).inserted {
            list.append(pack)
        }
        for pack in mine?.packList ?? [] {
            let id = pack.id ?? ""
            guard !id.isEmpty, seen.insert(id).inserted else { continue }
            let rawIcon = pack.icon ?? ""
            let icon = rawIcon.isEmpty ? (pack.stickers?.first ?? "✨") : rawIcon
            list.append(PanelPack(
                id: id,
                name: pack.name ?? Tr("表情包"),
                icon: icon,
                stickers: pack.stickers ?? [],
                isImage: true
            ))
        }
        return list
    }

    private var singleStickers: [String] {
        mine?.singleList ?? []
    }

    private var extraMinePacks: [StickerPack] {
        let known = Set(installed.map(\.id))
        return mine?.packList.filter { pack in
            guard let id = pack.id, !id.isEmpty else { return false }
            return !known.contains(id)
        } ?? []
    }

    private var singleTabIndex: Int {
        4 + packTabs.count
    }

    private var maximumTabIndex: Int {
        singleStickers.isEmpty ? 3 + packTabs.count : 4 + packTabs.count
    }

    private var emojiRowH: CGFloat {
        min(43, max(38, (L.width - 16) / 8))
    }
    private var standardHeight: CGFloat {
        let handleH: CGFloat = 18
        let tabsH: CGFloat = 48
        let deleteH = L.v(38, 10.4, 42)
        return handleH + tabsH + deleteH + emojiRowH * 5 + 10
    }
    private var minimumHeight: CGFloat {
        let handleH: CGFloat = 18
        let tabsH: CGFloat = 48
        let deleteH = L.v(38, 10.4, 42)
        return handleH + tabsH + deleteH + emojiRowH * 3 + 10
    }
    private var maximumHeight: CGFloat {
        if let availableHeight {
            return max(minimumHeight, availableHeight)
        }
        return max(
            standardHeight,
            min(L.height * 0.72, L.height - L.safeTop - 84)
        )
    }
    private var resolvedHeight: CGFloat {
        let available = searchFocused
            ? max(minimumHeight, min(maximumHeight, L.height * 0.46))
            : maximumHeight
        return min(max(panelHeight == 0 ? standardHeight : panelHeight,
                minimumHeight),
            available)
    }
    private var isExpanded: Bool {
        resolvedHeight > standardHeight + 18
    }

    private let cols = Array(
        repeating: GridItem(.flexible(), spacing: 2),
        count: 8
    )
    private let stickerCols = Array(
        repeating: GridItem(.flexible(), spacing: 10),
        count: 4
    )
    private var stickerCellSide: CGFloat {
        floor(min(86, max(64, (L.width - 56) / 4)))
    }
    private var stickerCellHeight: CGFloat {
        stickerCellSide
    }
    private let panelTabWidth: CGFloat = 46
    private let panelTabHeight: CGFloat = 42
    private static let recentKey = "emoji.recent"

    private static func loadRecent() -> [String] {
        (UserDefaults.standard.array(forKey: recentKey) as? [String]) ?? []
    }

    private func use(_ glyph: String) {
        SystemHaptics.soft()
        if let onInsert {
            onInsert(glyph)
        } else {
            draft += glyph
        }
        var list = recent.filter { $0 != glyph }
        list.insert(glyph, at: 0)
        if list.count > 24 { list = Array(list.prefix(24)) }
        recent = list
        UserDefaults.standard.set(list, forKey: Self.recentKey)
    }

    private func tile(_ glyph: String) -> some View {
        EmojiPanelGlyphTile(
            glyph: glyph,
            dimension: min(34, emojiRowH - 6),
            onTap: { use(glyph) }
        )
        .frame(height: emojiRowH)
    }

    private func emojiGrid(_ list: [String]) -> some View {
        ScrollView(showsIndicators: false) {
            LazyVGrid(columns: cols, spacing: 0) {
                ForEach(list.indices, id: \.self) { i in tile(list[i]) }
            }
            .padding(.horizontal, L.v(4, 1, 8))
            .padding(.top, L.v(5, 2, 9))
            .padding(.bottom, 4)
        }
    }

    private var classicPage: some View {
        var seen = Set<String>()
        let glyphs = ClassicEmojiSet.all.map { $0.glyph }.filter { seen.insert($0).inserted }
        return emojiGrid(glyphs)
    }

    private var systemPage: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(EmojiThemes.all.indices, id: \.self) { t in
                    let theme = EmojiThemes.all[t]
                    Text(theme.name)
                        .font(pf(11.5))
                        .foregroundColor(C.subLabel)
                        .padding(.horizontal, L.v(10, 3.2, 14))
                        .padding(.top, t == 0 ? 8 : 12)
                        .padding(.bottom, 2)
                    LazyVGrid(columns: cols, spacing: 0) {
                        ForEach(theme.list.indices, id: \.self) { i in tile(theme.list[i]) }
                    }
                    .padding(.horizontal, L.v(4, 1, 8))
                }
            }
            .padding(.bottom, 6)
        }
    }

    private var searchableGlyphs: [String] {
        var seen = Set<String>()
        var list: [String] = []
        for glyph in ClassicEmojiSet.all.map({ $0.glyph }) + EmojiThemes.all.flatMap({ $0.list }) {
            if seen.insert(glyph).inserted { list.append(glyph) }
        }
        return list
    }

    private var searchResults: [String] {
        let key = emojiSearch.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !key.isEmpty else { return [] }
        let codeGlyphs = ClassicEmojiSet.all
            .filter { $0.code.lowercased().contains(key) }
            .map { $0.glyph }
        var seen = Set<String>()
        return (codeGlyphs + searchableGlyphs.filter { $0.contains(emojiSearch) })
            .filter { seen.insert($0).inserted }
    }

    private var likeGlyphs: [String] {
        let wanted = ["赞", "强", "给力", "加油", "鼓掌", "比心", "ok",
                      "胜利", "棒", "爱心", "抱拳", "庆祝", "666"]
        var seen = Set<String>()
        let fromClassic = ClassicEmojiSet.all
            .filter { item in
                let code = item.code.lowercased()
                return wanted.contains { code.contains($0) }
            }
            .map { $0.glyph }
        let extras = ["👍", "❤️", "💪", "👏", "🙏", "🤝", "✌️", "👌",
                      "🫶", "💯", "🎉", "🔥", "⭐️", "🫡"]
        return (fromClassic + extras).filter { seen.insert($0).inserted }
    }

    private var emojiSearchPage: some View {
        VStack(spacing: 0) {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(C.subLabel)
                TextField(Tr("搜索表情"), text: $emojiSearch)
                    .font(pf(14))
                    .focused($searchFocused)
                    .submitLabel(.search)
                if !emojiSearch.isEmpty {
                    Button {
                        emojiSearch = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(C.subLabel)
                    }
                    .buttonStyle(XDesignPressStyle())
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 36)
            .background {
                Capsule(style: .continuous)
                    .fill(
                        Color.primary.opacity(scheme == .dark ? 0.075 : 0.055)
                    )
                    .overlay {
                        Capsule(style: .continuous)
                            .stroke(C.hairline.opacity(0.40), lineWidth: 0.5)
                    }
            }
            .padding(.horizontal, 10)
            .padding(.top, 6)

            if emojiSearch.isEmpty {
                if recent.isEmpty {
                    VStack(spacing: 7) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 22, weight: .light))
                            .foregroundStyle(C.subLabel)
                        Text(Tr("搜索表情和表情包"))
                            .font(pf(12.5))
                            .foregroundStyle(C.subLabel)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView(showsIndicators: false) {
                        packTitle("🕘", Tr("最近使用"))
                        emojiRow(recent)
                    }
                }
            } else if searchResults.isEmpty {
                Text(Tr("没有找到表情"))
                    .font(pf(13))
                    .foregroundStyle(C.subLabel)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                emojiGrid(searchResults)
            }
        }
    }

    @ViewBuilder
    private var recentPage: some View {
        if recent.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 24, weight: .light))
                    .foregroundColor(C.subLabel)
                Text(Tr("用过的表情会出现在这里"))
                    .font(pf(12.5))
                    .foregroundColor(C.subLabel)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            emojiGrid(recent)
        }
    }

    private var minePage: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {

                HStack(spacing: 8) {
                    packActionButton(Tr("表情商店"), symbol: "plus") {
                        onOpenStore?()
                    }
                    packActionButton(Tr("拍摄表情"), symbol: "camera.fill") {
                        onCaptureSticker?()
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
                .padding(.top, 8)

                ForEach(installed.indices, id: \.self) { i in
                    let pack = installed[i]
                    packTitle(pack.icon.isEmpty ? "✨" : pack.icon, pack.name)
                    if pack.isImage {
                        stickerRow(pack.stickers)
                    } else {
                        emojiRow(pack.stickers)
                    }
                }

                if !extraMinePacks.isEmpty {
                    let packs = extraMinePacks
                    ForEach(packs.indices, id: \.self) { i in
                        packTitle(packs[i].icon ?? "😀", packs[i].name ?? Tr("表情包"))
                        stickerRow(packs[i].stickers ?? [])
                    }
                }

                if let singles = mine?.singleList, !singles.isEmpty {
                    packTitle("⭐", Tr("我添加的表情"))
                    stickerRow(singles)
                }

                packTitle("🖼", Tr("我们的表情"))
                imageStickerRow

            }
            .padding(.top, L.v(2, 0.6, 4))
            .padding(.bottom, 6)
        }
    }

    private func packActionButton(_ title: String,
                                  symbol: String,
                                  action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 12.5, weight: .semibold))
                Text(title)
            .font(pf(12.5, .medium))
            }
            .foregroundStyle(C.label)
            .padding(.horizontal, 10)
            .frame(height: 32)
            .background {
                Capsule(style: .continuous)
                    .fill(
                        Color.primary.opacity(scheme == .dark ? 0.075 : 0.05)
                    )
            }
            .overlay(Capsule().stroke(C.hairline.opacity(0.55), lineWidth: 0.5))
        }
        .buttonStyle(XDesignPressStyle())
    }

    private func packTitle(_ icon: String, _ name: String) -> some View {
        HStack(spacing: 6) {
            Text(icon).font(pf(13))
            Text(name).font(pf(11.5)).foregroundColor(C.subLabel)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, L.v(10, 3.2, 14))
        .padding(.top, 10)
        .padding(.bottom, 2)
    }

    private func tabChrome<Content: View>(
        selected: Bool,
        @ViewBuilder content: () -> Content
    ) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(
                    selected
                        ? Color.primary.opacity(
                            scheme == .dark ? 0.11 : 0.065
                        )
                        : Color.clear
                )
            content()
                .frame(width: 34, height: 32)
                .scaleEffect(selected ? 1.04 : 0.96)
                .opacity(selected ? 1 : 0.74)
        }
        .frame(width: panelTabWidth, height: panelTabHeight)
        .contentShape(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
        )
        .animation(
            .interactiveSpring(
                response: 0.28,
                dampingFraction: 0.86,
                blendDuration: 0.03
            ),
            value: selected
        )
    }

    private func emojiRow(_ list: [String]) -> some View {
        LazyVGrid(columns: cols, spacing: 0) {
            ForEach(list.indices, id: \.self) { i in tile(list[i]) }
        }
        .padding(.horizontal, L.v(4, 1, 8))
    }

    private func stickerRow(_ list: [String]) -> some View {
        LazyVGrid(columns: stickerCols, spacing: 10) {
            ForEach(list.indices, id: \.self) { i in
                Button { tapSticker(list[i]) } label: {
                    stickerTile(list[i])
                }
                .buttonStyle(XDesignPressStyle())
            }
        }
        .padding(.horizontal, 14)
    }

    private var imageStickerRow: some View {
        LazyVGrid(columns: stickerCols, spacing: 10) {
            ForEach(EmojiSet.ours.indices, id: \.self) { i in
                Button { onSendSticker?(EmojiSet.url(i)) } label: {
                    stickerTile(EmojiSet.url(i))
                }
                .buttonStyle(XDesignPressStyle())
            }
        }
        .padding(.horizontal, 14)
    }

    private func stickerTile(_ value: String) -> some View {
        ZStack {
            Color.clear

            if isImageSticker(value) {
                StickerThumb(url: value, fillsFrame: false)
                    .frame(width: stickerCellSide - 10,
                           height: stickerCellSide - 10)
                    .clipped()
            } else {
                Text(value)
                    .font(pf(L.v(23, 6.6, 28)))
                    .frame(width: stickerCellSide - 10,
                           height: stickerCellSide - 10)
                    .minimumScaleFactor(0.82)
                    .lineLimit(1)
            }
        }
        .frame(width: stickerCellSide, height: stickerCellHeight)
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func tapSticker(_ s: String) {
        guard isImageSticker(s) else { use(s); return }

        SystemHaptics.soft()
        let path = (s.hasPrefix("http") || s.hasPrefix("/")) ? s : "/" + s
        onSendSticker?(path)
    }

    private func isImageSticker(_ s: String) -> Bool {
        s.hasPrefix("http") || s.hasPrefix("/uploads") || s.hasPrefix("/emoji") || s.hasPrefix("emoji/")
    }

    private func tabButton(_ i: Int, _ title: String, _ symbol: String) -> some View {
        Button {
            SystemHaptics.selection()
            withAnimation(tabSelectionAnimation) { tab = i }
        } label: {
            tabChrome(selected: tab == i) {
                Image(systemName: symbol)
                    .font(.system(size: L.v(20, 5.6, 22), weight: .medium))
                    .foregroundColor(tab == i ? C.label : C.subLabel)
            }
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(title)
    }

    private func glyphTabButton(_ i: Int, _ title: String, _ glyph: String) -> some View {
        Button {
            SystemHaptics.selection()
            withAnimation(tabSelectionAnimation) { tab = i }
        } label: {
            tabChrome(selected: tab == i) {
                Text(glyph)
                    .font(.system(size: 24))
                    .scaleEffect(tab == i ? 1.06 : 0.94)
                    .opacity(tab == i ? 1 : 0.72)
            }
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(title)
    }

    private func packTabButton(_ i: Int, _ pack: PanelPack) -> some View {
        Button {
            SystemHaptics.selection()
            withAnimation(tabSelectionAnimation) { tab = i }
        } label: {
            tabChrome(selected: tab == i) {
                Group {
                    if pack.isImage && isImageSticker(pack.icon) {
                        StickerThumb(url: pack.icon, fillsFrame: true)
                    } else {
                        Text(pack.icon).font(pf(L.v(19, 5.4, 22)))
                    }
                }
            }
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(pack.name)
    }

    private func singleTabButton(_ i: Int, _ title: String, _ sticker: String) -> some View {
        Button {
            SystemHaptics.selection()
            withAnimation(tabSelectionAnimation) { tab = i }
        } label: {
            tabChrome(selected: tab == i) {
                Group {
                    if isImageSticker(sticker) {
                    StickerThumb(url: sticker, fillsFrame: true)
                    } else {
                        Text(sticker).font(pf(L.v(21, 5.8, 23)))
                    }
                }
            }
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(title)
    }

    private var tabSelectionAnimation: Animation {
        .interactiveSpring(
            response: 0.28,
            dampingFraction: 0.86,
            blendDuration: 0.03
        )
    }

    private func packPage(_ pack: PanelPack) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                if pack.isImage && isImageSticker(pack.icon) {
                    StickerThumb(url: pack.icon, fillsFrame: true)
                        .frame(width: 18, height: 18)
                } else {
                    Text(pack.icon).font(pf(13))
                }
                Text(pack.name).font(pf(11.5)).foregroundColor(C.subLabel)
                Text("\(pack.stickers.count) 个")
                    .font(pf(11))
                    .foregroundColor(C.subLabel.opacity(0.8))
                Spacer(minLength: 0)
            }
            .padding(.horizontal, L.v(10, 3.2, 14))
            .padding(.top, 8)
            .padding(.bottom, 2)
            if pack.isImage {

                ScrollView(showsIndicators: false) {
                    stickerRow(pack.stickers)
                }
            } else {
                emojiGrid(pack.stickers)
            }
        }
    }

    private func buildInstalled() -> [PanelPack] {
        var out: [PanelPack] = []
        for b in StickerLib.mine {
            out.append(PanelPack(id: b.id, name: b.name, icon: b.icon,
                                 stickers: b.stickers, isImage: false))
        }
        for r in catalog.packs where StickerLib.isRemoteIn(r.id) {
            out.append(PanelPack(id: r.id, name: r.name, icon: r.icon,
                                 stickers: r.paths, isImage: true))
        }
        return out
    }

    @ViewBuilder
    private var activePanelPage: some View {
        if tab == 0 {
            emojiSearchPage
        } else if tab == 1 {
            classicPage
        } else if tab == 2 {
            emojiGrid(likeGlyphs)
        } else if tab == 3 {
            minePage
        } else if tab >= 4, tab < 4 + packTabs.count {
            packPage(packTabs[tab - 4])
        } else if tab == singleTabIndex, !singleStickers.isEmpty {
            ScrollView(showsIndicators: false) {
                packTitle("⭐", Tr("我添加的表情"))
                stickerRow(singleStickers)
            }
        } else {
            classicPage
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            NativePanelResizeHandle(
                height: $panelHeight,
                minimumHeight: minimumHeight,
                standardHeight: standardHeight,
                maximumHeight: maximumHeight,
                accessibilityTitle: Tr("调整表情面板高度")
            )
            .frame(height: 18)

            activePanelPage
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onAppear {
                installed = buildInstalled()
                if tab < 0 || tab > maximumTabIndex { tab = 1 }
            }
            .task {
                await StickerCatalog.shared.loadIfNeeded()
                installed = buildInstalled()
            }
            .onChange(of: catalog.packs) { _ in
                installed = buildInstalled()
                if tab < 0 || tab > maximumTabIndex { tab = 1 }
            }
            .onChange(of: mine) { _ in
                installed = buildInstalled()
                if tab < 0 || tab > maximumTabIndex { tab = 1 }
            }
            .onChange(of: maximumTabIndex) { limit in
                if tab > limit { tab = 1 }
            }
            .onChange(of: isExpanded) { value in
                onExpandedChange?(value)
            }

            HStack(spacing: 4) {
                ScrollViewReader { tabProxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 2) {
                            tabButton(0, Tr("搜索"), "magnifyingglass").id(0)
                            tabButton(1, Tr("笑脸"), "face.smiling").id(1)
                            tabButton(2, Tr("赞"), "hand.thumbsup").id(2)
                            tabButton(3, Tr("表情包"), "square.grid.2x2").id(3)
                            ForEach(packTabs.indices, id: \.self) { offset in
                                packTabButton(4 + offset, packTabs[offset])
                                    .id(4 + offset)
                            }
                            Button {
                                SystemHaptics.selection()
                                onCaptureSticker?()
                            } label: {
                                tabChrome(selected: false) {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: L.v(18, 5.0, 20), weight: .semibold))
                                        .foregroundStyle(C.label)
                                }
                            }
                            .buttonStyle(XDesignPressStyle())
                            .accessibilityLabel(Tr("拍摄表情"))
                            if let first = singleStickers.first {
                                singleTabButton(singleTabIndex, Tr("我添加的表情"), first)
                                    .id(singleTabIndex)
                            }
                        }
                        .padding(.horizontal, 10)
                    }
                    .onChange(of: tab) { value in
                        withAnimation(.easeOut(duration: 0.18)) {
                            tabProxy.scrollTo(value, anchor: .center)
                        }
                    }
                    .onAppear {
                        tabProxy.scrollTo(tab, anchor: .center)
                    }
                }

                Rectangle()
                    .fill(C.hairline.opacity(0.46))
                    .frame(width: 0.5, height: 22)

                Button {
                    SystemHaptics.selection()
                    withAnimation(
                        .interactiveSpring(
                            response: 0.24,
                            dampingFraction: 0.92,
                            blendDuration: 0.08
                        )
                    ) {
                        panelHeight = isExpanded
                            ? standardHeight
                            : maximumHeight
                    }
                } label: {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.up")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(C.subLabel)
                        .frame(width: 42, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(XDesignPressStyle())
                .accessibilityLabel(isExpanded ? Tr("收起") : Tr("展开"))
            }
            .padding(.vertical, 3)
            .padding(.horizontal, 10)
            .frame(height: 48)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(C.hairline.opacity(0.28))
                    .frame(height: 0.5)
            }

            VStack(spacing: 0) {
                Rectangle()
                    .fill(C.hairline.opacity(0.32))
                    .frame(height: 0.5)
                HStack {
                    Button {
                        SystemHaptics.light()
                        onDelete()
                    } label: {
                        Image(systemName: "delete.left")
                            .font(.system(
                                size: L.v(20, 5.8, 22),
                                weight: .regular
                            ))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(C.label.opacity(0.82))
                            .frame(width: 34, height: 32)
                        .background {
                            Circle()
                                .fill(
                                    Color.primary.opacity(
                                        scheme == .dark ? 0.075 : 0.05
                                    )
                                )
                        }
                        .frame(width: 44, height: 34)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(XDesignPressStyle())
                    .accessibilityLabel(Tr("删除"))

                    Spacer()

                    let canSend = !draft.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ).isEmpty
                    Button {
                        SystemHaptics.medium()
                        onSend()
                    } label: {
                        Text(Tr("发送"))
                            .font(pf(14.5, .semibold))
                            .foregroundStyle(
                                canSend
                                    ? Color.white
                                    : C.subLabel.opacity(0.72)
                            )
                            .padding(.horizontal, 17)
                            .frame(height: 32)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(
                                        canSend
                                            ? AppSemanticColor.accent
                                            : Color.primary.opacity(0.055)
                                    )
                            )
                            .overlay {
                                Capsule(style: .continuous)
                                    .stroke(
                                        Color.white.opacity(
                                            canSend ? 0.15 : 0
                                        ),
                                        lineWidth: 0.5
                                    )
                            }
                    }
                    .buttonStyle(XDesignPressStyle())
                    .disabled(!canSend)
                    .accessibilityLabel(Tr("发送"))
                }
                .padding(.horizontal, L.v(12, 3.8, 15))
                .frame(maxHeight: .infinity)
            }
            .frame(height: L.v(38, 10.4, 42))
        }
        .frame(height: resolvedHeight)
        .onAppear {
            if panelHeight == 0 {
                panelHeight = standardHeight
            }
        }
        .onChange(of: standardHeight) { value in
            if panelHeight == 0 {
                panelHeight = value
            } else {
                panelHeight = min(max(panelHeight, minimumHeight), maximumHeight)
            }
        }
    }
}

struct GiftPanel: View {
    let gifts: [Gift]
    var onTap: (Gift) -> Void

    @State private var page = 0
    private let perPage = 8

    private var pages: [[Gift]] {
        stride(from: 0, to: max(1, gifts.count), by: perPage).map { start in
            Array(gifts[start..<min(start + perPage, gifts.count)])
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if gifts.isEmpty {
                Text(Tr("礼物还没配"))
                    .font(pf(14))
                    .foregroundColor(C.subLabel)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { p in
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: L.v(8, 2.8, 13)), count: 4),
                                  spacing: L.v(8, 2.8, 13)) {
                            ForEach(pages[p].indices, id: \.self) { i in
                                let g = pages[p][i]
                                Button {
                                    onTap(g)
                                } label: {
                                    VStack(spacing: L.v(3, 1.2, 5)) {
                                        Text(g.icon ?? "🎁").font(pf(L.v(22, 6.4, 27)))
                                        Text(g.name ?? "礼物")
                                            .font(pf(L.v(10.5, 3, 12)))
                                            .foregroundColor(C.subLabel)
                                            .lineLimit(1)
                    Text("¥\(Int(g.price ?? 0))")
                        .font(pfMoney(L.v(10, 2.8, 11.5)))
                                            .foregroundColor(C.red)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .frame(height: (panelH - L.v(22, 6, 26) - L.v(24, 7.6, 32)) / 2)
                                    .background { CardGlassBox(radius: L.v(6, 2, 9)) }
                                }
                                .buttonStyle(XDesignPressStyle())
                            }
                        }
                        .padding(.horizontal, L.v(10, 3.2, 14))
                        .padding(.top, L.v(10, 3.2, 14))
                        .tag(p)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                HStack(spacing: L.v(5, 1.6, 7)) {
                    ForEach(pages.indices, id: \.self) { i in
                        Circle()
                            .fill(i == page ? Color.dyn(0xBFBFBF, 0xB8B8B8) : Color.dyn(0xCFCFCF, 0x4A4A4A))
                            .frame(width: L.v(5, 1.5, 7), height: L.v(5, 1.5, 7))
                    }
                }
                .frame(height: L.v(22, 6, 26))
            }
        }
        .frame(height: panelH)
        .background(C.tabBg)
    }
}

struct MentionPanel: View {

    let members: [User]
    @Binding var query: String

    let canAtAll: Bool
    let loading: Bool
    let hasMore: Bool

    let title: (User) -> String
    let onQueryChange: (String) -> Void
    let onLoadMore: () -> Void
    let onPick: (User) -> Void
    let onPickAll: () -> Void
    @State private var activeLetter = ""
    @State private var indexedMembers: [MentionIndexedMember] = []

    private struct MentionIndexedMember: Identifiable {
        let id: String
        let user: User
        let name: String
        let letter: String
        let searchText: String
    }

    private var filtered: [MentionIndexedMember] {
        let key = query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        guard !key.isEmpty else { return indexedMembers }
        return indexedMembers.filter {
            $0.searchText.contains(key)
        }
    }

    private var grouped: [(letter: String, users: [MentionIndexedMember])] {
        Dictionary(grouping: filtered, by: \.letter)
            .map { (letter: $0.key, users: $0.value.sorted {
                $0.name.localizedCompare($1.name) == .orderedAscending
            }) }
            .sorted { $0.letter < $1.letter }
    }

    var body: some View {
        VStack(spacing: 0) {

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(C.subLabel)
                TextField(Tr("搜索成员"), text: $query)
                    .font(systemTextFont(15, .regular, relativeTo: .body))
                    .foregroundColor(C.label)
                if loading {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(C.subLabel)
                } else if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(C.subLabel.opacity(0.76))
                    }
                    .buttonStyle(XDesignPressStyle())
                    .accessibilityLabel(Tr("清除"))
                }
            }
            .padding(.horizontal, 11)
            .frame(height: 36)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color(uiColor: .tertiarySystemFill))
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color.primary.opacity(0.055), lineWidth: 0.5)
                    }
            }
            .padding(.horizontal, 12)
            .padding(.top, 9)
            .padding(.bottom, 7)

            if !grouped.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(grouped, id: \.letter) { group in
                            Button {
                                activeLetter = group.letter
                            } label: {
                                Text(group.letter)
                                    .font(systemTextFont(
                                        12,
                                        activeLetter == group.letter
                                            ? .semibold : .medium,
                                        relativeTo: .caption1
                                    ))
                                    .foregroundColor(activeLetter == group.letter ? .white : C.subLabel)
                                    .frame(width: 28, height: 28)
                                    .background {
                                        RoundedRectangle(
                                            cornerRadius: 9,
                                            style: .continuous
                                        )
                                        .fill(activeLetter == group.letter
                                              ? C.green
                                              : Color.primary.opacity(0.045))
                                    }
                            }
                            .buttonStyle(XDesignPressStyle())
                            .accessibilityLabel(Tr("跳到 ") + group.letter)
                        }
                    }
                    .padding(.horizontal, 12)
                }
                .padding(.bottom, 5)
            }

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                        if indexedMembers.isEmpty &&
                            query.trimmingCharacters(in: .whitespaces).isEmpty {
                            VStack(spacing: 9) {
                                if loading {
                                    ProgressView()
                                        .controlSize(.small)
                                } else {
                                    Image(systemName: "person.2.slash")
                                        .font(.system(size: 22, weight: .light))
                                        .foregroundStyle(C.subLabel.opacity(0.72))
                                }
                                Text(loading ? Tr("正在加载成员") : Tr("暂时没有可选择的成员"))
                                    .font(pf(13))
                                    .foregroundColor(C.subLabel)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 26)
                        }
                        if canAtAll && query.trimmingCharacters(in: .whitespaces).isEmpty {
                            row(icon: "person.3.fill", user: nil, name: Tr("所有人")) { onPickAll() }
                        }
                        ForEach(grouped, id: \.letter) { group in
                            Section {
                                ForEach(group.users) { u in
                                    row(icon: nil, user: u.user, name: u.name) {
                                        onPick(u.user)
                                    }
                                }
                            } header: {
                                HStack(spacing: 8) {
                                    Text(group.letter)
                                        .font(systemTextFont(
                                            12.5,
                                            .semibold,
                                            relativeTo: .caption1
                                        ))
                                        .foregroundColor(C.subLabel)
                                    Spacer(minLength: 0)
                                    Text("\(group.users.count)")
                                        .font(systemTextFont(
                                            10.5,
                                            .medium,
                                            relativeTo: .caption2
                                        ))
                                        .foregroundColor(C.subLabel.opacity(0.62))
                                        .monospacedDigit()
                                }
                                .padding(.horizontal, 14)
                                .frame(height: 27)
                                .background(C.tabBg)
                                .id(group.letter)
                            }
                        }
                        if filtered.isEmpty && !query.trimmingCharacters(in: .whitespaces).isEmpty {
                            VStack(spacing: 9) {
                                if loading {
                                    ProgressView()
                                        .controlSize(.small)
                                } else {
                                    Image(systemName: "person.crop.circle.badge.questionmark")
                                        .font(.system(size: 22, weight: .light))
                                        .foregroundStyle(C.subLabel.opacity(0.72))
                                }
                                Text(Tr("没有找到这个人"))
                                    .font(pf(13))
                                    .foregroundColor(C.subLabel)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 24)
                        }
                        if hasMore {
                            Button(action: onLoadMore) {
                                HStack(spacing: 7) {
                                    if loading {
                                        ProgressView()
                                            .controlSize(.mini)
                                    }
                                    Text(loading ? Tr("正在加载") : Tr("加载更多成员"))
                                        .font(pf(12.5, .medium))
                                }
                                .foregroundColor(C.subLabel)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                            }
                            .buttonStyle(XDesignPressStyle())
                            .disabled(loading)
                            .id("mention-more-\(members.count)")
                            .onAppear {
                                if !loading { onLoadMore() }
                            }
                        }
                    }
                    .onChange(of: activeLetter) { letter in
                        guard !letter.isEmpty else { return }
                        withAnimation(.easeOut(duration: 0.18)) {
                            proxy.scrollTo(letter, anchor: .top)
                        }
                    }
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.clear)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onAppear { rebuildIndex() }
        .onChange(of: members) { _ in rebuildIndex() }
        .onChange(of: query) { value in
            activeLetter = ""
            onQueryChange(value)
        }
    }

    private func rebuildIndex() {
        var seen = Set<String>()
        indexedMembers = members.compactMap { user in
            guard seen.insert(user.id).inserted else { return nil }
            let name = title(user)
            let searchText = [
                name,
                user.nickname ?? "",
                user.username ?? "",
                user.alias ?? ""
            ]
            .joined(separator: " ")
            .lowercased()
            return MentionIndexedMember(
                id: user.id,
                user: user,
                name: name,
                letter: pinyinInitial(name),
                searchText: searchText
            )
        }
    }

    @ViewBuilder
    private func row(icon: String?, user: User?, name: String, tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack(spacing: 12) {
                if let u = user {
                    Avatar(path: u.avatarPath, size: 38, radius: 10)
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(C.green.opacity(0.11))
                        Image(systemName: icon ?? "person.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(C.green)
                    }
                    .frame(width: 38, height: 38)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(systemTextFont(15.5, .medium, relativeTo: .body))
                        .foregroundColor(C.label)
                        .lineLimit(1)
                    if let username = user?.username,
                       !username.isEmpty {
                        Text(username)
                            .font(systemTextFont(
                                11.5,
                                .regular,
                                relativeTo: .caption1
                            ))
                            .foregroundColor(C.subLabel)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: user == nil ? "person.3.fill" : "at")
                    .font(.system(size: user == nil ? 13 : 12,
                                  weight: .semibold))
                    .foregroundColor(C.subLabel.opacity(0.62))
                    .frame(width: 28, height: 28)
                    .background(Color.primary.opacity(0.04), in: Circle())
            }
            .padding(.horizontal, 14)
            .frame(height: 54)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(C.hairline.opacity(0.72))
                    .frame(height: 0.5)
                    .padding(.leading, 64)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle())
    }
}

/// `@` mentions use the same native pull-up drawer behavior as the unread
/// aggregate sheet, while keeping the mention panel's existing glass material.
struct MentionDrawerSheet: View {
    let members: [User]
    @Binding var query: String
    let canAtAll: Bool
    let loading: Bool
    let hasMore: Bool
    let title: (User) -> String
    let onQueryChange: (String) -> Void
    let onLoadMore: () -> Void
    let onPick: (User) -> Void
    let onPickAll: () -> Void

    var body: some View {
        MentionPanel(
            members: members,
            query: $query,
            canAtAll: canAtAll,
            loading: loading,
            hasMore: hasMore,
            title: title,
            onQueryChange: onQueryChange,
            onLoadMore: onLoadMore,
            onPick: onPick,
            onPickAll: onPickAll
        )
        .padding(.top, 16)
        .background {
            ChatPanelNativeGlassMaterial()
                .ignoresSafeArea(edges: .bottom)
        }
        .modifier(MentionDrawerPresentationModifier())
    }
}

private struct MentionDrawerPresentationModifier: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16.4, *) {
            content
                .presentationDetents([.fraction(0.52), .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.clear)
                .presentationBackgroundInteraction(
                    .enabled(upThrough: .fraction(0.52))
                )
                .presentationCornerRadius(XDesign.Radius.sheet + 2)
        } else {
            content
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }
}

struct LocationSheet: View {
    @Environment(\.dismiss) private var dismiss
    var onSend: (String) -> Void

    @State private var name = "我的位置"
    @State private var lat = "31.491200"
    @State private var lng = "120.311900"
    @State private var addr = ""

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text(Tr("位置名称"))) {
                    TextField("我的位置", text: $name)
                }
                Section(header: Text(Tr("经纬度（北纬 / 东经）"))) {
                    HStack {
                        Text(Tr("纬度")).foregroundColor(.secondary)
                        TextField("31.4912", text: $lat).keyboardType(.numbersAndPunctuation)
                    }
                    HStack {
                        Text(Tr("经度")).foregroundColor(.secondary)
                        TextField("120.3119", text: $lng).keyboardType(.numbersAndPunctuation)
                    }
                    if !addr.isEmpty {
                        Text(addr).font(pf(13)).foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle(Tr("发送位置"))
            .navigationBarTitleDisplayMode(.inline)
            .tint(LocationVisual.accent)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button(Tr("取消")) { dismiss() } }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(Tr("发送")) {
                        let payload = "{\"lat\":\(Double(lat) ?? 0),\"lng\":\(Double(lng) ?? 0),\"name\":\"\(name)\",\"addr\":\"\(addr)\"}"
                        onSend(payload)
                        dismiss()
                    }
                }
            }
        }
    }
}
