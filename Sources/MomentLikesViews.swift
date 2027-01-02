import SwiftUI

private struct MomentLikeNativeItem: Identifiable, Equatable {
    enum Kind: Equatable {
        case header(String, Int)
        case person(MomentLike, String)
        case empty
        case bottom
    }

    let id: String
    let kind: Kind
    let signature: String
}

struct MomentLikesSheet: View {
    let likes: [MomentLike]
    var islandStyle: Bool = false

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var query = ""

    private var islandDark: Bool {
        AppCanvas.isDark(
            appearance: app.appearance,
            scheme: colorScheme
        )
    }

    private var primaryInk: Color {
        islandStyle
            ? NearbyIslandPalette.primaryInk(islandDark)
            : C.label
    }

    private var secondaryInk: Color {
        islandStyle
            ? NearbyIslandPalette.secondaryInk(islandDark)
            : C.subLabel
    }

    private var islandSurface: Color {
        NearbyIslandPalette.feedSurface(islandDark)
            .opacity(islandDark ? 0.86 : 0.88)
    }

    private var uniqueLikes: [MomentLike] {
        var seen = Set<String>()
        return likes.filter { like in
            let key = like.userId?.isEmpty == false
                ? like.userId! : (like.nickname ?? UUID().uuidString)
            return seen.insert(key).inserted
        }
    }

    private var filteredLikes: [MomentLike] {
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return uniqueLikes }
        return uniqueLikes.filter {
            ($0.nickname ?? "").localizedCaseInsensitiveContains(key)
        }
    }

    private var friends: [MomentLike] {
        filteredLikes.filter { app.contact(for: $0.userId ?? "") != nil }
    }

    private var others: [MomentLike] {
        filteredLikes.filter { app.contact(for: $0.userId ?? "") == nil }
    }

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(
                    islandStyle
                        ? secondaryInk.opacity(0.42)
                        : Color.dyn(0xC9C9CE, 0x48484D)
                )
                .frame(width: 36, height: 5)
                .padding(.top, 8)

            HStack(spacing: 10) {
                Text(Lang.isJapanese
                     ? "\(uniqueLikes.count) 件の「いいね」"
                     : (Lang.isEnglish
                        ? "\(uniqueLikes.count) likes"
                        : "\(uniqueLikes.count) 人觉得不错"))
                    .font(systemTextFont(18, .semibold, relativeTo: .headline))
                    .foregroundColor(primaryInk)
                Spacer(minLength: 0)
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(secondaryInk)
                        .frame(width: 34, height: 34)
                        .background(
                            Circle().fill(
                                islandStyle
                                    ? NearbyIslandPalette
                                        .socialSurface(islandDark)
                                    : Color.dyn(0xF0F0F3, 0x1C1C1E)
                            )
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("关闭"))
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 10)

            if uniqueLikes.count > 24 {
                HStack(spacing: 7) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(secondaryInk)
                    TextField(Lang.isJapanese
                              ? "「いいね」した人を検索"
                              : (Lang.isEnglish ? "Search people" : "搜索点赞的人"),
                              text: $query)
                        .font(systemTextFont(14.5, .regular, relativeTo: .body))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if !query.isEmpty {
                        Button { query = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(secondaryInk)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 11)
                .frame(height: 38)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            islandStyle
                                ? NearbyIslandPalette
                                    .socialSurface(islandDark)
                                : Color.dyn(0xF1F1F4, 0x1C1C1E)
                        )
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }

            NativeStaticList(
                items: nativeItems,
                dark: nil,
                signature: \.signature
            ) { item in
                switch item.kind {
                case .header(let title, let count):
                    sectionHeader(title, count: count)
                case .person(let like, let relationship):
                    likeRow(like, relationship: relationship)
                        .overlay(alignment: .bottom) {
                            HairLine(inset: 76)
                        }
                case .empty:
                    VStack(spacing: 8) {
                        Image(systemName: "person.crop.circle.badge.questionmark")
                            .font(.system(size: 28, weight: .light))
                            .foregroundColor(secondaryInk)
                        Text(Lang.isJapanese
                             ? "該当する人が見つかりません"
                             : (Lang.isEnglish ? "No matching people" : "没有找到这个人"))
                            .font(systemTextFont(14, .regular, relativeTo: .body))
                            .foregroundColor(secondaryInk)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 54)
                case .bottom:
                    Color.clear
                        .frame(height: max(24, L.safeBottom + 12))
                }
            }
            .background(islandStyle ? Color.clear : C.pageBg)
        }
        .background {
            if islandStyle {
                ZStack {
                    LinearGradient(
                        colors: [
                            NearbyIslandPalette.commentTop(islandDark),
                            NearbyIslandPalette.commentBottom(islandDark)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    NearbyIslandWavePattern(
                        opacity: islandDark ? 0.10 : 0.17
                    )
                    islandSurface
                }
                .ignoresSafeArea()
            } else {
                C.pageBg.ignoresSafeArea()
            }
        }
    }

    private var nativeItems: [MomentLikeNativeItem] {
        var rows: [MomentLikeNativeItem] = []
        if !friends.isEmpty {
            rows.append(MomentLikeNativeItem(
                id: "friends-header",
                kind: .header(Lang.isJapanese
                              ? "友だち"
                              : (Lang.isEnglish ? "Friends" : "好友"), friends.count),
                signature: "friends-header-\(friends.count)"
            ))
            for like in friends {
                rows.append(personItem(
                    like,
                    relationship: Lang.isJapanese
                        ? "友だち"
                        : (Lang.isEnglish ? "Friend" : "好友")
                ))
            }
        }
        if !others.isEmpty {
            rows.append(MomentLikeNativeItem(
                id: "others-header",
                kind: .header(Lang.isJapanese
                              ? "星友"
                              : (Lang.isEnglish ? "Star friends" : "星友"), others.count),
                signature: "others-header-\(others.count)"
            ))
            for like in others {
                rows.append(personItem(
                    like,
                    relationship: Lang.isJapanese
                        ? "星友"
                        : (Lang.isEnglish ? "Star friend" : "星友")
                ))
            }
        }
        if filteredLikes.isEmpty {
            rows.append(MomentLikeNativeItem(
                id: "empty",
                kind: .empty,
                signature: "empty-\(query)"
            ))
        }
        rows.append(MomentLikeNativeItem(
            id: "bottom",
            kind: .bottom,
            signature: "bottom-\(L.safeBottom)"
        ))
        return rows
    }

    private func personItem(_ like: MomentLike,
                            relationship: String) -> MomentLikeNativeItem {
        let userID = like.userId ?? ""
        let contact = app.contact(for: userID)
        return MomentLikeNativeItem(
            id: "person-\(userID)-\(like.nickname ?? "")",
            kind: .person(like, relationship),
            signature: [
                userID,
                like.nickname ?? "",
                relationship,
                contact?.name ?? "",
                contact?.avatarPath ?? ""
            ].joined(separator: "|")
        )
    }

    private func sectionHeader(_ title: String, count: Int) -> some View {
        HStack(spacing: 6) {
            Text(title)
            Text("\(count)")
                .foregroundColor(secondaryInk)
            Spacer(minLength: 0)
        }
        .font(systemTextFont(13, .semibold, relativeTo: .caption1))
        .foregroundColor(primaryInk)
        .padding(.leading, 22)
        .padding(.trailing, 20)
        .padding(.top, 15)
        .padding(.bottom, 6)
    }

    private func likeRow(_ like: MomentLike, relationship: String) -> some View {
        let contact = like.userId.flatMap { app.contact(for: $0) }
        let name = contact?.name ?? like.nickname ?? Tr("星友")
        let avatar = contact?.avatarPath ?? ""

        return HStack(spacing: 11) {
            if avatar.isEmpty {
                Text(String(name.prefix(1)))
                    .font(systemTextFont(16, .semibold, relativeTo: .body))
                    .foregroundColor(
                        islandStyle
                            ? NearbyIslandPalette.coral(islandDark)
                            : MomentSemanticColor.likeName
                    )
                    .frame(width: 43, height: 43)
                    .background(
                        (
                            islandStyle
                                ? NearbyIslandPalette.coral(islandDark)
                                : MomentSemanticColor.likeName
                        ).opacity(0.12),
                        in: Circle()
                    )
            } else {
                Avatar(
                    path: avatar,
                    size: 43,
                    radius: 21.5,
                    circle: true,
                    fallbackName: name
                )
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(name)
                    .font(systemTextFont(15.5, .medium, relativeTo: .body))
                    .foregroundColor(
                        islandStyle
                            ? primaryInk
                            : MomentSemanticColor.likeName
                    )
                    .lineLimit(1)
                Text(relationship)
                    .font(systemTextFont(12, .regular, relativeTo: .caption1))
                    .foregroundColor(secondaryInk)
            }

            Spacer(minLength: 8)
        }
        .padding(.leading, 22)
        .padding(.trailing, 20)
        .frame(height: 64)
    }
}

struct MomentLikesPresenter: ViewModifier {
    let likes: [MomentLike]
    @Binding var isPresented: Bool
    var islandStyle: Bool = false
    @EnvironmentObject private var app: AppState

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented) {
            MomentLikesSheet(likes: likes, islandStyle: islandStyle)
                .environmentObject(app)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.hidden)
        }
    }
}
