import AVFoundation
import CryptoKit
import Foundation
import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Public host boundary

public struct VideoContact: Identifiable, Hashable {
    public var id: String
    public var name: String
    public var username: String?
    public var remark: String?
    public var avatarPath: String
    public var online: Bool

    public init(id: String,
                name: String,
                username: String? = nil,
                remark: String? = nil,
                avatarPath: String = "",
                online: Bool = false) {
        self.id = id
        self.name = name
        self.username = username
        self.remark = remark
        self.avatarPath = avatarPath
        self.online = online
    }
}

public protocol VideoFeatureHost: AnyObject {
    var authToken: String { get }
    var baseURL: String { get }
    var buildNumber: String { get }
    var appearance: String { get }
    var contacts: [VideoContact] { get }

    func feed(tab: String) async throws
        -> (items: [FeedItem], style: FeedStyle, flags: FeedFlags)
    func feedItems() async throws -> [FeedItem]
    func myFeedItems() async throws -> [FeedItem]
    func feedLike(_ id: String) async throws -> (liked: Bool, likes: Int)
    func feedFavorite(_ id: String) async throws
        -> (favorited: Bool, favorites: Int)
    func feedFollow(userId: String, follow: Bool) async -> Bool
    func feedComment(_ id: String, text: String) async throws -> Int
    func feedComments(_ id: String) async throws -> [FeedCommentItem]
    func feedSeries(_ id: String) async throws
        -> (name: String, items: [FeedItem])
    func feedDelete(_ id: String) async
    func feedPublish(video: String,
                     desc: String,
                     music: String,
                     cover: String,
                     visibility: String,
                     clientProcessed: Bool) async throws -> String
    func feedTrim(_ url: String,
                  top: Double,
                  bottom: Double,
                  left: Double,
                  right: Double) async throws -> String
    func feedEvents(_ events: [VideoKernelFeedbackEvent]) async -> Bool

    func uploadBinaryFile(_ file: URL,
                          mime: String,
                          skipTranscode: Bool,
                          onProgress: @escaping (Double) -> Void) async throws -> String
    func uploadCover(image: UIImage) async throws -> String
    func firstFrame(_ url: URL) async -> UIImage?

    func assetURL(_ path: String) -> URL?
    func assetData(_ url: URL) async throws -> Data
    func download(_ request: URLRequest) async throws -> (URL, URLResponse)

    func directChat(userId: String) async throws -> String
    func send(chatId: String, kind: String, content: String) async throws
    func openAuthor(userId: String, fallbackName: String) async
    func showToast(_ text: String)
    func makeNewsView() -> AnyView

    @MainActor func videoMusicIsActive() -> Bool
    @MainActor func videoCallIsBusy() -> Bool
    @MainActor func setVideoLandscape(_ enabled: Bool)
    @MainActor func restoreMusicAudioSession()
    @MainActor func deactivateVideoAudioSession()
}

public enum VideoFeature {
    public static func attach(_ host: VideoFeatureHost) {
        VideoFeatureBridge.shared.host = host
        VideoAppState.shared.refreshContext()
    }

    public static func refreshContext() {
        VideoAppState.shared.refreshContext()
    }
}

final class VideoFeatureBridge: @unchecked Sendable {
    static let shared = VideoFeatureBridge()
    weak var host: VideoFeatureHost?
    private init() {}
}

final class VideoAppState: ObservableObject {
    static let shared = VideoAppState()

    @Published private(set) var appearance = "system"
    @Published private(set) var contacts: [VideoContact] = []

    private init() {}

    func refreshContext() {
        appearance = VideoFeatureBridge.shared.host?.appearance ?? "system"
        contacts = VideoFeatureBridge.shared.host?.contacts ?? []
    }

    func show(_ text: String) {
        VideoFeatureBridge.shared.host?.showToast(text)
    }
}

// MARK: - Data contracts

public struct FeedStyle: Decodable, Hashable {
    public var avatar: Double?
    public var nameSize: Double?
    public var descSize: Double?
    public var musicSize: Double?
    public var railIcon: Double?
    public var railGap: Double?
    public var padBottom: Double?

    public init(avatar: Double? = nil,
                nameSize: Double? = nil,
                descSize: Double? = nil,
                musicSize: Double? = nil,
                railIcon: Double? = nil,
                railGap: Double? = nil,
                padBottom: Double? = nil) {
        self.avatar = avatar
        self.nameSize = nameSize
        self.descSize = descSize
        self.musicSize = musicSize
        self.railIcon = railIcon
        self.railGap = railGap
        self.padBottom = padBottom
    }
}

public struct FeedFlags: Decodable, Hashable {
    public var allowPublish: Bool?
    public var allowTrim: Bool?
    public var showRail: Bool?
    public var autoPlay: Bool?

    public init(allowPublish: Bool? = nil,
                allowTrim: Bool? = nil,
                showRail: Bool? = nil,
                autoPlay: Bool? = nil) {
        self.allowPublish = allowPublish
        self.allowTrim = allowTrim
        self.showRail = showRail
        self.autoPlay = autoPlay
    }
}

public struct FeedCommentItem: Decodable, Hashable, Identifiable {
    public var id: String
    public var name: String?
    public var avatar: String?
    public var text: String?
    public var at: String?

    public init(id: String,
                name: String? = nil,
                avatar: String? = nil,
                text: String? = nil,
                at: String? = nil) {
        self.id = id
        self.name = name
        self.avatar = avatar
        self.text = text
        self.at = at
    }
}

public struct VideoChat {
    public var id: String
}

// MARK: - Host transport facade

final class API {
    static let shared = API()

    struct VideoSession {
        func download(for request: URLRequest) async throws -> (URL, URLResponse) {
            guard let host = VideoFeatureBridge.shared.host else {
                throw APIError.message("视频服务尚未连接")
            }
            return try await host.download(request)
        }
    }

    var session: VideoSession { VideoSession() }
    var token: String { VideoFeatureBridge.shared.host?.authToken ?? "" }
    var base: String { VideoFeatureBridge.shared.host?.baseURL ?? "" }

    func feed(tab: String = "recommend") async throws
        -> (items: [FeedItem], style: FeedStyle, flags: FeedFlags) {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        return try await host.feed(tab: tab)
    }

    func feedItems() async throws -> [FeedItem] {
        try await VideoFeatureBridge.shared.host?.feedItems() ?? []
    }

    func myFeedItems() async throws -> [FeedItem] {
        try await VideoFeatureBridge.shared.host?.myFeedItems() ?? []
    }

    func feedLike(_ id: String) async throws -> (liked: Bool, likes: Int) {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        return try await host.feedLike(id)
    }

    func feedFavorite(_ id: String) async throws
        -> (favorited: Bool, favorites: Int) {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        return try await host.feedFavorite(id)
    }

    func feedFollow(userId: String, follow: Bool) async -> Bool {
        await VideoFeatureBridge.shared.host?.feedFollow(
            userId: userId,
            follow: follow
        ) ?? false
    }

    func feedComment(_ id: String, text: String) async throws -> Int {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        return try await host.feedComment(id, text: text)
    }

    func feedComments(_ id: String) async throws -> [FeedCommentItem] {
        try await VideoFeatureBridge.shared.host?.feedComments(id) ?? []
    }

    func feedSeries(_ id: String) async throws
        -> (name: String, items: [FeedItem]) {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        return try await host.feedSeries(id)
    }

    func feedDelete(_ id: String) async {
        await VideoFeatureBridge.shared.host?.feedDelete(id)
    }

    func feedPublish(video: String,
                     desc: String,
                     music: String,
                     cover: String = "",
                     visibility: String = "public",
                     clientProcessed: Bool = true) async throws -> String {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        return try await host.feedPublish(
            video: video,
            desc: desc,
            music: music,
            cover: cover,
            visibility: visibility,
            clientProcessed: clientProcessed
        )
    }

    func feedTrim(_ url: String,
                  top: Double,
                  bottom: Double,
                  left: Double,
                  right: Double) async throws -> String {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        return try await host.feedTrim(
            url,
            top: top,
            bottom: bottom,
            left: left,
            right: right
        )
    }

    func feedEvents(_ events: [VideoKernelFeedbackEvent]) async -> Bool {
        await VideoFeatureBridge.shared.host?.feedEvents(events) ?? false
    }

    func uploadBinaryFile(_ file: URL,
                          mime: String,
                          skipTranscode: Bool = false,
                          onProgress: @escaping (Double) -> Void) async throws -> String {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        return try await host.uploadBinaryFile(
            file,
            mime: mime,
            skipTranscode: skipTranscode,
            onProgress: onProgress
        )
    }

    func uploadCover(image: UIImage) async throws -> String {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        return try await host.uploadCover(image: image)
    }

    func directChat(userId: String) async throws -> VideoChat {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        return try await VideoChat(id: host.directChat(userId: userId))
    }

    func send(chatId: String, kind: String, content: String) async throws {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        try await host.send(chatId: chatId, kind: kind, content: content)
    }

    func assetURL(_ path: String) -> URL? {
        VideoFeatureBridge.shared.host?.assetURL(path)
    }

    func assetData(_ url: URL) async throws -> Data {
        guard let host = VideoFeatureBridge.shared.host else {
            throw APIError.message("视频服务尚未连接")
        }
        return try await host.assetData(url)
    }
}

enum APIError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self {
        case .message(let value): return value
        }
    }
}

// MARK: - Design primitives

enum UIConfig {
    static func num(_ key: String, _ fallback: CGFloat) -> CGFloat {
        let value = UserDefaults.standard.double(forKey: "video." + key)
        return value == 0 ? fallback : CGFloat(value)
    }

    static func text(_ key: String, _ fallback: String) -> String {
        UserDefaults.standard.string(forKey: "video." + key) ?? fallback
    }
}

enum L {
    private static var activeWindow: UIWindow? {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        let scene = scenes.first {
            $0.activationState == .foregroundActive
        } ?? scenes.first
        return scene?.windows.first(where: { $0.isKeyWindow })
            ?? scene?.windows.first
    }

    static var width: CGFloat {
        activeWindow?.bounds.width ?? UIScreen.main.bounds.width
    }

    static var height: CGFloat {
        activeWindow?.bounds.height ?? UIScreen.main.bounds.height
    }

    static var safeTop: CGFloat {
        activeWindow?.safeAreaInsets.top ?? 20
    }

    static var safeBottom: CGFloat {
        max(0, activeWindow?.safeAreaInsets.bottom ?? 0)
    }

    static var safeLeft: CGFloat {
        max(0, activeWindow?.safeAreaInsets.left ?? 0)
    }

    static var safeRight: CGFloat {
        max(0, activeWindow?.safeAreaInsets.right ?? 0)
    }

    static var navH: CGFloat { 48 }
    static var tabH: CGFloat { 56 }
    static func v(_ low: CGFloat, _ ratio: CGFloat, _ high: CGFloat) -> CGFloat {
        min(max(low, width * ratio / 100), high)
    }
}

enum C {
    static var label: Color { .primary }
    static var subLabel: Color { .secondary }
    static var time: Color { .secondary.opacity(0.78) }
    static var hairline: Color { .primary.opacity(0.12) }
    static var green: Color { Color(hex: 0x24C77F) }
    static var pageBg: Color { Color(uiColor: .systemGroupedBackground) }
    static var navBg: Color { Color(uiColor: .systemBackground) }
    static var chrome: Color { Color.dyn(0xF7F7FA, 0x151517) }
    static var cardBg: Color { Color(uiColor: .secondarySystemGroupedBackground) }
    static var chatRowBg: Color { Color(uiColor: .systemBackground) }
    static var floatingSurface: Color { Color(uiColor: .tertiarySystemBackground) }
    static var searchBg: Color { Color(uiColor: .secondarySystemFill) }
    static var fieldBg: Color { Color(uiColor: .tertiarySystemFill) }
}

enum AppCanvas {
    static func isDark(appearance: String, scheme: ColorScheme) -> Bool {
        switch appearance {
        case "dark": return true
        case "light": return false
        default: return scheme == .dark
        }
    }
}

enum OrbitTheme {
    static var canvas: Color { C.pageBg }
    static var raised: Color { C.cardBg }
    static var field: Color { C.searchBg }
    static var ink: Color { C.label }
    static var secondary: Color { C.subLabel }
    static var tertiary: Color { C.time }
    static var divider: Color { C.hairline }
    static var jadeSoft: Color { C.green.opacity(0.13) }
    static let jade = Color(red: 0.20, green: 0.78, blue: 0.50)
    static let gold = Color(red: 0.80, green: 0.59, blue: 0.24)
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
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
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
        return VideoFeatureJapanese.dict[value]
            ?? VideoFeatureJapanese.dict[display]
            ?? display
    }
    return display
}

enum AppInfo {
    static var build: String {
        VideoFeatureBridge.shared.host?.buildNumber ?? "0"
    }
}

enum LocalStore {
    private static var playbackRoot: URL? {
        guard let support = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else { return nil }
        return support
            .appendingPathComponent("VideoFeature", isDirectory: true)
            .appendingPathComponent("Playback", isDirectory: true)
    }

    private static var legacyPlaybackRoot: URL? {
        guard let cache = FileManager.default.urls(
            for: .cachesDirectory,
            in: .userDomainMask
        ).first else { return nil }
        return cache.appendingPathComponent("VideoFeature", isDirectory: true)
    }

    static func localURL(_ path: String) -> URL? {
        guard !path.isEmpty, let root = playbackRoot else { return nil }
        let safe = path.replacingOccurrences(of: "/", with: "_")
        let preferred = root.appendingPathComponent(safe)
        if FileManager.default.fileExists(atPath: preferred.path) {
            return preferred
        }
        if let legacy = legacyPlaybackRoot?.appendingPathComponent(safe),
           FileManager.default.fileExists(atPath: legacy.path) {
            return legacy
        }
        return preferred
    }

    static func keepOriginal(_ path: String, from source: URL) {
        guard let target = localURL(path) else { return }
        try? FileManager.default.createDirectory(
            at: target.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        if FileManager.default.fileExists(atPath: target.path) { return }
        try? FileManager.default.copyItem(at: source, to: target)
    }

    static func keepOriginalAsync(_ path: String, from source: URL) async {
        await Task.detached(priority: .utility) {
            keepOriginal(path, from: source)
        }.value
    }

    static func stageOutboxFile(from source: URL,
                                kind: String,
                                name: String) -> URL? {
        guard !name.isEmpty,
              let support = FileManager.default.urls(
                for: .applicationSupportDirectory,
                in: .userDomainMask
              ).first else { return nil }
        let safeName = String(name.map {
            $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" || $0 == "."
                ? $0
                : "_"
        })
        let directory = support
            .appendingPathComponent("VideoFeature/Outbox", isDirectory: true)
            .appendingPathComponent(kind, isDirectory: true)
        let destination = directory.appendingPathComponent(safeName)
        let partial = directory.appendingPathComponent(
            ".staging-\(UUID().uuidString)-\(safeName)"
        )
        let accessing = source.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                source.stopAccessingSecurityScopedResource()
            }
            try? FileManager.default.removeItem(at: partial)
        }
        do {
            try FileManager.default.createDirectory(
                at: directory,
                withIntermediateDirectories: true
            )
            try FileManager.default.copyItem(at: source, to: partial)
            try FileManager.default.moveItem(at: partial, to: destination)
            return destination
        } catch {
            if let data = try? Data(
                contentsOf: source,
                options: .mappedIfSafe
            ), !data.isEmpty,
               (try? data.write(to: destination, options: .atomic)) != nil {
                return destination
            }
            return nil
        }
    }

    static func writeOutboxData(_ data: Data,
                                kind: String,
                                name: String) -> URL? {
        guard !data.isEmpty, !name.isEmpty,
              let support = FileManager.default.urls(
                for: .applicationSupportDirectory,
                in: .userDomainMask
              ).first else { return nil }
        let safeName = String(name.map {
            $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" || $0 == "."
                ? $0
                : "_"
        })
        let directory = support
            .appendingPathComponent("VideoFeature/Outbox", isDirectory: true)
            .appendingPathComponent(kind, isDirectory: true)
        let destination = directory.appendingPathComponent(safeName)
        do {
            try FileManager.default.createDirectory(
                at: directory,
                withIntermediateDirectories: true
            )
            try data.write(to: destination, options: .atomic)
            return destination
        } catch {
            return nil
        }
    }
}

enum CrashCatcher {
    static func note(_ category: String, _ message: String) {
        NSLog("[%@] %@", category, message)
    }
}

enum MediaTool {
    static func firstFrame(_ url: URL) async -> UIImage? {
        await VideoFeatureBridge.shared.host?.firstFrame(url)
    }
}

// MARK: - Shared views

private struct ImageCacheKey {
    static func stablePath(_ path: String) -> String {
        SHA256.hash(data: Data(path.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}

final class ImageStore {
    static let shared = ImageStore()
    private let memory = NSCache<NSString, UIImage>()
    private let directory: URL

    private init() {
        let base = FileManager.default.urls(
            for: .cachesDirectory,
            in: .userDomainMask
        ).first!
        directory = base.appendingPathComponent("VideoFeatureImages")
        try? FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        memory.countLimit = 160
    }

    func get(_ key: String) -> UIImage? {
        memory.object(forKey: key as NSString)
    }

    func put(_ key: String, _ image: UIImage) {
        memory.setObject(image, forKey: key as NSString)
    }

    func getBestAvailable(_ path: String) -> UIImage? {
        let key = ImageCacheKey.stablePath(path)
        return get(key) ?? diskRead(key).flatMap(UIImage.init(data:))
    }

    func diskRead(_ key: String) -> Data? {
        try? Data(contentsOf: fileURL(key))
    }

    func diskWrite(_ key: String, _ data: Data) {
        try? data.write(to: fileURL(key), options: .atomic)
    }

    private func fileURL(_ key: String) -> URL {
        directory.appendingPathComponent(ImageCacheKey.stablePath(key))
    }
}

struct RemoteImage: View {
    let path: String
    var icon = "photo"
    var mode: ContentMode = .fill
    var maxSide: CGFloat = 1600
    @State private var image: UIImage?

    init(path: String,
         cacheKey: String? = nil,
         icon: String = "photo",
         mode: ContentMode = .fill,
         template: Bool = false,
         maxSide: CGFloat = 1600,
         placeholder: Color? = nil,
         onLoaded: ((UIImage) -> Void)? = nil) {
        self.path = path
        self.icon = icon
        self.mode = mode
        self.maxSide = maxSide
        _image = State(initialValue: ImageStore.shared.getBestAvailable(path))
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
                        Image(systemName: icon)
                            .font(.system(
                                size: max(10, min(geo.size.width,
                                                  geo.size.height) * 0.38)
                            ))
                            .foregroundStyle(.secondary.opacity(0.6))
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
        let key = ImageCacheKey.stablePath(path)
        if let data = await Task.detached(priority: .userInitiated, operation: {
            ImageStore.shared.diskRead(key)
        }).value,
           let decoded = RemoteImage.downsampled(data, maxSide: maxSide) {
            image = decoded
            ImageStore.shared.put(key, decoded)
            return
        }
        guard let url = API.shared.assetURL(path),
              let data = try? await API.shared.assetData(url),
              let decoded = await Task.detached(priority: .userInitiated, operation: {
                  RemoteImage.downsampled(data, maxSide: maxSide)
              }).value else { return }
        ImageStore.shared.diskWrite(key, data)
        ImageStore.shared.put(key, decoded)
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

struct Avatar: View {
    let path: String
    var size: CGFloat = 48
    var radius: CGFloat = 6
    var circle = false
    var group = false

    var body: some View {
        Group {
            if path.isEmpty {
                RoundedRectangle(cornerRadius: circle ? size / 2 : radius,
                                 style: .continuous)
                    .fill(Color(uiColor: .tertiarySystemFill))
                    .overlay {
                        Image(systemName: group ? "person.3.fill" : "person.fill")
                            .font(.system(size: size * 0.4))
                            .foregroundStyle(.secondary)
                    }
            } else {
                RemoteImage(path: path, icon: "person.fill",
                            maxSide: max(96, size * 3))
            }
        }
        .frame(width: size, height: size)
        .clipShape(
            RoundedRectangle(cornerRadius: circle ? size / 2 : radius,
                             style: .continuous)
        )
    }
}

struct HairLine: View {
    var inset: CGFloat = 0
    var body: some View {
        Rectangle()
            .fill(C.hairline)
            .frame(height: 0.5)
            .padding(.leading, inset)
    }
}

struct NativeMediaGlassSurface: View {
    var shape: AnyShape = AnyShape(Capsule(style: .continuous))
    var interactive = false
    var showsEdge = true
    var clear = false
    var tint: Color?

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduce

    var body: some View {
        Group {
            if reduce {
                shape.fill(Color(uiColor: .secondarySystemBackground))
            } else {
                VideoGlassMaterial(
                    interactive: interactive,
                    dark: scheme == .dark,
                    clear: clear,
                    tint: tint
                )
                .clipShape(shape)
            }
            if scheme == .dark {
                shape.fill(Color(hex: 0x080A0C).opacity(0.12))
            }
        }
        .overlay {
            if showsEdge {
                shape.stroke(
                    scheme == .dark
                        ? Color.white.opacity(0.18)
                        : Color.black.opacity(0.07),
                    lineWidth: 0.6
                )
            }
        }
        .allowsHitTesting(false)
    }
}

private struct VideoGlassMaterial: UIViewRepresentable {
    let interactive: Bool
    let dark: Bool
    let clear: Bool
    let tint: Color?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: nil)
        view.isUserInteractionEnabled = false
        updateUIView(view, context: context)
        return view
    }

    func updateUIView(_ view: UIVisualEffectView,
                      context: Context) {
        let tintColor = tint.map { UIColor($0) }
        guard context.coordinator.needsUpdate(
            interactive: interactive,
            dark: dark,
            clear: clear,
            tint: tintColor
        ) else { return }
        view.effect = effect
        view.overrideUserInterfaceStyle = dark ? .dark : .light
        context.coordinator.record(
            interactive: interactive,
            dark: dark,
            clear: clear,
            tint: tintColor
        )
    }

    private var effect: UIVisualEffect {
        if #available(iOS 26.0, *) {
            let glass = UIGlassEffect(style: clear ? .clear : .regular)
            glass.isInteractive = interactive
            glass.tintColor = tint.map { UIColor($0) }
            return glass
        }
        return UIBlurEffect(
            style: dark
                ? (clear ? .systemUltraThinMaterialDark : .systemThinMaterialDark)
                : (clear ? .systemUltraThinMaterialLight : .systemThinMaterialLight)
        )
    }

    final class Coordinator {
        private var interactive: Bool?
        private var dark: Bool?
        private var clear: Bool?
        private var tint: UIColor?

        func needsUpdate(interactive: Bool,
                         dark: Bool,
                         clear: Bool,
                         tint: UIColor?) -> Bool {
            self.interactive != interactive
                || self.dark != dark
                || self.clear != clear
                || !sameColor(self.tint, tint)
        }

        func record(interactive: Bool,
                    dark: Bool,
                    clear: Bool,
                    tint: UIColor?) {
            self.interactive = interactive
            self.dark = dark
            self.clear = clear
            self.tint = tint
        }

        private func sameColor(_ lhs: UIColor?, _ rhs: UIColor?) -> Bool {
            switch (lhs, rhs) {
            case (nil, nil): return true
            case let (lhs?, rhs?): return lhs.isEqual(rhs)
            default: return false
            }
        }
    }
}

struct NativeMediaGlassCircleBackground: View {
    var body: some View {
        NativeMediaGlassSurface(shape: AnyShape(Circle()))
    }
}

struct NavBar<Right: View>: View {
    let title: String
    let back: (() -> Void)?
    let right: Right

    init(title: String,
         back: (() -> Void)? = nil,
         @ViewBuilder right: () -> Right) {
        self.title = title
        self.back = back
        self.right = right()
    }

    var body: some View {
        HStack(spacing: 12) {
            if let back {
                Button(action: back) {
                    Image(systemName: "chevron.left")
                        .frame(width: 38, height: 38)
                }
                .buttonStyle(.plain)
            }
            Text(title).font(pf(17, .semibold))
            Spacer()
            right
        }
        .padding(.horizontal, 14)
        .frame(height: 52)
    }
}

struct VideoEdgeBlur: UIViewRepresentable {
    enum Edge {
        case top
        case bottom
    }

    let edge: Edge

    @Environment(\.accessibilityReduceTransparency)
    private var reduceTransparency

    func makeUIView(context: Context) -> VideoEdgeBlurUIView {
        let view = VideoEdgeBlurUIView()
        view.configure(edge: edge, reducedTransparency: reduceTransparency)
        return view
    }

    func updateUIView(_ view: VideoEdgeBlurUIView,
                      context: Context) {
        view.configure(edge: edge, reducedTransparency: reduceTransparency)
    }
}

final class VideoEdgeBlurUIView: UIView {
    private let effectView = UIVisualEffectView(
        effect: UIBlurEffect(style: .systemUltraThinMaterialDark)
    )
    private let fadeMask = CAGradientLayer()
    private var configuredEdge: VideoEdgeBlur.Edge?
    private var configuredReducedTransparency: Bool?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        clipsToBounds = true
        effectView.isUserInteractionEnabled = false
        effectView.layer.mask = fadeMask
        addSubview(effectView)
        fadeMask.startPoint = CGPoint(x: 0.5, y: 0)
        fadeMask.endPoint = CGPoint(x: 0.5, y: 1)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(edge: VideoEdgeBlur.Edge,
                   reducedTransparency: Bool) {
        guard configuredEdge != edge
                || configuredReducedTransparency != reducedTransparency else {
            return
        }
        configuredEdge = edge
        configuredReducedTransparency = reducedTransparency
        effectView.effect = reducedTransparency
            ? nil
            : UIBlurEffect(style: .systemUltraThinMaterialDark)
        fadeMask.colors = edge == .top
            ? [
                UIColor.black.withAlphaComponent(0.98).cgColor,
                UIColor.black.withAlphaComponent(0.54).cgColor,
                UIColor.clear.cgColor
            ]
            : [
                UIColor.clear.cgColor,
                UIColor.black.withAlphaComponent(0.54).cgColor,
                UIColor.black.withAlphaComponent(0.98).cgColor
            ]
        fadeMask.locations = [0, 0.52, 1]
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        effectView.frame = bounds
        fadeMask.frame = effectView.bounds
        CATransaction.commit()
    }
}

private struct VideoSwipeBackModifier: ViewModifier {
    let action: () -> Void
    func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 18)
                .onEnded { value in
                    guard value.startLocation.x < 32,
                          value.translation.width > 82,
                          abs(value.translation.width)
                            > abs(value.translation.height) else { return }
                    action()
                }
        )
    }
}

extension View {
    func swipeBack(_ enabled: Bool = true,
                   onBack: @escaping () -> Void) -> some View {
        modifier(VideoSwipeBackModifier {
            if enabled { onBack() }
        })
    }

    func hidesTabBar(_ hidden: Bool = true) -> some View { self }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items,
                                 applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController,
                                context: Context) {}
}

struct HeartBurst: View {
    var intensity: CGFloat = 1.15
    var body: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: 24 * intensity, weight: .bold))
            .foregroundStyle(Color(hex: 0xFE2C55))
            .shadow(color: Color(hex: 0xFE2C55).opacity(0.4),
                    radius: 10)
    }
}

struct RollingValueText: View {
    let text: String
    let font: Font
    let color: Color
    let height: CGFloat
    var body: some View {
        Text(text)
            .font(font)
            .monospacedDigit()
            .foregroundColor(color)
            .frame(height: height)
    }
}

struct TopRounded: Shape {
    let radius: CGFloat
    func path(in rect: CGRect) -> Path {
        Path(UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: [.topLeft, .topRight],
            cornerRadii: CGSize(width: radius, height: radius)
        ).cgPath)
    }
}

struct OrbitSectionLabel: View {
    let text: String
    var count: Int?
    var body: some View {
        HStack(spacing: 7) {
            Text(text)
                .font(pf(12, .semibold))
                .foregroundStyle(C.subLabel)
            if let count {
                Text("\(count)")
                    .font(pf(10, .semibold))
                    .foregroundStyle(C.green)
            }
            Spacer()
        }
    }
}

// MARK: - Sharing components

enum ShareBrand: String, CaseIterable, Identifiable {
    case wechat, qq, xiaohongshu, douyin
    var id: String { rawValue }
    var label: String {
        switch self {
        case .wechat: return "微信"
        case .qq: return "QQ"
        case .xiaohongshu: return "小红书"
        case .douyin: return "抖音"
        }
    }
    var scheme: String {
        switch self {
        case .wechat: return "weixin://"
        case .qq: return "mqq://"
        case .xiaohongshu: return "xhsdiscover://"
        case .douyin: return "snssdk1128://"
        }
    }
}

enum ShareBrandAction {
    static func open(_ brand: ShareBrand, text: String?) -> Bool {
        if let text { UIPasteboard.general.string = text }
        guard let url = URL(string: brand.scheme),
              UIApplication.shared.canOpenURL(url) else { return false }
        UIApplication.shared.open(url)
        return true
    }
}

enum ShareSheetTheme {
    static let accent = Color.dyn(0x24C77F, 0x3AD48C)
    static let secondaryAccent = Color(hex: 0x576B95)
    static func ink(_ scheme: ColorScheme) -> Color { C.label }
    static func secondaryInk(_ scheme: ColorScheme) -> Color { C.subLabel }
    static func canvas(_ scheme: ColorScheme) -> Color {
        C.pageBg
    }
    static func chrome(_ scheme: ColorScheme) -> Color {
        C.chrome
    }
    static func rule(_ scheme: ColorScheme) -> Color {
        C.hairline
    }
    static func pageBackdrop(_ scheme: ColorScheme) -> some View {
        C.pageBg
    }
}

extension View {
    @ViewBuilder
    func shareSheetTranslucentBackground() -> some View {
        if #available(iOS 16.4, *) {
            presentationBackground(.clear)
                .presentationCornerRadius(30)
        } else {
            self
        }
    }
}

struct SharePreviewCard<Content: View>: View {
    let content: Content
    @Environment(\.colorScheme) private var scheme

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    var body: some View {
        content
            .padding(14)
            .background(C.cardBg,
                        in: RoundedRectangle(cornerRadius: 20,
                                             style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        C.hairline.opacity(scheme == .dark ? 0.72 : 0.90),
                        lineWidth: 0.6
                    )
            }
            .shadow(
                color: Color.black.opacity(scheme == .dark ? 0.18 : 0.04),
                radius: 10,
                y: 3
            )
    }
}

struct ShareActionTile: View {
    let title: String
    let subtitle: String?
    let symbol: String
    let tint: Color
    let action: () -> Void

    init(title: String,
         subtitle: String? = nil,
         symbol: String,
         tint: Color,
         action: @escaping () -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.symbol = symbol
        self.tint = tint
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(tint, in: RoundedRectangle(
                        cornerRadius: 12,
                        style: .continuous
                    ))
                Text(Tr(title))
                    .font(pf(11.5, .medium))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
            }
            .frame(width: 76)
        }
        .buttonStyle(.plain)
    }
}

struct ShareBrandRail: View {
    let onTap: (ShareBrand) -> Void
    var body: some View {
        HStack(spacing: 0) {
            ForEach(ShareBrand.allCases) { brand in
                Button { onTap(brand) } label: {
                    VStack(spacing: 7) {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(C.floatingSurface)
                            .frame(width: 50, height: 50)
                            .overlay {
                                Text(String(brand.label.prefix(1)))
                                    .font(pf(18, .bold))
                            }
                        Text(Tr(brand.label)).font(pf(11))
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct StarRouteBackdrop: View {
    var body: some View {
        ZStack {
            C.pageBg
            RadialGradient(
                colors: [C.green.opacity(0.12), .clear],
                center: .topTrailing,
                startRadius: 0,
                endRadius: 420
            )
        }
        .ignoresSafeArea()
    }
}

struct StarForwardHero: View {
    let symbol: String
    let kicker: String
    let title: String
    let subtitle: String
    var badge = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(kicker).font(pf(10, .bold)).tracking(1)
            HStack {
                Text(title).font(pf(21, .bold))
                Spacer()
                Image(systemName: symbol)
            }
            Text(subtitle).font(pf(12))
            if !badge.isEmpty {
                Text(badge).font(pf(10, .semibold))
            }
        }
        .foregroundStyle(.white)
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 138,
               alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x167B55), Color(hex: 0x2FCD86)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
    }
}

struct StarForwardSearch: View {
    let placeholder: String
    @Binding var text: String
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
            TextField(placeholder, text: $text)
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 13)
        .frame(height: 43)
        .background(C.floatingSurface,
                    in: RoundedRectangle(cornerRadius: 14,
                                         style: .continuous))
    }
}

struct StarForwardTargetRow: View {
    let name: String
    let subtitle: String
    let avatar: String
    let isGroup: Bool
    let selected: Bool
    var selecting = true
    var loading = false
    var countBadge: String?

    var body: some View {
        HStack(spacing: 12) {
            Avatar(path: avatar, size: 50, radius: 16, group: isGroup)
            VStack(alignment: .leading, spacing: 4) {
                Text(name).font(pf(15.5, .semibold))
                Text(subtitle).font(pf(11.5)).foregroundStyle(C.subLabel)
            }
            Spacer()
            if loading { ProgressView() }
        }
        .padding(.horizontal, 12)
        .frame(height: 72)
        .background(C.cardBg,
                    in: RoundedRectangle(cornerRadius: 18,
                                         style: .continuous))
    }
}

struct StarForwardEmpty: View {
    let text: String
    var body: some View {
        Text(text)
            .font(pf(13))
            .foregroundStyle(C.subLabel)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 34)
    }
}

enum TimeFmt {
    static func date(_ raw: String?) -> Date? {
        guard let raw, !raw.isEmpty else { return nil }
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]
        if let value = fractional.date(from: raw) { return value }
        return ISO8601DateFormatter().date(from: raw)
    }

    static func ago(_ raw: String?) -> String {
        guard let raw else { return "" }
        if let date = date(raw) {
            let seconds = max(0, Date().timeIntervalSince(date))
            if seconds < 60 { return "刚刚" }
            if seconds < 3600 { return "\(Int(seconds / 60))分钟前" }
            if seconds < 86400 { return "\(Int(seconds / 3600))小时前" }
            if seconds < 604800 { return "\(Int(seconds / 86400))天前" }
        }
        return raw
    }
}
