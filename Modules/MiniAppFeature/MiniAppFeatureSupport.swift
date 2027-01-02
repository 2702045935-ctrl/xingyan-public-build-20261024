import Foundation
import SwiftUI
import UIKit
import WebKit

// MARK: - Host boundary

public protocol MiniAppFeatureHost: AnyObject {
    var baseURL: String { get }
    var authToken: String { get }

    func miniApps(kind: String) async -> [MiniApp]
    func miniAppsPage(kind: String,
                      category: String,
                      query: String,
                      page: Int,
                      pageSize: Int) async -> MiniAppCatalogPage
    func assetURL(_ path: String) -> URL?
    func assetData(_ url: URL) async throws -> Data
    func gameScore(_ game: String, _ score: Int) async
    func gameRankJSONWithAvatars(_ game: String) async -> String

    func openMiniApp(_ app: MiniApp)
    func showToast(_ text: String)
    func rankScript(gameID: String) -> String
    func warmRuntime()
    func setLightStatusBar(_ light: Bool)
}

public enum MiniAppFeature {
    public static func attach(_ host: MiniAppFeatureHost) {
        MiniAppFeatureBridge.shared.host = host
    }

    public static func open(_ app: MiniApp) {
        MiniAppFeatureBridge.shared.host?.openMiniApp(app)
    }

    public static func showToast(_ text: String) {
        MiniAppFeatureBridge.shared.host?.showToast(text)
    }

    static func rankScript(gameID: String) -> String {
        MiniAppFeatureBridge.shared.host?.rankScript(gameID: gameID) ?? ""
    }

    public static func setLightStatusBar(_ light: Bool) {
        MiniAppFeatureBridge.shared.host?.setLightStatusBar(light)
    }
}

final class MiniAppFeatureBridge: @unchecked Sendable {
    static let shared = MiniAppFeatureBridge()
    weak var host: MiniAppFeatureHost?

    private init() {}
}

// MARK: - Host transport facade

private enum MiniAppFeatureError: LocalizedError {
    case disconnected

    var errorDescription: String? {
        switch self {
        case .disconnected: return "小程序服务尚未连接"
        }
    }
}

final class API {
    static let shared = API()

    var base: String {
        MiniAppFeatureBridge.shared.host?.baseURL ?? ""
    }

    var token: String {
        MiniAppFeatureBridge.shared.host?.authToken ?? ""
    }

    func miniApps(kind: String = "") async -> [MiniApp] {
        await MiniAppFeatureBridge.shared.host?.miniApps(kind: kind) ?? []
    }

    func miniAppsPage(kind: String,
                      category: String,
                      query: String,
                      page: Int,
                      pageSize: Int) async -> MiniAppCatalogPage {
        await MiniAppFeatureBridge.shared.host?.miniAppsPage(
            kind: kind,
            category: category,
            query: query,
            page: page,
            pageSize: pageSize
        ) ?? MiniAppCatalogPage(page: page, pageSize: pageSize)
    }

    func assetURL(_ path: String) -> URL? {
        MiniAppFeatureBridge.shared.host?.assetURL(path)
    }

    func assetData(_ url: URL) async throws -> Data {
        guard let host = MiniAppFeatureBridge.shared.host else {
            throw MiniAppFeatureError.disconnected
        }
        return try await host.assetData(url)
    }

    func gameScore(_ game: String, _ score: Int) async {
        await MiniAppFeatureBridge.shared.host?.gameScore(game, score)
    }

    func gameRankJSONWithAvatars(_ game: String) async -> String {
        await MiniAppFeatureBridge.shared.host?.gameRankJSONWithAvatars(game)
            ?? ""
    }
}

// MARK: - Local design and localization bridge

enum C {
    static var label: Color { .primary }
    static var subLabel: Color { .secondary }
    static var green: Color { Color(hex: 0x24C77F) }
    static var fieldBg: Color { Color(uiColor: .tertiarySystemFill) }
    static var hairline: Color { Color.primary.opacity(0.12) }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
                    green: CGFloat((hex >> 8) & 0xFF) / 255,
                    blue: CGFloat(hex & 0xFF) / 255,
                    alpha: 1)
        })
    }
}

func pf(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    .system(size: max(9, size), weight: weight)
}

func pfStyled(size: CGFloat,
              weight: Font.Weight = .regular,
              design: Font.Design = .default) -> Font {
    .system(size: max(9, size), weight: weight, design: design)
}

func Tr(_ value: String) -> String {
    let display = value.replacingOccurrences(of: "朋友圈", with: "生活圈")
    let raw = UserDefaults.standard.string(forKey: "chris.lang")
        ?? Locale.preferredLanguages.first?.lowercased()
        ?? "zh"
    if raw.lowercased().hasPrefix("ja") {
        return MiniAppFeatureJapanese.dict[value]
            ?? MiniAppFeatureJapanese.dict[display]
            ?? display
    }
    return display
}

extension View {
    func hidesTabBar(_ hidden: Bool = true) -> some View { self }
}

// MARK: - Shared image cache and views

private enum MiniAppImageCacheKey {
    static func stablePath(_ path: String) -> String {
        var value: UInt64 = 14695981039346656037
        for byte in path.utf8 {
            value ^= UInt64(byte)
            value &*= 1099511628211
        }
        return String(format: "%016llx", value)
    }
}

private final class MiniAppImageStore {
    static let shared = MiniAppImageStore()

    private let memory = NSCache<NSString, UIImage>()
    private let directory: URL

    private init() {
        let base = FileManager.default.urls(
            for: .cachesDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.temporaryDirectory
        directory = base.appendingPathComponent("MiniAppFeatureImages")
        try? FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        memory.countLimit = 160
        memory.totalCostLimit = 64 * 1024 * 1024
        trimDiskCache(limit: 512)
    }

    func get(_ key: String) -> UIImage? {
        memory.object(forKey: key as NSString)
    }

    func put(_ key: String, _ image: UIImage) {
        let pixels = max(
            1,
            Int(image.size.width * image.scale * image.size.height * image.scale)
        )
        memory.setObject(
            image,
            forKey: key as NSString,
            cost: pixels * 4
        )
    }

    func trimMemory() {
        memory.removeAllObjects()
    }

    func getBestAvailable(_ path: String) -> UIImage? {
        let key = MiniAppImageCacheKey.stablePath(path)
        return get(key) ?? diskRead(key).flatMap(UIImage.init(data:))
    }

    func diskRead(_ key: String) -> Data? {
        try? Data(contentsOf: fileURL(key))
    }

    func diskWrite(_ key: String, _ data: Data) {
        try? data.write(to: fileURL(key), options: .atomic)
    }

    private func fileURL(_ key: String) -> URL {
        directory.appendingPathComponent(MiniAppImageCacheKey.stablePath(key))
    }

    private func trimDiskCache(limit: Int) {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.contentModificationDateKey]
        ), files.count > limit else {
            return
        }
        let ordered = files.sorted {
            let left = (try? $0.resourceValues(
                forKeys: [.contentModificationDateKey]
            ).contentModificationDate) ?? .distantPast
            let right = (try? $1.resourceValues(
                forKeys: [.contentModificationDateKey]
            ).contentModificationDate) ?? .distantPast
            return left > right
        }
        ordered.dropFirst(limit).forEach {
            try? FileManager.default.removeItem(at: $0)
        }
    }
}

struct RemoteImage: View {
    let path: String
    var mode: ContentMode = .fill
    var maxSide: CGFloat = 1600
    @State private var image: UIImage?

    init(path: String,
         mode: ContentMode = .fill,
         maxSide: CGFloat = 1600) {
        self.path = path
        self.mode = mode
        self.maxSide = maxSide
        _image = State(initialValue: MiniAppImageStore.shared.getBestAvailable(path))
    }

    var body: some View {
        GeometryReader { geo in
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: mode)
                } else {
                    ZStack {
                        Color.dyn(0xE9E9E9, 0x202226)
                        Image(systemName: "square.grid.2x2")
                            .font(.system(
                                size: max(
                                    10,
                                    min(geo.size.width, geo.size.height) * 0.38
                                )
                            ))
                            .foregroundStyle(.secondary.opacity(0.55))
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .task(id: path) { await load() }
    }

    private func load() async {
        guard image == nil, !path.isEmpty else { return }
        let key = MiniAppImageCacheKey.stablePath(path)
        if let data = await Task.detached(priority: .userInitiated, operation: {
            MiniAppImageStore.shared.diskRead(key)
        }).value,
           let decoded = RemoteImage.downsampled(data, maxSide: maxSide) {
            image = decoded
            MiniAppImageStore.shared.put(key, decoded)
            return
        }
        guard let url = API.shared.assetURL(path),
              let data = try? await API.shared.assetData(url),
              let decoded = await Task.detached(priority: .userInitiated, operation: {
                  RemoteImage.downsampled(data, maxSide: maxSide)
              }).value else { return }
        MiniAppImageStore.shared.diskWrite(key, data)
        MiniAppImageStore.shared.put(key, decoded)
        image = decoded
    }

    static func downsampled(_ data: Data, maxSide: CGFloat) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return UIImage(data: data)
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: max(64, maxSide),
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]
        return CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            options as CFDictionary
        ).map(UIImage.init(cgImage:)) ?? UIImage(data: data)
    }
}

struct WeChatMessageCard<Content: View>: View {
    var width: CGFloat = min(
        294,
        max(228, UIScreen.main.bounds.width * 0.72)
    )
    var padding: CGFloat = 13
    let content: Content

    init(mine: Bool = false,
         showTail: Bool = false,
         width: CGFloat = min(
            294,
            max(228, UIScreen.main.bounds.width * 0.72)
         ),
         padding: CGFloat = 13,
         @ViewBuilder content: () -> Content) {
        self.width = width
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(width: width, alignment: .leading)
            .background(
                Color(uiColor: .secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(C.hairline, lineWidth: 0.5)
            }
    }
}

struct WeChatMessageCardFooter: View {
    let symbol: String
    let title: String
    var trailing = ""

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(C.green)
                .frame(width: 24, height: 24)
                .background(
                    C.green.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                )
            Text(title)
                .font(pfStyled(size: 11.5, weight: .semibold))
                .lineLimit(1)
            Spacer(minLength: 5)
            if !trailing.isEmpty {
                Text(trailing)
                    .font(pfStyled(size: 10, weight: .medium))
                    .foregroundStyle(C.subLabel)
                    .padding(.horizontal, 7)
                    .frame(height: 20)
                    .background(
                        Color.primary.opacity(0.045),
                        in: Capsule(style: .continuous)
                    )
                    .lineLimit(1)
            }
        }
        .foregroundStyle(C.subLabel)
    }
}

// MARK: - On-demand web runtime

enum GameRuntimeAssets {
    static func download(_ files: [String],
                         from remoteDir: URL,
                         to root: URL,
                         force: Bool) async throws {
        let fm = FileManager.default
        var pending: [String] = []
        pending.reserveCapacity(files.count)
        for file in files {
            let destination = root.appendingPathComponent(file)
            if !force,
               let size = try? destination.resourceValues(
                forKeys: [.fileSizeKey]
               ).fileSize,
               size > 0 {
                continue
            }
            pending.append(file)
        }

        let window = 4
        for start in stride(from: 0, to: pending.count, by: window) {
            let end = min(pending.count, start + window)
            let batch = Array(pending[start..<end])
            try await withThrowingTaskGroup(of: Void.self) { group in
                for file in batch {
                    group.addTask {
                        let destination = root.appendingPathComponent(file)
                        try fm.createDirectory(
                            at: destination.deletingLastPathComponent(),
                            withIntermediateDirectories: true
                        )
                        let data = try await API.shared.assetData(
                            remoteDir.appendingPathComponent(file)
                        )
                        try data.write(to: destination, options: .atomic)
                    }
                }
                try await group.waitForAll()
            }
        }
    }
}

@MainActor
enum GameRuntimeConfiguration {
    private static let processPool = WKProcessPool()

    static func make() -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.processPool = processPool
        configuration.websiteDataStore = .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.allowsAirPlayForMediaPlayback = false
        configuration.allowsPictureInPictureMediaPlayback = false
        configuration.suppressesIncrementalRendering = false
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        configuration.preferences.isElementFullscreenEnabled = true
        configuration.defaultWebpagePreferences.preferredContentMode = .mobile
        configuration.userContentController.addUserScript(
            WKUserScript(
                source: GameRuntimeJavaScript.performance,
                injectionTime: .atDocumentStart,
                forMainFrameOnly: true
            )
        )
        return configuration
    }

    static func configure(
        _ webView: WKWebView,
        background: UIColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.043, green: 0.055, blue: 0.090, alpha: 1)
                : UIColor.systemBackground
        }
    ) {
        webView.isOpaque = false
        webView.backgroundColor = background
        webView.underPageBackgroundColor = background
        webView.allowsLinkPreview = false
        webView.allowsBackForwardNavigationGestures = false
        webView.isMultipleTouchEnabled = true

        let scroll = webView.scrollView
        scroll.backgroundColor = .clear
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.bounces = true
        scroll.alwaysBounceVertical = true
        scroll.alwaysBounceHorizontal = false
        scroll.isScrollEnabled = true
        scroll.showsVerticalScrollIndicator = true
        scroll.showsHorizontalScrollIndicator = false
        scroll.scrollsToTop = true
        scroll.delaysContentTouches = false
        scroll.canCancelContentTouches = true
    }
}

enum GameRuntimeJavaScript {
    static let performance = """
    (() => {
      'use strict';
      if (window.__xingyanMiniAppRuntime) return;
      window.__xingyanMiniAppRuntime = true;
      const installStyle = () => {
        if (!document.documentElement ||
            document.getElementById('__xingyan_miniapp_style')) return;
        const style = document.createElement('style');
        style.id = '__xingyan_miniapp_style';
        style.textContent =
          'html{-webkit-text-size-adjust:100%;}' +
          'body{margin:0;-webkit-tap-highlight-color:transparent;}' +
          'img,video,canvas{max-width:100%;}' +
          '*{-webkit-touch-callout:none;}';
        (document.head || document.documentElement).appendChild(style);
      };
      installStyle();
      document.addEventListener('DOMContentLoaded', installStyle, { once: true });
    })();
    """
}

enum GameRuntimeWarmup {
    static func warm() {
        MiniAppFeatureBridge.shared.host?.warmRuntime()
    }
}

struct GameWindowCapsule: View {
    var onMenu: () -> Void
    var onClose: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onMenu) {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 46, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("更多"))

            Rectangle()
                .fill(Color.white.opacity(0.24))
                .frame(width: 0.5, height: 19)

            Button(action: onClose) {
                ZStack {
                    Circle()
                        .stroke(Color.white, lineWidth: 1.7)
                        .frame(width: 20, height: 20)
                    Circle()
                        .fill(Color.white)
                        .frame(width: 8, height: 8)
                }
                .frame(width: 48, height: 34)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("关闭"))
        }
        .background(Capsule(style: .continuous).fill(Color.black.opacity(0.38)))
        .overlay(
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.20), lineWidth: 0.6)
        )
        .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
    }
}

final class WebBox: ObservableObject {
    weak var web: WKWebView?
    @Published var loadError = ""
    @Published var progress = 0.0
    @Published var retryCount = 0

    func markLoaded() {
        progress = 1
        loadError = ""
    }

    func report(_ error: Error) {
        loadError = error.localizedDescription
    }

    func reportProcessTerminated() {
        retryCount += 1
        progress = 0.12
        loadError = ""
    }

    func reload() {
        loadError = ""
        progress = 0.12
        web?.reload()
    }

    func goBack() -> Bool {
        guard let web, web.canGoBack else { return false }
        web.goBack()
        return true
    }

    func lifecycle(show: Bool) {
        let kind = show ? "show" : "hide"
        web?.evaluateJavaScript(
            "window.__xingyanAppLifecycle && window.__xingyanAppLifecycle('\(kind)');"
        )
    }

    func purgeMemory() {
        MiniAppImageStore.shared.trimMemory()
        web?.evaluateJavaScript("""
        try {
          document.querySelectorAll('video,audio').forEach(function (node) {
            if (!node.paused) node.pause();
          });
        } catch (e) {}
        """)
    }

    func shutdown() {
        guard let web else { return }
        web.stopLoading()
        web.evaluateJavaScript("""
        try {
          window.__crTimer && clearInterval(window.__crTimer);
          window.stop();
          document.querySelectorAll('video,audio').forEach(function (node) {
            try { node.pause(); node.removeAttribute('src'); node.load(); } catch (e) {}
          });
        } catch (e) {}
        """, completionHandler: nil)
        web.navigationDelegate = nil
        web.uiDelegate = nil
        web.removeFromSuperview()
        self.web = nil
    }
}

final class RankBridge: NSObject, WKScriptMessageHandler {
    var onScore: ((String, Int) -> Void)?
    var onRank: ((String, @escaping (String) -> Void) -> Void)?
    var onCloud: ((String, @escaping (String) -> Void) -> Void)?
    weak var web: WKWebView?
    var gameID = ""
    private var lastScoreAt = Date.distantPast
    private var lastRankAt = Date.distantPast

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard let body = message.body as? [String: Any] else { return }
        let action = (body["action"] as? String) ?? ""
        let game = gameID
        if action == "score" {
            let value = (body["score"] as? NSNumber)?.intValue ?? 0
            let now = Date()
            guard !game.isEmpty, value > 0,
                  now.timeIntervalSince(lastScoreAt) >= 1.5 else { return }
            lastScoreAt = now
            onScore?(game, value)
        } else if action == "rank" {
            let now = Date()
            guard !game.isEmpty,
                  now.timeIntervalSince(lastRankAt) >= 1 else { return }
            lastRankAt = now
            onRank?(game) { [weak self] json in
                guard !json.isEmpty else { return }
                DispatchQueue.main.async {
                    self?.web?.evaluateJavaScript(
                        "window.chrisRank && window.chrisRank.render(\(json));"
                    )
                }
            }
        } else if action == "cloud" {
            let requestID = (body["id"] as? NSNumber)?.intValue ?? 0
            onCloud?(game) { [weak self] json in
                DispatchQueue.main.async {
                    self?.web?.evaluateJavaScript(
                        "window.__chrisCloudResolve && window.__chrisCloudResolve(\(requestID), \(json.isEmpty ? "{}" : json));"
                    )
                }
            }
        }
    }
}

func chrisRankJs(game: String) -> String {
    MiniAppFeature.rankScript(gameID: game)
}
