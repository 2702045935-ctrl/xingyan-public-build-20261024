import SwiftUI

struct MomentPhotoReader: View {
    let moment: Moment
    let startIndex: Int
    let onOpenComments: () -> Void
    let onOpenLikes: ([MomentLike]) -> Void
    let onToggleLike: (Bool) -> Void
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var chromeVisible = false
    @State private var expanded = true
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

    var body: some View {
        GeometryReader { geo in
            let expandedHeight = min(360, geo.size.height * 0.44)
            let collapsedHeight = min(126, geo.size.height * 0.20)
            let panelHeight = expanded ? expandedHeight : collapsedHeight
            let landscape = geo.size.width > geo.size.height * 1.04
            let sidePanelWidth = min(
                420,
                max(300, geo.size.width * 0.38)
            )
            ZStack {
                Color(hex: 0x0C0C0E).ignoresSafeArea()

                if landscape {
                    HStack(spacing: 0) {
                        PhotoPager(
                            paths: images,
                            startIndex: startIndex,
                            showActions: true,
                            startsWithChromeVisible: true,
                            autoHideChrome: false,
                            onLongPress: nil,
                            onIndexChange: { index = $0 },
                            onChromeVisibilityChange: { chromeVisible = $0 },
                            onClose: onClose
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        readerPanel(maxHeight: geo.size.height)
                            .frame(width: sidePanelWidth)
                            .frame(maxHeight: .infinity, alignment: .top)
                            .background(Color(hex: 0x0C0C0E))
                            .overlay(alignment: .leading) {
                                Rectangle()
                                    .fill(Color.white.opacity(0.07))
                                    .frame(width: 0.5)
                            }
                    }
                } else {
                    VStack(spacing: 0) {
                        PhotoPager(
                            paths: images,
                            startIndex: startIndex,
                            showActions: true,
                            startsWithChromeVisible: true,
                            autoHideChrome: false,
                            onLongPress: nil,
                            onIndexChange: { index = $0 },
                            onChromeVisibilityChange: { chromeVisible = $0 },
                            onClose: onClose
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        readerPanel(maxHeight: panelHeight)
                            .frame(
                                width: nil,
                                height: panelHeight + L.safeBottom,
                                alignment: .bottom
                            )
                            .background(
                                Color(hex: 0x0C0C0E)
                                    .ignoresSafeArea(edges: .bottom)
                            )
                            .overlay(alignment: .top) {
                                Rectangle()
                                    .fill(Color.white.opacity(0.07))
                                    .frame(height: 0.5)
                            }
                    }
                    .ignoresSafeArea(edges: .bottom)
                }
            }
            .animation(
                reduceMotion ? nil : .easeInOut(duration: 0.22),
                value: expanded
            )
        }
        .onChange(of: chromeVisible) { visible in
            withAnimation(.easeOut(duration: reduceMotion ? 0.01 : 0.18)) {
                expanded = visible
            }
        }
        .onChange(of: moment.likedByMe) { _ in
            likedOverride = nil
        }
    }

    private func readerPanel(maxHeight: CGFloat) -> some View {
        VStack(spacing: 0) {
            readerHandle

            if !createdAtText.isEmpty {
                HStack {
                    Text(createdAtText)
                        .font(pfStyled(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.48))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, expanded ? 8 : 4)
            }

            if !expanded, !bodyText.isEmpty {
                HStack(spacing: 8) {
                    Text(RichText.linkified(bodyText))
                        .font(pfStyled(size: 14, weight: .regular))
                        .foregroundStyle(.white.opacity(0.88))
                        .lineSpacing(3)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 13)
            } else {
                expandedReader
                    .frame(maxHeight: maxHeight)
            }
        }
        .background(Color(hex: 0x0C0C0E))
        .opacity(chromeVisible || expanded ? 1 : 0)
        .offset(y: chromeVisible || expanded ? 0 : 26)
        .allowsHitTesting(chromeVisible || expanded)
    }

    private var readerHandle: some View {
        Button {
            withAnimation(.easeOut(duration: reduceMotion ? 0.01 : 0.2)) {
                expanded.toggle()
            }
        } label: {
            VStack(spacing: 8) {
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.34))
                    .frame(width: 34, height: 4)
                HStack(spacing: 6) {
                    Text(expanded ? Tr("收起阅读") : Tr("阅读全文"))
                        .font(pfStyled(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.70))
                    Image(systemName: expanded ? "chevron.down" : "chevron.up")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.48))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 9)
            .padding(.bottom, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(expanded ? Tr("收起阅读") : Tr("阅读全文"))
    }

    private var expandedReader: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Avatar(
                        path: moment.author?.avatarPath ?? "",
                        size: 34,
                        radius: 17,
                        circle: true
                    )
                    VStack(alignment: .leading, spacing: 2) {
                        Text(moment.author?.name ?? "")
                            .font(pfStyled(size: 14.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.94))
                        if let location = moment.location,
                           !location.trimmingCharacters(
                            in: .whitespacesAndNewlines
                           ).isEmpty {
                            Text(location)
                                .font(pfStyled(size: 11, weight: .regular))
                                .foregroundStyle(.white.opacity(0.42))
                        }
                    }
                    Spacer(minLength: 0)
                }

                if !bodyText.isEmpty {
                    Text(RichText.linkified(bodyText))
                        .font(pfStyled(size: 17, weight: .regular))
                        .foregroundStyle(.white.opacity(0.92))
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }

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
                                        : .white.opacity(0.62)
                                )
                            if showingLikeCount > 0 {
                                Text("\(showingLikeCount)")
                                    .font(pfStyled(size: 11.5, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.54))
                            }
                        }
                        .frame(height: 32)
                    }
                    .buttonStyle(.plain)

                    Button(action: onOpenComments) {
                        HStack(spacing: 5) {
                            Image(systemName: "bubble.right")
                                .font(.system(size: 15.5, weight: .medium))
                            if !(moment.comments ?? []).isEmpty {
                                Text("\((moment.comments ?? []).count)")
                                    .font(pfStyled(size: 11.5, weight: .medium))
                            }
                        }
                        .foregroundStyle(.white.opacity(0.62))
                        .frame(height: 32)
                    }
                    .buttonStyle(.plain)

                    Button { onOpenLikes(likes) } label: {
                        Image(systemName: "person.2")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white.opacity(0.54))
                            .frame(width: 34, height: 32)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("查看点赞"))

                    Spacer(minLength: 0)

                    Text(images.count > 1 ? "\(index + 1) / \(images.count)" : "")
                        .font(pfStyled(size: 10.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.34))
                        .monospacedDigit()
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 4)
            .padding(.bottom, max(18, L.safeBottom + 4))
        }
        .scrollIndicators(.hidden)
    }
}
