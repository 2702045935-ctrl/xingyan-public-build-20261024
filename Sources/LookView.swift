import SwiftUI

struct LookAroundData: Codable {
    struct Friend: Codable, Hashable {
        var id: String?
        var name: String?
        var avatar: String?
    }

    struct Video: Codable, Hashable, Identifiable {
        var id: String
        var title: String?
        var cover: String?
        var author: String?
        var createdAt: String?
        var dur: Double?
        var likes: Int?
        var watched: Int?
        var friendsCount: Int?
        var friends: [Friend]?
    }

    struct Post: Codable, Hashable, Identifiable {
        var id: String
        var author: String?
        var authorId: String?
        var content: String?
        var images: [String]?
        var createdAt: String?
        var likeCount: Int?
        var commentCount: Int?
        var whoLiked: [Friend]?
    }

    struct Article: Codable, Hashable, Identifiable {
        var id: String
        var title: String
        var summary: String?
        var source: String?
        var url: String
        var cover: String?
        var category: String?
        var hot: Double?
        var publishedAt: Double?
        var rankScore: Double?
        var reason: String?
        var friendsCount: Int?
    }

    var videos: [Video]?
    var hot: [Video]?
    var moments: [Post]?
    var hotMoments: [Post]?
    var friendRecent: [Post]?
    var articles: [Article]?
    var friendArticles: [Article]?
    var curatedAt: Double?
}

private struct LookArticleOpen: Identifiable {
    let id = UUID()
    let url: URL
}

struct LookView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var data: LookAroundData?
    @State private var loading = true
    @State private var loadFailed = false
    @State private var tab = 1
    @State private var articleOpen: LookArticleOpen?
    @State private var recordedImpressions = Set<String>()
    @State private var categories: [String] = []
    @State private var visibleLimit = 100

    init() {
        if let cached = Self.cachedFeed() {
            _data = State(initialValue: cached)
            _loading = State(initialValue: false)
        }
    }

    private var articles: [LookAroundData.Article] {
        data?.articles ?? []
    }

    private var friendArticles: [LookAroundData.Article] {
        data?.friendArticles ?? []
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("看一看"), back: { dismiss() })
            tabBar

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0, pinnedViews: []) {
                    if loading && data == nil {
                        loadingState
                    } else {
                        content
                    }
                    Color.clear.frame(height: 26)
                }
            }
            .refreshable { await load(force: true) }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .task { await load(force: false) }
        .onChange(of: tab) { _ in
            visibleLimit = 100
            recordVisibleImpressions()
        }
        .fullScreenCover(item: $articleOpen) { item in
            ScannedWebBrowserView(url: item.url) {
                articleOpen = nil
            }
            .ignoresSafeArea()
        }
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            tabButton("朋友在看", index: 0)
            tabButton("精选", index: 1)
        }
        .frame(height: 42)
        .background(C.navBg.opacity(scheme == .dark ? 0.92 : 0.96))
        .overlay(alignment: .bottom) {
            HairLine()
        }
    }

    private func tabButton(_ title: String, index: Int) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.18)) {
                tab = index
            }
        } label: {
            VStack(spacing: 7) {
                Text(Tr(title))
                    .font(pf(16, tab == index ? .semibold : .regular))
                    .foregroundStyle(tab == index ? C.label : C.subLabel)
                Capsule()
                    .fill(tab == index ? C.green : .clear)
                    .frame(width: 22, height: 2.5)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var loadingState: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text(Tr("正在准备今天的内容"))
                .font(pf(13))
                .foregroundStyle(C.subLabel)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }

    @ViewBuilder
    private var content: some View {
        if tab == 0 {
            friendTab
        } else {
            selectedTab
        }
    }

    @ViewBuilder
    private var friendTab: some View {
        let friendVideos = data?.videos ?? []
        let liked = data?.moments ?? []
        let recent = data?.friendRecent ?? []

        if !friendArticles.isEmpty {
            sectionTitle(Tr("朋友都在看"))
            ForEach(friendArticles) { article in
                articleCard(article, rank: nil)
            }
        }
        if !friendVideos.isEmpty {
            sectionTitle(Tr("朋友在看视频"))
            ForEach(friendVideos) { video in
                videoCard(video)
            }
        }
        if !liked.isEmpty {
            sectionTitle(Tr("朋友点赞的文章"))
            ForEach(liked) { post in
                postCard(post, friends: post.whoLiked ?? [])
            }
        }
        if !recent.isEmpty {
            sectionTitle(Tr("朋友最近发布"))
            ForEach(recent) { post in
                postCard(post, friends: [])
            }
        }
        if friendArticles.isEmpty && friendVideos.isEmpty
            && liked.isEmpty && recent.isEmpty && articles.isEmpty {
            emptyState
        }
        if !articles.isEmpty {
            sectionTitle(Tr("大家也在看"))
            ForEach(Array(articles.prefix(12))) { article in
                articleCard(article, rank: nil)
            }
        }
    }

    @ViewBuilder
    private var selectedTab: some View {
        if articles.isEmpty {
            emptyState
        } else {
            if !categories.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(categories, id: \.self) { category in
                            Text(category)
                                .font(pf(11.5, .semibold))
                                .foregroundStyle(C.subLabel)
                                .padding(.horizontal, 11)
                                .frame(height: 28)
                                .background(
                                    C.floatingSurface,
                                    in: Capsule(style: .continuous)
                                )
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                }
            }
            let visible = Array(
                articles.prefix(visibleLimit).enumerated()
            )
            ForEach(visible, id: \.element.id) { row in
                articleCard(row.element, rank: row.offset + 1)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "eye.slash")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(C.subLabel)
            Text(Tr("今天还没有新内容"))
                .font(pf(15, .medium))
                .foregroundStyle(C.subLabel)
            Text(loadFailed
                 ? Tr("网络暂时不可用，下拉可以重新获取内容")
                 : Tr("稍后下拉刷新，我们会继续更新正规公开内容"))
                .font(pf(12.5))
                .foregroundStyle(C.subLabel)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 78)
    }

    private func sectionTitle(_ value: String) -> some View {
        HStack {
            Text(value)
                .font(pf(13.5, .semibold))
                .foregroundStyle(C.label)
            Spacer()
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
        .background(C.pageBg.opacity(0.96))
    }

    private func articleCard(_ article: LookAroundData.Article,
                             rank: Int?) -> some View {
        LookArticleCard(article: article, rank: rank) {
            guard let url = URL(string: article.url) else { return }
            recordEvent(article, type: "click")
            recordEvent(article, type: "read")
            articleOpen = LookArticleOpen(url: url)
        }
    }

    private func videoCard(_ video: LookAroundData.Video) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                ForEach(
                    Array((video.friends ?? []).prefix(3).enumerated()),
                    id: \.offset
                ) { _, friend in
                    Avatar(path: friend.avatar ?? "", size: 20, radius: 10)
                }
                Text((video.friendsCount ?? 0) > 0
                     ? Tr("\((video.friendsCount ?? 0)) 位朋友在看")
                     : Tr("\((video.watched ?? 0)) 人看过"))
                    .font(pf(12.5))
                    .foregroundColor(C.subLabel)
            }
            Text(video.title ?? "")
                .font(pf(15.5, .medium))
                .foregroundColor(C.label)
                .lineLimit(2)
            if let cover = video.cover, !cover.isEmpty {
                RemoteImage(path: cover, mode: .fill, maxSide: 900)
                    .frame(height: 180)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 8,
                                         style: .continuous)
                    )
            }
            HStack {
                Text(video.author ?? "")
                Spacer()
                Text("♡ \(video.likes ?? 0)")
            }
            .font(pf(12.5))
            .foregroundColor(C.subLabel)
        }
        .padding(14)
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }

    private func postCard(_ post: LookAroundData.Post,
                          friends: [LookAroundData.Friend]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if !friends.isEmpty {
                HStack(spacing: 6) {
                    ForEach(
                        Array(friends.prefix(3).enumerated()),
                        id: \.offset
                    ) { _, friend in
                        Avatar(path: friend.avatar ?? "", size: 20, radius: 10)
                    }
                    Text(
                        friends.compactMap(\.name).joined(separator: "、")
                            + Tr(" 在看")
                    )
                    .font(pf(12.5))
                    .foregroundColor(C.subLabel)
                }
            }
            HStack(spacing: 8) {
                Avatar(path: "", size: 30, radius: 15)
                Text(post.author ?? "")
                    .font(pf(14, .medium))
                    .foregroundColor(C.label)
                Spacer()
                Text(fmtShort(post.createdAt))
                    .font(pf(12))
                    .foregroundColor(C.subLabel)
            }
            if let content = post.content, !content.isEmpty {
                Text(content)
                    .font(pf(15))
                    .foregroundColor(C.label)
                    .lineLimit(3)
            }
            if let images = post.images, !images.isEmpty {
                HStack(spacing: 4) {
                    ForEach(
                        Array(images.prefix(3).enumerated()),
                        id: \.offset
                    ) { _, path in
                        RemoteImage(path: path, mode: .fill, maxSide: 600)
                            .frame(width: 96, height: 96)
                            .clipShape(
                                RoundedRectangle(cornerRadius: 6,
                                                 style: .continuous)
                            )
                    }
                }
            }
            HStack(spacing: 14) {
                Text("♡ \(post.likeCount ?? 0)")
                Text(Lang.isJapanese
                     ? "\(post.commentCount ?? 0) 件のコメント"
                     : "评论 \(post.commentCount ?? 0)")
            }
            .font(pf(12.5))
            .foregroundColor(C.subLabel)
        }
        .padding(14)
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }

    private func fmtShort(_ raw: String?) -> String {
        guard let raw, raw.count >= 16 else { return "" }
        let start = raw.index(raw.startIndex, offsetBy: 5)
        let end = raw.index(raw.startIndex, offsetBy: 16)
        return String(raw[start..<end]).replacingOccurrences(of: "T", with: " ")
    }

    private func recordVisibleImpressions() {
        let visible = tab == 0
            ? Array(friendArticles.prefix(20))
            : Array(articles.prefix(20))
        let fresh = visible.filter {
            !recordedImpressions.contains($0.id)
        }
        guard !fresh.isEmpty else { return }
        fresh.forEach { recordedImpressions.insert($0.id) }
        let events = fresh.map {
            [
                "itemId": $0.id,
                "type": "impression",
                "at": Date().timeIntervalSince1970 * 1000
            ]
        }
        Task { await API.shared.lookEvents(events) }
    }

    private func recordEvent(_ article: LookAroundData.Article,
                             type: String) {
        Task {
            await API.shared.lookEvents([
                [
                    "itemId": article.id,
                    "type": type,
                    "at": Date().timeIntervalSince1970 * 1000
                ]
            ])
        }
    }

    private func load(force: Bool) async {
        loading = data == nil
        loadFailed = false
        do {
            let fresh = try await fetchWithTimeout()
            data = fresh
            Self.storeCachedFeed(fresh)
            categories = Array(
                Set(
                    (data?.articles ?? [])
                        .compactMap(\.category)
                        .filter { !$0.isEmpty }
                )
            )
            .sorted()
            .prefix(5)
            .map { $0 }
            visibleLimit = 100
        } catch {
            if data == nil {
                data = LookAroundData()
                loadFailed = true
            }
        }
        loading = false
        recordVisibleImpressions()
    }

    private func fetchWithTimeout() async throws -> LookAroundData {
        try await withThrowingTaskGroup(of: LookAroundData.self) { group in
            group.addTask { try await API.shared.lookAround() }
            group.addTask {
                try await Task.sleep(nanoseconds: 6_000_000_000)
                throw CancellationError()
            }
            defer { group.cancelAll() }
            guard let first = try await group.next() else {
                throw CancellationError()
            }
            return first
        }
    }

    private static var cacheURL: URL {
        FileManager.default.urls(
            for: .cachesDirectory,
            in: .userDomainMask
        )[0].appendingPathComponent("lookaround-cache-v1.json")
    }

    private static func cachedFeed() -> LookAroundData? {
        guard let data = try? Data(contentsOf: cacheURL) else { return nil }
        return try? JSONDecoder().decode(LookAroundData.self, from: data)
    }

    private static func storeCachedFeed(_ value: LookAroundData) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: cacheURL, options: .atomic)
    }
}

private struct LookArticleCard: View {
    let article: LookAroundData.Article
    let rank: Int?
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(alignment: .top, spacing: 12) {
                if let rank {
                    Text("\(rank)")
                        .font(pfStyled(
                            size: rank <= 3 ? 17 : 14,
                            weight: rank <= 3 ? .bold : .semibold,
                            design: .rounded
                        ))
                        .monospacedDigit()
                        .foregroundStyle(rank <= 3 ? C.red : C.subLabel)
                        .frame(width: 25, alignment: .leading)
                        .padding(.top, rank <= 3 ? 0 : 2)
                }

                VStack(alignment: .leading, spacing: 7) {
                    Text(article.title)
                        .font(pf(16, .semibold))
                        .foregroundStyle(C.label)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    if let summary = article.summary, !summary.isEmpty {
                        Text(summary)
                            .font(pf(12.5))
                            .foregroundStyle(C.subLabel)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    HStack(spacing: 6) {
                        Text(article.source ?? Tr("看点中国"))
                            .lineLimit(1)
                        Text("·")
                        Text(article.category ?? Tr("资讯"))
                            .lineLimit(1)
                        if article.reason == "friend",
                           (article.friendsCount ?? 0) > 0 {
                            Text("·")
                            Text(Lang.isJapanese
                                 ? "友だち \((article.friendsCount ?? 0)) 人が視聴中"
                                 : "\((article.friendsCount ?? 0)) 位朋友在看")
                                .foregroundStyle(C.green)
                        } else if article.reason == "interest" {
                            Text("·")
                            Text(Tr("你可能感兴趣"))
                                .foregroundStyle(C.green)
                        }
                    }
                    .font(pf(11.5))
                    .foregroundStyle(C.subLabel)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if let cover = article.cover, !cover.isEmpty {
                    RemoteImage(path: cover, mode: .fill, maxSide: 240)
                        .frame(width: 98, height: 74)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 9,
                                             style: .continuous)
                        )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            HairLine(inset: 16)
        }
    }
}
