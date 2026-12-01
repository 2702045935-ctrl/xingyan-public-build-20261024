import Foundation
import SwiftUI

struct RemoteStickerPack: Decodable, Hashable, Identifiable {
    var id: String
    var name: String
    var category: String

    var dir: String

    var icon: String
    var files: [String]

    var paths: [String] { files.map { dir + "/" + $0 } }
}

struct StickerCategory: Decodable, Hashable, Identifiable {
    var id: String
    var name: String
}

private struct StickerCatalogPayload: Decodable {
    var categories: [StickerCategory]?
    var packs: [RemoteStickerPack]?
}

@MainActor
final class StickerCatalog: ObservableObject {
    static let shared = StickerCatalog()

    @Published private(set) var categories: [StickerCategory] = []
    @Published private(set) var packs: [RemoteStickerPack] = []
    @Published private(set) var loading = false
    private var loaded = false
    private var bundledLoaded = false

    /// The curated packs ship in the app. Load them synchronously before any
    /// network work so the panel and store can never be blank while offline.
    func loadBundledIfNeeded() {
        guard !bundledLoaded else { return }
        bundledLoaded = true

        if let url = Bundle.main.url(forResource: "pack",
                                     withExtension: "json",
                                     subdirectory: "emoji/nova-courier"),
           let data = try? Data(contentsOf: url),
           let payload = try? JSONDecoder().decode(StickerCatalogPayload.self, from: data) {
            merge(payload)
            StickerLib.removeBundledStarPackIfNeeded()
            StickerLib.installNovaPackIfNeeded()
        }

        if let url = Bundle.main.url(forResource: "packs",
                                     withExtension: "json",
                                     subdirectory: "emoji"),
           let data = try? Data(contentsOf: url),
           let payload = try? JSONDecoder().decode(StickerCatalogPayload.self, from: data) {
            merge(payload)
        }
    }

    func loadIfNeeded() async {
        if loaded || loading { return }
        loading = true
        defer { loading = false }

        var remotePayloads: [StickerCatalogPayload] = []

        for path in ["emoji/packs-v2.json", "emoji/packs.json"] {
            guard let url = API.shared.assetURL(path),
                  let data = try? await API.shared.assetData(url),
                  let payload = try? JSONDecoder().decode(
                    StickerCatalogPayload.self,
                    from: data
                  ) else { continue }
            remotePayloads.append(payload)
            break
        }

        // Keep first-party packs in a separate catalog so deploying them can never
        // overwrite the existing live sticker catalog.
        if let url = API.shared.assetURL("emoji/nova-courier/pack.json"),
           let data = try? await API.shared.assetData(url),
           let payload = try? JSONDecoder().decode(StickerCatalogPayload.self, from: data) {
            remotePayloads.append(payload)
        }

        if !remotePayloads.isEmpty {
            /* The server catalog and its files are one versioned unit. Mixing a
               newer bundled catalog with an older deployed asset tree produces
               valid tabs whose thumbnails are all 404. Prefer the complete
               online catalog, and use bundled entries only as an offline
               fallback. */
            categories.removeAll(keepingCapacity: true)
            packs.removeAll(keepingCapacity: true)
            for payload in remotePayloads {
                merge(payload)
            }
            loaded = true
        } else {
            loadBundledIfNeeded()
            loaded = false
        }
    }

    private func merge(_ payload: StickerCatalogPayload) {
        for category in payload.categories ?? [] where !categories.contains(where: { $0.id == category.id }) {
            categories.append(category)
        }
        for pack in payload.packs ?? []
            where pack.id != "star-orbit-daily"
            && !packs.contains(where: { $0.id == pack.id }) {
            packs.append(pack)
        }
    }

    func packs(in category: String) -> [RemoteStickerPack] {
        packs.filter { $0.category == category }
    }

    func search(_ keyword: String) -> [RemoteStickerPack] {
        let k = keyword.trimmingCharacters(in: .whitespaces)
        guard !k.isEmpty else { return packs }
        return packs.filter { $0.name.localizedCaseInsensitiveContains(k) }
    }
}

@MainActor
final class StickerPackDownloader: ObservableObject {
    static let shared = StickerPackDownloader()

    @Published private(set) var progress: [String: Double] = [:]
    @Published private(set) var downloading: Set<String> = []

    private init() {}

    func download(
        pack: RemoteStickerPack,
        onProgress: @escaping (Double) -> Void
    ) async -> Bool {
        guard !downloading.contains(pack.id) else { return false }
        downloading.insert(pack.id)
        progress[pack.id] = 0
        defer {
            downloading.remove(pack.id)
            progress.removeValue(forKey: pack.id)
        }

        let paths = pack.paths
        guard !paths.isEmpty else { return false }
        let missing = paths.filter { StickerDiskCache.shared.data(for: $0) == nil }
        let total = max(1, missing.count)
        var completed = paths.count - missing.count
        onProgress(Double(completed) / Double(paths.count))

        let batchSize = 6
        for start in stride(from: 0, to: missing.count, by: batchSize) {
            let end = min(missing.count, start + batchSize)
            let batch = Array(missing[start..<end])
            await withTaskGroup(of: Bool.self) { group in
                for path in batch {
                    group.addTask {
                        guard let url = API.shared.assetURL(path),
                              let data = try? await API.shared.assetData(url) else {
                            return false
                        }
                        StickerDiskCache.shared.store(data, for: path)
                        return true
                    }
                }
                for await ok in group {
                    if ok { completed += 1 }
                    let value = Double(completed) / Double(paths.count)
                    progress[pack.id] = value
                    onProgress(value)
                }
            }
            if completed < paths.count && end == missing.count {
                return completed == paths.count
            }
        }
        let final = Double(completed) / Double(paths.count)
        progress[pack.id] = final
        onProgress(final)
        return completed == paths.count && total > 0
    }
}

struct PanelPack: Identifiable {
    let id: String
    let name: String

    let icon: String

    let stickers: [String]
    let isImage: Bool
}
