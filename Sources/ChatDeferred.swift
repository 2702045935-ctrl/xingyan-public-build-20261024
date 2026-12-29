import SwiftUI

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
        .onDisappear {
            onExit?()
        }
    }
}

/// Render the real conversation canvas behind the pushed chat before its
/// deferred native timeline mounts. This prevents a solid status-bar strip
/// while keeping wallpaper and custom media continuous on the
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
                } else {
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
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
    }
}
