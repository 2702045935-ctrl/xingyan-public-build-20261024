import SwiftUI

final class LangStore: ObservableObject {
    static let shared = LangStore()
    static let key = "chris.lang"

    @Published var code: String {
        didSet { UserDefaults.standard.set(code, forKey: LangStore.key) }
    }
    @Published var copyVersion = 0

    private init() {
        if let saved = UserDefaults.standard.string(forKey: LangStore.key) {
            code = saved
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
}

enum Lang {
    static var code: String {
        get { LangStore.shared.code }
        set { LangStore.shared.code = newValue }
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

struct GroupQRView: View {
    let chat: Chat

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var code = ""
    @State private var url = ""
    @State private var rows: [String] = []
    @State private var loading = true
    @State private var saved = false

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("群二维码"), back: { dismiss() }) {
                Button {
                    saveToAlbum()
                } label: {
                    Text(saved ? "已存" : "保存")
                        .font(pf(16, .medium))
                        .foregroundColor(C.green)
                        .frame(height: L.navH)
                        .padding(.trailing, 16)
                }
                .buttonStyle(.plain)
                .disabled(rows.isEmpty)
            }

            ScrollView {
                VStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.white)
                        if loading {
                            ProgressView()
                        } else if rows.isEmpty {
                            Text(Tr("二维码生成失败，稍后再试"))
                                .font(pf(13.5))
                                .foregroundColor(C.subLabel)
                        } else {
                            QRCanvas(rows: rows, avatar: chat.avatar ?? "")
                                .frame(width: 228, height: 228)
                        }
                    }
                    .frame(width: 256, height: 256)
                    .shadow(color: Color.black.opacity(0.08), radius: 12, y: 4)

                    HStack(spacing: 10) {
                        Avatar(path: chat.avatar ?? "", size: 40, radius: 6)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(chat.name).font(pf(15.5, .medium)).foregroundColor(C.label)
                            Text(Lang.isEnglish ? "\(chat.memberCount ?? 0) members"
                                                : "\(chat.memberCount ?? 0) 位成员")
                                .font(pf(12.5)).foregroundColor(C.subLabel)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 60)
                    .background { CardGlassBox(radius: 7) }
                    .padding(.horizontal, 24)

                    Text(Tr("用手机扫码打开链接就能进群；没登录会先跳到登录页，登录完自动进群"))
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 36)
                    Spacer().frame(height: 30)
                }
                .padding(.top, 20)
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()

        .modifier(BrightenScreen())
        .task {
            let r = await API.shared.groupInvite(chatId: chat.id)
            code = r.code
            url = r.url
            rows = r.rows
            loading = false
        }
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
