import SwiftUI

private struct GroupMembersPageResult {
    var members: [User]
    var ownerId: String
    var createdAt: String
    var memberCount: Int
    var nextCursor: Int
    var hasMore: Bool
}

private struct GroupInfoSyncSnapshot: Equatable {
    var pinned = false
    var muted = false
    var muteAll = false
    var announce = ""
    var memberCount = 0

    init(chat: Chat) {
        pinned = chat.pinned == true
        muted = chat.muted == true
        muteAll = chat.muteAll == true
        announce = (chat.announce ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        memberCount = chat.memberCount ?? 0
    }

    mutating func merge(_ chat: Chat,
                        excluding pending: Set<String> = []) {
        if !pending.contains("pin") {
            pinned = chat.pinned == true
        }
        if !pending.contains("muted") {
            muted = chat.muted == true
        }
        if !pending.contains("muteAll") {
            muteAll = chat.muteAll == true
        }
        if !pending.contains("announce") {
            announce = (chat.announce ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let membersPending = pending.contains {
            $0.hasPrefix("kick:")
        }
        if !membersPending, let count = chat.memberCount, count > 0 {
            memberCount = count
        }
    }
}

private enum GroupInfoSyncPhase: Equatable {
    case cached
    case syncing(generation: Int)
    case synced
    case degraded(message: String, generation: Int)
}

private enum GroupInfoSyncEvent {
    case seed(Chat)
    case remote(Chat)
    case members(Int)
    case begin
    case succeed(Int)
    case fail(Int, String)
    case pinned(Bool)
    case muted(Bool)
    case muteAll(Bool)
    case announce(String)
}

private struct GroupInfoSyncState: Equatable {
    var snapshot: GroupInfoSyncSnapshot
    var phase: GroupInfoSyncPhase
    var generation = 0
    var operationGeneration = 0
    var pendingOperations: [String: Int] = [:]

    static func seeded(_ chat: Chat) -> GroupInfoSyncState {
        GroupInfoSyncState(
            snapshot: GroupInfoSyncSnapshot(chat: chat),
            phase: .cached
        )
    }

    @discardableResult
    mutating func reduce(_ event: GroupInfoSyncEvent) -> Bool {
        let previousCount = snapshot.memberCount
        switch event {
        case .seed(let chat):
            snapshot.merge(chat)
        case .remote(let chat):
            snapshot.merge(
                chat,
                excluding: Set(pendingOperations.keys)
            )
        case .members(let count):
            snapshot.memberCount = max(0, count)
            phase = .synced
        case .begin:
            generation += 1
            phase = .syncing(generation: generation)
        case .succeed(let token):
            guard token == generation else { return false }
            phase = .synced
        case .fail(let token, let message):
            guard token == generation else { return false }
            phase = .degraded(message: message, generation: token)
        case .pinned(let value):
            snapshot.pinned = value
        case .muted(let value):
            snapshot.muted = value
        case .muteAll(let value):
            snapshot.muteAll = value
        case .announce(let value):
            snapshot.announce = value
        }
        return snapshot.memberCount != previousCount
    }

    mutating func beginOperation(_ name: String) -> Int {
        operationGeneration += 1
        pendingOperations[name] = operationGeneration
        return operationGeneration
    }

    mutating func finishOperation(_ name: String, token: Int) {
        guard pendingOperations[name] == token else { return }
        pendingOperations.removeValue(forKey: name)
    }

    func isPending(_ name: String, token: Int? = nil) -> Bool {
        guard let current = pendingOperations[name] else { return false }
        guard let token else { return true }
        return current == token
    }
}

struct GroupInfoView: View {
    private enum InlineField: Hashable {
        case groupName
        case alias
    }

    @ObservedObject private var lang = LangStore.shared
    let chat: Chat
    var onExitChat: () -> Void = {}

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var members: [User] = []
    @State private var syncState: GroupInfoSyncState
    @State private var memberNextCursor = 0
    @State private var membersHasMore = false
    @State private var ownerId = ""
    @State private var createdAt = ""
    @State private var loading = true
    @State private var saving = false
    @State private var showAnnounce = false
    @State private var announceDraft = ""
    @State private var showRename = false
    @State private var nameDraft = ""
    @State private var showSearch = false
    @State private var showAllMembers = false
    @State private var showComplaint = false
    @State private var activeGroupTool: GroupToolKind?

    @State private var showChatBackground = false
    @State private var showQR = false

    @State private var showAdd = false
    @State private var removing = false

    @State private var showAlias = false
    @State private var aliasDraft = ""
    @State private var aliasTarget: User?
    @State private var aliasTitle = "设置群昵称"
    @FocusState private var inlineField: InlineField?

    @State private var cardUser: User?

    init(chat: Chat, onExitChat: @escaping () -> Void = {}) {
        self.chat = chat
        self.onExitChat = onExitChat
        _syncState = State(initialValue: .seeded(chat))
    }

    private var snapshot: GroupInfoSyncSnapshot { syncState.snapshot }

    private var pinned: Bool {
        get { snapshot.pinned }
        nonmutating set { syncState.reduce(.pinned(newValue)) }
    }

    private var muted: Bool {
        get { snapshot.muted }
        nonmutating set { syncState.reduce(.muted(newValue)) }
    }

    private var muteAll: Bool {
        get { snapshot.muteAll }
        nonmutating set { syncState.reduce(.muteAll(newValue)) }
    }

    private var announce: String {
        get { snapshot.announce }
        nonmutating set { syncState.reduce(.announce(newValue)) }
    }

    private var announcementHistory: [String] {
        guard !announce.isEmpty else { return [] }
        var seen = Set<String>()
        let records = (liveChat.announces ?? []).sorted {
            ($0.createdAt ?? "") > ($1.createdAt ?? "")
        }
        return ([announce] + records.map(\.text)).compactMap { raw in
            let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty, seen.insert(value).inserted else {
                return nil
            }
            return value
        }
    }

    private var memberCount: Int {
        get { snapshot.memberCount }
        nonmutating set { syncState.reduce(.members(newValue)) }
    }

    private var liveChat: Chat {
        app.chats.first { $0.id == chat.id } ?? chat
    }

    private var isOwner: Bool { !ownerId.isEmpty && ownerId == app.me?.id }

    private var myAlias: String {
        members.first(where: { $0.id == app.me?.id })?.alias ?? ""
    }

    private let gridColumns = Array(
        repeating: GridItem(.flexible(minimum: 0), spacing: 4, alignment: .top),
        count: 5
    )

    private var ownerName: String {
        if let u = members.first(where: { $0.id == ownerId }) { return u.name }
        return "群主"
    }

    private var groupToolUserName: String {
        let name = (app.me?.name ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { return name }
        let username = (app.me?.username ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return username.isEmpty ? Tr("我") : username
    }

    private var createdText: String {
        guard createdAt.count >= 10 else { return "" }
        let y = createdAt.prefix(4)
        let m = createdAt.dropFirst(5).prefix(2)
        let d = createdAt.dropFirst(8).prefix(2)
        return "\(Int(y) ?? 0)年\(Int(m) ?? 0)月\(Int(d) ?? 0)日"
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("聊天信息"), back: { dismiss() })

            NativeStaticList(items: groupInfoNativeItems,
                             signature: { $0.signature }) { item in
                groupInfoNativeRow(item)
                    .environmentObject(app)
                    .environment(\.chatInfoCardTone, .group)
            }
        }
        .background(C.pageBg.ignoresSafeArea())
        .environment(\.chatInfoCardTone, .group)
        .toolbar(.hidden, for: .navigationBar)
        .background(NativeInteractivePopEnabler().frame(width: 0, height: 0))
        .hidesTabBar()
        .onAppear {
            CrashCatcher.markStep("三点", "群聊信息页出现 \(chat.id)")
        }
        .onDisappear {
            CrashCatcher.clearStep()
        }
        .task {

            let live = app.chats.first { $0.id == chat.id } ?? chat
            syncLiveGroupState(live)
            await loadInitialMembers()
            nameDraft = liveChat.name
            aliasDraft = myAlias
            loading = false
        }
        .onChange(of: liveChat) { live in
            syncLiveGroupState(live)
            if inlineField != .groupName {
                nameDraft = live.name
            }
            if inlineField != .alias {
                aliasDraft = myAlias
            }
        }

        .navigationDestination(isPresented: $showAnnounce) { announceEditor }
        .sheet(isPresented: $showAlias) { aliasEditor }

        .navigationDestination(isPresented: Binding(
            get: { cardUser != nil },
            set: { if !$0 { cardUser = nil } }
        )) {
            if let u = cardUser {
                ContactCardView(user: u,
                                onOpenChat: { _ in cardUser = nil },
                                onOpenMoments: { _ in cardUser = nil })
                    .environmentObject(app)
            }
        }
        .navigationDestination(isPresented: $showSearch) { ChatSearchView(chat: chat) }
        .fullScreenCover(isPresented: $showChatBackground) {
            NavigationStack {
                ChatBackgroundSheet(chatId: chat.id, modal: true)
                    .environmentObject(app)
            }
        }
        .sheet(isPresented: $showComplaint) {
            GroupComplaintView(chatId: chat.id, groupName: liveChat.name)
                .environmentObject(app)
        }
        .navigationDestination(isPresented: $showQR) { GroupQRView(chat: liveChat) }
        .navigationDestination(isPresented: Binding(
            get: { activeGroupTool != nil },
            set: { if !$0 { activeGroupTool = nil } }
        )) {
            if let tool = activeGroupTool {
                GroupToolScreen(
                    chat: liveChat,
                    tool: tool,
                    isOwner: isOwner,
                    memberCount: max(memberCount, members.count),
                    userId: app.me?.id ?? "",
                    userName: groupToolUserName,
                    onOpenChat: { dismiss() }
                )
                .environmentObject(app)
            }
        }
        .navigationDestination(isPresented: $showAdd) {
            GroupAddMembersView(chat: chat, existing: members.map { $0.id }) { names in
                app.show(names.isEmpty
                    ? Tr("没有可邀请的好友")
                    : (Tr("已发送群邀请：") + names.joined(separator: "、")))
                Task { await app.loadChats() }
            }
        }
        .navigationDestination(isPresented: $showAllMembers) {
            GroupMembersPage(chat: chat,
                             initialMembers: members,
                             initialNextCursor: memberNextCursor,
                             initialHasMore: membersHasMore,
                             totalMembers: max(memberCount, members.count),
                             ownerId: ownerId)
                .environmentObject(app)
        }
        .onReceive(NotificationCenter.default.publisher(for: ChatSearchJump.didRequest)) { note in
            guard let target = ChatSearchJump.destination(from: note),
                  target.chatId == chat.id else { return }
            showSearch = false
            dismiss()
        }

    }

    private func loadInitialMembers() async {
        syncState.reduce(.begin)
        let generation = syncState.generation
        let cachedMembers = (chat.memberIds ?? []).compactMap {
            app.contact(for: $0)
        }
        if !cachedMembers.isEmpty {
            members = cachedMembers
            _ = syncState.reduce(.members(
                max(chat.memberCount ?? 0, cachedMembers.count)
            ))
        }
        loading = members.isEmpty

        let page = await memberPageWithTimeout(seconds: 5)
        if let page {
            members = page.members
            _ = syncState.reduce(.members(page.memberCount))
            memberNextCursor = page.nextCursor
            membersHasMore = page.hasMore
            ownerId = page.ownerId
            createdAt = page.createdAt
            loading = false
            syncState.reduce(.succeed(generation))
            return
        }

        // The legacy endpoint has no pagination query and can still recover the
        // first member set when a proxy/server path rejects the cursor form.
        loading = false
        if let legacy = try? await API.shared.chatMembers(chatId: chat.id) {
            members = legacy.members
            _ = syncState.reduce(.members(
                max(members.count, chat.memberCount ?? 0)
            ))
            ownerId = legacy.ownerId
            createdAt = legacy.createdAt
            membersHasMore = false
            syncState.reduce(.succeed(generation))
        } else {
            syncState.reduce(.fail(generation, Tr("群成员同步失败")))
        }
    }

    private func syncLiveGroupState(_ live: Chat) {
        let countChanged = syncState.reduce(.remote(live))
        if !syncState.isPending("announce") {
            let effective = app.effectiveGroupAnnouncement(
                chatId: chat.id,
                fallback: live.announce
            )
            if syncState.snapshot.announce != effective {
                syncState.reduce(.announce(effective))
            }
        }
        if !showRename {
            nameDraft = live.name
        }
        if countChanged, !loading, !removing {
            Task { await loadInitialMembers() }
        }
    }

    private func memberPageWithTimeout(seconds: Double) async -> GroupMembersPageResult? {
        await withTaskGroup(of: GroupMembersPageResult?.self) { group in
            group.addTask {
                guard let r = try? await API.shared.chatMembersPage(
                    chatId: chat.id,
                    limit: 100,
                    cursor: 0
                ) else { return nil }
                return GroupMembersPageResult(
                    members: r.members,
                    ownerId: r.ownerId,
                    createdAt: r.createdAt,
                    memberCount: r.memberCount,
                    nextCursor: r.nextCursor,
                    hasMore: r.hasMore
                )
            }
            group.addTask {
                try? await Task.sleep(
                    nanoseconds: UInt64(max(0.1, seconds) * 1_000_000_000)
                )
                return nil
            }
            let result = await group.next() ?? nil
            group.cancelAll()
            return result
        }
    }

    private func muteMember(_ target: User) {
        setMemberMute(target, muted: true)
    }

    private func setMemberMute(_ target: User, muted: Bool) {
        Task {
            if let err = await API.shared.setMemberMuted(
                chatId: chat.id,
                userId: target.id,
                muted: muted
            ) {
                app.show(err)
            } else {
                app.show(
                    muted
                        ? Tr("已禁言") + target.name
                        : Tr("已解除禁言") + target.name
                )
            }
        }
    }

    private func chatAnnounceFromList() -> String {
        app.effectiveGroupAnnouncement(
            chatId: chat.id,
            fallback: liveChat.announce
        )
    }

    private var announceEditor: some View {
        GroupAnnounceView(
            text: Binding(
                get: { announce },
                set: { announce = $0 }
            ),
            announcements: announcementHistory,
            groupName: liveChat.name,
            editable: isOwner,
            onSave: { value in
                announceDraft = value
                saveAnnounce(value)
            },
            onDelete: {
                deleteAnnounce()
            }
        )
    }

    private var renameEditor: some View {
        editorSheet(title: "修改群名称",
                    icon: "pencil", colors: PanelTint.blue,
                    placeholder: "群名称（最多 30 字）",
                    hint: "群名会显示在所有成员的会话列表里",
                    limit: 30, singleLine: true,
                    text: $nameDraft, editable: true) {
            saveName()
        }
    }

    private var aliasEditor: some View {
        editorSheet(title: aliasTitle,
                    icon: "character.cursor.ibeam", colors: PanelTint.purple,
                    placeholder: "最多 16 个字",
                    hint: "群昵称只在这个群里显示；留空就是取消",
                    limit: 16, singleLine: true,
                    text: $aliasDraft, editable: true) {
            saveAlias()
        }
    }

    private func editAlias(_ target: User?) {
        aliasTarget = target
        aliasTitle = (target == nil || target?.id == app.me?.id)
            ? Tr("我在本群的昵称") : Tr("设置群昵称")
        aliasDraft = target?.alias ?? members.first(where: { $0.id == app.me?.id })?.alias ?? ""
        showAlias = true
    }

    private func saveAlias() {
        let target = aliasTarget?.id ?? (app.me?.id ?? "")
        let text = aliasDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if target == app.me?.id, text == myAlias {
            inlineField = nil
            return
        }
        Task {
            let ok = await API.shared.setGroupAlias(chatId: chat.id, userId: target, alias: text)
            showAlias = false
            inlineField = nil
            guard ok else { app.show(Tr("没保存上，再试一次")); return }

            if let i = members.firstIndex(where: { $0.id == target }) { members[i].alias = text }
            app.show(text.isEmpty ? Tr("群昵称已取消") : Tr("群昵称已设置"))
        }
    }

    private func editorSheet(title: String, icon: String, colors: [Color],
                             placeholder: String, hint: String, limit: Int,
                             singleLine: Bool,
                             text: Binding<String>, editable: Bool,
                             onSave: @escaping () -> Void) -> some View {
        let count = text.wrappedValue.count
        let over = count > limit
        return VStack(spacing: 0) {
            NavBar(title: title, back: { closeEditors() }) {
                if editable {
                    Button { onSave() } label: {
                        Text(Tr("保存"))
                            .font(pf(14.5, .medium))
                            .foregroundColor(.white)
                            .padding(.horizontal, 15)
                            .frame(height: 32)
                            .background(Capsule().fill(over
                                ? AnyShapeStyle(C.subLabel.opacity(0.5))
                                : AnyShapeStyle(LinearGradient(colors: PanelTint.green,
                                                                startPoint: .topLeading,
                                                                endPoint: .bottomTrailing))))
                            .padding(.trailing, 14)
                    }
                    .buttonStyle(MenuPressStyle())
                    .disabled(over)
                }
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    PanelCard(solid: true) {

                        HStack(spacing: 11) {
                            PanelIcon(symbol: icon, colors: colors)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(title)
                                    .font(pf(16, .medium))
                                    .foregroundColor(C.label)
                                Text(hint)
                                    .font(pf(12))
                                    .foregroundColor(C.subLabel)
                                    .lineLimit(2)
                            }
                            Spacer(minLength: 8)
                            Text("\(count)/\(limit)")
                                .font(pf(12.5, .medium))
                                .foregroundColor(over ? C.red : C.subLabel)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)

                        PanelDivider()

                        if singleLine {
                            ZStack(alignment: .leading) {
                                if text.wrappedValue.isEmpty {
                                    Text(placeholder)
                                        .font(pf(16))
                                        .foregroundColor(C.subLabel.opacity(0.8))
                                }
                                TextField("", text: text)
                                    .font(pf(16))
                                    .foregroundColor(C.label)
                                    .disabled(!editable)
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 58)
                        } else {
                            ZStack(alignment: .topLeading) {
                                if text.wrappedValue.isEmpty {
                                    Text(placeholder)
                                        .font(pf(15))
                                        .foregroundColor(C.subLabel.opacity(0.8))
                                        .padding(.horizontal, 16)
                                        .padding(.top, 14)
                                }
                                TextEditor(text: text)
                                    .font(pf(15))
                                    .scrollContentBackground(.hidden)
                                    .padding(.horizontal, 11)
                                    .padding(.top, 6)
                                    .disabled(!editable)
                            }
                            .frame(height: 168)
                        }
                    }

                    if !editable {
                        Text(Tr("你不是群主，这里只能看。"))
                            .font(pf(12))
                            .foregroundColor(C.subLabel)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 6)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .padding(.bottom, 30)
            }
        }
        .background(C.pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { closeEditors() }
    }

    private func closeEditors() {
        showAnnounce = false
        showRename = false
        showAlias = false
    }

    private func saveAnnounce(_ submitted: String? = nil) {
        let text = (submitted ?? announceDraft)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { app.show(Tr("群公告不能为空")); return }
        guard !syncState.isPending("announce") else { return }

        let previous = announce
        let token = syncState.beginOperation("announce")
        announce = text
        app.applyChatAnnouncementLocally(chatId: chat.id, announce: text)
        Task {
            let result = await API.shared.publishChatAnnouncement(
                chatId: chat.id,
                text: text,
                fallbackName: liveChat.name
            )
            if let err = result.error {
                if syncState.isPending("announce", token: token) {
                    syncState.finishOperation("announce", token: token)
                    announce = previous
                    app.applyChatAnnouncementLocally(
                        chatId: chat.id,
                        announce: previous
                    )
                }
                app.show(err)
                return
            }
            if let record = result.announcement {
                app.recordChatAnnouncementLocally(
                    chatId: chat.id,
                    announcement: record
                )
            }
            do {
                _ = try await API.shared.send(
                    chatId: chat.id,
                    kind: "announce",
                    content: text
                )
                await app.loadChats()
                if syncState.isPending("announce", token: token) {
                    syncState.finishOperation("announce", token: token)
                }
                app.show(Tr("群公告已发布"))
            } catch {
                await app.loadChats()
                if syncState.isPending("announce", token: token) {
                    syncState.finishOperation("announce", token: token)
                }
                app.show((error as? APIError)?.errorDescription
                         ?? Tr("群公告已保存，但群消息发送失败"))
            }
        }
    }

    private func deleteAnnounce() {
        guard !syncState.isPending("announce") else { return }
        let previous = announce
        let token = syncState.beginOperation("announce")
        announce = ""
        app.applyChatAnnouncementLocally(chatId: chat.id, announce: "")
        Task {
            if let err = await API.shared.updateChatInfo(chatId: chat.id, name: liveChat.name, announce: "") {
                if syncState.isPending("announce", token: token) {
                    syncState.finishOperation("announce", token: token)
                    announce = previous
                    app.applyChatAnnouncementLocally(
                        chatId: chat.id,
                        announce: previous
                    )
                }
                app.show(err)
                return
            }
            await app.loadChats()
            if syncState.isPending("announce", token: token) {
                syncState.finishOperation("announce", token: token)
            }
            app.show(Tr("群公告已删除"))
        }
    }

    private func saveName() {
        let n = nameDraft.trimmingCharacters(in: .whitespaces)
        if n.isEmpty { app.show(Tr("群名称不能为空")); return }
        if n == liveChat.name {
            inlineField = nil
            return
        }
        guard !syncState.isPending("name") else { return }
        let token = syncState.beginOperation("name")
        guard let operation = app.beginGroupNameChange(
            chatId: chat.id,
            name: n
        ) else {
            syncState.finishOperation("name", token: token)
            return
        }
        /* 先原子提交到本地会话状态，再异步确认服务端；旧分片回包由
           GroupNameSyncState 挡住，不会把新群名盖回旧值。 */
        showRename = false
        inlineField = nil
        nameDraft = n
        Task {
            let result = await API.shared.updateChatInfoName(
                chatId: chat.id,
                name: n,
                announce: announce
            )
            app.finishGroupNameChange(
                operation,
                serverName: result.error == nil
                    ? (result.name ?? n)
                    : nil
            )
            if syncState.isPending("name", token: token) {
                syncState.finishOperation("name", token: token)
            }
            if let err = result.error {
                app.show(err)
            } else {
                app.show(Tr("群名称已修改"))
            }
        }
    }

    private func clearHistory() {
        Task {
            if let err = await API.shared.clearChat(chatId: chat.id) {
                app.show(err)
            } else {
                app.forgetChatHistory(chat.id)
                app.show(Tr("聊天记录已清空"))
            }
        }
    }

    private func quitGroup() {
        let wasOwner = isOwner
        NotificationCenter.default.post(
            name: .chrisChatUnavailable,
            object: chat.id,
            userInfo: ["clearPending": false]
        )
        app.terminateGroupLocally(
            chat.id,
            operation: wasOwner ? "dismiss" : "leave"
        )
        dismiss()
        onExitChat()
        app.show(wasOwner ? Tr("正在解散群聊…") : Tr("正在退出群聊…"))
        Task {
            let err = wasOwner ? await API.shared.dismissGroup(chatId: chat.id)
                               : await API.shared.leaveGroup(chatId: chat.id)
            if let err = err {
                app.show(err + "；" + Tr(wasOwner
                    ? "已在本机解散"
                    : "已在本机退出"))
            } else {
                LocalPersistence.saveOutbox(chat.id, [])
                app.markChatVisibilitySynced(chat.id)
                NotificationCenter.default.post(
                    name: .chrisChatUnavailable,
                    object: chat.id,
                    userInfo: ["clearPending": true]
                )
                await app.loadChats()
                app.show(wasOwner ? "群已解散" : "已退出群聊")
            }
        }
    }

    private func deleteChat() {
        ChatDraftStore.shared.clear(chat.id)
        let through = app.beginChatDeletionLocally(chat)
        dismiss()
        onExitChat()
        app.show(Tr("正在删除…"))
        Task {
            if let err = await API.shared.deleteChat(
                chatId: chat.id,
                through: through
            ) {
                app.show(err + "；" + Tr("已在本机删除"))
                return
            }
            app.markChatVisibilitySynced(chat.id)
            await app.loadChats()
            app.show(Tr("已删除该聊天"))
        }
    }

    private func kick(_ target: User) {
        guard !removing else { return }
        let previousIndex = members.firstIndex { $0.id == target.id }
        let previousCount = snapshot.memberCount
        let token = syncState.beginOperation("kick:\(target.id)")
        removing = true
        members.removeAll { $0.id == target.id }
        syncState.reduce(.members(max(0, previousCount - 1)))
        Task { @MainActor in
            let error = await API.shared.kickMember(
                chatId: chat.id,
                userId: target.id
            )
            if let err = error {
                if let previousIndex,
                   !members.contains(where: { $0.id == target.id }) {
                    members.insert(
                        target,
                        at: min(previousIndex, members.count)
                    )
                }
                syncState.reduce(.members(previousCount))
                syncState.finishOperation("kick:\(target.id)", token: token)
                removing = false
                app.show(err)
            } else {
                app.applyGroupMemberRemovalLocally(
                    chatId: chat.id,
                    userId: target.id
                )
                app.show("已把 \(target.name) 移出群聊")
                if let r = try? await API.shared.chatMembers(chatId: chat.id) {
                    members = r.members
                    syncState.reduce(.members(r.members.count))
                }
                syncState.finishOperation("kick:\(target.id)", token: token)
                removing = false
                await app.loadChats()
            }
        }
    }

    private var groupInfoNativeItems: [NativeStaticItem] {
        let memberKey = members.map {
            "\($0.id):\($0.alias ?? ""):\($0.avatarPath):\($0.qqLevel ?? 0):\($0.online == true ? 1 : 0)"
        }.joined(separator: "|")
        return [
            NativeStaticItem(
                id: "hero",
                signature: [
                    liveChat.name,
                    liveChat.avatar ?? "",
                    memberKey,
                    createdText,
                    "\(loading)",
                    "\(removing)",
                    "\(isOwner)",
                    ownerId
                ].joined(separator: "|")
            ),
            NativeStaticItem(id: "settings-title", signature: Tr("群聊设置") + Lang.code),
            NativeStaticItem(
                id: "info",
                signature: "\(liveChat.name)|\(announce)|\(myAlias)|\(ownerName)"
            ),
            NativeStaticItem(id: "chat-settings-title", signature: Tr("聊天设置") + Lang.code),
            NativeStaticItem(
                id: "switches",
                signature: "\(pinned)-\(muteAll)-\(muted)-\(isOwner)"
            ),
            NativeStaticItem(id: "tools-title", signature: Tr("群工具") + Lang.code),
            NativeStaticItem(
                id: "tools",
                signature: "\(chat.id)-\(isOwner)-\(memberCount)-\(Lang.code)"
            ),
            NativeStaticItem(id: "actions-title", signature: Tr("操作")),
            NativeStaticItem(id: "danger", signature: "\(isOwner)")
        ]
    }

    @ViewBuilder
    private func groupInfoNativeRow(_ item: NativeStaticItem) -> some View {
        switch item.id {
        case "hero":
            groupImmersiveHero
                .padding(.horizontal, ChatInfoLayout.pageInset)
                .padding(.top, 8)
        case "settings-title":
            ChatInfoSectionTitle(index: "01", text: Tr("群聊设置"))
                .padding(.horizontal, ChatInfoLayout.pageInset)
        case "info":
            infoCard.padding(.horizontal, ChatInfoLayout.pageInset)
        case "chat-settings-title":
            ChatInfoSectionTitle(index: "02", text: Tr("聊天设置"))
                .padding(.horizontal, ChatInfoLayout.pageInset)
        case "switches":
            switchCard.padding(.horizontal, ChatInfoLayout.pageInset)
        case "tools-title":
            ChatInfoSectionTitle(index: "03", text: Tr("群工具"))
                .padding(.horizontal, ChatInfoLayout.pageInset)
        case "tools":
            groupToolCard.padding(.horizontal, ChatInfoLayout.pageInset)
        case "actions-title":
            ChatInfoSectionTitle(index: "04", text: Tr("操作"))
                .padding(.horizontal, ChatInfoLayout.pageInset)
        case "danger":
            VStack(spacing: 0) {
                dangerCard
                Color.clear.frame(height: 30)
            }
            .padding(.horizontal, ChatInfoLayout.pageInset)
        default:
            EmptyView()
        }
    }

    private var groupImmersiveHero: some View {
        VStack(spacing: 0) {
            headCard
                .padding(.horizontal, ChatInfoLayout.contentInset)
                .padding(.top, 16)
                .padding(.bottom, 14)

            HairLine(inset: ChatInfoLayout.contentInset)

            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("02")
                        .font(.system(size: 10, weight: .semibold,
                                      design: .monospaced))
                        .tracking(0.6)
                        .foregroundColor(C.subLabel.opacity(0.54))
                    Text(Tr("群成员"))
                        .font(pf(13, .semibold))
                        .foregroundColor(C.label.opacity(0.90))
                    Text("\(max(memberCount, members.count))")
                        .font(.system(size: 10.5, weight: .semibold,
                                      design: .monospaced))
                        .monospacedDigit()
                        .foregroundColor(C.subLabel)
                        .padding(.horizontal, 7)
                        .frame(height: 20)
                        .background(
                            Capsule().fill(Color.primary.opacity(0.045))
                        )
                        .overlay {
                            Capsule().stroke(
                                C.hairline.opacity(0.55),
                                lineWidth: 0.5
                            )
                        }
                    Spacer(minLength: 0)
                    if isOwner {
                        ChatInfoTextButton(
                            title: Tr(removing ? "完成" : "管理"),
                            color: removing ? C.green : C.subLabel
                        ) {
                            withAnimation(.easeOut(duration: 0.15)) {
                                removing.toggle()
                            }
                        }
                    }
                }
                .padding(.horizontal, ChatInfoLayout.contentInset)
                .padding(.top, 14)
                .padding(.bottom, 4)

                memberCard
            }
            .padding(.bottom, 8)
        }
        .background {
            InfoConsoleSurface()
        }
        .shadow(
            color: Color.black.opacity(0.07),
            radius: 16,
            y: 7
        )
    }

    private var headCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                InfoSignalAvatar(
                    size: ChatInfoLayout.heroAvatarSize,
                    radius: ChatInfoLayout.heroAvatarRadius,
                    online: groupHasOnlineMember
                ) {
                    let avatarPath = (chat.avatar ?? "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    if avatarPath.isEmpty
                        || avatarPath.contains("/uploads/group-") {
                        GroupAvatarMosaic(
                            chatId: chat.id,
                            memberIds: chat.memberIds ?? members.map(\.id),
                            size: ChatInfoLayout.heroAvatarSize,
                            radius: ChatInfoLayout.heroAvatarRadius
                        )
                    } else {
                        Avatar(
                            path: avatarPath,
                            size: ChatInfoLayout.heroAvatarSize,
                            radius: ChatInfoLayout.heroAvatarRadius,
                            group: true
                        )
                    }
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text(liveChat.name)
                        .font(pf(21, .semibold))
                        .foregroundColor(C.label)
                        .lineLimit(2)

                    Text(memberLine)
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                        .monospacedDigit()
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                Button {
                    showQR = true
                } label: {
                    Image(systemName: "qrcode")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(C.label)
                        .frame(width: 38, height: 38)
                        .background(Color.primary.opacity(0.055), in: Circle())
                        .overlay {
                            Circle().stroke(
                                C.hairline.opacity(0.55),
                                lineWidth: 0.55
                            )
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(MenuPressStyle())
                .accessibilityLabel(Tr("群二维码"))
            }

            HStack(spacing: 8) {
                InfoConsoleButton(
                    symbol: "megaphone.fill",
                    title: Tr("群公告")
                ) {
                    announceDraft = announce
                    showAnnounce = true
                }
                InfoConsoleButton(
                    symbol: "phone.fill",
                    title: Tr("语音通话")
                ) {
                    CallCenter.shared.startGroupCall(
                        chatId: chat.id,
                        title: liveChat.name
                    )
                    dismiss()
                }
                InfoConsoleButton(
                    symbol: "video.fill",
                    title: Tr("视频通话")
                ) {
                    CallCenter.shared.startGroupCall(
                        chatId: chat.id,
                        title: liveChat.name,
                        video: true
                    )
                    dismiss()
                }
                InfoConsoleButton(
                    symbol: "magnifyingglass",
                    title: Tr("聊天记录")
                ) {
                    showSearch = true
                }
            }
        }
    }

    private var memberLine: String {
        let count = max(memberCount, members.count)
        if count == 0 { return Tr("群聊") }
        var s = "\(count) 位成员"
        if !createdText.isEmpty { s += " · " + createdText + "创建" }
        return s
    }

    private var groupHasOnlineMember: Bool {
        if liveChat.onlineMemberIds?.isEmpty == false { return true }
        return members.contains { member in
            member.id != app.me?.id
                && (member.online == true
                    || app.contact(for: member.id)?.online == true)
        }
    }

    private var visibleMembers: [User] {
        Array(members.prefix(20))
    }

    private var memberCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            if loading && members.isEmpty {
                ProgressView().frame(maxWidth: .infinity).padding(.vertical, 22)
            } else {
                LazyVGrid(columns: gridColumns, spacing: 14) {
                    ForEach(visibleMembers) { u in
                        let online = u.online == true
                            || app.contact(for: u.id)?.online == true
                        Button {
                            cardUser = u
                        } label: {
                            VStack(spacing: 6) {
                            ZStack(alignment: .topLeading) {
                                Avatar(
                                    path: u.avatarPath,
                                    size: 52,
                                    radius: 15,
                                    level: u.qqLevel ?? 0
                                )
                                .overlay {
                                    RoundedRectangle(
                                        cornerRadius: 15,
                                        style: .continuous
                                    )
                                    .stroke(
                                        C.hairline.opacity(0.68),
                                        lineWidth: 0.6
                                    )
                                }
                                .overlay(alignment: .bottomTrailing) {
                                    if online {
                                        Circle()
                                            .fill(AppSemanticColor.positive)
                                            .frame(width: 10, height: 10)
                                            .overlay {
                                                Circle().stroke(
                                                    C.cardBg,
                                                    lineWidth: 1.8
                                                )
                                            }
                                            .offset(x: 2, y: 2)
                                    }
                                }

                                if removing && isOwner && u.id != app.me?.id {
                                    Button {
                                        kick(u)
                                    } label: {
                                        Text(Tr("移出"))
                                            .font(pf(9.5, .medium))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 7)
                                            .frame(height: 20)
                                            .background(Capsule().fill(ChatNotificationVisual.gradient))
                                    }
                                    .buttonStyle(MenuPressStyle())
                                    .offset(x: -6, y: -6)
                                }
                            }

                            Text(u.groupName)
                                .font(pf(11.5, .medium))
                                .foregroundColor(C.label.opacity(0.88))
                                .lineLimit(1)
                            .frame(maxWidth: .infinity)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(MenuPressStyle())
                        .contextMenu {
                            Button { cardUser = u } label: { Label(Tr("查看资料"), systemImage: "person.crop.circle") }
                            if u.id == app.me?.id || isOwner {
                                Button {
                                    if u.id == app.me?.id {
                                        aliasDraft = myAlias
                                        inlineField = .alias
                                    } else {
                                        editAlias(u)
                                    }
                                } label: { Label(Tr(u.id == app.me?.id ? "我在本群的昵称" : "设置群昵称"),
                                                 systemImage: "character.cursor.ibeam") }
                            }
                            if isOwner && u.id != app.me?.id {

                                Button(role: .destructive) {
                                    kick(u)
                                } label: { Label(Tr("移出群聊"), systemImage: "person.badge.minus") }
                                Button {
                                    muteMember(u)
                                } label: { Label(Tr("禁言"), systemImage: "speaker.slash") }
                                Button {
                                    setMemberMute(u, muted: false)
                                } label: { Label(Tr("取消禁言"), systemImage: "speaker.wave.2") }
                            } else {
                                Button { } label: { Label(Tr("只有群主能管理成员"), systemImage: "info.circle") }
                            }
                        }
                    }

                    if max(memberCount, members.count) > 20 {
                        memberActionTile(
                            symbol: "ellipsis",
                            title: Tr("更多")
                        ) {
                            showAllMembers = true
                        }
                    }

                    memberActionTile(
                        symbol: "plus",
                        title: Tr("添加")
                    ) {
                        showAdd = true
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 16)
                .padding(.bottom, 16)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.clear)
    }

    private func memberActionTile(
        symbol: String,
        title: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 6) {
            Button(action: action) {
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(Color.primary.opacity(0.045))
                        .overlay {
                            RoundedRectangle(
                                cornerRadius: 15,
                                style: .continuous
                            )
                            .stroke(C.hairline.opacity(0.62), lineWidth: 0.55)
                        }
                    Image(systemName: symbol)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(
                            symbol == "plus"
                                ? AppSemanticColor.highlight
                                : C.subLabel
                        )
                }
                .frame(width: 52, height: 52)
            }
            .buttonStyle(MenuPressStyle())
            .accessibilityLabel(title)

            Text(title)
                .font(pf(11.5, .medium))
                .foregroundColor(C.subLabel)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
    }

    private var infoCard: some View {
        GroupCard {
            groupNameInlineRow
            ChatInfoDivider()
            aliasInlineRow
            ChatInfoDivider()
            ChatInfoTextRow(title: Tr("群公告"),
                            subtitle: announce.isEmpty ? nil : announce,
                            value: announce.isEmpty ? Tr("未设置") : nil,
                            symbol: "megaphone.fill",
                            symbolTint: AppSemanticColor.accent) {
                announceDraft = announce
                showAnnounce = true
            }
            ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
            ChatInfoTextRow(title: Tr("群主"), value: ownerName,
                            symbol: "crown.fill",
                            symbolTint: AppSemanticColor.warning) { }
        }
    }

    private var groupNameInlineRow: some View {
        HStack(spacing: 12) {
            Text(Tr("群聊名称"))
                .font(pf(16))
                .foregroundStyle(C.label)
                .lineLimit(1)
            Spacer(minLength: 12)
            if isOwner {
                TextField(Tr("群名称"), text: $nameDraft)
                    .font(pf(15))
                    .foregroundStyle(C.subLabel)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($inlineField, equals: .groupName)
                    .onSubmit { saveName() }
            } else {
                Text(liveChat.name)
                    .font(pf(15))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
        .padding(.horizontal, ChatInfoLayout.contentInset)
        .frame(minHeight: ChatInfoLayout.rowMinHeight)
        .contentShape(Rectangle())
        .onTapGesture {
            guard isOwner else {
                app.show(Tr("只有群主能改群名称"))
                return
            }
            nameDraft = liveChat.name
            inlineField = .groupName
        }
    }

    private var aliasInlineRow: some View {
        HStack(spacing: 12) {
            Text(Tr("我在本群的昵称"))
                .font(pf(16))
                .foregroundStyle(C.label)
                .lineLimit(1)
            Spacer(minLength: 12)
            TextField(Tr("未设置"), text: $aliasDraft)
                .font(pf(15))
                .foregroundStyle(C.subLabel)
                .multilineTextAlignment(.trailing)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($inlineField, equals: .alias)
                .onSubmit { saveAlias() }
        }
        .padding(.horizontal, ChatInfoLayout.contentInset)
        .frame(minHeight: ChatInfoLayout.rowMinHeight)
        .contentShape(Rectangle())
        .onTapGesture {
            aliasDraft = myAlias
            inlineField = .alias
        }
    }

    private var switchCard: some View {
        GroupCard {
            ChatInfoToggleRow(title: Tr("置顶聊天"),
                               subtitle: pinned ? Tr("已置顶，会排在会话列表最上面") : nil,
                               isOn: pinned,
                               symbol: "pin.fill",
                               symbolTint: AppSemanticColor.accent) { v in
                guard let operation = app.beginPinnedTransition(
                    chatId: chat.id,
                    pinned: v
                ) else { return }
                let token = syncState.beginOperation("pin")
                pinned = v
                Task { @MainActor in
                    defer { syncState.finishOperation("pin", token: token) }
                    let confirmed = await API.shared.setPinned(
                        chatId: chat.id,
                        pinned: v
                    )
                    guard let finalPinned = app.finishPinnedTransition(
                        operation,
                        chatId: chat.id,
                        serverPinned: confirmed?.pinned,
                        serverRevision: confirmed?.revision
                    ) else { return }
                    pinned = finalPinned
                    guard let confirmed else {
                        app.show(Tr("置顶设置失败"))
                        return
                    }
                    await app.loadChats()
                }
            }
            if isOwner {
                ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
                ChatInfoToggleRow(title: Tr("全员禁言"),
                                  subtitle: muteAll ? Tr("已开启，群里只有你能发言") : nil,
                                   isOn: muteAll,
                                  symbol: "speaker.slash.fill",
                                   symbolTint: AppSemanticColor.warning) { v in
                    let token = syncState.beginOperation("muteAll")
                    muteAll = v
                    app.applyMuteAllLocally(chatId: chat.id, on: v)
                    Task {
                        defer {
                            syncState.finishOperation(
                                "muteAll",
                                token: token
                            )
                        }
                        if let err = await API.shared.setMuteAll(chatId: chat.id, on: v) {
                            app.show(err)
                            muteAll = !v
                            app.applyMuteAllLocally(chatId: chat.id, on: !v)
                        }
                    }
                }
            }
            ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
            ChatInfoToggleRow(title: Tr("消息免打扰"),
                              subtitle: muted ? Tr("这个群来消息不响也不弹") : nil,
                               isOn: muted,
                              symbol: "bell.slash.fill",
                               symbolTint: AppSemanticColor.secondaryText) { v in
                let token = syncState.beginOperation("muted")
                muted = v
                app.applyMutedLocally(chatId: chat.id, muted: v)
                Task {
                    defer { syncState.finishOperation("muted", token: token) }
                    guard let now = await API.shared.setMuted(chatId: chat.id, muted: v) else {
                        muted = !v
                        app.applyMutedLocally(chatId: chat.id, muted: !v)
                        app.show(Tr("免打扰设置失败"))
                        return
                    }
                    muted = now
                    app.applyMutedLocally(chatId: chat.id, muted: now)
                    await app.loadChats()
                }
            }
        }
    }

    private var groupToolCard: some View {
        VStack(spacing: 12) {
            groupToolsGrid
            GroupCard {
                ChatInfoTextRow(title: Tr("查找聊天记录"), symbol: "magnifyingglass",
                                symbolTint: AppSemanticColor.accent) { showSearch = true }
                ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
                ChatInfoTextRow(title: Tr("更换壁纸"),
                                subtitle: Tr("为这个群聊单独设置壁纸"),
                                symbol: "photo.on.rectangle.angled",
                                symbolTint: AppSemanticColor.accent) {
                    showChatBackground = true
                }
                ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
                ChatInfoTextRow(title: Tr("群语音通话"),
                                symbol: "phone.fill",
                                symbolTint: AppSemanticColor.accent) {
                    CallCenter.shared.startGroupCall(chatId: chat.id, title: liveChat.name)
                    dismiss()
                }
                ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
                ChatInfoTextRow(title: Tr("群视频通话"),
                                symbol: "video.fill",
                                symbolTint: AppSemanticColor.accent) {
                    CallCenter.shared.startGroupCall(chatId: chat.id, title: liveChat.name, video: true)
                    dismiss()
                }
                ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
                ChatInfoTextRow(title: Tr("投诉群聊"),
                                symbol: "exclamationmark.shield.fill",
                                symbolTint: AppSemanticColor.danger) {
                    showComplaint = true
                }
            }
        }
    }

    private var groupToolsGrid: some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.flexible(minimum: 0), spacing: 8),
                count: 4
            ),
            spacing: 14
        ) {
            ForEach(GroupToolKind.allCases) { tool in
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    activeGroupTool = tool
                } label: {
                    VStack(spacing: 7) {
                        ZStack {
                            RoundedRectangle(
                                cornerRadius: 15,
                                style: .continuous
                            )
                            .fill(Color.primary.opacity(0.045))
                            .overlay {
                                RoundedRectangle(
                                    cornerRadius: 15,
                                    style: .continuous
                                )
                                .stroke(
                                    C.hairline.opacity(0.60),
                                    lineWidth: 0.55
                                )
                            }
                            Image(systemName: tool.symbol)
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(AppSemanticColor.highlight)
                        }
                        .frame(width: 52, height: 52)

                        Text(tool.title)
                            .font(pf(11.5, .medium))
                            .foregroundStyle(C.label)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(MenuPressStyle())
                .accessibilityLabel(tool.title)
            }
        }
        .padding(.horizontal, ChatInfoLayout.contentInset)
        .padding(.vertical, 16)
        .background(C.cardBg)
        .clipShape(RoundedRectangle(
            cornerRadius: ChatInfoLayout.cardRadius,
            style: .continuous
        ))
        .overlay {
            RoundedRectangle(
                cornerRadius: ChatInfoLayout.cardRadius,
                style: .continuous
            )
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.6)
        }
    }

    private var dangerCard: some View {
        GroupCard {
            ChatInfoDangerRow(title: Tr("清空聊天记录")) { clearHistory() }
            ChatInfoDivider()
            ChatInfoDangerRow(title: Tr("删除该聊天")) { deleteChat() }
            ChatInfoDivider()
            ChatInfoDangerRow(title: isOwner ? "解散并退出群聊" : "退出群聊") {
                quitGroup()
            }
        }
    }
}

struct GroupMembersPage: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    let chat: Chat
    let ownerId: String
    let totalMembers: Int

    @State private var query = ""
    @State private var selected: User? = nil
    @State private var members: [User]
    @State private var nextCursor: Int
    @State private var hasMore: Bool
    @State private var loadingMore = false
    @State private var loadMoreFailed = false

    init(chat: Chat,
         initialMembers: [User],
         initialNextCursor: Int,
         initialHasMore: Bool,
         totalMembers: Int,
         ownerId: String) {
        self.chat = chat
        self.ownerId = ownerId
        self.totalMembers = totalMembers
        _members = State(initialValue: initialMembers)
        _nextCursor = State(initialValue: initialNextCursor)
        _hasMore = State(initialValue: initialHasMore)
    }

    private let columns = Array(
        repeating: GridItem(.flexible(minimum: 0), spacing: 12, alignment: .top),
        count: 5
    )

    private var filtered: [User] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return members }
        return members.filter {
            $0.name.localizedCaseInsensitiveContains(q)
                || ($0.username ?? "").localizedCaseInsensitiveContains(q)
                || ($0.remark ?? "").localizedCaseInsensitiveContains(q)
        }
    }

    private func loadMoreMembers() async {
        guard hasMore, !loadingMore, !loadMoreFailed else { return }
        loadingMore = true
        defer { loadingMore = false }
        let previousCursor = nextCursor
        guard let page = try? await API.shared.chatMembersPage(
            chatId: chat.id,
            limit: 100,
            cursor: previousCursor
        ) else {
            loadMoreFailed = true
            return
        }
        let known = Set(members.map(\.id))
        let incoming = page.members.filter { !known.contains($0.id) }
        let advanced = page.nextCursor > previousCursor
        guard advanced, !incoming.isEmpty else {
            // 空页或游标没有前进时必须停下，否则底部 spinner 会永久重复请求。
            hasMore = false
            return
        }
        members.append(contentsOf: incoming)
        nextCursor = page.nextCursor
        hasMore = page.hasMore
        loadMoreFailed = false
    }

    private func retryMoreMembers() {
        loadMoreFailed = false
        Task { await loadMoreMembers() }
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("全部群成员"), back: { dismiss() }) {
                Text("\(max(totalMembers, members.count))")
                    .font(pf(13, .semibold))
                    .foregroundColor(C.subLabel)
                    .padding(.trailing, 14)
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(C.subLabel)
                        TextField(Tr("搜索群成员"), text: $query)
                            .font(pf(15))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        if !query.isEmpty {
                            Button { query = "" } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(C.subLabel.opacity(0.7))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 13)
                    .frame(height: 44)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(C.cardBg))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(C.hairline, lineWidth: 0.6))

                    GroupCard {
                        LazyVGrid(columns: columns, spacing: 18) {
                            ForEach(Array(filtered.enumerated()), id: \.element.id) { index, u in
                                Button { selected = u } label: {
                                    VStack(spacing: 7) {
                                        Avatar(path: u.avatarPath, size: 54, radius: 11,
                                               level: u.qqLevel ?? 0)
                                        Text(u.groupName)
                                            .font(pf(11.5))
                                            .foregroundColor(C.label)
                                            .lineLimit(1)
                                        if u.id == ownerId {
                                            Text(Tr("群主"))
                                                .font(pf(9.5, .medium))
                                                .foregroundColor(C.green)
                                                .lineLimit(1)
                                        } else {
                                            Text(u.id == app.me?.id ? Tr("我") : " ")
                                                .font(pf(9.5))
                                                .foregroundColor(C.subLabel)
                                                .lineLimit(1)
                                        }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .onAppear {
                                    guard index >= filtered.count - 15 else { return }
                                    Task { await loadMoreMembers() }
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 18)
                    }

                    if filtered.isEmpty {
                        Text(Tr("没有找到群成员"))
                            .font(pf(13))
                            .foregroundColor(C.subLabel)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 36)
                    }
                    if hasMore {
                        if loadMoreFailed {
                            Button {
                                retryMoreMembers()
                            } label: {
                                Text(Tr("加载失败，点击重试"))
                                    .font(pf(13, .medium))
                                    .foregroundColor(C.green)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                            }
                            .buttonStyle(.plain)
                        } else {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .onAppear {
                                    Task { await loadMoreMembers() }
                                }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)
                .padding(.bottom, 30)
            }
        }
        .background(C.pageBg.ignoresSafeArea())
        .environment(\.chatInfoCardTone, .group)
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .navigationDestination(isPresented: Binding(
            get: { selected != nil },
            set: { if !$0 { selected = nil } }
        )) {
            if let u = selected {
                ContactCardView(user: u,
                                onOpenChat: { _ in selected = nil },
                                onOpenMoments: { _ in selected = nil })
                    .environmentObject(app)
            }
        }
    }
}

struct GroupComplaintView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    let chatId: String
    let groupName: String

    @State private var reason = "违法违规"
    @State private var detail = ""
    @State private var busy = false

    private let reasons = ["违法违规", "诈骗或欺诈", "色情低俗", "骚扰或辱骂", "侵权或冒充", "其他问题"]

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("投诉群聊"), back: { dismiss() }) {
                Button { submit() } label: {
                    Text(busy ? Tr("提交中…") : Tr("提交"))
                        .font(pf(14.5, .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 15)
                        .frame(height: 32)
                        .background(Capsule().fill(busy ? C.subLabel : C.green))
                        .padding(.trailing, 14)
                }
                .buttonStyle(.plain)
                .disabled(busy)
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    GroupCard {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(Tr("投诉对象"))
                                .font(pf(12.5, .medium))
                                .foregroundColor(C.subLabel)
                            Text(groupName)
                                .font(pf(17, .semibold))
                                .foregroundColor(C.label)
                                .lineLimit(2)
                            Text(Tr("投诉信息仅用于安全审核，群成员不会看到。"))
                                .font(pf(12.5))
                                .foregroundColor(C.subLabel)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(Tr("问题类型"))
                            .font(pf(13, .medium))
                            .foregroundColor(C.subLabel)
                            .padding(.leading, 4)
                        GroupCard {
                            ForEach(reasons.indices, id: \.self) { index in
                                if index > 0 { HairLine(inset: 16) }
                                Button {
                                    reason = reasons[index]
                                } label: {
                                    HStack(spacing: 10) {
                                        Text(Tr(reasons[index]))
                                            .font(pf(15.5))
                                            .foregroundColor(C.label)
                                        Spacer(minLength: 0)
                                        Text(reason == reasons[index] ? Tr("已选择") : Tr("选择"))
                                            .font(pf(12.5, reason == reasons[index] ? .medium : .regular))
                                            .foregroundColor(reason == reasons[index] ? C.green : C.subLabel)
                                    }
                                    .padding(.horizontal, 16)
                                    .frame(height: 48)
                                    .background(reason == reasons[index]
                                        ? C.green.opacity(0.06)
                                        : Color.clear)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(Tr("事实说明"))
                            .font(pf(13, .medium))
                            .foregroundColor(C.subLabel)
                            .padding(.leading, 4)
                        GroupCard {
                            ZStack(alignment: .topLeading) {
                                if detail.isEmpty {
                                    Text(Tr("请说明发生时间、具体行为和相关聊天内容，选填"))
                                        .font(pf(14))
                                        .foregroundColor(C.subLabel.opacity(0.75))
                                        .padding(.horizontal, 15)
                                        .padding(.top, 13)
                                }
                                TextEditor(text: $detail)
                                    .font(pf(14.5))
                                    .foregroundColor(C.label)
                                    .scrollContentBackground(.hidden)
                                    .padding(.horizontal, 10)
                                    .padding(.top, 5)
                            }
                            .frame(height: 130)
                            .overlay(alignment: .bottomTrailing) {
                                Text("\(detail.count)/200")
                                    .font(pf(10.5))
                                    .foregroundColor(C.subLabel)
                                    .padding(.trailing, 12)
                                    .padding(.bottom, 9)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text(Tr("提交须知"))
                            .font(pf(13, .semibold))
                            .foregroundColor(C.label)
                        Text(Tr("· 请如实提供可核实的信息，安全团队会结合聊天记录审核。"))
                        Text(Tr("· 审核期间可能需要补充说明，请留意系统通知。"))
                        Text(Tr("· 恶意投诉或重复提交不实信息会被记录。"))
                        Text(Tr("· 除执法或安全审核需要外，不会向被投诉方披露投诉人身份。"))
                    }
                    .font(pf(12.5))
                    .foregroundColor(C.subLabel)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
        }
        .background(C.pageBg.ignoresSafeArea())
        .onChange(of: detail) { value in
            if value.count > 200 { detail = String(value.prefix(200)) }
        }
    }

    private func submit() {
        guard !busy else { return }
        busy = true
        Task {
            let note = detail.trimmingCharacters(in: .whitespacesAndNewlines)
            let err = await API.shared.reportGroup(
                chatId: chatId,
                groupName: groupName,
                reason: reason,
                content: note
            )
            busy = false
            if let err {
                app.show(err)
            } else {
                dismiss()
                app.show(Tr("投诉已提交，安全团队会尽快审核"))
            }
        }
    }
}

struct GroupAnnounceEditor: View {
    @Binding var text: String
    var editable = true
    var onClose: () -> Void
    var onPublish: () -> Void

    @FocusState private var focused: Bool
    private let limit = 500
    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var over: Bool { text.count > limit }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("编辑群公告"), back: { onClose() }) {
                EmptyView()
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    HStack(alignment: .top, spacing: 13) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(C.green.opacity(0.13))
                            Image(systemName: "megaphone.fill")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(C.green)
                        }
                        .frame(width: 42, height: 42)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(Tr(editable ? "写公告给全群成员" : "群公告"))
                                .font(pf(16, .semibold))
                                .foregroundColor(C.label)
                            Text(Tr(editable
                                    ? "发布后所有群成员会收到提示"
                                    : "群公告仅群成员可见"))
                                .font(pf(12.5))
                                .foregroundColor(C.subLabel)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(C.cardBg)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(C.hairline.opacity(0.7), lineWidth: 0.6)
                    }

                    VStack(spacing: 0) {
                        HStack(spacing: 8) {
                            Text(Tr("正文"))
                                .font(pf(13, .semibold))
                                .foregroundColor(C.subLabel)
                            Spacer(minLength: 0)
                            Text("\(text.count)/\(limit)")
                                .font(pf(12, .medium))
                                .foregroundColor(over ? C.red : C.subLabel)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 44)

                        HairLine(inset: 16)

                        if editable {
                            ZStack(alignment: .topLeading) {
                                if text.isEmpty {
                                    Text(Tr("写点什么，群里所有人都能看到"))
                                        .font(pf(16))
                                        .foregroundColor(C.subLabel.opacity(0.62))
                                        .padding(.horizontal, 15)
                                        .padding(.vertical, 15)
                                        .allowsHitTesting(false)
                                }
                                TextEditor(text: $text)
                                    .font(pf(16))
                                    .foregroundColor(C.label)
                                    .scrollContentBackground(.hidden)
                                    .focused($focused)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .frame(minHeight: 280, maxHeight: 380)
                                    .onChange(of: text) { value in
                                        if value.count > limit {
                                            text = String(value.prefix(limit))
                                        }
                                    }
                            }
                        } else {
                            Text(text.isEmpty ? Tr("群主还没发公告") : text)
                                .font(pf(16))
                                .foregroundColor(C.label)
                                .lineSpacing(7)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                        }
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(C.cardBg)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(C.hairline.opacity(0.7), lineWidth: 0.6)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)
                .padding(.bottom, editable ? 112 : 30)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(C.pageBg.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if editable {
                VStack(spacing: 10) {
                    HStack(spacing: 7) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(Tr("仅群成员可见"))
                        Spacer(minLength: 0)
                        Text(Tr("发布后立即生效"))
                    }
                    .font(pf(11.5))
                    .foregroundColor(C.subLabel)

                    Button {
                        focused = false
                        onPublish()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 14, weight: .semibold))
                            Text(Tr("发布群公告"))
                                .font(pf(16, .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            LinearGradient(colors: PanelTint.green,
                                           startPoint: .topLeading,
                                           endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 15, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(trimmed.isEmpty || over)
                    .opacity(trimmed.isEmpty || over ? 0.45 : 1)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, max(10, L.safeBottom))
                .background(C.pageBg)
                .overlay(alignment: .top) { HairLine() }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { onClose() }
        .hidesTabBar()
        .onAppear {
            guard editable else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                focused = true
            }
        }
    }
}

struct GroupAnnounceView: View {
    @Binding var text: String
    var announcements: [String] = []
    var groupName: String = ""
    var editable: Bool = false
    var onSave: ((String) -> Void)? = nil
    var onDelete: (() -> Void)? = nil
    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var draft = ""
    @State private var expandedSections: Set<Int> = []

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var announcementItems: [String] {
        var seen = Set<String>()
        return ([text] + announcements).compactMap { raw in
            let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty, seen.insert(value).inserted else {
                return nil
            }
            return value
        }
    }

    private func announcementTitle(_ value: String) -> String {
        value.split(separator: "\n", omittingEmptySubsequences: true)
            .first.map(String.init) ?? Tr("群公告")
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("群公告"), back: { dismiss() }) {
                if editable {
                    Button {
                        draft = text
                        editing = true
                    } label: {
                        Text(Tr("编辑"))
                            .font(pf(15, .medium))
                            .foregroundColor(C.green)
                            .padding(.horizontal, 14)
                            .frame(height: 34)
                    }
                    .buttonStyle(.plain)
                    .disabled(editing)
                }
            }
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(Tr("群公告"))
                            .font(pf(12, .semibold))
                            .tracking(1.3)
                            .foregroundStyle(C.green)

                        Text(groupName.isEmpty ? Tr("群公告") : groupName)
                            .font(pf(25, .bold))
                            .foregroundStyle(C.label)
                            .lineLimit(2)

                        if !announcementItems.isEmpty {
                            Text("\(announcementItems.count) " + Tr("条公告"))
                                .font(pf(12.5, .medium))
                                .foregroundStyle(C.subLabel)
                        }

                        Rectangle()
                            .fill(C.green.opacity(0.82))
                            .frame(width: 34, height: 2.5)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 30)
                    .padding(.bottom, 24)

                    HairLine(inset: 24)

                    if announcementItems.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "text.alignleft")
                                .font(.system(size: 27, weight: .light))
                                .foregroundStyle(C.subLabel.opacity(0.52))
                            Text(Tr("暂时没有群公告"))
                                .font(pf(17, .medium))
                                .foregroundStyle(C.label)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 72)
                        .padding(.horizontal, 24)
                    } else if announcementItems.count == 1 {
                        announcementBody(announcementItems[0])
                            .padding(.bottom, 34)
                    } else {
                        VStack(spacing: 0) {
                            ForEach(announcementItems.indices, id: \.self) { index in
                                Button {
                                    withAnimation(.easeInOut(duration: 0.20)) {
                                        if expandedSections.contains(index) {
                                            expandedSections.remove(index)
                                        } else {
                                            expandedSections.insert(index)
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 12) {
                                        VStack(alignment: .leading, spacing: 5) {
                                            HStack(spacing: 7) {
                                                Text(announcementTitle(
                                                    announcementItems[index]
                                                ))
                                                    .font(pf(16.5, .semibold))
                                                    .foregroundStyle(C.label)
                                                    .lineLimit(1)
                                                if index == 0 {
                                                    Text(Tr("最新"))
                                                        .font(pf(10.5, .semibold))
                                                        .foregroundStyle(C.green)
                                                }
                                            }
                                            if !expandedSections.contains(index) {
                                                Text(announcementItems[index])
                                                    .font(pf(13))
                                                    .foregroundStyle(C.subLabel)
                                                    .lineLimit(1)
                                            }
                                        }
                                        Spacer(minLength: 8)
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(C.subLabel.opacity(0.72))
                                            .rotationEffect(
                                                .degrees(
                                                    expandedSections.contains(index)
                                                        ? 180 : 0
                                                )
                                            )
                                    }
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 17)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if expandedSections.contains(index) {
                                    announcementBody(announcementItems[index])
                                        .transition(.opacity)
                                        .padding(.bottom, 18)
                                }

                                if index < announcementItems.count - 1 {
                                    HairLine(inset: 24)
                                }
                            }
                        }
                    }

                    if editable, !trimmed.isEmpty, onDelete != nil {
                        HairLine(inset: 24)
                        Button(role: .destructive) {
                            onDelete?()
                            dismiss()
                        } label: {
                            Text(Tr("删除公告"))
                                .font(pf(17, .regular))
                                .foregroundStyle(C.red)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 24)
                                .frame(height: 58)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: 720, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.bottom, 28)
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .onAppear {
            if expandedSections.isEmpty, !announcementItems.isEmpty {
                expandedSections = [0]
            }
        }
        .onChange(of: text) { _ in
            expandedSections = announcementItems.isEmpty ? [] : [0]
        }
        .fullScreenCover(isPresented: $editing) {
            GroupAnnounceEditor(
                text: $draft,
                editable: true,
                onClose: { editing = false },
                onPublish: {
                    let value = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !value.isEmpty else { return }
                    onSave?(value)
                    editing = false
                }
            )
        }
    }

    private func announcementBody(_ value: String) -> some View {
        let lines = value.split(whereSeparator: { $0.isNewline })
            .map(String.init)
        let title = lines.count > 1
            ? lines[0].trimmingCharacters(in: .whitespacesAndNewlines)
            : Tr("群公告")
        let body = lines.count > 1
            ? lines.dropFirst().joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            : value
        return VStack(alignment: .leading, spacing: 13) {
            Text(title)
                .font(pf(lines.count > 1 ? 24 : 17,
                         lines.count > 1 ? .bold : .regular))
                .foregroundStyle(C.label)
                .frame(maxWidth: .infinity, alignment: .leading)

            if !body.isEmpty {
                HairLine(inset: 0)
                Text(body)
                    .font(pf(17))
                    .foregroundStyle(C.label)
                    .lineSpacing(8)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
    }
}

struct DirectChatInfoView: View {
    @ObservedObject private var lang = LangStore.shared
    let chat: Chat
    var onExitChat: () -> Void = {}

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var peer: User?
    @State private var pinned = false
    @State private var muted = false

    @State private var showSearch = false
    @State private var showCard = false

    @State private var showChatBackground = false
    @State private var friendMeta: API.FriendMeta?
    @State private var confirmBlock = false
    @State private var confirmUnblock = false
    @State private var confirmRemove = false

    @State private var sysPage: SysPage? = nil

    private var isBlocked: Bool {
        guard let peer else { return false }
        return app.isFriendBlocked(peer.id)
    }

    private var peerOnline: Bool {
        guard let peer else { return false }
        return peer.online == true
            || app.contact(for: peer.id)?.online == true
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("聊天信息"), back: { dismiss() })
            if chat.sysTeam == true {
                sysQuickBar
                    .padding(.horizontal, ChatInfoLayout.pageInset)
                    .padding(.top, 8)
                    .padding(.bottom, 2)
            }

            NativeStaticList(items: directInfoNativeItems,
                             signature: { $0.signature }) { item in
                directInfoNativeRow(item)
                    .environmentObject(app)
                    .environment(\.chatInfoCardTone, .direct)
            }
        }
        .background(C.pageBg.ignoresSafeArea())
        .environment(\.chatInfoCardTone, .direct)
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .onAppear {
            CrashCatcher.markStep("三点", "单聊信息页出现 \(chat.id)")
        }
        .onDisappear {
            CrashCatcher.clearStep()
        }
        .task {

            let live = app.chats.first { $0.id == chat.id } ?? chat
            pinned = live.pinned == true
            muted = live.muted == true
            if let r = try? await API.shared.chatMembers(chatId: chat.id) {
                peer = r.members.first { $0.id != app.me?.id }
            }

            if peer == nil, let other = chat.memberIds?.first(where: { $0 != app.me?.id }) {
                peer = try? await API.shared.user(id: other)
            }
            if let id = peer?.id {
                if let loaded = try? await API.shared.friendMeta(userId: id) {
                    friendMeta = loaded
                    if let blocked = loaded.block,
                       blocked || !app.isFriendBlocked(id) {
                        app.applyFriendBlocked(
                            userId: id,
                            blocked: blocked
                        )
                    }
                }
            }
        }
        .overlay {
            if confirmBlock {
                PanelConfirmDialog(
                    title: Tr("加入黑名单？"),
                    okText: Tr("加入黑名单"),
                    danger: true,
                    message: Tr("对方将无法给你发消息，也看不到你的朋友圈。聊天记录会保留。"),
                    symbol: "hand.raised.fill",
                    onOk: {
                        confirmBlock = false
                        setBlocked(true)
                    },
                    onCancel: { confirmBlock = false }
                )
            }
        }
        .overlay {
            if confirmUnblock {
                PanelConfirmDialog(
                    title: Tr("移出黑名单？"),
                    okText: Tr("移出黑名单"),
                    danger: false,
                    message: Tr("移出后对方可以继续给你发消息。"),
                    symbol: "hand.raised.slash.fill",
                    onOk: {
                        confirmUnblock = false
                        setBlocked(false)
                    },
                    onCancel: { confirmUnblock = false }
                )
            }
        }
        .overlay {
            if confirmRemove {
                PanelConfirmDialog(
                    title: Tr("删除好友？"),
                    okText: Tr("删除好友"),
                    danger: true,
                    message: Tr("删除后将解除好友关系并移除本机会话，之后需要重新添加。"),
                    symbol: "person.badge.minus",
                    onOk: {
                        confirmRemove = false
                        removeFriend()
                    },
                    onCancel: { confirmRemove = false }
                )
            }
        }

        .navigationDestination(isPresented: $showSearch) { ChatSearchView(chat: chat) }
        .onReceive(NotificationCenter.default.publisher(for: ChatSearchJump.didRequest)) { note in
            guard let target = ChatSearchJump.destination(from: note),
                  target.chatId == chat.id else { return }
            showSearch = false
            dismiss()
        }

        .sheet(item: $sysPage) { p in
            switch p {
            case .tools:
                SysToolsView { key in
                    sysPage = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        sysPage = sysDestination(for: key)
                    }
                }
            case .support:
                SupportView().environmentObject(app)
            case .kefu:
                KefuPage().environmentObject(app)
            case .security:
                AccountSecurityView().environmentObject(app)
            case .devices:
                LoginDevicesView().environmentObject(app)
            case .safety:
                AccountSafetyCenterView().environmentObject(app)
            case .feedback:
                FeedbackView().environmentObject(app)
            case .delete:
                DeleteAccountView().environmentObject(app)
            }
        }
        .fullScreenCover(isPresented: $showChatBackground) {
            NavigationStack {
                ChatBackgroundSheet(chatId: chat.id, modal: true)
                    .environmentObject(app)
            }
        }
        .navigationDestination(isPresented: $showCard) {
            if let p = peer {
                ContactCardView(user: p,
                                onOpenChat: { _ in showCard = false },
                                onOpenMoments: { _ in showCard = false })
                    .environmentObject(app)
            }
        }

    }

    private var directInfoNativeItems: [NativeStaticItem] {
        let statusNeeded = chat.sysTeam != true
            && (peer?.banned == true || isBlocked)
        if chat.sysTeam == true {
            return [
                NativeStaticItem(id: "peer",
                                 signature: "\(peer?.id ?? "")-\(peer?.name ?? "")-\(peer?.avatarPath ?? "")"),
                NativeStaticItem(id: "team-intro", signature: chat.id)
            ]
        }
        return [
            NativeStaticItem(id: "peer",
                             signature: "\(peer?.id ?? "")-\(peer?.name ?? "")-\(peer?.avatarPath ?? "")-\(peer?.username ?? "")-\(peerOnline ? 1 : 0)"),
            NativeStaticItem(id: "relationship",
                             signature: "\(statusNeeded)-\(peer?.banned == true)-\(isBlocked)-\(relationshipStatusDetail)"),
            NativeStaticItem(id: "chat-settings-title", signature: Tr("聊天设置") + Lang.code),
            NativeStaticItem(id: "switches", signature: "\(pinned)-\(muted)-\(peer?.relation ?? "")"),
            NativeStaticItem(id: "chat-tools-title", signature: Tr("聊天工具") + Lang.code),
            NativeStaticItem(id: "tools", signature: "\(chat.id)-\(peer?.id ?? "")-\(Lang.code)"),
            NativeStaticItem(id: "other-title", signature: Tr("其他") + Lang.code),
            NativeStaticItem(id: "danger", signature: "\(peer?.relation ?? "")-\(isBlocked)")
        ]
    }

    @ViewBuilder
    private func directInfoNativeRow(_ item: NativeStaticItem) -> some View {
        switch item.id {
        case "peer":
            peerCard
                .padding(.horizontal, ChatInfoLayout.pageInset)
                .padding(.top, 8)
        case "relationship":
            if chat.sysTeam != true,
               peer?.banned == true || isBlocked {
                relationshipStatusCard
                    .padding(.horizontal, ChatInfoLayout.pageInset)
            }
        case "team-intro":
            teamSimpleIntro
                .padding(.horizontal, ChatInfoLayout.pageInset)
                .padding(.bottom, 26)
        case "chat-settings-title":
            ChatInfoSectionTitle(index: "01", text: Tr("聊天设置"))
                .padding(.horizontal, ChatInfoLayout.pageInset)
        case "switches":
            switchCard.padding(.horizontal, ChatInfoLayout.pageInset)
        case "chat-tools-title":
            ChatInfoSectionTitle(index: "02", text: Tr("聊天工具"))
                .padding(.horizontal, ChatInfoLayout.pageInset)
        case "tools":
            toolCard.padding(.horizontal, ChatInfoLayout.pageInset)
        case "other-title":
            ChatInfoSectionTitle(index: "03", text: Tr("其他"))
                .padding(.horizontal, ChatInfoLayout.pageInset)
        case "danger":
            VStack(spacing: 0) {
                dangerCard
                Color.clear.frame(height: 26)
            }
            .padding(.horizontal, ChatInfoLayout.pageInset)
        default:
            EmptyView()
        }
    }

    private var relationshipStatusCard: some View {
        GroupCard {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isBlocked
                      ? "hand.raised.fill"
                      : "exclamationmark.shield.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(C.red)
                    .frame(width: 34, height: 34)
                    .background(C.red.opacity(0.10), in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(isBlocked ? Tr("已加入黑名单") : Tr("账号已被封禁"))
                        .font(pf(15.5, .semibold))
                        .foregroundColor(C.label)
                    Text(relationshipStatusDetail)
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
        }
        .padding(.top, 14)
    }

    private var relationshipStatusDetail: String {
        if isBlocked {
            return Tr("你已阻止对方发消息并隐藏朋友圈。可在下方移出黑名单。")
        }
        let reason = peer?.banReason?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return reason.isEmpty ? Tr("该账号已被管理员封禁，暂时无法正常聊天。")
                             : Tr("原因：") + reason
    }

    private var peerCard: some View {
        VStack(spacing: 14) {
            Button {
                if peer != nil { showCard = true }
            } label: {
                HStack(spacing: 12) {
                    InfoSignalAvatar(
                        size: ChatInfoLayout.heroAvatarSize,
                        radius: ChatInfoLayout.heroAvatarRadius,
                        online: peerOnline
                    ) {
                        Avatar(
                            path: peer?.avatarPath ?? "",
                            size: ChatInfoLayout.heroAvatarSize,
                            radius: ChatInfoLayout.heroAvatarRadius,
                            level: peer?.qqLevel ?? 0
                        )
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(peer?.name ?? chat.name)
                            .nicknameStyle(.profile)
                            .foregroundColor(C.label)
                            .lineLimit(1)
                        if let un = peer?.username, !un.isEmpty {
                            Text(Tr("星言号") + "：" + un)
                                .font(pf(12.5))
                                .foregroundColor(C.subLabel)
                                .lineLimit(1)
                                .copyOnLongPress(un) { app.show($0) }
                        }
                    }
                    Spacer(minLength: 0)
                    if peer != nil {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(C.subLabel.opacity(0.65))
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(MenuPressStyle())
            .disabled(peer == nil)

            if peer != nil {
                HStack(spacing: 8) {
                    InfoConsoleButton(
                        symbol: "phone.fill",
                        title: Tr("语音")
                    ) {
                        start(video: false)
                    }
                    InfoConsoleButton(
                        symbol: "video.fill",
                        title: Tr("视频")
                    ) {
                        start(video: true)
                    }
                    InfoConsoleButton(
                        symbol: "magnifyingglass",
                        title: Tr("聊天记录")
                    ) {
                        showSearch = true
                    }
                    InfoConsoleButton(
                        symbol: "photo.on.rectangle.angled",
                        title: Tr("聊天背景")
                    ) {
                        showChatBackground = true
                    }
                }
            }
        }
        .padding(.horizontal, ChatInfoLayout.contentInset)
        .padding(.vertical, 14)
        .background {
            InfoConsoleSurface()
        }
    }

    private var switchCard: some View {
        GroupCard {
            ChatInfoToggleRow(title: Tr("置顶聊天"),
                              subtitle: pinned ? Tr("已置顶，会排在会话列表最上面") : nil,
                              isOn: pinned,
                              symbol: "pin.fill",
                              symbolTint: AppSemanticColor.accent) { v in
                guard let operation = app.beginPinnedTransition(
                    chatId: chat.id,
                    pinned: v
                ) else { return }
                pinned = v
                Task { @MainActor in
                    let confirmed = await API.shared.setPinned(
                        chatId: chat.id,
                        pinned: v
                    )
                    guard let finalPinned = app.finishPinnedTransition(
                        operation,
                        chatId: chat.id,
                        serverPinned: confirmed?.pinned,
                        serverRevision: confirmed?.revision
                    ) else { return }
                    pinned = finalPinned
                    guard let confirmed else {
                        app.show(Tr("置顶设置失败"))
                        return
                    }
                    await app.loadChats()
                }
            }
            ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
            ChatInfoToggleRow(title: Tr("消息免打扰"),
                              subtitle: muted ? Tr("这个人来消息不响也不弹") : nil,
                              isOn: muted,
                              symbol: "bell.slash.fill",
                              symbolTint: AppSemanticColor.secondaryText) { v in
                muted = v
                app.applyMutedLocally(chatId: chat.id, muted: v)
                Task {
                    guard let now = await API.shared.setMuted(chatId: chat.id, muted: v) else {
                        muted = !v
                        app.applyMutedLocally(chatId: chat.id, muted: !v)
                        app.show(Tr("免打扰设置失败"))
                        return
                    }
                    muted = now
                    app.applyMutedLocally(chatId: chat.id, muted: now)
                    await app.loadChats()
                }
            }
        }
    }

    private var teamSimpleIntro: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Tr("星言团队"))
                .font(pf(15, .semibold))
                .foregroundColor(C.label)
            Text(Tr("为你处理账号安全、登录设备、密码找回、投诉申诉和产品反馈。需要帮助时，直接使用上方的自助工具或联系客服。"))
                .font(pf(13))
                .foregroundColor(C.subLabel)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(ChatInfoLayout.contentInset)
        .background(ChatInfoCardTint.direct)
        .clipShape(RoundedRectangle(
            cornerRadius: ChatInfoLayout.cardRadius,
            style: .continuous
        ))
        .overlay {
            RoundedRectangle(
                cornerRadius: ChatInfoLayout.cardRadius,
                style: .continuous
            )
                .stroke(
                    AppSemanticColor.divider.opacity(0.65),
                    lineWidth: 0.6
                )
        }
        .padding(.top, 14)
    }

    private var sysQuickBar: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10)], spacing: 10) {
            sysQuickButton(title: Tr("自助工具"),
                           sub: Tr("改密码 · 登录设备"),
                           symbol: "wrench.and.screwdriver.fill"
                           ) { sysPage = .tools }
            sysQuickButton(title: Tr("帮助中心"),
                           sub: Tr("常见问题 · 工单"),
                           symbol: "questionmark.bubble.fill"
                           ) { sysPage = .support }
            sysQuickButton(title: Tr("安全中心"),
                           sub: Tr("冻结 · 解冻 · 解封"),
                           symbol: "lock.shield.fill"
                           ) { sysPage = .safety }
            sysQuickButton(title: Tr("意见反馈"),
                           sub: Tr("提交问题 · 看回复"),
                           symbol: "square.and.pencil"
                           ) { sysPage = .feedback }
        }
    }

    private func sysQuickButton(title: String, sub: String, symbol: String,
                                action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppSemanticColor.accent)
                    .frame(
                        width: ChatInfoLayout.iconTileSize,
                        height: ChatInfoLayout.iconTileSize
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(AppSemanticColor.accentSoft)
                    )
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(pf(14, .semibold))
                        .foregroundColor(C.label)
                        .lineLimit(1)
                    Text(sub)
                        .font(pf(10.5))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 11)
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .background(ChatInfoCardTint.direct)
            .clipShape(RoundedRectangle(
                cornerRadius: ChatInfoLayout.cardRadius,
                style: .continuous
            ))
            .overlay {
                RoundedRectangle(
                    cornerRadius: ChatInfoLayout.cardRadius,
                    style: .continuous
                )
                    .stroke(
                        AppSemanticColor.divider.opacity(0.65),
                        lineWidth: 0.6
                    )
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
    }

    private func sysDestination(for key: String) -> SysPage {
        switch key {
        case "pwd": return .security
        case "devices": return .devices
        case "support": return .support
        case "safety": return .safety
        case "feedback": return .feedback
        case "delete": return .delete
        default: return .kefu
        }
    }

    private var sysCard: some View {
        PanelCard(solid: true) {
            PanelRow(symbol: "wrench.and.screwdriver.fill", colors: PanelTint.green,
                     title: Tr("自助工具"),
                     value: Tr("改密码 / 登录设备 / 找回密码")) { sysPage = .tools }
            PanelDivider()
            PanelRow(symbol: "headphones", colors: PanelTint.blue,
                     title: Tr("联系客服"),
                     value: Tr("常见问题 / 转人工")) { sysPage = .kefu }
        }
    }

    private var toolCard: some View {
        GroupCard {
            ChatInfoTextRow(title: Tr("语音通话"), symbol: "phone.fill",
                            symbolTint: AppSemanticColor.accent) { start(video: false) }
            ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
            ChatInfoTextRow(title: Tr("视频通话"), symbol: "video.fill",
                            symbolTint: AppSemanticColor.accent) { start(video: true) }
            ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
            ChatInfoTextRow(title: Tr("查找聊天记录"), symbol: "magnifyingglass",
                            symbolTint: AppSemanticColor.accent) { showSearch = true }
            ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
            ChatInfoTextRow(title: Tr("更换壁纸"),
                            subtitle: Tr("为这个聊天单独设置壁纸"),
                            symbol: "photo.on.rectangle.angled",
                            symbolTint: AppSemanticColor.accent) {
                showChatBackground = true
            }
        }
    }

    private var dangerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            GroupCard {
                if peer != nil {
                    if isBlocked {
                        safetyActionRow(
                            symbol: "hand.raised.slash.fill",
                            title: Tr("移出黑名单"),
                            subtitle: Tr("恢复接收消息和查看朋友圈"),
                            destructive: false
                        ) { confirmUnblock = true }
                    } else {
                        safetyActionRow(
                            symbol: "hand.raised.fill",
                            title: Tr("加入黑名单"),
                            subtitle: Tr("阻止对方发消息并隐藏你的朋友圈"),
                            destructive: false,
                            tone: AppSemanticColor.warning
                        ) { confirmBlock = true }
                    }
                    if peer?.relation == "friend" {
                        ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
                        safetyActionRow(
                            symbol: "person.badge.minus",
                            title: Tr("删除好友"),
                            subtitle: Tr("解除好友关系并从通讯录移除"),
                            destructive: true
                        ) { confirmRemove = true }
                    }
                    ChatInfoDivider(inset: ChatInfoLayout.dividerInset)
                }
                ChatInfoDangerRow(title: Tr("清空聊天记录")) { clearHistory() }
                ChatInfoDivider(inset: ChatInfoLayout.contentInset)
                ChatInfoDangerRow(title: Tr("删除该聊天")) { deleteChat() }
            }
        }
    }

    private func safetyActionRow(symbol: String, title: String, subtitle: String,
                                 destructive: Bool,
                                 tone: Color? = nil,
                                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            let tint = tone ?? (destructive
                ? AppSemanticColor.danger
                : AppSemanticColor.accent)
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundColor(tint)
                    .frame(
                        width: ChatInfoLayout.iconTileSize,
                        height: ChatInfoLayout.iconTileSize
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(tint.opacity(0.10))
                    )
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(pf(15.5, .medium))
                        .foregroundColor(tint)
                    Text(subtitle)
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, ChatInfoLayout.contentInset)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
    }

    private func setBlocked(_ value: Bool) {
        guard let id = peer?.id else { return }
        let previousBlocked = isBlocked
        let previous = friendMeta
        var optimistic = friendMeta ?? API.FriendMeta()
        optimistic.block = value
        friendMeta = optimistic
        app.applyFriendBlocked(userId: id, blocked: value)
        Task {
            if await API.shared.setFriendMeta(userId: id, block: value) {
                app.show(
                    value ? Tr("已加入黑名单") : Tr("已移出黑名单"),
                    tone: value ? .warning : .success
                )
                await app.loadContacts()
                await app.loadChats()
            } else {
                friendMeta = previous
                app.applyFriendBlocked(
                    userId: id,
                    blocked: previousBlocked
                )
                app.show(Tr("没保存上，再试一次"))
            }
        }
    }

    private func removeFriend() {
        guard let id = peer?.id else { return }
        let removedChatIds = app.chats.filter {
            ($0.type ?? "direct") == "direct"
                && ($0.memberIds ?? []).contains(id)
        }.map(\.id)
        Task {
            if let err = await API.shared.removeFriend(userId: id) {
                app.show(err)
                return
            }
            app.applyFriendRemoved(userId: id)
            for chatId in removedChatIds {
                app.forgetChatHistory(chatId, notify: false)
            }
            await app.loadContacts()
            await app.loadChats()
            app.returnToChatsList()
            dismiss()
            onExitChat()
            app.show(Tr("已删除好友"), tone: .destructive)
        }
    }

    private func start(video: Bool) {
        let p = peer
        CallCenter.shared.start(peerId: p?.id ?? "",
                                name: p?.name ?? chat.name,
                                avatar: p?.avatarPath ?? "",
                                video: video)
        dismiss()
    }

    private func clearHistory() {
        Task {
            if let err = await API.shared.clearChat(chatId: chat.id) {
                app.show(err)
            } else {
                app.forgetChatHistory(chat.id)
                app.show(Tr("聊天记录已清空"))
            }
        }
    }

    private func deleteChat() {
        ChatDraftStore.shared.clear(chat.id)
        let through = app.beginChatDeletionLocally(chat)
        dismiss()
        onExitChat()
        app.show(Tr("正在删除…"))
        Task {
            if let err = await API.shared.deleteChat(
                chatId: chat.id,
                through: through
            ) {
                app.show(err + "；" + Tr("已在本机删除"))
                return
            }
            app.markChatVisibilitySynced(chat.id)
            await app.loadChats()
            app.show(Tr("已删除该聊天"))
        }
    }
}

struct GroupAddMembersView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    let chat: Chat

    let existing: [String]

    var onDone: ([String]) -> Void

    @State private var keyword = ""
    @State private var picked: Set<String> = []
    @State private var busy = false

    private var candidates: [User] {
        let set = Set(existing)
        let base = app.contacts.filter { !set.contains($0.id) && $0.id != app.me?.id }
        guard !keyword.isEmpty else { return base }
        return base.filter { $0.name.contains(keyword) }
    }

    private var selectedUsers: [User] {
        guard !picked.isEmpty else { return [] }
        return app.contacts.filter { picked.contains($0.id) }
    }

    private var inviteInfo: GroupInviteCardInfo {
        GroupInviteCardInfo(
            groupId: chat.id,
            groupName: chat.name,
            avatar: chat.avatar ?? "",
            memberIds: Array(
                (chat.memberIds ?? []).prefix(
                    GroupMosaicGeometry.previewMemberLimit
                )
            ),
            memberCount: chat.memberCount ?? 0,
            inviterId: app.me?.id ?? "",
            inviterName: app.me?.name ?? "",
            code: ""
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("邀请好友"), back: { dismiss() }) { EmptyView() }

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 14) {
                    GroupInviteGroupIdentityCard(
                        info: inviteInfo,
                        eyebrow: Tr("邀请好友"),
                        detail: Tr("选择好友后统一发送群聊邀请卡"),
                        avatarSize: 64
                    )

                    SearchBoxLeft(text: $keyword)

                    if !selectedUsers.isEmpty {
                        selectedFriendsSection
                    }

                    inviteListHeader

                    if candidates.isEmpty {
                        emptyCandidatesView
                    } else {
                        candidateList
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
            .allowsHitTesting(!busy)
            .opacity(busy ? 0.72 : 1)
            .animation(.easeOut(duration: 0.16), value: busy)
        }
        .background(GroupInviteVisual.pageFill.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            GroupInvitePrimaryButton(
                title: busy
                    ? Tr("发送中…")
                    : (picked.isEmpty
                       ? Tr("选择好友")
                       : Tr("发送邀请") + " \(picked.count) " + Tr("人")),
                symbol: "person.badge.plus",
                busy: busy,
                enabled: !picked.isEmpty
            ) { submit() }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, max(8, L.safeBottom * 0.34))
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Rectangle()),
                    showsEdge: false
                )
                .ignoresSafeArea(edges: .bottom)
            }
        }
    }

    private var selectedFriendsSection: some View {
        GroupInviteSurface(padding: 12, cornerRadius: 18) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text(Tr("已选择") + " \(selectedUsers.count) " + Tr("位好友"))
                        .font(pf(13, .semibold))
                        .foregroundColor(C.label)
                    Spacer(minLength: 0)
                    Button {
                        withAnimation(.easeOut(duration: 0.16)) {
                            picked.removeAll()
                        }
                    } label: {
                        Text(Tr("清除"))
                            .font(pf(13, .semibold))
                            .foregroundColor(GroupInviteVisual.accentDeep)
                            .padding(.horizontal, 8)
                            .frame(height: 30)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("清除已选好友"))
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 13) {
                        ForEach(selectedUsers) { user in
                            selectedFriendChip(user)
                        }
                    }
                    .padding(.trailing, 2)
                }
            }
        }
        .transition(.opacity)
    }

    private func selectedFriendChip(_ user: User) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.16)) {
                picked.remove(user.id)
            }
            SystemHaptics.selection()
        } label: {
            VStack(spacing: 5) {
                ZStack(alignment: .topTrailing) {
                    Avatar(
                        path: user.avatarPath,
                        size: 48,
                        radius: 24,
                        circle: true
                    )

                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, C.subLabel)
                        .background(C.cardBg, in: Circle())
                        .offset(x: 4, y: -4)
                }

                Text(user.name)
                    .font(pf(11.5, .medium))
                    .foregroundColor(C.label)
                    .lineLimit(1)
                    .frame(width: 60)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Tr("移除") + " " + user.name)
    }

    private var inviteListHeader: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(keyword.isEmpty ? Tr("可邀请好友") : Tr("搜索结果"))
                .font(pf(13, .semibold))
                .foregroundColor(C.subLabel)
            Spacer(minLength: 0)
            if !candidates.isEmpty {
                Text("\(candidates.count)")
                    .font(pf(12, .medium))
                    .foregroundColor(C.subLabel.opacity(0.86))
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 2)
    }

    private var candidateList: some View {
        LazyVStack(spacing: 0) {
            ForEach(candidates.indices, id: \.self) { index in
                let user = candidates[index]
                friendRow(
                    user,
                    showsDivider: index < candidates.count - 1
                )
            }
        }
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(C.cardBg)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(C.hairline.opacity(0.88), lineWidth: 0.6)
        }
    }

    private func friendRow(
        _ user: User,
        showsDivider: Bool
    ) -> some View {
        let selected = picked.contains(user.id)
        return Button {
            withAnimation(.easeOut(duration: 0.16)) {
                if selected {
                    picked.remove(user.id)
                } else {
                    picked.insert(user.id)
                }
            }
            SystemHaptics.selection()
        } label: {
            HStack(spacing: 12) {
                SelectionCheck(
                    selected: selected,
                    size: 22,
                    tint: GroupInviteVisual.accent,
                    idleInk: C.subLabel
                )

                Avatar(
                    path: user.avatarPath,
                    size: 42,
                    radius: 21,
                    circle: true
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(user.name)
                        .nicknameStyle(.contact)
                        .foregroundColor(C.label)
                        .lineLimit(1)

                    if let username = user.username, !username.isEmpty {
                        Text("@" + username)
                            .font(pf(12.5))
                            .foregroundColor(C.subLabel)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(height: 64)
            .background(C.cardBg)
            .overlay(alignment: .bottom) {
                if showsDivider {
                    HairLine(inset: 102)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(GroupInviteRowButtonStyle())
        .accessibilityLabel(user.name)
        .accessibilityValue(selected ? Tr("已选择") : Tr("未选择"))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var emptyCandidatesView: some View {
        GroupInviteSurface(padding: 24, cornerRadius: 18) {
            VStack(spacing: 10) {
                Image(systemName: keyword.isEmpty
                      ? "person.2.slash"
                      : "magnifyingglass")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(C.subLabel.opacity(0.84))
                    .frame(width: 48, height: 48)
                    .background(
                        C.searchBg,
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )

                Text(keyword.isEmpty
                     ? Tr("没有可以邀请的好友了")
                     : Tr("没有找到相关好友"))
                    .font(pf(15, .semibold))
                    .foregroundColor(C.label)

                Text(keyword.isEmpty
                     ? Tr("添加好友后，可以在这里邀请加入群聊")
                     : Tr("换一个名字或账号关键词试试"))
                    .font(pf(12.5))
                    .foregroundColor(C.subLabel)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func submit() {
        guard !picked.isEmpty, !busy else { return }
        busy = true
        let contactMap = Dictionary(
            app.contacts.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let targets: [GroupInviteDelivery.Target] = picked.compactMap { id in
            guard let user = contactMap[id] ?? app.contact(for: id) else {
                return nil
            }
            let existingChat = app.chats.first { chat in
                (chat.type ?? "direct") == "direct"
                    && (chat.memberIds ?? []).contains(user.id)
            }
            return GroupInviteDelivery.Target(
                userId: user.id,
                userName: user.name,
                preferredChatId: existingChat?.id
            )
        }
        guard !targets.isEmpty else {
            busy = false
            app.show(Tr("没有可邀请的好友"))
            return
        }
        Task { @MainActor in
            let invite = await API.shared.groupInvite(chatId: chat.id)
            guard !invite.code.isEmpty else {
                busy = false
                app.show(Tr("群邀请生成失败，请稍后重试"))
                return
            }
            let info = GroupInviteCardInfo(
                groupId: chat.id,
                groupName: chat.name,
                avatar: chat.avatar ?? "",
                memberIds: Array(
                    (chat.memberIds ?? []).prefix(
                        GroupMosaicGeometry.previewMemberLimit
                    )
                ),
                memberCount: chat.memberCount ?? 0,
                inviterId: app.me?.id ?? "",
                inviterName: app.me?.name ?? "",
                code: invite.code,
                inviteURL: invite.url
            )
            let content = info.jsonString
            let outcomes = await GroupInviteDelivery.deliver(
                targets: targets,
                content: content
            )
            let delivered = outcomes
                .filter { $0.error == nil }
                .map(\.userName)
            busy = false
            guard !delivered.isEmpty else {
                CrashCatcher.note(
                    "群邀请",
                    "发送失败：" + (outcomes.first?.error ?? "未知错误")
                )
                app.show(Tr("群邀请发送失败，请稍后重试"))
                return
            }
            onDone(delivered)
            dismiss()
        }
    }
}

private enum GroupInviteDelivery {
    struct Target: Sendable {
        let userId: String
        let userName: String
        let preferredChatId: String?
    }

    struct Outcome: Sendable {
        let userId: String
        let userName: String
        let error: String?
    }

    static func deliver(
        targets: [Target],
        content: String
    ) async -> [Outcome] {
        guard !targets.isEmpty else { return [] }
        let concurrency = min(4, targets.count)
        return await withTaskGroup(of: Outcome.self) { group in
            var nextIndex = 0
            for _ in 0..<concurrency {
                let target = targets[nextIndex]
                nextIndex += 1
                group.addTask {
                    await deliverOne(target: target, content: content)
                }
            }
            var outcomes: [Outcome] = []
            outcomes.reserveCapacity(targets.count)
            while let outcome = await group.next() {
                outcomes.append(outcome)
                if nextIndex < targets.count {
                    let target = targets[nextIndex]
                    nextIndex += 1
                    group.addTask {
                        await deliverOne(target: target, content: content)
                    }
                }
            }
            return outcomes
        }
    }

    private static func deliverOne(
        target: Target,
        content: String
    ) async -> Outcome {
        let clientId = UUID().uuidString.lowercased()
        var preferredChatId = target.preferredChatId
        var lastError = "网络未确认送达"
        for attempt in 0..<2 {
            do {
                let chatId: String
                if let preferredChatId, !preferredChatId.isEmpty {
                    chatId = preferredChatId
                } else {
                    chatId = try await API.shared.directChat(
                        userId: target.userId
                    ).id
                }
                if let sent = try await API.shared.send(
                    chatId: chatId,
                    kind: "card",
                    content: content,
                    clientId: clientId
                ), !sent.id.isEmpty {
                    return Outcome(
                        userId: target.userId,
                        userName: target.userName,
                        error: nil
                    )
                }
                lastError = "服务器没有确认邀请卡"
            } catch {
                lastError = (error as? LocalizedError)?.errorDescription
                    ?? error.localizedDescription
                // A cached direct conversation can be stale after reinstall or
                // account repair. Re-resolve it on the single retry.
                preferredChatId = nil
            }
            if attempt == 0 {
                try? await Task.sleep(nanoseconds: 380_000_000)
            }
        }
        return Outcome(
            userId: target.userId,
            userName: target.userName,
            error: lastError
        )
    }
}

private struct InfoConsoleSurface: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let shape = RoundedRectangle(
            cornerRadius: ChatInfoLayout.cardRadius,
            style: .continuous
        )
        shape
            .fill(C.cardBg)
            .overlay {
                shape.fill(
                    RadialGradient(
                        colors: [
                            AppSemanticColor.highlight.opacity(
                                scheme == .dark ? 0.10 : 0.065
                            ),
                            Color.clear
                        ],
                        center: .topTrailing,
                        startRadius: 0,
                        endRadius: 230
                    )
                )
            }
            .overlay {
                shape.stroke(C.hairline.opacity(0.62), lineWidth: 0.6)
            }
    }
}

private struct InfoSignalAvatar<Content: View>: View {
    let size: CGFloat
    let radius: CGFloat
    var online = false
    let content: Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lit = false

    init(
        size: CGFloat,
        radius: CGFloat,
        online: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.size = size
        self.radius = radius
        self.online = online
        self.content = content()
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppSemanticColor.highlight.opacity(0.14),
                        lineWidth: 0.8)
                .frame(width: size + 14, height: size + 14)

            Circle()
                .trim(from: 0.06, to: 0.34)
                .stroke(
                    AppSemanticColor.highlight.opacity(lit ? 0.62 : 0),
                    style: StrokeStyle(lineWidth: 1.35, lineCap: .round)
                )
                .frame(width: size + 14, height: size + 14)
                .rotationEffect(.degrees(lit ? 0 : 24))

            content
                .frame(width: size, height: size)
                .clipShape(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(
                            Color.white.opacity(lit ? 0.32 : 0.18),
                            lineWidth: 0.65
                        )
                }

            if online {
                Circle()
                    .fill(AppSemanticColor.positive)
                    .frame(width: 11, height: 11)
                    .overlay {
                        Circle().stroke(C.cardBg, lineWidth: 2)
                    }
                    .offset(x: size * 0.34, y: size * 0.34)
            }
        }
        .frame(width: size + 18, height: size + 18)
        .onAppear {
            guard !lit else { return }
            if reduceMotion {
                lit = true
            } else {
                withAnimation(.easeOut(duration: 0.42)) {
                    lit = true
                }
            }
        }
    }
}

private struct InfoConsoleButton: View {
    let symbol: String
    let title: String
    let action: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(
                            AppSemanticColor.highlight.opacity(
                                scheme == .dark ? 0.13 : 0.085
                            )
                        )
                    Image(systemName: symbol)
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(AppSemanticColor.highlight)
                }
                .frame(width: 38, height: 38)

                Text(title)
                    .font(pf(11, .medium))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 72)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        Color.primary.opacity(scheme == .dark ? 0.045 : 0.028)
                    )
            }
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(C.hairline.opacity(0.58), lineWidth: 0.55)
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
        }
        .buttonStyle(MenuPressStyle())
        .accessibilityLabel(title)
    }
}

private struct ChatInfoSectionTitle: View {
    var index: String? = nil
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let index {
                Text(index)
                    .font(.system(size: 10, weight: .semibold,
                                  design: .monospaced))
                    .tracking(0.6)
                    .foregroundColor(C.subLabel.opacity(0.54))
            }
            Text(text)
                .font(pf(12.5, .semibold))
                .foregroundColor(C.subLabel.opacity(0.92))
                .tracking(0.15)
            Spacer(minLength: 0)
        }
            .padding(.horizontal, ChatInfoLayout.contentInset)
            .padding(.top, 18)
            .padding(.bottom, 6)
    }
}

private struct ChatInfoTextRow: View {
    let title: String
    var subtitle: String? = nil
    var value: String? = nil
    var destructive = false
    var symbol: String? = nil
    var symbolTint: Color = AppSemanticColor.accent
    var tap: () -> Void

    var body: some View {
        Button(action: tap) {
            HStack(spacing: 12) {
                if let symbol, !symbol.isEmpty {
                    Image(systemName: symbol)
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(symbolTint)
                        .frame(
                            width: ChatInfoLayout.iconTileSize,
                            height: ChatInfoLayout.iconTileSize
                        )
                        .background(
                            RoundedRectangle(
                                cornerRadius: 8,
                                style: .continuous
                            )
                            .fill(symbolTint.opacity(0.10))
                        )
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(pf(16))
                        .foregroundColor(destructive
                            ? AppSemanticColor.danger
                            : C.label)
                        .lineLimit(1)
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(pf(12.5))
                            .foregroundColor(C.subLabel)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 10)
                if let value, !value.isEmpty {
                    Text(value)
                        .font(pf(15))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                        .truncationMode(.middle)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(C.subLabel.opacity(0.50))
                }
            }
            .padding(.horizontal, ChatInfoLayout.contentInset)
            .frame(minHeight: ChatInfoLayout.rowMinHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
    }
}

private struct ChatInfoToggleRow: View {
    let title: String
    var subtitle: String? = nil
    let isOn: Bool
    var symbol: String? = nil
    var symbolTint: Color = AppSemanticColor.accent
    let onChange: (Bool) -> Void

    var body: some View {
        HStack(spacing: 12) {
            if let symbol, !symbol.isEmpty {
                Image(systemName: symbol)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(symbolTint)
                    .frame(
                        width: ChatInfoLayout.iconTileSize,
                        height: ChatInfoLayout.iconTileSize
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(symbolTint.opacity(0.10))
                    )
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(pf(16))
                    .foregroundColor(C.label)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Toggle("", isOn: Binding(get: { isOn }, set: onChange))
                .labelsHidden()
                .tint(AppSemanticColor.accent)
        }
        .padding(.horizontal, ChatInfoLayout.contentInset)
        .frame(minHeight: ChatInfoLayout.rowMinHeight)
    }
}

private struct ChatInfoDivider: View {
    var inset: CGFloat = ChatInfoLayout.contentInset
    var body: some View { HairLine(inset: inset) }
}

private struct ChatInfoTextButton: View {
    let title: String
    var color: Color = AppSemanticColor.accent
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            Text(title)
                .font(pf(13.5, .medium))
                .foregroundColor(color)
                .padding(.horizontal, 12)
                .frame(height: 30)
        }
        .buttonStyle(MenuPressStyle())
    }
}

private struct ChatInfoDangerRow: View {
    let title: String
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            Text(title)
                .font(pf(16, .medium))
                .foregroundColor(AppSemanticColor.danger)
                .frame(maxWidth: .infinity)
                .frame(height: ChatInfoLayout.rowMinHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
    }
}
