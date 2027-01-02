import SwiftUI
import UIKit
import PhotosUI

enum GroupToolKind: String, CaseIterable, Identifiable {
    case todo
    case solitaire
    case poll
    case collection
    case files
    case album
    case live
    case bot

    var id: String { rawValue }

    var title: String {
        switch self {
        case .todo: return Tr("群待办")
        case .solitaire: return Tr("群接龙")
        case .poll: return Tr("群投票")
        case .collection: return Tr("群收款")
        case .files: return Tr("群文件")
        case .album: return Tr("群相册")
        case .live: return Tr("群直播")
        case .bot: return Tr("群机器人")
        }
    }

    var symbol: String {
        switch self {
        case .todo: return "checklist"
        case .solitaire: return "link"
        case .poll: return "chart.bar.fill"
        case .collection: return "creditcard.fill"
        case .files: return "folder.fill"
        case .album: return "photo.on.rectangle.angled"
        case .live: return "dot.radiowaves.left.and.right"
        case .bot: return "cpu.fill"
        }
    }

    var tint: Color {
        switch self {
        case .todo: return Color.dyn(0x3478F6, 0x5B9DFF)
        case .solitaire: return Color.dyn(0x2FAABD, 0x56C7D9)
        case .poll: return AppSemanticColor.highlight
        case .collection: return Color.dyn(0x5B60D8, 0x7A80F2)
        case .files: return Color.dyn(0x397BCB, 0x66A8F5)
        case .album: return Color.dyn(0x9A5CD6, 0xB07AE6)
        case .live: return AppSemanticColor.highlight
        case .bot: return Color.dyn(0x7C828C, 0x9AA0AA)
        }
    }
}

private struct GroupTodoItem: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var completedBy: [String] = []
}

private struct GroupSolitaireEntry: Codable, Equatable, Identifiable {
    var id: String
    var number: Int
    var name: String
    var note: String
}

private struct GroupSolitaire: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var note: String
    var entries: [GroupSolitaireEntry]
}

private struct GroupPollOption: Codable, Equatable, Identifiable {
    var id: String
    var text: String
}

private struct GroupPoll: Codable, Equatable, Identifiable {
    var id: String
    var question: String
    var options: [GroupPollOption]
    var votes: [String: String] = [:]
}

private struct GroupCollection: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var total: Double
    var participants: Int
    var paidBy: [String] = []
}

private struct GroupToolsState: Codable, Equatable {
    var todos: [GroupTodoItem] = []
    var solitaires: [GroupSolitaire] = []
    var polls: [GroupPoll] = []
    var collections: [GroupCollection] = []
    var album: [String] = []
    var processedEvents: Set<String> = []
}

private enum GroupToolError: LocalizedError {
    case sendFailed

    var errorDescription: String? {
        switch self {
        case .sendFailed: return Tr("发送失败")
        }
    }
}

private enum GroupToolWire {
    static func id(_ prefix: String, _ value: String) -> String {
        var hash: UInt64 = 14_695_981_039_346_656_037
        for byte in value.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1_099_511_628_211
        }
        return "\(prefix)-\(String(hash, radix: 16))"
    }

    @discardableResult
    static func apply(_ raw: String,
                      messageID: String,
                      into state: inout GroupToolsState) -> Bool {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return false }

        if let value = after(text, prefix: "[群待办] ") {
            let title = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { return false }
            let key = id("todo", title)
            if !state.todos.contains(where: { $0.id == key }) {
                state.todos.insert(GroupTodoItem(id: key, title: title), at: 0)
            }
            return true
        }

        if let value = after(text, prefix: "[群待办完成] ") {
            let parts = value.components(separatedBy: " · ")
            guard parts.count >= 2 else { return false }
            let key = id("todo", parts[0])
            guard let index = state.todos.firstIndex(where: { $0.id == key }) else {
                return false
            }
            if !state.todos[index].completedBy.contains(parts[1]) {
                state.todos[index].completedBy.append(parts[1])
            }
            return true
        }

        if let value = after(text, prefix: "[群待办取消完成] ") {
            let parts = value.components(separatedBy: " · ")
            guard parts.count >= 2 else { return false }
            let key = id("todo", parts[0])
            guard let index = state.todos.firstIndex(where: { $0.id == key }) else {
                return false
            }
            state.todos[index].completedBy.removeAll { $0 == parts[1] }
            return true
        }

        if text.hasPrefix("[群接龙] ") {
            let lines = text.components(separatedBy: "\n")
            guard let first = lines.first,
                  let titlePart = after(first, prefix: "[群接龙] ") else {
                return false
            }
            let title = titlePart.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { return false }
            let key = id("solitaire", title)
            let index: Int
            if let found = state.solitaires.firstIndex(where: { $0.id == key }) {
                index = found
            } else {
                state.solitaires.insert(
                    GroupSolitaire(id: key, title: title, note: "", entries: []),
                    at: 0
                )
                index = 0
            }
            for line in lines.dropFirst() {
                guard let dot = line.firstIndex(of: ".") else { continue }
                guard let number = Int(line[..<dot].trimmingCharacters(in: .whitespaces)) else {
                    continue
                }
                let rest = String(line[line.index(after: dot)...])
                    .trimmingCharacters(in: .whitespaces)
                guard !rest.isEmpty else { continue }
                let pieces = rest.components(separatedBy: "：")
                let name = pieces.first?.trimmingCharacters(in: .whitespaces) ?? rest
                let note = pieces.dropFirst().joined(separator: "：")
                    .trimmingCharacters(in: .whitespaces)
                let entryID = "\(key)-\(number)-\(name)"
                if !state.solitaires[index].entries.contains(where: { $0.id == entryID }) {
                    state.solitaires[index].entries.append(
                        GroupSolitaireEntry(
                            id: entryID,
                            number: number,
                            name: name,
                            note: note
                        )
                    )
                }
            }
            return true
        }

        if text.hasPrefix("[群投票] ") {
            let lines = text.components(separatedBy: "\n")
            guard let first = lines.first,
                  let questionPart = after(first, prefix: "[群投票] ") else {
                return false
            }
            let question = questionPart.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !question.isEmpty else { return false }
            let key = id("poll", question)
            let options: [GroupPollOption] = lines.dropFirst().compactMap { line in
                guard line.count >= 3,
                      let dot = line.firstIndex(of: ".") else { return nil }
                let letter = String(line[..<dot])
                    .trimmingCharacters(in: .whitespaces)
                let text = String(line[line.index(after: dot)...])
                    .trimmingCharacters(in: .whitespaces)
                guard !letter.isEmpty, !text.isEmpty else { return nil }
                return GroupPollOption(id: String(letter.prefix(1)), text: text)
            }
            guard options.count >= 2 else { return false }
            if let index = state.polls.firstIndex(where: { $0.id == key }) {
                for option in options
                where !state.polls[index].options.contains(where: { $0.id == option.id }) {
                    state.polls[index].options.append(option)
                }
            } else {
                state.polls.insert(
                    GroupPoll(id: key, question: question, options: options),
                    at: 0
                )
            }
            return true
        }

        if let value = after(text, prefix: "[群投票投票] ") {
            let parts = value.components(separatedBy: " · ")
            guard parts.count >= 3 else { return false }
            let key = id("poll", parts[0])
            guard let index = state.polls.firstIndex(where: { $0.id == key }),
                  state.polls[index].options.contains(where: { $0.id == parts[1] }) else {
                return false
            }
            state.polls[index].votes[parts[2]] = parts[1]
            return true
        }

        if let value = after(text, prefix: "[群收款] ") {
            let parts = value.components(separatedBy: " · ")
            guard parts.count >= 3 else { return false }
            let title = parts[0].trimmingCharacters(in: .whitespaces)
            let amountText = parts[1]
                .replacingOccurrences(of: "总额", with: "")
                .replacingOccurrences(of: "¥", with: "")
                .trimmingCharacters(in: .whitespaces)
            let countText = parts[2]
                .replacingOccurrences(of: "人", with: "")
                .trimmingCharacters(in: .whitespaces)
            guard !title.isEmpty,
                  let amount = Double(amountText), amount > 0,
                  let participants = Int(countText), participants > 0 else {
                return false
            }
            let key = id("collection", title)
            if !state.collections.contains(where: { $0.id == key }) {
                state.collections.insert(
                    GroupCollection(
                        id: key,
                        title: title,
                        total: amount,
                        participants: participants
                    ),
                    at: 0
                )
            }
            return true
        }

        if let value = after(text, prefix: "[群收款已付] ") {
            let parts = value.components(separatedBy: " · ")
            guard parts.count >= 2 else { return false }
            let key = id("collection", parts[0])
            guard let index = state.collections.firstIndex(where: { $0.id == key }) else {
                return false
            }
            if !state.collections[index].paidBy.contains(parts[1]) {
                state.collections[index].paidBy.append(parts[1])
            }
            return true
        }

        return false
    }

    private static func after(_ text: String, prefix: String) -> String? {
        guard text.hasPrefix(prefix) else { return nil }
        return String(text.dropFirst(prefix.count))
    }
}

@MainActor
private final class GroupToolsStore: ObservableObject {
    enum Phase: Equatable {
        case loading
        case ready
        case submitting(String)
        case failed(String)
    }

    @Published private(set) var phase: Phase = .loading
    @Published private(set) var state = GroupToolsState()

    let chatId: String
    let userId: String
    let userName: String
    private let fileURL: URL?

    init(chatId: String, userId: String, userName: String) {
        self.chatId = chatId
        self.userId = userId
        self.userName = userName
        fileURL = LocalStore.privateFile(
            "group-tools-\(userId)-\(chatId.replacingOccurrences(of: "/", with: "_")).json"
        )
    }

    var isReady: Bool {
        if case .ready = phase { return true }
        return false
    }

    var isSubmitting: Bool {
        if case .submitting = phase { return true }
        return false
    }

    var submittingLabel: String? {
        if case .submitting(let value) = phase { return value }
        return nil
    }

    func load() {
        phase = .loading
        var next = loadDisk()
        let messages = LocalStore.cachedChatTail(chatId, limit: 600)
        for message in messages {
            guard !next.processedEvents.contains(message.id) else { continue }
            var candidate = next
            if GroupToolWire.apply(
                message.body,
                messageID: message.id,
                into: &candidate
            ) {
                candidate.processedEvents.insert(message.id)
                next = candidate
            }
        }
        state = next
        try? persist(next)
        phase = .ready
    }

    func clearFailure() {
        if case .failed = phase {
            phase = .ready
        }
    }

    @discardableResult
    func submit(_ label: String,
                notice: String,
                apply: @escaping (inout GroupToolsState) -> Void) async -> Bool {
        guard case .ready = phase else { return false }
        phase = .submitting(label)
        do {
            guard let message = try await API.shared.send(
                chatId: chatId,
                text: notice
            ) else {
                throw GroupToolError.sendFailed
            }
            var next = state
            apply(&next)
            if !message.id.isEmpty {
                next.processedEvents.insert(message.id)
            }
            try persist(next)
            state = next
            phase = .ready
            return true
        } catch {
            phase = .failed(
                (error as? LocalizedError)?.errorDescription
                    ?? error.localizedDescription
            )
            return false
        }
    }

    func updateLocal(_ apply: (inout GroupToolsState) -> Void) {
        guard isReady else { return }
        var next = state
        apply(&next)
        do {
            try persist(next)
            state = next
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    private func loadDisk() -> GroupToolsState {
        guard let fileURL,
              let data = try? Data(contentsOf: fileURL),
              let value = try? JSONDecoder().decode(
                  GroupToolsState.self,
                  from: data
              ) else {
            return GroupToolsState()
        }
        return value
    }

    private func persist(_ value: GroupToolsState) throws {
        guard let fileURL else { return }
        let data = try JSONEncoder().encode(value)
        try data.write(to: fileURL, options: .atomic)
    }
}

struct GroupToolScreen: View {
    let chat: Chat
    let isOwner: Bool
    let memberCount: Int
    let onOpenChat: () -> Void
    let userId: String
    let userName: String

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @StateObject private var store: GroupToolsStore
    @State private var selectedTool: GroupToolKind

    init(chat: Chat,
         tool: GroupToolKind,
         isOwner: Bool,
         memberCount: Int,
         userId: String,
         userName: String,
         onOpenChat: @escaping () -> Void) {
        self.chat = chat
        self.isOwner = isOwner
        self.memberCount = memberCount
        self.userId = userId
        self.userName = userName
        self.onOpenChat = onOpenChat
        _selectedTool = State(initialValue: tool)
        _store = StateObject(
            wrappedValue: GroupToolsStore(
                chatId: chat.id,
                userId: userId,
                userName: userName
            )
        )
    }

    private var canvas: Color {
        scheme == .dark ? Color(hex: 0x151517) : C.luminousCanvas
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(
                title: selectedTool.title,
                back: { dismiss() },
                backColor: AppSemanticColor.highlight,
                rightGlass: false
            ) {
                EmptyView()
            }

            Group {
                switch store.phase {
                case .loading:
                    VStack(spacing: 12) {
                        ProgressView()
                            .controlSize(.regular)
                            .tint(AppSemanticColor.highlight)
                        Text(Tr("正在加载…"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .failed(let message):
                    VStack(spacing: 14) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundStyle(AppSemanticColor.danger)
                        Text(UiLanguageText(message))
                            .font(.body.weight(.medium))
                            .foregroundStyle(C.label)
                            .multilineTextAlignment(.center)
                        Button(Tr("重试")) {
                            store.clearFailure()
                        }
                        .buttonStyle(XDesignPressStyle(scale: 0.96))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(AppSemanticColor.highlight)
                    }
                    .padding(28)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .ready, .submitting:
                    toolContent
                }
            }
        }
        .background(canvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
        .task {
            store.load()
        }
    }

    @ViewBuilder
    private var toolContent: some View {
        switch selectedTool {
        case .todo:
            GroupTodoView(
                store: store,
                isOwner: isOwner,
                userName: userName,
                canvas: canvas
            )
        case .solitaire:
            GroupSolitaireView(
                store: store,
                userName: userName,
                canvas: canvas
            )
        case .poll:
            GroupPollView(
                store: store,
                userName: userName,
                canvas: canvas
            )
        case .collection:
            GroupCollectionView(
                store: store,
                isOwner: isOwner,
                memberCount: memberCount,
                userName: userName,
                canvas: canvas
            )
        case .files:
            GroupFilesView(
                chat: chat,
                onOpenChat: onOpenChat,
                canvas: canvas
            )
        case .album:
            GroupAlbumView(
                chat: chat,
                store: store,
                canvas: canvas
            )
        case .live:
            GroupLiveView(
                chat: chat,
                onStart: onOpenChat,
                canvas: canvas
            )
        case .bot:
            GroupBotView(canvas: canvas) { tool in
                selectedTool = tool
            }
        }
    }
}

private struct GroupToolListChrome: ViewModifier {
    let canvas: Color

    func body(content: Content) -> some View {
        content
            .listStyle(.insetGrouped)
            .environment(\.defaultMinListRowHeight, XDesign.Hit.minimum)
            .scrollContentBackground(.hidden)
            .background(canvas.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
    }
}

private struct GroupToolEmptyRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(C.subLabel.opacity(0.7))
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(C.label)
            Text(detail)
                .font(.footnote)
                .foregroundStyle(C.subLabel)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .listRowBackground(Color.clear)
    }
}

private struct GroupToolPrimaryButton: View {
    let title: String
    let symbol: String
    let busy: Bool
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if busy {
                    ProgressView()
                        .controlSize(.small)
                        .tint(.white)
                } else {
                    Image(systemName: symbol)
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        AppSemanticColor.highlight.opacity(
                            enabled ? 1 : 0.34
                        )
                    )
            )
            .contentShape(RoundedRectangle(
                cornerRadius: 14,
                style: .continuous
            ))
        }
        .buttonStyle(XDesignPressStyle(scale: 0.985))
        .disabled(!enabled || busy)
    }
}

private struct GroupTodoView: View {
    @ObservedObject var store: GroupToolsStore
    let isOwner: Bool
    let userName: String
    let canvas: Color

    @State private var draft = ""

    private var canPublish: Bool {
        isOwner && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        List {
            Section {
                if store.state.todos.isEmpty {
                    GroupToolEmptyRow(
                        symbol: "checklist",
                        title: Tr("暂无群待办"),
                        detail: Tr("群主发布待办后，成员可以标记完成。")
                    )
                } else {
                    ForEach(store.state.todos) { item in
                        let done = item.completedBy.contains(userName)
                        Button {
                            Task { await toggle(item, done: done) }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: done
                                      ? "checkmark.circle.fill"
                                      : "circle")
                                    .font(.system(size: 22, weight: .medium))
                                    .foregroundStyle(done
                                                     ? AppSemanticColor.highlight
                                                     : C.subLabel)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.title)
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundStyle(C.label)
                                        .multilineTextAlignment(.leading)
                                    Text(
                                        "\(item.completedBy.count) "
                                        + Tr("人已完成")
                                    )
                                    .font(.footnote)
                                    .foregroundStyle(C.subLabel)
                                }
                                Spacer(minLength: 8)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(XDesignPressStyle(scale: 0.992))
                        .disabled(store.isSubmitting)
                    }
                }
            } header: {
                Text(Tr("群待办"))
            }

            Section {
                TextField(
                    Tr("输入待办内容"),
                    text: $draft,
                    axis: .vertical
                )
                .lineLimit(1...3)
                .disabled(!isOwner || store.isSubmitting)

                GroupToolPrimaryButton(
                    title: store.isSubmitting
                        ? Tr("发布中…")
                        : Tr("发布群待办"),
                    symbol: "plus.circle.fill",
                    busy: store.isSubmitting,
                    enabled: canPublish
                ) {
                    Task { await publish() }
                }
                .listRowInsets(EdgeInsets(
                    top: 6,
                    leading: 16,
                    bottom: 8,
                    trailing: 16
                ))
                .listRowBackground(Color.clear)
            } footer: {
                Text(isOwner
                     ? Tr("发布后会向群聊发送提醒，成员完成后会汇总进度。")
                     : Tr("仅群主可以发布群待办，成员可以标记完成。"))
            }
        }
        .modifier(GroupToolListChrome(canvas: canvas))
    }

    private func publish() async {
        let title = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canPublish else { return }
        SystemHaptics.selection()
        let ok = await store.submit(
            Tr("发布中…"),
            notice: "[群待办] \(title)"
        ) { state in
            let key = GroupToolWire.id("todo", title)
            if !state.todos.contains(where: { $0.id == key }) {
                state.todos.insert(
                    GroupTodoItem(id: key, title: title),
                    at: 0
                )
            }
        }
        if ok {
            draft = ""
            SystemHaptics.success()
        }
    }

    private func toggle(_ item: GroupTodoItem, done: Bool) async {
        SystemHaptics.selection()
        let notice = done
            ? "[群待办取消完成] \(item.title) · \(userName)"
            : "[群待办完成] \(item.title) · \(userName)"
        _ = await store.submit(
            Tr("更新中…"),
            notice: notice
        ) { state in
            guard let index = state.todos.firstIndex(where: { $0.id == item.id }) else {
                return
            }
            if done {
                state.todos[index].completedBy.removeAll { $0 == userName }
            } else if !state.todos[index].completedBy.contains(userName) {
                state.todos[index].completedBy.append(userName)
            }
        }
    }
}

private struct GroupSolitaireView: View {
    @ObservedObject var store: GroupToolsStore
    let userName: String
    let canvas: Color

    @State private var title = ""
    @State private var note = ""
    @State private var joinNotes: [String: String] = [:]

    private var canStart: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        List {
            Section {
                if store.state.solitaires.isEmpty {
                    GroupToolEmptyRow(
                        symbol: "link",
                        title: Tr("暂无群接龙"),
                        detail: Tr("发起接龙后，成员可以依次填写自己的内容。")
                    )
                } else {
                    ForEach(store.state.solitaires) { item in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(item.title)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(C.label)
                            if !item.note.isEmpty {
                                Text(item.note)
                                    .font(.footnote)
                                    .foregroundStyle(C.subLabel)
                            }
                            ForEach(item.entries) { entry in
                                HStack(alignment: .top, spacing: 8) {
                                    Text("\(entry.number).")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(AppSemanticColor.highlight)
                                        .monospacedDigit()
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(entry.name)
                                            .font(.system(size: 15, weight: .medium))
                                            .foregroundStyle(C.label)
                                        if !entry.note.isEmpty {
                                            Text(entry.note)
                                                .font(.footnote)
                                                .foregroundStyle(C.subLabel)
                                        }
                                    }
                                    Spacer(minLength: 0)
                                }
                            }

                            let joined = item.entries.contains { $0.name == userName }
                            if joined {
                                Label(Tr("已参与"), systemImage: "checkmark.circle.fill")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(AppSemanticColor.highlight)
                            } else {
                                TextField(
                                    Tr("补充内容（可选）"),
                                    text: Binding(
                                        get: { joinNotes[item.id] ?? "" },
                                        set: { joinNotes[item.id] = $0 }
                                    )
                                )
                                .font(.subheadline)
                                .disabled(store.isSubmitting)
                                Button {
                                    Task { await join(item) }
                                } label: {
                                    Label(
                                        store.isSubmitting
                                            ? Tr("提交中…")
                                            : Tr("参与接龙"),
                                        systemImage: "plus.circle.fill"
                                    )
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(AppSemanticColor.highlight)
                                }
                                .buttonStyle(XDesignPressStyle(scale: 0.97))
                                .disabled(store.isSubmitting)
                            }
                        }
                        .padding(.vertical, 5)
                    }
                }
            } header: {
                Text(Tr("进行中的接龙"))
            }

            Section {
                TextField(Tr("接龙标题"), text: $title)
                    .disabled(store.isSubmitting)
                TextField(
                    Tr("接龙说明（可选）"),
                    text: $note,
                    axis: .vertical
                )
                .lineLimit(1...3)
                .disabled(store.isSubmitting)

                GroupToolPrimaryButton(
                    title: store.isSubmitting
                        ? Tr("发起中…")
                        : Tr("发起群接龙"),
                    symbol: "plus.circle.fill",
                    busy: store.isSubmitting,
                    enabled: canStart
                ) {
                    Task { await start() }
                }
                .listRowInsets(EdgeInsets(
                    top: 6,
                    leading: 16,
                    bottom: 8,
                    trailing: 16
                ))
                .listRowBackground(Color.clear)
            } footer: {
                Text(Tr("发起后会自动向群聊发送接龙入口，成员按顺序参与。"))
            }
        }
        .modifier(GroupToolListChrome(canvas: canvas))
    }

    private func start() async {
        let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let detail = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canStart else { return }
        let key = GroupToolWire.id("solitaire", value)
        let first = GroupSolitaireEntry(
            id: "\(key)-1-\(userName)",
            number: 1,
            name: userName,
            note: detail
        )
        let notice = "[群接龙] \(value)\n1. \(userName)"
            + (detail.isEmpty ? "" : "：\(detail)")
        let ok = await store.submit(
            Tr("发起中…"),
            notice: notice
        ) { state in
            if !state.solitaires.contains(where: { $0.id == key }) {
                state.solitaires.insert(
                    GroupSolitaire(
                        id: key,
                        title: value,
                        note: detail,
                        entries: [first]
                    ),
                    at: 0
                )
            }
        }
        if ok {
            title = ""
            note = ""
            SystemHaptics.success()
        }
    }

    private func join(_ item: GroupSolitaire) async {
        let detail = (joinNotes[item.id] ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let nextNumber = (item.entries.map(\.number).max() ?? 0) + 1
        if item.entries.contains(where: { $0.name == userName }) { return }
        let notice = "[群接龙] \(item.title)\n\(nextNumber). \(userName)"
            + (detail.isEmpty ? "" : "：\(detail)")
        let ok = await store.submit(
            Tr("提交中…"),
            notice: notice
        ) { state in
            guard let index = state.solitaires.firstIndex(where: { $0.id == item.id }) else {
                return
            }
            let entryID = "\(item.id)-\(nextNumber)-\(userName)"
            if !state.solitaires[index].entries.contains(where: { $0.id == entryID }) {
                state.solitaires[index].entries.append(
                    GroupSolitaireEntry(
                        id: entryID,
                        number: nextNumber,
                        name: userName,
                        note: detail
                    )
                )
            }
        }
        if ok {
            joinNotes[item.id] = ""
            SystemHaptics.success()
        }
    }
}

private struct GroupPollView: View {
    @ObservedObject var store: GroupToolsStore
    let userName: String
    let canvas: Color

    @State private var question = ""
    @State private var options = ["", "", "", ""]

    private var validOptions: [String] {
        options.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var canCreate: Bool {
        !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && validOptions.count >= 2
    }

    var body: some View {
        List {
            Section {
                if store.state.polls.isEmpty {
                    GroupToolEmptyRow(
                        symbol: "chart.bar.fill",
                        title: Tr("暂无群投票"),
                        detail: Tr("发起投票后，成员可以直接选择并查看结果。")
                    )
                } else {
                    ForEach(store.state.polls) { poll in
                        pollView(poll)
                            .padding(.vertical, 6)
                    }
                }
            } header: {
                Text(Tr("群投票"))
            }

            Section {
                TextField(Tr("投票问题"), text: $question, axis: .vertical)
                    .lineLimit(1...3)
                    .disabled(store.isSubmitting)
                ForEach(options.indices, id: \.self) { index in
                    TextField(
                        "\(Tr("选项")) \(index + 1)",
                        text: $options[index]
                    )
                    .disabled(store.isSubmitting)
                }
                GroupToolPrimaryButton(
                    title: store.isSubmitting
                        ? Tr("发起中…")
                        : Tr("发起群投票"),
                    symbol: "chart.bar.fill",
                    busy: store.isSubmitting,
                    enabled: canCreate
                ) {
                    Task { await create() }
                }
                .listRowInsets(EdgeInsets(
                    top: 6,
                    leading: 16,
                    bottom: 8,
                    trailing: 16
                ))
                .listRowBackground(Color.clear)
            } footer: {
                Text(Tr("至少填写两个选项，成员只能选择一个答案。"))
            }
        }
        .modifier(GroupToolListChrome(canvas: canvas))
    }

    private func pollView(_ poll: GroupPoll) -> some View {
        let total = max(1, poll.votes.count)
        let selected = poll.votes[userName]
        return VStack(alignment: .leading, spacing: 10) {
            Text(poll.question)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(C.label)
            ForEach(poll.options) { option in
                let count = poll.votes.values.filter { $0 == option.id }.count
                let ratio = CGFloat(count) / CGFloat(total)
                Button {
                    Task { await vote(poll, option: option, current: selected) }
                } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) {
                            Image(systemName: selected == option.id
                                  ? "checkmark.circle.fill"
                                  : "circle")
                                .foregroundStyle(selected == option.id
                                                 ? AppSemanticColor.highlight
                                                 : C.subLabel)
                            Text("\(option.id). \(option.text)")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(C.label)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 6)
                            Text("\(count) \(Tr("票"))")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(C.subLabel)
                                .monospacedDigit()
                        }
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(AppSemanticColor.divider.opacity(0.55))
                                Capsule()
                                    .fill(AppSemanticColor.highlight.opacity(0.72))
                                    .frame(width: max(4, proxy.size.width * ratio))
                            }
                        }
                        .frame(height: 5)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(XDesignPressStyle(scale: 0.992))
                .disabled(store.isSubmitting)
            }
            Text(
                "\(poll.votes.count) \(Tr("人已投票"))"
            )
            .font(.caption)
            .foregroundStyle(C.subLabel)
        }
    }

    private func create() async {
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        let texts = validOptions
        guard canCreate else { return }
        let key = GroupToolWire.id("poll", q)
        let letters = ["A", "B", "C", "D"]
        let newOptions = texts.enumerated().map {
            GroupPollOption(id: letters[$0.offset], text: $0.element)
        }
        let lines = newOptions.map { "\($0.id). \($0.text)" }.joined(separator: "\n")
        let notice = "[群投票] \(q)\n\(lines)"
        let ok = await store.submit(
            Tr("发起中…"),
            notice: notice
        ) { state in
            if !state.polls.contains(where: { $0.id == key }) {
                state.polls.insert(
                    GroupPoll(id: key, question: q, options: newOptions),
                    at: 0
                )
            }
        }
        if ok {
            question = ""
            options = ["", "", "", ""]
            SystemHaptics.success()
        }
    }

    private func vote(_ poll: GroupPoll,
                      option: GroupPollOption,
                      current: String?) async {
        guard current != option.id else { return }
        SystemHaptics.selection()
        let notice = "[群投票投票] \(poll.question) · \(option.id) · \(userName)"
        let ok = await store.submit(
            Tr("提交中…"),
            notice: notice
        ) { state in
            guard let index = state.polls.firstIndex(where: { $0.id == poll.id }) else {
                return
            }
            state.polls[index].votes[userName] = option.id
        }
        if ok { SystemHaptics.success() }
    }
}

private struct GroupCollectionView: View {
    @ObservedObject var store: GroupToolsStore
    let isOwner: Bool
    let memberCount: Int
    let userName: String
    let canvas: Color

    @State private var title = ""
    @State private var amountText = ""
    @State private var participants = 2

    private var maxParticipants: Int {
        max(2, memberCount)
    }

    private var amount: Double? {
        let value = amountText
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let parsed = Double(value), parsed > 0 else { return nil }
        return parsed
    }

    private var canCreate: Bool {
        isOwner
            && !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && amount != nil
    }

    var body: some View {
        List {
            Section {
                if store.state.collections.isEmpty {
                    GroupToolEmptyRow(
                        symbol: "creditcard.fill",
                        title: Tr("暂无群收款"),
                        detail: Tr("发起 AA 收款后可以查看已付人数并提醒成员。")
                    )
                } else {
                    ForEach(store.state.collections) { item in
                        collectionView(item)
                            .padding(.vertical, 6)
                    }
                }
            } header: {
                Text(Tr("群收款"))
            }

            if isOwner {
                Section {
                    TextField(Tr("收款标题"), text: $title, axis: .vertical)
                        .lineLimit(1...3)
                        .disabled(store.isSubmitting)
                    TextField(Tr("总金额（元）"), text: $amountText)
                        .keyboardType(.decimalPad)
                        .disabled(store.isSubmitting)
                    Stepper(
                        "\(Tr("参与人数"))：\(participants) \(Tr("人"))",
                        value: $participants,
                        in: 2...maxParticipants
                    )
                    .disabled(store.isSubmitting)
                    GroupToolPrimaryButton(
                        title: store.isSubmitting
                            ? Tr("发起中…")
                            : Tr("发起群收款"),
                        symbol: "creditcard.fill",
                        busy: store.isSubmitting,
                        enabled: canCreate
                    ) {
                        Task { await create() }
                    }
                    .listRowInsets(EdgeInsets(
                        top: 6,
                        leading: 16,
                        bottom: 8,
                        trailing: 16
                    ))
                    .listRowBackground(Color.clear)
                } footer: {
                    Text(Tr("这里记录群内 AA 收款进度，并通过群消息提醒成员。"))
                }
            } else {
                Section {
                    Text(Tr("仅群主可以发起群收款，成员可以查看并提醒。"))
                        .font(.footnote)
                        .foregroundStyle(C.subLabel)
                }
            }
        }
        .modifier(GroupToolListChrome(canvas: canvas))
    }

    private func collectionView(_ item: GroupCollection) -> some View {
        let paid = min(item.participants, item.paidBy.count)
        let paidByMe = item.paidBy.contains(userName)
        let perPerson = item.total / Double(max(1, item.participants))
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(item.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(C.label)
                Spacer(minLength: 8)
                Text("¥" + String(format: "%.2f", item.total))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppSemanticColor.highlight)
                    .monospacedDigit()
            }
            Text(
                "\(paid)/\(item.participants) \(Tr("人已支付")) · "
                + "\(Tr("人均")) ¥" + String(format: "%.2f", perPerson)
            )
            .font(.footnote)
            .foregroundStyle(C.subLabel)
            GeometryReader { proxy in
                let ratio = CGFloat(paid) / CGFloat(max(1, item.participants))
                ZStack(alignment: .leading) {
                    Capsule().fill(AppSemanticColor.divider.opacity(0.55))
                    Capsule()
                        .fill(AppSemanticColor.highlight.opacity(0.75))
                        .frame(width: max(4, proxy.size.width * ratio))
                }
            }
            .frame(height: 5)
            HStack(spacing: 10) {
                if paidByMe {
                    Label(Tr("我已支付"), systemImage: "checkmark.circle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(AppSemanticColor.highlight)
                } else {
                    Button {
                        Task { await markPaid(item) }
                    } label: {
                        Label(Tr("记我已支付"), systemImage: "checkmark.circle")
                            .font(.footnote.weight(.semibold))
                    }
                    .buttonStyle(XDesignPressStyle(scale: 0.96))
                    .foregroundStyle(AppSemanticColor.highlight)
                    .disabled(store.isSubmitting)
                }
                Spacer(minLength: 0)
                if paid < item.participants {
                    Button {
                        Task { await remind(item, paid: paid) }
                    } label: {
                        Label(Tr("提醒未付款"), systemImage: "bell.badge")
                            .font(.footnote.weight(.medium))
                    }
                    .buttonStyle(XDesignPressStyle(scale: 0.96))
                    .foregroundStyle(C.subLabel)
                    .disabled(store.isSubmitting)
                }
            }
        }
    }

    private func create() async {
        let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let total = amount, canCreate else { return }
        let key = GroupToolWire.id("collection", value)
        let amountValue = String(format: "%.2f", total)
        let notice = "[群收款] \(value) · 总额 ¥\(amountValue) · \(participants)人"
        let ok = await store.submit(
            Tr("发起中…"),
            notice: notice
        ) { state in
            if !state.collections.contains(where: { $0.id == key }) {
                state.collections.insert(
                    GroupCollection(
                        id: key,
                        title: value,
                        total: total,
                        participants: participants
                    ),
                    at: 0
                )
            }
        }
        if ok {
            title = ""
            amountText = ""
            participants = min(maxParticipants, 2)
            SystemHaptics.success()
        }
    }

    private func markPaid(_ item: GroupCollection) async {
        let notice = "[群收款已付] \(item.title) · \(userName)"
        let ok = await store.submit(
            Tr("更新中…"),
            notice: notice
        ) { state in
            guard let index = state.collections.firstIndex(where: { $0.id == item.id }) else {
                return
            }
            if !state.collections[index].paidBy.contains(userName),
               state.collections[index].paidBy.count < state.collections[index].participants {
                state.collections[index].paidBy.append(userName)
            }
        }
        if ok { SystemHaptics.success() }
    }

    private func remind(_ item: GroupCollection, paid: Int) async {
        let remaining = max(0, item.participants - paid)
        let notice = "[群收款提醒] \(item.title) · "
            + Tr("还有") + " \(remaining) " + Tr("人未支付")
        let ok = await store.submit(
            Tr("发送中…"),
            notice: notice,
            apply: { _ in }
        )
        if ok { SystemHaptics.success() }
    }
}

private struct GroupFileRow: Identifiable {
    let id: String
    let name: String
    let bytes: Int
    let path: String
    let sender: String
}

private struct GroupFilesView: View {
    @EnvironmentObject private var app: AppState
    let chat: Chat
    let onOpenChat: () -> Void
    let canvas: Color

    @State private var files: [GroupFileRow] = []
    @State private var remotePreview: RemoteFilePreviewData?

    var body: some View {
        List {
            Section {
                if files.isEmpty {
                    GroupToolEmptyRow(
                        symbol: "folder.fill",
                        title: Tr("暂无群文件"),
                        detail: Tr("群里发送过的文件会自动汇总到这里。")
                    )
                } else {
                    ForEach(files) { file in
                        Button {
                            open(file)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(
                                        cornerRadius: 11,
                                        style: .continuous
                                    )
                                    .fill(GroupToolKind.files.tint.opacity(0.12))
                                    Image(systemName: fileSymbol(file.name))
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(GroupToolKind.files.tint)
                                }
                                .frame(width: 44, height: 44)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(file.name)
                                        .font(.system(size: 15.5, weight: .medium))
                                        .foregroundStyle(C.label)
                                        .lineLimit(2)
                                    Text(
                                        ByteCountFormatter.string(
                                            fromByteCount: Int64(file.bytes),
                                            countStyle: .file
                                        )
                                        + (file.sender.isEmpty ? "" : " · " + file.sender)
                                    )
                                    .font(.footnote)
                                    .foregroundStyle(C.subLabel)
                                    .lineLimit(1)
                                }
                                Spacer(minLength: 6)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(XDesignPressStyle(scale: 0.992))
                    }
                }
            } header: {
                Text(Tr("群文件"))
            }

            Section {
                Button(action: onOpenChat) {
                    Label(Tr("回到聊天发送文件"), systemImage: "plus.circle.fill")
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(AppSemanticColor.highlight)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(XDesignPressStyle(scale: 0.992))
            } footer: {
                Text(Tr("发送新文件请回到聊天，点＋选择文件。"))
            }
        }
        .modifier(GroupToolListChrome(canvas: canvas))
        .task {
            loadFiles()
        }
        .fullScreenCover(item: $remotePreview) { f in
            RemoteFilePreviewSheet(item: f)
                .environmentObject(app)
        }
    }

    private func loadFiles() {
        let messages = LocalStore.cachedChatTail(chat.id, limit: 2000)
        var rows: [GroupFileRow] = []
        for message in messages.reversed()
        where message.kindName == "file" && !message.isRecalled {
            let data = Data(message.body.utf8)
            guard let raw = try? JSONSerialization.jsonObject(with: data),
                  let object = raw as? [String: Any] else { continue }
            let name = (object["name"] as? String)
                ?? (object["fileName"] as? String)
                ?? Tr("文件")
            let bytes = (object["bytes"] as? NSNumber)?.intValue
                ?? (object["byteCount"] as? NSNumber)?.intValue
                ?? 0
            let path = (object["url"] as? String)
                ?? (object["path"] as? String)
                ?? ""
            rows.append(
                GroupFileRow(
                    id: message.id,
                    name: name,
                    bytes: bytes,
                    path: path,
                    sender: message.senderName ?? ""
                )
            )
        }
        files = rows
    }

    private func open(_ file: GroupFileRow) {
        guard !file.path.isEmpty else {
            app.show(Tr("这个文件找不到了"))
            return
        }
        remotePreview = RemoteFilePreviewData(
            name: file.name,
            path: file.path,
            bytes: file.bytes,
            favoriteTitle: "群文件",
            favoriteFrom: file.sender
        )
    }

    private func fileSymbol(_ name: String) -> String {
        let ext = (name as NSString).pathExtension.lowercased()
        switch ext {
        case "pdf": return "doc.text.fill"
        case "doc", "docx": return "doc.text.fill"
        case "xls", "xlsx", "csv": return "tablecells.fill"
        case "ppt", "pptx": return "rectangle.on.rectangle.fill"
        case "zip", "rar", "7z": return "archivebox.fill"
        case "jpg", "jpeg", "png", "heic", "webp": return "photo.fill"
        case "mp4", "mov", "m4v": return "play.rectangle.fill"
        default: return "doc.fill"
        }
    }
}

private struct LocalAlbumThumb: View {
    let name: String

    var body: some View {
        Group {
            if let data = LocalStore.read(name),
               let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Color.secondary.opacity(0.10)
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .aspectRatio(1, contentMode: .fill)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct GroupAlbumView: View {
    let chat: Chat
    @ObservedObject var store: GroupToolsStore
    let canvas: Color

    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var sharedImages: [String] = []
    @State private var importing = false

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: 6),
        count: 3
    )

    var body: some View {
        List {
            Section {
                if store.state.album.isEmpty && sharedImages.isEmpty {
                    GroupToolEmptyRow(
                        symbol: "photo.on.rectangle.angled",
                        title: Tr("暂无群相册"),
                        detail: Tr("添加照片或在群里发送图片后，会自动汇总到这里。")
                    )
                } else {
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(store.state.album, id: \.self) { name in
                            LocalAlbumThumb(name: name)
                                .frame(height: 112)
                        }
                        ForEach(sharedImages, id: \.self) { path in
                            RemoteImage(
                                path: path,
                                icon: "photo",
                                mode: .fill,
                                maxSide: 320
                            )
                            .frame(height: 112)
                            .clipShape(RoundedRectangle(
                                cornerRadius: 12,
                                style: .continuous
                            ))
                        }
                    }
                    .padding(.vertical, 6)
                }
            } header: {
                Text(Tr("群相册"))
            }

            Section {
                PhotosUI.PhotosPicker(
                    selection: $pickerItems,
                    maxSelectionCount: 9,
                    matching: .images
                ) {
                    HStack(spacing: 10) {
                        if importing {
                            ProgressView()
                                .controlSize(.small)
                                .tint(AppSemanticColor.highlight)
                        } else {
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(AppSemanticColor.highlight)
                        }
                        Text(importing ? Tr("正在添加…") : Tr("添加照片到群相册"))
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppSemanticColor.highlight)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .disabled(importing || !store.isReady)
            } footer: {
                Text(Tr("新添加的照片会先保存在这台手机上，群聊图片也会自动汇总。"))
            }
        }
        .modifier(GroupToolListChrome(canvas: canvas))
        .task {
            loadSharedImages()
        }
        .onChange(of: pickerItems) { items in
            guard !items.isEmpty else { return }
            Task { await importPhotos(items) }
        }
    }

    private func loadSharedImages() {
        let messages = LocalStore.cachedChatTail(chat.id, limit: 1500)
        var seen = Set<String>()
        sharedImages = messages.compactMap { message in
            guard ["image", "images"].contains(message.kindName),
                  !message.isRecalled else { return nil }
            let path = message.imagePath
            guard !path.isEmpty, seen.insert(path).inserted else { return nil }
            return path
        }
    }

    private func importPhotos(_ items: [PhotosPickerItem]) async {
        importing = true
        var names: [String] = []
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let stored = await LocalStore.stageNoteImage(image) else {
                continue
            }
            names.append(stored.name)
        }
        if !names.isEmpty {
            store.updateLocal { state in
                for name in names where !state.album.contains(name) {
                    state.album.insert(name, at: 0)
                }
            }
            SystemHaptics.success()
        }
        pickerItems = []
        importing = false
    }
}

private struct GroupLiveView: View {
    let chat: Chat
    let onStart: () -> Void
    let canvas: Color

    var body: some View {
        List {
            Section {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(AppSemanticColor.highlight.opacity(0.12))
                            .frame(width: 86, height: 86)
                        Image(systemName: "dot.radiowaves.left.and.right")
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(AppSemanticColor.highlight)
                    }
                    Text(Tr("发起群直播"))
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(C.label)
                    Text(Tr("使用群视频连接全群成员，适合活动、教学和临时协作。"))
                        .font(.subheadline)
                        .foregroundStyle(C.subLabel)
                        .multilineTextAlignment(.center)
                    GroupToolPrimaryButton(
                        title: Tr("开始群直播"),
                        symbol: "video.fill",
                        busy: false,
                        enabled: true
                    ) {
                        SystemHaptics.selection()
                        CallCenter.shared.startGroupCall(
                            chatId: chat.id,
                            title: chat.name,
                            video: true
                        )
                        onStart()
                    }
                    .listRowInsets(EdgeInsets())
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .listRowBackground(Color.clear)
            }

            Section {
                Label(Tr("群成员可以直接接听并进入直播"), systemImage: "person.3.fill")
                Label(Tr("弱网时自动切换语音继续连接"), systemImage: "wifi")
                Label(Tr("退出后可从群聊重新进入"), systemImage: "arrow.uturn.backward.circle")
            } header: {
                Text(Tr("直播说明"))
            }
        }
        .modifier(GroupToolListChrome(canvas: canvas))
    }
}

private struct GroupBotView: View {
    let canvas: Color
    let onSelect: (GroupToolKind) -> Void

    var body: some View {
        List {
            Section {
                assistantRow(
                    tool: .solitaire,
                    title: Tr("接龙助手"),
                    detail: Tr("快速发起群接龙并汇总参与者")
                )
                assistantRow(
                    tool: .poll,
                    title: Tr("投票助手"),
                    detail: Tr("发起单选投票并实时查看票数")
                )
                assistantRow(
                    tool: .todo,
                    title: Tr("待办助手"),
                    detail: Tr("发布群待办并跟踪完成进度")
                )
            } header: {
                Text(Tr("群机器人"))
            } footer: {
                Text(Tr("星言群助手与群工具共用同一套状态，不会重复发送或漏记。"))
            }
        }
        .modifier(GroupToolListChrome(canvas: canvas))
    }

    private func assistantRow(tool: GroupToolKind,
                              title: String,
                              detail: String) -> some View {
        Button {
            SystemHaptics.selection()
            onSelect(tool)
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(tool.tint.opacity(0.12))
                    Image(systemName: tool.symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(tool.tint)
                }
                .frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(C.label)
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(C.subLabel)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.992))
    }
}
