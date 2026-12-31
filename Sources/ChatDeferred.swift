import SwiftUI

enum ChatLandscapeBackButtonPlacement: Equatable {
    case topLeading
    case belowSideNavigation
}

struct ChatLandscapePresentation: Identifiable {
    let id: UUID
    let content: AnyView
    let showsBackButton: Bool
    let backButtonPlacement: ChatLandscapeBackButtonPlacement
    let onClose: () -> Void
}

final class ChatLandscapePresentationRouter: ObservableObject {
    @Published private(set) var presentation: ChatLandscapePresentation?

    func present(
        id: UUID,
        content: AnyView,
        showsBackButton: Bool,
        backButtonPlacement: ChatLandscapeBackButtonPlacement = .topLeading,
        onClose: @escaping () -> Void
    ) {
        if presentation?.id == id { return }
        presentation = ChatLandscapePresentation(
            id: id,
            content: content,
            showsBackButton: showsBackButton,
            backButtonPlacement: backButtonPlacement,
            onClose: onClose
        )
    }

    func dismiss(id: UUID? = nil) {
        guard let current = presentation else { return }
        if let id, current.id != id { return }
        presentation = nil
        current.onClose()
    }
}

struct ChatLandscapeAuxiliaryPane: View {
    let presentation: ChatLandscapePresentation
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            presentation.content
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if presentation.showsBackButton {
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    onClose()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16.5, weight: .semibold))
                        .foregroundStyle(C.label)
                        .frame(width: 40, height: 40)
                        .background {
                            NativeMediaGlassSurface(
                                shape: AnyShape(Circle()),
                                interactive: true,
                                showsEdge: true,
                                clear: true,
                                tint: nil
                            )
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(XDesignPressStyle(scale: 0.90))
                .padding(.leading, backButtonLeadingInset)
                .padding(.top, backButtonTopInset)
                .zIndex(3)
                .accessibilityLabel(Tr("返回会话列表"))
            }
        }
        .background(Color(uiColor: .systemBackground).ignoresSafeArea())
    }

    private var usesSideNavigation: Bool {
        presentation.backButtonPlacement == .belowSideNavigation
            && L.width > L.height
            && L.width >= 600
    }

    private var backButtonTopInset: CGFloat {
        guard usesSideNavigation else {
            return max(8, L.safeTop + 5)
        }
        return DeviceAdaptiveMetrics.padRailTopInset(
            safeTop: L.safeTop
        )
            + DeviceAdaptiveMetrics.padRailHeight
            + 8
    }

    private var backButtonLeadingInset: CGFloat {
        guard usesSideNavigation else {
            return max(10, L.safeLeft + 8)
        }
        /* The phone landscape side dock is a 62pt glass capsule. Keep the
           return control centered on that same optical axis. */
        return max(0, L.safeLeft + 11)
    }
}

struct DeferredChatView: View {
    @EnvironmentObject private var app: AppState

    @ObservedObject private var burnFX = BurnFX.shared
    @ObservedObject private var chatBg = ChatBgStore.shared
    @ObservedObject private var chatTheme = ChatThemeStore.shared
    @Environment(\.colorScheme) private var scheme
    let chat: Chat
    let containedInLandscapePane: Bool
    let landscapePresentationRouter: ChatLandscapePresentationRouter?
    var onExit: (() -> Void)? = nil

    init(
        chat: Chat,
        containedInLandscapePane: Bool = false,
        landscapePresentationRouter: ChatLandscapePresentationRouter? = nil,
        onExit: (() -> Void)? = nil
    ) {
        self.chat = chat
        self.containedInLandscapePane = containedInLandscapePane
        self.landscapePresentationRouter = landscapePresentationRouter
        self.onExit = onExit
    }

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
                containedInLandscapePane: containedInLandscapePane,
                landscapePresentationRouter: landscapePresentationRouter,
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
