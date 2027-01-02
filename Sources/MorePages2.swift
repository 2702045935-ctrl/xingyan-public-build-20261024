import SwiftUI

final class LangStore: ObservableObject {
    static let shared = LangStore()
    static let key = "chris.lang"
    static let supportedCodes = ["zh", "en", "ru", "ja"]

    @Published private(set) var code: String
    @Published var copyVersion = 0

    var locale: Locale {
        switch code {
        case "en": return Locale(identifier: "en_US")
        case "ru": return Locale(identifier: "ru_RU")
        case "ja": return Locale(identifier: "ja_JP")
        default: return Locale(identifier: "zh_Hans_CN")
        }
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
            } else if sys.hasPrefix("ja") {
                code = "ja"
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
    static var isEnglish: Bool { LangStore.shared.code == "en" }
    static var isRussian: Bool { LangStore.shared.code == "ru" }
    static var isJapanese: Bool { LangStore.shared.code == "ja" }
    static var isNonChinese: Bool { LangStore.shared.code != "zh" }
    static func t(_ zh: String, _ en: String) -> String {
        isEnglish ? en : Tr(zh)
    }

    static var name: String {
        switch code {
        case "en": return "English"
        case "ru": return "Русский"
        case "ja": return "日本語"
        default: return "简体中文"
        }
    }
}

/// Translates strings produced from local state without applying the Chinese
/// copy-voice rewrite. Used for alerts, error fallbacks and legacy status text.
func UiLanguageText(_ source: String) -> String {
    Lang.isNonChinese ? Tr(source) : source
}

enum AppTypography {
    static var usesWesternSystemFace: Bool {
        Lang.code == "en" || Lang.code == "ru" || Lang.code == "ja"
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
    @State private var showShare = false
    @State private var showInviteCard = false

    private let whatsappGreen = Color(hex: 0x25D366)
    private let whatsappDeep = Color(hex: 0x128C7E)
    private var usesGeneratedGroupAvatar: Bool {
        let path = (chat.avatar ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return path.isEmpty || path.contains("/uploads/group-")
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("邀请加入"), back: { dismiss() }) {
                Button {
                    saveToAlbum()
                } label: {
                    Text(saved ? Tr("已存") : Tr("保存"))
                        .font(pf(15.5, .semibold))
                        .foregroundColor(GroupInviteVisual.accentDeep)
                        .frame(height: L.navH)
                        .padding(.trailing, 16)
                }
                .buttonStyle(.plain)
                .disabled(rows.isEmpty)
            }

            ScrollView {
                VStack(spacing: 16) {
                    inviteHeader
                    qrInviteCard
                    inviteActions

                    Text(Tr("二维码和邀请链接都会加入这个群"))
                        .font(pf(12))
                        .foregroundColor(C.subLabel)
                        .multilineTextAlignment(.center)
                        .padding(.top, 1)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, max(28, L.safeBottom))
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()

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
            let r = await API.shared.groupInvite(chatId: chat.id)
            code = r.code
            url = r.url
            rows = r.rows
            loading = false
        }
    }

    private var inviteHeader: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                if usesGeneratedGroupAvatar {
                    GroupAvatarMosaic(
                        chatId: chat.id,
                        memberIds: chat.memberIds ?? [],
                        size: 62,
                        radius: 31,
                        sphereIntensity: 0
                    )
                } else {
                    Avatar(
                        path: chat.avatar ?? "",
                        size: 62,
                        radius: 31,
                        circle: chat.type == "group",
                        group: chat.type == "group"
                    )
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(chat.name)
                        .font(pf(19, .semibold))
                        .foregroundColor(C.label)
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 10, weight: .semibold))
                        Text(Lang.isJapanese
                             ? "メンバー \(chat.memberCount ?? 0) 人"
                             : (Lang.isEnglish
                                ? "\(chat.memberCount ?? 0) members"
                                : "\(chat.memberCount ?? 0) 位成员"))
                            .font(pf(12.5))
                    }
                    .foregroundColor(C.subLabel)
                }
                Spacer(minLength: 8)
            }

            HStack(spacing: 8) {
                Text(Tr("邀请码"))
                    .font(pf(12, .medium))
                    .foregroundColor(C.subLabel)
                Text(code.isEmpty ? "—" : code)
                    .font(pfStyled(size: 12.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(C.label)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Text(Tr("群聊邀请"))
                    .font(pf(11.5, .semibold))
                    .foregroundColor(GroupInviteVisual.accentDeep)
            }
            .padding(.horizontal, 11)
            .frame(height: 34)
            .background(
                GroupInviteVisual.accentSoft,
                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
            )
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(C.cardBg)
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(C.hairline, lineWidth: 0.6)
                }
        }
    }

    private var qrInviteCard: some View {
        VStack(spacing: 15) {
            Text(Tr("扫码加入群聊"))
                .font(pf(17, .semibold))
                .foregroundColor(C.label)

            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white)
                if loading {
                    ProgressView()
                        .tint(GroupInviteVisual.accentDeep)
                } else if rows.isEmpty {
                    Text(Tr("二维码生成失败，稍后再试"))
                        .font(pf(13.5))
                        .foregroundColor(Color.gray)
                } else {
                    QRCanvas(
                        rows: rows,
                        avatar: chat.avatar ?? "",
                        group: true,
                        chatId: chat.id,
                        memberIds: chat.memberIds ?? []
                    )
                        .frame(width: 224, height: 224)
                }
            }
            .frame(width: 252, height: 252)
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.black.opacity(0.06), lineWidth: 0.6)
            }

            Text(Tr("让朋友用星言扫一扫"))
                .font(pf(11.5))
                .foregroundColor(C.subLabel)
        }
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(C.cardBg)
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(C.hairline, lineWidth: 0.6)
                }
        }
    }

    private var inviteActions: some View {
        VStack(spacing: 0) {
            inviteActionRow(
                symbol: "link",
                title: Tr("复制邀请链接"),
                detail: url.isEmpty ? Tr("正在生成…") : Tr("发给朋友或群聊")
            ) {
                copyInviteLink()
            }
            .disabled(url.isEmpty)

            HairLine(inset: 56)

            inviteActionRow(
                symbol: "square.and.arrow.up",
                title: Tr("分享邀请"),
                detail: Tr("使用系统分享")
            ) {
                showShare = true
            }
            .disabled(url.isEmpty)

            HairLine(inset: 56)

            inviteActionRow(
                symbol: "paperplane.fill",
                title: Tr("发送群邀请卡"),
                detail: Tr("发给朋友或群聊")
            ) {
                showInviteCard = true
            }
            .disabled(rows.isEmpty || code.isEmpty)
        }
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(C.cardBg)
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(C.hairline, lineWidth: 0.6)
                }
        }
    }

    private func inviteActionRow(
        symbol: String,
        title: String,
        detail: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(GroupInviteVisual.accent)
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
                        .font(pf(11.5))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(C.subLabel.opacity(0.56))
            }
            .padding(.horizontal, 14)
            .frame(height: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func copyInviteLink() {
        guard !url.isEmpty else { return }
        UIPasteboard.general.string = url
        app.show(Tr("邀请链接已复制"))
    }

    private var inviteForwardItem: ForwardItem {
        let info = GroupInviteCardInfo(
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
        return ForwardItem(kind: "card", content: info.jsonString)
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
