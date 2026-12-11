import SwiftUI
import UIKit

struct ChatSyncAssistantView: View {
    @EnvironmentObject private var app: AppState
    @StateObject private var drop = NearbyDropCenter()

    @State private var role = 0
    @State private var scanning = false
    @State private var exporting = false
    @State private var importing = false
    @State private var transferProgress = 0.0
    @State private var transferStarted = false
    @State private var sentToReceiver = false
    @State private var acknowledged = false
    @State private var storage: API.StorageInfo?
    @State private var resultText = ""
    @State private var errorText = ""

    private var isSender: Bool { role == 0 }
    private var totalMessages: Int {
        (storage?.chats ?? []).reduce(0) { $0 + $1.messages }
    }
    private var transferTitle: String {
        if importing { return Tr("正在导入聊天记录") }
        if exporting { return Tr("正在整理聊天记录") }
        if transferStarted { return Tr("正在传输聊天记录") }
        return Tr("正在同步")
    }
    private var transferDetail: String {
        if importing {
            return Tr("新手机正在写入收到的内容，请保持两台手机靠近。")
        }
        if exporting {
            return Tr("正在生成完整备份，请暂时不要退出这个页面。")
        }
        if transferStarted {
            return Tr("请保持两台手机靠近，不要锁屏、切换页面或断开网络。")
        }
        return Tr("请保持两台手机靠近。")
    }
    private var transferProgressValue: Double? {
        guard transferStarted, !exporting else { return nil }
        return min(max(transferProgress, 0), 1)
    }
    private var resultTitle: String {
        if isSender && sentToReceiver && !acknowledged {
            return Tr("等待新手机确认")
        }
        return Tr("同步完成")
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                transferHero

                Picker(Tr("设备角色"), selection: $role) {
                    Text(Tr("旧手机")).tag(0)
                    Text(Tr("新手机")).tag(1)
                }
                .pickerStyle(.segmented)

                migrationSummary

                if isSender {
                    senderSection
                } else {
                    receiverSection
                }

                if importing || exporting || transferStarted {
                    statusCard(
                        title: transferTitle,
                        detail: transferDetail,
                        working: !acknowledged,
                        symbol: "arrow.triangle.2.circlepath",
                        tint: C.green,
                        progress: transferProgressValue
                    )
                }

                if !resultText.isEmpty {
                    statusCard(
                        title: resultTitle,
                        detail: resultText,
                        working: false,
                        symbol: sentToReceiver && !acknowledged
                            ? "iphone.and.arrow.forward"
                            : "checkmark.circle.fill",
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
        .hidesTabBar()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            primaryAction
        }
        .onAppear {
            drop.onChatBackupReceived = { url, _ in
                importReceived(url)
            }
            drop.onChatBackupProgress = { progress in
                transferProgress = progress
            }
            drop.onChatBackupSent = { _ in
                transferStarted = false
                sentToReceiver = true
                resultText = Tr("聊天记录已安全传到新手机，正在等待导入完成。")
            }
            drop.onChatBackupFailed = { message in
                transferStarted = false
                sentToReceiver = false
                errorText = message
            }
            drop.onChatBackupImportAcknowledged = {
                acknowledged = true
                resultText = Tr("新手机已导入完成，聊天记录同步完成。")
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
            UIApplication.shared.isIdleTimerDisabled = true
            Task { await loadStorage() }
        }
        .onDisappear {
            drop.onChatBackupReceived = nil
            drop.onChatBackupProgress = nil
            drop.onChatBackupSent = nil
            drop.onChatBackupFailed = nil
            drop.onChatBackupImportAcknowledged = nil
            UIApplication.shared.isIdleTimerDisabled = false
            drop.stop()
        }
        .onChange(of: role) { _ in
            resetTransfer()
        }
        .onChange(of: drop.phase) { phase in
            if isSender, phase == .connected, !sentToReceiver, !acknowledged {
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
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.7)
        }
    }

    private var migrationSummary: some View {
        HStack(spacing: 13) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(C.green)
                .frame(width: 42, height: 42)
                .background(
                    C.green.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(Tr("聊天记录"))
                    .font(pf(15, .semibold))
                if let storage {
                    Text("\(storage.chats.count) " + Tr("个会话")
                         + " · \(totalMessages) " + Tr("条消息"))
                        .font(pf(12.5))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                } else {
                    Text(Tr("正在统计可迁移内容…"))
                        .font(pf(12.5))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 8)
            Text(Tr("自动迁移"))
                .font(pf(11.5, .semibold))
                .foregroundStyle(.secondary)
        }
        .padding(15)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(C.hairline.opacity(0.58), lineWidth: 0.7)
        }
    }

    private func deviceBubble(symbol: String, title: String, active: Bool) -> some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(active ? C.green : C.subLabel)
                .frame(width: 82, height: 82)
                .background(
                    active ? C.green.opacity(0.10)
                        : Color(uiColor: .tertiarySystemFill),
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
                            tint: Color,
                            progress: Double? = nil) -> some View {
        VStack(alignment: .leading, spacing: progress == nil ? 0 : 10) {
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

            if let progress {
                ProgressView(value: progress)
                    .tint(C.green)
                Text("\(Int((progress * 100).rounded()))%")
                    .font(pf(11.5, .medium))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding(14)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder
    private var primaryAction: some View {
        if isSender && drop.invite == nil {
            actionButton(Tr("生成换机二维码"), symbol: "qrcode") {
                resetTransfer()
                drop.startHosting(name: UIDevice.current.name)
            }
        } else if !isSender && drop.invite == nil {
            actionButton(Tr("扫描旧手机二维码"), symbol: "qrcode.viewfinder") {
                scanning = true
            }
        } else if drop.invite != nil {
            actionButton(trConnectionAction, symbol: "arrow.clockwise") {
                resetTransfer()
            }
        }
    }

    private var trConnectionAction: String {
        if exporting || importing || transferStarted || drop.sending > 0
            || drop.receiving > 0 {
            return Tr("取消并断开")
        }
        return Tr("重新连接")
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
        .background(Color(uiColor: .secondarySystemGroupedBackground))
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
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func sendBackup() {
        guard !exporting else { return }
        exporting = true
        transferStarted = false
        sentToReceiver = false
        acknowledged = false
        transferProgress = 0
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
                transferStarted = true
                drop.send(files: [url])
            } catch {
                errorText = (error as? APIError)?.errorDescription
                    ?? Tr("聊天备份生成失败")
                transferStarted = false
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
            defer {
                importing = false
                try? FileManager.default.removeItem(at: url)
            }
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
                drop.acknowledgeChatBackupImport(resourceName: url.lastPathComponent)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } catch {
                errorText = (error as? APIError)?.errorDescription
                    ?? Tr("聊天记录导入失败")
            }
        }
    }

    private func loadStorage() async {
        guard storage == nil else { return }
        storage = try? await API.shared.storage()
    }

    private func resetTransfer() {
        drop.stop()
        exporting = false
        importing = false
        transferProgress = 0
        transferStarted = false
        sentToReceiver = false
        acknowledged = false
        resultText = ""
        errorText = ""
        UIApplication.shared.isIdleTimerDisabled = true
    }
}
