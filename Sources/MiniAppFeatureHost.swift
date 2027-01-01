import SwiftUI
import UIKit
import XingyanMiniAppFeature

typealias MiniApp = XingyanMiniAppFeature.MiniApp
typealias MiniAppCatalogPage = XingyanMiniAppFeature.MiniAppCatalogPage
typealias MiniAppShare = XingyanMiniAppFeature.MiniAppShare
typealias MiniAppRecentStore = XingyanMiniAppFeature.MiniAppRecentStore
typealias MiniAppArtwork = XingyanMiniAppFeature.MiniAppArtwork
typealias MiniAppCardBubble = XingyanMiniAppFeature.MiniAppCardBubble

enum MiniAppFeature {
    static func attach(_ host: XingyanMiniAppFeature.MiniAppFeatureHost) {
        XingyanMiniAppFeature.MiniAppFeature.attach(host)
    }
}

struct MiniAppsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.deviceNavigationTab) private var deviceNavigationTab
    var modal: Bool = false

    init(modal: Bool = false) {
        self.modal = modal
    }

    private var usesLandscapeRailBack: Bool {
        !modal
            && deviceNavigationTab != nil
            && DeviceAdaptiveCapabilities.isLandscapeRailReturnAvailable
    }

    var body: some View {
        XingyanMiniAppFeature.MiniAppCatalogView(
            modal: modal,
            hidesLandscapeBack: usesLandscapeRailBack
        )
            .hidesTabBar()
            .deviceLandscapeBackDock(
                tab: deviceNavigationTab,
                enabled: usesLandscapeRailBack,
                action: { dismiss() }
            )
    }
}

struct MiniAppRuntimeHostView: View {
    let app: MiniApp

    var body: some View {
        XingyanMiniAppFeature.MiniAppRuntimeView(app: app)
    }
}

func miniAppFileList(baseDir: URL) async -> [String] {
    await XingyanMiniAppFeature.miniAppFileList(baseDir: baseDir)
}

/// The only place where the mini-app feature reaches back into the host app.
final class MiniAppFeatureHostAdapter: XingyanMiniAppFeature.MiniAppFeatureHost {
    static let shared = MiniAppFeatureHostAdapter()

    private weak var appState: AppState?

    private init() {}

    @MainActor
    func bind(_ state: AppState) {
        appState = state
    }

    var baseURL: String { API.shared.base }
    var authToken: String { API.shared.token }

    func miniApps(kind: String) async -> [MiniApp] {
        await API.shared.miniApps(kind: kind)
    }

    func miniAppsPage(kind: String,
                      category: String,
                      query: String,
                      page: Int,
                      pageSize: Int) async -> MiniAppCatalogPage {
        await API.shared.miniAppsPage(
            kind: kind,
            category: category,
            query: query,
            page: page,
            pageSize: pageSize
        )
    }

    func assetURL(_ path: String) -> URL? {
        API.shared.assetURL(path)
    }

    func assetData(_ url: URL) async throws -> Data {
        try await API.shared.assetData(url)
    }

    func gameScore(_ game: String, _ score: Int) async {
        await API.shared.gameScore(game, score)
    }

    func gameRankJSONWithAvatars(_ game: String) async -> String {
        await API.shared.gameRankJSONWithAvatars(game)
    }

    func openMiniApp(_ app: MiniApp) {
        Task { @MainActor [weak self] in
            self?.appState?.launchMiniApp(app)
        }
    }

    func showToast(_ text: String) {
        Task { @MainActor [weak self] in
            self?.appState?.show(text)
        }
    }

    func rankScript(gameID: String) -> String {
        chrisRankJs(game: gameID)
    }

    func warmRuntime() {
        Task { @MainActor in
            GameRuntimeWarmup.warm()
        }
    }

    func setLightStatusBar(_ light: Bool) {
        Task { @MainActor in
            StatusBarStyle.shared.set(light: light)
        }
    }
}
