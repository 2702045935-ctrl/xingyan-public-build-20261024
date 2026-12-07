import SwiftUI

struct DeferredChatView: View {
    @EnvironmentObject private var app: AppState

    @ObservedObject private var burnFX = BurnFX.shared
    let chat: Chat
    var onExit: (() -> Void)? = nil

    var body: some View {
        ZStack {
            defaultChatCanvasColor().ignoresSafeArea()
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
        .background(defaultChatCanvasColor().ignoresSafeArea())
        .onDisappear {
            onExit?()
        }
    }
}
