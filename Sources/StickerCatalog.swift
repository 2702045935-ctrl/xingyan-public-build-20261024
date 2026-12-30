import Foundation
import SwiftUI
import UIKit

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

/// Keeps sticker assets on the media origin even when the public API ingress
/// does not expose `/emoji/`. Bundled covers stay local; every other catalog
/// asset is tried on the media origin first, then through the normal API route.
enum StickerAssetSource {
    static func candidates(for rawPath: String) -> [URL] {
        guard !rawPath.isEmpty else { return [] }
        guard let resolved = API.shared.assetURL(rawPath) else { return [] }
        if resolved.isFileURL { return [resolved] }

        let normalized = rawPath.hasPrefix("/") ? rawPath : "/" + rawPath
        var urls: [URL] = []
        if normalized.hasPrefix("/emoji/"),
           let direct = URL(string: API.mediaUploadBase + normalized),
           direct != resolved {
            urls.append(direct)
        }
        urls.append(resolved)
        return urls
    }

    static func data(
        for url: URL,
        timeout: TimeInterval = 60
    ) async throws -> Data {
        if url.isFileURL {
            return try Data(contentsOf: url)
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = timeout
        let host = url.host ?? ""
        let trusted = API.trustedHost(host)
        if trusted, !API.shared.token.isEmpty {
            request.setValue(
                "Bearer \(API.shared.token)",
                forHTTPHeaderField: "Authorization"
            )
        }
        let result: (Data, URLResponse)
        if trusted {
            result = try await API.shared.session.data(for: request)
        } else {
            result = try await URLSession.shared.data(for: request)
        }
        if let http = result.1 as? HTTPURLResponse,
           !(200...299).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        guard !result.0.isEmpty else {
            throw URLError(.zeroByteResource)
        }
        return result.0
    }
}

private struct StickerCatalogPayload: Decodable {
    var version: Int?
    var categories: [StickerCategory]?
    var packs: [RemoteStickerPack]?

    var isComplete: Bool {
        guard let version, version >= 2,
              let categories, !categories.isEmpty,
              let packs, !packs.isEmpty else {
            return false
        }

        let categoryIds = Set(categories.map(\.id))
        guard categoryIds.count == categories.count,
              Set(packs.map(\.id)).count == packs.count,
              !categoryIds.contains("") else {
            return false
        }

        let validExtensions = Set(["gif", "png", "jpg", "jpeg"])
        return packs.allSatisfy { pack in
            pack.id != "star-orbit-daily"
                && !pack.name.isEmpty
                && categoryIds.contains(pack.category)
                && pack.dir.hasPrefix("/emoji/")
                && pack.icon.hasPrefix("/emoji/")
                && !pack.files.isEmpty
                && pack.files.allSatisfy { file in
                    !file.contains("/")
                        && validExtensions.contains(
                            URL(fileURLWithPath: file).pathExtension.lowercased()
                        )
                }
        }
    }
}

enum StickerCatalogStatus: Equatable {
    case collecting
    case connecting
    case online
    case offline
}

@MainActor
final class StickerCatalog: ObservableObject {
    static let shared = StickerCatalog()
    static let minimumCatalogVersion = 2

    @Published private(set) var categories: [StickerCategory] = []
    @Published private(set) var packs: [RemoteStickerPack] = []
    @Published private(set) var loading = false
    @Published private(set) var catalogVersion = 0
    @Published private(set) var status: StickerCatalogStatus = .collecting
    private var loaded = false
    private var bundledLoaded = false

    private init() {
        loadBundledIfNeeded()
    }

    /// One complete versioned snapshot ships with the app. It already contains
    /// both the new packs and the retained legacy packs, so runtime never
    /// combines two catalogs or lets an older live catalog hide newer entries.
    func loadBundledIfNeeded() {
        guard !bundledLoaded else { return }
        bundledLoaded = true

        if let url = Bundle.main.url(forResource: "packs-v2",
                                     withExtension: "json",
                                     subdirectory: "emoji"),
           let data = try? Data(contentsOf: url),
           let payload = try? JSONDecoder().decode(
               StickerCatalogPayload.self,
               from: data
           ),
           payload.isComplete {
            replace(with: payload)
        }
    }

    func loadIfNeeded() async {
        loadBundledIfNeeded()
        if loaded || loading { return }
        await refresh()
    }

    func refresh() async {
        loadBundledIfNeeded()
        if loading { return }
        loading = true
        status = .connecting
        defer { loading = false }

        guard let url = API.shared.assetURL("emoji/packs-v2.json") else {
            status = .offline
            return
        }
        do {
            let data = try await API.shared.assetData(url)
            guard let payload = try? JSONDecoder().decode(
                StickerCatalogPayload.self,
                from: data
            ),
            payload.isComplete,
            let remoteVersion = payload.version,
            remoteVersion >= max(Self.minimumCatalogVersion,
                                 catalogVersion) else {
                // The resource host is reachable, but this response is not the
                // complete versioned catalog. Keep the bundled snapshot intact.
                status = .online
                return
            }
            replace(with: payload)
            loaded = true
            status = .online
        } catch {
            status = .offline
        }
    }

    private func replace(with payload: StickerCatalogPayload) {
        categories = payload.categories ?? []
        packs = payload.packs ?? []
        catalogVersion = payload.version ?? 0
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
        guard paths.count == pack.files.count, !paths.isEmpty else { return false }
        let missing = paths.filter { path in
            guard let data = StickerDiskCache.shared.data(for: path) else {
                return true
            }
            return data.isEmpty
        }
        var completed = paths.count - missing.count
        onProgress(Double(completed) / Double(paths.count))

        let batchSize = 2
        var failed = false
        for start in stride(from: 0, to: missing.count, by: batchSize) {
            let end = min(missing.count, start + batchSize)
            let batch = Array(missing[start..<end])
            await withTaskGroup(of: Bool.self) { group in
                for path in batch {
                    group.addTask {
                        let candidates = StickerAssetSource.candidates(for: path)
                        for attempt in 0..<2 {
                            for url in candidates {
                                if let data = try? await StickerAssetSource.data(
                                    for: url
                                ) {
                                    StickerDiskCache.shared.store(data, for: path)
                                    return true
                                }
                            }
                            if attempt == 0, !Task.isCancelled {
                                try? await Task.sleep(
                                    nanoseconds: 450_000_000
                                )
                            }
                        }
                        return false
                    }
                }
                for await ok in group {
                    if ok {
                        completed += 1
                    } else {
                        failed = true
                    }
                    let value = Double(completed) / Double(paths.count)
                    progress[pack.id] = value
                    onProgress(value)
                }
            }
        }
        let final = Double(completed) / Double(paths.count)
        progress[pack.id] = final
        onProgress(final)
        return !failed && completed == paths.count
    }
}

struct PanelPack: Identifiable {
    let id: String
    let name: String

    let icon: String

    let stickers: [String]
    let isImage: Bool
}
