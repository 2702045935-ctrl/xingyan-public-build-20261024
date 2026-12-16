import Foundation
import CryptoKit
import WebKit

struct MiniAppPackageFileSpec: Codable, Hashable {
    let path: String
    let size: Int?
    let sha256: String?
    let required: Bool
}

struct MiniAppSubpackageSpec: Codable, Hashable {
    let name: String
    let preload: Bool
    let files: [MiniAppPackageFileSpec]
}

struct MiniAppPackagePlan {
    let version: String
    let runtime: String
    let entry: String
    let files: [MiniAppPackageFileSpec]
    let subpackages: [MiniAppSubpackageSpec]
}

struct MiniAppInstalledPackage: Codable {
    var appID: String
    let buildKey: String
    let version: String
    let runtime: String
    let entry: String
    let remoteDir: String
    let installedAt: Date
    var lastAccess: Date
    let bytes: Int
    let subpackages: [MiniAppSubpackageSpec]
}

struct MiniAppPreparedPackage {
    var info: MiniAppInstalledPackage
    let rootURL: URL
    let remoteDir: URL
    let cacheHit: Bool
    let offlineFallback: Bool

    var entryURL: URL {
        rootURL.appendingPathComponent(info.entry)
    }
}

enum MiniAppPackageError: LocalizedError {
    case invalidURL
    case invalidPath(String)
    case manifestTooLarge
    case fileTooLarge(String)
    case checksumMismatch(String)
    case missingSubpackage(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "小程序入口地址无效"
        case .invalidPath(let path):
            return "小程序包含不安全的文件路径：\(path)"
        case .manifestTooLarge:
            return "小程序包体超过安装上限"
        case .fileTooLarge(let path):
            return "小程序文件过大：\(path)"
        case .checksumMismatch(let path):
            return "小程序文件校验失败：\(path)"
        case .missingSubpackage(let name):
            return "找不到小程序分包：\(name)"
        }
    }
}

actor MiniAppPackageStore {
    static let shared = MiniAppPackageStore()

    private let fm = FileManager.default
    private let baseDirectory: URL
    private let globalBudget: Int64 = 256 * 1024 * 1024
    private let appBudget: Int64 = 96 * 1024 * 1024
    private let maxFileBytes = 32 * 1024 * 1024
    private let maxFiles = 5000
    private var refreshingApps: Set<String> = []

    private init() {
        let caches = FileManager.default.urls(
            for: .cachesDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.temporaryDirectory
        baseDirectory = caches.appendingPathComponent(
            "miniapps",
            isDirectory: true
        )
    }

    static func safeComponent(_ raw: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(
            CharacterSet(charactersIn: "_-")
        )
        let cleaned = String(
            raw.unicodeScalars.map { scalar -> String in
                allowed.contains(scalar) ? String(scalar) : "_"
            }.joined().prefix(48)
        )
        let base = cleaned.isEmpty ? "app" : cleaned
        return base + "-" + stableHash(Data(raw.utf8))
    }

    static func stableHash(_ data: Data) -> String {
        var value: UInt64 = 14695981039346656037
        for byte in data {
            value ^= UInt64(byte)
            value &*= 1099511628211
        }
        return String(format: "%016llx", value)
    }

    func prepare(app: MiniApp,
                 force: Bool = false,
                 progress: @escaping @Sendable (Double) -> Void)
        async throws -> MiniAppPreparedPackage {
        progress(0.03)
        guard let remote = API.shared.assetURL(app.url),
              !remote.isFileURL else {
            throw MiniAppPackageError.invalidURL
        }
        let remoteDir = remote.deletingLastPathComponent()
        let current = currentPackage(appID: app.id)

        // Platforms should never block a warm launch on a manifest round-trip.
        // The validated local build opens immediately; updates install
        // atomically in the background and take effect on the next launch.
        if let current, !force,
           current.info.remoteDir == remoteDir.absoluteString {
            Task {
                await self.refreshInBackground(
                    app: app,
                    current: current,
                    remoteDir: remoteDir
                )
            }
            var touched = current
            touched.info.lastAccess = Date()
            writeMetadata(
                touched.info,
                appDirectory: appDirectory(app.id)
            )
            return MiniAppPreparedPackage(
                info: touched.info,
                rootURL: current.rootURL,
                remoteDir: remoteDir,
                cacheHit: true,
                offlineFallback: false
            )
        }

        let manifestData: Data
        do {
            manifestData = try await API.shared.assetData(
                remoteDir.appendingPathComponent("files.json")
            )
        } catch {
            if let current, !force {
                return MiniAppPreparedPackage(
                    info: current.info,
                    rootURL: current.rootURL,
                    remoteDir: remoteDir,
                    cacheHit: true,
                    offlineFallback: true
                )
            }
            let fallback = fallbackManifest(app: app, remote: remote)
            manifestData = fallback
        }

        progress(0.08)
        let plan = try parsePlan(
            app: app,
            manifestData: manifestData,
            remote: remote
        )
        let buildKey = normalizedSegment(plan.version)
            + "-"
            + String(Self.stableHash(manifestData).prefix(10))
        if let current,
           current.info.buildKey == buildKey,
           !force {
            var touched = current
            touched.info.lastAccess = Date()
            writeMetadata(
                touched.info,
                appDirectory: appDirectory(app.id)
            )
            return MiniAppPreparedPackage(
                info: touched.info,
                rootURL: touched.rootURL,
                remoteDir: remoteDir,
                cacheHit: true,
                offlineFallback: false
            )
        }

        do {
            let prepared = try await downloadVersion(
                app: app,
                plan: plan,
                buildKey: buildKey,
                remoteDir: remoteDir,
                progress: progress
            )
            pruneCache(keeping: prepared.info, baseDirectory: baseDirectory)
            return prepared
        } catch {
            if let current, !force {
                return MiniAppPreparedPackage(
                    info: current.info,
                    rootURL: current.rootURL,
                    remoteDir: remoteDir,
                    cacheHit: true,
                    offlineFallback: true
                )
            }
            throw error
        }
    }

    func prepareSubpackage(_ name: String,
                           package: MiniAppPreparedPackage) async throws -> URL {
        guard let spec = package.info.subpackages.first(where: {
            $0.name == name
        }) else {
            throw MiniAppPackageError.missingSubpackage(name)
        }
        if spec.files.allSatisfy({
            fm.fileExists(
                atPath: safeDestination(
                    root: package.rootURL,
                    relative: $0.path
                ).path
            )
        }) {
            return package.rootURL
        }
        let staging = appDirectory(package.info.appID)
            .appendingPathComponent("staging-sub-\(UUID().uuidString)")
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        var moved = false
        defer {
            if !moved, fm.fileExists(atPath: staging.path) {
                try? fm.removeItem(at: staging)
            }
        }
        try await downloadFiles(
            spec.files,
            remoteDir: package.remoteDir,
            staging: staging,
            progress: nil
        )
        for file in spec.files {
            let source = safeDestination(root: staging, relative: file.path)
            let destination = safeDestination(
                root: package.rootURL,
                relative: file.path
            )
            try fm.createDirectory(
                at: destination.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            if fm.fileExists(atPath: destination.path) {
                try fm.removeItem(at: destination)
            }
            try fm.moveItem(at: source, to: destination)
        }
        moved = true
        return package.rootURL
    }

    func clear(appID: String) {
        try? fm.removeItem(at: appDirectory(appID))
    }

    func cacheBytes(appID: String? = nil) -> Int64 {
        if let appID {
            return directoryBytes(appDirectory(appID))
        }
        return directoryBytes(baseDirectory)
    }

    private func fallbackManifest(app: MiniApp, remote: URL) -> Data {
        let entry = remote.lastPathComponent.lowercased().hasSuffix(".html")
            ? remote.lastPathComponent
            : "index.html"
        let legacy = [
            entry,
            "js/adapter.js",
            "js/engine.js",
            "js/sound.js",
            "js/main.js"
        ]
        let payload: [String: Any] = [
            "version": app.version ?? "1.0.0",
            "runtime": "web",
            "entry": entry,
            "files": Array(Set(legacy)).sorted()
        ]
        return (try? JSONSerialization.data(withJSONObject: payload)) ?? Data()
    }

    private func refreshInBackground(app: MiniApp,
                                     current: MiniAppPreparedPackage,
                                     remoteDir: URL) async {
        guard refreshingApps.insert(app.id).inserted else { return }
        defer { refreshingApps.remove(app.id) }
        guard let manifestData = try? await API.shared.assetData(
            remoteDir.appendingPathComponent("files.json")
        ), let plan = try? parsePlan(
            app: app,
            manifestData: manifestData,
            remote: remoteDir
        ) else {
            return
        }
        let buildKey = normalizedSegment(plan.version)
            + "-"
            + String(Self.stableHash(manifestData).prefix(10))
        guard buildKey != current.info.buildKey else { return }
        if let prepared = try? await downloadVersion(
            app: app,
            plan: plan,
            buildKey: buildKey,
            remoteDir: remoteDir,
            progress: { _ in }
        ) {
            pruneCache(keeping: prepared.info, baseDirectory: baseDirectory)
        }
    }

    private func parsePlan(app: MiniApp,
                           manifestData: Data,
                           remote: URL) throws -> MiniAppPackagePlan {
        guard let obj = try? JSONSerialization.jsonObject(with: manifestData)
                as? [String: Any] else {
            throw MiniAppPackageError.invalidURL
        }
        let rawRuntime = String(describing: obj["runtime"] ?? app.runtime ?? "web")
            .lowercased()
        let runtime = rawRuntime == "native" ? "native" : "web"
        let version = String(describing: obj["version"] ?? app.version ?? "1.0.0")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let fallbackEntry = runtime == "native" ? "app.js" : "index.html"
        let rawEntry = String(describing: obj["entry"] ?? fallbackEntry)
        let entry = try Self.relativePath(rawEntry)
        var files = try parseFiles(
            obj["files"],
            defaultRequired: true
        )
        if !files.contains(where: { $0.path == entry }) {
            files.insert(
                MiniAppPackageFileSpec(
                    path: entry,
                    size: nil,
                    sha256: nil,
                    required: true
                ),
                at: 0
            )
        }
        let subpackages = try parseSubpackages(obj["subpackages"])
        let allFiles = files + subpackages.flatMap(\.files)
        guard allFiles.count <= maxFiles else {
            throw MiniAppPackageError.manifestTooLarge
        }
        let declaredBytes = allFiles.reduce(Int64(0)) {
            $0 + Int64($1.size ?? 0)
        }
        guard declaredBytes <= appBudget else {
            throw MiniAppPackageError.manifestTooLarge
        }
        _ = remote
        return MiniAppPackagePlan(
            version: version.isEmpty ? "1.0.0" : version,
            runtime: runtime,
            entry: entry,
            files: files,
            subpackages: subpackages
        )
    }

    private func parseFiles(_ raw: Any?,
                            defaultRequired: Bool) throws
        -> [MiniAppPackageFileSpec] {
        guard let raw else { return [] }
        if let strings = raw as? [String] {
            return try strings.map {
                MiniAppPackageFileSpec(
                    path: try Self.relativePath($0),
                    size: nil,
                    sha256: nil,
                    required: defaultRequired
                )
            }
        }
        guard let objects = raw as? [[String: Any]] else { return [] }
        return try objects.map { obj in
            let rawPath = String(describing: obj["path"] ?? obj["name"] ?? "")
            let path = try Self.relativePath(rawPath)
            let size = (obj["size"] as? NSNumber)?.intValue
            let checksum = (obj["sha256"] as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let required = (obj["required"] as? Bool) ?? defaultRequired
            return MiniAppPackageFileSpec(
                path: path,
                size: size,
                sha256: checksum?.isEmpty == true ? nil : checksum,
                required: required
            )
        }
    }

    private func parseSubpackages(_ raw: Any?) throws
        -> [MiniAppSubpackageSpec] {
        guard let objects = raw as? [[String: Any]] else { return [] }
        return try objects.compactMap { obj in
            let name = String(describing: obj["name"] ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { return nil }
            let files = try parseFiles(obj["files"], defaultRequired: true)
            return MiniAppSubpackageSpec(
                name: String(name.prefix(64)),
                preload: (obj["preload"] as? Bool) ?? false,
                files: files
            )
        }
    }

    private func downloadVersion(app: MiniApp,
                                 plan: MiniAppPackagePlan,
                                 buildKey: String,
                                 remoteDir: URL,
                                 progress: @escaping @Sendable (Double) -> Void)
        async throws -> MiniAppPreparedPackage {
        let appDir = appDirectory(app.id)
        let versionDir = appDir
            .appendingPathComponent("versions", isDirectory: true)
            .appendingPathComponent(buildKey, isDirectory: true)
        let staging = appDir.appendingPathComponent(
            "staging-\(UUID().uuidString)",
            isDirectory: true
        )
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        var installed = false
        defer {
            if !installed, fm.fileExists(atPath: staging.path) {
                try? fm.removeItem(at: staging)
            }
        }

        var files = plan.files.filter(\.required)
        for subpackage in plan.subpackages where subpackage.preload {
            files.append(contentsOf: subpackage.files)
        }
        var seen = Set<String>()
        files = files.filter { seen.insert($0.path).inserted }
        try await downloadFiles(
            files,
            remoteDir: remoteDir,
            staging: staging,
            progress: progress
        )
        let bytes = Int(directoryBytes(staging))
        guard bytes <= Int(appBudget) else {
            throw MiniAppPackageError.manifestTooLarge
        }
        try fm.createDirectory(
            at: versionDir.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        if fm.fileExists(atPath: versionDir.path) {
            let backup = versionDir.deletingLastPathComponent()
                .appendingPathComponent(
                    "backup-\(UUID().uuidString)",
                    isDirectory: true
                )
            try fm.moveItem(at: versionDir, to: backup)
            do {
                try fm.moveItem(at: staging, to: versionDir)
                try? fm.removeItem(at: backup)
            } catch {
                if !fm.fileExists(atPath: versionDir.path) {
                    try? fm.moveItem(at: backup, to: versionDir)
                }
                throw error
            }
        } else {
            try fm.moveItem(at: staging, to: versionDir)
        }
        installed = true

        let info = MiniAppInstalledPackage(
            appID: app.id,
            buildKey: buildKey,
            version: plan.version,
            runtime: plan.runtime,
            entry: plan.entry,
            remoteDir: remoteDir.absoluteString,
            installedAt: Date(),
            lastAccess: Date(),
            bytes: bytes,
            subpackages: plan.subpackages
        )
        writeMetadata(info, appDirectory: appDir)
        progress(1)
        return MiniAppPreparedPackage(
            info: info,
            rootURL: versionDir,
            remoteDir: remoteDir,
            cacheHit: false,
            offlineFallback: false
        )
    }

    private func downloadFiles(_ files: [MiniAppPackageFileSpec],
                               remoteDir: URL,
                               staging: URL,
                               progress: (@Sendable (Double) -> Void)?)
        async throws {
        guard !files.isEmpty else { return }
        let total = files.count
        let window = 6
        let fm = self.fm
        let maxFileBytes = self.maxFileBytes
        let stagingPath = staging.standardizedFileURL.path
        var completed = 0
        for start in stride(from: 0, to: total, by: window) {
            let end = min(total, start + window)
            let batch = Array(files[start..<end])
            try await withThrowingTaskGroup(of: (String, Int).self) { group in
                for spec in batch {
                    group.addTask {
                        let data = try await API.shared.assetData(
                            remoteDir.appendingPathComponent(spec.path)
                        )
                        guard data.count <= maxFileBytes else {
                            throw MiniAppPackageError.fileTooLarge(spec.path)
                        }
                        if let expected = spec.sha256, !expected.isEmpty {
                            let digest = SHA256.hash(data: data).map {
                                String(format: "%02x", $0)
                            }.joined()
                            guard digest.caseInsensitiveCompare(expected)
                                == .orderedSame else {
                                throw MiniAppPackageError.checksumMismatch(
                                    spec.path
                                )
                            }
                        }
                        let destination = staging.appendingPathComponent(
                            spec.path
                        ).standardizedFileURL
                        guard destination.path.hasPrefix(stagingPath + "/") else {
                            throw MiniAppPackageError.invalidPath(spec.path)
                        }
                        try fm.createDirectory(
                            at: destination.deletingLastPathComponent(),
                            withIntermediateDirectories: true
                        )
                        try data.write(to: destination, options: .atomic)
                        return (spec.path, data.count)
                    }
                }
                for try await result in group {
                    completed += 1
                    progress?(Double(completed) / Double(max(1, total)))
                    _ = result
                }
            }
        }
    }

    private func currentPackage(appID: String) -> MiniAppPreparedPackage? {
        let appDir = appDirectory(appID)
        let metadata = appDir.appendingPathComponent("current.json")
        guard let data = try? Data(contentsOf: metadata),
              let info = try? JSONDecoder().decode(
                MiniAppInstalledPackage.self,
                from: data
              ),
              let remote = URL(string: info.remoteDir) else {
            return nil
        }
        let root = appDir
            .appendingPathComponent("versions", isDirectory: true)
            .appendingPathComponent(info.buildKey, isDirectory: true)
        let entry = root.appendingPathComponent(info.entry)
        guard fm.fileExists(atPath: entry.path) else { return nil }
        return MiniAppPreparedPackage(
            info: info,
            rootURL: root,
            remoteDir: remote,
            cacheHit: true,
            offlineFallback: false
        )
    }

    private func writeMetadata(_ info: MiniAppInstalledPackage,
                               appDirectory: URL) {
        try? fm.createDirectory(
            at: appDirectory,
            withIntermediateDirectories: true
        )
        guard let data = try? JSONEncoder().encode(info) else { return }
        try? data.write(
            to: appDirectory.appendingPathComponent("current.json"),
            options: .atomic
        )
    }

    private func appDirectory(_ appID: String) -> URL {
        baseDirectory
            .appendingPathComponent("apps", isDirectory: true)
            .appendingPathComponent(
                Self.safeComponent(appID),
                isDirectory: true
            )
    }

    private func pruneCache(keeping active: MiniAppInstalledPackage,
                            baseDirectory: URL) {
        let appsRoot = baseDirectory.appendingPathComponent(
            "apps",
            isDirectory: true
        )
        guard let appDirs = try? fm.contentsOfDirectory(
            at: appsRoot,
            includingPropertiesForKeys: nil
        ) else { return }
        var records: [(url: URL, info: MiniAppInstalledPackage, bytes: Int64)] = []
        for appDir in appDirs {
            let metadata = appDir.appendingPathComponent("current.json")
            guard let data = try? Data(contentsOf: metadata),
                  let info = try? JSONDecoder().decode(
                    MiniAppInstalledPackage.self,
                    from: data
                  ) else {
                try? fm.removeItem(at: appDir)
                continue
            }
            let versions = appDir.appendingPathComponent(
                "versions",
                isDirectory: true
            )
            if let dirs = try? fm.contentsOfDirectory(
                at: versions,
                includingPropertiesForKeys: [.contentModificationDateKey]
            ) {
                let ordered = dirs.sorted {
                    let l = (try? $0.resourceValues(
                        forKeys: [.contentModificationDateKey]
                    ).contentModificationDate) ?? .distantPast
                    let r = (try? $1.resourceValues(
                        forKeys: [.contentModificationDateKey]
                    ).contentModificationDate) ?? .distantPast
                    return l > r
                }
                for old in ordered.dropFirst(2) where old.lastPathComponent != info.buildKey {
                    try? fm.removeItem(at: old)
                }
            }
            records.append((appDir, info, directoryBytes(appDir)))
        }
        var total = records.reduce(Int64(0)) { $0 + $1.bytes }
        for record in records.sorted(by: {
            $0.info.lastAccess < $1.info.lastAccess
        }) where total > globalBudget {
            guard record.info.appID != active.appID else { continue }
            try? fm.removeItem(at: record.url)
            total -= record.bytes
        }
    }

    private func directoryBytes(_ directory: URL) -> Int64 {
        guard let enumerator = fm.enumerator(
            at: directory,
            includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey]
        ) else { return 0 }
        var total: Int64 = 0
        for case let url as URL in enumerator {
            let values = try? url.resourceValues(
                forKeys: [.fileSizeKey, .isRegularFileKey]
            )
            if values?.isRegularFile == true {
                total += Int64(values?.fileSize ?? 0)
            }
        }
        return total
    }

    private func safeDestination(root: URL,
                                 relative: String) -> URL {
        root.appendingPathComponent(relative).standardizedFileURL
    }

    private func normalizedSegment(_ raw: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(
            CharacterSet(charactersIn: "._-")
        )
        let value = String(
            raw.unicodeScalars.map { allowed.contains($0) ? String($0) : "_" }
                .joined().prefix(48)
        )
        return value.isEmpty ? "1.0.0" : value
    }

    private static func relativePath(_ raw: String) throws -> String {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\\", with: "/")
        guard !value.isEmpty, !value.hasPrefix("/"),
              !value.contains(":"),
              !value.contains("\0") else {
            throw MiniAppPackageError.invalidPath(raw)
        }
        let parts = value.split(separator: "/", omittingEmptySubsequences: false)
        guard !parts.isEmpty,
              parts.allSatisfy({ !$0.isEmpty && $0 != "." && $0 != ".." })
        else {
            throw MiniAppPackageError.invalidPath(raw)
        }
        return parts.joined(separator: "/")
    }
}

enum MiniAppStorage {
    private static let limitBytes = 10 * 1024 * 1024

    static func load(_ appID: String) -> [String: String] {
        UserDefaults.standard.dictionary(forKey: key(appID)) as? [String: String]
            ?? [:]
    }

    @discardableResult
    static func set(_ appID: String, key itemKey: String, json: String) -> Bool {
        var values = load(appID)
        let proposed = values.merging([itemKey: json]) { _, new in new }
        let bytes = proposed.reduce(0) {
            $0 + $1.key.utf8.count + $1.value.utf8.count
        }
        guard bytes <= limitBytes else { return false }
        values[itemKey] = json
        UserDefaults.standard.set(values, forKey: key(appID))
        return true
    }

    @discardableResult
    static func remove(_ appID: String, key itemKey: String) -> Bool {
        var values = load(appID)
        values.removeValue(forKey: itemKey)
        UserDefaults.standard.set(values, forKey: key(appID))
        return true
    }

    static func clear(_ appID: String) {
        UserDefaults.standard.removeObject(forKey: key(appID))
    }

    static func info(_ appID: String) -> [String: Any] {
        let values = load(appID)
        let size = values.reduce(0) {
            $0 + $1.key.utf8.count + $1.value.utf8.count
        }
        return [
            "keys": Array(values.keys).sorted(),
            "currentSize": Int(ceil(Double(size) / 1024.0)),
            "limitSize": limitBytes / 1024
        ]
    }

    private static func key(_ appID: String) -> String {
        "miniApp.storage." + MiniAppPackageStore.safeComponent(appID)
    }
}

struct MiniAppLaunchRecord: Codable {
    let appID: String
    let version: String
    let runtime: String
    let startedAt: Date
    let firstFrameMS: Int
    let cacheHit: Bool
    let offlineFallback: Bool
    let bytes: Int
    let retries: Int
    let degraded: Bool
}

enum MiniAppRuntimeMetrics {
    private static let key = "mini.runtime.launch-records"

    static func record(_ record: MiniAppLaunchRecord) {
        var rows = recent
        rows.insert(record, at: 0)
        if let data = try? JSONEncoder().encode(Array(rows.prefix(60))) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static var recent: [MiniAppLaunchRecord] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let rows = try? JSONDecoder().decode(
                [MiniAppLaunchRecord].self,
                from: data
              ) else {
            return []
        }
        return rows
    }
}

@MainActor
enum MiniAppRuntimeWarmup {
    private static var holder: WKWebView?

    static func warm() {
        guard holder == nil else { return }
        let config = GameRuntimeConfiguration.make()
        config.websiteDataStore = .nonPersistent()
        let web = WKWebView(frame: .zero, configuration: config)
        GameRuntimeConfiguration.configure(web)
        web.loadHTMLString(
            "<!doctype html><html><body></body></html>",
            baseURL: nil
        )
        holder = web
    }

    static func cool() {
        holder?.stopLoading()
        holder?.configuration.userContentController.removeAllUserScripts()
        holder?.configuration.userContentController
            .removeAllScriptMessageHandlers()
        holder = nil
    }
}
