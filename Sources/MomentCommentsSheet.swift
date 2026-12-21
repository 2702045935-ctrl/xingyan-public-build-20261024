import SwiftUI
import AVKit
import Photos
import UIKit

private struct MomentCommentReportTarget: Identifiable {
    let id: String
    let comment: MomentComment
}

struct MomentCommentsSheet: View {
    let initial: Moment
    var islandStyle: Bool
    let onChanged: () -> Void

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var live: Moment
    @State private var text = ""
    @State private var replyToId = ""
    @State private var replyToName = ""
    @State private var sending = false
    @State private var likeBusy = false
    @State private var heartBurst = false
    @State private var commentHeartBurst = ""
    @State private var commentLikeBusy: Set<String> = []
    @State private var deletingComments: Set<String> = []
    @State private var openCommentSwipeId = ""
    @State private var previewIndex = 0
    @State private var fullViewerIndex: Int?
    @State private var videoURL: URL?
    @State private var imageActions = false
    @State private var actionPath = ""
    @State private var fullImageActions = false
    @State private var fullActionPath = ""
    @State private var lastCommentCount = 0
    @State private var visibleCommentLimit = 80
    @State private var actionComment: MomentComment?
    @State private var reportTarget: MomentCommentReportTarget?
    @FocusState private var commentFocused: Bool

    init(moment: Moment,
         islandStyle: Bool = false,
         onChanged: @escaping () -> Void) {
        self.initial = moment
        self.islandStyle = islandStyle
        self.onChanged = onChanged
        _live = State(initialValue: moment)
        _lastCommentCount = State(
            initialValue: moment.comments?.count ?? 0
        )
    }

    private var images: [String] { live.images ?? [] }
    private var comments: [MomentComment] { live.comments ?? [] }
    private var displayedComments: [MomentComment] {
        guard comments.count > visibleCommentLimit else { return comments }
        return Array(comments.suffix(visibleCommentLimit))
    }
    private var likes: [MomentLike] { live.likes ?? [] }
    private var previewHeight: CGFloat {
        min(230, max(170, (L.width - 32) * 0.60))
    }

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

    private var accentInk: Color {
        islandStyle
            ? NearbyIslandPalette.coral(islandDark)
            : C.green
    }

    private var dividerInk: Color {
        islandStyle
            ? NearbyIslandPalette.divider(islandDark)
            : C.hairline
    }

    var body: some View {
        ZStack {
            frostedBackground

            VStack(spacing: 0) {
                commentSheetHeader

                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 0) {
                            commentContextStrip

                            if comments.isEmpty {
                                commentEmptyState
                            } else {
                                if comments.count > displayedComments.count {
                                    Button {
                                        visibleCommentLimit += 80
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: "chevron.up")
                                                .font(.system(size: 10, weight: .semibold))
                                            Text(
                                                Tr("查看更早的")
                                                    + " \(comments.count - displayedComments.count) "
                                                    + Tr("条评论")
                                            )
                                            .font(pf(12.5, .medium))
                                        }
                                        .foregroundStyle(accentInk)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 40)
                                        .background(sheetSurface)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(Tr("加载更早评论"))
                                }
                                ForEach(
                                    Array(displayedComments.enumerated()),
                                    id: \.offset
                                ) { index, comment in
                                    let key = commentKey(comment, index)
                                    Group {
                                        if canDeleteComment(comment) {
                                            SwipeDeleteCommentRow(
                                                rowID: key,
                                                surface: islandStyle
                                                    ? sheetSurface
                                                    : Color.dyn(0xFFFFFF, 0x000000),
                                                openID: $openCommentSwipeId,
                                                onDelete: {
                                                    if let id = comment.id {
                                                        deleteComment(id)
                                                    }
                                                }
                                            ) {
                                                commentRow(
                                                    comment,
                                                    index: index
                                                )
                                            }
                                        } else {
                                            commentRow(
                                                comment,
                                                index: index
                                            )
                                        }
                                    }
                                    .id(key)
                                }
                            }

                            Color.clear
                                .frame(height: max(20, L.safeBottom + 10))
                                .id("comment-bottom-anchor")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: comments.count) { newCount in
                        let outgoing = newCount > lastCommentCount
                        lastCommentCount = newCount
                        guard outgoing else { return }
                        DispatchQueue.main.async {
                            withAnimation(
                                reduceMotion
                                    ? nil
                                    : .easeOut(duration: 0.24)
                            ) {
                                proxy.scrollTo(
                                    "comment-bottom-anchor",
                                    anchor: .bottom
                                )
                            }
                        }
                    }
                }

                composer
            }
        }
        .sheet(isPresented: $imageActions) {
            if !actionPath.isEmpty {
                MomentImageActions(path: actionPath)
                    .environmentObject(app)
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
        }
        .fullScreenCover(isPresented: Binding(get: { videoURL != nil },
                                              set: { if !$0 { videoURL = nil } })) {
            if let url = videoURL {
                VideoPlayerSheet(url: url)
                    .environmentObject(app)
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { fullViewerIndex != nil },
            set: { if !$0 { fullViewerIndex = nil } }
        )) {
            if let start = fullViewerIndex {
                PhotoPager(
                    paths: images,
                    startIndex: start,
                    showActions: false,
                    onLongPress: {
                        if images.indices.contains(start) {
                            fullActionPath = images[start]
                        } else {
                            fullActionPath = images.first ?? ""
                        }
                        fullImageActions = true
                    }
                ) {
                    fullViewerIndex = nil
                }
                .environmentObject(app)
                .sheet(isPresented: $fullImageActions) {
                    if !fullActionPath.isEmpty {
                        MomentImageActions(path: fullActionPath)
                            .environmentObject(app)
                            .presentationDetents([.medium])
                            .presentationDragIndicator(.visible)
                    }
                }
            }
        }
        .sheet(item: $reportTarget) { target in
            MomentReportSheet(
                momentId: live.id,
                authorId: live.authorId ?? live.author?.id ?? "",
                commentId: target.comment.id ?? "",
                evidence: String((target.comment.content ?? "").prefix(120))
            )
            .environmentObject(app)
        }
        .confirmationDialog(
            Tr("评论操作"),
            isPresented: Binding(
                get: { actionComment != nil },
                set: { if !$0 { actionComment = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let item = actionComment {
                Button(Tr("回复")) {
                    actionComment = nil
                    beginReply(item)
                }
                Button(Tr("复制")) {
                    UIPasteboard.general.string = item.content ?? ""
                    actionComment = nil
                    app.show(Tr("已复制"))
                }
                if !(item.userId == app.me?.id) {
                    Button(Tr("举报"), role: .destructive) {
                        let target = MomentCommentReportTarget(
                            id: item.id ?? UUID().uuidString,
                            comment: item
                        )
                        actionComment = nil
                        reportTarget = target
                    }
                }
                if canDeleteComment(item), let id = item.id {
                    Button(Tr("删除"), role: .destructive) {
                        actionComment = nil
                        deleteComment(id)
                    }
                }
            }
            Button(Tr("取消"), role: .cancel) { actionComment = nil }
        }
        .onDisappear { onChanged() }
    }

    private var commentEmptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "bubble.left")
                .font(.title2)
                .foregroundStyle(secondaryInk)
            Text(Tr("还没有评论"))
                .font(pfStyled(size: 17, weight: .semibold))
                .foregroundStyle(primaryInk)
            Text(Tr("说点什么，成为第一个评论的人"))
                .font(pfStyled(size: 13))
                .foregroundStyle(secondaryInk)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 54)
        .background(sheetSurface)
    }

    private var commentSheetHeader: some View {
        VStack(spacing: 2) {
            Capsule()
                .fill(secondaryInk.opacity(islandStyle ? 0.42 : 0.28))
                .frame(width: 34, height: 4)
                .padding(.top, 8)

            HStack {
                HStack(spacing: 5) {
                    if islandStyle {
                        Image(systemName: "water.waves")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(
                                NearbyIslandPalette.gold(islandDark)
                            )
                    }
                    Text(Tr("评论"))
                        .font(pf(18, .semibold))
                        .foregroundColor(primaryInk)
                    Text("\(comments.count)")
                        .font(pf(12, .medium))
                        .foregroundColor(secondaryInk)
                }
                Spacer(minLength: 8)
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(primaryInk)
                        .frame(width: 38, height: 38)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("关闭"))
            }
            .padding(.horizontal, 8)
        }
        .background(sheetSurface)
        .overlay(alignment: .bottom) {
            if islandStyle {
                Rectangle()
                    .fill(dividerInk.opacity(0.56))
                    .frame(height: 0.5)
                    .padding(.horizontal, 14)
            }
        }
    }

    private var commentContextStrip: some View {
        HStack(alignment: .top, spacing: 10) {
            Group {
                if let first = images.first {
                    RemoteImage(path: first, icon: "photo", maxSide: 360)
                } else if let cover = live.videoCover, !cover.isEmpty {
                    RemoteImage(path: cover, icon: "photo", maxSide: 360)
                } else {
                    islandStyle
                        ? NearbyIslandPalette.socialSurface(islandDark)
                        : C.searchBg
                }
            }
            .frame(width: 48, height: 48)
            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(live.author?.name ?? "")
                    .nicknameStyle(.sender)
                    .foregroundColor(secondaryInk.opacity(0.88))
                    .lineLimit(1)
                Text(live.content?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
                     ? (live.content ?? "")
                     : Tr("分享了动态"))
                    .font(pf(13.5))
                    .foregroundColor(primaryInk)
                    .lineLimit(2)
                Text(TimeFmt.ago(live.createdAt))
                    .font(pf(10.5))
                    .foregroundColor(secondaryInk)
            }
            Spacer(minLength: 0)
            Button(action: toggleLike) {
                VStack(spacing: 2) {
                    Image(systemName: live.likedByMe == true ? "heart.fill" : "heart")
                        .font(.system(size: 18, weight: .medium))
                    if likes.count > 0 {
                        Text("\(likes.count)").font(pf(10.5))
                    }
                }
                .foregroundColor(
                    live.likedByMe == true
                        ? Color(hex: 0xFA5151)
                        : secondaryInk
                )
                .frame(width: 38, height: 38)
            }
            .buttonStyle(.plain)
            .disabled(likeBusy)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(sheetSurface)
        .overlay(alignment: .bottom) {
            if islandStyle {
                Rectangle()
                    .fill(dividerInk.opacity(0.48))
                    .frame(height: 0.5)
                    .padding(.horizontal, 14)
            }
        }
    }

    @ViewBuilder
    private var frostedBackground: some View {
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
                LinearGradient(
                    colors: [
                        Color.white.opacity(islandDark ? 0.05 : 0.20),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .center
                )
            }
            .ignoresSafeArea()
        } else {
            sheetSurface
                .ignoresSafeArea()
        }
    }

    private var sheetSurface: Color {
        if islandStyle {
            return NearbyIslandPalette.feedSurface(islandDark)
                .opacity(islandDark ? 0.84 : 0.86)
        }
        return Color.dyn(0xFFFFFF, 0x191919)
    }

    private var frostedCard: some View {
        RoundedRectangle(cornerRadius: 17, style: .continuous)
            .fill(
                islandStyle
                    ? NearbyIslandPalette.socialSurface(islandDark)
                    : Color(uiColor: .secondarySystemGroupedBackground)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .stroke(
                        islandStyle
                            ? dividerInk.opacity(0.60)
                            : Color.primary.opacity(0.055),
                        lineWidth: 0.6
                    )
            }
            .shadow(color: .black.opacity(0.035), radius: 8, y: 3)
    }

    private var momentContextCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            momentPreview
            authorLine

            if let content = live.content?.trimmingCharacters(in: .whitespacesAndNewlines),
               !content.isEmpty {
                Text(RichText.linkified(content))
                    .font(systemTextFont(15.2, .regular, relativeTo: .body))
                    .foregroundColor(C.label)
                    .lineSpacing(5.5)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 9)
            }

            if !likes.isEmpty {
                likeLine
                    .padding(.top, 4)
            }
        }
        .padding(12)
        .background(frostedCard)
    }

    @ViewBuilder
    private var momentPreview: some View {
        if !images.isEmpty {
            TabView(selection: Binding(
                get: { previewIndex },
                set: { previewIndex = $0 }
            )) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, path in
                    ZStack(alignment: .topLeading) {
                        RemoteImage(path: path, icon: "photo", maxSide: 1280)
                        if images.count > 1 {
                            Text("\(index + 1)/\(images.count)")
                                .font(pf(10, .medium))
                                .foregroundColor(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color.black.opacity(0.42)))
                                .padding(9)
                        }
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: previewHeight)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(Rectangle())
            .simultaneousGesture(
                LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                    if images.indices.contains(previewIndex) {
                        actionPath = images[previewIndex]
                    } else {
                        actionPath = images.first ?? ""
                    }
                    imageActions = true
                }
            )
            .onTapGesture {
                fullViewerIndex = previewIndex
            }
            .padding(.top, 12)
        } else if let raw = live.video, !raw.isEmpty {
            ZStack {
                if let cover = live.videoCover, !cover.isEmpty {
                    RemoteImage(path: cover, icon: "photo", maxSide: 1280)
                } else {
                    C.searchBg
                }
                ZStack {
                    Circle()
                        .fill(C.floatingSurface)
                        .frame(width: 50, height: 50)
                        .overlay(Circle().fill(Color.black.opacity(0.15)))
                    Image(systemName: "play.fill")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundColor(.white)
                        .offset(x: 1.5)
                }
                if (live.videoSeconds ?? 0) > 0 {
                    VStack {
                        HStack {
                            Text(Self.timeText(live.videoSeconds ?? 0))
                                .font(pf(10, .medium))
                                .foregroundColor(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color.black.opacity(0.42)))
                            Spacer(minLength: 0)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(9)
                    .allowsHitTesting(false)
                }
            }
            .frame(height: previewHeight)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(.top, 12)
            .onTapGesture {
                let full = raw.hasPrefix("http") ? raw : API.shared.base + raw
                videoURL = URL(string: full)
            }
        }
    }

    private var authorLine: some View {
        HStack(spacing: 8) {
            Avatar(path: live.author?.avatarPath ?? "", size: 32, radius: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(live.author?.name ?? "")
                    .nicknameStyle(.sender)
                    .foregroundColor(primaryInk)
                    .lineLimit(1)
                Text((live.location?.isEmpty == false ? ((live.location ?? "") + "  ·  ") : "")
                     + TimeFmt.ago(live.createdAt))
                    .font(pf(10.5))
                    .foregroundColor(secondaryInk)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Button(action: toggleLike) {
                HStack(spacing: 4) {
                    ZStack {
                        Image(systemName: live.likedByMe == true ? "heart.fill" : "heart")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(
                                live.likedByMe == true
                                    ? Color(hex: 0xFA5151)
                                    : secondaryInk
                            )
                        if heartBurst { HeartBurst() }
                    }
                    if likes.count > 0 {
                        Text("\(likes.count)")
                            .font(pf(11.5))
                            .foregroundColor(secondaryInk)
                    }
                }
                .frame(height: 32)
            }
            .buttonStyle(.plain)
            .disabled(likeBusy)
        }
        .padding(.top, 10)
    }

    private var likeLine: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "heart.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Color(hex: 0xFA5151))
                .padding(.top, 2)
            Text(likes.compactMap { $0.nickname }.joined(separator: "，"))
                .nicknameStyle(.participant)
                .foregroundColor(islandStyle ? accentInk : C.link)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
        .padding(.top, 2)
        .overlay(alignment: .bottom) { HairLine(inset: 0) }
    }

    private var commentsHeader: some View {
        HStack(spacing: 5) {
            Text(Tr("评论"))
                .font(pfStyled(size: 17, weight: .semibold))
                .foregroundColor(primaryInk)
            Text("\(comments.count)")
                .font(pfStyled(size: 12))
                .foregroundColor(secondaryInk)
                .padding(.horizontal, 7)
                .frame(height: 22)
                .background(C.controlSurface, in: Capsule())
            Spacer(minLength: 0)
            Text(Tr("最新"))
                .font(pfStyled(size: 12))
                .foregroundColor(secondaryInk)
        }
        .padding(.top, 11)
        .padding(.bottom, 3)
    }

    private func commentRow(_ item: MomentComment, index: Int) -> some View {
        let key = commentKey(item, index)
        let isAuthor = !(item.userId ?? "").isEmpty && item.userId == live.author?.id
        return HStack(alignment: .top, spacing: 11) {
            commentAvatar(item)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(item.nickname ?? "")
                        .nicknameStyle(.participant)
                        .foregroundColor(secondaryInk)
                        .lineLimit(1)
                    if isAuthor {
                        Text(Tr("作者"))
                            .font(pf(9.5, .semibold))
                            .foregroundColor(accentInk)
                            .padding(.horizontal, 6)
                            .frame(height: 18)
                            .background(accentInk.opacity(0.11),
                                        in: Capsule(style: .continuous))
                    }
                    Spacer(minLength: 0)
                }

                Text(item.content ?? "")
                    .font(systemTextFont(15.5, .regular, relativeTo: .body))
                    .foregroundColor(primaryInk)
                    .lineSpacing(4)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    Text(TimeFmt.ago(item.at))
                        .font(pf(10.5))
                        .foregroundColor(secondaryInk.opacity(0.82))

                    if let target = item.replyToName, !target.isEmpty {
                        Text(Tr("回复") + " @" + target)
                            .font(pf(10.5, .medium))
                            .foregroundColor(secondaryInk.opacity(0.82))
                            .lineLimit(1)
                    }

                    Button {
                        beginReply(item)
                    } label: {
                        Text(Tr("回复"))
                            .font(pf(11, .semibold))
                            .foregroundColor(secondaryInk)
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 0)
                }
            }
            commentLikeAction(item)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(sheetSurface)
        .overlay(alignment: .bottom) {
            if islandStyle {
                Rectangle()
                    .fill(dividerInk.opacity(0.42))
                    .frame(height: 0.5)
                    .padding(.leading, 59)
                    .padding(.trailing, 14)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { beginReply(item) }
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                actionComment = item
            }
        )
    }

    private func canDeleteComment(_ item: MomentComment) -> Bool {
        item.userId == app.me?.id
            || live.mine == true
            || live.authorId == app.me?.id
            || live.author?.id == app.me?.id
    }

    private func commentLikeAction(_ item: MomentComment) -> some View {
        let id = item.id ?? ""
        let liked = commentLiked(item)
        let count = (item.likes ?? []).count
        return Button {
            toggleCommentLike(item)
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    if commentHeartBurst == id, !id.isEmpty {
                        HeartBurst(intensity: 0.92)
                    }
                    Image(systemName: liked ? "heart.fill" : "heart")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(
                            liked
                                ? Color(hex: 0xFF4868)
                                : secondaryInk
                        )
                }
                .frame(width: 28, height: 24)

                if count > 0 {
                    Text("\(count)")
                        .font(pf(10.5, .medium))
                        .foregroundColor(secondaryInk)
                }
            }
            .frame(width: 36)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(commentLikeBusy.contains(id))
        .accessibilityLabel(liked ? Tr("取消赞") : Tr("赞"))
        .animation(.easeOut(duration: 0.18), value: count)
    }

    private func beginReply(_ item: MomentComment) {
        replyToId = item.userId ?? ""
        replyToName = item.nickname ?? ""
        commentFocused = true
    }

    private func commentLiked(_ item: MomentComment) -> Bool {
        if let liked = item.likedByMe { return liked }
        return (item.likes ?? []).contains { $0.userId == app.me?.id }
    }

    private func toggleCommentLike(_ item: MomentComment) {
        guard let id = item.id,
              let index = comments.firstIndex(where: { $0.id == id }),
              !commentLikeBusy.contains(id) else { return }
        let before = comments
        let liked = commentLiked(item)
        var updated = comments[index]
        var nextLikes = updated.likes ?? []
        if liked {
            nextLikes.removeAll { $0.userId == app.me?.id }
        } else {
            nextLikes.append(MomentLike(
                userId: app.me?.id,
                nickname: app.me?.name ?? Tr("我"),
                at: ISO8601DateFormatter().string(from: Date())
            ))
        }
        updated.likes = nextLikes
        updated.likedByMe = !liked
        var next = comments
        next[index] = updated
        live.comments = next
        commentLikeBusy.insert(id)

        if !liked {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            commentHeartBurst = id
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                if commentHeartBurst == id { commentHeartBurst = "" }
            }
        }

        Task {
            if let error = await API.shared.likeMomentComment(
                momentId: live.id,
                commentId: id
            ) {
                live.comments = before
                app.show(error)
            }
            commentLikeBusy.remove(id)
        }
    }

    private var composer: some View {
        VStack(spacing: 0) {
            if !replyToName.isEmpty {
                HStack(spacing: 6) {
                    Text(Tr("回复") + " @" + replyToName)
                        .font(pf(11.5))
                        .foregroundColor(secondaryInk)
                    Spacer(minLength: 0)
                    Button {
                        replyToId = ""
                        replyToName = ""
                    } label: {
                        Text(Tr("取消回复"))
                            .font(pf(11.5))
                            .foregroundColor(accentInk)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.top, 7)
            }
            HStack(spacing: 8) {
                TextField(Tr("发条评论，说说你的感受"), text: $text)
                    .font(pf(14.5))
                    .foregroundColor(primaryInk)
                    .focused($commentFocused)
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background {
                        GlassBackground(
                            shape: Capsule(style: .continuous),
                            opacity: 0.88,
                            edgeAlpha: 0.18,
                            seed: 0.13,
                            native: true,
                            tint: islandStyle
                                ? NearbyIslandPalette.commentGlass(islandDark)
                                : nil
                        )
                    }
                    .submitLabel(.send)
                    .onSubmit { send() }

                Button(action: send) {
                    XingyanSendButtonSurface(
                        side: 34,
                        islandDark: islandStyle ? islandDark : nil,
                        active: !text.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty
                    )
                }
                .buttonStyle(.plain)
                .disabled(sending || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel(Tr("发送"))
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, max(9, L.safeBottom))
        }
        .background {
            GlassBackground(
                shape: Rectangle(),
                opacity: 0.90,
                edgeAlpha: 0.16,
                seed: 0.17,
                native: true,
                tint: islandStyle
                    ? NearbyIslandPalette.commentGlass(islandDark)
                    : nil
            )
            .ignoresSafeArea(edges: .bottom)
        }
    }

    private func send() {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, !sending else { return }
        let targetId = replyToId
        let targetName = replyToName
        let before = comments
        let pendingID = "local-comment-" + UUID().uuidString
        let pending = MomentComment(
            id: pendingID,
            userId: app.me?.id,
            nickname: app.me?.name ?? Tr("我"),
            replyToName: targetName.isEmpty ? nil : targetName,
            content: value,
            at: ISO8601DateFormatter().string(from: Date())
        )
        live.comments = before + [pending]
        text = ""
        replyToId = ""
        replyToName = ""
        sending = true
        Task { @MainActor in
            let result = await API.shared.commentMoment(
                id: live.id,
                text: value,
                replyTo: targetId
            )
            if let error = result.error {
                live.comments = before
                text = value
                replyToId = targetId
                replyToName = targetName
                app.show(error)
            } else if let fresh = result.moment {
                live = fresh
                onChanged()
            } else {
                onChanged()
            }
            sending = false
        }
    }

    private func deleteComment(_ id: String) {
        guard !deletingComments.contains(id) else { return }
        let before = comments
        deletingComments.insert(id)
        live.comments = before.filter { $0.id != id }
        Task { @MainActor in
            if let error = await API.shared.deleteMomentComment(momentId: live.id, commentId: id) {
                live.comments = before
                app.show(error)
            } else {
                onChanged()
            }
            deletingComments.remove(id)
        }
    }

    private func toggleLike() {
        guard !likeBusy else { return }
        likeBusy = true
        let previousLikes = live.likes
        let previousLiked = live.likedByMe
        let liked = live.likedByMe == true
        if !liked {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            heartBurst = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                heartBurst = false
            }
        }
        var nextLikes = likes
        if liked {
            nextLikes.removeAll { $0.userId == app.me?.id }
        } else {
            nextLikes.append(MomentLike(userId: app.me?.id,
                                        nickname: app.me?.name ?? Tr("我"),
                                        at: ISO8601DateFormatter().string(from: Date())))
        }
        live.likes = nextLikes
        live.likedByMe = !liked
        Task {
            if let error = await API.shared.likeMoment(id: live.id) {
                live.likes = previousLikes
                live.likedByMe = previousLiked
                app.show(error)
            }
            likeBusy = false
        }
    }

    private func avatar(for userId: String) -> String {
        if userId == app.me?.id { return app.me?.avatarPath ?? "" }
        return app.contact(for: userId)?.avatarPath ?? ""
    }

    @ViewBuilder
    private func commentAvatar(_ item: MomentComment) -> some View {
        let path = avatar(for: item.userId ?? "")
        if path.isEmpty {
            Text(String((item.nickname ?? Tr("友")).prefix(1)))
                .font(pf(12, .medium))
                .foregroundColor(
                    islandStyle
                        ? primaryInk
                        : Color.dyn(0x676C68, 0xD6DAD7)
                )
                .frame(width: 34, height: 34)
                .background(
                    Circle().fill(
                        islandStyle
                            ? NearbyIslandPalette.socialSurface(islandDark)
                            : Color.dyn(0xF0F1EE, 0x2B2B2B)
                    )
                )
        } else {
            Avatar(path: path, size: 34, radius: 17)
        }
    }

    private func commentKey(_ item: MomentComment, _ index: Int) -> String {
        (item.id ?? "comment") + "-" + String(index)
    }

    private static func timeText(_ seconds: Int) -> String {
        String(format: "%02d:%02d", max(0, seconds) / 60, max(0, seconds) % 60)
    }
}

private struct SwipeDeleteCommentRow<Content: View>: View {
    let rowID: String
    let surface: Color
    @Binding var openID: String
    let onDelete: () -> Void
    @ViewBuilder let content: () -> Content

    @State private var dx: CGFloat = 0
    @State private var start: CGFloat = 0
    private let actionWidth: CGFloat = 84

    var body: some View {
        ZStack(alignment: .trailing) {
            content()
                .background(surface)
                .offset(x: dx)

            Button {
                openID = ""
                close()
                onDelete()
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 16, weight: .semibold))
                    Text(Tr("删除"))
                        .font(pf(12, .medium))
                }
                .foregroundColor(.white)
                .frame(width: actionWidth)
                .frame(maxHeight: .infinity)
                .background(Color(hex: 0xE5484D))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(dx < -4 ? 1 : 0)
            .allowsHitTesting(dx <= -actionWidth * 0.55)
        }
        .clipped()
        .overlay {
            RowSwipeCatcher(
                onTap: { _ in
                    if dx != 0 { close() }
                },
                onBegan: {
                    if openID != rowID {
                        openID = rowID
                        dx = 0
                    }
                    start = dx
                },
                onChanged: { value in
                    var next = min(0, start + value)
                    if next < -actionWidth {
                        next = -(actionWidth + min(22, (-next - actionWidth) * 0.22))
                    }
                    dx = next
                },
                onEnded: { _, velocity in
                    let open = velocity <= -260
                        || (-dx > actionWidth * 0.45 && velocity < 260)
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                        dx = open ? -actionWidth : 0
                    }
                    openID = open ? rowID : ""
                }
            )
            .frame(width: max(0, L.width + dx))
        }
        .onChange(of: openID) { value in
            if value != rowID, dx != 0 { close() }
        }
    }

    private func close() {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
            dx = 0
        }
    }
}

struct MomentImageActions: View {
    let path: String

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var share = false

    var body: some View {
        VStack(spacing: 12) {
            Capsule()
                .fill(Color.secondary.opacity(0.25))
                .frame(width: 38, height: 4)
                .padding(.top, 4)
            HStack(spacing: 12) {
                action(Tr("保存"), "square.and.arrow.down") { save() }
                action(Tr("分享"), "square.and.arrow.up") { share = true }
                action(Tr("关闭"), "xmark") { dismiss() }
            }
            .padding(.horizontal, 16)
            Spacer(minLength: 0)
        }
        .background(C.cardBg)
        .task {
            guard let url = API.shared.assetURL(path),
                  let data = try? await API.shared.imageData(url) else { return }
            image = UIImage(data: data)
        }
        .sheet(isPresented: $share) {
            if let image {
                ShareSheet(items: [image])
            }
        }
    }

    private func action(_ title: String, _ symbol: String,
                        run: @escaping () -> Void) -> some View {
        Button(action: run) {
            VStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.system(size: 21, weight: .medium))
                Text(title).font(pf(12.5, .medium))
            }
            .foregroundColor(C.label)
            .frame(maxWidth: .infinity)
            .frame(height: 82)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.dyn(0xF3F3F1, 0x292929)))
        }
        .buttonStyle(.plain)
    }

    private func save() {
        guard let image else {
            app.show(Tr("图片还没加载完"))
            return
        }
        Task {
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized || status == .limited else {
                app.show(Tr("需要相册权限才能保存"))
                return
            }
            try? await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
            app.show(Tr("图片已保存"))
            dismiss()
        }
    }
}
