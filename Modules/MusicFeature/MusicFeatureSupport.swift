import AVFoundation
import Combine
import CryptoKit
import Foundation
import MediaPlayer
import PhotosUI
import Speech
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Public host boundary

/// The only contract the host app needs to provide to the music feature.
/// Playback, page state, curation, persistence and UI all live inside this
/// module; the host only supplies account-scoped transport primitives.
public struct MusicForwardItem: Hashable {
    public var kind: String
    public var content: String
    public var recordCount: Int?

    public init(kind: String, content: String, recordCount: Int? = nil) {
        self.kind = kind
        self.content = content
        self.recordCount = recordCount
    }
}

public protocol MusicFeatureHost: AnyObject {
    var authToken: String { get }
    var cacheNamespace: String { get }

    func cachedMusicTracks() -> [MusicTrack]
    func musicTracks(mode: String) async -> [MusicTrack]
    func musicRecommendations(mode: String, limit: Int) async -> [MusicTrack]
    func loadEndpointList() async

    func assetURL(_ path: String) -> URL?
    func assetData(_ url: URL) async throws -> Data
    func download(_ request: URLRequest) async throws -> (URL, URLResponse)

    func friendsNowPlaying() async -> [FriendNowPlaying]?
    func musicLike(_ id: String) async -> (liked: Bool, count: Int)?
    func musicShareCount(_ id: String) async
    func musicComments(_ id: String) async -> [MusicCommentItem]
    func musicComment(
        _ id: String,
        text: String
    ) async -> (comment: MusicCommentItem, count: Int)?
    func musicNow(_ track: MusicTrack,
                  playing: Bool,
                  seconds: Double,
                  duration: Double) async
    func musicEvents(_ events: [[String: Any]]) async -> Bool

    func upload(image: UIImage) async throws -> String
    func manageSetIcon(kind: String, id: String, cover: String) async throws
    func manageRemoveMusic(ids: [String]) async throws
    func rawUpload(_ body: [String: Any]) async throws
        -> (url: String, name: String, bytes: Int)
    func manageSaveMusic(id: String,
                         title: String,
                         artist: String,
                         cover: String,
                         url: String,
                         lyrics: String) async throws

    func setMusicLandscape(_ landscape: Bool)
    func forceMusicPortrait()
    func forceMusicLandscape()
    @MainActor
    func makeMusicForwardPicker(items: [MusicForwardItem],
                                onComplete: @escaping () -> Void) -> AnyView
}

extension MusicFeatureHost {
    public func setMusicLandscape(_ landscape: Bool) {}
    public func forceMusicPortrait() { setMusicLandscape(false) }
    public func forceMusicLandscape() { setMusicLandscape(true) }
    @MainActor
    public func makeMusicForwardPicker(items: [MusicForwardItem],
                                       onComplete: @escaping () -> Void) -> AnyView {
        AnyView(EmptyView())
    }
}

enum MusicFeatureNotifications {
    static let callActiveChanged =
        Notification.Name("xingyan.music-feature.call-active-changed")
}

public enum MusicFeature {
    public static func attach(_ host: MusicFeatureHost) {
        MusicFeatureBridge.shared.host = host
    }

    public static func updateSession(userID: String,
                                     isAdmin: Bool,
                                     mode: String = "standard") {
        MusicFeatureBridge.shared.updateSession(
            userID: userID,
            isAdmin: isAdmin,
            mode: mode
        )
    }

    public static func updateCallActive(_ active: Bool) {
        MusicFeatureBridge.shared.updateCallActive(active)
    }
}

final class MusicFeatureBridge: @unchecked Sendable {
    static let shared = MusicFeatureBridge()

    weak var host: MusicFeatureHost?
    private(set) var userID = ""
    private(set) var isAdmin = false
    private(set) var mode = "standard"
    private(set) var callActive = false

    private init() {}

    func updateSession(userID: String, isAdmin: Bool, mode: String) {
        self.userID = userID
        self.isAdmin = isAdmin
        self.mode = mode
        MusicSessionState.shared.update(
            userID: userID,
            isAdmin: isAdmin
        )
        CopyVoiceStore.shared.update(rawValue: mode)
    }

    func updateCallActive(_ active: Bool) {
        guard callActive != active else { return }
        callActive = active
        NotificationCenter.default.post(
            name: MusicFeatureNotifications.callActiveChanged,
            object: NSNumber(value: active)
        )
    }
}

// MARK: - App-compatible session shims

struct MusicFeatureUser {
    var id: String
    var ops: Bool
}

final class MusicSessionState: ObservableObject {
    static let shared = MusicSessionState()
    @Published var me: MusicFeatureUser?

    private init() {}

    func update(userID: String, isAdmin: Bool) {
        me = userID.isEmpty
            ? nil
            : MusicFeatureUser(id: userID, ops: isAdmin)
    }
}

enum CopyMode: String, CaseIterable, Identifiable {
    case standard
    case fresh
    case familiar

    var id: String { rawValue }

    var name: String {
        switch self {
        case .standard: return "标准"
        case .fresh: return "新鲜"
        case .familiar: return "熟悉"
        }
    }

    var symbol: String {
        switch self {
        case .standard: return "waveform"
        case .fresh: return "sparkles"
        case .familiar: return "heart.fill"
        }
    }
}

final class CopyVoiceStore: ObservableObject {
    static let shared = CopyVoiceStore()
    @Published var mode: CopyMode = .standard

    private init() {
        let saved = UserDefaults.standard.string(forKey: "music.feature.mode") ?? ""
        mode = CopyMode(rawValue: saved) ?? .standard
    }

    func update(rawValue: String) {
        mode = CopyMode(rawValue: rawValue) ?? .standard
    }
}

enum Lang {
    private static var code: String {
        UserDefaults.standard.string(forKey: "chris.lang")?.lowercased()
            ?? Locale.preferredLanguages.first?.lowercased()
            ?? "zh"
    }

    static var isEnglish: Bool {
        code.hasPrefix("en")
    }

    static var isJapanese: Bool {
        code.hasPrefix("ja")
    }
}

func Tr(_ value: String) -> String {
    let display = value.replacingOccurrences(of: "朋友圈", with: "生活圈")
    let raw = UserDefaults.standard.string(forKey: "chris.lang")
        ?? Locale.preferredLanguages.first?.lowercased()
        ?? "zh"
    if raw.lowercased().hasPrefix("ja") {
        return MusicFeatureJapanese.dict[value]
            ?? MusicFeatureJapanese.dict[display]
            ?? display
    }
    return display
}

// MARK: - Host transport facade

final class API {
    static let shared = API()

    struct MusicSession {
        func download(for request: URLRequest) async throws -> (URL, URLResponse) {
            guard let host = MusicFeatureBridge.shared.host else {
                throw APIError.message("音乐服务尚未连接")
            }
            return try await host.download(request)
        }
    }

    var session: MusicSession { MusicSession() }

    var token: String {
        MusicFeatureBridge.shared.host?.authToken ?? ""
    }

    var cacheNamespace: String {
        let value = MusicFeatureBridge.shared.host?.cacheNamespace ?? "guest"
        return value.isEmpty ? "guest" : value
    }

    func loadEndpointList() async {
        await MusicFeatureBridge.shared.host?.loadEndpointList()
    }

    func cachedMusicTracks() -> [MusicTrack] {
        MusicFeatureBridge.shared.host?.cachedMusicTracks() ?? []
    }

    func musicTracks(mode: String = "standard") async -> [MusicTrack] {
        guard let host = MusicFeatureBridge.shared.host else { return [] }
        return await host.musicTracks(mode: mode)
    }

    func musicRecommendations(mode: String,
                              limit: Int = 100) async -> [MusicTrack] {
        guard let host = MusicFeatureBridge.shared.host else { return [] }
        return await host.musicRecommendations(mode: mode, limit: limit)
    }

    func friendsNowPlaying() async -> [FriendNowPlaying]? {
        guard let host = MusicFeatureBridge.shared.host else { return nil }
        return await host.friendsNowPlaying()
    }

    func musicLike(_ id: String) async -> (liked: Bool, count: Int)? {
        guard let host = MusicFeatureBridge.shared.host else { return nil }
        return await host.musicLike(id)
    }

    func musicShareCount(_ id: String) async {
        await MusicFeatureBridge.shared.host?.musicShareCount(id)
    }

    func musicComments(_ id: String) async -> [MusicCommentItem] {
        await MusicFeatureBridge.shared.host?.musicComments(id) ?? []
    }

    func musicComment(
        _ id: String,
        text: String
    ) async -> (comment: MusicCommentItem, count: Int)? {
        await MusicFeatureBridge.shared.host?.musicComment(id, text: text)
    }

    func musicNow(_ track: MusicTrack,
                  playing: Bool = true,
                  seconds: Double = 0,
                  duration: Double = 0) async {
        await MusicFeatureBridge.shared.host?.musicNow(
            track,
            playing: playing,
            seconds: seconds,
            duration: duration
        )
    }

    func musicEvents(_ events: [[String: Any]]) async -> Bool {
        guard let host = MusicFeatureBridge.shared.host else { return false }
        return await host.musicEvents(events)
    }

    func assetURL(_ path: String) -> URL? {
        MusicFeatureBridge.shared.host?.assetURL(path)
    }

    func assetData(_ url: URL) async throws -> Data {
        guard let host = MusicFeatureBridge.shared.host else {
            throw APIError.message("音乐服务尚未连接")
        }
        return try await host.assetData(url)
    }

    func imageData(_ url: URL) async throws -> Data {
        try await assetData(url)
    }

    func upload(image: UIImage) async throws -> String {
        guard let host = MusicFeatureBridge.shared.host else {
            throw APIError.message("音乐服务尚未连接")
        }
        return try await host.upload(image: image)
    }

    func manageSetIcon(kind: String, id: String, cover: String) async throws {
        guard let host = MusicFeatureBridge.shared.host else { return }
        try await host.manageSetIcon(kind: kind, id: id, cover: cover)
    }

    func manageRemoveMusic(ids: [String]) async throws {
        guard let host = MusicFeatureBridge.shared.host else { return }
        try await host.manageRemoveMusic(ids: ids)
    }

    func rawUpload(_ body: [String: Any]) async throws
        -> (url: String, name: String, bytes: Int) {
        guard let host = MusicFeatureBridge.shared.host else {
            throw APIError.message("音乐服务尚未连接")
        }
        return try await host.rawUpload(body)
    }

    func manageSaveMusic(id: String,
                         title: String,
                         artist: String,
                         cover: String,
                         url: String,
                         lyrics: String) async throws {
        guard let host = MusicFeatureBridge.shared.host else { return }
        try await host.manageSaveMusic(
            id: id,
            title: title,
            artist: artist,
            cover: cover,
            url: url,
            lyrics: lyrics
        )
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

// MARK: - Design and local persistence primitives

enum UIConfig {
    static func num(_ key: String, _ fallback: CGFloat) -> CGFloat {
        let value = UserDefaults.standard.double(forKey: "music." + key)
        return value == 0 ? fallback : CGFloat(value)
    }
}

enum L {
    static var width: CGFloat {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?
            .windows.first?.bounds.width ?? UIScreen.main.bounds.width
    }

    static var height: CGFloat {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?
            .windows.first?.bounds.height ?? UIScreen.main.bounds.height
    }

    static var safeTop: CGFloat {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?
            .windows.first?.safeAreaInsets.top ?? 20
    }

    static var safeBottom: CGFloat {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?
            .windows.first?.safeAreaInsets.bottom ?? 0
    }

    static var tabH: CGFloat { 56 }

    static func v(_ low: CGFloat,
                  _ viewport: CGFloat,
                  _ high: CGFloat) -> CGFloat {
        min(max(low, width * viewport / 100), high)
    }
}

enum C {
    static var label: Color { Color.primary }
    static var subLabel: Color { Color.secondary }
    static var hairline: Color { Color.primary.opacity(0.12) }
    static var green: Color { Color(red: 0.20, green: 0.78, blue: 0.50) }
    static var pageBg: Color { Color(uiColor: .systemGroupedBackground) }
    static var cardBg: Color { Color(uiColor: .secondarySystemGroupedBackground) }
    static var floatingSurface: Color { Color(uiColor: .tertiarySystemBackground) }
    static var controlSurface: Color { Color(uiColor: .secondarySystemFill) }
}

enum OrbitTheme {
    static let jade = Color(red: 0.31, green: 0.91, blue: 0.68)
}

enum XDesign {
    enum Motion {
        static let press = 0.12
        static let release = 0.28
    }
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

func pf(_ size: CGFloat,
        _ weight: Font.Weight = .regular) -> Font {
    .system(size: max(9, size), weight: weight)
}

func pfStyled(size: CGFloat,
              weight: Font.Weight = .regular,
              design: Font.Design = .default) -> Font {
    .system(size: max(9, size), weight: weight, design: design)
}

enum NicknameRole {
    case identity
    case contact
}

extension Text {
    func nicknameStyle(_ role: NicknameRole) -> Text {
        self
    }
}

extension View {
    func xPressFeedback(_ pressed: Bool,
                        scale: CGFloat = 0.94,
                        opacity: Double = 0.94) -> some View {
        self
            .scaleEffect(pressed ? scale : 1)
            .opacity(pressed ? opacity : 1)
    }
}

func pf(_ size: CGFloat,
        _ weight: Font.Weight = .regular,
        design: Font.Design) -> Font {
    .system(size: max(9, size), weight: weight, design: design)
}

enum LocalStore {
    static func privateFile(_ name: String) -> URL? {
        guard let base = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else { return nil }
        let directory = base.appendingPathComponent(
            "MusicFeature",
            isDirectory: true
        )
        try? FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        return directory.appendingPathComponent(name)
    }

    static func migrateLegacyDocumentFile(_ legacyName: String, to target: URL) {
        guard !FileManager.default.fileExists(atPath: target.path),
              let documents = FileManager.default.urls(
                for: .documentDirectory,
                in: .userDomainMask
              ).first else { return }
        let legacy = documents.appendingPathComponent(legacyName)
        guard FileManager.default.fileExists(atPath: legacy.path) else { return }
        try? FileManager.default.copyItem(at: legacy, to: target)
    }
}

enum CrashCatcher {
    static func note(_ category: String, _ message: String) {
        NSLog("[%@] %@", category, message)
    }
}

enum StressTestConfiguration {
    static let musicTrackCount: Int = {
        let environment = ProcessInfo.processInfo.environment
        if let raw = environment["XINGYAN_MUSIC_STRESS"], let value = Int(raw) {
            return max(0, min(5_000_000, value))
        }
        if let raw = Bundle.main.object(
            forInfoDictionaryKey: "XINGYAN_MUSIC_STRESS"
        ) as? NSNumber {
            return max(0, min(5_000_000, raw.intValue))
        }
        return 0
    }()
}

enum MusicStressFixture {
    static let count = StressTestConfiguration.musicTrackCount
    static let isActive = count > 0
    static let previewCount = min(count, 120)
    private static let categories = ["华语", "欧美", "日语", "韩语", "纯音乐"]

    static let preview: [MusicTrack] = (0..<previewCount).map(track(at:))

    static func track(at index: Int) -> MusicTrack {
        let safe = max(0, index)
        return MusicTrack(
            id: "stress-music-\(safe)",
            title: "压力歌曲 \(safe + 1)",
            artist: "压力歌手 \(safe % 500 + 1)",
            cover: "",
            url: "",
            category: categories[safe % categories.count],
            likeCount: safe % 99_999,
            shareCount: safe % 7_777,
            at: 1_700_000_000_000
        )
    }
}

enum PushCenter {
    static func setMusicLandscape(_ value: Bool) {
        MusicFeatureBridge.shared.host?.setMusicLandscape(value)
    }

    static func forceMusicPortrait() {
        MusicFeatureBridge.shared.host?.forceMusicPortrait()
    }

    static func forceMusicLandscape() {
        MusicFeatureBridge.shared.host?.forceMusicLandscape()
    }
}

// MARK: - Shared visual primitives used inside the feature

private struct SurfaceMotionActiveKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var surfaceMotionActive: Bool {
        get { self[SurfaceMotionActiveKey.self] }
        set { self[SurfaceMotionActiveKey.self] = newValue }
    }
}

enum ImageCacheKey {
    static func stablePath(_ path: String) -> String {
        guard !path.hasPrefix("data:") else {
            let digest = SHA256.hash(data: Data(path.utf8))
                .map { String(format: "%02x", $0) }
                .joined()
            return "data-" + digest
        }
        return path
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
        directory = base.appendingPathComponent(
            "MusicFeatureImages",
            isDirectory: true
        )
        try? FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        memory.countLimit = 180
    }

    func get(_ key: String) -> UIImage? {
        memory.object(forKey: key as NSString)
    }

    func put(_ key: String, _ image: UIImage) {
        memory.setObject(image, forKey: key as NSString)
    }

    func getBestAvailable(_ path: String) -> UIImage? {
        get(path) ?? diskRead(path).flatMap(UIImage.init(data:))
    }

    func diskRead(_ key: String) -> Data? {
        try? Data(contentsOf: fileURL(key))
    }

    func diskWrite(_ key: String, _ data: Data) {
        try? data.write(to: fileURL(key), options: .atomic)
    }

    private func fileURL(_ key: String) -> URL {
        let digest = SHA256.hash(data: Data(key.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
        return directory.appendingPathComponent(digest)
    }
}

struct RemoteImage: View {
    let path: String
    var icon = "photo"
    var mode: ContentMode = .fill
    var maxSide: CGFloat = 1600
    var onLoaded: ((UIImage) -> Void)?
    var placeholder: Color?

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
        self.onLoaded = onLoaded
        self.placeholder = placeholder
        _image = State(
            initialValue: ImageStore.shared.getBestAvailable(
                ImageCacheKey.stablePath(path)
            )
        )
    }

    var body: some View {
        GeometryReader { geometry in
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: mode)
                } else if let placeholder {
                    placeholder
                } else {
                    ZStack {
                        Color.dyn(0xE9E9E9, 0x202226)
                        Image(systemName: icon)
                            .font(.system(
                                size: max(
                                    10,
                                    min(geometry.size.width,
                                        geometry.size.height) * 0.4
                                )
                            ))
                            .foregroundStyle(Color.secondary.opacity(0.55))
                    }
                }
            }
            .frame(
                width: geometry.size.width,
                height: geometry.size.height
            )
            .clipped()
        }
        .task(id: path) {
            guard image == nil else { return }
            await load()
        }
    }

    private func load() async {
        guard !path.isEmpty else { return }
        let key = ImageCacheKey.stablePath(path)
        if let data = await Task.detached(priority: .userInitiated, operation: {
            ImageStore.shared.diskRead(key)
        }).value,
           let decoded = await Task.detached(priority: .userInitiated, operation: {
               RemoteImage.downsampled(data, maxSide: maxSide)
           }).value {
            ImageStore.shared.put(key, decoded)
            image = decoded
            onLoaded?(decoded)
            return
        }

        let data: Data
        if path.hasPrefix("data:"),
           let comma = path.firstIndex(of: ","),
           let decoded = Data(
               base64Encoded: String(path[path.index(after: comma)...]),
               options: .ignoreUnknownCharacters
           ) {
            data = decoded
        } else if let url = API.shared.assetURL(path),
                  let remote = try? await API.shared.assetData(url) {
            data = remote
        } else {
            return
        }

        await Task.detached(priority: .utility) {
            ImageStore.shared.diskWrite(key, data)
        }.value
        let decoded = await Task.detached(priority: .userInitiated) {
            RemoteImage.downsampled(data, maxSide: self.maxSide)
        }.value
        guard let decoded, !Task.isCancelled else { return }
        ImageStore.shared.put(key, decoded)
        image = decoded
        onLoaded?(decoded)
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

    var body: some View {
        Group {
            if path.isEmpty {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color(uiColor: .tertiarySystemFill))
                    .overlay {
                        Image(systemName: "person.fill")
                            .font(.system(size: size * 0.4))
                            .foregroundStyle(Color.secondary)
                    }
            } else {
                RemoteImage(
                    path: path,
                    icon: "person.fill",
                    maxSide: max(96, size * 3)
                )
            }
        }
        .frame(width: size, height: size)
        .clipShape(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
        )
    }
}

struct HairLine: View {
    var inset: CGFloat = 0
    var trailingInset: CGFloat = 0
    var color: Color = C.hairline

    var body: some View {
        Rectangle()
            .fill(color)
            .frame(height: 0.5)
            .padding(.leading, inset)
            .padding(.trailing, trailingInset)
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
        ZStack {
            if reduce {
                shape.fill(Color(uiColor: .secondarySystemBackground))
            } else {
                MusicGlassMaterial(
                    dark: scheme == .dark,
                    clear: clear,
                    interactive: interactive,
                    tint: tint
                )
                .clipShape(shape)
            }
            if scheme == .dark {
                shape.fill(
                    Color(hex: 0x080A0C)
                        .opacity(reduce ? 0.86 : 0.12)
                )
            }
        }
        .overlay {
            if showsEdge {
                shape.stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.26 : 0.70),
                            Color.white.opacity(0.04),
                            Color.black.opacity(scheme == .dark ? 0.20 : 0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.7
                )
            }
        }
        .allowsHitTesting(false)
    }
}

private struct MusicGlassMaterial: UIViewRepresentable {
    let dark: Bool
    let clear: Bool
    let interactive: Bool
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

    func updateUIView(_ view: UIVisualEffectView, context: Context) {
        let tintColor = tint.map { UIColor($0) }
        guard context.coordinator.needsUpdate(
            dark: dark,
            clear: clear,
            interactive: interactive,
            tint: tintColor
        ) else { return }
        view.effect = effect
        view.overrideUserInterfaceStyle = dark ? .dark : .light
        context.coordinator.record(
            dark: dark,
            clear: clear,
            interactive: interactive,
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
        private var dark: Bool?
        private var clear: Bool?
        private var interactive: Bool?
        private var tint: UIColor?

        func needsUpdate(dark: Bool,
                         clear: Bool,
                         interactive: Bool,
                         tint: UIColor?) -> Bool {
            self.dark != dark
                || self.clear != clear
                || self.interactive != interactive
                || !sameColor(self.tint, tint)
        }

        func record(dark: Bool,
                    clear: Bool,
                    interactive: Bool,
                    tint: UIColor?) {
            self.dark = dark
            self.clear = clear
            self.interactive = interactive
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

struct WeChatMessageCard<Content: View>: View {
    var width: CGFloat = min(294, L.width * 0.72)
    var padding: CGFloat = 13
    let content: Content

    init(mine: Bool = false,
         showTail: Bool = false,
         width: CGFloat = min(294, L.width * 0.72),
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
            Spacer(minLength: 5)
            if !trailing.isEmpty {
                Text(trailing)
                    .font(pfStyled(size: 10, weight: .medium))
                    .foregroundStyle(C.subLabel)
            }
        }
        .foregroundStyle(C.subLabel)
    }
}

struct PhotoPicker: UIViewControllerRepresentable {
    var onPick: (UIImage) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let controller = PHPickerViewController(configuration: configuration)
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController,
                                context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onPick: (UIImage) -> Void

        init(onPick: @escaping (UIImage) -> Void) {
            self.onPick = onPick
        }

        func picker(_ picker: PHPickerViewController,
                    didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider else { return }
            provider.loadDataRepresentation(
                forTypeIdentifier: UTType.image.identifier
            ) { data, _ in
                guard let data,
                      let image = RemoteImage.downsampled(data, maxSide: 2048)
                else { return }
                DispatchQueue.main.async {
                    self.onPick(image)
                }
            }
        }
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

private struct MusicSwipeBackModifier: ViewModifier {
    let action: () -> Void

    func body(content: Content) -> some View {
        content.simultaneousGesture(
            DragGesture(minimumDistance: 18, coordinateSpace: .local)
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
        modifier(MusicSwipeBackModifier(action: {
            if enabled { onBack() }
        }))
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(
            activityItems: items,
            applicationActivities: nil
        )
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController,
                                context: Context) {}
}

public struct MusicForwardSheet: View {
    @Environment(\.dismiss) private var dismiss
    let items: [MusicForwardItem]
    let onComplete: () -> Void

    public init(items: [MusicForwardItem],
                onComplete: @escaping () -> Void) {
        self.items = items
        self.onComplete = onComplete
    }

    public var body: some View {
        Group {
            if let host = MusicFeatureBridge.shared.host {
                host.makeMusicForwardPicker(
                    items: items,
                    onComplete: onComplete
                )
            } else {
                fallback
            }
        }
    }

    private var fallback: some View {
        VStack(spacing: 16) {
            Image(systemName: "message")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(C.green)
            Text(Tr("暂无可选会话"))
                .font(pf(17, .semibold))
            Text(Tr("连接恢复后即可转发给朋友"))
                .font(pf(13))
                .foregroundStyle(C.subLabel)
            Spacer(minLength: 0)
        }
        .padding(.top, 48)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(C.pageBg.ignoresSafeArea())
        .overlay(alignment: .topLeading) {
            VStack(spacing: 16) {
                Button(Tr("取消")) { dismiss() }
                    .font(pf(16))
                    .foregroundStyle(C.label)
                    .frame(minWidth: 62, minHeight: 44, alignment: .leading)
                    .padding(.leading, 16)
            }
        }
    }
}

enum FileSpeech {
    static func authorize() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    static func recognize(url: URL,
                          timeout: TimeInterval = 30) async -> String {
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN")),
              recognizer.isAvailable else { return "" }
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false
        return await withCheckedContinuation { continuation in
            var finished = false
            func complete(_ value: String) {
                guard !finished else { return }
                finished = true
                continuation.resume(returning: value)
            }
            recognizer.recognitionTask(with: request) { result, error in
                if let result, result.isFinal {
                    complete(result.bestTranscription.formattedString)
                } else if error != nil {
                    complete("")
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
                complete("")
            }
        }
    }
}
