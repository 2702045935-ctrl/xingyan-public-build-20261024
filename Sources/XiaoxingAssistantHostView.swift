import SwiftUI
import XingyanAssistantFeature

struct XiaoxingAssistantHostView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        XiaoxingAssistantView(
            accountId: app.me?.id ?? "",
            onClose: { dismiss() },
            onToast: { app.show($0) }
        )
        .swipeBack { dismiss() }
        .hidesTabBar()
    }
}
