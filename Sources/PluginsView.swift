import SwiftUI

/// 搜索/插件里的 AI 入口直接进入统一的小星助手，不再先显示插件首页。
struct PluginsView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        XiaoxingAssistantHostView()
            .environmentObject(app)
    }
}
