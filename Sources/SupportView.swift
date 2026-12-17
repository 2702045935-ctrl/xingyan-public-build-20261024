import SwiftUI

struct SupportView: View {
    @ObservedObject private var lang = LangStore.shared
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var cfg: API.SupportPayload?
    @State private var loading = true
    @State private var q = ""
    @State private var nextChat: Chat?
    @State private var openCat: API.SupportCategory?
    @State private var showTicket = false
    @State private var busyHuman = false

    @State private var showKefu = false
    @State private var selectedTicket: API.SupportTicket?
    @State private var showDiagnosis = false

    private var cats: [API.SupportCategory] { cfg?.categories ?? [] }
    private var tickets: [API.SupportTicket] { cfg?.tickets ?? [] }
    private var isOpenHuman: Bool { (cfg?.human ?? 1) != 0 }
    private var isTicketOn: Bool { (cfg?.ticketOn ?? 1) != 0 }

    private var hits: [(cat: String, item: API.SupportItem)] {
        let key = q.trimmingCharacters(in: .whitespaces)
        if key.isEmpty { return [] }
        var out: [(String, API.SupportItem)] = []
        for c in cats {
            for it in (c.items ?? []) {
                if it.q.localizedCaseInsensitiveContains(key) || it.a.localizedCaseInsensitiveContains(key) {
                    out.append((c.title, it))
                }
            }
        }
        return out
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    supportHero
                        .listRowInsets(EdgeInsets(top: 16, leading: 18,
                                                 bottom: 16, trailing: 18))
                        .listRowBackground(Color.clear)
                }

                if !q.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Section(Tr("搜索结果")) {
                        if hits.isEmpty {
                            supportEmptyResult
                        } else {
                            ForEach(Array(hits.enumerated()), id: \.offset) { _, hit in
                                QAItem(category: hit.cat, item: hit.item, forceOpen: true)
                            }
                        }
                    }
                } else {
                    Section {
                        quickAccessGrid
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }

                    if !tickets.isEmpty {
                        Section(Tr("进行中的支持")) {
                            ForEach(tickets.prefix(3)) { ticket in
                                Button { selectedTicket = ticket } label: {
                                    ticketListRow(ticket)
                                }
                            }
                        }
                    }

                    if let teams = cfg?.team, !teams.isEmpty {
                        Section(Tr("团队通道")) {
                            ForEach(teams) { team in
                                supportActionRow(
                                    symbol: teamSymbol(team.id),
                                    color: teamColor(team.id),
                                    title: team.title ?? Tr("支持团队"),
                                    subtitle: (team.open ?? 0) > 0
                                        ? "\((team.open ?? 0)) " + Tr("个进行中")
                                        : Tr("当前无进行中工单")
                                )
                            }
                        }
                    }

                    Section(Tr("反馈与建议")) {
                        NavigationLink {
                            FeedbackView()
                                .environmentObject(app)
                        } label: {
                            Label(Tr("提交反馈"), systemImage: "bubble.left.and.text.bubble.right")
                        }
                        NavigationLink {
                            FeedbackHistoryView()
                                .environmentObject(app)
                        } label: {
                            Label(Tr("反馈记录"), systemImage: "tray.full")
                        }
                    }

                    if !cats.isEmpty {
                        Section(Tr("知识库")) {
                            ForEach(Array(cats.enumerated()), id: \.element.id) { index, category in
                                Button { openCat = category } label: {
                                    supportActionRow(
                                        symbol: catSymbol(category.title),
                                        color: catColor(index),
                                        title: category.title,
                                        subtitle: "\((category.items ?? []).count) " + Tr("个解决方案")
                                    )
                                }
                            }
                        }
                    }

                    if isTicketOn || !tickets.isEmpty {
                        Section(Tr("我的支持")) {
                            if isTicketOn {
                                Button { showTicket = true } label: {
                                    supportActionRow(
                                        symbol: "square.and.pencil",
                                        color: C.green,
                                        title: Tr("提交问题"),
                                        subtitle: Tr("写下问题，支持团队会跟进")
                                    )
                                }
                            }
                            ForEach(tickets) { ticket in
                                Button { selectedTicket = ticket } label: {
                                    ticketListRow(ticket)
                                }
                            }
                        }
                    }

                    if !(cfg?.phone ?? "").isEmpty || !(cfg?.email ?? "").isEmpty {
                        Section(Tr("更多联系方式")) {
                            contactListRows
                        }
                    }

                    Section {
                        Label {
                            Text(Tr("星言支持不会索要密码、验证码或支付密码，也不会要求你转账。"))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        } icon: {
                            Image(systemName: "lock.shield.fill")
                                .foregroundStyle(.green)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(cfg?.title ?? Tr("星言支持"))
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $q,
                        placement: .navigationBarDrawer(displayMode: .always),
                        prompt: Text(cfg?.searchHint?.isEmpty == false
                                     ? cfg!.searchHint!
                                     : Tr("搜索问题或描述故障")))
            .refreshable { await load() }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel(Tr("关闭"))
                }
            }
            .task { await load() }
            .navigationDestination(isPresented: Binding(
                get: { nextChat != nil },
                set: { if !$0 { nextChat = nil } }
            )) {
                if let c = nextChat { DeferredChatView(chat: c) }
            }
            .navigationDestination(isPresented: Binding(
                get: { openCat != nil },
                set: { if !$0 { openCat = nil } }
            )) {
                if let c = openCat { SupportCategoryView(cat: c, keyword: q) }
            }
            .sheet(isPresented: $showTicket) {
                SupportTicketSheet(hint: cfg?.ticketHint ?? "",
                                   categories: cats.map { $0.title }) { cat, text in
                    let list = try await API.shared.supportTicket(category: cat, content: text)
                    await MainActor.run {
                        if var c = cfg {
                            c.tickets = list
                            cfg = c
                        }
                        app.show(Tr("已经提交，客服处理完会回到这里"))
                    }
                }
                .environmentObject(app)
            }
            .sheet(item: $selectedTicket) { ticket in
                SupportTicketDetailView(ticket: ticket) {
                    Task { await load() }
                }
                .environmentObject(app)
            }
            .sheet(isPresented: $showKefu) {
                KefuPage().environmentObject(app)
            }
            .sheet(isPresented: $showDiagnosis) {
                SupportDiagnosisSheet(categories: cats) { text in
                    q = text
                    showDiagnosis = false
                }
                .environmentObject(app)
            }
        }
        .hidesTabBar()
    }

    private var supportHero: some View {
        VStack(spacing: 0) {
            HStack(spacing: 13) {
                ZStack {
                    Circle()
                        .fill(AppSemanticColor.highlight.opacity(0.12))
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(AppSemanticColor.highlight)
                }
                .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 4) {
                    Text(Tr("星言自助团队"))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(
                                isOpenHuman
                                    ? Color(uiColor: .systemGreen)
                                    : Color(uiColor: .systemOrange)
                            )
                            .frame(width: 7, height: 7)
                        Text(isOpenHuman ? Tr("团队在线") : Tr("离线值守"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text(cfg?.workTime ?? "")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)

            Divider()
                .padding(.leading, 77)

            HStack(spacing: 0) {
                heroMetric("\(cfg?.team?.count ?? 0)", Tr("专业通道"))
                Divider().frame(height: 30)
                heroMetric("\(tickets.filter { isOpenTicket($0) }.count)",
                           Tr("进行中"))
                Divider().frame(height: 30)
                heroMetric("\(cfg?.queuePosition ?? 0)", Tr("排队"))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
        }
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(C.hairline.opacity(0.66), lineWidth: 0.55)
        }
    }

    private func heroMetric(_ value: String, _ title: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundStyle(.primary)
                .monospacedDigit()
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 44)
    }

    private var quickAccessGrid: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                quickAccess(
                    title: Tr("智能诊断"),
                    subtitle: Tr("快速定位常见故障"),
                    symbol: "stethoscope"
                ) { showDiagnosis = true }
                quickAccess(
                    title: Tr("人工接管"),
                    subtitle: Tr("接入在线支持团队"),
                    symbol: "headphones"
                ) { openHuman() }
            }
            quickAccessWide(
                title: Tr("提交工单"),
                subtitle: Tr("详细描述问题，团队会持续跟进"),
                symbol: "doc.text"
            ) { showTicket = true }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    private func quickAccess(title: String, subtitle: String, symbol: String,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(AppSemanticColor.highlight)
                    .frame(width: 36, height: 36)
                    .background(
                        AppSemanticColor.highlight.opacity(0.11),
                        in: Circle()
                    )
                Spacer(minLength: 0)
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .frame(height: 132)
            .background(
                C.cardBg,
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(C.hairline.opacity(0.66), lineWidth: 0.55)
            }
        }
        .buttonStyle(MenuPressStyle())
    }

    private func quickAccessWide(title: String, subtitle: String,
                                 symbol: String,
                                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(AppSemanticColor.highlight)
                    .frame(width: 38, height: 38)
                    .background(
                        AppSemanticColor.highlight.opacity(0.11),
                        in: Circle()
                    )
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .frame(height: 66)
            .background(
                C.cardBg,
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(C.hairline.opacity(0.66), lineWidth: 0.55)
            }
        }
        .buttonStyle(MenuPressStyle())
    }

    private func supportActionRow(symbol: String, color: Color,
                                  title: String, subtitle: String) -> some View {
        HStack(spacing: 13) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(color, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
        .padding(.vertical, 3)
    }

    private func ticketListRow(_ ticket: API.SupportTicket) -> some View {
        let status = ticket.status ?? "queued"
        return HStack(spacing: 12) {
            Image(systemName: ticketStatusSymbol(status))
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(ticketStatusColor(status))
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(ticket.category ?? Tr("其它问题"))
                        .font(.body)
                        .foregroundStyle(.primary)
                    if let team = ticket.teamName, !team.isEmpty {
                        Text(team)
                            .font(pf(10.5, .medium))
                            .foregroundStyle(C.subLabel)
                    }
                }
                Text(ticket.content ?? ticket.title ?? "")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Text(ticketStatusText(status))
                .font(.caption.weight(.medium))
                .foregroundStyle(ticketStatusColor(status))
        }
        .contentShape(Rectangle())
        .padding(.vertical, 2)
    }

    private func ticketStatusText(_ status: String) -> String {
        switch status {
        case "self_service": return Tr("自助方案")
        case "assigned": return Tr("人工处理中")
        case "replied": return Tr("已回复")
        case "closed", "done": return Tr("已关闭")
        default: return Tr("排队中")
        }
    }

    private func ticketStatusSymbol(_ status: String) -> String {
        switch status {
        case "self_service": return "sparkles"
        case "assigned": return "person.crop.circle.badge.checkmark"
        case "replied": return "bubble.left.fill"
        case "closed", "done": return "checkmark.circle.fill"
        default: return "clock.fill"
        }
    }

    private func ticketStatusColor(_ status: String) -> Color {
        switch status {
        case "self_service": return Color(hex: 0x17A67A)
        case "assigned": return Color(hex: 0x2F80ED)
        case "replied": return Color(hex: 0x8B5CF6)
        case "closed", "done": return C.subLabel
        default: return Color(hex: 0xE79A2D)
        }
    }

    @ViewBuilder
    private var contactListRows: some View {
        if let phone = cfg?.phone, !phone.isEmpty {
            Button {
                if let url = URL(string: "tel://" + phone.filter { $0.isNumber }) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Label(phone, systemImage: "phone.fill")
            }
        }
        if let mail = cfg?.email, !mail.isEmpty {
            Button {
                let subject = (cfg?.title ?? Tr("星言支持")) + " " + (app.me?.username ?? "")
                let encoded = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                if let url = URL(string: "mailto:\(mail)?subject=\(encoded)") {
                    UIApplication.shared.open(url)
                }
            } label: {
                Label(mail, systemImage: "envelope.fill")
            }
        }
    }

    private var supportEmptyResult: some View {
        VStack(spacing: 10) {
            Image(systemName: "text.magnifyingglass")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(.secondary)
            Text(Tr("没有找到相关支持内容"))
                .font(.headline)
            Text(Tr("换个关键词，或联系在线客服继续处理。"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if isOpenHuman {
                Button(Tr("联系在线客服")) { openHuman() }
                    .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
    }

    private var searchBar: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(C.searchIcon)
            TextField(cfg?.searchHint?.isEmpty == false ? (cfg!.searchHint!) : Tr("描述你遇到的问题"), text: $q)
                .font(pf(14.5))
                .foregroundColor(C.label)
                .submitLabel(.search)
            if !q.isEmpty {
                Button { q = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundColor(C.searchIcon)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(C.searchBg))
        .padding(.horizontal, 8)
        .padding(.top, 8)
    }

    private var hitList: some View {
        Group {
            if hits.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "questionmark.circle")
                        .font(.system(size: 34, weight: .light))
                        .foregroundColor(C.subLabel)
                    Text(Tr("没找到相关的，换个说法试试"))
                        .font(pf(14))
                        .foregroundColor(C.subLabel)
                    if isOpenHuman {
                        Button { openHuman() } label: {
                            Text(busyHuman ? Tr("正在接通…") : Tr("联系在线客服"))
                                .font(pf(15, .medium))
                                .foregroundColor(.white)
                                .padding(.horizontal, 22)
                                .frame(height: 40)
                                .background(Capsule().fill(C.green))
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 60)
            } else {
                GroupCard {
                    ForEach(Array(hits.enumerated()), id: \.offset) { idx, hit in
                        if idx > 0 { HairLine(inset: 16) }
                        QAItem(category: hit.cat, item: hit.item, forceOpen: true)
                    }
                }
                .padding(.top, 10)
            }
        }
    }

    private var humanCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                AsyncAvatar(path: cfg?.agent?.avatar ?? "", size: 46, corner: 23)
                VStack(alignment: .leading, spacing: 4) {
                    Text(cfg?.agent?.nickname ?? Tr("在线客服"))
                        .font(pf(16.5, .medium))
                        .foregroundColor(C.label)
                    Text((cfg?.workTime?.isEmpty == false) ? cfg!.workTime! : Tr("人工在线时间 09:00 - 22:00"))
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                }
                Spacer(minLength: 8)
                Button { openHuman() } label: {
                    Text(busyHuman ? Tr("接通中…") : Tr("联系客服"))
                        .font(pf(14.5, .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 34)
                        .background(Capsule().fill(C.green))
                }
                .buttonStyle(.plain)
                .disabled(busyHuman)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
        }
        .background { CardGlassBox(radius: 8) }
        .padding(.horizontal, 8)
        .padding(.top, 10)
    }

    private var faqCard: some View {
        Group {
            if !cats.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text(Tr("常见问题"))
                        .font(pf(13))
                        .foregroundColor(C.subLabel)
                        .padding(.horizontal, 8)
                        .padding(.bottom, 6)
                    GroupCard {
                        ForEach(Array(cats.enumerated()), id: \.element.id) { idx, c in
                            if idx > 0 { HairLine(inset: 58) }
                            Button { openCat = c } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: catSymbol(c.title))
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.white)
                                        .frame(width: 30, height: 30)
                                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(catColor(idx)))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(c.title)
                                            .font(pf(16.5))
                                            .foregroundColor(C.label)
                                        Text(Tr("共") + " \((c.items ?? []).count) " + Tr("个问题"))
                                            .font(pf(12))
                                            .foregroundColor(C.subLabel)
                                    }
                                    Spacer(minLength: 8)
                                    Chevron(size: 9, line: 1.6)
                                }
                                .padding(.horizontal, 14)
                                .frame(height: 60)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.top, 14)
            }
        }
    }

    private var ticketCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            GroupCard {
                Button { showTicket = true } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.white)
                            .frame(width: 30, height: 30)
                            .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color(hexString: "#1180E0", fallback: 0x1180E0)))
                        Text(Tr("提交问题"))
                            .font(pf(16.5))
                            .foregroundColor(C.label)
                        Spacer(minLength: 8)
                        Text(Tr("写清楚一点，我们尽快处理"))
                            .font(pf(12.5))
                            .foregroundColor(C.subLabel)
                        Chevron(size: 9, line: 1.6)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 56)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 14)
    }

    private var myTickets: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(Tr("我的工单"))
                .font(pf(13))
                .foregroundColor(C.subLabel)
                .padding(.horizontal, 8)
                .padding(.bottom, 6)
            GroupCard {
                ForEach(Array(tickets.enumerated()), id: \.element.id) { idx, t in
                    if idx > 0 { HairLine(inset: 14) }
                    ticketRow(t)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 14)
    }

    private func ticketRow(_ t: API.SupportTicket) -> some View {
        let done = (t.status ?? "") == "done"
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(t.category ?? Tr("其它问题"))
                    .font(pf(15, .medium))
                    .foregroundColor(C.label)
                Spacer(minLength: 8)
                Text(done ? Tr("已处理") : ((t.status ?? "") == "replied" ? Tr("已回复") : Tr("待处理")))
                    .font(pf(12.5))
                    .foregroundColor(done ? C.subLabel : C.green)
                Text(shortTime(t.createdAt ?? ""))
                    .font(pf(12))
                    .foregroundColor(C.subLabel)
            }
            if let c = t.content, !c.isEmpty {
                Text(c)
                    .font(pf(14))
                    .foregroundColor(C.subLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let r = t.reply, !r.isEmpty {
                Text(Tr("客服回复") + "：" + r)
                    .font(pf(14))
                    .foregroundColor(C.label)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    @ViewBuilder private var contactCard: some View {
        let phone = cfg?.phone ?? ""
        let mail = cfg?.email ?? ""
        if !phone.isEmpty || !mail.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Text(Tr("其他联系方式"))
                    .font(pf(13))
                    .foregroundColor(C.subLabel)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 6)
                GroupCard {
                    if !phone.isEmpty {
                        Button {
                            if let url = URL(string: "tel://" + phone.filter { $0.isNumber }) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            contactRow(Tr("客服电话"), phone)
                        }
                        .buttonStyle(.plain)
                    }
                    if !phone.isEmpty && !mail.isEmpty { HairLine(inset: 14) }
                    if !mail.isEmpty {
                        Button {
                            let body = (cfg?.title ?? Tr("客服中心")) + " " + (app.me?.username ?? "")
                            if let url = URL(string: "mailto:" + mail + "?subject=Feedback&body="
                                             + (body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            contactRow(Tr("客服邮箱"), mail)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 14)
        }
    }

    private func contactRow(_ title: String, _ value: String) -> some View {
        HStack(spacing: 12) {
            Text(title).font(pf(16.5)).foregroundColor(C.label)
            Spacer(minLength: 8)
            Text(value).font(pf(14)).foregroundColor(C.subLabel)
            Chevron(size: 9, line: 1.6)
        }
        .padding(.horizontal, 14)
        .frame(height: 52)
        .contentShape(Rectangle())
    }

    private var footNote: some View {
        Text(Tr("客服不会向你索要密码、验证码，也不会让你转账。遇到这种都是骗子。"))
            .font(pf(12.5))
            .foregroundColor(C.subLabel)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 22)
            .padding(.top, 16)
    }

    private func load() async {
        if let got = try? await API.shared.support() {
            cfg = got
        }
        loading = false
    }

    private func openHuman() {

        if busyHuman { return }
        showKefu = true
    }

    private func isOpenTicket(_ ticket: API.SupportTicket) -> Bool {
        ["self_service", "queued", "assigned", "replied", "pending"]
            .contains(ticket.status ?? "queued")
    }

    private func teamSymbol(_ id: String) -> String {
        cfg?.team?.first(where: { $0.id == id })?.symbol
            ?? (id == "payment" ? "creditcard.fill"
                : (id == "account" ? "person.badge.shield.checkmark.fill"
                   : (id == "privacy" ? "lock.shield.fill"
                      : (id == "messaging"
                         ? "bubble.left.and.bubble.right.fill"
                         : "slider.horizontal.3"))))
    }

    private func teamColor(_ id: String) -> Color {
        switch id {
        case "payment": return Color(hex: 0xFF9F43)
        case "account": return Color(hex: 0x2F80ED)
        case "messaging": return Color(hex: 0x19B99A)
        case "privacy": return Color(hex: 0x8B5CF6)
        default: return Color(hex: 0x65758B)
        }
    }

    private func catSymbol(_ title: String) -> String {
        if title.contains("账号") || title.contains("登录") || title.contains("注册") { return "person.crop.circle" }
        if title.contains("支付") || title.contains("钱包") || title.contains("钱") || title.contains("转账") { return "creditcard" }
        if title.contains("聊天") || title.contains("通话") || title.contains("消息") || title.contains("群") { return "bubble.left.and.bubble.right" }
        if title.contains("安全") || title.contains("隐私") || title.contains("锁") || title.contains("实名") { return "lock.shield" }
        if title.contains("功能") || title.contains("使用") || title.contains("怎么") { return "hand.raised" }
        return "questionmark.circle"
    }

    private func catColor(_ idx: Int) -> Color {
        let list: [Color] = [C.green, Color(hexString: "#1180E0", fallback: 0x1180E0),
                             Color(hexString: "#FA9D3B", fallback: 0xFA9D3B), C.red]
        return list[idx % list.count]
    }
}

struct SupportDiagnosisSheet: View {
    @Environment(\.dismiss) private var dismiss

    let categories: [API.SupportCategory]
    let onUse: (String) -> Void

    @State private var text = ""
    @State private var category = ""
    @FocusState private var focused: Bool

    private var suggestions: [API.SupportItem] {
        let key = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return [] }
        return categories
            .filter { category.isEmpty || $0.title == category }
            .flatMap { $0.items ?? [] }
            .filter {
                $0.q.localizedCaseInsensitiveContains(key)
                    || $0.a.localizedCaseInsensitiveContains(key)
            }
            .prefix(5)
            .map { $0 }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 13) {
                        HStack(spacing: 11) {
                            Image(systemName: "stethoscope")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 42, height: 42)
                                .background(
                                    LinearGradient(
                                        colors: [Color(hex: 0x2FD5B5),
                                                 Color(hex: 0x0E8C7A)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    in: RoundedRectangle(cornerRadius: 12,
                                                         style: .continuous)
                                )
                            VStack(alignment: .leading, spacing: 3) {
                                Text(Tr("智能诊断"))
                                    .font(pf(20, .bold))
                                Text(Tr("按问题特征匹配团队知识库"))
                                    .font(pf(12))
                                    .foregroundStyle(C.subLabel)
                            }
                        }

                        TextField(Tr("描述发生了什么"), text: $text, axis: .vertical)
                            .font(pf(16))
                            .lineLimit(3...7)
                            .focused($focused)
                            .padding(12)
                            .background(C.searchBg,
                                        in: RoundedRectangle(cornerRadius: 13,
                                                             style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 13,
                                                 style: .continuous)
                                    .stroke(C.hairline.opacity(0.55),
                                            lineWidth: 0.5)
                            }
                    }
                    .padding(.vertical, 5)
                }

                Section(Tr("问题范围")) {
                    Picker(Tr("团队"), selection: $category) {
                        Text(Tr("全部团队")).tag("")
                        ForEach(categories) { item in
                            Text(item.title).tag(item.title)
                        }
                    }
                    .pickerStyle(.menu)
                }

                if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Section(Tr("可能相关")) {
                        if suggestions.isEmpty {
                            Button {
                                onUse(text)
                            } label: {
                                Label(Tr("用这句话继续搜索"),
                                      systemImage: "magnifyingglass")
                            }
                        } else {
                            ForEach(suggestions) { item in
                                Button {
                                    onUse(item.q)
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.q)
                                            .font(pf(15, .medium))
                                            .foregroundStyle(C.label)
                                        Text(item.a)
                                            .font(pf(12.5))
                                            .foregroundStyle(C.subLabel)
                                            .lineLimit(2)
                                    }
                                    .padding(.vertical, 3)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(Tr("智能诊断"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Tr("取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Tr("诊断")) { onUse(text) }
                        .disabled(text.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty)
                }
            }
            .task {
                try? await Task.sleep(nanoseconds: 260_000_000)
                focused = true
            }
        }
    }
}

struct SupportTicketDetailView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var current: API.SupportTicket
    @State private var message = ""
    @State private var busy = false
    @State private var showKefu = false
    let onChanged: () -> Void

    init(ticket: API.SupportTicket,
         onChanged: @escaping () -> Void = {}) {
        self._current = State(initialValue: ticket)
        self.onChanged = onChanged
    }

    private var status: String { current.status ?? "queued" }
    private var closed: Bool { ["closed", "done"].contains(status) }

    private var statusText: String {
        switch status {
        case "self_service": return Tr("已提供自助方案")
        case "assigned": return Tr("团队处理中")
        case "replied": return Tr("团队已回复")
        case "closed", "done": return Tr("工单已关闭")
        default: return Tr("排队等待处理")
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 15) {
                        HStack(spacing: 11) {
                            Image(systemName: statusSymbol)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 38, height: 38)
                                .background(statusColor,
                                            in: RoundedRectangle(cornerRadius: 10,
                                                                 style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(statusText)
                                    .font(pf(17, .semibold))
                                Text(current.teamName ?? Tr("支持团队"))
                                    .font(pf(12))
                                    .foregroundStyle(C.subLabel)
                            }
                            Spacer(minLength: 8)
                            if let priority = current.priority {
                                Text(priorityText(priority))
                                    .font(pf(10.5, .semibold))
                                    .foregroundStyle(priorityColor(priority))
                                    .padding(.horizontal, 8)
                                    .frame(height: 23)
                                    .background(priorityColor(priority).opacity(0.10),
                                                in: Capsule())
                            }
                        }

                        HStack(spacing: 0) {
                            stageDot(Tr("提交"), done: true)
                            stageLine(done: current.aiAnswer?.isEmpty == false)
                            stageDot(Tr("自助"), done: current.aiAnswer?.isEmpty == false)
                            stageLine(done: status != "queued" && status != "self_service")
                            stageDot(Tr("人工"), done: ["assigned", "replied", "closed", "done"]
                                .contains(status))
                            stageLine(done: closed)
                            stageDot(Tr("完成"), done: closed)
                        }

                        if let due = current.slaDueAt {
                            Label {
                                Text(closed ? Tr("流程已结束") :
                                     Tr("目标响应") + " " + TimeFmt.bubble(due))
                            } icon: {
                                Image(systemName: "timer")
                            }
                            .font(pf(11.5, .medium))
                            .foregroundStyle(closed ? C.subLabel : statusColor)
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section(Tr("问题")) {
                    Text(current.content ?? current.title ?? "")
                        .font(.body)
                        .textSelection(.enabled)
                        .padding(.vertical, 6)
                    if let category = current.category {
                        LabeledContent(Tr("分类"), value: category)
                    }
                }

                if let answer = current.aiAnswer, !answer.isEmpty {
                    Section(Tr("自助方案")) {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(Tr("团队知识库匹配"), systemImage: "sparkles")
                                .font(pf(12, .semibold))
                                .foregroundStyle(Color(hex: 0x17A67A))
                            Text(answer)
                                .font(.body)
                                .textSelection(.enabled)
                        }
                        .padding(.vertical, 6)
                    }
                }

                Section(Tr("处理时间线")) {
                    ForEach(current.updates ?? []) { update in
                        HStack(alignment: .top, spacing: 10) {
                            Circle()
                                .fill(actorColor(update.actor ?? ""))
                                .frame(width: 8, height: 8)
                                .padding(.top, 6)
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(actorText(update.actor ?? ""))
                                        .font(pf(12, .semibold))
                                        .foregroundStyle(actorColor(update.actor ?? ""))
                                    Spacer(minLength: 6)
                                    Text(TimeFmt.bubble(update.createdAt))
                                        .font(pf(10.5))
                                        .foregroundStyle(C.subLabel)
                                }
                                Text(update.text ?? "")
                                    .font(pf(14))
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }

                if !closed {
                    Section(Tr("补充信息")) {
                        TextField(Tr("继续补充问题"), text: $message,
                                  axis: .vertical)
                            .lineLimit(2...6)
                        Button {
                            perform("reply")
                        } label: {
                            Label(Tr("发送给支持团队"),
                                  systemImage: "paperplane.fill")
                        }
                        .disabled(busy || message.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty)
                    }
                }

                Section {
                    if !closed {
                        Button {
                            perform("human")
                        } label: {
                            Label(Tr("转人工接管"),
                                  systemImage: "person.crop.circle.badge.checkmark")
                        }
                        Button {
                            perform("resolve")
                        } label: {
                            Label(Tr("问题已解决"), systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                    } else {
                        Button {
                            perform("reopen")
                        } label: {
                            Label(Tr("重新打开工单"),
                                  systemImage: "arrow.counterclockwise")
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(Tr("支持请求"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Tr("完成")) { dismiss() }
                }
            }
            .sheet(isPresented: $showKefu) {
                KefuPage().environmentObject(app)
            }
        }
    }

    private var statusSymbol: String {
        switch status {
        case "self_service": return "sparkles"
        case "assigned": return "person.crop.circle.badge.checkmark"
        case "replied": return "bubble.left.fill"
        case "closed", "done": return "checkmark.circle.fill"
        default: return "clock.fill"
        }
    }

    private var statusColor: Color {
        switch status {
        case "self_service": return Color(hex: 0x17A67A)
        case "assigned": return Color(hex: 0x2F80ED)
        case "replied": return Color(hex: 0x8B5CF6)
        case "closed", "done": return C.subLabel
        default: return Color(hex: 0xE79A2D)
        }
    }

    private func priorityText(_ value: String) -> String {
        value == "urgent" ? Tr("紧急") : (value == "high" ? Tr("优先") : Tr("常规"))
    }

    private func priorityColor(_ value: String) -> Color {
        value == "urgent" ? Color(hex: 0xFF4F69)
            : (value == "high" ? Color(hex: 0xE79A2D) : C.subLabel)
    }

    private func stageDot(_ title: String, done: Bool) -> some View {
        VStack(spacing: 5) {
            Circle()
                .fill(done ? statusColor : C.hairline)
                .frame(width: 10, height: 10)
            Text(title)
                .font(pf(9.5, .medium))
                .foregroundStyle(done ? C.label : C.subLabel)
        }
    }

    private func stageLine(done: Bool) -> some View {
        Rectangle()
            .fill(done ? statusColor.opacity(0.75) : C.hairline)
            .frame(height: 1)
            .frame(maxWidth: .infinity)
            .padding(.bottom, 17)
    }

    private func actorText(_ actor: String) -> String {
        if actor == "assistant" { return Tr("智能助理") }
        if actor == "agent" { return Tr("支持团队") }
        if actor == "system" { return Tr("系统") }
        return Tr("我")
    }

    private func actorColor(_ actor: String) -> Color {
        if actor == "assistant" { return Color(hex: 0x17A67A) }
        if actor == "agent" { return Color(hex: 0x2F80ED) }
        if actor == "system" { return C.subLabel }
        return Color(hex: 0x8B5CF6)
    }

    private func perform(_ action: String) {
        guard !busy else { return }
        busy = true
        Task {
            do {
                let list = try await API.shared.supportTicketAction(
                    id: current.id,
                    action: action,
                    message: message.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    )
                )
                if let updated = list.first(where: { $0.id == current.id }) {
                    current = updated
                }
                if action == "human" {
                    _ = try? await API.shared.supportHuman()
                    showKefu = true
                }
                message = ""
                onChanged()
            } catch {
                app.show((error as? LocalizedError)?.errorDescription
                         ?? Tr("操作失败，请重试"))
            }
            busy = false
        }
    }
}

struct SupportCategoryView: View {
    @ObservedObject private var lang = LangStore.shared
    @Environment(\.dismiss) private var dismiss

    let cat: API.SupportCategory
    var keyword: String = ""

    @State private var open: Set<String> = []
    @State private var showKefu = false

    var body: some View {
        List {
            Section {
                ForEach(cat.items ?? []) { item in
                    DisclosureGroup(
                        isExpanded: Binding(
                            get: { open.contains(item.q) || !keyword.isEmpty },
                            set: { expanded in
                                if expanded { open.insert(item.q) }
                                else { open.remove(item.q) }
                            }
                        )
                    ) {
                        Text(item.a)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                            .padding(.vertical, 6)
                    } label: {
                        Text(item.q)
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                            .padding(.vertical, 3)
                    }
                }
            } header: {
                Text(Tr("解决方案"))
            }

            Section {
                Button {
                    showKefu = true
                } label: {
                    Label(Tr("联系在线客服"), systemImage: "bubble.left.and.bubble.right.fill")
                }
            } footer: {
                Label(Tr("支持人员不会索要密码、验证码或支付密码。"),
                      systemImage: "lock.shield.fill")
                    .font(.footnote)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(cat.title)
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showKefu) {
            KefuPage()
        }
        .hidesTabBar()
        .onAppear {
            if !keyword.isEmpty {
                for item in cat.items ?? [] where
                    item.q.localizedCaseInsensitiveContains(keyword) ||
                    item.a.localizedCaseInsensitiveContains(keyword) {
                    open.insert(item.q)
                }
                if let first = (cat.items ?? []).first { open.insert(first.q) }
            }
        }
    }
}

struct QAItem: View {
    let category: String
    let item: API.SupportItem
    var forceOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 10) {
                Circle().fill(C.green.opacity(0.16)).frame(width: 6, height: 6).padding(.top, 7)
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.q)
                        .font(pf(15.5, forceOpen ? .medium : .regular))
                        .foregroundColor(C.label)
                        .fixedSize(horizontal: false, vertical: true)
                    if forceOpen && !item.a.isEmpty {
                        Text(item.a)
                            .font(pf(14.5))
                            .foregroundColor(C.subLabel)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 6)
                if !forceOpen {
                    Chevron(size: 8, line: 1.5, color: C.searchIcon)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}

struct SupportTicketSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    var hint: String = ""
    var categories: [String] = []
    var onSubmit: (String, String) async throws -> Void

    @State private var category = ""
    @State private var text = ""
    @State private var busy = false
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                if !hint.isEmpty {
                    Section {
                        Text(hint)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section(Tr("问题描述")) {
                    ZStack(alignment: .topLeading) {
                        if text.isEmpty {
                            Text(Tr("写清楚什么时候、在哪个页面、点了什么、出现什么"))
                                .font(.body)
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                        }
                        TextEditor(text: $text)
                            .font(.body)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 170)
                            .focused($focused)
                    }
                }

                if !categories.isEmpty {
                    Section(Tr("问题分类")) {
                        Picker(Tr("分类"), selection: $category) {
                            Text(Tr("请选择")).tag("")
                            ForEach(categories, id: \.self) { value in
                                Text(value).tag(value)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                }

                Section {
                    Label(Tr("请勿发送密码、完整银行卡号或验证码。"),
                          systemImage: "lock.shield.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(Tr("提交问题"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Tr("取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        send()
                    } label: {
                        if busy {
                            ProgressView()
                        } else {
                            Text(Tr("提交")).fontWeight(.semibold)
                        }
                    }
                    .disabled(busy || text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .task {
                try? await Task.sleep(nanoseconds: 280_000_000)
                focused = true
            }
        }
    }

    private func send() {
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if body.isEmpty { app.show(Tr("先把问题写一句")); return }
        busy = true
        Task {
            do {
                try await onSubmit(category.isEmpty ? (categories.first ?? Tr("其它问题")) : category, body)
                busy = false
                dismiss()
            } catch {
                busy = false
                app.show((error as? LocalizedError)?.errorDescription ?? Tr("提交失败，再试一次"))
            }
        }
    }
}

struct AsyncAvatar: View {
    let path: String
    let size: CGFloat
    var corner: CGFloat = 0

    var body: some View {
        Group {
            if !path.isEmpty, let url = API.shared.assetURL(path) {
                AsyncImage(url: url) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    placeholder
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: corner > 0 ? corner : 6, style: .continuous))
    }

    private var placeholder: some View {
        ZStack {
            C.green
            Image(systemName: "headphones")
                .font(.system(size: size * 0.45, weight: .medium))
                .foregroundColor(.white)
        }
    }
}

func shortTime(_ raw: String) -> String {
    let s = raw.replacingOccurrences(of: "T", with: " ")
    guard s.count >= 16 else { return s }
    let a = s.index(s.startIndex, offsetBy: 5)
    let b = s.index(s.startIndex, offsetBy: 16)
    return String(s[a..<b])
}
