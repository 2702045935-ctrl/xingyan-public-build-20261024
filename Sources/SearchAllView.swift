import SwiftUI
import XingyanVideoFeature

struct SearchAllData: Decodable {
    struct Person: Decodable, Hashable, Identifiable { var id: String; var name: String?; var username: String?; var avatar: String? }
    struct Group: Decodable, Hashable, Identifiable { var id: String; var name: String?; var avatar: String?; var members: Int? }
    struct Post: Decodable, Hashable, Identifiable { var id: String; var author: String?; var content: String?; var images: [String]?; var createdAt: String? }
    struct Video: Decodable, Hashable, Identifiable { var id: String; var title: String?; var cover: String?; var author: String? }
    struct ChatHit: Decodable, Hashable, Identifiable {
        var chatId: String
        var isGroup: Bool?
        var chatTitle: String?
        var peerId: String?
        var messageId: String
        var sender: String?
        var text: String?
        var at: String?
        var id: String { messageId }
    }
    var people: [Person]?
    var groups: [Group]?
    var moments: [Post]?
    var videos: [Video]?
    var messages: [ChatHit]?
    var suggestions: [String]?
}

private struct SearchScopePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.80 : 1)
            .animation(.easeOut(duration: 0.09), value: configuration.isPressed)
    }
}

struct SearchAllView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var q = ""
    @State private var scope = "all"
    @State private var data: SearchAllData?
    @State private var searching = false
    @State private var searchFailed = false
    @State private var history: [String] = ContactSearchHistory.load()
    @FocusState private var focused: Bool
    @State private var task: Task<Void, Never>?

    @State private var pickedUser: User?
    @State private var showMoments = false
    @State private var showChannels = false
    @State private var showPlugins = false
    @State private var showBrowser = false
    @State private var showDrop = false

    private let scopes: [(String, String)] = [
        ("all", "全部"), ("people", "联系人"), ("groups", "群聊"),
        ("moments", "生活圈"), ("videos", "视频号"), ("messages", "聊天记录")
    ]

    private struct ToolHit: Identifiable {
        let id: String
        let title: String
        let sub: String
        let symbol: String
        let keywords: String
    }

    private let tools: [ToolHit] = [
        ToolHit(id: "ai", title: "小星 AI", sub: "问答、创作、联网搜索与文件阅读",
                symbol: "sparkles", keywords: "小星 AI ai 人工智能 星言助手 小星助手 官方助手 电话 通话 语音 问答 创作 搜索 助手 官方工具 工具"),
        ToolHit(id: "browser", title: "内置浏览器", sub: "在星言里搜索和打开网页",
                symbol: "safari", keywords: "内置浏览器 浏览器 网页 网站 打开网页 搜索 官方工具 工具"),
        ToolHit(id: "drop", title: "文件快传", sub: "面对面传照片、视频和文件",
                symbol: "dot.radiowaves.left.and.right", keywords: "文件快传 快传 文件 传文件 文件传输 面对面 传输 官方工具 工具")
    ]

    private var matchedTools: [ToolHit] {
        let key = q.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !key.isEmpty else { return [] }
        return tools.filter {
            $0.title.lowercased().contains(key) || $0.keywords.lowercased().contains(key)
        }
    }

    private var searchBrowserURL: URL {
        let text = q.trimmingCharacters(in: .whitespacesAndNewlines)
        if let direct = URL(string: text),
           ["http", "https"].contains(direct.scheme?.lowercased() ?? "") {
            return direct
        }
        let query = text.addingPercentEncoding(
            withAllowedCharacters: .urlQueryAllowed
        ) ?? ""
        return URL(string: "https://www.baidu.com/s?wd=" + query)
            ?? URL(string: "https://www.baidu.com")!
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    SVGIcon(markup: I.searchSmall, size: 16, color: C.searchIcon)
                    TextField("", text: $q, prompt: Text(Tr("搜索")).foregroundColor(C.searchIcon))
                        .font(systemTextFont(17, .regular, relativeTo: .body))
                        .foregroundColor(C.label)
                        .focused($focused)
                        .submitLabel(.search)
                        .onSubmit { remember() }
                    if !q.isEmpty {
                        Button { q = ""; data = nil } label: {
                            Image(systemName: "xmark.circle.fill").font(.system(size: 15)).foregroundColor(C.searchIcon)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 36)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(C.searchBg))
                Button(Tr("取消")) { dismiss() }
                    .font(systemTextFont(17, .regular, relativeTo: .body))
                    .foregroundColor(C.label)
                    .buttonStyle(MenuPressStyle())
            }
            .padding(.horizontal, 12)
            .padding(.top, L.safeTop)
            .padding(.bottom, 8)
            .background(C.chatsTopBg.ignoresSafeArea(edges: .top))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 22) {
                    ForEach(scopes, id: \.0) { s in
                        Button {
                            scope = s.0
                            runSearch()
                        } label: {
                            VStack(spacing: 5) {
                                Text(Tr(s.1))
                                    .font(systemTextFont(
                                        15,
                                        scope == s.0 ? .semibold : .regular,
                                        relativeTo: .subheadline
                                    ))
                                    .foregroundColor(
                                        scope == s.0 ? C.green : C.label
                                    )
                                Capsule(style: .continuous)
                                    .fill(scope == s.0 ? C.green : Color.clear)
                                    .frame(width: 18, height: 2.5)
                            }
                            .frame(height: 38, alignment: .bottom)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(SearchScopePressStyle())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 1)
            }
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(C.hairline.opacity(0.55))
                    .frame(height: 0.5)
            }

            ScrollView {
                VStack(spacing: 0) {
                    if q.isEmpty {
                        if history.isEmpty {
                            VStack(spacing: 8) {
                                SVGIcon(markup: I.searchBig, size: 42, color: C.subLabel)
                                Text(Tr("搜聊天记录、联系人、群聊、朋友圈、视频号"))
                                    .font(systemTextFont(
                                        15,
                                        .regular,
                                        relativeTo: .subheadline
                                    ))
                                    .foregroundColor(C.subLabel)
                            }
                            .frame(maxWidth: .infinity).padding(.top, 60)
                        } else {
                            HStack {
                                Text(Tr("最近搜索"))
                                    .font(systemTextFont(
                                        13,
                                        .semibold,
                                        relativeTo: .footnote
                                    ))
                                    .foregroundColor(C.subLabel)
                                Spacer(minLength: 0)
                                Button {
                                    ContactSearchHistory.clear(); history = []
                                } label: {
                                    Text(Tr("清空"))
                                        .font(systemTextFont(
                                            13,
                                            .regular,
                                            relativeTo: .footnote
                                        ))
                                        .foregroundColor(C.subLabel)
                                }
                                .buttonStyle(MenuPressStyle())
                            }
                            .padding(.horizontal, 16).frame(height: 34)
                            ForEach(history, id: \.self) { h in
                                Button { q = h; runSearch() } label: {
                                    HStack(spacing: 8) {
                                        SVGIcon(markup: I.searchSmall, size: 15, color: C.subLabel)
                                        Text(Tr(h))
                                            .font(systemTextFont(
                                                15,
                                                .regular,
                                                relativeTo: .subheadline
                                            ))
                                            .foregroundColor(C.label)
                                        Spacer(minLength: 0)
                                    }
                                    .padding(.horizontal, 16).frame(height: 46)
                                    .background(C.cardBg).contentShape(Rectangle())
                                }
                                .buttonStyle(MenuPressStyle())
                                HairLine(inset: 16)
                            }
                        }
                    } else if searching && data == nil {
                        VStack(spacing: 10) {
                            ProgressView()
                            Text(Tr("正在搜索…"))
                                .font(systemTextFont(
                                    13,
                                    .regular,
                                    relativeTo: .footnote
                                ))
                                .foregroundColor(C.subLabel)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 44)
                    } else if searchFailed && data == nil {
                        VStack(spacing: 9) {
                            Image(systemName: "wifi.exclamationmark")
                                .font(.system(size: 30, weight: .light))
                                .foregroundColor(C.subLabel)
                            Text(Tr("搜索暂时不可用"))
                                .font(systemTextFont(
                                    17,
                                    .semibold,
                                    relativeTo: .headline
                                ))
                                .foregroundColor(C.label)
                            Text(Tr("检查网络后再试一次"))
                                .font(systemTextFont(
                                    15,
                                    .regular,
                                    relativeTo: .subheadline
                                ))
                                .foregroundColor(C.subLabel)
                            Button(Tr("重新搜索")) { runSearch() }
                                .font(systemTextFont(
                                    15,
                                    .medium,
                                    relativeTo: .subheadline
                                ))
                                .foregroundColor(C.green)
                                .padding(.horizontal, 14)
                                .frame(height: 34)
                                .background(C.green.opacity(0.10), in: Capsule())
                                .buttonStyle(MenuPressStyle())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 46)
                    } else {
                        if searching {
                            ProgressView()
                                .controlSize(.small)
                                .frame(maxWidth: .infinity)
                                .padding(.top, 8)
                        }
                        if searchFailed {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.circle.fill")
                                    .foregroundStyle(C.orange)
                                Text(Tr("结果可能没有更新"))
                                    .font(systemTextFont(
                                        13,
                                        .regular,
                                        relativeTo: .footnote
                                    ))
                                    .foregroundStyle(C.subLabel)
                                Spacer(minLength: 0)
                                Button(Tr("重试")) { runSearch() }
                                    .font(systemTextFont(
                                        13,
                                        .semibold,
                                        relativeTo: .footnote
                                    ))
                                    .foregroundStyle(C.green)
                                    .buttonStyle(MenuPressStyle())
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 34)
                            .background(C.orange.opacity(0.07))
                        }
                        results
                    }
                    Spacer().frame(height: 30)
                }
            }
            .background(C.pageBg)
        }
        .background(C.chatsTopBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .onAppear { focused = true }
        .onChange(of: q) { _ in runSearch() }
        .sheet(item: $pickedUser) { u in
            NavigationView {
                ContactCardView(user: u,
                                onOpenChat: { chat in
                                    pickedUser = nil
                                    app.openChatViaList(chat)
                                },
                                onOpenMoments: { _ in
                                    pickedUser = nil
                                    showMoments = true
                                })
            }
            .environmentObject(app)
        }
        .fullScreenCover(isPresented: $showMoments) { MomentsView().environmentObject(app) }
        .fullScreenCover(isPresented: $showChannels) { ChannelsView().environmentObject(app) }
        .fullScreenCover(isPresented: $showPlugins) { PluginsView().environmentObject(app) }
        .fullScreenCover(isPresented: $showBrowser) {
            SafariSheet(url: searchBrowserURL)
        }
        .fullScreenCover(isPresented: $showDrop) {
            FaceToFaceFileSheet(rows: [],
                                avatar: app.me?.avatarPath ?? "",
                                name: app.me?.name ?? "")
                .environmentObject(app)
        }
    }

    @ViewBuilder private var results: some View {
        let d = data
        let people = d?.people ?? []
        let groups = d?.groups ?? []
        let moments = d?.moments ?? []
        let videos = d?.videos ?? []
        let msgs = d?.messages ?? []
        if people.isEmpty && groups.isEmpty && moments.isEmpty && videos.isEmpty
            && msgs.isEmpty && matchedTools.isEmpty {
            VStack(spacing: 8) {
                SVGIcon(markup: I.searchBig, size: 42, color: C.subLabel)
                Text(Tr("没有找到") + "「" + q + "」" + Tr("相关的内容"))
                    .font(systemTextFont(
                        15,
                        .regular,
                        relativeTo: .subheadline
                    ))
                    .foregroundColor(C.subLabel)
            }
            .frame(maxWidth: .infinity).padding(.top, 60)
        }
        if !people.isEmpty {
            SearchResultSectionCard(title: Tr("联系人"), count: people.count) {
                VStack(spacing: 0) {
                    ForEach(people) { p in
                        row(tap: {
                            remember()
                            pickedUser = User(id: p.id)
                        }) {
                            Avatar(path: p.avatar ?? "",
                                   size: SearchResultMetrics.avatarSide,
                                   radius: SearchResultMetrics.avatarSide / 2,
                                   circle: true)
                            VStack(alignment: .leading, spacing: 3) {
                                highlightMatch(p.name ?? "", q)
                                    .font(systemTextFont(
                                        17,
                                        .regular,
                                        relativeTo: .body
                                    ))
                                    .foregroundColor(C.label)
                                if let u = p.username, !u.isEmpty {
                                    highlightMatch(u, q)
                                        .font(systemTextFont(
                                            15,
                                            .regular,
                                            relativeTo: .subheadline
                                        ))
                                        .foregroundColor(C.subLabel)
                                }
                            }
                        }
                    }
                }
            }
        }
        if !groups.isEmpty {
            SearchResultSectionCard(title: Tr("群聊"), count: groups.count) {
                VStack(spacing: 0) {
                    ForEach(groups) { g in
                        row(tap: {
                            remember()
                            openChat(g.id)
                        }) {
                            Avatar(path: g.avatar ?? "",
                                   size: SearchResultMetrics.avatarSide,
                                   radius: 13,
                                   group: true)
                            VStack(alignment: .leading, spacing: 3) {
                                highlightMatch(g.name ?? "", q)
                                    .font(systemTextFont(
                                        17,
                                        .regular,
                                        relativeTo: .body
                                    ))
                                    .foregroundColor(C.label)
                                Text(Tr("\((g.members ?? 0)) 人"))
                                    .font(systemTextFont(
                                        15,
                                        .regular,
                                        relativeTo: .subheadline
                                    ))
                                    .foregroundColor(C.subLabel)
                            }
                        }
                    }
                }
            }
        }
        if !msgs.isEmpty {
            SearchResultSectionCard(title: Tr("聊天记录"), count: msgs.count) {
                VStack(spacing: 0) {
                    ForEach(msgs) { m in
                        row(tap: {
                            remember()
                            openMessage(m)
                        }) {
                            let chat = app.chats.first(where: { $0.id == m.chatId })
                            Avatar(path: chat?.avatar ?? "",
                                   size: SearchResultMetrics.avatarSide,
                                   radius: (m.isGroup ?? false)
                                        ? 13 : SearchResultMetrics.avatarSide / 2,
                                   group: m.isGroup ?? false)
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(m.chatTitle ?? "")
                                        .font(systemTextFont(
                                            17,
                                            .regular,
                                            relativeTo: .body
                                        ))
                                        .foregroundColor(C.label)
                                        .lineLimit(1)
                                    if m.isGroup ?? false {
                                        Text(Tr("群"))
                                            .font(systemTextFont(
                                                11,
                                                .semibold,
                                                relativeTo: .caption2
                                            ))
                                            .foregroundColor(C.subLabel)
                                            .padding(.horizontal, 5)
                                            .frame(height: 17)
                                            .background(C.controlSurface,
                                                        in: Capsule())
                                    }
                                    Spacer(minLength: 0)
                                    Text(shortDate(m.at))
                                        .font(systemTextFont(
                                            13,
                                            .regular,
                                            relativeTo: .footnote
                                        ))
                                        .foregroundColor(C.subLabel)
                                }
                                highlightMatch(m.text ?? "", q)
                                    .font(systemTextFont(
                                        15,
                                        .regular,
                                        relativeTo: .subheadline
                                    ))
                                    .foregroundColor(C.subLabel)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
        }
        if !moments.isEmpty {
            SearchResultSectionCard(title: Tr("朋友圈"), count: moments.count) {
                VStack(spacing: 0) {
                    ForEach(moments) { p in
                        row(tap: {
                            remember()
                            showMoments = true
                        }) {
                            Avatar(path: p.images?.first ?? "",
                                   size: SearchResultMetrics.avatarSide,
                                   radius: 10)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(p.author ?? Tr("生活圈"))
                                    .font(systemTextFont(
                                        17,
                                        .regular,
                                        relativeTo: .body
                                    ))
                                    .foregroundColor(C.label)
                                highlightMatch(p.content ?? "", q)
                                    .font(systemTextFont(
                                        15,
                                        .regular,
                                        relativeTo: .subheadline
                                    ))
                                    .foregroundColor(C.subLabel)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
        }
        if !videos.isEmpty {
            SearchResultSectionCard(title: Tr("视频号"), count: videos.count) {
                VStack(spacing: 0) {
                    ForEach(videos) { v in
                        row(tap: {
                            remember()
                            showChannels = true
                        }) {
                            Avatar(path: v.cover ?? "",
                                   size: SearchResultMetrics.avatarSide,
                                   radius: 10)
                                .overlay {
                                    Circle()
                                        .fill(Color.black.opacity(0.42))
                                        .frame(width: 24, height: 24)
                                        .overlay {
                                            Image(systemName: "play.fill")
                                                .font(.system(size: 9, weight: .bold))
                                                .foregroundStyle(.white)
                                                .offset(x: 1)
                                        }
                                }
                            VStack(alignment: .leading, spacing: 3) {
                                highlightMatch(v.title ?? "", q)
                                    .font(systemTextFont(
                                        17,
                                        .regular,
                                        relativeTo: .body
                                    ))
                                    .foregroundColor(C.label)
                                    .lineLimit(1)
                                Text(v.author ?? "")
                                    .font(systemTextFont(
                                        15,
                                        .regular,
                                        relativeTo: .subheadline
                                    ))
                                    .foregroundColor(C.subLabel)
                            }
                        }
                    }
                }
            }
        }
        if !matchedTools.isEmpty {
            SearchResultSectionCard(title: Tr("功能"), count: matchedTools.count) {
                VStack(spacing: 0) {
                    ForEach(matchedTools) { tool in
                        row(tap: {
                            remember()
                            if tool.id == "browser" { showBrowser = true }
                            else if tool.id == "drop" { showDrop = true }
                            else { showPlugins = true }
                        }) {
                            Image(systemName: tool.symbol)
                                .font(.system(size: 19, weight: .medium))
                                .foregroundColor(C.green)
                                .frame(width: SearchResultMetrics.avatarSide,
                                       height: SearchResultMetrics.avatarSide)
                                .background(C.green.opacity(0.10),
                                            in: RoundedRectangle(cornerRadius: 12,
                                                                 style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                highlightMatch(tool.title, q)
                                    .font(systemTextFont(
                                        17,
                                        .regular,
                                        relativeTo: .body
                                    ))
                                    .foregroundColor(C.label)
                                Text(tool.sub)
                                    .font(systemTextFont(
                                        15,
                                        .regular,
                                        relativeTo: .subheadline
                                    ))
                                    .foregroundColor(C.subLabel)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
        }
    }

    private func header(_ t: String, _ n: Int) -> some View {
        HStack {
            Text(t)
                .font(systemTextFont(
                    13,
                    .semibold,
                    relativeTo: .footnote
                ))
                .foregroundColor(C.subLabel)
            Spacer(minLength: 0)
            Text("\(n)")
                .font(systemTextFont(
                    13,
                    .medium,
                    relativeTo: .footnote
                ))
                .foregroundColor(C.subLabel.opacity(0.75)).monospacedDigit()
        }
        .padding(.horizontal, 16).frame(height: 32).background(C.pageBg)
    }

    private func row<Content: View>(tap: @escaping () -> Void, @ViewBuilder content: () -> Content) -> some View {
        Button(action: tap) {
            HStack(spacing: SearchResultMetrics.avatarGap) {
                content()
                Spacer(minLength: 0)
                Chevron(size: 8, line: 1.4)
            }
            .padding(.horizontal, SearchResultMetrics.rowHorizontalPadding)
            .frame(minHeight: SearchResultMetrics.rowMinHeight)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { SearchResultDivider() }
        }
        .buttonStyle(MenuPressStyle())
    }

    private func shortDate(_ s: String?) -> String {
        guard let s = s, s.count >= 16 else { return "" }
        return String(s.prefix(10))
    }

    private func remember() {
        guard !q.isEmpty else { return }
        ContactSearchHistory.add(q)
        history = ContactSearchHistory.load()
    }

    private func openChat(_ id: String) {
        if let c = app.chats.first(where: { $0.id == id }) {
            app.openChatViaList(c)
        } else {
            app.show(Tr("这个会话不在你的列表里"))
        }
    }

    private func openMessage(_ hit: SearchAllData.ChatHit) {
        guard let c = app.chats.first(where: { $0.id == hit.chatId }) else {
            app.show(Tr("这个会话不在你的列表里"))
            return
        }
        app.openChatViaList(c)
        ChatSearchJump.request(chatId: hit.chatId,
                               messageId: hit.messageId,
                               seq: nil)
    }

    private func runSearch() {
        task?.cancel()
        let key = q.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            data = nil
            searchFailed = false
            searching = false
            return
        }
        searchFailed = false
        searching = true
        task = Task {
            try? await Task.sleep(nanoseconds: 250_000_000)
            if Task.isCancelled { return }
            let got = try? await API.shared.searchAll(key, scope: scope)
            if Task.isCancelled { return }
            await MainActor.run {
                if let got {
                    data = got
                } else {
                    searchFailed = true
                }
                searching = false
            }
        }
    }
}
