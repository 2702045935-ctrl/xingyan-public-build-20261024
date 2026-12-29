import SwiftUI

final class LangStore: ObservableObject {
    static let shared = LangStore()
    static let key = "chris.lang"
    static let supportedCodes = ["zh", "en", "ru"]

    @Published private(set) var code: String
    @Published var copyVersion = 0

    var locale: Locale {
        Locale(identifier: code == "en"
                ? "en_US"
                : (code == "ru" ? "ru_RU" : "zh_Hans_CN"))
    }

    private init() {
        if let saved = UserDefaults.standard.string(forKey: LangStore.key) {
            code = Self.normalize(saved)
        } else {

            let sys = Locale.preferredLanguages.first?.lowercased() ?? "zh"
            if sys.hasPrefix("ru") {
                code = "ru"
            } else if sys.hasPrefix("en") {
                code = "en"
            } else {
                code = "zh"
            }
        }
    }

    func setLanguage(_ next: String) {
        let normalized = Self.normalize(next)
        guard code != normalized else { return }
        UserDefaults.standard.set(normalized, forKey: Self.key)
        code = normalized
        // @Published emits before assignment; one post-assignment signal keeps
        // every open page on the new language without tearing down its state.
        objectWillChange.send()
    }

    private static func normalize(_ raw: String) -> String {
        let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        return supportedCodes.contains(clean) ? clean : "zh"
    }
}

enum Lang {
    static var code: String {
        get { LangStore.shared.code }
        set { LangStore.shared.setLanguage(newValue) }
    }
    static var isEnglish: Bool { LangStore.shared.code != "zh" }
    static var isRussian: Bool { LangStore.shared.code == "ru" }
    static func t(_ zh: String, _ en: String) -> String { isEnglish ? en : zh }

    static var name: String {
        switch code {
        case "en": return "English"
        case "ru": return "Русский"
        default: return "简体中文"
        }
    }
}

enum AppTypography {
    static var usesWesternSystemFace: Bool {
        Lang.code == "en" || Lang.code == "ru"
    }
}

struct GroupQRView: View {
    let chat: Chat

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var code = ""
    @State private var url = ""
    @State private var rows: [String] = []
    @State private var loading = true
    @State private var saved = false
    @State private var copied = false
    @State private var showShare = false
    @State private var showInviteCard = false

    private let whatsappGreen = Color(hex: 0x25D366)
    private let whatsappDeep = Color(hex: 0x128C7E)

    private var usesGeneratedGroupAvatar: Bool {
        let path = (chat.avatar ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return path.isEmpty || path.contains("/uploads/group-")
    }

    private var inviteInfo: GroupInviteCardInfo {
        GroupInviteCardInfo(
            groupId: chat.id,
            groupName: chat.name,
            avatar: chat.avatar ?? "",
            memberIds: Array(
                (chat.memberIds ?? []).prefix(
                    GroupMosaicGeometry.previewMemberLimit
                )
            ),
            memberCount: chat.memberCount ?? 0,
            inviterId: app.me?.id ?? "",
            inviterName: app.me?.name ?? "",
            code: code,
            inviteURL: url
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("邀请加入"), back: { dismiss() }) {
                Button {
                    saveToAlbum()
                } label: {
                    Text(saved ? Tr("已保存") : Tr("保存"))
                        .font(pf(16, .semibold))
                        .foregroundColor(
                            rows.isEmpty
                                ? C.subLabel
                                : GroupInviteVisual.accentDeep
                        )
                        .frame(height: L.navH)
                        .padding(.trailing, 16)
                }
                .buttonStyle(.plain)
                .disabled(rows.isEmpty)
            }

            ScrollView {
                VStack(spacing: 14) {
                    inviteHeader
                    qrInviteCard
                    inviteLinkCard
                    inviteActions

                    Text(Tr("二维码和邀请链接都会加入这个群"))
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 18)
                        .padding(.top, 2)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, max(28, L.safeBottom))
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            GroupInvitePrimaryButton(
                title: loading
                    ? Tr("正在生成…")
                    : (rows.isEmpty
                       ? Tr("暂不可用")
                       : Tr("发送群邀请卡")),
                symbol: "paperplane.fill",
                busy: loading,
                enabled: !rows.isEmpty && !code.isEmpty
            ) {
                showInviteCard = true
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, max(8, L.safeBottom * 0.34))
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Rectangle()),
                    showsEdge: false
                )
                .ignoresSafeArea(edges: .bottom)
            }
        }

        .modifier(BrightenScreen())
        .sheet(isPresented: $showShare) {
            ShareSheet(items: [url])
        }
        .sheet(isPresented: $showInviteCard) {
            ForwardPickerView(items: [inviteForwardItem]) {
                app.show(Tr("群邀请卡已发送"))
            }
            .environmentObject(app)
        }
        .task {
            await loadInvite()
        }
    }

    private var inviteHeader: some View {
        GroupInviteGroupIdentityCard(
            info: inviteInfo,
            eyebrow: Tr("群聊邀请"),
            detail: Tr("扫码或打开邀请链接即可加入群聊"),
            avatarSize: 64
        )
    }

    private var qrInviteCard: some View {
        GroupInviteSurface(padding: 18, cornerRadius: 22) {
            VStack(spacing: 14) {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Tr("扫码加入群聊"))
                            .font(pf(17, .semibold))
                            .foregroundColor(C.label)
                        Text(Tr("让朋友用星言扫一扫"))
                            .font(pf(12.5))
                            .foregroundColor(C.subLabel)
                    }

                    Spacer(minLength: 6)

                    if !code.isEmpty {
                        Text(code)
                            .font(pfStyled(
                                size: 11.5,
                                weight: .semibold,
                                design: .monospaced
                            ))
                            .foregroundColor(GroupInviteVisual.accentDeep)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .padding(.horizontal, 9)
                            .frame(height: 26)
                            .background(
                                GroupInviteVisual.accentSoft,
                                in: Capsule(style: .continuous)
                            )
                            .accessibilityLabel(Tr("邀请码") + " " + code)
                    }
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white)
                        .overlay {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Color.black.opacity(0.055), lineWidth: 0.6)
                        }

                    if loading {
                        VStack(spacing: 10) {
                            ProgressView()
                                .tint(GroupInviteVisual.accentDeep)
                            Text(Tr("正在生成二维码…"))
                                .font(pf(12.5, .medium))
                                .foregroundColor(Color.gray)
                        }
                    } else if rows.isEmpty {
                        VStack(spacing: 9) {
                            Image(systemName: "qrcode")
                                .font(.system(size: 24, weight: .medium))
                                .foregroundColor(Color.gray)
                            Text(Tr("二维码生成失败"))
                                .font(pf(14, .semibold))
                                .foregroundColor(Color(hex: 0x3A3A3C))
                            Button {
                                Task { await loadInvite() }
                            } label: {
                                Text(Tr("重试"))
                                    .font(pf(13, .semibold))
                                    .foregroundColor(Color.white)
                                    .padding(.horizontal, 14)
                                    .frame(height: 32)
                                    .background(
                                        GroupInviteVisual.accent,
                                        in: Capsule(style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    } else {
                        QRCanvas(
                            rows: rows,
                            avatar: chat.avatar ?? "",
                            group: true,
                            chatId: chat.id,
                            memberIds: chat.memberIds ?? []
                        )
                        .frame(width: 218, height: 218)
                    }
                }
                .frame(width: 246, height: 246)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    loading
                        ? Tr("正在生成群二维码")
                        : (rows.isEmpty
                           ? Tr("群二维码生成失败")
                           : Tr("群二维码") + "，" + chat.name)
                )
            }
        }
    }

    private var inviteLinkCard: some View {
        GroupInviteSurface(padding: 14, cornerRadius: 18) {
            VStack(alignment: .leading, spacing: 7) {
                Text(Tr("邀请链接"))
                    .font(pf(12.5, .semibold))
                    .foregroundColor(C.subLabel)

                HStack(spacing: 9) {
                    Image(systemName: "link")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(GroupInviteVisual.accentDeep)
                        .frame(width: 28, height: 28)
                        .background(
                            GroupInviteVisual.accentSoft,
                            in: RoundedRectangle(
                                cornerRadius: 8,
                                style: .continuous
                            )
                        )

                    Text(url.isEmpty ? Tr("正在生成邀请链接…") : url)
                        .font(pfStyled(
                            size: 12.5,
                            weight: .medium,
                            design: .monospaced
                        ))
                        .foregroundColor(url.isEmpty ? C.subLabel : C.label)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var inviteActions: some View {
        GroupInviteSurface(cornerRadius: 18) {
            VStack(spacing: 0) {
                inviteActionRow(
                    symbol: "doc.on.doc",
                    title: Tr("复制邀请链接"),
                    detail: Tr("复制链接文本"),
                    trailing: copied ? Tr("已复制") : ""
                ) {
                    copyInviteLink()
                }
                .disabled(url.isEmpty)
                .opacity(url.isEmpty ? 0.48 : 1)

                HairLine(inset: 56)

                inviteActionRow(
                    symbol: "square.and.arrow.up",
                    title: Tr("分享邀请"),
                    detail: Tr("使用系统分享"),
                    trailing: ""
                ) {
                    showShare = true
                }
                .disabled(url.isEmpty)
                .opacity(url.isEmpty ? 0.48 : 1)
            }
        }
    }

    private func inviteActionRow(
        symbol: String,
        title: String,
        detail: String,
        trailing: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundColor(GroupInviteVisual.accentDeep)
                    .frame(width: 34, height: 34)
                    .background(
                        GroupInviteVisual.accentSoft,
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(pf(15.5, .medium))
                        .foregroundColor(C.label)
                    Text(detail)
                        .font(pf(12))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if trailing.isEmpty {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(C.subLabel.opacity(0.56))
                } else {
                    Text(trailing)
                        .font(pf(12.5, .semibold))
                        .foregroundColor(GroupInviteVisual.accentDeep)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(GroupInviteRowButtonStyle())
    }

    private func loadInvite() async {
        loading = true
        let result = await API.shared.groupInvite(chatId: chat.id)
        guard !Task.isCancelled else { return }
        code = result.code
        url = result.url
        rows = result.rows
        loading = false
    }

    private func copyInviteLink() {
        guard !url.isEmpty else { return }
        UIPasteboard.general.string = url
        withAnimation(.easeOut(duration: 0.16)) {
            copied = true
        }
        app.show(Tr("邀请链接已复制"))
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.easeOut(duration: 0.16)) {
                copied = false
            }
        }
    }

    private var inviteForwardItem: ForwardItem {
        ForwardItem(kind: "card", content: inviteInfo.jsonString)
    }

    private func saveToAlbum() {
        guard !rows.isEmpty else { return }
        let view = QRCanvas(
            rows: rows,
            avatar: chat.avatar ?? "",
            group: true,
            chatId: chat.id,
            memberIds: chat.memberIds ?? []
        )
            .frame(width: 600, height: 600)
            .background(Color.white)
            .environmentObject(app)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        if let img = renderer.uiImage {
            UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
            saved = true
            app.show(Tr("二维码已存到相册"))
            return
        }
        app.show(Tr("保存失败，可以截图"))
    }
}

struct QRCanvas: View {
    let rows: [String]

    var avatar: String = ""

    var group = false

    var chatId = ""

    var memberIds: [String] = []

    var avatarRatio: CGFloat = 0.20

    var ink: Color = .black

    var body: some View {
        GeometryReader { geo in
            let n = max(1, rows.count)

            let pad = 4
            let cell = geo.size.width / CGFloat(n + pad * 2)
            ZStack(alignment: .topLeading) {
                Color.white
                ForEach(0..<n, id: \.self) { y in
                    let line = Array(rows[y])
                    ForEach(0..<line.count, id: \.self) { x in
                        if line[x] == "1" {
                            Rectangle()
                                .fill(ink)
                                .frame(width: cell, height: cell)
                                .offset(x: CGFloat(x + pad) * cell, y: CGFloat(y + pad) * cell)
                        }
                    }
                }
            }

            .overlay(alignment: .center) {
                if group || !avatar.isEmpty {
                    let side = geo.size.width * avatarRatio
                    let avatarShape = group
                        ? AnyShape(Circle())
                        : AnyShape(
                            RoundedRectangle(
                                cornerRadius: side * 0.16,
                                style: .continuous
                            )
                        )
                    Group {
                        if group,
                           avatar.isEmpty || avatar.contains("/uploads/group-") {
                            GroupAvatarMosaic(
                                chatId: chatId,
                                memberIds: memberIds,
                                size: side,
                                radius: side * 0.16,
                                sphereIntensity: 0
                            )
                        } else {
                            Avatar(
                                path: avatar,
                                size: side,
                                radius: side * 0.16,
                                circle: group,
                                group: group
                            )
                        }
                    }
                        .frame(width: side, height: side)
                        .clipShape(avatarShape)
                        .overlay {
                            avatarShape.stroke(
                                Color.white,
                                lineWidth: max(2, side * (group ? 0.08 : 0.09))
                            )
                        }
                        .shadow(color: Color.black.opacity(0.12), radius: 2, y: 1)
                        .background(avatarShape.fill(Color.white))
                }
            }
        }
    }
}
