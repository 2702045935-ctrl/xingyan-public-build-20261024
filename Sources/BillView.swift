import SwiftUI
import UIKit

enum TransferLifecycle: Equatable {
    case pending
    case claiming
    case received
    case expired
    case refunding
    case refunded
    case failed
}

enum TransferLocalPhase: Equatable {
    case idle
    case claiming
    case refunding
}

struct TransferInfo: Equatable {
    var id = ""
    var amount: Double = 0
    var note = ""
    var status = "pending"
    var method = "balance"
    var fromId = ""
    var toId = ""
    var createdAt = ""
    var expiresAt: Double = 0
    var receivedAt = ""
    var refundedAt = ""
    var refundedBy = ""
    var updatedAt = ""

    init?(json: String) {
        guard let data = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        self.init(object: object)
    }

    init?(object o: [String: Any]) {
        id = (o["id"] as? String) ?? ""
        amount = (o["amount"] as? NSNumber)?.doubleValue ?? 0
        note = (o["note"] as? String) ?? ""
        status = (o["status"] as? String) ?? "pending"
        method = (o["method"] as? String) ?? "balance"
        fromId = (o["fromId"] as? String) ?? ""
        toId = (o["toId"] as? String) ?? ""
        createdAt = (o["createdAt"] as? String) ?? ""
        expiresAt = (o["expiresAt"] as? NSNumber)?.doubleValue ?? 0
        receivedAt = (o["receivedAt"] as? String) ?? ""
        refundedAt = (o["refundedAt"] as? String) ?? ""
        refundedBy = (o["refundedBy"] as? String) ?? ""
        updatedAt = (o["updatedAt"] as? String) ?? ""
    }

    var methodName: String { method == "card" ? "建设银行储蓄卡(2125)" : "零钱" }

    var refundClosed: Bool {
        guard !receivedAt.isEmpty, let d = TimeFmt.date(receivedAt) else { return false }
        return Date().timeIntervalSince(d) > 5 * 60 * 60
    }

    func lifecycle(now: Date = Date(),
                   localPhase: TransferLocalPhase = .idle) -> TransferLifecycle {
        switch localPhase {
        case .claiming: return .claiming
        case .refunding: return .refunding
        case .idle: break
        }
        switch status {
        case "pending":
            if expiresAt > 0, now.timeIntervalSince1970 * 1000 >= expiresAt {
                return .expired
            }
            return .pending
        case "received":
            return .received
        case "refunded", "expired":
            return .refunded
        default:
            return .failed
        }
    }

    func statusText(mine: Bool,
                    life: TransferLifecycle? = nil) -> String {
        switch life ?? lifecycle() {
        case .pending:
            return mine ? "等待对方确认收钱" : "等待你确认收钱"
        case .claiming:
            return mine ? "等待对方确认收钱" : "正在确认收款…"
        case .received:
            return "已收款"
        case .expired:
            return mine ? "已过期，款项已退回" : "已过期并退回"
        case .refunding:
            return "正在退还…"
        case .refunded:
            if !refundedBy.isEmpty, refundedBy == toId {
                return mine ? "已退还" : "对方已退还"
            }
            return "已退回"
        case .failed:
            return "转账状态异常"
        }
    }

    var leftText: String {
        let ms = expiresAt - Date().timeIntervalSince1970 * 1000
        if !(ms > 0) { return "已到期" }
        let h = Int(ms / 3_600_000)
        let m = Int((ms.truncatingRemainder(dividingBy: 3_600_000)) / 60_000)
        if h >= 24 { return "1天内" }
        if h >= 1 { return "\(h)小时" + (m > 0 ? "\(m)分" : "") }
        return "\(m)分钟"
    }

    var billNo: String {
        let d = TimeFmt.date(createdAt)
        var stamp = "00000000000000"
        if let d = d {
            let c = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: d)
            func p(_ v: Int?) -> String { String(format: "%02d", v ?? 0) }
            stamp = "\(c.year ?? 0)" + p(c.month) + p(c.day) + p(c.hour) + p(c.minute) + p(c.second)
        }
        return "1000050001" + stamp + id.replacingOccurrences(of: "tr_", with: "").uppercased()
    }
}

struct BillDetailView: View {
    let chat: Chat
    let info: TransferInfo

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var live: TransferInfo?
    @State private var showMore = false
    @State private var showReceipt = false
    @State private var askRefund = false
    @State private var showKefu = false

    @State private var busy = false
    @State private var localPhase: TransferLocalPhase = .idle

    private var mine: Bool { info.fromId == (app.me?.id ?? "") }
    private var who: String { mine ? chat.name : (chat.lastMessage?.senderName ?? chat.name) }
    private var t: TransferInfo { live ?? info }
    private var lifecycle: TransferLifecycle { t.lifecycle(localPhase: localPhase) }

    private var peerAvatar: String { chat.avatar ?? "" }

    private var faint: Color { Color.dyn(0x737373, 0x9A9A9A) }

    private var titleText: String {
        switch lifecycle {
        case .pending, .claiming:
            return mine ? "待\(who)收款" : "\(who)向你转账"
        case .received:
            return mine ? "对方已收款" : "已收款"
        case .expired, .refunded:
            return mine ? "已退回你的余额" : "已退回对方"
        case .refunding:
            return "正在退还"
        case .failed:
            return "转账状态异常"
        }
    }

    private var hintText: String {
        switch lifecycle {
        case .pending:
            let left = t.leftText.hasSuffix("内") ? String(t.leftText.dropLast()) : t.leftText
            return mine ? "\(left)内对方未收款，将退还给你。" : "\(left)内未收款，将退还对方。"
        case .claiming:
            return "正在向银行级交易账本确认，请勿重复操作。"
        case .received:
            return "钱已存入" + (mine ? "对方" : "你的") + "零钱余额。"
        case .expired:
            return "超过 24 小时未收款，钱已原路退回。"
        case .refunding:
            return "退款请求已提交，正在等待账本确认。"
        case .refunded:
            return "这笔转账已经原路退回。"
        case .failed:
            return "请刷新后重试，或联系客服核对交易记录。"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("转账详情"), back: { dismiss() }) {
                Button {
                    showMore = true
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 19, weight: .medium))
                        .foregroundColor(C.label)
                        .frame(width: 52, height: L.navH)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    transferHeaderCard
                    transferAmountCard
                    transferDetailsCard

                    Button {
                        showReceipt = true
                    } label: {
                        Text(Tr("查看电子凭证"))
                    }
                    .buttonStyle(PaySecondaryButtonStyle(tint: PayVisual.tint))
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }
            .background(PayVisual.canvas)

            actionBar
        }
        .background(PayVisual.canvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()

        .task { await refreshTransfer() }

        .sheet(isPresented: $showReceipt) {
            BillReceiptView(chat: chat, info: t)
        }

        .sheet(isPresented: $showKefu) {
            KefuPage().environmentObject(app)
        }

        .confirmationDialog(Lang.isJapanese
                            ? "\(who) に ¥\(money(t.amount)) を返金しますか？"
                            : "退还 ¥" + money(t.amount) + " 给" + who + "？",
                            isPresented: $askRefund, titleVisibility: .visible) {
            Button(Tr("退还"), role: .destructive) { doRefund() }
            Button(Tr("取消"), role: .cancel) { }
        } message: {
            Text(Tr("退还后这笔钱会原路退回到对方零钱，你和对方的转账卡片都会变成「已退还」。"))
        }
        .confirmationDialog(Tr("账单详情"), isPresented: $showMore, titleVisibility: .visible) {
            Button(Tr("刷新状态")) {
                Task {
                    if let list = try? await API.shared.messages(chatId: chat.id, limit: 30),
                       let msg = list.messages.last(where: { $0.kindName == "transfer" }),
                       let updated = TransferInfo(json: msg.body) {
                        live = updated
                    }
                    app.show(Tr("已经是最新状态"))
                }
            }
            Button(Tr("对订单有疑惑")) {
                showKefu = true
            }
            Button(Tr("定位到聊天位置")) { dismiss() }
            Button(Tr("取消"), role: .cancel) { }
        }
    }

    private var transferHeaderCard: some View {
        HStack(spacing: 12) {
            Avatar(path: peerAvatar, size: 50, radius: 25)
            VStack(alignment: .leading, spacing: 3) {
                Text(mine ? Tr("转账给") + " " + who : who + " " + Tr("转账给你"))
                    .font(pf(17, .semibold))
                    .foregroundColor(C.label)
                Text(TimeFmt.bill(t.createdAt))
                    .font(pf(12.5))
                    .foregroundColor(PayVisual.secondaryInk)
            }
            Spacer(minLength: 8)
            PayStatusPill(text: t.statusText(mine: mine), tone: statusTone)
        }
        .padding(18)
        .background(PayVisual.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var transferAmountCard: some View {
        PayGroupCard {
            VStack(spacing: 10) {
                Text(t.statusText(mine: mine))
                    .font(pf(13, .semibold))
                    .foregroundColor(PayVisual.secondaryInk)
                MoneyLabel(text: "¥" + money(t.amount), size: 46, curSize: 30,
                           topAlign: true, color: C.label, weight: .semibold,
                           exact: true)
                    .monospacedDigit()
                Text(hintText)
                    .font(pf(13))
                    .foregroundColor(PayVisual.secondaryInk)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
        }
    }

    private var transferDetailsCard: some View {
        PayGroupCard {
            VStack(spacing: 0) {
                PayDetailRow(title: Tr("转账时间"), value: TimeFmt.bill(t.createdAt))
                if !t.note.isEmpty {
                    HairLine(inset: 18)
                    PayDetailRow(title: Tr("转账说明"), value: t.note)
                }
                HairLine(inset: 18)
                PayDetailRow(title: Tr("支付方式"), value: t.methodName)
                HairLine(inset: 18)
                PayDetailRow(title: Tr("转账单号"), value: t.billNo, copyValue: t.billNo)
                if t.status == "received" {
                    HairLine(inset: 18)
                    PayDetailRow(title: Tr("收款时间"), value: TimeFmt.bill(t.receivedAt))
                }
                if t.status == "refunded" {
                    HairLine(inset: 18)
                    PayDetailRow(title: Tr("退回时间"), value: TimeFmt.bill(t.refundedAt))
                }
            }
        }
    }

    private func detailRow(_ k: String, _ v: String) -> some View {
        HStack(spacing: 12) {
            Text(k)
                .font(pfExact(14.5))
                .foregroundColor(faint)
            Spacer(minLength: 0)
            Text(v)
                .font(pfExact(14.5))
                .foregroundColor(C.label)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 32)
        .frame(height: 49)
    }

    private var statusTone: PayStatusPill.Tone {
        switch lifecycle {
        case .received: return .success
        case .expired, .refunded: return .neutral
        case .failed: return .warning
        case .pending, .claiming, .refunding: return .processing
        }
    }

    @ViewBuilder
    private var actionBar: some View {
        if lifecycle == .pending, !mine {
            Button { billAction() } label: {
                Text(Tr("确认收款"))
            }
            .buttonStyle(PayPrimaryButtonStyle(tint: PayVisual.tint))
            .disabled(busy)
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, max(16, L.safeBottom))
        } else if lifecycle == .claiming || lifecycle == .refunding {
            HStack(spacing: 9) {
                ProgressView()
                Text(lifecycle == .claiming ? Tr("正在确认收款…") : Tr("正在退还…"))
                    .font(pf(14, .medium))
                    .foregroundColor(PayVisual.secondaryInk)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(PayVisual.card)
        } else if lifecycle == .pending, mine {
            Button { billAction() } label: {
                Text(Tr("提醒对方收款"))
            }
            .buttonStyle(PaySecondaryButtonStyle(tint: PayVisual.tint))
            .disabled(busy)
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, max(16, L.safeBottom))
        } else if lifecycle == .received, !mine, !t.refundClosed {
            Button { askRefund = true } label: {
                Text(Tr("退还这笔转账"))
            }
            .buttonStyle(PaySecondaryButtonStyle(tint: PayVisual.danger))
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, max(16, L.safeBottom))
        } else if lifecycle == .received, !mine, t.refundClosed {
            Text(Tr("收款超过 5 小时，不能再退回了"))
                .font(pf(13))
                .foregroundColor(PayVisual.secondaryInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(PayVisual.card)
        }
    }

    private func doRefund() {
        guard localPhase == .idle, !busy else { return }
        busy = true
        localPhase = .refunding
        Task {
            let result = await API.shared.refundTransfer(t.id)
            if let updated = result.transfer { live = updated }
            if let error = result.error { app.show(error) }
            if let list = try? await API.shared.messages(chatId: chat.id, limit: 30),
               let msg = list.messages.last(where: { $0.kindName == "transfer" }),
               let updated = TransferInfo(json: msg.body) {
                live = updated
            }
            app.me = try? await API.shared.me()
            if result.error == nil { app.show(Tr("已退还")) }
            localPhase = .idle
            busy = false
        }
    }

    private func billAction() {
        if mine {

            guard !busy else { return }
            busy = true
            Task {
                let err = await API.shared.remindTransfer(t.id)
                busy = false
                app.show(err ?? Tr("已提醒对方收款"))
            }
            return
        }
        guard !busy else { return }
        busy = true
        localPhase = .claiming
        Task {
            let result = await API.shared.claimTransfer(t.id)
            if let updated = result.transfer { live = updated }
            await refreshTransfer()
            app.me = try? await API.shared.me()
            localPhase = .idle
            busy = false
            app.show(result.error ?? Tr("已收款"))
        }
    }

    private func refreshTransfer() async {
        guard let list = try? await API.shared.messages(chatId: chat.id, limit: 50) else { return }
        let hit = list.messages
            .filter { $0.kindName == "transfer" }
            .compactMap { TransferInfo(json: $0.body) }
            .first { $0.id == info.id }
        if let hit { live = hit }
    }
}

struct TransferDetailIcon: View {
    var size: CGFloat = 50

    var body: some View {
        let s = size / 50
        ZStack {
            Circle().fill(Color(hex: 0x10AEFF))
            Path { p in
                p.move(to: CGPoint(x: 25.35 * s, y: 12.7 * s))
                p.addLine(to: CGPoint(x: 25.35 * s, y: 23.6 * s))
                p.addLine(to: CGPoint(x: 31.7 * s, y: 33.4 * s))
            }
            .stroke(Color.white, style: StrokeStyle(lineWidth: 5.4 * s,
                                                    lineCap: .round, lineJoin: .round))
        }
        .frame(width: size, height: size)
    }
}

struct BillReceiptView: View {
    let chat: Chat
    let info: TransferInfo

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var showKefu = false

    private var mine: Bool { info.fromId == (app.me?.id ?? "") }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("账单详情"), back: { dismiss() })

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    PayGroupCard {
                        VStack(spacing: 8) {
                            Text(info.statusText(mine: mine))
                                .font(pf(13, .semibold))
                                .foregroundColor(PayVisual.secondaryInk)
                            MoneyLabel(text: "¥" + money(info.amount), size: 42, curSize: 28,
                                       topAlign: true, color: C.label, weight: .semibold,
                                       exact: true)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }

                    PayGroupCard {
                        VStack(spacing: 0) {
                            PayDetailRow(title: Tr("转账说明"),
                                         value: info.note.isEmpty ? "—" : info.note)
                            HairLine(inset: 18)
                            PayDetailRow(title: mine ? Tr("收款方") : Tr("付款方"),
                                         value: chat.name)
                            HairLine(inset: 18)
                            PayDetailRow(title: Tr("转账时间"), value: TimeFmt.bill(info.createdAt))
                            HairLine(inset: 18)
                            PayDetailRow(title: Tr("支付方式"), value: info.methodName)
                            HairLine(inset: 18)
                            PayDetailRow(title: Tr("交易单号"), value: info.billNo,
                                         copyValue: info.billNo)
                            HairLine(inset: 18)
                            PayDetailRow(title: Tr("商户单号"),
                                         value: "1000" + String(info.billNo.suffix(16)))
                            if info.status == "received" {
                                HairLine(inset: 18)
                                PayDetailRow(title: Tr("收款时间"),
                                             value: TimeFmt.bill(info.receivedAt))
                            }
                            if info.status == "refunded" {
                                HairLine(inset: 18)
                                PayDetailRow(title: Tr("退回时间"),
                                             value: TimeFmt.bill(info.refundedAt))
                            }
                        }
                    }

                    Button {
                        showKefu = true
                    } label: {
                        Text(Tr("对订单有疑问"))
                    }
                    .buttonStyle(PaySecondaryButtonStyle(tint: PayVisual.tint))
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, max(28, L.safeBottom))
            }
            .background(PayVisual.canvas)
        }
        .background(PayVisual.canvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }

        .sheet(isPresented: $showKefu) {
            KefuPage().environmentObject(app)
        }
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack(spacing: 14) {
            Text(k).font(pfExact(14.5)).foregroundColor(C.subLabel)
            Spacer(minLength: 8)
            Text(v).font(pfExact(14.5)).foregroundColor(C.label)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
    }
}
