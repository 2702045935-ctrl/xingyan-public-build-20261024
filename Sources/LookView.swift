import SwiftUI

struct LookAroundData: Decodable {
    struct Friend: Decodable, Hashable { var id: String?; var name: String?; var avatar: String? }
    struct Video: Decodable, Hashable, Identifiable {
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
    struct Post: Decodable, Hashable, Identifiable {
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
    var videos: [Video]?
    var hot: [Video]?
    var moments: [Post]?
    var hotMoments: [Post]?
    var friendRecent: [Post]?
    var nearbyReady: Bool?
    var nearbyRadiusKm: Double?
}

struct LookView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @StateObject private var locator = NearbyLocator()
    @State private var data: LookAroundData?
    @State private var loading = true
    @State private var tab = 0

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("看一看"), back: { dismiss() })
            Picker("", selection: $tab) {
                Text(Tr("朋友在看")).tag(0)
                Text(Tr("精选")).tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 12)
            .padding(.bottom, 6)

            nearbyScope
                .padding(.horizontal, 12)
                .padding(.bottom, 7)

            ScrollView {
                VStack(spacing: 0) {
                    if loading {
                        ProgressView().padding(.top, 60)
                    } else {
                        content
                    }
                    Spacer().frame(height: 30)
                }
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .task { await load() }
        .onDisappear {
            locator.stop()
            Task { try? await API.shared.nearbyClear() }
        }
    }

    private var nearbyScope: some View {
        HStack(spacing: 7) {
            Image(systemName: data?.nearbyReady == true
                  ? "location.fill" : "location.slash")
                .font(.system(size: 11, weight: .semibold))
            Text(data?.nearbyReady == true
                 ? Tr("仅显示 \(Int(data?.nearbyRadiusKm ?? 5)) 公里内的人")
                 : Tr("打开定位后，才能看到真实附近的内容"))
                .font(pf(11.5, .medium))
            Spacer(minLength: 0)
        }
        .foregroundColor(data?.nearbyReady == true ? C.green : C.subLabel)
        .padding(.horizontal, 11)
        .frame(height: 30)
        .background(C.cardBg, in: Capsule())
    }

    private var friendVideos: [LookAroundData.Video] {
        tab == 0 ? (data?.videos ?? []) : (data?.hot ?? [])
    }

    @ViewBuilder private var content: some View {
        let vids = friendVideos
        let liked = data?.moments ?? []
        let hotPosts = data?.hotMoments ?? []
        let recent = data?.friendRecent ?? []
        if vids.isEmpty && liked.isEmpty && hotPosts.isEmpty && recent.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: data?.nearbyReady == true
                      ? "location.magnifyingglass" : "location.slash")
                    .font(.system(size: 34, weight: .light))
                    .foregroundColor(C.subLabel)
                Text(data?.nearbyReady == true
                     ? Tr("附近暂时没有可看的内容")
                     : Tr("需要真实定位"))
                    .font(pf(15, .medium))
                    .foregroundColor(C.subLabel)
                Text(data?.nearbyReady == true
                     ? Tr("只有在你附近、并且也打开看一看的人，才会出现在这里")
                     : Tr("打开位置权限后，才能看到 5 公里内的人发布的内容"))
                    .font(pf(12.5))
                    .foregroundColor(C.subLabel)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
            }
            .frame(maxWidth: .infinity).padding(.top, 70)
        }
        if !vids.isEmpty {
            sectionTitle(tab == 0 ? Tr("朋友在看") : Tr("精选"))
            ForEach(vids) { v in videoCard(v) }
        }
        if tab == 0 && !liked.isEmpty {
            sectionTitle(Tr("朋友点赞的"))
            ForEach(liked) { p in postCard(p, friends: p.whoLiked ?? []) }
        }
        if tab == 1 && !hotPosts.isEmpty {
            sectionTitle(Tr("大家都在看"))
            ForEach(hotPosts) { p in postCard(p, friends: []) }
        }
        if tab == 0 && !recent.isEmpty {
            sectionTitle(Tr("朋友最近发的"))
            ForEach(recent) { p in postCard(p, friends: []) }
        }
    }

    private func sectionTitle(_ t: String) -> some View {
        HStack {
            Text(t).font(pf(13)).foregroundColor(C.subLabel)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .frame(height: 34)
    }

    private func videoCard(_ v: LookAroundData.Video) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                ForEach(Array((v.friends ?? []).prefix(3).enumerated()), id: \.offset) { _, f in
                    Avatar(path: f.avatar ?? "", size: 20, radius: 10)
                }
                Text((v.friendsCount ?? 0) > 0
                     ? Tr("\((v.friendsCount ?? 0)) 位朋友在看")
                     : Tr("\((v.watched ?? 0)) 人看过"))
                    .font(pf(12.5)).foregroundColor(C.subLabel)
                Spacer(minLength: 0)
            }
            Text(v.title ?? "").font(pf(15.5, .medium)).foregroundColor(C.label).lineLimit(2)
            if let cover = v.cover, !cover.isEmpty {
                RemoteImage(path: cover, mode: .fill, maxSide: 900)
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            HStack(spacing: 12) {
                Text(v.author ?? "").font(pf(12.5)).foregroundColor(C.subLabel)
                Spacer(minLength: 0)
                Text("♡ \((v.likes ?? 0))").font(pf(12.5)).foregroundColor(C.subLabel)
            }
        }
        .padding(14)
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }

    private func postCard(_ p: LookAroundData.Post, friends: [LookAroundData.Friend]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if !friends.isEmpty {
                HStack(spacing: 6) {
                    ForEach(Array(friends.prefix(3).enumerated()), id: \.offset) { _, f in
                        Avatar(path: f.avatar ?? "", size: 20, radius: 10)
                    }
                    Text(friends.compactMap { $0.name }.joined(separator: "、") + Tr(" 在看"))
                        .font(pf(12.5)).foregroundColor(C.subLabel)
                    Spacer(minLength: 0)
                }
            }
            HStack(spacing: 8) {
                Avatar(path: "", size: 30, radius: 15)
                Text(p.author ?? "").font(pf(14, .medium)).foregroundColor(C.label)
                Spacer(minLength: 0)
                Text(fmtShort(p.createdAt)).font(pf(12)).foregroundColor(C.subLabel)
            }
            if let c = p.content, !c.isEmpty {
                Text(c).font(pf(15)).foregroundColor(C.label).lineLimit(3)
            }
            if let imgs = p.images, !imgs.isEmpty {
                HStack(spacing: 4) {
                    ForEach(Array(imgs.prefix(3).enumerated()), id: \.offset) { _, s in
                        RemoteImage(path: s, mode: .fill, maxSide: 600)
                            .frame(width: 96, height: 96)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    Spacer(minLength: 0)
                }
            }
            HStack(spacing: 14) {
                Text("♡ \(p.likeCount ?? 0)").font(pf(12.5)).foregroundColor(C.subLabel)
                Text("💬 \(p.commentCount ?? 0)").font(pf(12.5)).foregroundColor(C.subLabel)
                Spacer(minLength: 0)
            }
        }
        .padding(14)
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }

    private func fmtShort(_ s: String?) -> String {
        guard let s = s, s.count >= 16 else { return "" }
        let i = s.index(s.startIndex, offsetBy: 10)
        return String(s[s.index(s.startIndex, offsetBy: 5)..<i])
    }

    private func load() async {
        loading = true
        locator.start()
        for _ in 0..<20 {
            if locator.lat != nil && locator.lng != nil { break }
            if locator.denied { break }
            try? await Task.sleep(nanoseconds: 200_000_000)
        }
        if let lat = locator.lat, let lng = locator.lng {
            try? await API.shared.nearbyReport(
                lat: lat,
                lng: lng,
                accuracy: locator.accuracy ?? 0
            )
        }
        data = try? await API.shared.lookAround()
        loading = false
    }
}
