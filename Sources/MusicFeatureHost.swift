import Combine
import Foundation
import SwiftUI
import UIKit
import XingyanMusicFeature
import XingyanStreamingCore

typealias MusicTrack = XingyanMusicFeature.MusicTrack

/// Keeps the music feature's host dependency deliberately small. Everything
/// else (playback, queue, recommendation, persistence and all music screens)
/// is owned by XingyanMusicFeature.
final class MusicFeatureHostAdapter: MusicFeatureHost {
    static let shared = MusicFeatureHostAdapter()

    private var callCancellable: AnyCancellable?
    private weak var appState: AppState?

    private init() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.callCancellable = CallCenter.shared.$phase
                .receive(on: RunLoop.main)
                .sink { phase in
                    MusicFeature.updateCallActive(phase == .active)
                }
        }
    }

    @MainActor
    func bind(_ state: AppState) {
        appState = state
    }

    var authToken: String {
        StreamingEnvironment.shared.configure(
            token: API.shared.token,
            build: AppInfo.build
        )
        return API.shared.token
    }
    var cacheNamespace: String { API.shared.cacheNamespace }

    func cachedMusicTracks() -> [MusicTrack] {
        API.shared.cachedMusicTracks()
    }

    func musicTracks(mode: String) async -> [MusicTrack] {
        await API.shared.musicTracks(mode: mode)
    }

    func musicRecommendations(mode: String,
                              limit: Int) async -> [MusicTrack] {
        await API.shared.musicRecommendations(mode: mode, limit: limit)
    }

    func loadEndpointList() async {
        await API.shared.loadEndpointList()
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

    func friendsNowPlaying() async -> [FriendNowPlaying]? {
        await API.shared.friendsNowPlaying()
    }

    func musicLike(_ id: String) async -> (liked: Bool, count: Int)? {
        await API.shared.musicLike(id)
    }

    func musicShareCount(_ id: String) async {
        await API.shared.musicShareCount(id)
    }

    func musicComments(_ id: String) async -> [MusicCommentItem] {
        await API.shared.musicComments(id)
    }

    func musicComment(
        _ id: String,
        text: String
    ) async -> (comment: MusicCommentItem, count: Int)? {
        await API.shared.musicComment(id, text: text)
    }

    func musicNow(_ track: MusicTrack,
                  playing: Bool,
                  seconds: Double,
                  duration: Double) async {
        await API.shared.musicNow(
            track,
            playing: playing,
            seconds: seconds,
            duration: duration
        )
    }

    func musicEvents(_ events: [[String: Any]]) async -> Bool {
        await API.shared.musicEvents(events)
    }

    func upload(image: UIImage) async throws -> String {
        try await API.shared.upload(image: image)
    }

    func manageSetIcon(kind: String,
                       id: String,
                       cover: String) async throws {
        try await API.shared.manageSetIcon(kind: kind, id: id, cover: cover)
    }

    func manageRemoveMusic(ids: [String]) async throws {
        try await API.shared.manageRemoveMusic(ids: ids)
    }

    func rawUpload(_ body: [String: Any]) async throws
        -> (url: String, name: String, bytes: Int) {
        try await API.shared.rawUpload(body)
    }

    func manageSaveMusic(id: String,
                         title: String,
                         artist: String,
                         cover: String,
                         url: String,
                         lyrics: String) async throws {
        try await API.shared.manageSaveMusic(
            id: id,
            title: title,
            artist: artist,
            cover: cover,
            url: url,
            lyrics: lyrics
        )
    }

    func setMusicLandscape(_ landscape: Bool) {
        Task { @MainActor in
            PushCenter.setMusicLandscape(landscape)
        }
    }

    func forceMusicPortrait() {
        Task { @MainActor in
            PushCenter.forceMusicPortrait()
        }
    }

    func forceMusicLandscape() {
        Task { @MainActor in
            PushCenter.forceMusicLandscape()
        }
    }

    @MainActor
    func makeMusicForwardPicker(
        items: [MusicForwardItem],
        onComplete: @escaping () -> Void
    ) -> AnyView {
        let payload = items.map {
            ForwardItem(
                kind: $0.kind,
                content: $0.content,
                recordCount: $0.recordCount
            )
        }
        let picker = ForwardPickerView(items: payload, onSent: onComplete)
        if let appState {
            return AnyView(picker.environmentObject(appState))
        }
        return AnyView(picker)
    }
}
