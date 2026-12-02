import SwiftUI
import UIKit

struct ChatSyncAssistantView: View {
    @EnvironmentObject private var app: AppState
    @StateObject private var drop = NearbyDropCenter()

    @State private var role = 0
    @State private var scanning = false
    @State private var exporting = false
    @State private var importing = false
    @State private var resultText = ""
    @State private var errorText = ""

    private var isSender: Bool { role == 0 }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                transferHero

                Picker(Tr("设备角色"), selection: $role) {
                    Text(Tr("旧手机")).tag(0)
                    Text(Tr("新手机")).tag(1)
                }
                .pickerStyle(.segmented)

                if isSender {
                    senderSection
                } else {
                    receiverSection
                }

                if importing || exporting {
                    statusCard(
                        title: importing ? Tr("正在导入聊天记录") : Tr("正在准备聊天备份"),
                        detail: Tr("请保持两台手机靠近，不要锁屏或退出。"),
                        working: true,
                        symbol: "arrow.triangle.2.circlepath",
                        tint: C.green
                    )
                }

                if !resultText.isEmpty {
                    statusCard(
                        title: Tr("同步完成"),
                        detail: resultText,
                        working: false,
                        symbol: "checkmark.circle.fill",
                        tint: .green
                    )
                }

                if !errorText.isEmpty {
                    statusCard(
                        title: Tr("同步未完成"),
                        detail: errorText,
                        working: false,
                        symbol: "exclamationmark.triangle.fill",
                        tint: .red
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 108)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(Tr("同步助手"))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            primaryAction
        }
        .onAppear {
            drop.onChatBackupReceived = { url, _ in
                importReceived(url)
            }
        }
        .onDisappear {
            drop.onChatBackupReceived = nil
            drop.stop()
        }
        .onChange(of: drop.phase) { phase in
            if isSender, phase == .connected {
                sendBackup()
            }
        }
        .sheet(isPresented: $scanning) {
            ScannerView { text in
                scanning = false
                guard let invite = NearbyDropInvite.parse(text) else {
                    errorText = Tr("这不是有效的同步助手二维码")
                    return
                }
                resultText = ""
                errorText = ""
                drop.join(invite)
            }
        }
    }

    private var transferHero: some View {
        VStack(spacing: 16) {
            HStack(spacing: 18) {
                deviceBubble(
                    symbol: "iphone.gen3",
                    title: Tr("旧手机"),
                    active: isSender
                )
                VStack(spacing: 5) {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 20, weight: .semibold))
                    Text(drop.isConnected ? Tr("已连接") : Tr("等待连接"))
                        .font(pf(10.5, .medium))
                }
                .foregroundStyle(drop.isConnected ? C.green : Color.secondary)
                deviceBubble(
                    symbol: "iphone.gen3",
                    title: Tr("新手机"),
                    active: !isSender
                )
            }

            Text(Tr("面对面迁移聊天记录"))
                .font(pf(24, .bold))
            Text(Tr("两台手机打开 Wi‑Fi 或蓝牙，通过二维码建立加密连接。"))
                .font(pf(13.5))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.7)
        }
    }

    private func deviceBubble(symbol: String, title: String, active: Bool) -> some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(active ? C.green : C.subLabel)
                .frame(width: 82, height: 82)
                .background(
                    active ? C.green.opacity(0.10) : C.controlSurface,
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                )
            Text(title)
                .font(pf(12.5, .semibold))
                .foregroundStyle(active ? C.label : .secondary)
        }
    }

    private func statusCard(title: String,
                            detail: String,
                            working: Bool,
                            symbol: String,
                            tint: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Group {
                if working {
                    ProgressView().controlSize(.small)
                } else {
                    Image(systemName: symbol)
                }
            }
            .foregroundStyle(tint)
            .frame(width: 24, height: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(pf(15, .semibold))
                Text(detail)
                    .font(pf(12.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private var primaryAction: some View {
        if isSender && drop.invite == nil {
            actionButton(Tr("生成换机二维码"), symbol: "qrcode") {
                resultText = ""
                errorText = ""
                drop.startHosting(name: UIDevice.current.name)
            }
        } else if !isSender && drop.invite == nil {
            actionButton(Tr("扫描旧手机二维码"), symbol: "qrcode.viewfinder") {
                scanning = true
            }
        } else if drop.invite != nil {
            actionButton(Tr("重新连接"), symbol: "arrow.clockwise") {
                drop.stop()
                resultText = ""
                errorText = ""
            }
        }
    }

    private func actionButton(_ title: String,
                              symbol: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(pf(16, .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(C.green, in: RoundedRectangle(cornerRadius: 14,
                                                           style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(.bar)
    }

    private var senderSection: some View {
        Group {
            if let invite = drop.invite {
                VStack(spacing: 14) {
                    Text(Tr("用新手机扫描这张二维码"))
                        .font(pf(15, .semibold))

                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(.white)
                        if let image = qrImage(invite.link, size: 512) {
                            Image(uiImage: image)
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .padding(18)
                        } else {
                            ProgressView()
                        }
                    }
                    .frame(width: 236, height: 236)
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.black.opacity(0.06), lineWidth: 0.8)
                    }

                    HStack(spacing: 7) {
                        Image(systemName: drop.isConnected
                              ? "checkmark.circle.fill"
                              : "dot.radiowaves.left.and.right")
                        Text(drop.status)
                    }
                    .font(pf(12.5))
                    .foregroundStyle(drop.isConnected ? C.green : .secondary)
                    .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            } else {
                Text(Tr("点下方按钮生成二维码，再用新手机扫描。"))
                    .font(pf(13.5))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
            }
        }
        .padding(16)
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var receiverSection: some View {
        Group {
            if drop.invite == nil {
                Text(Tr("点下方按钮扫描旧手机上的换机二维码。"))
                    .font(pf(13.5))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
            } else {
                HStack(spacing: 12) {
                    ProgressView()
                    VStack(alignment: .leading, spacing: 3) {
                        Text(drop.status)
                            .foregroundStyle(.primary)
                        Text(Tr("连接成功后会自动接收并导入，不需要手动选文件。"))
                            .font(pf(12))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func sendBackup() {
        guard !exporting else { return }
        exporting = true
        errorText = ""
        resultText = ""
        Task {
            do {
                let dump = try await API.shared.exportChats(format: "json")
                let object = dump.payload ?? [:]
                let data = try JSONSerialization.data(
                    withJSONObject: object,
                    options: [.sortedKeys]
                )
                let url = FileManager.default.temporaryDirectory
                    .appendingPathComponent(
                        "chat-sync-\(Int(Date().timeIntervalSince1970))-\(UUID().uuidString.prefix(6)).json"
                    )
                try data.write(to: url, options: .atomic)
                drop.send(files: [url])
                resultText = Tr("已准备 ") + "\(dump.chats)" + Tr(" 个会话，等待设备间传完")
            } catch {
                errorText = (error as? APIError)?.errorDescription
                    ?? Tr("聊天备份生成失败")
            }
            exporting = false
        }
    }

    private func importReceived(_ url: URL) {
        guard !importing else { return }
        importing = true
        errorText = ""
        resultText = ""
        Task {
            do {
                let data = try Data(contentsOf: url)
                guard let object = try JSONSerialization.jsonObject(with: data)
                        as? [String: Any] else {
                    throw APIError.message(Tr("收到的备份文件格式不正确"))
                }
                let result = try await API.shared.importChats(payload: object)
                await app.loadChats()
                resultText = Tr("同步完成：新增 ") + "\(result.imported)"
                    + Tr(" 条，跳过 ") + "\(result.skipped)" + Tr(" 条")
            } catch {
                errorText = (error as? APIError)?.errorDescription
                    ?? Tr("聊天记录导入失败")
            }
            importing = false
        }
    }
}
