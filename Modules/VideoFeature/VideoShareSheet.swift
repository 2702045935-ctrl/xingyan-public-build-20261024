import SwiftUI

struct VideoShareSheet: View {
    @ObservedObject private var app = VideoAppState.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    let item: FeedItem

    var onForward: (() -> Void)? = nil
    var onToMoments: (() -> Void)? = nil
    var onFavorite: (() -> Void)? = nil
    var onSaveLocal: (() -> Void)? = nil
    var onHide: (() -> Void)? = nil

    private var link: String { item.video ?? "" }

    var body: some View {
        VStack(spacing: 0) {
            VideoShareTopBar(title: "分享到") { dismiss() }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    SharePreviewCard {
                        HStack(spacing: 12) {
                            RemoteImage(path: item.cover ?? "",
                                        icon: "play.rectangle.fill",
                                        mode: .fill, maxSide: 360)
                                .frame(width: 50, height: 50)
                                .clipShape(RoundedRectangle(
                                    cornerRadius: 10,
                                    style: .continuous
                                ))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.desc?.isEmpty == false
                                     ? item.desc!
                                     : Tr("来自星言的视频"))
                                    .font(pf(15, .semibold))
                                    .foregroundColor(C.label)
                                    .lineLimit(2)
                                let author = item.author?.name ?? ""
                                if !author.isEmpty {
                                    Text("@" + author)
                                        .font(pf(11.5))
                                        .foregroundColor(C.subLabel)
                                        .lineLimit(1)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 12)

                    VideoShareSectionHeader(title: "分享")
                    VideoShareActionGroup {
                        VideoShareActionRow(
                            title: "转发给朋友",
                            symbol: "message.fill",
                            tint: ShareSheetTheme.accent
                        ) {
                            dismiss()
                            onForward?()
                        }
                        VideoShareActionRow(
                            title: "分享到生活圈",
                            symbol: "camera.fill",
                            tint: ShareSheetTheme.accent
                        ) {
                            dismiss()
                            onToMoments?()
                        }
                        VideoShareActionRow(
                            title: "复制链接",
                            symbol: "link",
                            showsDivider: false
                        ) {
                            UIPasteboard.general.string = link
                            app.show(Tr("链接已复制，可以去聊天里粘贴"))
                            dismiss()
                        }
                    }

                    VideoShareSectionHeader(title: "更多")
                    VideoShareActionGroup {
                        VideoShareActionRow(
                            title: item.favorited == true ? "已收藏" : "收藏",
                            symbol: item.favorited == true
                                ? "star.fill" : "star",
                            completed: item.favorited == true,
                            showsChevron: item.favorited != true
                        ) {
                            dismiss()
                            onFavorite?()
                        }
                        VideoShareActionRow(
                            title: "保存本地",
                            symbol: "arrow.down.to.line.compact"
                        ) {
                            dismiss()
                            onSaveLocal?()
                        }
                        VideoShareActionRow(
                            title: "举报",
                            symbol: "exclamationmark.bubble"
                        ) {
                            dismiss()
                            app.show(Tr("已提交举报，我们会尽快核实"))
                        }
                        VideoShareActionRow(
                            title: "不感兴趣",
                            symbol: "hand.thumbsdown",
                            showsDivider: false
                        ) {
                            dismiss()
                            onHide?()
                        }
                    }
                }
                .padding(.bottom, max(18, L.safeBottom))
            }
        }
        .background(ShareSheetTheme.pageBackdrop(scheme).ignoresSafeArea())
        .presentationDragIndicator(.hidden)
        .presentationDetents([.fraction(0.76), .large])
    }
}

private struct VideoForwardGlassBar: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NativeMediaGlassSurface(
            shape: AnyShape(Rectangle()),
            interactive: false,
            showsEdge: false,
            tint: scheme == .dark
                ? Color.black.opacity(0.24)
                : nil
        )
        .ignoresSafeArea(edges: .top)
    }
}

public struct VideoForwardPicker: View {
    @ObservedObject private var app = VideoAppState.shared
    @Environment(\.dismiss) private var dismiss

    let link: String
    var videoContent: String = ""

    public init(link: String, videoContent: String = "") {
        self.link = link
        self.videoContent = videoContent
    }

    @State private var q = ""
    @State private var sending = false
    @State private var picked: Set<String> = []

    private var pageCanvas: Color { C.pageBg }
    private var pageChrome: Color { C.chrome }
    private var searchFill: Color { C.fieldBg }
    private var pageRule: Color { C.hairline }
    private var accent: Color { Color(uiColor: .systemBlue) }

    private var list: [VideoContact] {
        let key = q.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let all = app.contacts
        guard !key.isEmpty else { return all }
        return all.filter {
            $0.name.localizedCaseInsensitiveContains(key) ||
            ($0.username ?? "").localizedCaseInsensitiveContains(key) ||
            ($0.remark ?? "").localizedCaseInsensitiveContains(key)
        }
    }

    private var selectedContacts: [VideoContact] {
        app.contacts.filter { picked.contains($0.id) }
    }

    private var resolvedVideoContent: String {
        let raw = videoContent.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if !raw.isEmpty { return raw }
        let source = link.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !source.isEmpty,
              let data = try? JSONSerialization.data(
                  withJSONObject: ["url": source]
              ),
              let value = String(data: data, encoding: .utf8) else {
            return source
        }
        return value
    }

    public var body: some View {
        VStack(spacing: 0) {
            pickerTopBar

            pickerSearch
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 14)
                .background(Color.clear)

            if !selectedContacts.isEmpty {
                selectedStrip
            }

            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 0) {
                    sectionTitle(
                        q.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty ? Tr("选择朋友") : Tr("搜索结果")
                    )

                    if list.isEmpty {
                        forwardEmptyState
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(list.enumerated()),
                                    id: \.element.id) { index, contact in
                                Button {
                                    toggle(contact.id)
                                } label: {
                                    forwardContactRow(
                                        contact,
                                        showsDivider: index < list.count - 1
                                    )
                                }
                                .buttonStyle(VideoForwardPressStyle())
                                .disabled(sending)
                                .accessibilityAddTraits(
                                    picked.contains(contact.id)
                                        ? .isSelected : []
                                )
                            }
                        }
                        .videoForwardGroupedSurface()
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                    }

                    Spacer(minLength: max(24, L.safeBottom))
                }
            }
        }
        .background(pageCanvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack {
            if !sending { dismiss() }
        }
    }

    private var pickerTopBar: some View {
        ZStack {
            Text(Tr("转发给朋友"))
                .font(pf(17, .semibold))
                .foregroundStyle(C.label)

            HStack(spacing: 0) {
                Button {
                    if !sending { dismiss() }
                } label: {
                    Text(Tr("取消"))
                        .font(pf(16))
                        .foregroundStyle(accent)
                        .frame(
                            minWidth: 54,
                            minHeight: 36,
                            alignment: .leading
                        )
                }
                .buttonStyle(VideoForwardPressStyle())
                .disabled(sending)

                Spacer(minLength: 0)

                Button {
                    sendSelected()
                } label: {
                    Group {
                        if sending {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Text(
                                picked.isEmpty
                                    ? Tr("发送")
                                    : Tr("发送") + "(\(picked.count))"
                            )
                            .font(pf(16, .semibold))
                            .foregroundStyle(
                                picked.isEmpty ? C.subLabel : accent
                            )
                        }
                    }
                    .frame(
                        minWidth: 62,
                        minHeight: 36,
                        alignment: .trailing
                    )
                }
                .buttonStyle(VideoForwardPressStyle())
                .disabled(picked.isEmpty || sending)
            }
            .padding(.horizontal, 14)
        }
        .frame(height: 48)
        .background {
            VideoForwardGlassBar()
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(pageRule.opacity(0.55))
                .frame(height: 0.5)
        }
    }

    private var pickerSearch: some View {
        HStack(spacing: 6) {
            Spacer(minLength: 0)
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(C.subLabel)
            TextField(Tr("搜索"), text: $q)
                .font(pf(15))
                .foregroundStyle(C.label)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .multilineTextAlignment(.center)
                .frame(maxWidth: 180)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(searchFill)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(pageRule.opacity(0.52), lineWidth: 0.5)
        }
    }

    private var selectedStrip: some View {
        let visible = Array(selectedContacts.prefix(24))
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(Tr("已选择") + " \(picked.count) " + Tr("位朋友"))
                    .font(pf(12.5, .semibold))
                    .foregroundStyle(C.subLabel)
                Spacer(minLength: 0)
                Button {
                    withAnimation(.easeOut(duration: 0.16)) {
                        picked.removeAll()
                    }
                } label: {
                    Text(Tr("清除"))
                        .font(pf(12.5, .semibold))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 9)
                        .frame(height: 28)
                        .background(Capsule().fill(accent.opacity(0.10)))
                }
                .buttonStyle(.plain)
                .disabled(sending)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(visible) { contact in
                        Button {
                            toggle(contact.id)
                        } label: {
                            HStack(spacing: 7) {
                                Avatar(
                                    path: contact.avatarPath,
                                    size: 30,
                                    radius: 15,
                                    circle: true
                                )
                                Text(contact.name)
                                    .font(pf(13, .medium))
                                    .foregroundStyle(C.label)
                                    .lineLimit(1)
                                Image(systemName: "xmark")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundStyle(C.subLabel)
                            }
                            .padding(.leading, 4)
                            .padding(.trailing, 10)
                            .frame(height: 38)
                            .background(
                                Capsule().fill(
                                    C.fieldBg
                                )
                            )
                            .overlay {
                                Capsule().stroke(
                                    pageRule.opacity(0.55),
                                    lineWidth: 0.5
                                )
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(sending)
                    }

                    if selectedContacts.count > visible.count {
                        Text("+\(selectedContacts.count - visible.count)")
                            .font(pf(12.5, .semibold))
                            .foregroundStyle(accent)
                            .padding(.horizontal, 12)
                            .frame(height: 38)
                            .background(accent.opacity(0.10), in: Capsule())
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.clear)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(pf(13, .semibold))
            .foregroundStyle(C.subLabel)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 20)
            .frame(height: 30)
            .background(Color.clear)
    }

    private func forwardContactRow(
        _ contact: VideoContact,
        showsDivider: Bool = true
    ) -> some View {
        let selected = picked.contains(contact.id)
        return HStack(spacing: 0) {
            VideoForwardSelectionMark(
                selected: selected,
                size: 24,
                tint: accent
            )
            .padding(.leading, 16)

            Avatar(
                path: contact.avatarPath,
                size: 40,
                radius: 20,
                circle: true
            )
            .padding(.leading, 16)

            Text(contact.name)
                .font(pf(16))
                .foregroundStyle(C.label)
                .lineLimit(1)
                .layoutPriority(1)
                .padding(.leading, 13)

            Spacer(minLength: 8)
        }
        .padding(.trailing, 18)
        .frame(height: 62)
        .background(Color.clear)
        .overlay(alignment: .bottom) {
            if showsDivider {
                Rectangle()
                    .fill(pageRule.opacity(0.72))
                    .frame(height: 0.5)
                    .padding(.leading, 109)
            }
        }
        .contentShape(Rectangle())
    }

    private var forwardEmptyState: some View {
        VStack(spacing: 9) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(C.subLabel.opacity(0.72))
            Text(Tr("没有找到匹配的好友"))
                .font(pf(13.5))
                .foregroundStyle(C.subLabel)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 210)
    }

    private func toggle(_ id: String) {
        guard !sending else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        withAnimation(.easeOut(duration: 0.14)) {
            if picked.contains(id) {
                picked.remove(id)
            } else {
                picked.insert(id)
            }
        }
    }

    private func sendSelected() {
        guard !sending else { return }
        let targets = selectedContacts
        guard !targets.isEmpty else { return }
        sending = true
        let content = resolvedVideoContent
        Task {
            var delivered = 0
            var failed = 0
            await withTaskGroup(of: (Int, Int).self) { group in
                for contact in targets {
                    group.addTask {
                        do {
                            let chat = try await API.shared.directChat(
                                userId: contact.id
                            )
                            if !content.isEmpty {
                                try await API.shared.send(
                                    chatId: chat.id,
                                    kind: "video",
                                    content: content
                                )
                            } else {
                                try await API.shared.send(
                                    chatId: chat.id,
                                    kind: "text",
                                    content: Tr("来自星言的视频")
                                )
                            }
                            return (1, 0)
                        } catch {
                            return (0, 1)
                        }
                    }
                }
                for await result in group {
                    delivered += result.0
                    failed += result.1
                }
            }
            sending = false
            if delivered == 0 {
                app.show(Tr("转发失败，请检查网络后重试"))
                return
            }
            if failed > 0 {
                app.show(Tr("部分内容转发失败，请重试"))
            } else if targets.count == 1 {
                app.show(Tr("已转发给 ") + targets[0].name)
            } else {
                app.show(
                    Tr("已转发给") + " "
                        + String(targets.count) + " " + Tr("位朋友")
                )
            }
            dismiss()
        }
    }
}

private extension View {
    func videoForwardGroupedSurface() -> some View {
        self
            .background(
                C.cardBg,
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(C.hairline.opacity(0.76), lineWidth: 0.6)
            }
            .clipShape(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
    }
}

private struct VideoForwardSelectionMark: View {
    let selected: Bool
    let size: CGFloat
    let tint: Color

    var body: some View {
        ZStack {
            if selected {
                Circle().fill(tint)
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.46, weight: .bold))
                    .foregroundStyle(.white)
            } else {
                Circle()
                    .strokeBorder(
                        Color.primary.opacity(0.20),
                        lineWidth: 1.25
                    )
            }
        }
        .frame(width: size, height: size)
    }
}

private struct VideoForwardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.58 : 1)
            .animation(
                .easeOut(duration: 0.10),
                value: configuration.isPressed
            )
    }
}

private struct VideoShareActionGroup<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .background(
            C.cardBg,
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(C.hairline.opacity(0.76), lineWidth: 0.6)
        }
        .clipShape(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }
}

private struct VideoShareTopBar: View {
    let title: String
    let onCancel: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            Text(Tr(title))
                .font(pf(17, .semibold))
                .foregroundStyle(ShareSheetTheme.ink(scheme))

            HStack(spacing: 0) {
                Button(action: onCancel) {
                    Text(Tr("取消"))
                        .font(pf(16))
                        .foregroundStyle(Color(uiColor: .systemBlue))
                        .frame(
                            minWidth: 54,
                            minHeight: 36,
                            alignment: .leading
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(VideoShareRowPressStyle())
                .accessibilityLabel(Tr("取消"))

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
        }
        .frame(height: 48)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Rectangle()),
                interactive: false,
                showsEdge: false,
                tint: scheme == .dark
                    ? Color.black.opacity(0.24)
                    : nil
            )
            .ignoresSafeArea(edges: .top)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ShareSheetTheme.rule(scheme).opacity(0.55))
                .frame(height: 0.5)
        }
    }
}

private struct VideoShareSectionHeader: View {
    let title: String

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 0) {
            Text(Tr(title))
                .font(pf(13, .semibold))
                .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .frame(height: 30)
        .background(Color.clear)
    }
}

private struct VideoShareActionRow: View {
    let title: String
    let symbol: String
    var tint: Color? = nil
    var completed: Bool = false
    var showsChevron: Bool = true
    var showsDivider: Bool = true
    let action: () -> Void

    @Environment(\.colorScheme) private var scheme

    private var resolvedTint: Color {
        if completed { return ShareSheetTheme.accent }
        return tint ?? ShareSheetTheme.secondaryInk(scheme)
    }

    var body: some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(
                            resolvedTint.opacity(
                                scheme == .dark ? 0.20 : 0.11
                            )
                        )
                    Image(systemName: symbol)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(resolvedTint)
                }
                .frame(width: 32, height: 32)

            Text(Tr(title))
                .font(pf(16))
                    .foregroundStyle(ShareSheetTheme.ink(scheme))
                    .lineLimit(1)

                Spacer(minLength: 8)

                if completed {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ShareSheetTheme.accent)
                        .frame(width: 22, height: 22)
                } else if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(C.subLabel.opacity(0.68))
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(Color.clear)
            .overlay(alignment: .bottom) {
                if showsDivider {
                    Rectangle()
                        .fill(ShareSheetTheme.rule(scheme).opacity(0.72))
                        .frame(height: 0.5)
                        .padding(.leading, 60)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(VideoShareRowPressStyle())
    }
}

private struct VideoShareRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                Color.primary
                    .opacity(configuration.isPressed ? 0.045 : 0)
                    .allowsHitTesting(false)
            }
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(
                .easeOut(duration: 0.10),
                value: configuration.isPressed
            )
    }
}
