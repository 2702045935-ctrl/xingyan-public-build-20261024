import SwiftUI

enum QRInk: String, CaseIterable {
    case green, blue, red, amber, purple, black

    var name: String {
        switch self {
        case .green:  return "绿"
        case .blue:   return "蓝"
        case .red:    return "红"
        case .amber:  return "黄"
        case .purple: return "紫"
        case .black:  return "黑"
        }
    }
    var color: Color {
        switch self {
        case .green:  return Color(hexString: "#12A05A")
        case .blue:   return Color(hexString: "#1B5FD0")
        case .red:    return Color(hexString: "#D6353B")
        case .amber:  return Color(hexString: "#B4770F")
        case .purple: return Color(hexString: "#6A3FD0")
        case .black:  return Color(hexString: "#111111")
        }
    }
}

private struct XingyanMark: View {
    let accent: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(accent)
            HStack(spacing: 4) {
                Capsule().fill(Color(hex: 0x07351C)).frame(width: 2.8, height: 7)
                Capsule().fill(Color(hex: 0x07351C)).frame(width: 2.8, height: 7)
            }
            .offset(y: 1)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke(Color.white.opacity(0.36), lineWidth: 0.6)
        }
    }
}

struct MyQRView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var growth = GrowthStore.shared

    @State private var rows: [String] = []
    @State private var code = ""
    @State private var name = ""
    @State private var username = ""
    @State private var avatar = ""
    @State private var loading = true
    @State private var saved = false
    @State private var showScan = false

    @State private var showStyle = false

    @State private var showFaceFile = false

    @State private var showPayCode = false
    @AppStorage("qrInkStyle") private var inkID = QRInk.green.rawValue

    private var ink: QRInk { QRInk(rawValue: inkID) ?? .green }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("我的二维码"), back: { dismiss() })

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    cleanIdentity
                    cleanQRCard

                    HStack(spacing: 6) {
                        Image(systemName: "lock.shield")
                        Text(Tr("二维码只展示星言身份，不公开手机号"))
                    }
                    .font(pf(11.5))
                    .foregroundStyle(C.subLabel)

                    saveButton
                    cleanActionList
                }
                .padding(.horizontal, 16)
                .padding(.top, 18)
                .padding(.bottom, max(30, L.safeBottom + 22))
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .modifier(BrightenScreen())
        .fullScreenCover(isPresented: $showScan) {
            ScannerView { text in handleScanned(text, app: app) }
        }
        .sheet(isPresented: $showStyle) {
            QRStyleSheet(current: ink) { pick in
                inkID = pick.rawValue
                DiagLog.shared.note("二维码样式：" + pick.name)
            }
        }
        .sheet(isPresented: $showFaceFile) {
            FaceToFaceFileSheet(
                rows: rows,
                avatar: avatar,
                name: name,
                ink: ink.color
            )
            .environmentObject(app)
        }
        .sheet(isPresented: $showPayCode) {
            NavigationStack { PayCodePage() }
                .environmentObject(app)
        }
        .task {
            let r = await API.shared.myQRCode()
            code = r.code
            rows = r.rows
            name = r.user?.name ?? (app.me?.name ?? "")
            username = r.user?.username ?? (app.me?.username ?? "")
            avatar = r.user?.avatarPath ?? (app.me?.avatarPath ?? "")
            loading = false
        }
    }

    private var cleanIdentity: some View {
        HStack(spacing: 14) {
            Avatar(
                path: avatar.isEmpty ? (app.me?.avatarPath ?? "") : avatar,
                size: 58,
                radius: 17,
                circle: false,
                level: growth.shownLevel
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(name.isEmpty ? (app.me?.name ?? "") : name)
                    .font(pf(20, .semibold))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
                Text(Tr("星言号") + "  " + (username.isEmpty ? "-" : username))
                    .font(pfStyled(
                        size: 12.5,
                        weight: .medium,
                        design: .monospaced
                    ))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
                    .copyOnLongPress(username) { app.show($0) }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var cleanQRCard: some View {
        VStack(spacing: 15) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white)

                if loading {
                    ProgressView()
                        .tint(Color(hex: 0x151517))
                } else if rows.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 22))
                        Text(Tr("二维码生成失败，稍后再试"))
                            .font(pf(13))
                    }
                    .foregroundStyle(Color(hex: 0x8A8A8E))
                } else {
                    QRCanvas(
                        rows: rows,
                        avatar: avatar,
                        ink: ink.color
                    )
                    .frame(width: 218, height: 218)
                }
            }
            .frame(width: 248, height: 248)
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.black.opacity(0.055), lineWidth: 0.7)
            }

            VStack(spacing: 4) {
                Text(Tr("扫一扫添加好友"))
                    .font(pf(16, .semibold))
                    .foregroundStyle(C.label)
                Text(Tr("打开星言 · 发现 · 扫一扫"))
                    .font(pf(12))
                    .foregroundStyle(C.subLabel)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.65)
        }
    }

    private var saveButton: some View {
        Button { saveToAlbum() } label: {
            HStack(spacing: 8) {
                Image(systemName: saved
                      ? "checkmark.circle.fill" : "square.and.arrow.down")
                    .font(.system(size: 16, weight: .semibold))
                Text(saved ? Tr("已保存到相册") : Tr("保存二维码到相册"))
                    .font(pf(15.5, .semibold))
            }
            .foregroundStyle(scheme == .dark ? Color.black : Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                scheme == .dark ? Color.white : Color(hex: 0x151517),
                in: RoundedRectangle(cornerRadius: 15, style: .continuous)
            )
        }
        .buttonStyle(.plain)
        .disabled(rows.isEmpty)
        .opacity(rows.isEmpty ? 0.42 : 1)
    }

    private var cleanActionList: some View {
        VStack(spacing: 0) {
            cleanActionRow(
                icon: "qrcode.viewfinder",
                title: Tr("扫一扫")
            ) { showScan = true }
            HairLine(inset: 52)
            cleanActionRow(
                icon: "arrow.left.arrow.right",
                title: Tr("收照片和文件"),
                detail: Tr("面对面免流量传输")
            ) { showFaceFile = true }
            HairLine(inset: 52)
            cleanActionRow(
                icon: "yensign.circle",
                title: Tr("二维码收款")
            ) { showPayCode = true }
            HairLine(inset: 52)
            cleanActionRow(
                icon: "circle.lefthalf.filled",
                title: Tr("二维码样式"),
                detail: ink.name + Tr("色")
            ) { showStyle = true }
        }
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.65)
        }
    }

    private func cleanActionRow(
        icon: String,
        title: String,
        detail: String = "",
        tap: @escaping () -> Void
    ) -> some View {
        Button(action: tap) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(C.label)
                    .frame(width: 28)
                Text(title)
                    .font(pf(15))
                    .foregroundStyle(C.label)
                Spacer(minLength: 8)
                if !detail.isEmpty {
                    Text(detail)
                        .font(pf(12))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.72))
            }
            .padding(.horizontal, 15)
            .frame(height: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func saveToAlbum() {
        guard !rows.isEmpty else { return }
        let exportInk = Color(hex: 0x151517)
        let exportSub = Color(hex: 0x77777C)
        let card = VStack(spacing: 24) {
            HStack(spacing: 13) {
                XingyanMark(accent: ink.color)
                    .frame(width: 42, height: 42)
                VStack(alignment: .leading, spacing: 4) {
                    Text(name)
                        .font(pfStyled(size: 26, weight: .semibold))
                        .foregroundColor(exportInk)
                        .lineLimit(1)
                    Text(Tr("星言号") + "  " + username)
                        .font(pfStyled(
                            size: 14,
                            weight: .medium,
                            design: .monospaced
                        ))
                        .foregroundColor(exportSub)
                        .lineLimit(1)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            QRCanvas(rows: rows, avatar: avatar, ink: ink.color)
                .frame(width: 490, height: 490)
                .padding(24)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color.white)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.black.opacity(0.055), lineWidth: 0.8)
                }

            Text(Tr("扫码添加好友"))
                .font(pfStyled(size: 15, weight: .medium))
                .foregroundColor(exportSub)
        }
        .padding(40)
        .frame(width: 620)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.black.opacity(0.065), lineWidth: 0.8)
        }
        let renderer = ImageRenderer(content: card)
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
