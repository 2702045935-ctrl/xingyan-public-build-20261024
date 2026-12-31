import SwiftUI
import XingyanAssistantFeature

struct XiaoxingAssistantHostView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        XiaoxingAssistantView(
            accountId: app.me?.id ?? "",
            onClose: { dismiss() },
            onToast: { app.show($0) },
            replyHandler: {
                turns,
                deepThinking,
                webSearch,
                style,
                capability,
                attachmentTitle,
                attachmentText in
                try await API.shared.aiXiaoxing(
                    messages: turns.map {
                        [
                            "role": $0.role,
                            "content": $0.content
                        ]
                    },
                    deepThinking: deepThinking,
                    webSearch: webSearch,
                    style: style,
                    capability: capability,
                    attachmentTitle: attachmentTitle,
                    attachmentText: attachmentText
                )
            }
        )
        .swipeBack { dismiss() }
        .hidesTabBar()
    }
}
