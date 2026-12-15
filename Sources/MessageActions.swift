import SwiftUI

struct MsgAction: Identifiable, Hashable {
    var key: String
    var label: String
    var icon: String
    var danger: Bool = false
    var id: String { key }
}

struct MsgMenuBox: View {
    let actions: [MsgAction]
    var onPick: (MsgAction) -> Void

    @Environment(\.colorScheme) private var scheme
    private var ink: Color { scheme == .dark ? Color(hex: 0xEDEDED) : Color(hex: 0x1A1A1A) }

    static let itemW: CGFloat = 56
    static let itemH: CGFloat = 68
    static let padH: CGFloat = 8
    static let padV: CGFloat = 10

    static func columns(_ n: Int) -> Int { min(6, max(1, n)) }

    static func size(_ n: Int) -> CGSize {
        let cols = columns(n)
        let rows = Int(ceil(Double(n) / Double(cols)))
        return CGSize(width: CGFloat(cols) * itemW + padH * 2,
                      height: CGFloat(rows) * itemH + padV * 2)
    }

    var body: some View {
        let cols = MsgMenuBox.columns(actions.count)
        let rows = Int(ceil(Double(actions.count) / Double(cols)))
        VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(Array(actions.enumerated()), id: \.element.id) { idx, a in
                        if idx / cols == r {
                            Button {
                                onPick(a)
                            } label: {
                                VStack(spacing: 6) {
                                    ZStack {
                                        Circle()
                                            .fill(accent(for: a).opacity(0.12))
                                        Image(systemName: a.icon)
                                            .font(.system(size: 17.5, weight: .medium))
                                            .foregroundColor(accent(for: a))
                                    }
                                    .frame(width: 36, height: 36)
                                    Text(Tr(a.label))
                                        .font(pf(11.5, .medium))
                                        .foregroundColor(a.danger
                                                         ? Color(hexString: "#E6534D")
                                                         : ink)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.82)
                                }
                                .frame(width: MsgMenuBox.itemW, height: MsgMenuBox.itemH)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, MsgMenuBox.padH)
        .padding(.vertical, MsgMenuBox.padV)

        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                ),
                interactive: false
            )
        }
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(scheme == .dark ? 0.14 : 0.28),
                        lineWidth: 0.6)
        )
        .shadow(color: Color.black.opacity(scheme == .dark ? 0.28 : 0.16),
                radius: 20, y: 8)
    }

    private func accent(for action: MsgAction) -> Color {
        if action.danger { return Color(hexString: "#E6534D") }
        switch action.key {
        case "speak", "asr":
            return Color(hex: 0x4A9EFF)
        case "fav":
            return Color(hex: 0xE6A23C)
        case "quote":
            return Color(hex: 0x7B72E9)
        case "forward", "share":
            return OrbitTheme.jade
        default:
            return ink.opacity(0.82)
        }
    }
}

struct ForwardItem: Hashable {
    var kind: String
    var content: String
    var recordCount: Int? = nil
}

private struct ForwardSendPayload: Sendable {
    let kind: String
    let content: String
    let clientId: String
}

private struct ForwardSendPlan: Sendable {
    let chatId: String
    let payloads: [ForwardSendPayload]
}

struct ForwardPickerView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    let items: [ForwardItem]
    var onSent: () -> Void

    @State private var keyword = ""
    @State private var sending = false

    @State private var picked: Set<String> = []

    private var list: [Chat] {
        let base = app.chats
        let key = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return base }
        return base.filter {
            $0.name.localizedCaseInsensitiveContains(key) ||
            ($0.lastMessage?.preview ?? "").localizedCaseInsensitiveContains(key)
        }
    }

    private var selectedChats: [Chat] {
        var seen = Set<String>()
        return app.chats.filter {
            picked.contains($0.id) && seen.insert($0.id).inserted
        }
    }

    private var uniqueItems: [ForwardItem] {
        var seen = Set<String>()
        return items.filter {
            seen.insert($0.kind + "\u{1F}" + $0.content).inserted
        }
    }

    private var contentSummary: String {
        if items.count == 1,
           items[0].kind == "card",
           GroupInviteCardInfo(json: items[0].content) != nil {
            return Tr("群聊邀请卡")
        }
        if items.count == 1,
           items[0].kind == "chat_record",
           let count = items[0].recordCount
            ?? ChatRecordSnapshot(json: items[0].content)?.records.count {
            return "\(count)" + Tr(" 条聊天记录")
        }
        guard items.count > 1 else {
            return items.first.map { kindName($0.kind) } ?? Tr("内容")
        }
        return Tr("共") + " \(items.count) " + Tr("条内容")
    }

    private var pageCanvas: Color { C.pageBg }
    private var pageChrome: Color { Color.dyn(0xF2F2F7, 0x151517) }
    private var searchFill: Color { Color.dyn(0xF7F7F7, 0x2C2C2E) }
    private var pageRule: Color { Color.dyn(0xE5E5E5, 0x2C2C2E) }

    var body: some View {
        VStack(spacing: 0) {
            pickerTopBar

            pickerSearch
                .padding(.horizontal, 8)
                .padding(.top, 4)
                .padding(.bottom, 14)
                .background(pageChrome.ignoresSafeArea(edges: .top))

            if !selectedChats.isEmpty {
                selectedChatsStrip
            }

            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 0) {
                    pickerSectionTitle(
                        keyword.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        ).isEmpty ? Tr("选择聊天") : Tr("搜索结果")
                    )
                    if list.isEmpty {
                        Text(Tr("没有找到匹配的会话"))
                            .font(pf(15))
                            .foregroundColor(C.subLabel)
                            .frame(maxWidth: .infinity)
                            .frame(height: 120)
                    } else {
                        ForEach(list) { chat in
                            Button {
                                toggle(chat.id)
                            } label: {
                                chatRow(chat)
                            }
                            .buttonStyle(MenuPressStyle())
                            .accessibilityAddTraits(
                                picked.contains(chat.id) ? .isSelected : []
                            )
                        }
                    }

                    Spacer(minLength: max(24, L.safeBottom))
                }
            }
        }
        .background(pageCanvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
    }

    private var pickerTopBar: some View {
        ZStack {
            Text(Tr("转发给朋友"))
                .font(pf(17, .semibold))
                .foregroundStyle(C.label)

            HStack(spacing: 0) {
                Button { dismiss() } label: {
                    Text(Tr("取消"))
                        .font(pf(16))
                        .foregroundStyle(C.label)
                        .frame(minWidth: 62, minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 0)

                Button {
                    sendSelected()
                } label: {
                    Group {
                        if sending {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Text(picked.isEmpty
                                 ? Tr("发送")
                                 : Tr("发送") + "(\(picked.count))")
                                .font(pf(16, .semibold))
                                .foregroundStyle(
                                    picked.isEmpty
                                        ? C.subLabel
                                        : GroupInviteVisual.accent
                                )
                        }
                    }
                    .frame(minWidth: 62, minHeight: 44, alignment: .trailing)
                }
                .buttonStyle(.plain)
                .disabled(picked.isEmpty || sending)
            }
            .padding(.horizontal, 16)
        }
        .frame(height: 44)
        .background(pageChrome)
    }

    private var pickerSearch: some View {
        HStack(spacing: 6) {
            Spacer(minLength: 0)
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(C.subLabel)
            TextField(Tr("搜索"), text: $keyword)
                .font(pf(15))
                .foregroundColor(C.label)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .multilineTextAlignment(.center)
                .frame(maxWidth: 180)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(height: 36)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(searchFill)
        )
    }

    private var selectedChatsStrip: some View {
        let visible = Array(selectedChats.prefix(24))
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(String(format: Tr("已选择 %d 个聊天"), picked.count))
                    .font(pf(12.5, .semibold))
                    .foregroundColor(C.subLabel)
                Spacer(minLength: 0)
                Button {
                    withAnimation(.easeOut(duration: 0.18)) {
                        picked.removeAll()
                    }
                } label: {
                    Text(Tr("清除"))
                        .font(pf(12.5, .semibold))
                        .foregroundColor(C.green)
                        .padding(.horizontal, 9)
                        .frame(height: 28)
                        .background(Capsule().fill(C.green.opacity(0.09)))
                }
                .buttonStyle(MenuPressStyle())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(visible) { chat in
                        Button {
                            toggle(chat.id)
                        } label: {
                            HStack(spacing: 7) {
                                pickerAvatar(chat, size: 30)
                                Text(chat.name)
                                    .font(pf(13, .medium))
                                    .foregroundColor(C.label)
                                    .lineLimit(1)
                                Image(systemName: "xmark")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .foregroundColor(C.subLabel)
                            }
                            .padding(.leading, 4)
                            .padding(.trailing, 10)
                            .frame(height: 38)
                            .background(
                                Capsule().fill(
                                    Color.dyn(0xF2F2F7, 0x2C2C2E)
                                )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    if selectedChats.count > visible.count {
                        Text("+\(selectedChats.count - visible.count)")
                            .font(pf(12.5, .semibold))
                            .foregroundColor(C.green)
                            .padding(.horizontal, 12)
                            .frame(height: 38)
                            .background(C.green.opacity(0.09), in: Capsule())
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(C.cardBg)
    }

    private func pickerSectionTitle(_ title: String) -> some View {
        Text(title)
            .font(pf(13))
            .foregroundColor(C.subLabel)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 16)
            .frame(height: 33)
            .background(pageChrome)
    }

    private func chatRow(_ chat: Chat) -> some View {
        let selected = picked.contains(chat.id)
        return HStack(spacing: 0) {
            SelectionCheck(
                selected: selected,
                size: 24,
                tint: GroupInviteVisual.accent,
                idleInk: C.subLabel
            )
            .padding(.leading, 16)

            pickerAvatar(chat, size: 40)
                .padding(.leading, 16)

            Text(chat.name)
                .font(pf(16))
                .foregroundColor(C.label)
                .lineLimit(1)
                .layoutPriority(1)
                .padding(.leading, 13)

            Spacer(minLength: 8)
        }
        .padding(.trailing, 18)
        .frame(height: 64)
        .background(pageCanvas)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(pageRule)
                .frame(height: 0.5)
                .padding(.leading, 109)
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func pickerAvatar(_ chat: Chat, size: CGFloat) -> some View {
        let raw = (chat.avatar ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let group = chat.type == "group"
            || (chat.memberCount ?? 0) > 2
        if group && (raw.isEmpty || raw.contains("/uploads/group-")) {
            GroupAvatarMosaic(
                chatId: chat.id,
                memberIds: chat.memberIds ?? [],
                size: size,
                radius: size * 0.15,
                sphereIntensity: 0
            )
        } else {
            Avatar(
                path: raw,
                size: size,
                radius: group ? size * 0.15 : size / 2,
                circle: !group,
                group: group
            )
        }
    }

    private func toggle(_ id: String) {
        SystemHaptics.selection()
        withAnimation(.easeOut(duration: 0.14)) {
            if picked.contains(id) { picked.remove(id) } else { picked.insert(id) }
        }
    }

    private func subtitle(for chat: Chat) -> String {
        let preview = (chat.lastMessage?.preview ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !preview.isEmpty { return preview }
        return chat.type == "group" ? Tr("群聊会话") : Tr("最近联系")
    }

    private func badge(for chat: Chat) -> String? {
        if chat.type == "group", let count = chat.memberCount, count > 0 {
            return "\(count)" + Tr("人")
        }
        if let unread = chat.unread, unread > 0 {
            return UnreadBadgeText.value(unread)
        }
        return nil
    }

    private func kindName(_ kind: String) -> String {
        switch kind {
        case "image": return Tr("图片")
        case "images": return Tr("相册")
        case "video": return Tr("视频")
        case "music": return Tr("音乐")
        case "miniapp": return Tr("小程序")
        case "file": return Tr("文件")
        case "mall": return Tr("商城卡片")
        case "note": return Tr("笔记")
        case "chat_record": return Tr("聊天记录")
        case "card": return Tr("卡片")
        default: return Tr("内容")
        }
    }

    private func sendSelected() {
        guard !sending else { return }
        let targets = selectedChats
        let payloads = uniqueItems
        guard !targets.isEmpty, !payloads.isEmpty else { return }
        sending = true
        let targetIds = targets.map(\.id)
        var plans: [ForwardSendPlan] = []
        plans.reserveCapacity(targets.count)
        for chat in targets {
            var sends: [ForwardSendPayload] = []
            sends.reserveCapacity(payloads.count)
            for item in payloads {
                // Stable per-send ids keep failover retries idempotent while the
                // picker dismisses on the same frame as the tap.
                let clientId = UUID().uuidString.lowercased()
                sends.append(ForwardSendPayload(
                    kind: item.kind,
                    content: item.content,
                    clientId: clientId
                ))
                app.previewOutgoingMessage(
                    chat,
                    clientId: clientId,
                    kind: item.kind,
                    content: item.content
                )
            }
            plans.append(ForwardSendPlan(
                chatId: chat.id,
                payloads: sends
            ))
        }
        SystemHaptics.soft()
        onSent()
        dismiss()
        Task { @MainActor [app] in
            var delivered = 0
            var failed = 0
            await withTaskGroup(of: (Int, Int).self) { group in
                for plan in plans {
                    group.addTask {
                        var ok = 0
                        var bad = 0
                        for it in plan.payloads {
                            do {
                                if try await API.shared.send(
                                    chatId: plan.chatId,
                                    kind: it.kind,
                                    content: it.content,
                                    clientId: it.clientId
                                ) != nil {
                                    ok += 1
                                } else {
                                    bad += 1
                                }
                            } catch {
                                bad += 1
                            }
                        }
                        return (ok, bad)
                    }
                }
                for await result in group {
                    delivered += result.0
                    failed += result.1
                }
            }
            if failed > 0 {
                for chatId in targetIds {
                    app.dropOptimisticSummary(chatId)
                }
            }
            if delivered == 0 {
                app.show(Tr("转发失败，请检查网络后重试"))
                return
            }
            if failed > 0 {
                app.show(Tr("部分内容转发失败，请重试"))
            }
            await app.loadChats()
        }
    }
}

struct MultiSelectBar: View {
    let count: Int
    var onForward: () -> Void
    var onFavorite: () -> Void
    var onDelete: () -> Void

    @Environment(\.colorScheme) private var scheme
    private var ink: Color { scheme == .dark ? Color(hex: 0xEDEDED) : Color(hex: 0x1A1A1A) }

    var body: some View {
        HStack(spacing: 0) {
            item("转发", "arrowshape.turn.up.right", onForward)
            item("收藏", "star", onFavorite)
            item("删除", "trash", onDelete, danger: true)
        }
        .frame(height: 54)
        .background(C.tabBg)
        .overlay(alignment: .top) { HairLine() }
    }

    private func item(_ title: String, _ icon: String, _ tap: @escaping () -> Void, danger: Bool = false) -> some View {
        Button(action: tap) {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 18))
                Text(Tr(title)).font(pf(11))
            }
            .foregroundColor(danger ? Color(hexString: "#FA5151") : ink)
            .opacity(count == 0 ? 0.45 : 1)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(count == 0)
    }
}
