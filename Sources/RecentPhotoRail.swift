import Photos
import SwiftUI
import UIKit

@MainActor
final class RecentPhotoStore: NSObject, ObservableObject, PHPhotoLibraryChangeObserver {
    static let shared = RecentPhotoStore()

    @Published private(set) var assets: [PHAsset] = []
    @Published private(set) var isLoading = false
    @Published private(set) var accessState =
        PHPhotoLibrary.authorizationStatus(for: .readWrite)

    private let manager = PHCachingImageManager()
    private let thumbCache = NSCache<NSString, UIImage>()
    private var loaded = false
    private var reloadTask: Task<Void, Never>?
    private var fetchResult: PHFetchResult<PHAsset>?
    private var nextAssetIndex = 0
    private let pageSize = 120

    private override init() {
        thumbCache.countLimit = 360
        thumbCache.totalCostLimit = 64 * 1024 * 1024
        super.init()
        PHPhotoLibrary.shared().register(self)
    }

    func loadIfNeeded(force: Bool = false, requestAccess: Bool = false) async {
        guard !isLoading, force || !loaded || assets.isEmpty else { return }
        isLoading = true
        defer { isLoading = false }
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        accessState = status
        switch status {
        case .authorized, .limited:
            await reloadAssets()
            loaded = true
        case .notDetermined:
            guard requestAccess else {
                assets = []
                loaded = false
                return
            }
            let next = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            accessState = next
            if next == .authorized || next == .limited {
                await reloadAssets()
                loaded = true
            } else {
                loaded = false
            }
        default:
            assets = []
            loaded = false
        }
    }

    func thumbnail(for asset: PHAsset, side: CGFloat) async -> UIImage? {
        let pixelSide = max(96, side * UIScreen.main.scale)
        let key = "\(asset.localIdentifier)#\(Int(pixelSide))" as NSString
        if let hit = thumbCache.object(forKey: key) { return hit }

        let options = PHImageRequestOptions()
        options.deliveryMode = .fastFormat
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false
        let size = CGSize(width: pixelSide, height: pixelSide)

        let image: UIImage? = await withCheckedContinuation { continuation in
            var resumed = false
            manager.requestImage(for: asset,
                                 targetSize: size,
                                 contentMode: .aspectFill,
                                 options: options) { image, info in
                guard !resumed else { return }
                let degraded = (info?[PHImageResultIsDegradedKey] as? Bool) == true
                // 很多 iCloud / HEIC 照片会先给一张低清图，再等待数秒才给高清图。
                // 先把低清图交出去，行里立刻有内容；下一次任务命中缓存时会继续更新。
                if degraded, let image {
                    resumed = true
                    continuation.resume(returning: image)
                    return
                }
                resumed = true
                continuation.resume(returning: image)
            }
        }
        if let image {
            let cost = max(1, (image.cgImage?.bytesPerRow ?? 0)
                * (image.cgImage?.height ?? 0))
            thumbCache.setObject(image, forKey: key, cost: cost)
        }
        return image
    }

    func preview(for asset: PHAsset) async -> UIImage? {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true
        options.isSynchronous = false
        let bounds = UIScreen.main.bounds
        let nativeSide = max(bounds.width, bounds.height) * UIScreen.main.scale
        let side = min(2400, max(1200, nativeSide))

        return await withCheckedContinuation { continuation in
            var resumed = false
            manager.requestImage(for: asset,
                                 targetSize: CGSize(width: side, height: side),
                                 contentMode: .aspectFit,
                                 options: options) { image, info in
                guard !resumed else { return }
                let degraded = (info?[PHImageResultIsDegradedKey] as? Bool) == true
                if degraded, image != nil { return }
                resumed = true
                continuation.resume(returning: image)
            }
        }
    }

    /// 抽屉直接连着系统照片库。网格滑到页尾前一屏时再取下一批
    /// PHAsset，初始只占一页元数据，不会因为图库很大而拖慢开抽屉。
    func loadMoreIfNeeded(current asset: PHAsset) {
        guard let result = fetchResult,
              nextAssetIndex < result.count,
              let index = assets.firstIndex(where: {
                  $0.localIdentifier == asset.localIdentifier
              }) else {
            return
        }
        if index >= assets.count - 24 {
            appendNextPage()
        }
    }

    nonisolated func photoLibraryDidChange(_ changeInstance: PHChange) {
        Task { @MainActor in
            reloadTask?.cancel()
            reloadTask = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 180_000_000)
                guard !Task.isCancelled else { return }
                await self?.reloadAssets()
            }
        }
    }

    private func reloadAssets() async {
        let options = PHFetchOptions()
        options.sortDescriptors = [
            NSSortDescriptor(key: "creationDate", ascending: false)
        ]
        let result = PHAsset.fetchAssets(with: .image, options: options)
        fetchResult = result
        nextAssetIndex = 0
        assets = []
        appendNextPage()
        loaded = true
    }

    private func appendNextPage() {
        guard let result = fetchResult else { return }
        let total = result.count
        guard nextAssetIndex < total else { return }
        let upper = min(total, nextAssetIndex + pageSize)
        let indexes = IndexSet(integersIn: nextAssetIndex..<upper)
        var page: [PHAsset] = []
        page.reserveCapacity(indexes.count)
        result.enumerateObjects(at: indexes, options: []) { asset, _, _ in
            page.append(asset)
        }
        nextAssetIndex = upper
        assets.append(contentsOf: page)
    }
}

/// 输入框上方的紧凑照片条。只显示照片本身，不再重复标题或玻璃边框。
struct ChatRecentPhotoStrip: View {
    static let drawerHeight: CGFloat = 87

    @ObservedObject var store: RecentPhotoStore
    var onPick: (UIImage) -> Void
    var onOpenLibrary: () -> Void

    @State private var loadingId = ""
    private let tile: CGFloat = 73

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 7) {
                Button(action: onOpenLibrary) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.primary.opacity(0.065))
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.72))
                    }
                    .frame(width: tile, height: tile)
                    .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("打开相册"))

                if store.isLoading && store.assets.isEmpty {
                    ForEach(0..<7, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.primary.opacity(0.10))
                            .frame(width: tile, height: tile)
                    }
                } else if store.assets.isEmpty {
                    ForEach(0..<5, id: \.self) { _ in
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.primary.opacity(0.075))
                            Image(systemName: "photo")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Color.primary.opacity(0.38))
                        }
                        .frame(width: tile, height: tile)
                    }
                } else {
                    ForEach(store.assets, id: \.localIdentifier) { asset in
                        Button {
                            guard loadingId.isEmpty else { return }
                            loadingId = asset.localIdentifier
                            Task {
                                let image = await store.preview(for: asset)
                                loadingId = ""
                                if let image { onPick(image) }
                            }
                        } label: {
                            ZStack {
                                RecentAssetThumbnail(asset: asset, store: store, side: tile)
                                if loadingId == asset.localIdentifier {
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(Color.black.opacity(0.34))
                                    ProgressView().tint(.white)
                                }
                            }
                            .frame(width: tile, height: tile)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Tr("照片"))
                    }
                }
            }
            .padding(.horizontal, 12)
        }
        .frame(height: Self.drawerHeight)
        .frame(maxWidth: .infinity, alignment: .leading)
        .task {
            await store.loadIfNeeded(force: true, requestAccess: true)
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIApplication.didBecomeActiveNotification
            )
        ) { _ in
            Task {
                await store.loadIfNeeded(
                    force: true,
                    requestAccess: false
                )
            }
        }
    }
}

/// 加号面板里的原生抽出式相册抽屉：短拉显示最近照片，
/// 继续上拉展开为三列相册网格，内容尺寸固定，只裁切显示区域。
struct ChatPhotoDrawer: View {
    @ObservedObject var store: RecentPhotoStore
    let height: CGFloat
    let maximumHeight: CGFloat
    let onPick: (UIImage) -> Void
    let onOpenLibrary: () -> Void

    private var gridReveal: CGFloat {
        let start = ChatRecentPhotoStrip.drawerHeight + 4
        guard maximumHeight > start + 24 else { return 0 }
        let distance = max(48, maximumHeight - start)
        return min(1, max(0, (height - start) / distance))
    }

    var body: some View {
        let reveal = gridReveal
        ZStack(alignment: .top) {
            if reveal < 0.99 {
                ChatRecentPhotoStrip(
                    store: store,
                    onPick: onPick,
                    onOpenLibrary: onOpenLibrary
                )
                .frame(height: ChatRecentPhotoStrip.drawerHeight)
                .opacity(Double(max(0, 1 - reveal)))
                .offset(y: -reveal * 6)
                .allowsHitTesting(reveal < 0.35)
            }

            if reveal > 0.01 {
                ChatPhotoAlbumGrid(
                    store: store,
                    onPick: onPick,
                    onOpenLibrary: onOpenLibrary
                )
                .frame(height: max(120, maximumHeight), alignment: .top)
                .opacity(Double(reveal))
                .offset(y: (1 - reveal) * 10)
                .allowsHitTesting(reveal > 0.65)
            }
        }
        .frame(height: max(0, height), alignment: .top)
        .clipped()
        .accessibilityHidden(height < 1)
    }
}

struct ChatPhotoAlbumGrid: View {
    @ObservedObject var store: RecentPhotoStore
    let onPick: (UIImage) -> Void
    let onOpenLibrary: () -> Void
    var onPickMany: (([UIImage]) -> Void)? = nil
    var topInset: CGFloat = 2
    var bottomInset: CGFloat = 12
    var showsLibraryTile = true

    @State private var loadingId = ""
    @State private var selectionMode = false
    @State private var selectedIDs: [String] = []
    @State private var processingSelection = false
    private let spacing: CGFloat = 1
    private let cornerRadius: CGFloat = 0
    private let horizontalPadding: CGFloat = 1

    var body: some View {
        GeometryReader { proxy in
            let metrics = gridMetrics(width: proxy.size.width)
            VStack(spacing: 0) {
                photoLibraryControls

                ScrollView(.vertical, showsIndicators: false) {
                if store.isLoading && store.assets.isEmpty {
                    LazyVGrid(
                        columns: metrics.columns,
                        spacing: spacing
                    ) {
                        if showsLibraryTile {
                            libraryTile(
                                title: Tr("相册"),
                                symbol: "photo.stack",
                                side: metrics.side
                            )
                        }
                        ForEach(0..<12, id: \.self) { _ in
                            gridPlaceholder(side: metrics.side)
                        }
                    }
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, topInset)
                    .padding(.bottom, bottomInset)
                } else if store.assets.isEmpty {
                    photoEmptyState
                        .frame(
                            maxWidth: .infinity,
                            minHeight: max(
                                142,
                                proxy.size.height - topInset - 12
                            )
                        )
                        .padding(.horizontal, 22)
                        .padding(.top, topInset)
                        .padding(.bottom, bottomInset)
                } else {
                    LazyVGrid(
                        columns: metrics.columns,
                        spacing: spacing
                    ) {
                        if showsLibraryTile {
                            libraryTile(
                                title: Tr("相册"),
                                symbol: "photo.stack",
                                side: metrics.side
                            )
                        }
                        ForEach(store.assets, id: \.localIdentifier) { asset in
                            photoButton(asset, metrics: metrics)
                        }
                    }
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, topInset)
                    .padding(.bottom, bottomInset)
                }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .task {
            await store.loadIfNeeded(force: true, requestAccess: true)
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIApplication.didBecomeActiveNotification
            )
        ) { _ in
            Task {
                await store.loadIfNeeded(
                    force: true,
                    requestAccess: false
                )
            }
        }
    }

    private func photoButton(
        _ asset: PHAsset,
        metrics: (columns: [GridItem], side: CGFloat)
    ) -> some View {
        Button {
            if selectionMode {
                toggleSelection(asset)
                return
            }
            guard loadingId.isEmpty else { return }
            loadingId = asset.localIdentifier
            Task {
                let image = await store.preview(for: asset)
                loadingId = ""
                if let image { onPick(image) }
            }
        } label: {
            ZStack {
                RecentAssetThumbnail(
                    asset: asset,
                    store: store,
                    side: metrics.side
                )
                .frame(
                    width: metrics.side,
                    height: metrics.side
                )
                .clipped()
                if asset.mediaSubtypes.contains(.photoLive) {
                    HStack(spacing: 3) {
                        Image(systemName: "livephoto")
                            .font(.system(
                                size: 10,
                                weight: .semibold
                            ))
                        Text("LIVE")
                            .font(.system(
                                size: 9,
                                weight: .bold
                            ))
                            .tracking(0.15)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .frame(height: 20)
                    .background(
                        Color.black.opacity(0.44),
                        in: RoundedRectangle(
                            cornerRadius: 7,
                            style: .continuous
                        )
                    )
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity,
                        alignment: .bottomLeading
                    )
                    .padding(5)
                    .allowsHitTesting(false)
                }
                if selectionMode {
                    selectionBadge(for: asset)
                        .frame(
                            maxWidth: .infinity,
                            maxHeight: .infinity,
                            alignment: .topTrailing
                        )
                        .padding(5)
                }
                if loadingId == asset.localIdentifier {
                    RoundedRectangle(
                        cornerRadius: cornerRadius,
                        style: .continuous
                    )
                    .fill(Color.black.opacity(0.34))
                    ProgressView().tint(.white)
                }
            }
            .frame(
                width: metrics.side,
                height: metrics.side
            )
            .clipShape(
                RoundedRectangle(
                    cornerRadius: cornerRadius,
                    style: .continuous
                )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.96))
        .accessibilityLabel(Tr("照片"))
        .accessibilityValue(
            accessibilityValue(for: asset)
        )
    }

    private var photoLibraryControls: some View {
        HStack(spacing: 10) {
            if selectionMode {
                Button(Tr("取消")) {
                    selectedIDs.removeAll()
                    selectionMode = false
                }
                .font(systemTextFont(
                    15,
                    .regular,
                    relativeTo: .body
                ))
                .foregroundStyle(C.label)

                Spacer(minLength: 0)

                Text(
                    selectedIDs.isEmpty
                        ? Tr("选择照片")
                        : "\(Tr("已选择")) \(selectedIDs.count) \(Tr("张"))"
                )
                .font(systemTextFont(
                    12.5,
                    .medium,
                    relativeTo: .footnote
                ))
                .foregroundStyle(C.subLabel)
                .monospacedDigit()

                Spacer(minLength: 0)

                Button {
                    commitSelection()
                } label: {
                    Text(Tr("添加"))
                        .font(systemTextFont(
                            14,
                            .semibold,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 13)
                        .frame(height: 30)
                        .background(
                            Color(uiColor: .systemBlue).opacity(
                                selectedIDs.isEmpty ? 0.34 : 1
                            ),
                            in: Capsule()
                        )
                }
                .buttonStyle(XDesignPressStyle(scale: 0.94))
                .disabled(selectedIDs.isEmpty || processingSelection)
            } else {
                Button(action: onOpenLibrary) {
                    HStack(spacing: 4) {
                        Text(Tr("最近项目"))
                        Image(systemName: "chevron.down")
                            .font(.system(
                                size: 10,
                                weight: .bold
                            ))
                    }
                    .font(systemTextFont(
                        15,
                        .semibold,
                        relativeTo: .body
                    ))
                    .foregroundStyle(C.label)
                }
                .buttonStyle(XDesignPressStyle(scale: 0.96))
                .accessibilityLabel(Tr("打开系统相册"))

                Spacer(minLength: 0)

                if processingSelection {
                    ProgressView()
                        .controlSize(.small)
                } else if onPickMany != nil {
                    Button(Tr("选择")) {
                        selectionMode = true
                        SystemHaptics.selection()
                    }
                    .font(systemTextFont(
                        15,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(
                        Color(uiColor: .systemBlue)
                    )
                    .buttonStyle(XDesignPressStyle(scale: 0.95))
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(C.hairline.opacity(0.28))
                .frame(height: 0.5)
        }
        .accessibilityElement(children: .contain)
    }

    private func toggleSelection(_ asset: PHAsset) {
        let id = asset.localIdentifier
        if let index = selectedIDs.firstIndex(of: id) {
            selectedIDs.remove(at: index)
        } else if selectedIDs.count < 9 {
            selectedIDs.append(id)
        } else {
            SystemHaptics.warning()
            return
        }
        SystemHaptics.selection()
    }

    @ViewBuilder
    private func selectionBadge(for asset: PHAsset) -> some View {
        let order = selectedIDs.firstIndex(
            of: asset.localIdentifier
        )
        ZStack {
            Circle()
                .fill(
                    order == nil
                        ? Color.black.opacity(0.18)
                        : Color(uiColor: .systemBlue)
                )
            Circle()
                .strokeBorder(
                    Color.white.opacity(order == nil ? 0.92 : 1),
                    lineWidth: 1.5
                )
            if let order {
                Text("\(order + 1)")
                    .font(.system(
                        size: 11,
                        weight: .bold
                    ))
                    .foregroundStyle(.white)
                    .monospacedDigit()
            }
        }
        .frame(width: 24, height: 24)
        .shadow(
            color: Color.black.opacity(0.22),
            radius: 3,
            y: 1
        )
        .allowsHitTesting(false)
    }

    private func accessibilityValue(for asset: PHAsset) -> String {
        let live = asset.mediaSubtypes.contains(.photoLive)
        if selectionMode,
           let index = selectedIDs.firstIndex(
               of: asset.localIdentifier
           ) {
            let order = "\(Tr("已选择")) \(index + 1)"
            return live ? order + "，" + Tr("实况照片") : order
        }
        return live ? Tr("实况照片") : ""
    }

    private func commitSelection() {
        guard !processingSelection,
              !selectedIDs.isEmpty,
              let onPickMany else { return }
        processingSelection = true
        let ordered = selectedIDs.compactMap { id in
            store.assets.first { $0.localIdentifier == id }
        }
        Task { @MainActor in
            var images: [UIImage] = []
            images.reserveCapacity(ordered.count)
            for asset in ordered {
                if let image = await store.preview(for: asset) {
                    images.append(image)
                }
            }
            processingSelection = false
            if !images.isEmpty {
                selectedIDs.removeAll()
                selectionMode = false
                onPickMany(images)
            }
        }
    }

    private var photoEmptyState: some View {
        let denied = store.accessState == .denied
            || store.accessState == .restricted
        return VStack(spacing: 10) {
            Image(systemName: denied
                  ? "photo.badge.exclamationmark"
                  : "photo.on.rectangle.angled")
                .font(.system(size: 28, weight: .regular))
                .foregroundStyle(.secondary)
            Text(denied ? Tr("照片访问未开启") : Tr("还没有最近照片"))
                .font(systemTextFont(15, .semibold, relativeTo: .body))
                .foregroundStyle(C.label)
            Text(Tr("可以从系统相册中选择照片发送"))
                .font(systemTextFont(12.5, .regular, relativeTo: .footnote))
                .foregroundStyle(.secondary)
            Button(action: onOpenLibrary) {
                Text(Tr("从相册选择"))
                    .font(systemTextFont(
                        14,
                        .semibold,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(Color(uiColor: .systemBlue))
                    .padding(.horizontal, 15)
                    .frame(height: 34)
                    .background(
                        Color(uiColor: .systemBlue).opacity(0.10),
                        in: Capsule()
                    )
            }
            .buttonStyle(XDesignPressStyle(scale: 0.95))
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
    }

    private func gridMetrics(
        width: CGFloat
    ) -> (columns: [GridItem], side: CGFloat) {
        let usable = max(1, width - horizontalPadding * 2)
        let count = min(6, max(4, Int(floor(usable / 96))))
        let side = max(
            1,
            (usable - spacing * CGFloat(count - 1)) / CGFloat(count)
        )
        let columns = Array(
            repeating: GridItem(
                .fixed(side),
                spacing: spacing,
                alignment: .top
            ),
            count: count
        )
        return (columns, side)
    }

    private func libraryTile(
        title: String,
        symbol: String,
        side: CGFloat
    ) -> some View {
        Button(action: onOpenLibrary) {
            ZStack {
                RoundedRectangle(
                    cornerRadius: cornerRadius,
                    style: .continuous
                )
                .fill(Color.primary.opacity(0.065))
                VStack(spacing: 4) {
                    Image(systemName: symbol)
                        .font(.system(size: 20, weight: .medium))
                    Text(title)
                        .font(.system(size: 10.5, weight: .medium))
                }
                .foregroundStyle(Color.primary.opacity(0.72))
            }
            .frame(width: side, height: side)
            .contentShape(
                RoundedRectangle(
                    cornerRadius: cornerRadius,
                    style: .continuous
                )
            )
        }
        .buttonStyle(XDesignPressStyle(scale: 0.97))
        .accessibilityLabel(Tr("打开相册"))
    }

    private func gridPlaceholder(side: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Color.primary.opacity(0.08))
            .frame(width: side, height: side)
            .accessibilityHidden(true)
    }
}

private struct RecentAssetThumbnail: View {
    let asset: PHAsset
    @ObservedObject var store: RecentPhotoStore
    let side: CGFloat

    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [
                            Color.primary.opacity(0.10),
                            Color.primary.opacity(0.045)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "photo.fill")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.34))
                }
            }
        }
        .task(id: asset.localIdentifier) {
            image = await store.thumbnail(for: asset, side: side)
            store.loadMoreIfNeeded(current: asset)
        }
    }
}
