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
    @State private var sendingContact = ""

    private var link: String { item.video ?? "" }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(Tr("分享到"))
                        .font(pf(20, .bold))
                        .foregroundColor(C.label)
                    Text(Tr("选择一种方式分享这条内容"))
                        .font(pf(11.5))
                        .foregroundColor(C.subLabel)
                }
                Spacer(minLength: 0)
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(C.subLabel)
                        .frame(width: 34, height: 34)
                        .background { NativeMediaGlassCircleBackground() }
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
            .padding(.bottom, 14)

            SharePreviewCard {
                HStack(spacing: 13) {
                    RemoteImage(path: item.cover ?? "", icon: "play.rectangle.fill",
                                mode: .fill, maxSide: 360)
                        .frame(width: 76, height: 92)
                        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    VStack(alignment: .leading, spacing: 7) {
                        Text(Tr("视频"))
                            .font(pfStyled(size: 9, weight: .bold))
                            .tracking(1.1)
                            .foregroundColor(ShareSheetTheme.accent)
                        Text(item.desc?.isEmpty == false ? item.desc! : Tr("来自星言的视频"))
                            .font(pf(14.5, .semibold))
                            .foregroundColor(C.label)
                            .lineLimit(3)
                        if let author = item.author?.name, !author.isEmpty {
                            Text("@\(author)")
                                .font(pf(10.5))
                                .foregroundColor(C.subLabel)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
            .padding(.horizontal, 16)

            if !app.contacts.isEmpty {
                VideoShareRecipientRail(
                    contacts: Array(app.contacts.prefix(12)),
                    sending: sendingContact
                ) { contact in
                    sendToContact(contact)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }

            ShareBrandRail { brand in
                let opened = ShareBrandAction.open(brand, text: link)
                dismiss()
                if !opened {
                    app.show(Tr("内容已复制，请确认已安装") + Tr(brand.label))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)

            Text(Tr("更多操作"))
                .font(pf(12, .semibold))
                .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.top, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 8) {
                    ShareActionTile(title: "转发给朋友",
                                    subtitle: "星言好友",
                                    symbol: "paperplane.fill",
                                    tint: ShareSheetTheme.accent) {
                        dismiss()
                        onForward?()
                    }
                    ShareActionTile(title: "生活圈",
                                    subtitle: "分享动态",
                                    symbol: "camera.fill",
                                    tint: ShareSheetTheme.secondaryAccent) {
                        dismiss()
                        onToMoments?()
                    }
                    ShareActionTile(title: "收藏",
                                    subtitle: item.favorited == true ? "已收藏" : "稍后观看",
                                    symbol: item.favorited == true ? "star.fill" : "star",
                                    tint: Color(hex: 0xE2A03C)) {
                        dismiss()
                        onFavorite?()
                    }
                    ShareActionTile(title: "复制链接",
                                    subtitle: "发送或粘贴",
                                    symbol: "link",
                                    tint: Color(hex: 0x2B8CF6)) {
                        UIPasteboard.general.string = link
                        app.show(Tr("链接已复制，可以去聊天里粘贴"))
                        dismiss()
                    }
                    ShareActionTile(title: "保存本地",
                                    subtitle: "下载内容",
                                    symbol: "arrow.down.to.line.compact",
                                    tint: Color(hex: 0x8A8A8E)) {
                        dismiss()
                        onSaveLocal?()
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.top, 18)

            Rectangle().fill(C.hairline).frame(height: 0.5)
                .padding(.horizontal, 16)
                .padding(.top, 14)

            VStack(spacing: 0) {
                textRow("举报", "exclamationmark.bubble") { dismiss(); app.show(Tr("已提交举报，我们会尽快核实")) }
                HairLine(inset: 16)
                textRow("不感兴趣", "hand.thumbsdown") {
                    dismiss()
                    onHide?()
                }
            }
            .padding(.top, 4)

            Button { dismiss() } label: {
                Text(Tr("取消"))
                    .font(pf(16, .semibold))
                    .foregroundColor(C.label)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(Rectangle()),
                            interactive: true,
                            showsEdge: false
                        )
                    }
            }
            .buttonStyle(.plain)
            .padding(.top, 8)
        }
        .background(ShareSheetTheme.pageBackdrop(scheme).ignoresSafeArea())
        .shareSheetTranslucentBackground()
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

    private func sendToContact(_ contact: VideoContact) {
        guard sendingContact.isEmpty else { return }
        sendingContact = contact.id
        Task {
            do {
                let chatId = try await API.shared.directChat(userId: contact.id).id
                if !link.isEmpty {
                    try await API.shared.send(
                        chatId: chatId,
                        kind: "video",
                        content: link
                    )
                } else {
                    try await API.shared.send(
                        chatId: chatId,
                        kind: "text",
                        content: item.desc ?? Tr("来自星言的视频")
                    )
                }
                app.show(Tr("已发送给 ") + contact.name)
                dismiss()
            } catch {
                app.show((error as? LocalizedError)?.errorDescription
                         ?? Tr("发送失败"))
            }
            sendingContact = ""
        }
    }
}

private struct VideoShareRecipientRail: View {
    let contacts: [VideoContact]
    let sending: String
    let onTap: (VideoContact) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text(Tr("最近联系人"))
                .font(pf(12, .semibold))
                .foregroundStyle(C.subLabel)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(contacts) { contact in
                        Button {
                            onTap(contact)
                        } label: {
                            VStack(spacing: 7) {
                                ZStack {
                                    Avatar(
                                        path: contact.avatarPath,
                                        size: 50,
                                        radius: 25,
                                        circle: true
                                    )
                                    if sending == contact.id {
                                        Circle()
                                            .fill(Color.black.opacity(0.46))
                                        ProgressView()
                                            .tint(.white)
                                    }
                                }
                                Text(contact.name)
                                    .font(pf(10.5, .medium))
                                    .foregroundStyle(C.label)
                                    .lineLimit(1)
                                    .frame(width: 58)
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(!sending.isEmpty)
                    }
                }
                .padding(.horizontal, 2)
            }
        }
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
    @State private var sending = ""

    private var list: [VideoContact] {
        let key = q.trimmingCharacters(in: .whitespaces)
        let all = app.contacts
        if key.isEmpty { return all }
        return all.filter {
            $0.name.localizedCaseInsensitiveContains(key) ||
            ($0.username ?? "").localizedCaseInsensitiveContains(key) ||
            ($0.remark ?? "").localizedCaseInsensitiveContains(key)
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            NavBar(
                title: Tr("转发给朋友"),
                back: { dismiss() },
                right: { EmptyView() }
            )

            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 14) {
                    StarForwardHero(
                        symbol: "paperplane.fill",
                        kicker: "STAR DIRECT",
                        title: Tr("直接送到朋友"),
                        subtitle: Tr("轻触好友即可发送，不需要再选一次会话"),
                        badge: "\(app.contacts.count) " + Tr("位好友")
                    )

                    StarForwardSearch(placeholder: Tr("搜索好友"), text: $q)

                    VStack(alignment: .leading, spacing: 9) {
                        OrbitSectionLabel(
                            text: q.isEmpty ? Tr("星言好友") : Tr("搜索结果"),
                            count: list.count
                        )

                        if list.isEmpty {
                            StarForwardEmpty(text: Tr("没有找到匹配的好友"))
                        } else {
                            ForEach(list) { u in
                                Button {
                                    send(to: u)
                                } label: {
                                    StarForwardTargetRow(
                                        name: u.name,
                                        subtitle: subtitle(for: u),
                                        avatar: u.avatarPath,
                                        isGroup: false,
                                        selected: false,
                                        selecting: false,
                                        loading: sending == u.id,
                                        countBadge: u.online == true ? Tr("在线") : nil
                                    )
                                }
                                .buttonStyle(.plain)
                                .disabled(!sending.isEmpty)
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, 4)
                .padding(.bottom, 18)
            }
        }
        .background {
            StarRouteBackdrop()
        }
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 9) {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(OrbitTheme.jade)
                Text(sending.isEmpty ? Tr("轻触好友，立即发送") : Tr("正在沿星轨发送…"))
                    .font(pfStyled(size: 12, weight: .medium))
                    .foregroundStyle(OrbitTheme.secondary)
                Spacer(minLength: 0)
                if !sending.isEmpty {
                    ProgressView()
                        .tint(OrbitTheme.jade)
                        .scaleEffect(0.72)
                }
            }
            .padding(.horizontal, 15)
            .frame(height: 46)
            .background {
                ZStack {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Rectangle()),
                        interactive: true,
                        showsEdge: false
                    )
                    C.floatingSurface.opacity(0.48)
                }
            }
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(OrbitTheme.divider.opacity(0.7))
                    .frame(height: 0.5)
            }
        }
        .swipeBack { dismiss() }
    }

    private func subtitle(for u: VideoContact) -> String {
        let username = (u.username ?? "").trimmingCharacters(in: .whitespaces)
        if !username.isEmpty { return "@" + username }
        let remark = (u.remark ?? "").trimmingCharacters(in: .whitespaces)
        if !remark.isEmpty { return remark }
        return u.online ? Tr("在线") : Tr("星言好友")
    }

    private func send(to u: VideoContact) {
        if !sending.isEmpty { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        sending = u.id
        Task {
            do {
                let chat = try await API.shared.directChat(userId: u.id)

                if !videoContent.isEmpty {
                    _ = try await API.shared.send(chatId: chat.id, kind: "video", content: videoContent)
                } else {
                    _ = try await API.shared.send(chatId: chat.id, kind: "text", content: link)
                }
                app.show(Tr("已转发给 ") + u.name)
                dismiss()
            } catch {
                app.show((error as? LocalizedError)?.errorDescription ?? Tr("转发失败"))
            }
            sending = ""
        }
    }
}
