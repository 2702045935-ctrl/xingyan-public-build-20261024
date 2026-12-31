import SwiftUI
import UIKit
import AVFoundation
import XingyanMusicFeature
import XingyanStreamingCore
import XingyanVideoFeature

final class VideoFeatureHostAdapter: VideoFeatureHost {
    static let shared = VideoFeatureHostAdapter()

    private weak var appState: AppState?
    private var cachedAppearance = "system"
    private var cachedContacts: [VideoContact] = []

    private init() {}

    @MainActor
    func bind(_ state: AppState) {
        appState = state
        cachedAppearance = state.appearance
        cachedContacts = state.contacts.map {
            VideoContact(
                id: $0.id,
                name: $0.name,
                username: $0.username,
                remark: $0.remark,
                avatarPath: $0.avatarPath,
                online: $0.online == true
            )
        }
        StreamingEnvironment.shared.configure(
            token: API.shared.token,
            build: AppInfo.build
        )
        VideoFeature.refreshContext()
    }

    var authToken: String {
        StreamingEnvironment.shared.configure(
            token: API.shared.token,
            build: AppInfo.build
        )
        return API.shared.token
    }
    var baseURL: String { API.shared.base }
    var buildNumber: String { AppInfo.build }
    var appearance: String { cachedAppearance }
    var contacts: [VideoContact] { cachedContacts }

    func feed(tab: String) async throws
        -> (items: [FeedItem], style: FeedStyle, flags: FeedFlags) {
        try await API.shared.feed(tab: tab)
    }

    func feedItems() async throws -> [FeedItem] {
        try await API.shared.feedItems()
    }

    func myFeedItems() async throws -> [FeedItem] {
        try await API.shared.myFeedItems()
    }

    func feedLike(_ id: String) async throws -> (liked: Bool, likes: Int) {
        try await API.shared.feedLike(id)
    }

    func feedFavorite(_ id: String) async throws
        -> (favorited: Bool, favorites: Int) {
        try await API.shared.feedFavorite(id)
    }

    func feedFollow(userId: String, follow: Bool) async -> Bool {
        await API.shared.feedFollow(userId: userId, follow: follow)
    }

    func feedComment(_ id: String, text: String) async throws -> Int {
        try await API.shared.feedComment(id, text: text)
    }

    func feedComments(_ id: String) async throws -> [FeedCommentItem] {
        try await API.shared.feedComments(id)
    }

    func feedSeries(_ id: String) async throws
        -> (name: String, items: [FeedItem]) {
        try await API.shared.feedSeries(id)
    }

    func feedDelete(_ id: String) async {
        await API.shared.feedDelete(id)
    }

    func feedPublish(video: String,
                     desc: String,
                     music: String,
                     cover: String,
                     visibility: String,
                     clientProcessed: Bool) async throws -> String {
        try await API.shared.feedPublish(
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
        try await API.shared.feedTrim(
            url,
            top: top,
            bottom: bottom,
            left: left,
            right: right
        )
    }

    func feedEvents(_ events: [VideoKernelFeedbackEvent]) async -> Bool {
        await API.shared.feedEvents(events)
    }

    func uploadBinaryFile(_ file: URL,
                          mime: String,
                          skipTranscode: Bool,
                          onProgress: @escaping (Double) -> Void) async throws -> String {
        try await API.shared.uploadBinaryFile(
            file,
            mime: mime,
            skipTranscode: skipTranscode,
            onProgress: onProgress
        )
    }

    func uploadCover(image: UIImage) async throws -> String {
        try await API.shared.uploadCover(image: image)
    }

    func firstFrame(_ url: URL) async -> UIImage? {
        await MediaTool.firstFrame(url)
    }

    func assetURL(_ path: String) -> URL? {
        API.shared.assetURL(path)
    }

    func assetData(_ url: URL) async throws -> Data {
        try await API.shared.assetData(url)
    }

    func download(_ request: URLRequest) async throws -> (URL, URLResponse) {
        try await API.shared.session.download(for: request)
    }

    func directChat(userId: String) async throws -> String {
        try await API.shared.directChat(userId: userId).id
    }

    func send(chatId: String, kind: String, content: String) async throws {
        _ = try await API.shared.send(
            chatId: chatId,
            kind: kind,
            content: content
        )
    }

    func openAuthor(userId: String, fallbackName: String) async {
        if let user = try? await API.shared.user(id: userId) {
            await MainActor.run {
                appState?.scanCardUser = user
            }
        } else if !fallbackName.isEmpty {
            await MainActor.run {
                appState?.show("@" + fallbackName)
            }
        }
    }

    func showToast(_ text: String) {
        Task { @MainActor in
            appState?.show(text)
        }
    }

    func makeNewsView() -> AnyView {
        AnyView(
            NewsFeedView(
                compact: false,
                initialSource: "bili",
                onlyTabs: [
                    NewsChannel(
                        id: "bili",
                        label: "B站热门",
                        desc: "哔哩哔哩热门榜"
                    )
                ]
            )
        )
    }

    @MainActor
    func videoMusicIsActive() -> Bool {
        MusicPlayer.shared.current != nil
    }

    @MainActor
    func videoCallIsBusy() -> Bool {
        CallCenter.shared.phase.isBusy
    }

    @MainActor
    func setVideoLandscape(_ enabled: Bool) {
        PushCenter.setVideoLandscape(enabled)
    }

    @MainActor
    func restoreMusicAudioSession() {
        _ = SystemMusicKernel.shared.activateSession()
    }

    @MainActor
    func deactivateVideoAudioSession() {
        try? AVAudioSession.sharedInstance().setActive(
            false,
            options: .notifyOthersOnDeactivation
        )
    }
}
