import SwiftUI
import UIKit

struct MsgAction: Identifiable, Hashable {
    var key: String
    var label: String
    var icon: String
    var danger: Bool = false
    var id: String { key }
}

struct MsgMenuBox: View {
    let actions: [MsgAction]
    var maximumHeight: CGFloat? = nil
    var onPick: (MsgAction) -> Void

    @Environment(\.colorScheme) private var scheme
    private var ink: Color {
        scheme == .dark
            ? Color(hex: 0xF2F2F4)
            : Color(hex: 0x171719)
    }
    private var trayTint: Color? {
        scheme == .dark
            ? Color(hex: 0x2C2C2E).opacity(0.78)
            : Color(hex: 0xF8F8FA).opacity(0.88)
    }

    static let itemW: CGFloat = 224
    static let itemH: CGFloat = 44
    static let padH: CGFloat = 0
    static let padV: CGFloat = 6
    static let maximumVisibleRows = 8

    static func visibleRows(_ n: Int) -> Int {
        min(maximumVisibleRows, max(1, n))
    }

    static func size(_ n: Int) -> CGSize {
        CGSize(
            width: itemW + padH * 2,
            height: CGFloat(visibleRows(n)) * itemH + padV * 2
        )
    }

    var body: some View {
        let menuSize = Self.size(actions.count)
        let renderedHeight = max(
            88,
            min(menuSize.height, maximumHeight ?? menuSize.height)
        )
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 0) {
                ForEach(Array(actions.enumerated()), id: \.element.id) {
                    index, action in
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        onPick(action)
                    } label: {
                        menuRow(action)
                    }
                    .buttonStyle(MsgMenuRowPressStyle())
                    if index < actions.count - 1 {
                        Rectangle()
                            .fill(
                                Color.primary.opacity(
                                    scheme == .dark ? 0.11 : 0.075
                                )
                            )
                            .frame(height: 0.5)
                            .padding(.leading, 48)
                    }
                }
            }
            .padding(.vertical, Self.padV)
        }
        .frame(width: menuSize.width, height: renderedHeight)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                ),
                interactive: false,
                showsEdge: true,
                clear: false,
                tint: trayTint
            )
        }
        .clipShape(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(
                    Color.white.opacity(scheme == .dark ? 0.14 : 0.46),
                    lineWidth: 0.6
                )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.28 : 0.15),
            radius: 24,
            x: 0,
            y: 12
        )
        .accessibilityElement(children: .contain)
    }

    private func menuRow(_ action: MsgAction) -> some View {
        HStack(spacing: 12) {
            Image(systemName: action.icon)
                .font(.system(size: 16.5, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(accent(for: action))
                .frame(width: 24, height: 24)
            Text(Tr(action.label))
                .font(systemTextFont(
                    16,
                    .regular,
                    relativeTo: .body
                ))
                .foregroundStyle(
                    action.danger
                        ? Color(hexString: "#E6534D")
                        : ink
                )
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(
            width: MsgMenuBox.itemW,
            height: MsgMenuBox.itemH
        )
        .contentShape(Rectangle())
    }

    private func accent(for action: MsgAction) -> Color {
        if action.danger { return Color(hexString: "#E6534D") }
        switch action.key {
        case "replay", "reedit":
            return Color(uiColor: .systemBlue)
        case "react":
            return Color(hex: 0xFF4D7A)
        case "translate", "speak", "asr":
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

private struct MsgMenuRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                Color.primary.opacity(configuration.isPressed ? 0.07 : 0)
            )
            .brightness(configuration.isPressed ? 0.06 : 0)
            .animation(
                .easeOut(duration: 0.10),
                value: configuration.isPressed
            )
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

private struct ForwardPickerSection: Identifiable {
    let letter: String
    let chats: [Chat]
    var id: String { letter }
}

private struct ForwardPickerDirectory {
    let sections: [ForwardPickerSection]

    static func build(chats: [Chat], keyword: String) -> Self {
        let query = keyword.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        var seen = Set<String>()
        seen.reserveCapacity(chats.count)
        var rows: [Chat] = []
        rows.reserveCapacity(chats.count)
        for chat in chats {
            guard seen.insert(chat.id).inserted else { continue }
            if !query.isEmpty {
                let nameMatches = chat.name.localizedCaseInsensitiveContains(
                    query
                )
                let previewMatches = (chat.lastMessage?.preview ?? "")
                    .localizedCaseInsensitiveContains(query)
                guard nameMatches || previewMatches else { continue }
            }
            rows.append(chat)
        }
        rows.sort { left, right in
            let order = left.name.localizedCompare(right.name)
            if order == .orderedSame {
                return left.id < right.id
            }
            return order == .orderedAscending
        }

        var order: [String] = []
        var grouped: [String: [Chat]] = [:]
        grouped.reserveCapacity(28)
        for chat in rows {
            let letter = pinyinInitial(chat.name)
            if grouped[letter] == nil {
                order.append(letter)
            }
            grouped[letter, default: []].append(chat)
        }
        order.sort {
            if $0 == "#" { return false }
            if $1 == "#" { return true }
            return $0 < $1
        }
        return Self(
            sections: order.map {
                ForwardPickerSection(
                    letter: $0,
                    chats: grouped[$0] ?? []
                )
            }
        )
    }
}

struct ForwardPickerView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let items: [ForwardItem]
    var preserveDuplicates: Bool = false
    var onSent: () -> Void

    init(items: [ForwardItem],
         preserveDuplicates: Bool = false,
         onSent: @escaping () -> Void) {
        self.items = items
        self.preserveDuplicates = preserveDuplicates
        self.onSent = onSent
    }

    @State private var keyword = ""
    @State private var sending = false
    @State private var picked: Set<String> = []
    @State private var pickedOrder: [String] = []
    @State private var sections: [ForwardPickerSection] = []
    @State private var directoryReady = false
    @State private var activeLetter: String?
    @State private var bubbleLetter: String?
    @State private var bubbleTask: Task<Void, Never>?

    private var selectedChats: [Chat] {
        var seen = Set<String>()
        return app.chats.filter {
            picked.contains($0.id) && seen.insert($0.id).inserted
        }
    }

    private var uniqueItems: [ForwardItem] {
        if preserveDuplicates { return items }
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
    private var pageChrome: Color { C.chrome }
    private var searchFill: Color { C.fieldBg }
    private var pageRule: Color { C.hairline }
    private var trimmedKeyword: String {
        keyword.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private var showsDirectoryIndex: Bool {
        directoryReady && trimmedKeyword.isEmpty && !sections.isEmpty
    }
    private var listLeadingInset: CGFloat {
        max(16, L.safeLeft + 16)
    }
    private var listTrailingInset: CGFloat {
        max(16, L.safeRight + 16) + (showsDirectoryIndex ? 42 : 0)
    }

    var body: some View {
        VStack(spacing: 0) {
            pickerTopBar

            pickerSearch
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, selectedChats.isEmpty ? 10 : 8)
                .background(Color.clear)

            if !selectedChats.isEmpty {
                selectedChatsStrip
            }

            ScrollViewReader { proxy in
                ZStack(alignment: .trailing) {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(
                            alignment: .leading,
                            spacing: 0,
                            pinnedViews: [.sectionHeaders]
                        ) {
                            if !directoryReady {
                                ProgressView()
                                    .controlSize(.small)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 160)
                            } else if sections.isEmpty {
                                pickerEmptyState
                            } else {
                                ForEach(sections) { section in
                                    Section {
                                        VStack(spacing: 0) {
                                            ForEach(
                                                Array(
                                                    section.chats.enumerated()
                                                ),
                                                id: \.element.id
                                            ) { index, chat in
                                                Button {
                                                    toggle(chat.id)
                                                } label: {
                                                    chatRow(
                                                        chat,
                                                        showsDivider:
                                                            index
                                                            < section.chats.count
                                                                - 1
                                                    )
                                                }
                                                .buttonStyle(MenuPressStyle())
                                                .accessibilityAddTraits(
                                                    picked.contains(chat.id)
                                                        ? .isSelected : []
                                                )
                                            }
                                        }
                                        .shareGroupedSurface()
                                        .padding(.leading, listLeadingInset)
                                        .padding(.trailing, listTrailingInset)
                                        .padding(.bottom, 10)
                                    } header: {
                                        pickerSectionHeader(section.letter)
                                    }
                                }
                            }

                            Color.clear
                                .frame(
                                    height: max(24, L.safeBottom + 14)
                                )
                        }
                    }
                    .scrollDismissesKeyboard(.interactively)

                    if showsDirectoryIndex {
                        ContactIndexBar(
                            available: Set(sections.map(\.letter)),
                            onPick: { letter in
                                activeLetter = letter
                                jumpToForwardSection(letter, proxy: proxy)
                                showIndexBubble(letter)
                            },
                            onSearch: {},
                            onHighlight: { letter in
                                activeLetter = letter
                            }
                        )
                        .padding(.trailing, L.safeRight)
                        .frame(
                            maxHeight: .infinity,
                            alignment: .center
                        )
                    }

                    if let bubbleLetter {
                        LetterBubble(letter: bubbleLetter)
                            .frame(
                                maxWidth: .infinity,
                                maxHeight: .infinity,
                                alignment: .center
                            )
                            .offset(y: -34)
                    }
                }
            }
        }
        .background(pageCanvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .onAppear {
            rebuildDirectory()
        }
        .onChange(of: keyword) { _ in
            bubbleTask?.cancel()
            bubbleTask = nil
            activeLetter = nil
            bubbleLetter = nil
            rebuildDirectory()
        }
        .onChange(of: app.chats) { _ in
            rebuildDirectory()
        }
        .onDisappear {
            bubbleTask?.cancel()
            bubbleTask = nil
        }
    }

    private var pickerTopBar: some View {
        ZStack {
            VStack(spacing: 1) {
                Text(Tr("转发"))
                    .font(systemTextFont(
                        17,
                        .semibold,
                        relativeTo: .headline
                    ))
                    .foregroundStyle(C.label)
                Text(contentSummary)
                    .font(systemTextFont(
                        11,
                        .medium,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.84)
            }
            .padding(.horizontal, 78)
            .accessibilityElement(children: .combine)

            HStack(spacing: 0) {
                Button { dismiss() } label: {
                    Text(Tr("取消"))
                        .font(systemTextFont(
                            16,
                            .regular,
                            relativeTo: .body
                        ))
                        .foregroundStyle(Color(uiColor: .systemBlue))
                        .frame(minWidth: 54, minHeight: 36, alignment: .leading)
                }
                .buttonStyle(XDesignPressStyle(scale: 0.96))

                Spacer(minLength: 0)

                Button {
                    sendSelected()
                } label: {
                    Group {
                        if sending {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.white)
                        } else {
                            Text(picked.isEmpty
                                 ? Tr("发送")
                                 : Tr("发送") + "(\(picked.count))")
                                .font(systemTextFont(
                                    16,
                                    .semibold,
                                    relativeTo: .body
                                ))
                                .foregroundStyle(
                                    picked.isEmpty
                                        ? C.subLabel
                                        : Color.white
                                )
                                .padding(.horizontal, picked.isEmpty ? 0 : 12)
                        }
                    }
                    .frame(minWidth: 54, minHeight: 36, alignment: .trailing)
                    .background {
                        if !picked.isEmpty || sending {
                            Capsule(style: .continuous)
                                .fill(
                                    CheckmarkVisual.blue.opacity(
                                        sending ? 0.72 : 1
                                    )
                                )
                        }
                    }
                }
                .buttonStyle(XDesignPressStyle(scale: 0.96))
                .disabled(picked.isEmpty || sending)
            }
            .padding(.horizontal, 14)
        }
        .frame(height: 54)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Rectangle()),
                interactive: false,
                showsEdge: false,
                tint: scheme == .dark
                    ? Color.black.opacity(0.24)
                    : nil
            )
            .ignoresSafeArea(edges: .top)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(pageRule.opacity(0.55))
                .frame(height: 0.5)
        }
    }

    private var pickerSearch: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(C.subLabel)
            TextField(Tr("搜索"), text: $keyword)
                .font(systemTextFont(
                    15,
                    .regular,
                    relativeTo: .body
                ))
                .foregroundColor(C.label)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !keyword.isEmpty {
                Button {
                    keyword = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(C.subLabel.opacity(0.72))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("清除"))
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background(
            Capsule(style: .continuous)
                .fill(searchFill)
        )
        .overlay {
            Capsule(style: .continuous)
                .stroke(pageRule.opacity(0.52), lineWidth: 0.5)
        }
    }

    private var selectedChatsStrip: some View {
        let visible = Array(selectedChats.prefix(24))
        return VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(CheckmarkVisual.blue)
                Text(String(
                    format: Tr("已选择 %d 个聊天"),
                    selectedChats.count
                ))
                    .font(systemTextFont(
                        12.5,
                        .semibold,
                        relativeTo: .footnote
                    ))
                    .foregroundColor(C.subLabel)
                Spacer(minLength: 0)
                Button {
                    withAnimation(
                        reduceMotion ? nil : .easeOut(duration: 0.18)
                    ) {
                        picked.removeAll()
                        pickedOrder.removeAll()
                    }
                } label: {
                    Text(Tr("清除"))
                        .font(systemTextFont(
                            12.5,
                            .semibold,
                            relativeTo: .footnote
                        ))
                        .foregroundStyle(CheckmarkVisual.blue)
                        .padding(.horizontal, 9)
                        .frame(height: 28)
                        .background(
                            Capsule().fill(
                                CheckmarkVisual.blue.opacity(0.10)
                            )
                        )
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
                                pickerAvatar(chat, size: 28)
                                Text(chat.name)
                                    .font(systemTextFont(
                                        13,
                                        .medium,
                                        relativeTo: .subheadline
                                    ))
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
                                    C.fieldBg
                                )
                            )
                            .overlay {
                                Capsule().stroke(
                                    pageRule.opacity(0.55),
                                    lineWidth: 0.5
                                )
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    if selectedChats.count > visible.count {
                        Text("+\(selectedChats.count - visible.count)")
                            .font(systemTextFont(
                                12.5,
                                .semibold,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(CheckmarkVisual.blue)
                            .padding(.horizontal, 12)
                            .frame(height: 38)
                            .background(
                                CheckmarkVisual.blue.opacity(0.10),
                                in: Capsule()
                            )
                    }
                }
            }
        }
        .padding(10)
        .shareGroupedSurface()
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private func pickerSectionHeader(_ letter: String) -> some View {
        HStack(spacing: 0) {
            Text(letter)
                .font(systemTextFont(
                    12.5,
                    .semibold,
                    relativeTo: .footnote
                ))
                .tracking(0.35)
                .foregroundStyle(
                    activeLetter == letter ? Color.white : C.subLabel
                )
                .frame(width: 26, height: 22)
                .background {
                    if activeLetter == letter {
                        Capsule(style: .continuous)
                            .fill(CheckmarkVisual.blue)
                    }
                }
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
        }
        .padding(.leading, listLeadingInset + 2)
        .padding(.trailing, listTrailingInset + 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 30)
        .background(pageCanvas)
        .id("forward-letter-\(letter)")
    }

    private var pickerEmptyState: some View {
        VStack(spacing: 9) {
            Image(systemName: "person.2.slash")
                .font(.system(size: 22, weight: .regular))
                .foregroundStyle(C.subLabel.opacity(0.82))
                .frame(width: 48, height: 48)
                .background(
                    Circle().fill(C.fieldBg.opacity(0.72))
                )
            Text(trimmedKeyword.isEmpty
                 ? Tr("暂无可用会话")
                 : Tr("没有找到匹配的会话"))
                .font(systemTextFont(
                    15,
                    .semibold,
                    relativeTo: .body
                ))
                .foregroundColor(C.label)
            if !trimmedKeyword.isEmpty {
                Text(Tr("试试会话名称或消息内容"))
                    .font(systemTextFont(
                        12.5,
                        .regular,
                        relativeTo: .footnote
                    ))
                    .foregroundColor(C.subLabel)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 54)
        .padding(.bottom, 40)
    }

    private func chatRow(
        _ chat: Chat,
        showsDivider: Bool = true
    ) -> some View {
        let selected = picked.contains(chat.id)
        return HStack(spacing: 0) {
            pickerAvatar(chat, size: 42)
                .padding(.leading, 14)

            VStack(alignment: .leading, spacing: 2) {
                Text(chat.name)
                    .font(systemTextFont(
                        16,
                        .medium,
                        relativeTo: .body
                    ))
                    .foregroundColor(C.label)
                    .lineLimit(1)
                    .layoutPriority(1)
                Text(subtitle(for: chat))
                    .font(systemTextFont(
                        12.5,
                        .regular,
                        relativeTo: .footnote
                    ))
                    .foregroundColor(C.subLabel)
                    .lineLimit(1)
            }
            .padding(.leading, 12)
            .padding(.trailing, 10)

            Spacer(minLength: 8)

            SelectionCheck(
                selected: selected,
                size: 22,
                tint: CheckmarkVisual.blue,
                idleInk: C.subLabel
            )
            .padding(.trailing, 14)
        }
        .frame(height: 62)
        .background {
            if selected {
                CheckmarkVisual.blue.opacity(
                    scheme == .dark ? 0.115 : 0.055
                )
            }
        }
        .overlay(alignment: .bottom) {
            if showsDivider {
                Rectangle()
                    .fill(pageRule.opacity(0.72))
                    .frame(height: 0.5)
                    .padding(.leading, 70)
            }
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func pickerAvatar(_ chat: Chat, size: CGFloat) -> some View {
        let raw = (chat.avatar ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let group = isGroup(chat)
        Group {
            if group && (raw.isEmpty || raw.contains("/uploads/group-")) {
                GroupAvatarMosaic(
                    chatId: chat.id,
                    memberIds: chat.memberIds ?? [],
                    size: size,
                    radius: size / 2,
                    sphereIntensity: 0
                )
            } else {
                Avatar(
                    path: raw,
                    size: size,
                    radius: size / 2,
                    circle: true,
                    group: group,
                    fallbackName: chat.name
                )
            }
        }
        .overlay {
            Circle()
                .strokeBorder(
                    Color.primary.opacity(
                        scheme == .dark ? 0.10 : 0.055
                    ),
                    lineWidth: 0.5
                )
        }
    }

    private func toggle(_ id: String) {
        SystemHaptics.selection()
        withAnimation(
            reduceMotion ? nil : .easeOut(duration: 0.14)
        ) {
            if picked.contains(id) {
                picked.remove(id)
                pickedOrder.removeAll { $0 == id }
            } else {
                picked.insert(id)
                pickedOrder.append(id)
            }
        }
    }

    private func isGroup(_ chat: Chat) -> Bool {
        chat.type == "group" || (chat.memberCount ?? 0) > 2
    }

    private func subtitle(for chat: Chat) -> String {
        if isGroup(chat) {
            if let count = chat.memberCount, count > 0 {
                return "\(Tr("群聊")) · \(count)\(Tr("人"))"
            }
            return Tr("群聊")
        }
        let preview = (chat.lastMessage?.preview ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !preview.isEmpty { return preview }
        return Tr("联系人")
    }

    private func rebuildDirectory() {
        sections = ForwardPickerDirectory.build(
            chats: app.chats,
            keyword: keyword
        ).sections
        directoryReady = true
    }

    private func jumpToForwardSection(
        _ letter: String,
        proxy: ScrollViewProxy
    ) {
        guard sections.contains(where: { $0.letter == letter }) else {
            return
        }
        proxy.scrollTo("forward-letter-\(letter)", anchor: .top)
    }

    private func showIndexBubble(_ letter: String) {
        bubbleLetter = letter
        bubbleTask?.cancel()
        bubbleTask = Task {
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            bubbleLetter = nil
            activeLetter = nil
        }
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
        let firstTargetId =
            pickedOrder.first(where: { picked.contains($0) })
            ?? targets.first?.id
            ?? ""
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
            for plan in plans {
                guard let chat = app.chats.first(where: {
                    $0.id == plan.chatId
                }) else { continue }
                for item in plan.payloads {
                    app.previewOutgoingMessage(
                        chat,
                        clientId: item.clientId,
                        kind: item.kind,
                        content: item.content
                    )
                }
            }
            if !firstTargetId.isEmpty {
                if let userId = app.me?.id, !userId.isEmpty {
                    ConversationRowOrderStore.shared.bind(
                        userId: userId
                    )
                    ConversationRowOrderStore.shared.promoteToFront(
                        firstTargetId
                    )
                }
                Task { @MainActor [app] in
                    try? await Task.sleep(
                        nanoseconds: 260_000_000
                    )
                    guard !Task.isCancelled,
                          let target = app.chats.first(where: {
                              $0.id == firstTargetId
                          }) else { return }
                    app.presentChatAfterCardDismissal(target)
                }
            }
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
    var busy: Bool = false
    var canForward: Bool = true
    var canSave: Bool = false
    var canReport: Bool = false
    var onForward: () -> Void
    var onForwardSeparately: () -> Void
    var onForwardMerged: () -> Void
    var onFavorite: () -> Void
    var onDelete: () -> Void
    var onCopy: () -> Void
    var onSave: () -> Void
    var onReport: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private var barWidth: CGFloat {
        min(344, max(288, L.width - 34))
    }

    var body: some View {
        NativeMultiSelectBar(
            count: count,
            busy: busy,
            canForward: canForward,
            canSave: canSave,
            canReport: canReport,
            dark: scheme == .dark,
            reduceTransparency: reduceTransparency,
            onForward: onForward,
            onForwardSeparately: onForwardSeparately,
            onForwardMerged: onForwardMerged,
            onFavorite: onFavorite,
            onDelete: onDelete,
            onCopy: onCopy,
            onSave: onSave,
            onReport: onReport
        )
        .frame(width: barWidth, height: 56)
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.bottom, max(14, L.safeBottom + 8))
        .accessibilityElement(children: .contain)
    }
}

private struct NativeMultiSelectBar: UIViewRepresentable {
    let count: Int
    let busy: Bool
    let canForward: Bool
    let canSave: Bool
    let canReport: Bool
    let dark: Bool
    let reduceTransparency: Bool
    let onForward: () -> Void
    let onForwardSeparately: () -> Void
    let onForwardMerged: () -> Void
    let onFavorite: () -> Void
    let onDelete: () -> Void
    let onCopy: () -> Void
    let onSave: () -> Void
    let onReport: () -> Void

    func makeUIView(context: Context) -> NativeMultiSelectBarView {
        let view = NativeMultiSelectBarView()
        apply(to: view)
        return view
    }

    func updateUIView(_ view: NativeMultiSelectBarView,
                      context: Context) {
        apply(to: view)
    }

    private func apply(to view: NativeMultiSelectBarView) {
        view.onForward = onForward
        view.onForwardSeparately = onForwardSeparately
        view.onForwardMerged = onForwardMerged
        view.onFavorite = onFavorite
        view.onDelete = onDelete
        view.onCopy = onCopy
        view.onSave = onSave
        view.onReport = onReport
        view.update(
            count: count,
            busy: busy,
            canForward: canForward,
            canSave: canSave,
            canReport: canReport,
            dark: dark,
            reduceTransparency: reduceTransparency
        )
    }
}

private final class NativeMultiSelectBarView: UIView {
    var onForward: (() -> Void)?
    var onForwardSeparately: (() -> Void)?
    var onForwardMerged: (() -> Void)?
    var onFavorite: (() -> Void)?
    var onDelete: (() -> Void)?
    var onCopy: (() -> Void)?
    var onSave: (() -> Void)?
    var onReport: (() -> Void)?

    private let glassView = UIVisualEffectView(effect: nil)
    private let countBadge = UIView()
    private let countGradient = CAGradientLayer()
    private let countLabel = UILabel()
    private let divider = UIView()
    private let stack = UIStackView()
    private let forwardButton = NativeMultiSelectButton(
        title: Tr("转发"),
        symbol: "arrowshape.turn.up.right"
    )
    private let favoriteButton = NativeMultiSelectButton(
        title: Tr("收藏"),
        symbol: "star"
    )
    private let deleteButton = NativeMultiSelectButton(
        title: Tr("删除"),
        symbol: "trash"
    )
    private let moreButton = NativeMultiSelectButton(
        title: Tr("更多"),
        symbol: "ellipsis"
    )
    private var selectedCount = 0
    private var lastDisplayedCount = -1
    private var countAnimator: UIViewPropertyAnimator?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowRadius = 18
        layer.shadowOffset = CGSize(width: 0, height: 8)

        glassView.isUserInteractionEnabled = false
        glassView.clipsToBounds = true
        glassView.layer.cornerCurve = .continuous
        glassView.layer.borderWidth = 0
        addSubview(glassView)

        countBadge.isUserInteractionEnabled = false
        countBadge.clipsToBounds = false
        countBadge.layer.cornerCurve = .continuous
        countBadge.layer.borderWidth = 0.8
        countBadge.layer.borderColor = UIColor.white
            .withAlphaComponent(0.42).cgColor
        countBadge.layer.shadowColor = UIColor(hex: 0x0A84FF).cgColor
        countBadge.layer.shadowOpacity = 0.30
        countBadge.layer.shadowRadius = 7
        countBadge.layer.shadowOffset = CGSize(width: 0, height: 3)
        countGradient.masksToBounds = true
        countGradient.colors = [
            UIColor(hex: 0x70DDFF).cgColor,
            UIColor(hex: 0x0A84FF).cgColor,
            UIColor(hex: 0x0059D8).cgColor
        ]
        countGradient.locations = [0, 0.48, 1]
        countGradient.startPoint = CGPoint(x: 0.15, y: 0)
        countGradient.endPoint = CGPoint(x: 0.85, y: 1)
        countBadge.layer.addSublayer(countGradient)
        countLabel.font = .monospacedDigitSystemFont(
            ofSize: 13.5,
            weight: .bold
        )
        countLabel.textColor = .white
        countLabel.textAlignment = .center
        countLabel.adjustsFontSizeToFitWidth = true
        countLabel.minimumScaleFactor = 0.68
        countBadge.addSubview(countLabel)
        addSubview(countBadge)

        divider.backgroundColor = UIColor.separator.withAlphaComponent(0.28)
        divider.layer.cornerRadius = 0.35
        addSubview(divider)

        stack.axis = .horizontal
        stack.alignment = .fill
        stack.distribution = .fillEqually
        stack.spacing = 0
        [forwardButton, favoriteButton, deleteButton, moreButton].forEach {
            stack.addArrangedSubview($0)
        }
        addSubview(stack)

        forwardButton.addAction(UIAction { [weak self] _ in
            self?.onForward?()
        }, for: .touchUpInside)
        favoriteButton.addAction(UIAction { [weak self] _ in
            self?.onFavorite?()
        }, for: .touchUpInside)
        deleteButton.addAction(UIAction { [weak self] _ in
            self?.onDelete?()
        }, for: .touchUpInside)
        moreButton.showsMenuAsPrimaryAction = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        glassView.frame = bounds
        glassView.layer.cornerRadius = bounds.height / 2
        countBadge.frame = CGRect(
            x: 10,
            y: (bounds.height - 36) / 2,
            width: 36,
            height: 36
        )
        countBadge.layer.cornerRadius = 18
        countGradient.frame = countBadge.bounds
        countGradient.cornerRadius = 18
        countBadge.layer.shadowPath = UIBezierPath(
            ovalIn: countBadge.bounds
        ).cgPath
        countLabel.frame = countBadge.bounds
        divider.frame = CGRect(
            x: 55,
            y: (bounds.height - 22) / 2,
            width: 0.7,
            height: 22
        )
        stack.frame = CGRect(
            x: 60,
            y: 4,
            width: max(1, bounds.width - 66),
            height: bounds.height - 8
        )
        layer.shadowPath = UIBezierPath(
            roundedRect: bounds,
            cornerRadius: bounds.height / 2
        ).cgPath
    }

    func update(count: Int,
                busy: Bool,
                canForward: Bool,
                canSave: Bool,
                canReport: Bool,
                dark: Bool,
                reduceTransparency: Bool) {
        selectedCount = count
        countLabel.text = count > 99 ? "99+" : "\(max(0, count))"
        countBadge.alpha = count > 0 ? 1 : 0.52
        let enabled = count > 0 && !busy
        let ink = dark
            ? UIColor(hex: 0xEDEDED)
            : UIColor(hex: 0x1A1A1A)
        let danger = UIColor(hex: 0xFF453A)
        divider.backgroundColor = (dark
            ? UIColor.white.withAlphaComponent(0.14)
            : UIColor.black.withAlphaComponent(0.10))
        if lastDisplayedCount >= 0,
           lastDisplayedCount != count,
           !UIAccessibility.isReduceMotionEnabled {
            countAnimator?.stopAnimation(true)
            countBadge.transform = CGAffineTransform(
                scaleX: 0.82,
                y: 0.82
            )
            let animator = UIViewPropertyAnimator(
                duration: 0.34,
                timingParameters: UISpringTimingParameters(
                    dampingRatio: 0.68,
                    initialVelocity: CGVector(dx: 0, dy: 0.36)
                )
            )
            animator.addAnimations {
                self.countBadge.transform = .identity
            }
            animator.addCompletion { [weak self] _ in
                self?.countAnimator = nil
            }
            countAnimator = animator
            animator.startAnimation()
        } else {
            countAnimator?.stopAnimation(true)
            countAnimator = nil
            countBadge.transform = .identity
        }
        lastDisplayedCount = count
        forwardButton.isEnabled = enabled && canForward
        favoriteButton.isEnabled = enabled
        deleteButton.isEnabled = enabled
        moreButton.isEnabled = enabled
        forwardButton.setBaseColor(ink)
        favoriteButton.setBaseColor(ink)
        deleteButton.setBaseColor(danger)
        moreButton.setBaseColor(ink)
        rebuildMenu(
            canForward: canForward && enabled,
            canSave: canSave,
            canReport: canReport,
            busy: busy
        )

        glassView.effect = reduceTransparency
            ? nil
            : nativeSystemGlassEffect(
                interactive: true,
                dark: dark,
                clear: true
            )
        glassView.overrideUserInterfaceStyle = dark ? .dark : .light
        glassView.backgroundColor = reduceTransparency
            ? (dark ? UIColor(hex: 0x1C1C1E) : .white)
            : .clear
        if #available(iOS 26.0, *) {
            glassView.layer.borderWidth = 0
        } else {
            glassView.layer.borderWidth = 0.6
            glassView.layer.borderColor = (dark
                ? UIColor.white.withAlphaComponent(0.15)
                : UIColor.black.withAlphaComponent(0.07)).cgColor
        }
        layer.shadowOpacity = dark ? 0.34 : 0.16
    }

    private func rebuildMenu(canForward: Bool,
                             canSave: Bool,
                             canReport: Bool,
                             busy: Bool) {
        guard !busy, selectedCount > 0 else {
            moreButton.menu = nil
            moreButton.showsMenuAsPrimaryAction = false
            return
        }
        var actions: [UIAction] = []
        if canForward, selectedCount > 1 {
            actions.append(UIAction(
                title: Tr("逐条转发"),
                image: UIImage(systemName: "arrowshape.turn.up.right")
            ) { [weak self] _ in
                self?.onForwardSeparately?()
            })
            actions.append(UIAction(
                title: Tr("合并转发"),
                image: UIImage(systemName: "bubble.left.and.bubble.right")
            ) { [weak self] _ in
                self?.onForwardMerged?()
            })
        }
        actions.append(UIAction(
            title: Tr("复制"),
            image: UIImage(systemName: "doc.on.doc")
        ) { [weak self] _ in
            self?.onCopy?()
        })
        if canSave {
            actions.append(UIAction(
                title: Tr("保存到手机"),
                image: UIImage(systemName: "square.and.arrow.down")
            ) { [weak self] _ in
                self?.onSave?()
            })
        }
        if canReport {
            actions.append(UIAction(
                title: Tr("举报"),
                image: UIImage(systemName: "exclamationmark.bubble")
            ) { [weak self] _ in
                self?.onReport?()
            })
        }
        moreButton.menu = UIMenu(children: actions)
        moreButton.showsMenuAsPrimaryAction = !actions.isEmpty
    }
}

private final class NativeMultiSelectButton: UIButton {
    private var baseColor: UIColor = .label

    init(title: String, symbol: String) {
        super.init(frame: .zero)
        var config = UIButton.Configuration.plain()
        config.title = title
        config.image = UIImage(
            systemName: symbol,
            withConfiguration: UIImage.SymbolConfiguration(
                pointSize: 18,
                weight: .semibold
            )
        )
        config.imagePlacement = .top
        config.imagePadding = 3.5
        config.titleAlignment = .center
        config.contentInsets = NSDirectionalEdgeInsets(
            top: 5,
            leading: 0,
            bottom: 4,
            trailing: 0
        )
        config.titleTextAttributesTransformer =
            UIConfigurationTextAttributesTransformer { incoming in
                var outgoing = incoming
                outgoing.font = UIFont.systemFont(
                    ofSize: 10.5,
                    weight: .semibold
                )
                return outgoing
            }
        configuration = config
        accessibilityLabel = title
        accessibilityTraits = .button
        updatePressFeedback(animated: false)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet { updatePressFeedback() }
    }

    override var isEnabled: Bool {
        didSet { updatePressFeedback() }
    }

    func setBaseColor(_ color: UIColor) {
        baseColor = color
        updatePressFeedback(animated: false)
    }

    private func updatePressFeedback(animated: Bool = true) {
        var config = configuration ?? .plain()
        config.baseForegroundColor = baseColor.withAlphaComponent(
            isEnabled ? (isHighlighted ? 0.58 : 1) : 0.42
        )
        config.background.backgroundColor = isHighlighted && isEnabled
            ? baseColor.withAlphaComponent(0.10)
            : .clear
        config.background.cornerRadius = 20
        configuration = config

        let changes = {
            self.transform = self.isHighlighted && self.isEnabled
                ? CGAffineTransform(scaleX: 0.93, y: 0.93)
                : .identity
            self.alpha = self.isEnabled ? 1 : 0.62
        }
        if animated {
            if UIAccessibility.isReduceMotionEnabled {
                UIView.performWithoutAnimation(changes)
            } else {
                transform = .identity
                let timing = UISpringTimingParameters(
                    dampingRatio: isHighlighted ? 0.70 : 0.84,
                    initialVelocity: CGVector(
                        dx: 0,
                        dy: isHighlighted ? 0.34 : 0.18
                    )
                )
                let animator = UIViewPropertyAnimator(
                    duration: isHighlighted ? 0.18 : 0.32,
                    timingParameters: timing
                )
                animator.addAnimations(changes)
                animator.startAnimation()
            }
        } else {
            changes()
        }
    }
}

struct NativeMessageDropTarget: UIViewRepresentable {
    let count: Int
    let active: Bool
    let targeted: Bool
    let onTargetedChange: (Bool) -> Void
    let onDrop: ([String]) -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func makeUIView(context: Context) -> NativeMessageDropTargetView {
        let view = NativeMessageDropTargetView()
        view.onTargetedChange = onTargetedChange
        view.onDrop = onDrop
        view.update(
            count: count,
            active: active,
            targeted: targeted,
            dark: scheme == .dark,
            reduceTransparency: reduceTransparency
        )
        return view
    }

    func updateUIView(_ view: NativeMessageDropTargetView,
                      context: Context) {
        view.onTargetedChange = onTargetedChange
        view.onDrop = onDrop
        view.update(
            count: count,
            active: active,
            targeted: targeted,
            dark: scheme == .dark,
            reduceTransparency: reduceTransparency
        )
    }
}

final class NativeMessageDropTargetView: UIView, UIDropInteractionDelegate {
    static let interactionSide: CGFloat = 96
    private static let visualDiameter: CGFloat = 78
    private static let badgeSide: CGFloat = 24

    var onTargetedChange: ((Bool) -> Void)?
    var onDrop: (([String]) -> Void)?

    private let visualGroup = UIView()
    private let glassView = UIVisualEffectView(effect: nil)
    private let tintView = UIView()
    private let iconView = UIImageView()
    private let countLabel = UILabel()
    private var appliedDark: Bool?
    private var appliedReduceTransparency: Bool?
    private var isTargeted = false
    private var appliedTargeted: Bool?

    init() {
        super.init(frame: CGRect(
            x: 0,
            y: 0,
            width: Self.interactionSide,
            height: Self.interactionSide
        ))
        backgroundColor = .clear
        isUserInteractionEnabled = true
        isAccessibilityElement = true
        accessibilityLabel = Tr("删除所选消息")
        accessibilityHint = Tr("松手删除")
        accessibilityTraits = .button

        visualGroup.isUserInteractionEnabled = false
        visualGroup.backgroundColor = .clear
        visualGroup.layer.shadowColor = UIColor.black.cgColor
        visualGroup.layer.shadowOpacity = 0.24
        visualGroup.layer.shadowRadius = 16
        visualGroup.layer.shadowOffset = CGSize(width: 0, height: 9)
        addSubview(visualGroup)

        glassView.isUserInteractionEnabled = false
        glassView.clipsToBounds = true
        glassView.layer.cornerCurve = .continuous
        visualGroup.addSubview(glassView)

        tintView.isUserInteractionEnabled = false
        tintView.backgroundColor = UIColor(hex: 0xF23B33).withAlphaComponent(0.36)
        glassView.contentView.addSubview(tintView)

        iconView.isUserInteractionEnabled = false
        iconView.contentMode = .scaleAspectFit
        iconView.tintColor = .white
        iconView.layer.shadowColor = UIColor.black.cgColor
        iconView.layer.shadowOpacity = 0.18
        iconView.layer.shadowRadius = 3
        iconView.layer.shadowOffset = CGSize(width: 0, height: 1.5)
        glassView.contentView.addSubview(iconView)

        countLabel.isHidden = true
        countLabel.font = .monospacedDigitSystemFont(ofSize: 11.5, weight: .bold)
        countLabel.adjustsFontSizeToFitWidth = true
        countLabel.minimumScaleFactor = 0.72
        countLabel.textColor = .white
        countLabel.textAlignment = .center
        countLabel.backgroundColor = UIColor(hex: 0xA81E19)
        countLabel.layer.cornerRadius = Self.badgeSide / 2
        countLabel.layer.cornerCurve = .continuous
        countLabel.layer.borderWidth = 1.2
        countLabel.layer.borderColor = UIColor.white.withAlphaComponent(0.78).cgColor
        countLabel.clipsToBounds = true
        visualGroup.addSubview(countLabel)

        addInteraction(UIDropInteraction(delegate: self))
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let side = min(
            Self.visualDiameter,
            max(1, min(bounds.width, bounds.height) - 18)
        )
        let origin = CGPoint(
            x: (bounds.width - side) / 2,
            y: (bounds.height - side) / 2
        )
        visualGroup.transform = .identity
        visualGroup.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        visualGroup.center = CGPoint(
            x: origin.x + side / 2,
            y: origin.y + side / 2
        )
        glassView.frame = visualGroup.bounds
        glassView.layer.cornerRadius = side / 2
        tintView.frame = glassView.contentView.bounds
        let iconSide = side * 0.40
        iconView.frame = CGRect(
            x: (side - iconSide) / 2,
            y: (side - iconSide) / 2,
            width: iconSide,
            height: iconSide
        )
        countLabel.frame = CGRect(
            x: side - Self.badgeSide + 1,
            y: -2,
            width: Self.badgeSide,
            height: Self.badgeSide
        )
        visualGroup.layer.shadowPath = UIBezierPath(
            ovalIn: visualGroup.bounds
        ).cgPath
        applyTargetVisuals()
    }

    func update(count: Int,
                active: Bool,
                targeted: Bool,
                dark: Bool,
                reduceTransparency: Bool) {
        isUserInteractionEnabled = active
        accessibilityElementsHidden = !active
        let safeCount = max(0, count)
        countLabel.text = safeCount > 99
            ? "99+"
            : (safeCount > 1 ? "\(safeCount)" : nil)
        countLabel.isHidden = safeCount <= 1

        if appliedDark != dark
            || appliedReduceTransparency != reduceTransparency {
            appliedDark = dark
            appliedReduceTransparency = reduceTransparency
            overrideUserInterfaceStyle = dark ? .dark : .light
            glassView.overrideUserInterfaceStyle = dark ? .dark : .light
            glassView.effect = reduceTransparency
                ? nil
                : nativeSystemGlassEffect(
                    interactive: false,
                    dark: dark,
                    clear: true
                )
            glassView.backgroundColor = reduceTransparency
                ? UIColor(hex: 0xCF2F28)
                : .clear
            if #available(iOS 26.0, *) {
                glassView.layer.borderWidth = 0
            } else {
                glassView.layer.borderWidth = 0.6
            }
            setNeedsLayout()
        }
        setTargeted(targeted, notify: false)
    }

    private func setTargeted(_ targeted: Bool, notify: Bool) {
        let changed = appliedTargeted != targeted
        appliedTargeted = targeted
        isTargeted = targeted
        guard changed else { return }
        if !UIAccessibility.isReduceMotionEnabled {
            UIView.animate(
                withDuration: 0.30,
                delay: 0,
                usingSpringWithDamping: 0.66,
                initialSpringVelocity: 0.55,
                options: [
                    .allowUserInteraction,
                    .beginFromCurrentState
                ]
            ) {
                self.applyTargetVisuals()
            }
        } else {
            applyTargetVisuals()
        }
        guard notify else { return }
        if targeted { SystemHaptics.light() }
        onTargetedChange?(targeted)
    }

    private func applyTargetVisuals() {
        let scale: CGFloat = isTargeted ? 1.10 : 1.0
        visualGroup.transform = CGAffineTransform(scaleX: scale, y: scale)
        tintView.backgroundColor = UIColor(hex: 0xFF453A).withAlphaComponent(
            isTargeted ? 0.58 : 0.36
        )
        if #available(iOS 26.0, *) {
            glassView.layer.borderWidth = 0
        } else {
            glassView.layer.borderColor = UIColor.white.withAlphaComponent(
                isTargeted ? 0.56 : 0.24
            ).cgColor
        }
        let configuration = UIImage.SymbolConfiguration(
            pointSize: 28.5,
            weight: .semibold
        )
        iconView.image = UIImage(
            systemName: isTargeted ? "trash.fill" : "trash",
            withConfiguration: configuration
        )
    }

    private func messageIDs(in session: UIDropSession) -> [String] {
        session.items.flatMap { item -> [String] in
            if let ids = item.localObject as? [String] { return ids }
            if let id = item.localObject as? String { return [id] }
            return []
        }
    }

    func dropInteraction(_ interaction: UIDropInteraction,
                         canHandle session: UIDropSession) -> Bool {
        guard session.localDragSession != nil else { return false }
        return session.items.contains {
            ($0.localObject as? [String])?.isEmpty == false
                || $0.localObject is String
        }
    }

    func dropInteraction(
        _ interaction: UIDropInteraction,
        sessionDidUpdate session: UIDropSession
    ) -> UIDropProposal {
        guard session.localDragSession != nil,
              bounds.contains(session.location(in: self)) else {
            setTargeted(false, notify: true)
            return UIDropProposal(operation: .forbidden)
        }
        setTargeted(true, notify: true)
        return UIDropProposal(operation: .move)
    }

    func dropInteraction(_ interaction: UIDropInteraction,
                         sessionDidExit session: UIDropSession) {
        setTargeted(false, notify: true)
    }

    func dropInteraction(_ interaction: UIDropInteraction,
                         performDrop session: UIDropSession) {
        let ids = messageIDs(in: session)
        setTargeted(false, notify: true)
        guard !ids.isEmpty else { return }
        onDrop?(ids)
    }

    func dropInteraction(_ interaction: UIDropInteraction,
                         sessionDidEnd session: UIDropSession) {
        setTargeted(false, notify: true)
    }
}
