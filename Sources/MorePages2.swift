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
    @State private var showShare = false

    private let whatsappGreen = Color(hex: 0x25D366)
    private let whatsappDeep = Color(hex: 0x128C7E)

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("邀请加入"), back: { dismiss() }) {
                Button {
                    saveToAlbum()
                } label: {
                    Text(saved ? "已存" : "保存")
                        .font(pf(15.5, .semibold))
                        .foregroundColor(whatsappDeep)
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
                    inviteLinkCard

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
        .task {
            let r = await API.shared.groupInvite(chatId: chat.id)
            code = r.code
            url = r.url
            rows = r.rows
            loading = false
        }
    }

    private var inviteHeader: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(C.cardBg)
                Avatar(
                    path: chat.avatar ?? "",
                    size: 58,
                    radius: 15,
                    group: chat.type == "group"
                )
            }
            .frame(width: 62, height: 62)
            .overlay {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .stroke(C.hairline, lineWidth: 0.6)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(chat.name)
                    .font(pf(18, .semibold))
                    .foregroundColor(C.label)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text(Lang.isEnglish
                         ? "\(chat.memberCount ?? 0) members"
                         : "\(chat.memberCount ?? 0) 位成员")
                        .font(pf(12.5))
                }
                .foregroundColor(C.subLabel)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 4) {
                Text(Tr("群聊邀请"))
                    .font(pf(11.5, .semibold))
                    .foregroundColor(whatsappDeep)
                Text(code.isEmpty ? "—" : code)
                    .font(pfStyled(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundColor(C.subLabel)
                    .lineLimit(1)
            }
        }
        .padding(15)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(C.cardBg)
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(C.hairline, lineWidth: 0.6)
                }
        }
    }

    private var qrInviteCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 7) {
                Image(systemName: "qrcode")
                    .font(.system(size: 13, weight: .semibold))
                Text(Tr("扫码加入群聊"))
                    .font(pf(12.5, .semibold))
                Spacer(minLength: 0)
            }
            .foregroundColor(whatsappDeep)
            .padding(.horizontal, 18)

            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white)
                if loading {
                    ProgressView()
                        .tint(whatsappDeep)
                } else if rows.isEmpty {
                    Text(Tr("二维码生成失败，稍后再试"))
                        .font(pf(13.5))
                        .foregroundColor(Color.gray)
                } else {
                    QRCanvas(rows: rows, avatar: chat.avatar ?? "")
                        .frame(width: 224, height: 224)
                }
            }
            .frame(width: 252, height: 252)
            .shadow(color: Color.black.opacity(0.08), radius: 14, y: 6)

            Text(Tr("让朋友用星言扫一扫"))
                .font(pf(11.5))
                .foregroundColor(C.subLabel)
        }
        .padding(.vertical, 17)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            C.cardBg,
                            whatsappGreen.opacity(0.055)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(whatsappGreen.opacity(0.16), lineWidth: 0.8)
                }
        }
    }

    private var inviteActions: some View {
        HStack(spacing: 10) {
            Button {
                copyInviteLink()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "link")
                        .font(.system(size: 14, weight: .semibold))
                    Text(Tr("复制链接"))
                        .font(pf(14.5, .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(whatsappGreen, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(url.isEmpty)

            Button {
                showShare = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14.5, weight: .semibold))
                    Text(Tr("分享"))
                        .font(pf(14.5, .semibold))
                }
                .foregroundColor(whatsappDeep)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(C.cardBg, in: Capsule())
                .overlay {
                    Capsule().stroke(whatsappGreen.opacity(0.28), lineWidth: 0.8)
                }
            }
            .buttonStyle(.plain)
            .disabled(url.isEmpty)
        }
    }

    private var inviteLinkCard: some View {
        HStack(spacing: 11) {
            ZStack {
                Circle()
                    .fill(whatsappGreen.opacity(0.11))
                Image(systemName: "link")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(whatsappDeep)
            }
            .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(Tr("邀请链接"))
                    .font(pf(11.5, .semibold))
                    .foregroundColor(C.subLabel)
                Text(url.isEmpty ? Tr("正在生成…") : url)
                    .font(pfStyled(size: 11.5, weight: .medium, design: .monospaced))
                    .foregroundColor(C.label)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 0)

            Button {
                copyInviteLink()
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(whatsappDeep)
                    .frame(width: 36, height: 36)
                    .background(whatsappGreen.opacity(0.10), in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(url.isEmpty)
            .accessibilityLabel(Tr("复制邀请链接"))
        }
        .padding(.horizontal, 13)
        .frame(minHeight: 62)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(C.cardBg)
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(C.hairline, lineWidth: 0.6)
                }
        }
    }

    private func copyInviteLink() {
        guard !url.isEmpty else { return }
        UIPasteboard.general.string = url
        app.show(Tr("邀请链接已复制"))
    }

    private func saveToAlbum() {
        guard !rows.isEmpty else { return }
        let view = QRCanvas(rows: rows, avatar: chat.avatar ?? "").frame(width: 600, height: 600)
            .background(Color.white)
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
                if !avatar.isEmpty {
                    let side = geo.size.width * avatarRatio
                    RemoteImage(path: avatar, icon: "person.fill")
                        .frame(width: side, height: side)
                        .clipShape(RoundedRectangle(cornerRadius: side * 0.16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: side * 0.16, style: .continuous)
                            .stroke(Color.white, lineWidth: max(2, side * 0.09)))
                        .shadow(color: Color.black.opacity(0.12), radius: 2, y: 1)
                        .background(Color.white)
                }
            }
        }
    }
}
