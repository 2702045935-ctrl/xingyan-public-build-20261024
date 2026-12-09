import SwiftUI

struct ChatHistoryView: View {
    @ObservedObject private var lang = LangStore.shared
    @EnvironmentObject var app: AppState

    @State private var info: API.StorageInfo?
    @State private var loading = true
    @State private var busy = false


    private func mb(_ bytes: Int) -> String {
        let value = Double(bytes) / 1024 / 1024
        if value < 0.1 { return String(format: "%.0f KB", value * 1024) }
        if value < 1024 { return String(format: "%.1f MB", value) }
        return String(format: "%.2f GB", value / 1024)
    }

    private func title(_ chat: API.StorageChat) -> String {
        chat.title.isEmpty ? Tr("聊天") : chat.title
    }

    private var cleanupChats: [API.StorageChat] {
        (info?.chats ?? []).filter { $0.bytes > 1024 }.sorted {
            if $0.bytes == $1.bytes { return $0.title < $1.title }
            return $0.bytes > $1.bytes
        }
    }

    private var totalMessages: Int {
        (info?.chats ?? []).reduce(0) { $0 + $1.messages }
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 9) {
                    Label(Tr("星言同步助手"),
                          systemImage: "arrow.triangle.2.circlepath.circle.fill")
                        .font(pfStyled(size: 13, weight: .semibold))
                        .foregroundStyle(C.green)
                    HStack(alignment: .firstTextBaseline) {
                        Text(loading ? "…" : mb(info?.total ?? 0))
                            .font(pfStyled(size: 34, weight: .semibold, design: .rounded))
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(Tr("聊天记录"))
                            .font(pfStyled(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 9)
                            .frame(height: 24)
                            .background(
                                Capsule().fill(Color(uiColor: .tertiarySystemFill))
                            )
                    }
                    Text(Tr("你这边的聊天记录总共占用"))
                        .font(pfStyled(size: 15))
                        .foregroundStyle(.secondary)
                    HStack(spacing: 14) {
                        Label("\(info?.chats.count ?? 0) " + Tr("个会话"),
                              systemImage: "bubble.left.and.bubble.right")
                        Label("\(totalMessages) " + Tr("条消息"),
                              systemImage: "text.bubble")
                    }
                    .font(pfStyled(size: 12))
                    .foregroundStyle(.secondary)
                }
                .padding(.vertical, 5)
            }

            Section {
                NavigationLink {
                    ChatSyncAssistantView()
                } label: {
                    Label(Tr("星言同步助手"),
                          systemImage: "arrow.left.arrow.right.circle.fill")
                }
            } header: {
                Text(Tr("同步"))
            } footer: {
                Text(Tr("新旧手机面对面连接，自动传输并导入聊天记录。"))
            }

            Section {
                if loading {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text(Tr("正在读取聊天记录…"))
                            .foregroundStyle(.secondary)
                    }
                } else if cleanupChats.isEmpty {
                    Label(Tr("没有可清理的会话"), systemImage: "checkmark.circle")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(cleanupChats) { chat in
                        chatRow(chat)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    clear(chat.id)
                                } label: {
                                    Label(Tr("清空"), systemImage: "trash")
                                }
                                .disabled(busy)
                            }
                    }
                }
            } header: {
                HStack {
                    Text(Tr("按会话清理"))
                    Spacer()
                    if !loading {
                        Text("\(cleanupChats.count) " + Tr("个会话"))
                            .textCase(nil)
                    }
                }
            } footer: {
                Text(Tr("左滑会话可以清空记录；只清空你这台手机上的内容，对方仍会保留。"))
            }

            Section {
                Button(role: .destructive) {
                    clearAll()
                } label: {
                    HStack {
                        Label(Tr("清空全部聊天记录"), systemImage: "trash")
                        Spacer()
                        if busy {
                            ProgressView()
                                .controlSize(.small)
                        }
                    }
                }
                .disabled(busy || cleanupChats.isEmpty)
            } footer: {
                Text(Tr("清空后这台手机上的聊天记录不能恢复，建议先使用同步助手迁移。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("同步助手"))
        .navigationBarTitleDisplayMode(.large)
        .hidesTabBar()
        .task { await load() }
    }

    private func chatRow(_ chat: API.StorageChat) -> some View {
        HStack(spacing: 12) {
            Avatar(path: chat.avatar ?? "", size: 40, radius: 12)
            VStack(alignment: .leading, spacing: 3) {
                Text(title(chat))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text("\(chat.messages) " + Tr("条消息"))
                    .font(pfStyled(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(mb(chat.bytes))
                .font(pfStyled(size: 15))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .contentShape(Rectangle())
    }

    private func load() async {
        info = try? await API.shared.storage()
        loading = false
    }

    private func clear(_ chatId: String) {
        busy = true
        Task {
            if let error = await API.shared.clearChat(chatId: chatId) {
                app.show(error)
            } else {
                app.forgetChatHistory(chatId, notify: false)
            }
            await load()
            await app.loadChats()
            busy = false
        }
    }

    private func clearAll() {
        busy = true
        Task {
            let ids = (info?.chats ?? []).map(\.id)
            var failed = 0
            for id in ids {
                if await API.shared.clearChat(chatId: id) == nil {
                    app.forgetChatHistory(id, notify: false)
                } else {
                    failed += 1
                }
                await Task.yield()
            }
            if failed > 0 {
                app.show(Tr("部分会话清空失败，请稍后重试"))
            }
            await load()
            await app.loadChats()
            busy = false
        }
    }
}
