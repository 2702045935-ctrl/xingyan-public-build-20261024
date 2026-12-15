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
            ZStack {
                Text(Tr("分享到"))
                    .font(pf(17, .semibold))
                    .foregroundColor(C.label)
                HStack {
                    Spacer(minLength: 0)
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(C.subLabel)
                            .frame(width: 36, height: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("关闭"))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    SharePreviewCard {
                        HStack(spacing: 11) {
                            RemoteImage(path: item.cover ?? "",
                                        icon: "play.rectangle.fill",
                                        mode: .fill, maxSide: 360)
                                .frame(width: 54, height: 54)
                                .clipShape(RoundedRectangle(
                                    cornerRadius: 8,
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

                    LazyVGrid(
                        columns: Array(
                            repeating: GridItem(.flexible(), spacing: 8),
                            count: 4
                        ),
                        spacing: 14
                    ) {
                        ShareActionTile(
                            title: "转发给朋友",
                            symbol: "message.fill",
                            tint: Color(hex: 0x07C160)
                        ) {
                            dismiss()
                            onForward?()
                        }
                        ShareActionTile(
                            title: "分享到生活圈",
                            symbol: "camera.fill",
                            tint: Color(hex: 0x07C160)
                        ) {
                            dismiss()
                            onToMoments?()
                        }
                        ShareActionTile(
                            title: item.favorited == true ? "已收藏" : "收藏",
                            symbol: item.favorited == true
                                ? "star.fill" : "star",
                            tint: Color(hex: 0xF2B43A)
                        ) {
                            dismiss()
                            onFavorite?()
                        }
                        ShareActionTile(
                            title: "复制链接",
                            symbol: "link",
                            tint: Color(hex: 0x2F80ED)
                        ) {
                            UIPasteboard.general.string = link
                            app.show(Tr("链接已复制，可以去聊天里粘贴"))
                            dismiss()
                        }
                        ShareActionTile(
                            title: "保存本地",
                            symbol: "arrow.down.to.line.compact",
                            tint: Color(hex: 0x8E8E93)
                        ) {
                            dismiss()
                            onSaveLocal?()
                        }
                    }

                    VStack(spacing: 0) {
                        textRow("举报", "exclamationmark.bubble") {
                            dismiss()
                            app.show(Tr("已提交举报，我们会尽快核实"))
                        }
                        HairLine(inset: 16)
                        textRow("不感兴趣", "hand.thumbsdown") {
                            dismiss()
                            onHide?()
                        }
                    }
                    .background(
                        C.cardBg,
                        in: RoundedRectangle(cornerRadius: 12,
                                             style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 12,
                                         style: .continuous)
                            .stroke(C.hairline, lineWidth: 0.6)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 2)
                .padding(.bottom, 14)
            }

            Button { dismiss() } label: {
                Text(Tr("取消"))
                    .font(pf(16, .medium))
                    .foregroundColor(C.label)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background {
                        RoundedRectangle(cornerRadius: 12,
                                         style: .continuous)
                            .fill(C.cardBg)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 12,
                                         style: .continuous)
                            .stroke(C.hairline, lineWidth: 0.6)
                    }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.bottom, max(10, L.safeBottom))
        }
        .background(ShareSheetTheme.pageBackdrop(scheme).ignoresSafeArea())
        .presentationDragIndicator(.hidden)
        .presentationDetents([.fraction(0.76), .large])
    }

    private func textRow(_ title: String, _ symbol: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            HStack(spacing: 10) {
                Image(systemName: symbol).font(.system(size: 16)).foregroundColor(C.subLabel).frame(width: 24)
                Text(Tr(title)).font(pf(16)).foregroundColor(C.label)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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

    private var pageCanvas: Color { Color.dyn(0xF2F2F7, 0x191919) }
    private var pageChrome: Color { Color.dyn(0xF2F2F7, 0x151517) }
    private var searchFill: Color { Color.dyn(0xF7F7F7, 0x2C2C2E) }
    private var pageRule: Color { Color.dyn(0xE5E5E5, 0x2C2C2E) }
    private var accent: Color { Color.dyn(0x24C77F, 0x3AD48C) }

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
                .padding(.horizontal, 8)
                .padding(.top, 4)
                .padding(.bottom, 14)
                .background(pageChrome.ignoresSafeArea(edges: .top))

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
                        ForEach(list) { contact in
                            Button {
                                toggle(contact.id)
                            } label: {
                                forwardContactRow(contact)
                            }
                            .buttonStyle(VideoForwardPressStyle())
                            .disabled(sending)
                            .accessibilityAddTraits(
                                picked.contains(contact.id)
                                    ? .isSelected : []
                            )
                        }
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
                        .foregroundStyle(C.label)
                        .frame(
                            minWidth: 62,
                            minHeight: 44,
                            alignment: .leading
                        )
                }
                .buttonStyle(.plain)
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
                        minHeight: 44,
                        alignment: .trailing
                    )
                }
                .buttonStyle(.plain)
                .disabled(picked.isEmpty || sending)
            }
            .padding(.horizontal, 16)
        }
        .frame(height: 44)
        .background(pageChrome)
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
        .frame(height: 36)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(searchFill)
        )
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
                        .foregroundStyle(C.green)
                        .padding(.horizontal, 9)
                        .frame(height: 28)
                        .background(Capsule().fill(C.green.opacity(0.09)))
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
                                    Color.dyn(0xF2F2F7, 0x2C2C2E)
                                )
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(sending)
                    }

                    if selectedContacts.count > visible.count {
                        Text("+\(selectedContacts.count - visible.count)")
                            .font(pf(12.5, .semibold))
                            .foregroundStyle(C.green)
                            .padding(.horizontal, 12)
                            .frame(height: 38)
                            .background(C.green.opacity(0.09), in: Capsule())
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(C.cardBg)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(pf(13))
            .foregroundStyle(C.subLabel)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 16)
            .frame(height: 33)
            .background(pageChrome)
    }

    private func forwardContactRow(_ contact: VideoContact) -> some View {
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
        .frame(height: 64)
        .background(pageCanvas)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(pageRule)
                .frame(height: 0.5)
                .padding(.leading, 109)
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
