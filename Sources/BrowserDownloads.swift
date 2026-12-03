import SwiftUI
import UIKit
import WebKit

enum BrowserDownloadState: String, Codable {
    case downloading
    case finished
    case failed
    case cancelled

    var isTerminal: Bool { self != .downloading }
}

struct BrowserDownloadItem: Identifiable, Codable {
    let id: UUID
    let sourceURL: String
    var fileName: String
    var receivedBytes: Int64
    var expectedBytes: Int64
    var progress: Double
    var state: BrowserDownloadState
    var filePath: String
    var error: String
    let createdAt: Date

    var fileURL: URL? {
        guard !filePath.isEmpty else { return nil }
        return URL(fileURLWithPath: filePath)
    }
}

final class BrowserDownloadStore: NSObject, ObservableObject,
                                 WKDownloadDelegate {
    static let shared = BrowserDownloadStore()

    @Published private(set) var items: [BrowserDownloadItem] = []

    private let storageKey = "xingyan.browser.downloads.v1"
    private var objectIDs: [ObjectIdentifier: UUID] = [:]
    private var active: [UUID: WKDownload] = [:]

    private override init() {
        super.init()
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(
               [BrowserDownloadItem].self,
               from: data
           ) {
            items = decoded
        }
    }

    func isDownloadable(_ response: WKNavigationResponse) -> Bool {
        if !response.canShowMIMEType { return true }
        guard let http = response.response as? HTTPURLResponse else {
            return false
        }
        let disposition = (http.value(
            forHTTPHeaderField: "Content-Disposition"
        ) ?? "").lowercased()
        if disposition.contains("attachment") { return true }
        let pathExtension = response.response.url?
            .pathExtension.lowercased() ?? ""
        return [
            "zip", "dmg", "pkg", "rar", "7z", "apk", "ipa", "exe",
            "msi", "iso", "torrent", "epub", "mobi"
        ].contains(pathExtension)
    }

    func track(_ download: WKDownload, url: URL?) {
        let objectID = ObjectIdentifier(download)
        guard objectIDs[objectID] == nil else { return }
        let id = UUID()
        objectIDs[objectID] = id
        active[id] = download
        download.delegate = self
        let name = url?.lastPathComponent ?? ""
        let item = BrowserDownloadItem(
            id: id,
            sourceURL: url?.absoluteString ?? "",
            fileName: name.isEmpty ? "下载文件" : name,
            receivedBytes: 0,
            expectedBytes: 0,
            progress: 0,
            state: .downloading,
            filePath: "",
            error: "",
            createdAt: Date()
        )
        items.insert(item, at: 0)
        persist()
    }

    func cancel(_ id: UUID) {
        active[id]?.cancel { _ in }
        active.removeValue(forKey: id)
        update(id) {
            $0.state = .cancelled
            $0.error = "已取消"
        }
    }

    func clearCompleted() {
        items.removeAll { $0.state.isTerminal }
        persist()
    }

    func download(
        _ download: WKDownload,
        decideDestinationUsing response: URLResponse,
        suggestedFilename: String,
        completionHandler: @escaping (URL?) -> Void
    ) {
        let id = objectIDs[ObjectIdentifier(download)]
        let folder = downloadsFolder()
        try? FileManager.default.createDirectory(
            at: folder,
            withIntermediateDirectories: true
        )
        let safeName = sanitized(suggestedFilename.isEmpty
                                 ? "下载文件" : suggestedFilename)
        var destination = folder.appendingPathComponent(safeName)
        if FileManager.default.fileExists(atPath: destination.path) {
            let ext = destination.pathExtension
            let stem = destination.deletingPathExtension().lastPathComponent
            let stamp = Int(Date().timeIntervalSince1970)
            destination = folder.appendingPathComponent(
                ext.isEmpty ? "\(stem)-\(stamp)" : "\(stem)-\(stamp).\(ext)"
            )
        }
        if let id {
            update(id) {
                $0.fileName = destination.lastPathComponent
                $0.filePath = destination.path
            }
        }
        completionHandler(destination)
    }

    func download(
        _ download: WKDownload,
        didReceiveTotalBytes totalBytes: Int64,
        expectedTotalBytes: Int64
    ) {
        guard let id = objectIDs[ObjectIdentifier(download)] else { return }
        update(id) {
            $0.receivedBytes = max(0, totalBytes)
            $0.expectedBytes = max(0, expectedTotalBytes)
            $0.progress = expectedTotalBytes > 0
                ? min(1, Double(totalBytes) / Double(expectedTotalBytes))
                : 0
        }
    }

    func downloadDidFinish(_ download: WKDownload) {
        finish(download, error: nil)
    }

    func download(
        _ download: WKDownload,
        didFailWithError error: Error,
        resumeData: Data?
    ) {
        finish(download, error: error)
    }

    private func finish(_ download: WKDownload, error: Error?) {
        let objectID = ObjectIdentifier(download)
        guard let id = objectIDs.removeValue(forKey: objectID) else {
            return
        }
        active.removeValue(forKey: id)
        if let error {
            update(id) {
                $0.state = .failed
                $0.error = error.localizedDescription
            }
        } else {
            update(id) {
                $0.state = .finished
                $0.progress = 1
                if $0.expectedBytes > 0 {
                    $0.receivedBytes = $0.expectedBytes
                }
            }
        }
    }

    private func update(_ id: UUID,
                        change: (inout BrowserDownloadItem) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else {
            return
        }
        change(&items[index])
        persist()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    private func downloadsFolder() -> URL {
        let base = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent(
            "BrowserDownloads",
            isDirectory: true
        )
    }

    private func sanitized(_ name: String) -> String {
        let invalid = CharacterSet(
            charactersIn: "/\\:?%*|\"<>"
        )
        let value = name.components(separatedBy: invalid)
            .joined(separator: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return String(value.prefix(180)).isEmpty
            ? "下载文件" : String(value.prefix(180))
    }
}

struct BrowserDownloadsSheet: View {
    @ObservedObject var store: BrowserDownloadStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if store.items.isEmpty {
                    VStack(spacing: 11) {
                        Image(systemName: "arrow.down.circle")
                            .font(.system(size: 34, weight: .light))
                            .foregroundStyle(BrowserVisual.tertiaryInk)
                        Text(Tr("还没有下载"))
                            .font(pf(16, .semibold))
                            .foregroundStyle(BrowserVisual.ink)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(store.items) { item in
                            row(item)
                                .listRowBackground(Color.clear)
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .background { BrowserCanvas() }
            .navigationTitle(Tr("下载"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(Tr("清理记录")) { store.clearCompleted() }
                        .disabled(!store.items.contains {
                            $0.state.isTerminal
                        })
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(Tr("完成")) { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func row(_ item: BrowserDownloadItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: icon(item))
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(BrowserVisual.accent)
                    .frame(width: 36, height: 36)
                    .background(BrowserVisual.accentSoft, in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.fileName)
                        .font(pf(15, .medium))
                        .foregroundStyle(BrowserVisual.ink)
                        .lineLimit(2)
                    Text(detail(item))
                        .font(pf(12))
                        .foregroundStyle(BrowserVisual.secondaryInk)
                }
                Spacer(minLength: 6)
                if item.state == .downloading {
                    Button(Tr("取消")) { store.cancel(item.id) }
                        .font(pf(12, .medium))
                        .foregroundStyle(BrowserVisual.secondaryInk)
                        .buttonStyle(.plain)
                } else if let url = item.fileURL {
                    ShareLink(item: url) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(BrowserVisual.accent)
                            .frame(width: 34, height: 34)
                    }
                }
            }
            if item.state == .downloading {
                ProgressView(value: item.progress)
                    .tint(BrowserVisual.accent)
            }
        }
        .padding(.vertical, 5)
    }

    private func icon(_ item: BrowserDownloadItem) -> String {
        switch item.state {
        case .finished: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.circle.fill"
        case .cancelled: return "xmark.circle"
        case .downloading: return "arrow.down.circle.fill"
        }
    }

    private func detail(_ item: BrowserDownloadItem) -> String {
        switch item.state {
        case .downloading:
            return byteText(item.receivedBytes)
                + " / " + byteText(item.expectedBytes)
        case .finished:
            return Tr("下载完成") + " · " + byteText(item.receivedBytes)
        case .failed:
            return item.error.isEmpty ? Tr("下载失败") : item.error
        case .cancelled:
            return Tr("已取消")
        }
    }

    private func byteText(_ value: Int64) -> String {
        guard value > 0 else { return "—" }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: value)
    }
}
