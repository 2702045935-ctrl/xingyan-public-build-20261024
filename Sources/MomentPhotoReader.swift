import SwiftUI

struct MomentPhotoReader: View {
    let moment: Moment
    let startIndex: Int
    let onOpenComments: () -> Void
    let onOpenLikes: ([MomentLike]) -> Void
    let onToggleLike: (Bool) -> Void
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var readerPresented = false
    @State private var readerExpanded = false
    @State private var readerDrag = CGSize.zero
    @State private var index = 0
    @State private var likedOverride: Bool?

    private var images: [String] { moment.images ?? [] }
    private var bodyText: String {
        (moment.content ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private var createdAtText: String {
        guard let date = TimeFmt.date(moment.createdAt) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = Locale(
            identifier: Lang.isEnglish
                ? "en_US"
                : (Lang.isRussian ? "ru_RU" : "zh_CN")
        )
        formatter.dateFormat = "HH:mm"
        return TimeFmt.yearMonthDay(date) + " · " + formatter.string(from: date)
    }
    private var likes: [MomentLike] { moment.likes ?? [] }
    private var showingLiked: Bool {
        likedOverride ?? (moment.likedByMe == true)
    }
    private var showingLikeCount: Int {
        let base = likes.count
        guard let likedOverride else { return base }
        let server = moment.likedByMe == true
        if likedOverride == server { return base }
        return max(0, base + (likedOverride ? 1 : -1))
    }
    private var panelAnimation: Animation {
        reduceMotion
            ? .linear(duration: 0.01)
            : .spring(response: 0.34, dampingFraction: 0.86)
    }
    private var readerShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
    }
    private var readerSurface: some View {
        ZStack {
            readerShape
                .fill(.ultraThinMaterial)
            readerShape
                .fill(Color(hex: 0x0C0C0E).opacity(0.72))
        }
        .environment(\.colorScheme, .dark)
        .overlay {
            readerShape
                .stroke(Color.white.opacity(0.10), lineWidth: 0.6)
        }
        .shadow(color: Color.black.opacity(0.42), radius: 26, y: 10)
    }

    var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            ZStack {
                Color(hex: 0x0C0C0E).ignoresSafeArea()
                photoPager

                if readerPresented {
                    if landscape {
                        landscapeReader(height: geo.size.height)
                    } else {
                        portraitReader(height: geo.size.height)
                    }
                }
            }
            .animation(panelAnimation, value: readerPresented)
            .animation(panelAnimation, value: readerExpanded)
        }
        .onChange(of: moment.likedByMe) { _ in
            likedOverride = nil
        }
    }

    private var photoPager: some View {
        PhotoPager(
            paths: images,
            startIndex: startIndex,
            showActions: true,
            startsWithChromeVisible: true,
            autoHideChrome: true,
            onLongPress: nil,
            onIndexChange: { index = $0 },
            onOpenDetails: { openReader() },
            onClose: onClose
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func portraitReader(height: CGFloat) -> some View {
        let compactHeight = min(330, max(240, height * 0.40))
        let expandedHeight = min(560, max(compactHeight, height * 0.72))
        let panelHeight = readerExpanded ? expandedHeight : compactHeight
        return readerPanel(landscape: false)
            .frame(height: panelHeight)
            .padding(.horizontal, 8)
            .padding(.bottom, max(8, L.safeBottom + 4))
            .offset(
                y: readerExpanded
                    ? max(0, readerDrag.height)
                    : min(160, max(-56, readerDrag.height))
            )
            .opacity(
                1 - min(
                    0.22,
                    max(CGFloat.zero, readerDrag.height) / 420
                )
            )
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity,
                alignment: .bottom
            )
            .transition(
                .move(edge: .bottom)
                    .combined(with: .opacity)
            )
            .zIndex(4)
    }

    private func landscapeReader(height: CGFloat) -> some View {
        let panelWidth = min(380, max(304, L.width * 0.38))
        let panelHeight = max(
            220,
            height - max(8, L.safeTop + 4) - max(8, L.safeBottom + 4)
        )
        return readerPanel(landscape: true)
            .frame(width: panelWidth, height: panelHeight)
            .padding(.top, max(8, L.safeTop + 4))
            .padding(.bottom, max(8, L.safeBottom + 4))
            .padding(.trailing, max(8, L.safeRight + 8))
            .offset(x: max(0, readerDrag.width))
            .opacity(
                1 - min(
                    0.22,
                    max(CGFloat.zero, readerDrag.width) / 360
                )
            )
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity,
                alignment: .trailing
            )
            .transition(
                .move(edge: .trailing)
                    .combined(with: .opacity)
            )
            .zIndex(4)
    }

    private func readerPanel(landscape: Bool) -> some View {
        VStack(spacing: 0) {
            readerHeader(landscape: landscape)
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 0.5)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    identityRow
                    if !bodyText.isEmpty {
                        Text(RichText.linkified(bodyText))
                            .font(pfStyled(size: 17, weight: .regular))
                            .foregroundStyle(.white.opacity(0.92))
                            .lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                    actionRow
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 18)
            }
            .scrollIndicators(.hidden)
        }
        .background(readerSurface)
        .clipShape(readerShape)
        .contentShape(readerShape)
    }

    private func readerDragGesture(landscape: Bool) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                if landscape {
                    readerDrag = CGSize(
                        width: max(0, value.translation.width),
                        height: 0
                    )
                } else {
                    readerDrag = CGSize(
                        width: 0,
                        height: value.translation.height
                    )
                }
            }
            .onEnded { value in
                if landscape {
                    if value.translation.width > 84 {
                        closeReader()
                    } else {
                        withAnimation(panelAnimation) {
                            readerDrag = .zero
                        }
                    }
                    return
                }
                if value.translation.height > 88 {
                    if readerExpanded {
                        withAnimation(panelAnimation) {
                            readerExpanded = false
                            readerDrag = .zero
                        }
                    } else {
                        closeReader()
                    }
                } else if value.translation.height < -56,
                          !readerExpanded {
                    withAnimation(panelAnimation) {
                        readerExpanded = true
                        readerDrag = .zero
                    }
                } else {
                    withAnimation(panelAnimation) {
                        readerDrag = .zero
                    }
                }
            }
    }

    private func readerHeader(landscape: Bool) -> some View {
        HStack(spacing: 10) {
            Color.clear
                .frame(width: 30, height: 30)
            Spacer(minLength: 0)
            if landscape {
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.36))
                    .frame(width: 36, height: 4)
            } else {
                Button {
                    withAnimation(panelAnimation) {
                        readerExpanded.toggle()
                    }
                } label: {
                    VStack(spacing: 4) {
                        Capsule(style: .continuous)
                            .fill(Color.white.opacity(0.36))
                            .frame(width: 36, height: 4)
                        Image(
                            systemName: readerExpanded
                                ? "chevron.down" : "chevron.up"
                        )
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.46))
                    }
                    .frame(width: 72, height: 30)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    readerExpanded ? Tr("收起") : Tr("更多")
                )
            }
            Spacer(minLength: 0)
            Button {
                closeReader()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white.opacity(0.76))
                    .frame(width: 30, height: 30)
                    .background {
                        Circle()
                            .fill(Color.white.opacity(0.09))
                    }
            }
            .buttonStyle(ApplePhotoGlassPressStyle())
            .accessibilityLabel(Tr("关闭"))
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .simultaneousGesture(readerDragGesture(landscape: landscape))
    }

    private var identityRow: some View {
        HStack(alignment: .center, spacing: 11) {
            Avatar(
                path: moment.author?.avatarPath ?? "",
                size: 36,
                radius: 18,
                circle: true
            )
            VStack(alignment: .leading, spacing: 3) {
                Text(moment.author?.name ?? "")
                    .font(pfStyled(size: 15.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))
                    .lineLimit(1)
                HStack(spacing: 7) {
                    if !createdAtText.isEmpty {
                        Text(createdAtText)
                            .font(pfStyled(size: 11.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.50))
                            .lineLimit(1)
                    }
                    if let location = moment.location,
                       !location.trimmingCharacters(
                        in: .whitespacesAndNewlines
                       ).isEmpty {
                        Circle()
                            .fill(Color.white.opacity(0.24))
                            .frame(width: 2.5, height: 2.5)
                        Text(location)
                            .font(pfStyled(size: 11.5, weight: .regular))
                            .foregroundStyle(.white.opacity(0.46))
                            .lineLimit(1)
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var actionRow: some View {
        VStack(spacing: 14) {
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 0.5)
            HStack(spacing: 22) {
                Button {
                    let next = !showingLiked
                    likedOverride = next
                    onToggleLike(next)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: showingLiked ? "heart.fill" : "heart")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(
                                showingLiked
                                    ? Color(hex: 0xFF5A73)
                                    : Color.white.opacity(0.64)
                            )
                        if showingLikeCount > 0 {
                            Text("\(showingLikeCount)")
                                .font(pfStyled(size: 11.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.58))
                        }
                    }
                    .frame(height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("赞"))

                Button(action: onOpenComments) {
                    HStack(spacing: 5) {
                        Image(systemName: "bubble.right")
                            .font(.system(size: 15.5, weight: .medium))
                        if !(moment.comments ?? []).isEmpty {
                            Text("\((moment.comments ?? []).count)")
                                .font(pfStyled(size: 11.5, weight: .medium))
                        }
                    }
                    .foregroundStyle(.white.opacity(0.64))
                    .frame(height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("评论"))

                Button {
                    onOpenLikes(likes)
                } label: {
                    Image(systemName: "person.2")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.56))
                        .frame(width: 34, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("查看点赞"))

                Spacer(minLength: 0)

                Text(images.count > 1 ? "\(index + 1) / \(images.count)" : "")
                    .font(pfStyled(size: 10.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.38))
                    .monospacedDigit()
            }
        }
    }

    private func openReader() {
        withAnimation(panelAnimation) {
            readerDrag = .zero
            readerExpanded = false
            readerPresented = true
        }
    }

    private func closeReader() {
        withAnimation(panelAnimation) {
            readerDrag = .zero
            readerPresented = false
            readerExpanded = false
        }
    }
}
