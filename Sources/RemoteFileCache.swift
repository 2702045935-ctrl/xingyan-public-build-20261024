import CryptoKit
import Foundation

struct CachedRemoteFile: Sendable {
    let name: String
    let local: URL
}

/// 文件预览的磁盘缓存。同一文件并发打开或预取时只下载一次。
actor RemoteFileCache {
    static let shared = RemoteFileCache()

    private var tasks: [String: Task<CachedRemoteFile, Error>] = [:]

    nonisolated static func localFile(path: String, preferredName: String) -> CachedRemoteFile? {
        let cleanPath = path.split(separator: "?", maxSplits: 1).first.map(String.init) ?? path
        if let local = LocalStore.localURL(cleanPath),
           FileManager.default.fileExists(atPath: local.path),
           let values = try? local.resourceValues(forKeys: [.fileSizeKey]),
           (values.fileSize ?? 0) > 0 {
            let localName = preferredName.isEmpty ? local.lastPathComponent : preferredName
            return CachedRemoteFile(name: safeName(localName), local: local)
        }
        return cachedPreviewFile(path: cleanPath, preferredName: preferredName)
    }

    func rememberLocal(path: String,
                       preferredName: String,
                       from source: URL) throws -> CachedRemoteFile {
        let cleanPath = path.split(separator: "?", maxSplits: 1).first.map(String.init) ?? path
        let key = "local-" + Self.key(cleanPath)
        let directory = try Self.cacheDirectoryURL()
        let name = Self.safeName(preferredName)
        let destination = directory.appendingPathComponent(key + "-" + name)
        if let existing = Self.cachedFile(key: key, in: directory) {
            return existing
        }
        try FileManager.default.createDirectory(at: directory,
                                                withIntermediateDirectories: true)
        let temporary = directory.appendingPathComponent(
            ".local-" + key + "-" + UUID().uuidString)
        do {
            try FileManager.default.copyItem(at: source, to: temporary)
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.moveItem(at: temporary, to: destination)
            try? (destination as NSURL).setResourceValue(
                URLFileProtection.complete,
                forKey: .fileProtectionKey
            )
            return CachedRemoteFile(name: name, local: destination)
        } catch {
            try? FileManager.default.removeItem(at: temporary)
            throw error
        }
    }

    func file(path: String, preferredName: String) async throws -> CachedRemoteFile {
        /* 发送方刚上传时 LocalStore 已经保存了原文件。文件名是随机且不可变的，
           直接打开本地副本，避免上传完成后又绕服务器整包下载一次。 */
        if let local = Self.localFile(path: path, preferredName: preferredName) { return local }
        guard let remote = API.shared.assetURL(path) else {
            throw APIError.message("这个文件找不到了")
        }
        let key = Self.key(remote.absoluteString)
        let directory = try cacheDirectory()
        if let existing = cachedFile(key: key, in: directory) {
            return existing
        }
        if let task = tasks[key] {
            return try await task.value
        }

        let name = Self.safeName(preferredName)
        let task = Task { () throws -> CachedRemoteFile in
            let destination = directory.appendingPathComponent(key + "-" + name)
            let temporary = directory.appendingPathComponent(
                ".download-" + key + "-" + UUID().uuidString)
            do {
                do {
                    try await API.shared.downloadAssetToDisk(remote, destination: temporary)
                } catch {
                    /*
                     消息可能还带着旧媒体域名或旧入口。域名本身失联时，
                     同一路径、同一签名从当前主服务器再取一次，避免用户
                     明明能登录聊天，却被判成“网络失败”。
                     */
                    guard let fallback = API.shared.primaryAssetURL(remote),
                          fallback != remote else { throw error }
                    try await API.shared.downloadAssetToDisk(fallback,
                                                             destination: temporary)
                }
                let values = try temporary.resourceValues(forKeys: [.fileSizeKey])
                let size = values.fileSize ?? 0
                guard size > 0 else { throw APIError.message("文件是空的") }
                if FileManager.default.fileExists(atPath: destination.path) {
                    try FileManager.default.removeItem(at: destination)
                }
                try FileManager.default.moveItem(at: temporary, to: destination)
                try? (destination as NSURL).setResourceValue(
                    URLFileProtection.complete,
                    forKey: .fileProtectionKey
                )
                return CachedRemoteFile(name: name, local: destination)
            } catch {
                try? FileManager.default.removeItem(at: temporary)
                throw error
            }
        }
        tasks[key] = task
        do {
            let result = try await task.value
            tasks[key] = nil
            return result
        } catch {
            tasks[key] = nil
            throw error
        }
    }

    func downloadForPreview(
        path: String,
        preferredName: String,
        onProgress: @escaping (Double, Int64, Int64) -> Void
    ) async throws -> CachedRemoteFile {
        let name = Self.safeName(preferredName)
        if let local = Self.localFile(path: path, preferredName: name) {
            let size = (try? local.local.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            onProgress(1, Int64(size), Int64(size))
            return local
        }
        guard let remote = API.shared.assetURL(path) else {
            throw APIError.message("这个文件找不到了")
        }
        let key = Self.key(remote.absoluteString)
        let directory = try cacheDirectory()
        if let existing = cachedFile(key: key, in: directory) {
            let size = (try? existing.local.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            onProgress(1, Int64(size), Int64(size))
            return existing
        }
        if tasks[key] != nil {
            let existing = try await file(path: path, preferredName: name)
            let size = (try? existing.local.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            onProgress(1, Int64(size), Int64(size))
            return existing
        }

        let destination = directory.appendingPathComponent(key + "-" + name)
        let temporary = directory.appendingPathComponent(
            ".download-" + key + "-" + UUID().uuidString
        )
        do {
            let operation = RemoteFileDownloadOperation(
                destination: temporary,
                onProgress: onProgress
            )
            do {
                try await withTaskCancellationHandler {
                    try await Self.runDownload(
                        remote,
                        operation: operation
                    )
                } onCancel: {
                    operation.cancel()
                }
            } catch {
                guard let fallback = API.shared.primaryAssetURL(remote),
                      fallback != remote else {
                    throw error
                }
                if Task.isCancelled { throw CancellationError() }
                try? FileManager.default.removeItem(at: temporary)
                let retry = RemoteFileDownloadOperation(
                    destination: temporary,
                    onProgress: onProgress
                )
                try await withTaskCancellationHandler {
                    try await Self.runDownload(
                        fallback,
                        operation: retry
                    )
                } onCancel: {
                    retry.cancel()
                }
            }

            let values = try temporary.resourceValues(forKeys: [.fileSizeKey])
            let size = values.fileSize ?? 0
            guard size > 0 else { throw APIError.message("文件是空的") }
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.moveItem(at: temporary, to: destination)
            try? (destination as NSURL).setResourceValue(
                URLFileProtection.complete,
                forKey: .fileProtectionKey
            )
            onProgress(1, Int64(size), Int64(size))
            return CachedRemoteFile(name: name, local: destination)
        } catch {
            try? FileManager.default.removeItem(at: temporary)
            throw error
        }
    }

    private nonisolated static func runDownload(
        _ url: URL,
        operation: RemoteFileDownloadOperation
    ) async throws {
        var request = URLRequest(url: url)
        request.timeoutInterval = 120
        if API.trustedHost(url.host ?? ""), !API.shared.token.isEmpty {
            request.setValue(
                "Bearer \(API.shared.token)",
                forHTTPHeaderField: "Authorization"
            )
        }
        _ = try await operation.start(request)
    }

    func prefetch(path: String, preferredName: String, bytes: Int) {
        guard bytes > 0, bytes <= 30 * 1024 * 1024 else { return }
        guard let remote = API.shared.assetURL(path) else { return }
        let key = Self.key(remote.absoluteString)
        guard let directory = try? cacheDirectory(),
              cachedFile(key: key, in: directory) == nil,
              tasks[key] == nil else { return }
        Task { _ = try? await self.file(path: path, preferredName: preferredName) }
    }

    private func cacheDirectory() throws -> URL {
        try Self.cacheDirectoryURL()
    }

    private static func cacheDirectoryURL() throws -> URL {
        let root = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let directory = root.appendingPathComponent("RemoteFilePreview", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func cachedFile(key: String, in directory: URL) -> CachedRemoteFile? {
        Self.cachedFile(key: key, in: directory)
    }

    private nonisolated static func cachedPreviewFile(path: String,
                                                      preferredName: String) -> CachedRemoteFile? {
        guard let directory = try? cacheDirectoryURL() else { return nil }
        let cacheKey = "local-" + key(path)
        let name = safeName(preferredName)
        let exact = directory.appendingPathComponent(cacheKey + "-" + name)
        if let values = try? exact.resourceValues(forKeys: [.fileSizeKey]),
           (values.fileSize ?? 0) > 0 {
            return CachedRemoteFile(name: name, local: exact)
        }
        return cachedFile(key: cacheKey, in: directory)
    }

    private nonisolated static func cachedFile(key: String,
                                               in directory: URL) -> CachedRemoteFile? {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        )) ?? []
        guard let url = files.first(where: { $0.lastPathComponent.hasPrefix(key + "-") }),
              let values = try? url.resourceValues(forKeys: [.fileSizeKey]),
              (values.fileSize ?? 0) > 0 else { return nil }
        let prefix = key + "-"
        return CachedRemoteFile(name: String(url.lastPathComponent.dropFirst(prefix.count)),
                                local: url)
    }

    private static func key(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private static func safeName(_ value: String) -> String {
        let cleaned = value
            .replacingOccurrences(of: ":", with: "_")
            .replacingOccurrences(of: "\\", with: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let fallback = cleaned.isEmpty ? "文件" : cleaned
        if fallback.count <= 120 { return fallback }
        let ext = (fallback as NSString).pathExtension
        let base = String(fallback.prefix(100))
        return ext.isEmpty ? base : base + "." + ext
    }
}

extension API {
    func primaryAssetURL(_ url: URL) -> URL? {
        guard url.path.hasPrefix("/uploads/") || url.path.hasPrefix("/hls/"),
              let baseURL = URL(string: base),
              var primary = URLComponents(url: baseURL, resolvingAgainstBaseURL: false),
              let original = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else { return nil }
        primary.percentEncodedPath = original.percentEncodedPath
        primary.percentEncodedQuery = original.percentEncodedQuery
        primary.fragment = nil
        let result = primary.url
        return result == url ? nil : result
    }

    /// 复用 App 现有证书固定会话，但把文件直接落盘，避免整文件进入内存。
    func downloadAssetToDisk(_ url: URL, destination: URL) async throws {
        var req = URLRequest(url: url)
        req.timeoutInterval = 120
        let useShared = !API.trustedHost(url.host ?? "")
        if !useShared, !token.isEmpty {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let downloaded: URL
        let response: URLResponse
        if useShared {
            (downloaded, response) = try await URLSession.shared.download(for: req)
        } else {
            (downloaded, response) = try await session.download(for: req)
        }
        if let http = response as? HTTPURLResponse,
           !(200..<300).contains(http.statusCode) {
            throw APIError.message("文件下载失败（HTTP \(http.statusCode)）")
        }

        let fm = FileManager.default
        try fm.createDirectory(at: destination.deletingLastPathComponent(),
                               withIntermediateDirectories: true)
        if fm.fileExists(atPath: destination.path) {
            try fm.removeItem(at: destination)
        }
        try fm.moveItem(at: downloaded, to: destination)
    }
}

/// 可取消的落盘下载器。进度来自 URLSession 原生下载任务，
/// 文件只写入缓存目录，不把整包内容读进内存。
private final class RemoteFileDownloadOperation:
    NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let destination: URL
    private let onProgress: (Double, Int64, Int64) -> Void
    private let lock = NSLock()
    private var continuation: CheckedContinuation<URL, Error>?
    private var session: URLSession?
    private var task: URLSessionDownloadTask?
    private var cancelled = false
    private var finished = false
    private var moveError: Error?
    private var lastReported: Double = -1

    init(
        destination: URL,
        onProgress: @escaping (Double, Int64, Int64) -> Void
    ) {
        self.destination = destination
        self.onProgress = onProgress
    }

    func start(_ request: URLRequest) async throws -> URL {
        try Task.checkCancellation()
        return try await withCheckedThrowingContinuation { continuation in
            lock.lock()
            if cancelled || finished {
                lock.unlock()
                continuation.resume(throwing: CancellationError())
                return
            }
            self.continuation = continuation
            lock.unlock()

            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = 120
            config.timeoutIntervalForResource = 1800
            config.requestCachePolicy = .reloadIgnoringLocalCacheData
            config.waitsForConnectivity = true
            config.httpShouldSetCookies = false
            config.httpCookieAcceptPolicy = .never
            config.allowsExpensiveNetworkAccess = true
            config.allowsConstrainedNetworkAccess = true
            config.networkServiceType = .responsiveData
            let session = URLSession(
                configuration: config,
                delegate: self,
                delegateQueue: nil
            )
            let task = session.downloadTask(with: request)

            lock.lock()
            if cancelled || finished {
                let pending = self.continuation
                self.continuation = nil
                self.finished = true
                lock.unlock()
                task.cancel()
                session.invalidateAndCancel()
                pending?.resume(throwing: CancellationError())
                return
            }
            self.session = session
            self.task = task
            lock.unlock()
            task.resume()
        }
    }

    func cancel() {
        lock.lock()
        if finished {
            lock.unlock()
            return
        }
        cancelled = true
        let activeTask = task
        let pending = activeTask == nil ? continuation : nil
        if pending != nil {
            continuation = nil
            finished = true
        }
        lock.unlock()
        if let activeTask {
            activeTask.cancel()
        } else {
            pending?.resume(throwing: CancellationError())
        }
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        let expected = max(0, totalBytesExpectedToWrite)
        let fraction = expected > 0
            ? min(0.995, Double(totalBytesWritten) / Double(expected))
            : 0
        lock.lock()
        let shouldReport = fraction >= 1
            || lastReported < 0
            || fraction - lastReported >= 0.008
        if shouldReport { lastReported = fraction }
        lock.unlock()
        if shouldReport {
            onProgress(fraction, totalBytesWritten, expected)
        }
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didFinishDownloadingTo location: URL
    ) {
        if let http = downloadTask.response as? HTTPURLResponse,
           !(200..<300).contains(http.statusCode) {
            lock.lock()
            moveError = APIError.message(
                "文件下载失败（HTTP \(http.statusCode)）"
            )
            lock.unlock()
            return
        }
        let fm = FileManager.default
        do {
            try fm.createDirectory(
                at: destination.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            if fm.fileExists(atPath: destination.path) {
                try fm.removeItem(at: destination)
            }
            try fm.moveItem(at: location, to: destination)
        } catch {
            lock.lock()
            moveError = error
            lock.unlock()
        }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        lock.lock()
        if finished {
            lock.unlock()
            return
        }
        finished = true
        let pending = continuation
        continuation = nil
        let moveFailure = moveError
        self.task = nil
        self.session = nil
        lock.unlock()

        session.finishTasksAndInvalidate()
        if let error {
            try? FileManager.default.removeItem(at: destination)
            pending?.resume(throwing: error)
        } else if let moveFailure {
            try? FileManager.default.removeItem(at: destination)
            pending?.resume(throwing: moveFailure)
        } else {
            pending?.resume(returning: destination)
        }
    }

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (
            URLSession.AuthChallengeDisposition,
            URLCredential?
        ) -> Void
    ) {
        let host = challenge.protectionSpace.host
        if challenge.protectionSpace.authenticationMethod
            == NSURLAuthenticationMethodServerTrust,
           API.trustedHost(host),
           let trust = challenge.protectionSpace.serverTrust {
            if ServerTrustPolicy.canAccept(trust, host: host) {
                completionHandler(
                    .useCredential,
                    URLCredential(trust: trust)
                )
            } else {
                completionHandler(.cancelAuthenticationChallenge, nil)
            }
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}
