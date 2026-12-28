import SwiftUI
import UIKit

/// The chat cover is hosted by a NavigationStack. UIKit otherwise leaves the
/// navigation controller's opaque view visible behind the status-bar safe area.
/// Clear that ancestor canvas so the wallpaper remains continuous behind time.
private struct ChatNavigationTransparencyBridge: UIViewControllerRepresentable {
    final class Controller: UIViewController {
        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .clear
            view.isOpaque = false
            applyTransparency()
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            applyTransparency()
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            applyTransparency()
        }

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            applyTransparency()
        }

        func applyTransparency() {
            view.backgroundColor = .clear
            view.isOpaque = false
            var visited = Set<ObjectIdentifier>()
            var current: UIViewController? = self
            while let controller = current,
                  visited.insert(ObjectIdentifier(controller)).inserted {
                controller.view.backgroundColor = .clear
                controller.view.isOpaque = false
                if let navigation = controller as? UINavigationController {
                    navigation.view.backgroundColor = .clear
                    navigation.view.isOpaque = false
                    break
                }
                current = controller.parent
            }
        }
    }

    func makeUIViewController(context: Context) -> Controller {
        Controller()
    }

    func updateUIViewController(
        _ controller: Controller,
        context: Context
    ) {
        controller.applyTransparency()
    }
}

struct DeferredChatView: View {
    @EnvironmentObject private var app: AppState

    @ObservedObject private var burnFX = BurnFX.shared
    @ObservedObject private var chatBg = ChatBgStore.shared
    @ObservedObject private var chatTheme = ChatThemeStore.shared
    @Environment(\.colorScheme) private var scheme
    let chat: Chat
    var onExit: (() -> Void)? = nil

    var body: some View {
        ZStack {
            DeferredChatBackdrop(
                chat: chat,
                app: app,
                chatBg: chatBg,
                chatTheme: chatTheme,
                scheme: scheme
            )
                .ignoresSafeArea()
            ChatDetailView(
                chat: chat,
                initialMessages: app.prefetched[chat.id] ?? [],
                onFloatingBack: onExit
            )

            if burnFX.firing {
                FlameSweepOverlay()
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(app.preferredScheme)
        .background(Color.clear)
        .background {
            ChatNavigationTransparencyBridge()
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
        }
        .onDisappear {
            onExit?()
        }
    }
}

/// Render the real conversation canvas behind the pushed chat before its
/// deferred native timeline mounts. This prevents a solid status-bar strip
/// while keeping wallpaper, custom media and blur choices continuous on the
/// first frame.
private struct DeferredChatBackdrop: View {
    let chat: Chat
    let app: AppState
    @ObservedObject var chatBg: ChatBgStore
    @ObservedObject var chatTheme: ChatThemeStore
    let scheme: ColorScheme

    private var backgroundPath: String {
        if chatTheme.prefersBundledBackground(chatId: chat.id) {
            return ""
        }
        let local = chatBg.get(chat.id)
        if !local.isEmpty, local != "auto" {
            return normalizedChatBackground(local)
        }
        let synced = normalizedChatBackground(
            app.me?.chatBackgrounds?[chat.id] ?? ""
        )
        if !synced.isEmpty, synced != "auto" {
            return synced
        }
        let global = effectiveGlobalChatBackground(app.me?.chatBackground)
        return global == "auto" ? "" : normalizedChatBackground(global)
    }

    private var resolvedEffect: ChatBackgroundEffect {
        chatBg.effect(chatId: chat.id).resolved(for: scheme)
    }

    var body: some View {
        ZStack {
            if backgroundPath.isEmpty {
                ChatDefaultWallpaper(
                    preset: chatTheme.currentPreset
                )
            } else {
                ChatTheme.page
                if let solid = renderedChatBackgroundSolidColor(
                    backgroundPath,
                    dark: scheme == .dark
                ) {
                    solid
                } else if resolvedEffect == .original {
                    RemoteImage(
                        path: backgroundPath,
                        mode: .fill,
                        maxSide: chatWallpaperDecodeSide(),
                        usesWallpaperCache: true
                    )
                    .id(backgroundPath)
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity
                    )
                    .clipped()
                } else {
                    ChatWallpaperEffectImage(
                        path: backgroundPath,
                        effect: resolvedEffect
                    )
                    .id(backgroundPath + "#" + resolvedEffect.rawValue)
                }
                effectOverlay
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var effectOverlay: some View {
        let dark = scheme == .dark
        let luminance = ChatWallpaperMemoryCache.shared.luminance(
            for: backgroundPath
        ) ?? (dark ? 0.18 : 0.78)
        switch resolvedEffect {
        case .blackBlur:
            ZStack {
                readabilityVeil(
                    dark: dark,
                    luminance: luminance
                )
                Color(hex: 0x090A09).opacity(0.075)
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.008),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .center
                )
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        case .whiteBlur:
            ZStack {
                readabilityVeil(
                    dark: dark,
                    luminance: luminance
                )
                Color.white.opacity(0.018)
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.008),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        case .auto, .original:
            Color.clear
        }
    }

    private func readabilityVeil(
        dark: Bool,
        luminance: Double
    ) -> some View {
        let darkVeil = dark
            ? (luminance > 0.72 ? 0.12 : 0.035)
            : 0.0
        let lightVeil = dark
            ? 0.0
            : (luminance < 0.30 ? 0.055 : 0.0)
        return ZStack {
            Color.black.opacity(darkVeil)
            Color.white.opacity(lightVeil)
            LinearGradient(
                colors: [
                    Color.black.opacity(dark ? 0.055 : 0),
                    Color.clear,
                    Color.black.opacity(dark ? 0.065 : 0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }
}
