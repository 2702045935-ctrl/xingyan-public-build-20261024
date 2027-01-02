import SwiftUI
import UIKit
import Darwin
import XingyanMusicFeature

func normalizedConversationLine(_ input: String, limit: Int = 96) -> String {
    let collapsed = input
        .split(whereSeparator: { $0.isWhitespace })
        .joined(separator: " ")
    guard limit > 0 else { return collapsed }
    return String(collapsed.prefix(limit))
}

private enum ChatListVisual {
    static var rowHeight: CGFloat { NativeChatRowMetrics.rowHeight }
    static var rowLeading: CGFloat { NativeChatRowMetrics.rowLeading }
    static let headerLeading: CGFloat = 12
    static var trailing: CGFloat { NativeChatRowMetrics.rowTrailing }
    static var minimumTimeWidth: CGFloat { NativeChatRowMetrics.timeRailWidth }
    static var avatarSize: CGFloat { NativeChatRowMetrics.avatarSize }
    static var avatarGap: CGFloat { NativeChatRowMetrics.avatarGap }
    static var dividerLeading: CGFloat { NativeChatRowMetrics.dividerLeading }
    static var previewFontSize: CGFloat { NativeChatRowMetrics.previewFontSize }

    static let ink = Color.dyn(0x000000, 0xF2F2F4)
    static let iconInk = Color.dyn(0x3C3C43, 0xAEAEB2)
    static let utilityIconInk = Color.dyn(0x8E8E93, 0x8E8E93)
    static let previewInk = Color.dyn(0x8E8E93, 0x9C9CA1)
    static let conversationPreviewInk = Color.dyn(0x8E8E93, 0x9C9CA1)
    static let previewAccentInk = Color.dyn(0x007AFF, 0xFA5151)
    static let timeInk = Color.dyn(0x8E8E93, 0x4D4D50)
    static let rule = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(hex: 0x202022)
            : UIColor.separator
    })
    static let badgeRing = Color.dyn(0xFFFFFF, 0x000000)
    static let chipInk = Color.dyn(0x62666D, 0xAEAEB2)
    static let selectedChipFill = Color.dyn(0x17191C, 0x0A84FF)
    static let selectedChipInk = Color.dyn(0xFFFFFF, 0xFFFFFF)
}

/// SwiftUI conversation rows share the native row's optical grid:
/// one 50pt avatar column, one identity column, and a 52pt right metadata
/// rail whose first baseline is locked to the conversation title.
private struct ChatListTextColumn<Title: View, Subtitle: View, Meta: View>: View {
    let title: Title
    let subtitle: Subtitle
    let meta: Meta

    init(@ViewBuilder title: () -> Title,
         @ViewBuilder subtitle: () -> Subtitle,
         @ViewBuilder meta: () -> Meta) {
        self.title = title()
        self.subtitle = subtitle()
        self.meta = meta()
    }

    var body: some View {
        VStack(alignment: .leading,
               spacing: NativeChatRowMetrics.titlePreviewSpacing) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                HStack(alignment: .center, spacing: 5) {
                    title
                }
                Spacer(minLength: 8)
                meta
                    .layoutPriority(1)
            }
            subtitle
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private enum OfficialRowVisual {
    static let officialAvatar = LinearGradient(
        colors: [
            Color(hex: 0x23C789),
            Color(hex: 0x118D6A),
            Color(hex: 0x0A6655)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let weatherAvatar = LinearGradient(
        colors: [
            Color(hex: 0x64D2FF),
            Color(hex: 0x2E9BEC),
            Color(hex: 0x0A6FC2)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let weatherSun = Color(hex: 0xFFD60A)
    static let avatarRim = Color.white.opacity(0.18)
}

private struct XingyanMainStarTitle: View {
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x188BFF), Color(hex: 0x325DFF)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Ellipse()
                .stroke(Color.white.opacity(0.64), lineWidth: 0.8)
                .frame(width: size * 0.76, height: size * 0.29)
                .rotationEffect(.degrees(-18))

            Image(systemName: "sparkle")
                .font(.system(size: size * 0.48, weight: .bold))
                .foregroundStyle(.white)

            Circle()
                .stroke(Color.white.opacity(0.20), lineWidth: 0.8)
        }
        .frame(width: size, height: size)
        .shadow(color: Color(hex: 0x286DFF).opacity(0.22),
                radius: 5, y: 2)
    }
}

struct RowSwipeCatcher: UIViewRepresentable {

    var onTap: (CGPoint) -> Void

    var onBegan: () -> Void

    var onChanged: (CGFloat) -> Void

    var onEnded: (CGFloat, CGFloat) -> Void

    final class Coord: NSObject, UIGestureRecognizerDelegate {
        var onTap: (CGPoint) -> Void = { _ in }
        var onBegan: () -> Void = { }
        var onChanged: (CGFloat) -> Void = { _ in }
        var onEnded: (CGFloat, CGFloat) -> Void = { _, _ in }

        private var horizontal = false
        private weak var frozenScroll: UIScrollView?

        private func freezeEnclosingScroll(_ view: UIView?) {
            var candidate = view
            while let current = candidate {
                if let scroll = current as? UIScrollView {
                    scroll.isScrollEnabled = false
                    frozenScroll = scroll
                    return
                }
                candidate = current.superview
            }
        }

        private func restoreEnclosingScroll() {
            frozenScroll?.isScrollEnabled = true
            frozenScroll = nil
        }

        @objc func handlePan(_ g: UIPanGestureRecognizer) {
            let t = g.translation(in: g.view)
            switch g.state {
            case .began:
                horizontal = true
                freezeEnclosingScroll(g.view)
                onBegan()
            case .changed:
                guard horizontal else { return }
                onChanged(t.x)
            case .ended, .cancelled, .failed:
                if horizontal { onEnded(t.x, g.velocity(in: g.view).x) }
                restoreEnclosingScroll()
                horizontal = false
            default:
                break
            }
        }

        @objc func handleTap(_ g: UITapGestureRecognizer) {
            onTap(g.location(in: g.view))
        }

        func gestureRecognizer(_ g: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            // Tap and horizontal pan are mutually exclusive. Simultaneous
            // recognition made a short left swipe fire both callbacks, which
            // closed the actions and then opened the conversation.
            if g is UIPanGestureRecognizer, other is UITapGestureRecognizer { return false }
            if g is UITapGestureRecognizer, other is UIPanGestureRecognizer { return false }
            return true
        }

        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            guard let pan = g as? UIPanGestureRecognizer else { return true }
            let v = pan.velocity(in: pan.view)
            let t = pan.translation(in: pan.view)
            // 纵向滚动直接让给 UIScrollView。只有明确的横向意图才接管，
            // 避免每行在纵向滚动时继续逐帧判断侧滑。
            let byVelocity = abs(v.x) >= 64 && abs(v.x) >= abs(v.y) * 1.20
            let byTranslation = abs(t.x) >= 8 && abs(t.x) >= abs(t.y) * 1.25
            return byVelocity || byTranslation
        }
    }

    func makeCoordinator() -> Coord { Coord() }

    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        v.backgroundColor = .clear
        v.isUserInteractionEnabled = true

        let pan = UIPanGestureRecognizer(target: context.coordinator,
                                         action: #selector(Coord.handlePan(_:)))
        pan.delegate = context.coordinator
        pan.cancelsTouchesInView = true
        pan.delaysTouchesBegan = false
        pan.maximumNumberOfTouches = 1
        v.addGestureRecognizer(pan)

        let tap = UITapGestureRecognizer(target: context.coordinator,
                                         action: #selector(Coord.handleTap(_:)))
        tap.delegate = context.coordinator

        tap.cancelsTouchesInView = false
        tap.require(toFail: pan)
        v.addGestureRecognizer(tap)

        return v
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onTap = onTap
        context.coordinator.onBegan = onBegan
        context.coordinator.onChanged = onChanged
        context.coordinator.onEnded = onEnded
    }
}

private struct OfficialRowAdminEditor: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var subtitle: String
    @State private var saving = false
    private let nameKey: String
    private let subtitleKey: String
    private let screenTitle: String

    init(name: String, subtitle: String,
         nameKey: String, subtitleKey: String, screenTitle: String) {
        _name = State(initialValue: name)
        _subtitle = State(initialValue: subtitle)
        self.nameKey = nameKey
        self.subtitleKey = subtitleKey
        self.screenTitle = screenTitle
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(Tr("官方名称"), text: $name)
                    TextField(Tr("展示说明"), text: $subtitle, axis: .vertical)
                        .lineLimit(2...4)
                } header: {
                    Text(Tr("官方账号资料"))
                } footer: {
                    Text(Tr("名称和说明会显示在会话页的官方账号行。"))
                }
            }
            .navigationTitle(screenTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Tr("取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(saving ? Tr("保存中…") : Tr("保存")) {
                        save()
                    }
                    .disabled(saving || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func save() {
        guard !saving else { return }
        saving = true
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanSubtitle = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            let savedName = await API.shared.opsSetUIKey(nameKey, cleanName)
            let savedSubtitle = await API.shared.opsSetUIKey(subtitleKey, cleanSubtitle)
            if savedName && savedSubtitle {
                await app.refreshUI(force: true)
                app.show(Tr("官方账号已更新"))
                dismiss()
            } else {
                app.show(Tr("保存失败，请重试"))
            }
            saving = false
        }
    }
}

private struct XingyanPresenceDot: View {
    var body: some View {
        Circle()
            .fill(Color(uiColor: .systemGreen))
            .frame(width: 11, height: 11)
            .accessibilityHidden(true)
    }
}

@MainActor
private func wechatSmallGroupTitle(for chat: Chat,
                                   app: AppState) -> String? {
    let isGroup = chat.type == "group" || (chat.memberCount ?? 0) > 2
    guard isGroup else { return nil }
    let rawTitle = imessageConversationTitle(
        chat.title ?? "",
        isGroup: true
    )
    if !rawTitle.isEmpty,
       rawTitle != "未知用户",
       rawTitle != "群聊",
       rawTitle != "新的会话" {
        return nil
    }
    let memberIds = chat.memberIds ?? []
    let count = max(chat.memberCount ?? 0, memberIds.count)
    guard count > 1, count < 5, !memberIds.isEmpty else { return nil }

    let names = memberIds.prefix(count).compactMap { id -> String? in
        let name = (app.contact(for: id)?.groupName ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty || name == "未知用户" ? nil : name
    }
    guard names.count == count else { return nil }
    return names.joined(separator: "、")
}

private func imessageConversationTitle(_ raw: String,
                                       isGroup: Bool) -> String {
    guard isGroup else { return raw }
    var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    while let range = value.range(
        of: #"\s*[（(]\s*\d+\s*[）)]\s*$"#,
        options: .regularExpression
    ) {
        value.removeSubrange(range)
        value = value.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    return value
}

private struct ChatListUnreadBadge: View {
    let count: Int

    var body: some View {
        let value = String(max(0, count))
        let digits = value.count
        let overflow = UnreadBadgeText.isOverflow(count)
        Text(value)
            .font(pfExact(
                overflow ? 9.5 : 11.5,
                .semibold
            ))
            .foregroundStyle(.white)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.82)
            .padding(.horizontal, digits > 1 ? 5 : 0)
            .frame(
                minWidth: ChatBadgeMetrics.minSide,
                minHeight: ChatBadgeMetrics.minSide
            )
            .background(
                Capsule().fill(ChatNotificationVisual.gradient)
            )
            .clipShape(Capsule())
            .accessibilityLabel("\(count) \(Tr("条未读"))")
    }
}

private func conversationGroupCountCopy(
    _ count: Int,
    refined: Bool
) -> String {
    let zh = refined ? "\(count) 位成员" : "\(count)人星友连接"
    let en = refined
        ? "\(count) members"
        : "\(count) Xingyan friends connected"
    let ru = refined
        ? "\(count) участников"
        : "\(count) подключений Xingyan"
    let ja = refined
        ? "メンバー \(count) 人"
        : "\(count) 人の星友が接続"
    if Lang.isRussian { return ru }
    if Lang.isEnglish { return en }
    if Lang.isJapanese { return ja }
    return zh
}

struct ChatRow: View, Equatable {
    let chat: Chat
    let app: AppState
    var contactRevision: Int = 0
    var draft: String = ""
    @Environment(\.colorScheme) private var scheme
    @State private var fetchedPeer: User?
    @State private var peerRequestStarted = false

    var onTapAvatar: (() -> Void)? = nil

    private var chatsIsDark: Bool {
        AppCanvas.isDark(appearance: app.appearance, scheme: scheme)
    }

    static func == (lhs: ChatRow, rhs: ChatRow) -> Bool {
        lhs.chat == rhs.chat
            && lhs.contactRevision == rhs.contactRevision
            && lhs.draft == rhs.draft
    }

    var body: some View {

        HStack(alignment: .center, spacing: ChatListVisual.avatarGap) {
            avatarBlock
            textColumn
        }
        .padding(.leading, ChatListVisual.rowLeading)
        .padding(.trailing, ChatListVisual.trailing)
        .frame(height: ChatListVisual.rowHeight)
        .contentShape(Rectangle())
        .task { await loadPeerIfNeeded() }
    }

    private var peerId: String? {
        guard chat.type != "group" else { return nil }
        let sender = chat.lastMessage?.senderId
        return (chat.memberIds ?? []).first { $0 != app.me?.id }
            ?? (sender != app.me?.id ? sender : nil)
    }

    private var peer: User? {
        guard let peerId, !peerId.isEmpty else { return nil }
        return app.contact(for: peerId) ?? fetchedPeer
    }

    private var displayTitle: String {
        if let smallGroupTitle = wechatSmallGroupTitle(
            for: chat,
            app: app
        ) {
            return smallGroupTitle
        }
        let raw = imessageConversationTitle(
            chat.title ?? "",
            isGroup: isGroupAvatar
        )
        if !raw.isEmpty, raw != "未知用户" { return raw }
        if let peer { return peer.name }
        let sender = (chat.lastMessage?.senderName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if chat.lastMessage?.senderId == peerId,
           !sender.isEmpty, sender != "未知用户" { return sender }
        return raw.isEmpty ? "会话" : raw
    }

    private var displayAvatar: String {
        let raw = (chat.avatar ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !raw.isEmpty { return raw }
        return peer?.avatarPath ?? ""
    }

    private var isGroupAvatar: Bool {
        chat.type == "group" || (chat.memberCount ?? 0) > 2
    }

    private var groupHasOnlineMember: Bool {
        guard isGroupAvatar else { return false }
        if let online = chat.onlineMemberIds {
            return !online.isEmpty
        }
        return (chat.memberIds ?? []).contains { id in
            id != app.me?.id && app.contact(for: id)?.online == true
        }
    }

    private func loadPeerIfNeeded() async {
        guard let peerId, !peerId.isEmpty,
              app.contact(for: peerId) == nil else { return }
        let title = (chat.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let avatar = (chat.avatar ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard title.isEmpty || avatar.isEmpty else { return }
        guard !peerRequestStarted else { return }
        peerRequestStarted = true
        fetchedPeer = try? await API.shared.user(id: peerId)
    }

    private var avatarBlock: some View {
        Group {
            if let tap = onTapAvatar {
                avatar.contentShape(Rectangle()).onTapGesture { tap() }
            } else {
                avatar
            }
        }
        .overlay(alignment: .topTrailing) {
            unreadAvatarBadge
                .offset(x: 2, y: -2)
                .allowsHitTesting(false)
        }
    }

    private var textColumn: some View {
        ChatListTextColumn {
            Text(displayTitle)
                .font(systemTextFont(17, .semibold, relativeTo: .headline))
                .foregroundStyle(ChatListVisual.ink)
                .lineLimit(1)
                .truncationMode(.tail)

            MemberBadge(tier: chat.memberTier,
                        short: chat.memberShort,
                        color: chat.memberColor,
                        color2: chat.memberColor2,
                        height: L.v(11.5, 3.2, 13))
                .fixedSize()
        } subtitle: {
            mentionPreview
                .font(systemTextFont(
                    15,
                    .regular,
                    relativeTo: .subheadline
                ))
                .lineLimit(1)
                .truncationMode(.tail)
        } meta: {
            Text(TimeFmt.listConversation(chat.listTimestamp))
                .font(NativeChatRowMetrics.swiftFont(
                    NativeChatRowMetrics.timeFontSize,
                    weight: .regular,
                    textStyle: .footnote
                ))
                .foregroundStyle(ChatListVisual.timeInk)
                .lineLimit(1)
                .minimumScaleFactor(0.86)
                .frame(minWidth: ChatListVisual.minimumTimeWidth,
                       alignment: .trailing)
        }
    }

    private var mentionPreview: Text {
        let draftText = normalizedConversationLine(draft)
        if !draftText.isEmpty {
            let prefix = sessionCopy(zh: "[草稿] ", en: "[Draft] ", ru: "[Черновик] ")
            return previewInkText(prefix + draftText, kind: "draft")
        }
        let raw = normalizedConversationLine(chat.lastMessage?.preview ?? "")
        if raw.isEmpty, isGroupAvatar, chat.lastMessage == nil {
            let count = chat.memberCount ?? chat.memberIds?.count ?? 0
            if count > 0 {
                return Text(conversationGroupCountCopy(
                    count,
                    refined: chatsIsDark
                )).foregroundColor(ChatListVisual.conversationPreviewInk)
            }
        }
        let kind = chat.lastMessage?.kind ?? ""
        let preview = localizedPreview(raw: raw, kind: kind)
        let mentioned = chat.lastMessage?.mentionMe == true || preview.mentioned
        let showMention = mentioned && chat.unreadCount > 0
        var previewText = normalizedConversationLine(preview.text)
        if isGroupAvatar, chat.lastMessage != nil, !previewText.isEmpty {
            let lastSenderId = chat.lastMessage?.senderId ?? ""
            let senderName: String
            if !lastSenderId.isEmpty, lastSenderId == app.me?.id {
                senderName = sessionCopy(zh: "你", en: "You", ru: "Вы")
            } else {
                let explicit = (chat.lastMessage?.senderName ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                senderName = explicit.isEmpty
                    ? (app.contact(for: lastSenderId)?.name ?? "")
                    : explicit
            }
            let compactSender = normalizedConversationLine(
                senderName,
                limit: 24
            )
            let alreadyPrefixed = [compactSender, "你", "You", "Вы", "あなた"]
                .filter { !$0.isEmpty }
                .contains {
                    previewText.hasPrefix($0 + "：")
                        || previewText.hasPrefix($0 + ":")
                }
            if !compactSender.isEmpty, !alreadyPrefixed {
                previewText = compactSender
                    + (Lang.isNonChinese ? ": " : "：")
                    + previewText
            }
        }
        let body = previewInkText(
            previewText,
            kind: kind,
            highlightMentions: showMention,
            styleGroupSender: isGroupAvatar
        )
        guard showMention else { return body }
        return Text(sessionCopy(
            zh: "[有人@我] ",
            en: "[Mentioned you] ",
            ru: "[Упомянули вас] "
        )).foregroundColor(ChatListVisual.previewAccentInk) + body
    }

    fileprivate func sessionCopy(zh: String, en: String, ru: String) -> String {
        if Lang.isRussian { return ru }
        if Lang.isEnglish { return en }
        if Lang.isJapanese { return Tr(zh) }
        return zh
    }

    private func localizedPreview(raw: String, kind: String) -> (text: String, mentioned: Bool) {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        var mentioned = false

        // 服务端会把 @ 提醒写进 preview；这里先摘掉，统一由列表前面的红色标记绘制一次。
        for prefix in ["[有人@我]", "[Mentioned you]", "[Упомянули вас]"] {
            guard value.hasPrefix(prefix) else { continue }
            mentioned = true
            value = String(value.dropFirst(prefix.count))
                .trimmingCharacters(in: .whitespacesAndNewlines)
            break
        }

        if kind == "pat" || value.contains("一束星光") {
            return (patPreviewText(value), mentioned)
        }
        if HandwritingMessagePayload.resolvedKind(
            kind: kind,
            content: value
        ) != nil {
            return (
                MessagePreviewCatalog.preview(
                    kind: "handwriting",
                    content: value
                ),
                mentioned
            )
        }
        let normalizedKind = kind.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).lowercased()
        if ["chat_record", "chatrecord", "record", "preview"]
            .contains(normalizedKind)
            || ChatRecordSnapshot.compatible(
                kind: normalizedKind,
                content: value
            ) != nil
            || ChatRecordSnapshot.looksLikeSerializedRecord(value) {
            return (
                MessagePreviewCatalog.conversationPreview(
                    kind: kind,
                    content: value
                ),
                mentioned
            )
        }
        if value.isEmpty || looksLikeStructuredPayload(value) {
            return (
                MessagePreviewCatalog.preview(
                    kind: kind,
                    content: value
                ),
                mentioned
            )
        }
        if kind == "sticker",
           value.isEmpty || value == "sticker" || value == "[动画表情]"
            || value.contains("/") || value.lowercased().hasSuffix(".gif") {
            return (fallbackPreview(kind), mentioned)
        }
        let sanitized = sanitizedPreviewText(value, kind: kind)
        guard Lang.isNonChinese else {
            return (sanitized, mentioned)
        }
        return (localizedGeneratedPreview(sanitized), mentioned)
    }

    private func looksLikeStructuredPayload(_ value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        if trimmed.hasPrefix("{") || trimmed.hasPrefix("[{") {
            return (try? JSONSerialization.jsonObject(
                with: Data(trimmed.utf8)
            )) != nil
        }
        return trimmed == "[object Object]"
    }

    private static let protocolPreviewKinds: Set<String> = [
        "chat_record", "chatrecord", "record", "preview",
        "mall", "miniapp", "mini", "app",
        "voicecall", "videocall", "livephoto",
        "shortvideo", "channels", "channel", "feed",
        "sysnotice", "announce", "location", "card", "music", "note",
        "handwriting", "voice", "audio", "video", "image", "images", "file", "link",
        "transfer", "redpacket", "gift", "pat", "system", "sticker"
    ]

    fileprivate func sanitizedPreviewText(
        _ input: String,
        kind: String,
        depth: Int = 0
    ) -> String {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, depth < 3 else { return trimmed }
        if HandwritingMessagePayload.resolvedKind(
            kind: kind,
            content: trimmed
        ) != nil {
            return fallbackPreview("handwriting")
        }
        if trimmed.first == "\"" && trimmed.last == "\"",
           let data = trimmed.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(String.self, from: data),
           decoded != trimmed {
            return sanitizedPreviewText(decoded, kind: kind, depth: depth + 1)
        }
        if trimmed.caseInsensitiveCompare("[object Object]") == .orderedSame {
            return fallbackPreview(kind.isEmpty ? "message" : kind)
        }
        let lower = trimmed.lowercased()
        if lower.contains("\"records\"")
            || lower.contains("\\\"records\\\"")
            || lower.contains("\"snapshot\"")
            || lower.contains("\\\"snapshot\\\"") {
            return fallbackPreview("chat_record")
        }
        if let object = previewJSONObject(trimmed) {
            return previewText(from: object, kind: kind, depth: depth)
        }
        if let token = previewCodeToken(trimmed, kind: kind) {
            return fallbackPreview(token)
        }
        if let (head, tail) = splitPreviewPrefix(trimmed) {
            let cleanTail = sanitizedPreviewText(
                tail,
                kind: kind,
                depth: depth + 1
            )
            if cleanTail != tail {
                return head + ": " + cleanTail
            }
        }
        return trimmed
    }

    fileprivate func previewJSONObject(_ value: String) -> [String: Any]? {
        guard value.first == "{"
                || value.first == "["
                || value.hasPrefix("\"[") else {
            return nil
        }
        guard let data = value.data(using: .utf8),
              let parsed = try? JSONSerialization.jsonObject(with: data) else {
            return nil
        }
        if let object = parsed as? [String: Any] {
            return object
        }
        if let rows = parsed as? [[String: Any]] {
            return rows.first
        }
        return nil
    }

    fileprivate func previewText(
        from object: [String: Any],
        kind: String,
        depth: Int
    ) -> String {
        if object["records"] != nil || object["snapshot"] != nil {
            return fallbackPreview("chat_record")
        }
        if let title = object["title"] as? String {
            let cleanTitle = title.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            if cleanTitle == "聊天记录"
                || cleanTitle.caseInsensitiveCompare("Chat history") == .orderedSame
                || cleanTitle == "История чата"
                || cleanTitle == "チャット履歴" {
                return fallbackPreview("chat_record")
            }
        }
        for key in ["preview", "text", "content", "title", "name", "desc", "label"] {
            guard let raw = object[key] as? String else { continue }
            let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !clean.isEmpty else { continue }
            let body = sanitizedPreviewText(clean, kind: kind, depth: depth + 1)
            if kind.isEmpty || kind == "text" || kind == "system"
                || kind == "preview" {
                return body
            }
            let label = fallbackPreview(kind)
            return body == label ? label : label + " " + body
        }
        return fallbackPreview(kind.isEmpty ? "message" : kind)
    }

    fileprivate func previewCodeToken(_ value: String, kind: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        var token = trimmed
        if trimmed.first == "[", trimmed.last == "]" {
            token = String(trimmed.dropFirst().dropLast())
        } else {
            let lowerRaw = trimmed.lowercased()
            guard Self.protocolPreviewKinds.contains(lowerRaw)
                    || lowerRaw.contains("_") else {
                return nil
            }
        }
        let lower = token.lowercased()
        guard !lower.isEmpty,
              lower.unicodeScalars.allSatisfy({
                  ($0.value >= 48 && $0.value <= 57)
                      || ($0.value >= 97 && $0.value <= 122)
                      || $0.value == 95
                      || $0.value == 45
                      || $0.value == 46
              }) else {
            return nil
        }
        let normalizedKind = kind.lowercased()
        guard lower == normalizedKind
                || lower.contains("_")
                || Self.protocolPreviewKinds.contains(lower) else {
            return nil
        }
        return lower
    }

    fileprivate func splitPreviewPrefix(_ value: String) -> (String, String)? {
        guard let separator = value.firstIndex(where: {
            $0 == "：" || $0 == ":"
        }) else { return nil }
        let head = String(value[..<separator])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let tail = String(value[value.index(after: separator)...])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !head.isEmpty, !tail.isEmpty, head.count <= 24,
              !head.contains("{"), !head.contains("["),
              !head.contains("\"") else { return nil }
        return (head, tail)
    }

    private static let generatedPreviewTags: [(zh: String, en: String, ru: String)] = [
        ("[图片]", "[Photo]", "[Фото]"),
        ("[动画表情]", "[Animated Sticker]", "[Анимированный стикер]"),
        ("[表情]", "[Sticker]", "[Стикер]"),
        ("[视频]", "[Video]", "[Видео]"),
        ("[语音]", "[Voice]", "[Голос]"),
        ("[文件]", "[File]", "[Файл]"),
        ("[链接]", "[Link]", "[Ссылка]"),
        ("[音乐]", "[Music]", "[Музыка]"),
        ("[位置]", "[Location]", "[Место]"),
        ("[名片]", "[Contact]", "[Контакт]"),
        ("[群邀请]", "[Group invite]", "[Приглашение в группу]"),
        ("[转账]", "[Transfer]", "[Перевод]"),
        ("[红包]", "[Red Packet]", "[Красный конверт]"),
        ("[礼物]", "[Gift]", "[Подарок]"),
        ("[小程序]", "[Mini Program]", "[Мини-программа]"),
        ("[商品]", "[Product]", "[Товар]"),
        ("[群公告]", "[Group announcement]", "[Объявление группы]"),
        ("[聊天记录]", "[Chat history]", "[История чата]"),
        ("[屏幕共享]", "[Screen sharing]", "[Демонстрация экрана]"),
        ("[通知]", "[Notification]", "[Уведомление]"),
        ("[视频号]", "[Channels]", "[Каналы]"),
        ("[骰子]", "[Dice]", "[Кубик]"),
        ("[转盘]", "[Wheel]", "[Колесо]"),
        ("[运势]", "[Fortune]", "[Гороскоп]"),
        ("[猜拳]", "[RPS]", "[Камень-ножницы-бумага]"),
        ("[转账卡]", "[Transfer card]", "[Карта перевода]"),
        ("[经营账户]", "[Business account]", "[Бизнес-аккаунт]"),
        ("[语音通话]", "[Voice Call]", "[Голосовой вызов]"),
        ("[视频通话]", "[Video Call]", "[Видеовызов]"),
        ("[消息]", "[Message]", "[Сообщение]"),
        ("[文章]", "[Article]", "[Статья]"),
        ("[笔记]", "[Note]", "[Заметка]"),
        ("[引用]", "[Quote]", "[Цитата]"),
        ("[实况]", "[Live Photo]", "[Живое фото]"),
        ("[消息已撤回]", "[Message recalled]", "[Сообщение отозвано]"),
        ("[未发送]", "[Not sent]", "[Не отправлено]"),
        ("[失败]", "[Failed]", "[Ошибка]"),
        ("[草稿]", "[Draft]", "[Черновик]")
    ]

    private static let generatedPreviewCopy: [String: (zh: String, en: String, ru: String)] = [
        "消息": ("消息", "Message", "Сообщение"),
        "群聊": ("群聊", "Group chat", "Групповой чат"),
        "新的会话": ("新的会话", "New conversation", "Новый чат"),
        "看看今天的热点": ("看看今天的热点", "See today's trending stories", "Смотрите сегодняшние тренды"),
        "查看官方内容": ("查看官方内容", "View official updates", "Смотреть официальные обновления"),
        "星语提醒": ("拍了拍", "Poked", "Подтолкнул"),
        "拍了拍": ("拍了拍", "[Reminder]", "[Напоминание]"),
        "你撤回了一条消息": ("你撤回了一条消息", "You recalled a message", "Вы отозвали сообщение"),
        "对方撤回了一条消息": ("对方撤回了一条消息", "The other person recalled a message", "Собеседник отозвал сообщение"),
        "撤回了一条消息": ("撤回了一条消息", "recalled a message", "отозвал сообщение"),
        "发送失败": ("发送失败", "Failed to send", "Не удалось отправить"),
        "已取消": ("已取消", "Cancelled", "Отменено"),
        "对方无应答": ("对方无应答", "No answer", "Нет ответа")
    ]

    fileprivate func localizedGeneratedPreview(_ value: String) -> String {
        for draftPrefix in ["草稿：", "草稿:"] where value.hasPrefix(draftPrefix) {
            let content = String(value.dropFirst(draftPrefix.count))
            return sessionCopy(zh: "[草稿] ", en: "[Draft] ", ru: "[Черновик] ") + content
        }

        if let tag = Self.generatedPreviewTags.first(where: { value == $0.zh }) {
            return sessionCopy(zh: tag.zh, en: tag.en, ru: tag.ru)
        }

        // 动态卡片会写成「[文章] 标题」「[名片] 名字」，只翻译标签，用户内容保持原样。
        for tag in Self.generatedPreviewTags {
            let prefix = tag.zh + " "
            guard value.hasPrefix(prefix) else { continue }
            let localizedTag = sessionCopy(zh: tag.zh, en: tag.en, ru: tag.ru)
            return localizedTag + String(value.dropFirst(tag.zh.count))
        }

        if let item = Self.generatedPreviewCopy[value] {
            return sessionCopy(zh: item.zh, en: item.en, ru: item.ru)
        }
        if value.hasPrefix("通话时长 ") {
            return sessionCopy(zh: "通话时长 ", en: "Call duration ", ru: "Длительность ")
                + String(value.dropFirst("通话时长 ".count))
        }
        if value.hasPrefix("视频通话时长 ") {
            return sessionCopy(zh: "视频通话时长 ", en: "Video call duration ", ru: "Длительность видеовызова ")
                + String(value.dropFirst("视频通话时长 ".count))
        }

        // 群聊预览是「发送人：内容」。只替换系统卡片部分，昵称和用户正文不动。
        let separator = value.firstIndex(where: { $0 == "：" || $0 == ":" })
        if let separator {
            let head = String(value[..<separator])
            let tailStart = value.index(after: separator)
            let tail = String(value[tailStart...]).trimmingCharacters(in: .whitespacesAndNewlines)
            let localizedTail = localizedGeneratedPreview(tail)
            if localizedTail != tail {
                return head + ": " + localizedTail
            }
        }
        return value
    }

    private func previewInkText(_ preview: String,
                                kind: String = "",
                                highlightMentions: Bool = false,
                                styleGroupSender: Bool = false) -> Text {
        let redPrefixes = [
            "[草稿]", "草稿：", "草稿:", "[未发送]", "[失败]", "发送失败",
            "[Draft]", "Draft:", "[Not sent]", "[Failed]", "Failed to send",
            "[Черновик]", "Черновик:", "[Не отправлено]", "[Ошибка]", "Не удалось отправить",
            "[下書き]", "下書き：", "下書き:", "[未送信]", "[失敗]", "送信できませんでした"
        ]
        let draftPrefixes = ["[草稿] ", "[Draft] ", "[Черновик] ",
                             "草稿：", "草稿:", "Draft: ", "Черновик: ",
                             "下書き：", "下書き:", "下書き: "]
        if let prefix = draftPrefixes.first(where: { preview.hasPrefix($0) }) {
            let content = String(preview.dropFirst(prefix.count))
            return Text(prefix).foregroundColor(ChatListVisual.previewAccentInk)
                + Text(content).foregroundColor(ChatListVisual.conversationPreviewInk)
        }
        if redPrefixes.contains(where: { preview.hasPrefix($0) }) {
            return Text(preview).foregroundColor(ChatListVisual.previewAccentInk)
        }
        if preview.contains("发送失败")
            || preview.localizedCaseInsensitiveContains("failed to send")
            || preview.localizedCaseInsensitiveContains("не удалось отправить")
            || preview.contains("送信できませんでした") {
            return Text(preview).foregroundColor(ChatListVisual.previewAccentInk)
        }
        let color = ChatListVisual.conversationPreviewInk
        var body = preview
        if styleGroupSender,
           let separator = body.firstIndex(where: { $0 == "：" || $0 == ":" }) {
            let head = String(body[..<separator])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let tailStart = body.index(after: separator)
            let tail = String(body[tailStart...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let invalidHead = head.isEmpty
                || head.count > 24
                || head.hasPrefix("[")
                || head.localizedCaseInsensitiveContains("http")
                || head.contains("@")
                || head.contains("/")
                || head.contains("\\")
                || tail.isEmpty
            if !invalidHead {
                let colon = Lang.isNonChinese
                    ? ": "
                    : "："
                body = head + colon + tail
            }
        }
        guard highlightMentions, body.contains("@") else {
            return Text(body).foregroundColor(color)
        }

        // Keep the regular preview colour while making the actual @ token
        // red, with the list-level "[someone mentioned me]" marker.
        var output = Text(verbatim: "")
        var cursor = body.startIndex
        while let at = body[cursor...].firstIndex(of: "@") {
            if cursor < at {
                output = output + Text(String(body[cursor..<at]))
                    .foregroundColor(color)
            }
            var end = body.index(after: at)
            while end < body.endIndex,
                  !body[end].isWhitespace,
                  !Self.mentionStopCharacters.contains(body[end]) {
                end = body.index(after: end)
            }
            output = output + Text(String(body[at..<end]))
                .foregroundColor(ChatListVisual.previewAccentInk)
            cursor = end
        }
        if cursor < body.endIndex {
            output = output + Text(String(body[cursor...]))
                .foregroundColor(color)
        }
        return output
    }

    private static let mentionStopCharacters: Set<Character> = [
        "，", "。", "！", "？", "、", "；", "：",
        ",", "!", "?", ";", ":", "(", ")", "[", "]", "{", "}", "<", ">"
    ]

    /// 旧服务端或实时推送偶尔只带 kind 不带 preview，列表仍按微信占位。
    fileprivate func fallbackPreview(_ kind: String) -> String {
        if kind.isEmpty { return idlePreview }
        return MessagePreviewCatalog.conversationPreview(
            kind: kind,
            content: ""
        )
    }

    private func patPreviewText(_ raw: String) -> String {
        if Lang.isNonChinese {
            return sessionCopy(zh: "拍了拍", en: "Poked", ru: "Подтолкнул")
        }
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty { return sessionCopy(zh: "拍了拍", en: "Poked", ru: "Подтолкнул") }
        if value.hasPrefix("{"), value.hasSuffix("}") {
            return "拍了拍"
        }
        value = value
            .replacingOccurrences(of: "向你发来一束星光", with: "拍了拍你")
            .replacingOccurrences(of: "发去一束星光", with: "拍了拍")
            .replacingOccurrences(of: "一束星光", with: "拍了拍")
            .replacingOccurrences(of: "我向", with: "你")
            .replacingOccurrences(of: "提醒了", with: "拍了拍")
            .replacingOccurrences(of: "提醒你", with: "拍了拍你")
        value = value.replacingOccurrences(of: "你向", with: "你")
        return value
    }

    private var idlePreview: String {
        if chat.type == "group" {
            return sessionCopy(zh: "群聊", en: "Group chat", ru: "Групповой чат")
        }
        if chat.bot == "qqnews" {
            return sessionCopy(zh: "看看今天的热点",
                               en: "See today's trending stories",
                               ru: "Смотрите сегодняшние тренды")
        }
        if chat.showsOfficialMark {
            return sessionCopy(zh: "查看官方内容",
                               en: "View official updates",
                               ru: "Смотреть официальные обновления")
        }
        return sessionCopy(zh: "新的会话", en: "New conversation", ru: "Новый чат")
    }

    @ViewBuilder
    private var unreadAvatarBadge: some View {
        if chat.flagged == true, chat.bot != "qqnews" {
            Image(systemName: "bell.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ChatListVisual.utilityIconInk)
                .frame(width: 16, height: 16)
                .accessibilityLabel(Tr("标为未读"))
        } else if chat.unreadCount > 0 {
            let unreadText = String(max(0, chat.unreadCount))
            Text(unreadText)
                .font(pfStyled(
                    size: unreadText.count >= 4 ? 8.5 : 10.5,
                    weight: .semibold
                ))
                .foregroundStyle(.white)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.horizontal, chat.unreadCount > 9 ? 5 : 0)
                .frame(
                    minWidth: ChatBadgeMetrics.minSide,
                    minHeight: ChatBadgeMetrics.minSide
                )
                .background(Capsule().fill(ChatNotificationVisual.gradient))
                .overlay(
                    Capsule().stroke(
                        ChatListVisual.badgeRing,
                        lineWidth: ChatBadgeMetrics.ring
                    )
                )
        }
    }

    private var avatar: some View {
        Group {
            if (chat.type == "group" || (chat.memberCount ?? 0) > 2),
               (chat.avatar ?? "").isEmpty
                || (chat.avatar ?? "").contains("/uploads/group-") {
                GroupAvatarMosaic(chatId: chat.id,
                                  memberIds: chat.memberIds ?? [],
                                  size: ChatListVisual.avatarSize,
                                  radius: ChatListVisual.avatarSize / 2,
                                  sphereIntensity: 0)
            } else {
                Avatar(path: displayAvatar,
                       size: ChatListVisual.avatarSize,
                       radius: ChatListVisual.avatarSize / 2,
                       circle: true,
                       group: chat.type == "group" || (chat.memberCount ?? 0) > 2,
                       fallbackName: displayTitle,
                       level: chat.qqLevel ?? 0)
            }
            }

            .overlay(alignment: .bottomTrailing) {
                if groupHasOnlineMember {
                    XingyanPresenceDot()
                } else if let icon = chat.moodIcon, !icon.isEmpty {
                    Text(icon)
                        .font(pfStyled(size: 9))
                        .frame(width: 17, height: 17)
                        .background(Color.clear)
                        .offset(x: 5, y: 5)
                }
            }
    }
}

extension Notification.Name {

    static let chrisRowSwipe = Notification.Name("chris.rowSwipe")
    static let chrisChatCleared = Notification.Name("chris.chatCleared")
    static let chrisChatRecall = Notification.Name("chris.chatRecall")
}

private struct ChatChromeIconPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Circle()
                    .fill(Color.primary.opacity(configuration.isPressed ? 0.06 : 0))
            }
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.94,
                opacity: 0.92
            )
    }
}

private struct ChatFilterChipPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.97,
                opacity: 0.82
            )
    }
}

private struct ChatSearchPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.97,
                opacity: 0.90
            )
    }
}

private struct IOS27ConversationSearchControl: View {
    let title: String
    let ink: Color
    let tint: Color?
    let width: CGFloat?
    let presentation: IOS27SearchPresentation
    let action: () -> Void

    var body: some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(
                        size: presentation.iconSize,
                        weight: .semibold
                    ))
                    .foregroundStyle(ink)

                Text(title)
                    .font(pfStyled(
                        size: presentation.textSize,
                        weight: presentation.textWeight
                    ))
                    .foregroundStyle(ink)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, presentation.horizontalPadding)
            .frame(
                width: width,
                height: presentation.height,
                alignment: .leading
            )
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(
                        Capsule(style: .continuous)
                    ),
                    interactive: true,
                    showsEdge: true,
                    clear: presentation.usesClearGlass,
                    tint: tint,
                    liquid: true
                )
            }
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(ChatSearchPressStyle())
        .accessibilityLabel(title)
    }
}

private enum StressChatWindow {
    static let isActive = MessageStressFixture.isActive || ChatStressFixture.isActive

    static var count: Int {
        (MessageStressFixture.isActive ? MessageStressFixture.groupCount : 0)
            + (ChatStressFixture.isActive ? ChatStressFixture.count : 0)
    }

    static let initialWindow = min(count, 160)
    static let pageSize = ChatStressFixture.pageSize
    static let maxActiveWindow = ChatStressFixture.maxActiveWindow

    static func chats(range: Range<Int>) -> [Chat] {
        guard isActive, !range.isEmpty else { return [] }
        let lower = max(0, min(count, range.lowerBound))
        let upper = max(lower, min(count, range.upperBound))
        guard lower < upper else { return [] }

        var rows: [Chat] = []
        rows.reserveCapacity(upper - lower)
        let messageGroups = MessageStressFixture.isActive
            ? MessageStressFixture.groupCount
            : 0

        if lower < messageGroups {
            rows.append(contentsOf: MessageStressFixture.chats(
                range: lower..<min(upper, messageGroups)
            ))
        }

        if upper > messageGroups, ChatStressFixture.isActive {
            let chatLower = max(0, lower - messageGroups)
            let chatUpper = upper - messageGroups
            if chatLower < chatUpper {
                rows.append(contentsOf: ChatStressFixture.chats(
                    range: chatLower..<chatUpper
                ))
            }
        }
        return rows
    }
}

private final class ChatLandscapeSelectionModel: ObservableObject {
    @Published var chatID: String?
}

private struct LandscapePinnedSelectionObserver<Content: View>: View {
    @ObservedObject var selection: ChatLandscapeSelectionModel
    let content: (String?) -> Content

    var body: some View {
        content(selection.chatID)
    }
}

private struct NativeChatEntry: Identifiable, Equatable {
    enum Kind: Equatable {
        case top
        case search
        case pinned
        case official
        case pay
        case weather
        case chat
        case empty
        case bottom
    }

    let id: String
    let kind: Kind
    let signature: String
    let chat: Chat?
    let chats: [Chat]

    init(id: String,
         kind: Kind,
         signature: String = "",
         chat: Chat? = nil,
         chats: [Chat] = []) {
        self.id = id
        self.kind = kind
        self.signature = signature
        self.chat = chat
        self.chats = chats
    }

    static func == (lhs: NativeChatEntry, rhs: NativeChatEntry) -> Bool {
        guard lhs.id == rhs.id,
              lhs.kind == rhs.kind else {
            return false
        }
        if lhs.kind == .pinned {
            // Reuse the hosting cell while only content changes. Replacing
            // UIHostingConfiguration resets the horizontal UIScrollView and
            // makes pinned conversations visibly jump during background
            // refreshes. Only membership/order changes may rebuild the strip.
            return lhs.chats.map(\.id) == rhs.chats.map(\.id)
        }
        guard lhs.signature == rhs.signature else { return false }
        return lhs.chat == rhs.chat && lhs.chats == rhs.chats
    }
}

struct ChatsView: View {
    private enum ChatHeaderState: Equatable {
        case connecting
        case collecting
        case refreshing
        case updating
        case offline
        case live
        case updated

        var title: String {
            switch self {
            case .connecting: return Tr("正在连接")
            case .collecting: return Tr("收取中")
            case .refreshing: return Tr("正在刷新")
            case .updating: return Tr("正在同步")
            case .offline: return Tr("未连接")
            case .live: return Tr("已连接")
            case .updated: return Tr("已更新")
            }
        }

        var detail: String {
            switch self {
            case .connecting: return Tr("正在建立实时消息通道")
            case .collecting: return Tr("正在收取最新会话")
            case .refreshing: return Tr("正在刷新会话与消息")
            case .updating: return Tr("正在校准本机消息")
            case .offline: return Tr("仅显示本机已保存会话")
            case .live: return Tr("消息实时收取")
            case .updated: return Tr("会话已是最新")
            }
        }

        var isWorking: Bool {
            switch self {
            case .connecting, .collecting, .refreshing, .updating:
                return true
            case .offline, .live, .updated:
                return false
            }
        }

        var indicatorState: ChatConnectionIndicatorState {
            switch self {
            case .connecting: return .connecting
            case .collecting: return .collecting
            case .refreshing: return .refreshing
            case .updating: return .updating
            case .offline: return .offline
            case .live: return .live
            case .updated: return .updated
            }
        }

        var orbitDuration: Double {
            switch self {
            case .connecting: return 1.45
            case .collecting: return 1.70
            case .refreshing: return 1.25
            case .updating: return 1.55
            case .offline, .live, .updated: return 1.45
            }
        }
    }

    private enum ChatFilter: String, CaseIterable, Identifiable, Hashable {
        case all = "全部"
        case unread = "未读"
        case group = "群聊"
        case official = "公众号"
        case pinned = "置顶"

        var id: String { rawValue }

        var symbol: String {
            switch self {
            case .all: return "rectangle.stack"
            case .unread: return "circle.fill"
            case .group: return "person.2"
            case .official: return "megaphone"
            case .pinned: return "pin"
            }
        }
    }

    private struct ChatFilterSnapshot {
        var list: [Chat]
        var unreadCounts: [ChatFilter: Int]
    }

    @ObservedObject private var lang = LangStore.shared
    @ObservedObject private var musicPresence = MusicPresenceStore.shared
    @ObservedObject private var realtime = RealtimeLinkState.shared
    @ObservedObject private var officialAccounts = OfficialAccountStore.shared

    @ObservedObject private var eyes = EyesStore.shared
    @StateObject private var festival = FestivalCenter.shared
    @EnvironmentObject var app: AppState

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var keyword = ""
    @State private var chatFilter: ChatFilter = .all
    @State private var cachedSnapshot = ChatFilterSnapshot(list: [], unreadCounts: [:])
    @Namespace private var filterSelectionNS
    @Namespace private var chatHeaderTitleNS
    private var chatsContentMaxWidth: CGFloat { L.width }
    private var chatsContentSideInset: CGFloat { 0 }
    private var chatFilterH: CGFloat { 42 }
    private var chatsHeaderH: CGFloat { 60 }
    private var chatsSearchH: CGFloat { 48 }
    private var pinnedStripHeight: CGFloat { 96 }
    private var chatFilterVisible: Bool { UIConfig.num("chatsOrbitFilter", 0) > 0 }
    private var chatFilterOffset: CGFloat { chatFilterVisible ? chatFilterH : 0 }
    private var chatsCardStyle: Bool { false }
    private var chatsCardInset: CGFloat { max(8, UIConfig.num("chatsOrbitInset", 12)) }
    private var chatsCardRadius: CGFloat { max(16, UIConfig.num("chatsOrbitRadius", 22)) }
    private var chatsIsDark: Bool {
        AppCanvas.isDark(appearance: app.appearance, scheme: scheme)
    }
    private var festivalOccasion: FestivalOccasion? {
        guard !StressChatWindow.isActive,
              let current = festival.current else {
            return nil
        }
        return current
    }
    private var chatsPageFill: Color {
        chatsIsDark
            ? Color(hex: 0x101012)
            : AppCanvas.color(appearance: app.appearance, scheme: scheme)
    }
    private var chatsTopFill: Color {
        chatsIsDark
            ? Color(hex: 0x101012)
            : Color(uiColor: .systemGroupedBackground)
    }
    private var chatsChromeFill: Color {
        chatsIsDark ? Color(hex: 0x101012) : chatsTopFill
    }
    private var chatsRowFill: Color {
        chatsIsDark
            ? Color(hex: 0x101012)
            : Color(hex: 0xFFFFFF)
    }
    private var chatsHeaderBackdropFill: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: chatsTopFill, location: 0),
                .init(color: chatsTopFill, location: 0.87),
                .init(
                    color: chatsTopFill.opacity(0.88),
                    location: 0.955
                ),
                .init(
                    color: chatsTopFill.opacity(0),
                    location: 1
                )
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
    private var chatsRule: Color {
        chatsIsDark ? Color(hex: 0x242427) : ChatListVisual.rule
    }
    private var chatsSearchFill: Color {
        chatsIsDark
            ? Color(hex: 0x101012)
            : Color(uiColor: .secondarySystemBackground)
    }
    private var chatsSearchBorder: Color {
        chatsIsDark
            ? Color.white.opacity(0.12)
            : Color.black.opacity(0.055)
    }
    private var chatsSearchInk: Color {
        chatsIsDark ? Color(hex: 0x8E8E96) : Color(hex: 0x8B8B91)
    }
    private var festivalChatsRowFill: Color {
        guard chatsIsDark else { return chatsRowFill }
        return festivalOccasion?.theme.rowSurface(dark: true)
            ?? chatsRowFill
    }
    private var festivalChatsRule: Color {
        guard chatsIsDark else { return chatsRule }
        return festivalOccasion?.theme.conversationDivider(dark: true)
            ?? chatsRule
    }
    private var festivalChatsSearchFill: Color {
        guard let occasion = festivalOccasion else {
            return chatsSearchFill
        }
        return occasion.theme.cardSurface(dark: chatsIsDark)
            .opacity(chatsIsDark ? 0.88 : 0.94)
    }
    private var festivalChatsSearchBorder: Color {
        festivalOccasion?.theme.accent(dark: chatsIsDark)
            .opacity(chatsIsDark ? 0.20 : 0.14)
            ?? chatsSearchBorder
    }
    private var festivalChatsSearchInk: Color {
        festivalOccasion?.theme.secondary(dark: chatsIsDark)
            .opacity(chatsIsDark ? 0.82 : 0.76)
            ?? chatsSearchInk
    }
    private var chatsSearchGlassTint: Color? {
        festivalOccasion.map {
            $0.theme.accent(dark: chatsIsDark)
                .opacity(chatsIsDark ? 0.10 : 0.06)
        }
    }
    private var chatsCardFill: Color {
        festivalChatsRowFill
    }

    @State private var chatTopScrolled: CGFloat = 0
    @State private var chatSearchPinned = false
    @State private var filterHidden = false
    @State private var refreshingChats = false
    @State private var chatsJustUpdated = false
    @State private var conversationTurbulenceTick = 0
    @State private var headerFlashState: ChatHeaderState? = nil
    @State private var headerFlashTask: Task<Void, Never>?
    @State private var festivalGreeting: FestivalOccasion?

    @State private var pullDown: CGFloat = 0
    @State private var floorDragActive = false

    @State private var floorUp = false

    private var floorOn: Bool { false }

    private var floorPull: CGFloat { max(40, UIConfig.num("chatsFloorPull", 120)) }

    @State private var floorTick = 0

    @State private var floorApps: [MiniApp] = []

    @ObservedObject private var mallWeather = MallWeather.shared
    @ObservedObject private var floorCity = DDCity.shared
    @AppStorage("weatherFahrenheit") private var weatherFahrenheit = false

    @State private var showFloorCity = false


    @State private var showAppSearch = false

    private func heavyPull(_ d: CGFloat) -> CGFloat {
        let g = UIConfig.num("floorGravity", 1)
        if g <= 0 || d <= 60 { return d }
        let tail = max(0, d - 60)
        return 60 + CGFloat(pow(Double(tail), 0.82)) * 0.62 + tail * 0.38
    }
    @State private var path = NavigationPath()
    @State private var chatRouteStack: [String] = []
    @State private var landscapeSplitActive = false
    @State private var landscapeSplitChat: Chat?
    @State private var landscapeSplitRatio =
        ChatsView.storedLandscapeSplitRatio()
    @StateObject private var landscapePresentationRouter =
        ChatLandscapePresentationRouter()
    @StateObject private var landscapeSelection =
        ChatLandscapeSelectionModel()
    @State private var landscapeReturnOwner = UUID()
    @State private var stressAutoOpened = false
    @State private var stressWindowStart = 0
    @State private var stressLoadedCount = StressChatWindow.initialWindow
    @State private var stressCountedEnd = StressChatWindow.initialWindow
    @State private var stressChatEntries: [NativeChatEntry] = []
    @State private var hasInitializedChatCache = false
    @State private var cachedChatEntries: [NativeChatEntry] = []
    @State private var cachedChatEntriesRevision = 0
    @State private var pinnedStripAnchor: String?
    @State private var pinnedDeleteChat: Chat?

    @State private var oaOpenId = ""
    @State private var showOA = false
    @State private var showOAList = false
    @State private var showScan = false

    @State private var showPayCode = false
    @State private var showGroupCreate = false
    @State private var openRow: String?

    @State private var showSearch = false
    @State private var showChatFilterSheet = false
    @State private var showOfficialConversation = false
    @State private var showOfficialAdminEditor = false
    @State private var showOfficialIconPicker = false
    @State private var localOfficialRowAvatar = ""
    @State private var showPayOfficial = false
    @State private var showPayOfficialAdminEditor = false
    @State private var showPayOfficialIconPicker = false
    @State private var localPayOfficialAvatar = ""
    @State private var payOfficialPreviewEntry: LedgerBillEntry?
    @State private var showWeatherConversation = false
    @State private var showWeatherAdminEditor = false
    @State private var showWeatherIconPicker = false
    @State private var localWeatherRowAvatar = ""

    @State private var botCardChat: Chat?

    private var eyesTint: Color {
        UIConfig.colorIfSet("eyesColor") ?? UIConfig.color("navPlusBg", 0x0F5A3C, 0x0F5A3C)
    }

    private var activeChatSource: [Chat] {
        if StressChatWindow.isActive {
            return StressChatWindow.chats(
                range: stressWindowStart..<stressLoadedCount
            )
        }
        return app.chats
    }

    private func loadMoreStressChatsIfNeeded() {
        guard StressChatWindow.isActive else { return }
        let previousEnd = stressLoadedCount
        let nextEnd = min(StressChatWindow.count,
                          previousEnd + StressChatWindow.pageSize)
        guard nextEnd > previousEnd else { return }
        let nextStart = min(
            nextEnd,
            max(
                stressWindowStart,
                nextEnd - StressChatWindow.maxActiveWindow
            )
        )
        let removedCount = nextStart - stressWindowStart
        let added = StressChatWindow.chats(range: previousEnd..<nextEnd)
        stressWindowStart = nextStart
        stressLoadedCount = nextEnd
        guard chatFilter == .all, keyword.isEmpty else {
            refreshChatListCache(chatSnapshot())
            return
        }
        var counts = cachedSnapshot.unreadCounts
        var updated = cachedSnapshot
        if previousEnd >= stressCountedEnd {
            for chat in added {
                let n = max(0, chat.unreadCount)
                counts[.all, default: 0] += n
                counts[.unread, default: 0] += n
                if chat.type == "group" || (chat.memberCount ?? 0) > 2 {
                    counts[.group, default: 0] += n
                }
                if !(chat.oaId ?? "").isEmpty || chat.oaDigest == true {
                    counts[.official, default: 0] += n
                }
                if chat.pinned == true { counts[.pinned, default: 0] += n }
            }
            stressCountedEnd = nextEnd
        }
        let existingChatIDs = Set(updated.list.lazy.map(\.id))
        let freshChats = added.filter { !existingChatIDs.contains($0.id) }
        if removedCount > 0 {
            updated.list.removeFirst(min(removedCount, updated.list.count))
        }
        updated.list.append(contentsOf: freshChats)
        updated.unreadCounts = counts
        let existingEntryIDs = Set(stressChatEntries.lazy.map(\.id))
        if removedCount > 0 {
            stressChatEntries.removeFirst(min(removedCount, stressChatEntries.count))
        }
        stressChatEntries.append(contentsOf: added
            .map(nativeChatEntry(for:))
            .filter { !existingEntryIDs.contains($0.id) })
        cachedSnapshot = updated
        refreshCachedChatEntries(updated)
    }

    private func loadPreviousStressChatsIfNeeded() {
        guard StressChatWindow.isActive, stressWindowStart > 0 else { return }
        let newStart = max(0, stressWindowStart - StressChatWindow.pageSize)
        let inserted = StressChatWindow.chats(range: newStart..<stressWindowStart)
        guard !inserted.isEmpty else { return }
        stressWindowStart = newStart

        var updated = cachedSnapshot
        updated.list.insert(contentsOf: inserted, at: 0)
        stressChatEntries.insert(contentsOf: inserted.map(nativeChatEntry(for:)), at: 0)

        let removedTail = max(
            0,
            stressLoadedCount - min(
                StressChatWindow.count,
                newStart + StressChatWindow.maxActiveWindow
            )
        )
        if removedTail > 0 {
            updated.list.removeLast(min(removedTail, updated.list.count))
            stressChatEntries.removeLast(min(removedTail, stressChatEntries.count))
            stressLoadedCount -= removedTail
        }
        cachedSnapshot = updated
        refreshCachedChatEntries(updated)
    }

    private func chatSnapshot() -> ChatFilterSnapshot {
        let source = stableOfficialConversationRows(activeChatSource)
        let base = source.filter { c in
            guard !isHiddenAssistantConversation(c),
                  c.botRank != 0,
                  !c.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            else { return false }
            if ((c.oaId ?? "").isEmpty == false || c.oaDigest == true),
               !officialAccounts.shouldShowInConversation(c) {
                return false
            }
            let title = (c.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let avatar = (c.avatar ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return !title.isEmpty || c.lastMessage != nil || !avatar.isEmpty
        }

        var counts: [ChatFilter: Int] = [:]
        func add(_ filter: ChatFilter, _ chat: Chat) {
            counts[filter, default: 0] += max(0, chat.unreadCount)
        }
        for chat in base {
            add(.all, chat)
            add(.unread, chat)
            if chat.type == "group" || (chat.memberCount ?? 0) > 2 { add(.group, chat) }
            if !(chat.oaId ?? "").isEmpty || chat.oaDigest == true { add(.official, chat) }
            if chat.pinned == true { add(.pinned, chat) }
        }

        let filtered: [Chat]
        switch chatFilter {
        case .all: filtered = base
        case .unread: filtered = base.filter { $0.unreadCount > 0 || $0.flagged == true }
        case .group: filtered = base.filter { $0.type == "group" || ($0.memberCount ?? 0) > 2 }
        case .official: filtered = base.filter { !($0.oaId ?? "").isEmpty || $0.oaDigest == true }
        case .pinned: filtered = base.filter { $0.pinned == true }
        }
        let shown = keyword.isEmpty ? filtered : filtered.filter {
            $0.name.contains(keyword) || (($0.lastMessage?.preview ?? "").contains(keyword))
        }
        return ChatFilterSnapshot(list: shown, unreadCounts: counts)
    }

    private func isHiddenAssistantConversation(_ chat: Chat) -> Bool {
        let bot = (chat.bot ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        if bot == "ai" { return true }
        guard chat.botRank != nil else { return false }
        let title = (chat.title ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        return title == "ai 助手" || title == "ai助手"
    }

    private func stableOfficialConversationRows(_ chats: [Chat]) -> [Chat] {
        var canonical: [String: Chat] = [:]
        for chat in chats {
            guard let key = chat.stableOfficialIdentity else { continue }
            guard let current = canonical[key] else {
                canonical[key] = chat
                continue
            }
            // Never let duplicate rows compete by latest timestamp. Choosing by
            // identity keeps the conversation row pinned in one place.
            if chat.id < current.id {
                canonical[key] = chat
            }
        }
        return chats.filter { chat in
            guard let key = chat.stableOfficialIdentity else { return true }
            return canonical[key]?.id == chat.id
        }
    }

    @ViewBuilder
    private func filterReminder(_ item: ChatFilter, count: Int) -> some View {
        if count > 0 {
            Group {
                if item == .all {
                    UnreadDot(
                        size: ChatBadgeMetrics.dot,
                        border: OrbitTheme.canvas
                    )
                } else {
                    Text(UnreadBadgeText.value(count))
                        .font(pfExact(9.5, .semibold))
                        .monospacedDigit()
                        .tracking(
                            UnreadBadgeText.isOverflow(count) ? -0.8 : 0
                        )
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, count > 9 ? 4 : 3)
                        .frame(minWidth: 16)
                        .frame(height: 16)
                        .background(
                            Capsule().fill(ChatNotificationVisual.gradient)
                        )
                }
            }
            .overlay {
                if item != .all {
                    Capsule().stroke(OrbitTheme.canvas, lineWidth: 1)
                }
            }
            .offset(x: -3, y: -3)
        }
    }

    private func chooseFilter(_ item: ChatFilter) {
        guard chatFilter != item else { return }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        withAnimation(.spring(response: 0.30, dampingFraction: 0.92)) {
            chatFilter = item
        }
    }

    private func moveFilter(_ delta: Int) {
        let all = ChatFilter.allCases
        guard let index = all.firstIndex(of: chatFilter) else { return }
        let next = index + delta
        guard next >= 0, next < all.count else { return }
        chooseFilter(all[next])
    }

    private var chatFilterSheet: some View {
        NavigationStack {
            List {
                ForEach(ChatFilter.allCases) { item in
                    Button {
                        chooseFilter(item)
                        showChatFilterSheet = false
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: item.symbol)
                                .font(.system(size: 16, weight: .medium))
                                .frame(width: 24)
                            Text(Tr(item.rawValue))
                                .font(.body)
                            Spacer(minLength: 8)
                            if chatFilter == item {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .foregroundStyle(C.label)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(XDesignPressStyle())
                }
            }
            .navigationTitle(Tr("筛选会话"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Tr("关闭")) { showChatFilterSheet = false }
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func chatFilterBar(unreadCounts: [ChatFilter: Int]) -> some View {
        GeometryReader { geo in
            let count = max(1, ChatFilter.allCases.count)
            let itemWidth = max(64, (geo.size.width - 16) / CGFloat(count))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 2) {
                    ForEach(ChatFilter.allCases) { item in
                        Button {
                            chooseFilter(item)
                        } label: {
                            HStack(spacing: 4) {
                                Text(Tr(item.rawValue))
                                    .font(pfStyled(size: 14,
                                                   weight: chatFilter == item ? .semibold : .medium))
                                    .lineLimit(1)
                                let count = unreadCounts[item, default: 0]
                                if count > 0 {
                                    Text(UnreadBadgeText.value(count))
                                        .font(pfStyled(size: 9.5, weight: .semibold))
                                        .monospacedDigit()
                                        .tracking(
                                            UnreadBadgeText.isOverflow(count)
                                                ? -0.7 : 0
                                        )
                                        .padding(.horizontal, count > 9 ? 5 : 3.5)
                                        .frame(height: 16)
                                        .background(
                                            Capsule()
                                                .fill(ChatNotificationVisual.gradient)
                                        )
                                        .foregroundStyle(.white)
                                }
                            }
                            .foregroundStyle(chatFilter == item
                                             ? ChatListVisual.selectedChipInk
                                             : ChatListVisual.chipInk)
                            .frame(width: itemWidth - 2, height: 31)
                            .background {
                                if chatFilter == item {
                                    Capsule()
                                        .fill(ChatListVisual.selectedChipFill)
                                        .matchedGeometryEffect(id: "chatFilterSelection",
                                                               in: filterSelectionNS)
                                }
                            }
                            .contentShape(Capsule())
                        }
                        .buttonStyle(ChatFilterChipPressStyle())
                    }
                }
                .padding(.horizontal, 8)
                .frame(minWidth: geo.size.width, alignment: .leading)
            }
        }
        .padding(.leading, L.safeLeft)
        .padding(.trailing, L.safeRight)
        .padding(.top, 7)
        .padding(.bottom, 5)
        .frame(height: chatFilterH)
        .background(chatsTopFill.ignoresSafeArea(edges: .horizontal))
        .zIndex(2)
    }

    private func openRow(_ chat: Chat) {
        SystemHaptics.selection()
        if let official = OfficialAccountState.chat(chat) {
            openOfficial(official)
            return
        }
        InteractionKernel.shared.begin(page: "chat", id: chat.id)
        pushChatRoute(chat)
    }

    private func openOfficial(_ account: OfficialAccountState) {
        guard let destination = officialAccounts.open(account) else { return }
        switch destination {
        case .chat(let chatId):
            if let chat = activeChatSource.first(where: { $0.id == chatId }) {
                InteractionKernel.shared.begin(page: "chat", id: chat.id)
                pushChatRoute(chat)
            }
        case .announcements:
            showOfficialConversation = true
        case .pay:
            showPayOfficial = true
        case .weather:
            showWeatherConversation = true
        case .officialAccount(let accountId):
            oaOpenId = accountId
            showOA = true
        case .officialList:
            showOAList = true
        }
    }

    private func pushChatRoute(_ chat: Chat) {
        if landscapeSplitActive {
            landscapePresentationRouter.dismiss()
            app.prepareChatForImmediatePresentation(chat)
            landscapeSplitChat = chat
            updateLandscapeSelection(chat.id)
            chatRouteStack = [chat.id]
            if !path.isEmpty {
                path = NavigationPath()
            }
            return
        }
        guard chatRouteStack.last != chat.id else { return }
        app.prepareChatForImmediatePresentation(chat)
        chatRouteStack = [chat.id]
        var singleChatRoute = NavigationPath()
        singleChatRoute.append(chat)
        path = singleChatRoute
    }

    private func popChatRoute(_ id: String) {
        guard chatRouteStack.last == id else { return }
        if landscapeSplitActive {
            landscapePresentationRouter.dismiss()
            landscapeSplitChat = nil
            updateLandscapeSelection(nil)
            chatRouteStack.removeAll()
            return
        }
        chatRouteStack.removeLast()
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    private func shouldUseLandscapeSplit(_ size: CGSize) -> Bool {
        size.width > size.height && size.width >= 500
    }

    private static let landscapeSplitRatioKey =
        "chris.chats.landscapeSplitRatio.v1"

    private static func storedLandscapeSplitRatio() -> CGFloat {
        let defaults = UserDefaults.standard
        guard defaults.object(
            forKey: landscapeSplitRatioKey
        ) != nil else { return 0.5 }
        return clampedLandscapeSplitRatio(
            CGFloat(defaults.double(
                forKey: landscapeSplitRatioKey
            ))
        )
    }

    private static func clampedLandscapeSplitRatio(
        _ value: CGFloat
    ) -> CGFloat {
        min(0.62, max(0.38, value))
    }

    private func setLandscapeSplitRatio(
        _ value: CGFloat,
        persist: Bool
    ) {
        let next = Self.clampedLandscapeSplitRatio(value)
        if abs(next - landscapeSplitRatio) > 0.0005 {
            landscapeSplitRatio = next
        }
        if persist {
            UserDefaults.standard.set(
                Double(next),
                forKey: Self.landscapeSplitRatioKey
            )
        }
    }

    private func syncLandscapeSplit(_ active: Bool) {
        guard landscapeSplitActive != active else { return }
        if !active {
            landscapePresentationRouter.dismiss()
            updateLandscapeSelection(nil)
        }
        landscapeSplitActive = active
        if active {
            let activeID = landscapeSplitChat?.id ?? chatRouteStack.last
            if let activeID,
               let chat = activeChatSource.first(where: { $0.id == activeID }) {
                landscapeSplitChat = chat
                updateLandscapeSelection(chat.id)
                chatRouteStack = [chat.id]
            } else {
                landscapeSplitChat = nil
                updateLandscapeSelection(nil)
                chatRouteStack.removeAll()
            }
            if !path.isEmpty {
                path = NavigationPath()
            }
        } else if let chat = landscapeSplitChat {
            landscapeSplitChat = nil
            app.prepareChatForImmediatePresentation(chat)
            chatRouteStack = [chat.id]
            var restored = NavigationPath()
            restored.append(chat)
            path = restored
        }
    }

    private func clearLandscapeSplitSelection() {
        guard landscapeSplitActive else { return }
        landscapePresentationRouter.dismiss()
        landscapeSplitChat = nil
        updateLandscapeSelection(nil)
        chatRouteStack.removeAll()
        syncLandscapeReturnDock()
    }

    private var landscapeUsesSideRail: Bool {
        L.width > L.height
            && (DeviceAdaptiveCapabilities.isPad || L.width >= 600)
    }

    private var landscapeReturnSignature: String {
        [
            landscapeSplitActive ? "1" : "0",
            landscapeSplitChat?.id ?? "",
            landscapePresentationRouter.presentation?.id.uuidString ?? "",
            String(path.count),
            showOA ? "1" : "0",
            showOAList ? "1" : "0",
            showOfficialConversation ? "1" : "0",
            showPayOfficial ? "1" : "0",
            showWeatherConversation ? "1" : "0"
        ].joined(separator: "|")
    }

    private func syncLandscapeReturnDock() {
        let center = DeviceLandscapeReturnCenter.shared
        guard landscapeUsesSideRail, landscapeSplitActive else {
            center.clear(owner: landscapeReturnOwner)
            return
        }

        if let presentation =
            landscapePresentationRouter.presentation {
            let router = landscapePresentationRouter
            center.set(owner: landscapeReturnOwner) {
                router.dismiss(id: presentation.id)
            }
            return
        }

        if !path.isEmpty {
            center.set(owner: landscapeReturnOwner) {
                path.removeLast()
            }
            return
        }

        if showOA {
            center.set(owner: landscapeReturnOwner) {
                showOA = false
            }
            return
        }
        if showOAList {
            center.set(owner: landscapeReturnOwner) {
                showOAList = false
            }
            return
        }
        if showOfficialConversation {
            center.set(owner: landscapeReturnOwner) {
                showOfficialConversation = false
            }
            return
        }
        if showPayOfficial {
            center.set(owner: landscapeReturnOwner) {
                showPayOfficial = false
            }
            return
        }
        if showWeatherConversation {
            center.set(owner: landscapeReturnOwner) {
                showWeatherConversation = false
            }
            return
        }

        if let chat = landscapeSplitChat {
            center.set(owner: landscapeReturnOwner) {
                guard landscapeSplitChat?.id == chat.id else { return }
                clearLandscapeSplitSelection()
            }
            return
        }

        center.clear(owner: landscapeReturnOwner)
    }

    private func updateLandscapeSelection(_ chatID: String?) {
        if landscapeSelection.chatID != chatID {
            landscapeSelection.chatID = chatID
        }
    }

    private var hasLandscapeAuxiliaryDestination: Bool {
        if !path.isEmpty { return true }
        return showOA
            || showOAList
            || showOfficialConversation
            || showPayOfficial
            || showWeatherConversation
    }

    @ViewBuilder
    private func landscapeChatPane(
        width: CGFloat,
        auxiliaryWidth: CGFloat
    ) -> some View {
        ZStack {
            if let chat = landscapeSplitChat {
                DeferredChatView(
                    chat: chat,
                    containedInLandscapePane: true,
                    landscapePresentationRouter:
                        landscapePresentationRouter
                ) {
                    guard landscapeSplitChat?.id == chat.id else { return }
                    clearLandscapeSplitSelection()
                }
                .id(chat.id)
                .environmentObject(app)
            } else {
                ZStack {
                    chatsPageBackground
                    VStack(spacing: 12) {
                        Image(systemName: "message")
                            .font(.system(size: 42, weight: .light))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(C.time)
                        Text(Tr("选择一个会话"))
                            .font(systemTextFont(
                                17,
                                .semibold,
                                relativeTo: .headline
                            ))
                            .foregroundStyle(C.label)
                        Text(Tr("左侧选择会话，右侧继续聊天"))
                            .font(systemTextFont(
                                13,
                                .regular,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(C.subLabel)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .frame(width: width)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .trailing
        )
        .overlay(alignment: .leading) {
            if let presentation =
                landscapePresentationRouter.presentation {
                ChatLandscapeAuxiliaryPane(
                    presentation: presentation,
                    showsBackButton: !landscapeUsesSideRail
                ) {
                    landscapePresentationRouter.dismiss(
                        id: presentation.id
                    )
                }
                .frame(width: auxiliaryWidth)
                .frame(maxHeight: .infinity)
                .transition(
                    .move(edge: .leading)
                        .combined(with: .opacity)
                )
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .animation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.38,
                    dampingFraction: 0.90,
                    blendDuration: 0.04
                ),
            value: landscapePresentationRouter.presentation?.id
        )
    }

    private func chatLandscapeDivider(
        at x: CGFloat,
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        ZStack {
            Rectangle()
                .fill(
                    Color(uiColor: .separator)
                        .opacity(0.55)
                )
                .frame(width: 0.5)
                .allowsHitTesting(false)

            Color.clear
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(
                        minimumDistance: 1,
                        coordinateSpace: .named(
                            "chat-landscape-split"
                        )
                    )
                    .onChanged { value in
                        guard width > 1 else { return }
                        setLandscapeSplitRatio(
                            value.location.x / width,
                            persist: false
                        )
                    }
                    .onEnded { value in
                        guard width > 1 else { return }
                        setLandscapeSplitRatio(
                            value.location.x / width,
                            persist: true
                        )
                    }
                )
        }
        .frame(width: 24, height: max(1, height))
        .position(x: x, y: height / 2)
        .ignoresSafeArea(edges: .bottom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Tr("调整横屏左右分栏"))
        .accessibilityValue(
            "\(Int((landscapeSplitRatio * 100).rounded()))%"
        )
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                setLandscapeSplitRatio(
                    landscapeSplitRatio + 0.04,
                    persist: true
                )
            case .decrement:
                setLandscapeSplitRatio(
                    landscapeSplitRatio - 0.04,
                    persist: true
                )
            @unknown default:
                break
            }
        }
        .zIndex(30)
    }

    private func setFilterHidden(_ hidden: Bool) {
        guard filterHidden != hidden else { return }
        withAnimation(.easeOut(duration: hidden ? 0.16 : 0.22)) {
            filterHidden = hidden
        }
    }

    private func handleScrollZone(_ zone: Int) {
        if zone == 0 {
            setFilterHidden(false)
        } else if zone >= 2 {
            setFilterHidden(true)
        }

        if zone >= 3, floorUp {
            floorUp = false
        }
    }

    private var chatListBrandTitle: String {
        (Lang.isEnglish || Lang.isRussian) ? "Star chat" : "星言"
    }

    @ViewBuilder
    private func chatListMetaSlot<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        if app.me?.ops == true {
            Color.clear
                .frame(width: ChatListVisual.minimumTimeWidth)
        } else {
            content()
                .font(NativeChatRowMetrics.swiftFont(
                    NativeChatRowMetrics.timeFontSize,
                    weight: .regular,
                    textStyle: .footnote
                ))
                .foregroundStyle(ChatListVisual.timeInk)
                .lineLimit(1)
                .minimumScaleFactor(0.86)
                .frame(minWidth: ChatListVisual.minimumTimeWidth, alignment: .trailing)
        }
    }

    @ViewBuilder
    private func digestUnreadBadge(_ count: Int) -> some View {
        let overflow = UnreadBadgeText.isOverflow(count)
        let badgeWidth: CGFloat = count > 99 ? 28 : (count > 9 ? 23 : 18)
        Text(UnreadBadgeText.value(count))
            .font(systemTextFont(overflow ? 9.5 : 10.5,
                                 .semibold,
                                 relativeTo: .caption2))
            .tracking(overflow ? -0.75 : 0)
            .foregroundStyle(.white)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.9)
            .frame(
                minWidth: badgeWidth,
                minHeight: ChatBadgeMetrics.minSide
            )
            .background(Capsule().fill(ChatNotificationVisual.gradient))
            .overlay(
                Capsule().stroke(
                    ChatListVisual.badgeRing,
                    lineWidth: ChatBadgeMetrics.ring
                )
            )
    }

    private var navTitle: String {
        return chatListBrandTitle
    }

    private var displayedChatHeaderTitle: String {
        return navTitle
    }

    private var scrolledChatHeaderTitle: String {
        let count = max(0, unreadTotal)
        return count > 0
            ? "\(displayedChatHeaderTitle)（\(count)）"
            : displayedChatHeaderTitle
    }

    private var unreadTotal: Int { app.unreadForIcon }

    private var chatHeaderState: ChatHeaderState {
        if app.offline { return .offline }
        if realtime.connected && realtime.ready { return .live }
        if refreshingChats { return .refreshing }
        if chatsJustUpdated { return .updated }
        if app.loadingChats { return .collecting }
        if app.syncing { return .updating }
        return .connecting
    }

    private var chatHeaderTint: Color {
        switch chatHeaderState {
        case .live:
            return Color(uiColor: .systemGreen)
        case .updated:
            return Color(uiColor: .systemBlue)
        case .offline:
            return Color(uiColor: .systemRed)
        case .connecting, .collecting, .refreshing, .updating:
            return Color(uiColor: .systemBlue)
        }
    }

    private var chatHeaderStatus: some View {
        Button {
            chatHeaderAction()
        } label: {
            HStack(spacing: 9) {
                ZStack(alignment: .leading) {
                    Text(chatHeaderState.title)
                        .font(systemTextFont(
                            34,
                            .bold,
                            relativeTo: .largeTitle
                        ))
                        .tracking(-0.4)
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .id(chatHeaderState)
                        .transition(
                            .asymmetric(
                                insertion: .opacity
                                    .combined(with: .offset(y: 3))
                                    .combined(with: .scale(
                                        scale: 0.97,
                                        anchor: .leading
                                    )),
                                removal: .opacity.combined(with: .offset(y: -2))
                            )
                        )
                }

                ChatConnectionOrbit(
                    state: chatHeaderState.indicatorState,
                    tint: chatHeaderTint,
                    duration: chatHeaderState.orbitDuration
                )
                .id(chatHeaderState)
                .frame(width: 26, height: 26)
                .transition(
                    .opacity.combined(
                        with: .scale(scale: 0.72, anchor: .center)
                    )
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle())
        .animation(
            reduceMotion
                ? .linear(duration: 0.01)
                : .interactiveSpring(
                    response: 0.34,
                    dampingFraction: 0.88,
                    blendDuration: 0.03
                ),
            value: chatHeaderState
        )
        .accessibilityLabel(
            chatHeaderState.title + "，" + chatHeaderState.detail
        )
        .accessibilityValue(chatHeaderState.detail)
        .accessibilityHint(Tr("轻点刷新"))
    }

    private var chatHeaderShowsStatusTitle: Bool {
        switch chatHeaderState {
        case .live, .updated:
            return headerFlashState != nil
        case .connecting, .collecting, .refreshing, .updating, .offline:
            return true
        }
    }

    private func updateHeaderFlash(_ state: ChatHeaderState) {
        headerFlashTask?.cancel()
        headerFlashState = state
        switch state {
        case .offline, .connecting, .collecting, .refreshing, .updating:
            headerFlashTask = nil
        case .live, .updated:
            headerFlashTask = Task { @MainActor in
                try? await Task.sleep(
                    nanoseconds: state == .live
                        ? 1_250_000_000
                        : 1_050_000_000
                )
                guard !Task.isCancelled,
                      chatHeaderState == state else { return }
                headerFlashState = nil
                headerFlashTask = nil
            }
        }
    }

    private var chatTopTitle: String {
        if Lang.isEnglish { return "Messages" }
        if Lang.isRussian { return "Сообщения" }
        if Lang.isJapanese { return "メッセージ" }
        return "信息"
    }

    private var chatTopControlInk: Color {
        chatsIsDark ? Color.white : ChatListVisual.iconInk
    }

    private var chatMenuGlyphTint: UIColor {
        unreadTotal > 0
            ? UIColor.white
            : UIColor(chatTopControlInk)
    }

    private var chatMenuGlassTint: UIColor? {
        unreadTotal > 0
            ? UIColor(hex: 0x0A7CFF)
            : nil
    }

    private var chatMenuPressHighlight: UIColor? {
        unreadTotal > 0
            ? UIColor.white
            : nil
    }

    private var chatComposeMenuItems: [NativeNavMenuAction] {
        [
            NativeNavMenuAction(
                id: "filter",
                title: Tr("筛选会话"),
                symbol: "line.3.horizontal.decrease.circle"
            ) {
                showChatFilterSheet = true
            },
            NativeNavMenuAction(
                id: "new-group",
                title: Tr("发起群聊"),
                symbol: "person.2.fill"
            ) {
                presentGroupCreate()
            },
            NativeNavMenuAction(
                id: "face-group",
                title: Tr("面对面建群"),
                symbol: "person.3.sequence.fill"
            ) {
                path.append("faceGroup")
            },
            NativeNavMenuAction(
                id: "add-friend",
                title: Tr("添加朋友"),
                symbol: "person.badge.plus"
            ) {
                path.append("addFriend")
            },
            NativeNavMenuAction(
                id: "scan",
                title: Tr("扫一扫"),
                symbol: "qrcode.viewfinder"
            ) {
                showScan = true
            },
            NativeNavMenuAction(
                id: "pay-code",
                title: Tr("收付款"),
                symbol: "creditcard.fill"
            ) {
                showPayCode = true
            },
            NativeNavMenuAction(
                id: "switch-account",
                title: Tr("切换账号"),
                symbol: "person.crop.circle"
            ) {
                NotificationCenter.default.post(
                    name: .chrisOpenAccountSidebar,
                    object: nil
                )
            }
        ]
    }

    private var chatTopHeader: some View {
        ZStack {
            Group {
                if chatHeaderShowsStatusTitle {
                    chatHeaderStatus
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                        .padding(.trailing, 104)
                        .transition(
                            .opacity.combined(with: .offset(y: 3))
                        )
                } else if chatTopScrolled > 0 {
                    Button {
                        chatHeaderAction()
                    } label: {
                        Text(scrolledChatHeaderTitle)
                            .font(systemTextFont(
                                17,
                                .semibold,
                                relativeTo: .headline
                            ))
                            .tracking(-0.18)
                            .foregroundStyle(C.label)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                            .matchedGeometryEffect(
                                id: "chat-header-brand-title",
                                in: chatHeaderTitleNS
                            )
                            .frame(
                                maxWidth: .infinity,
                                alignment: .center
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(XDesignPressStyle())
                    .accessibilityLabel(scrolledChatHeaderTitle)
                    .accessibilityValue(
                        headerFlashState?.detail
                            ?? chatHeaderState.detail
                    )
                    .accessibilityHint(Tr("轻点刷新"))
                    .transition(.opacity)
                } else {
                    Button {
                        chatHeaderAction()
                    } label: {
                        Text(displayedChatHeaderTitle)
                            .font(systemTextFont(
                                34,
                                .bold,
                                relativeTo: .largeTitle
                            ))
                            .tracking(-0.4)
                            .foregroundStyle(C.label)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                            .matchedGeometryEffect(
                                id: "chat-header-brand-title",
                                in: chatHeaderTitleNS
                            )
                            .frame(
                                maxWidth: .infinity,
                                alignment: .leading
                            )
                            .padding(.trailing, 104)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(XDesignPressStyle())
                    .accessibilityLabel(displayedChatHeaderTitle)
                    .accessibilityValue(
                        headerFlashState?.detail
                            ?? chatHeaderState.detail
                    )
                    .accessibilityHint(Tr("轻点刷新"))
                    .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 8) {
                Spacer(minLength: 0)

                NativeNavMenuButton(
                    title: unreadTotal > 0
                        ? "\(Tr("更多")) · \(UnreadBadgeText.value(unreadTotal)) \(Tr("条未读通知"))"
                        : Tr("更多"),
                    symbol: "square.and.pencil",
                    tint: chatMenuGlyphTint,
                    items: chatComposeMenuItems,
                    showsGlassBackground: true,
                    pressHighlight: chatMenuPressHighlight,
                    glassTint: chatMenuGlassTint
                )
                .frame(width: 44, height: 44)
                .overlay(alignment: .topTrailing) {
                    if unreadTotal > 0 {
                        nativeUnreadTotalBadge
                            .offset(x: 3, y: -3)
                            .transition(
                                .scale(
                                    scale: 0.72,
                                    anchor: .topTrailing
                                )
                                .combined(with: .opacity)
                            )
                    }
                }
                .animation(
                    reduceMotion
                        ? nil
                        : .interactiveSpring(
                            response: 0.34,
                            dampingFraction: 0.76,
                            blendDuration: 0.04
                        ),
                    value: unreadTotal
                )

                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    NotificationCenter.default.post(
                        name: .chrisOpenAccountSidebar,
                        object: nil
                    )
                } label: {
                    Avatar(
                        path: app.me?.avatarPath ?? "",
                        size: 36,
                        radius: 18,
                        circle: true
                    )
                    .frame(width: 44, height: 44)
                    .background {
                        NativeUltraThinFrostedSurface(
                            shape: AnyShape(Circle()),
                            showsEdge: true
                        )
                    }
                    .clipShape(Circle())
                }
                .buttonStyle(ChatChromeIconPressStyle())
                .accessibilityLabel(Tr("打开账户侧边栏"))
            }
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: chatsContentMaxWidth)
        .frame(maxWidth: .infinity)
        .frame(height: chatsHeaderH)
        .animation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.42,
                    dampingFraction: 0.86,
                    blendDuration: 0.04
                ),
            value: chatHeaderShowsStatusTitle
        )
        .animation(.easeOut(duration: 0.16), value: chatHeaderState)
        .animation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.38,
                    dampingFraction: 0.82,
                    blendDuration: 0.04
                ),
            value: chatTopScrolled
        )
    }

    private var nativeUnreadTotalBadge: some View {
        Text(UnreadBadgeText.value(unreadTotal))
            .font(pfStyled(size: 11.5, weight: .semibold))
            .foregroundStyle(.white)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .padding(.horizontal, unreadTotal > 9 ? 5 : 0)
            .frame(
                minWidth: ChatBadgeMetrics.minSide,
                minHeight: ChatBadgeMetrics.minSide
            )
            .background(Capsule().fill(ChatNotificationVisual.gradient))
            .clipShape(Capsule())
            .overlay(
                Capsule().stroke(
                    ChatListVisual.badgeRing,
                    lineWidth: ChatBadgeMetrics.ring
                )
            )
            .accessibilityHidden(true)
    }

    private var chatsSearchBar: some View {
        let restingWidth = min(
            chatsContentMaxWidth,
            max(
                IOS27SearchControlMetrics.expandedMinWidth,
                L.width - 32
            )
        )
        return IOS27ConversationSearchControl(
            title: Tr("搜索"),
            ink: festivalChatsSearchInk,
            tint: chatsSearchGlassTint,
            width: restingWidth,
            presentation: .compact
        ) {
            showSearch = true
        }
        .frame(maxWidth: chatsContentMaxWidth)
        .frame(maxWidth: .infinity)
        .frame(height: chatsSearchH)
    }

    private var chatsExpandedSearchBar: some View {
        let expandedWidth = min(
            chatsContentMaxWidth,
            max(
                IOS27SearchControlMetrics.expandedMinWidth,
                L.width - 32
            )
        )
        return IOS27ConversationSearchControl(
            title: Tr("搜索会话、联系人与消息"),
            ink: festivalChatsSearchInk,
            tint: chatsSearchGlassTint,
            width: expandedWidth,
            presentation: .expanded
        ) {
            showSearch = true
        }
        .frame(maxWidth: chatsContentMaxWidth)
        .frame(maxWidth: .infinity)
        .frame(height: chatsSearchH)
    }

    private var chatsPinnedSearchOverlay: some View {
        ZStack {
            if chatSearchPinned {
                chatsExpandedSearchBar
                    .transition(
                        .asymmetric(
                            insertion: .move(edge: .top)
                                .combined(with: .opacity),
                            removal: .opacity
                        )
                    )
            }
        }
        .frame(height: chatsSearchH)
        .allowsHitTesting(chatSearchPinned)
        .animation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.36,
                    dampingFraction: 0.84,
                    blendDuration: 0.04
                ),
            value: chatSearchPinned
        )
    }

    private var chatsHeaderBackdrop: some View {
        VStack(spacing: 0) {
            chatsHeaderBackdropFill
                .frame(height: L.safeTop + chatsHeaderH + chatsSearchH + 24)
            Spacer(minLength: 0)
        }
        .overlay(alignment: .top) {
            if let occasion = festivalOccasion {
                ZStack {
                    occasion.theme.headerGradient(dark: chatsIsDark)
                    FestivalAtmosphereBackdrop(
                        theme: occasion.theme,
                        mode: .conversation,
                        dark: chatsIsDark
                    )
                    .opacity(
                        occasion.kind == .winter
                            ? (chatsIsDark ? 0.48 : 0.60)
                            : (chatsIsDark ? 0.66 : 0.76)
                    )
                }
                .frame(
                    height: L.safeTop + chatsHeaderH + chatsSearchH + 246
                )
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .white, location: 0),
                            .init(color: .white.opacity(0.82), location: 0.42),
                            .init(color: .white.opacity(0.20), location: 0.78),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
    }

    private var chatsPageBackground: some View {
        chatsTopFill
            .ignoresSafeArea()
    }

    private var pullDots: some View {
        let p = floorUp ? 100 : pullDown
        return HStack(spacing: 7) {
            ForEach(0..<3, id: \.self) { i in

                let step = floorPull * CGFloat(i + 1) / 3
                let lit = min(1, max(0, p / step))
                Circle()
                    .fill(C.label.opacity(0.18 + 0.72 * lit))
                    .frame(width: 7, height: 7)
                    .scaleEffect(0.72 + 0.28 * lit)
                    .animation(.easeOut(duration: 0.14), value: pullDown)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var floorBounce: Bool { UIConfig.num("floorPopBounce", 1) > 0 }

    private var floorAnimDur: Double { max(0.08, Double(UIConfig.num("floorAnim", 0.42))) }

    private var floorHaptic: Int { Int(UIConfig.num("floorHaptic", 3)) }

    private func floorImpact(_ level: Int) {
        guard floorHaptic > 0 else { return }
        switch min(level, floorHaptic) {
        case 1: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case 2: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        default: UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        }
    }

    private var floorInset: CGFloat {
        floorUp ? 0 : L.safeTop + chatsHeaderH + chatsSearchH
    }

    private var floorBottomHNow: CGFloat {
        let v = UIConfig.num("floorBottomH", 0)
        if v > 0 { return v }
        return 54 + L.safeBottom
    }

    private var floorIconProg: CGFloat {
        min(1, max(0, pullDown - floorPull) / 60)
    }

    private var floorAnim: Animation {
        floorBounce
            ? .spring(response: floorAnimDur, dampingFraction: 0.76)
            : .easeOut(duration: floorAnimDur)
    }

    private var skyStatusLight: Bool {
        guard floorUp || pullDown > 8 else { return false }
        let look = MallWeatherLook.current(mallWeather)
        return look.phase.isNight || look.isThunder
    }

    private var navFadeForFloor: Double {
        if floorUp { return 0 }
        let p: CGFloat = pullDown / max(1, floorPull)
        let v: CGFloat = max(0, 1 - p)
        return Double(min(1, v))
    }

    private var floorReveal: CGFloat {

        let full = L.height

        let top = max(240, full)
        if floorUp { return top }

        if pullDown > 0.5 { return min(pullDown, top) }
        return 0
    }

    @ViewBuilder private var miniFloor: some View {

        let t: CGFloat = floorUp ? 1 : min(1, pullDown / max(1, floorPull))

        let look = MallWeatherLook.current(mallWeather)
        VStack(spacing: 10) {

            Color.clear.frame(height: floorUp ? (L.safeTop + 8) : 0)

            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(floorGreeting).font(pf(17, .medium)).foregroundColor(look.ink)
                    HStack(spacing: 4) {
                        Image(systemName: look.icon).font(.system(size: 11.5, weight: .semibold))
                        Text(floorWeatherLine(look)).font(pf(12.5))
                    }
                    .foregroundColor(look.inkSoft)
                }
                Spacer(minLength: 0)
                Button { showFloorCity = true } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "location.fill").font(.system(size: 11, weight: .semibold))
                        Text(floorCity.display).font(pf(13)).lineLimit(1)
                        Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(look.ink)
                    .padding(.horizontal, 11).frame(height: 30)
                    .background(Capsule().fill(look.cardFill))
                    .overlay(Capsule().stroke(look.cardStroke, lineWidth: 0.6))
                    .contentShape(Rectangle())
                }
                .buttonStyle(XDesignPressStyle())
            }
            .padding(.horizontal, 22)
            .modifier(FloorPop(up: floorUp, t: t, delay: 0.02))

            Color.clear.frame(height: 12)

            HStack(spacing: 6) {
                Spacer(minLength: 0)
                Image(systemName: "magnifyingglass").font(.system(size: 13.5, weight: .medium))
                Text(Tr("搜索小程序")).font(pf(14.5))
                Spacer(minLength: 0)
            }
            .foregroundColor(look.inkSoft)
            .padding(.horizontal, 10)
            .frame(height: 38)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(look.cardFill))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(look.cardStroke, lineWidth: 0.6))
            .padding(.horizontal, 22)
            .contentShape(Rectangle())

            .onTapGesture { showAppSearch = true }
            .modifier(FloorPop(up: floorUp, t: t, delay: 0.04))

            Color.clear.frame(height: 18)

            if !floorRecentApps.isEmpty {
                floorCard(look: look) {
                    floorGroup(title: Tr("最近使用的小程序"), more: true,
                               apps: floorRecentApps, look: look, t: t, delay: 0.06)
                }
            }

            if !floorActions.isEmpty {
                Color.clear.frame(height: 12)

                floorCard(look: look) {
                    floorGroup(title: Tr("快捷入口"), more: false,
                               apps: [], actions: floorActions, look: look, t: t, delay: 0.28)
                }
            }

            Spacer(minLength: 0)

            Button {
                withAnimation(floorAnim) { floorUp = false }
            } label: {
                HStack(spacing: 0) {

                    Text(navTitle)

                        .font(pf(17, .medium))
                        .foregroundColor(look.ink)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 16)

                .frame(height: max(44, floorBottomHNow))
                .frame(maxWidth: .infinity)
                .background(

                    look.darkInk ? Color.white.opacity(0.34) : Color.black.opacity(0.18)
                )
                .clipShape(RoundedRectangle(cornerRadius: max(0, UIConfig.num("floorBottomRadius", 14)),
                                            style: .continuous))
                .padding(.horizontal, 10)
                .shadow(color: .black.opacity(0.25), radius: 8, y: -3)
                .contentShape(Rectangle())
            }
            .buttonStyle(XDesignPressStyle())
            .modifier(FloorPop(up: floorUp, t: t, delay: 0.24))
        }
        .padding(.top, 8)
        .frame(maxWidth: .infinity)

    }

    private func floorItem(_ title: String, _ symbol: String, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            VStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(C.label)
                Text(Tr(title))
                    .font(pf(12))
                    .foregroundColor(C.subLabel)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle())
    }

    @ViewBuilder private func floorCard<V: View>(look: MallWeatherLook,
                                                 @ViewBuilder _ content: () -> V) -> some View {
        VStack(spacing: 0) { content() }
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(look.cardFill))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(look.cardStroke, lineWidth: 0.6))
            .padding(.horizontal, 14)
    }

    private var floorGreeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<11:  return Tr("早上好")
        case 11..<14: return Tr("中午好")
        case 14..<18: return Tr("下午好")
        case 18..<23: return Tr("晚上好")
        default:      return Tr("夜深了")
        }
    }

    private func floorWeatherLine(_ l: MallWeatherLook) -> String {
        if mallWeather.failed { return Tr("天气暂时拿不到") }
        let name: String
        switch l.cond {
        case "clear":    name = "晴"
        case "partly":   name = "少云"
        case "cloudy":   name = "多云"
        case "overcast": name = "阴"
        case "fog":      name = "雾"
        case "drizzle":  name = "小雨"
        case "rain":     name = "雨"
        case "snow":     name = "雪"
        case "thunder":  name = "雷雨"
        default:         name = "多云"
        }
        return name + " " + String(Int(round(mallWeather.temp))) + "°"
    }

    private func floorGroup(title: String, more: Bool, apps: [MiniApp],
                            actions: [(String, String, String)] = [],
                            look: MallWeatherLook,
                            t: CGFloat, delay: Double) -> some View {

        let cells: [AnyView] = apps.isEmpty
            ? actions.map { AnyView(floorActionCell($0, look: look, t: t, delay: delay)) }
            : apps.map { AnyView(floorAppCell($0, look: look, t: t, delay: delay)) }
        let rows = stride(from: 0, to: cells.count, by: 4).map {
            Array(cells[$0..<min($0 + 4, cells.count)])
        }
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(title).font(pf(12.5)).foregroundColor(look.inkSoft)
                Spacer(minLength: 0)
                if more {
                    Text(Tr("更多") + " ›")
                        .font(pf(12.5))
                        .foregroundColor(look.inkSoft)
                        .contentShape(Rectangle())
                        .onTapGesture { path.append("miniapps") }
                }
            }
            .padding(.horizontal, 33)
            .modifier(FloorPop(up: floorUp, t: t, delay: delay))

            Color.clear.frame(height: 14)
            VStack(spacing: 14) {
                ForEach(rows.indices, id: \.self) { r in
                    HStack(spacing: 0) {
                        ForEach(0..<4, id: \.self) { c in
                            if c < rows[r].count {
                                rows[r][c]
                            } else {
                                Color.clear.frame(maxWidth: .infinity)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 21)
        }
    }

    private func floorAppCell(_ mini: MiniApp, look: MallWeatherLook,
                              t: CGFloat, delay: Double) -> some View {
        Button { app.launchMiniApp(mini) } label: {
            VStack(spacing: 11) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: 0x2B2F3A), Color(hex: 0x171B22)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                    Text(mini.iconText).font(pfStyled(size: 24))
                    if let cv = mini.cover, !cv.isEmpty {
                        RemoteImage(path: cv)
                            .frame(width: 48, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
                .frame(width: 48, height: 48)
                Text(mini.name)
                    .font(pf(12))
                    .foregroundColor(look.inkSoft)
                    .lineLimit(1)
                    .frame(width: 78)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle())
        .modifier(FloorPop(up: floorUp, t: t, delay: delay))
        .scaleEffect(floorIconScaleNow, anchor: .center)
    }

    private func floorActionCell(_ it: (String, String, String), look: MallWeatherLook,
                                 t: CGFloat, delay: Double) -> some View {
        Button { runMiniApp(it.0) } label: {
            VStack(spacing: 11) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(look.darkInk ? Color.white.opacity(0.72) : Color.white.opacity(0.14))
                    Image(systemName: it.2)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(look.ink)
                }
                .frame(width: 48, height: 48)
                Text(Tr(it.1))
                    .font(pf(12))
                    .foregroundColor(look.inkSoft)
                    .lineLimit(1)
                    .frame(width: 78)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle())
        .modifier(FloorPop(up: floorUp, t: t, delay: delay))
        .scaleEffect(floorIconScaleNow, anchor: .center)
    }

    private var floorIconScaleNow: CGFloat {
        let s0 = UIConfig.num("floorIconScale", 0.45)
        return floorUp ? 1 : (s0 + (1 - s0) * floorIconProg)
    }

    private var floorRecentApps: [MiniApp] {
        guard !floorApps.isEmpty else { return [] }

        return Array(floorApps.filter { $0.id != "office" }.prefix(8))
    }

    private var miniApps: [(String, String, String)] {
        let raw = UIConfig.text("miniApps", "")
        var out: [(String, String, String)] = []
        for line in raw.split(separator: "\n") {
            let parts = line.split(separator: "|").map { String($0).trimmingCharacters(in: .whitespaces) }
            if parts.count >= 3, !parts[0].isEmpty {
                out.append((parts[0], parts[1], parts[2]))
            }
        }
        if out.isEmpty {
            return [("scan", "扫一扫", "qrcode.viewfinder"),
                    ("pay", "收付款", "creditcard"),
                    ("search", "搜一搜", "magnifyingglass"),
                    ("group", "发起群聊", "person.2.fill")]
        }
        return Array(out.prefix(4))
    }

    private var floorActions: [(String, String, String)] { miniApps }

    private func runMiniApp(_ action: String) {
        switch action {
        case "scan": showScan = true
        case "pay": showPayCode = true
        case "search": showSearch = true
        case "group": presentGroupCreate()
        default: app.show(Tr("这个入口还没接"))
        }
    }

    @ViewBuilder private var chatsCardBackground: some View {
        RoundedRectangle(cornerRadius: chatsCardRadius, style: .continuous)
            .fill(chatsCardFill)
            .shadow(color: Color.black.opacity(scheme == .dark ? 0.22 : 0.07),
                    radius: 16, x: 0, y: 7)
    }

    private var officialRowName: String {
        let custom = UIConfig.text("officialRowName", "").trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? Tr("官方公告") : custom
    }

    private var officialRowDisplayName: String {
        officialRowDisplayName(for: officialRowName)
    }

    private var officialRowSubtitle: String {
        let fallback = Tr("平台公告、安全学堂与反诈提醒")
        let custom = UIConfig.text("officialRowSubtitle", "").trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? fallback : custom
    }

    private var officialRowAvatar: String {
        if !localOfficialRowAvatar.isEmpty { return localOfficialRowAvatar }
        return UIConfig.text("officialRowAvatar", "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func officialRowTimeKey(_ key: String) -> String {
        "chris.officialConversationTime." + key
    }

    private func officialRowStamp(_ key: String) -> String {
        if key == "digest" {
            return officialAccounts.digestActivityAt
                ?? TimeFmt.isoFrac.string(from: Date())
        }
        let defaultsKey = officialRowTimeKey(key)
        var stamp = UserDefaults.standard.string(forKey: defaultsKey) ?? ""
        if stamp.isEmpty {
            stamp = TimeFmt.isoFrac.string(from: Date())
            UserDefaults.standard.set(stamp, forKey: defaultsKey)
        }
        return stamp
    }

    private func officialRowTime(_ key: String) -> String {
        let stamp = officialRowStamp(key)
        return TimeFmt.listConversation(stamp)
    }

    private func markOfficialRowTime(_ key: String) {
        UserDefaults.standard.set(
            TimeFmt.isoFrac.string(from: Date()),
            forKey: officialRowTimeKey(key)
        )
    }

    private func unpinOfficialRow(_ kind: OfficialAccountKind) {
        UISelectionFeedbackGenerator().selectionChanged()
        officialAccounts.setBuiltInVisible(kind, visible: false)
        app.show(Tr("已取消官方号置顶"))
    }

    private var sortedOfficialRowKeys: [String] {
        let priority = [
            "digest": 4,
            "official": 3,
            "weather": 2,
            "pay": 1
        ]
        var keys: [String] = []
        if officialAccounts.hasDigestAccounts,
           officialAccounts.builtInVisible(.digest) {
            keys.append("digest")
        }
        if officialAccounts.builtInVisible(.announcements) {
            keys.append("official")
        }
        if officialAccounts.builtInVisible(.weather) {
            keys.append("weather")
        }
        if officialAccounts.builtInVisible(.pay) { keys.append("pay") }
        return keys.sorted { lhs, rhs in
            let left = priority[lhs, default: 0]
            let right = priority[rhs, default: 0]
            if left != right { return left > right }
            return lhs < rhs
        }
    }

    private var officialConversationRow: some View {
        ZStack(alignment: .trailing) {
            Button {
                markOfficialRowTime("official")
                openOfficial(.announcements(
                    title: officialRowName,
                    subtitle: officialRowSubtitle,
                    avatar: officialRowAvatar,
                    activityAt: officialRowStamp("official")
                ))
            } label: {
                HStack(spacing: ChatListVisual.avatarGap) {
                    if officialRowAvatar.isEmpty {
                        ZStack {
                            Circle()
                                .fill(OfficialRowVisual.officialAvatar)
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [Color.white.opacity(0.12), .clear],
                                        center: .topLeading,
                                        startRadius: 0,
                                        endRadius: ChatListVisual.avatarSize * 0.68
                                    )
                                )
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: ChatListVisual.avatarSize * 0.40,
                                              weight: .semibold))
                                .foregroundStyle(.white.opacity(0.94))
                            Circle()
                                .strokeBorder(OfficialRowVisual.avatarRim, lineWidth: 0.7)
                        }
                        .frame(width: ChatListVisual.avatarSize,
                               height: ChatListVisual.avatarSize)
                        .shadow(color: Color.black.opacity(0.16), radius: 3, y: 1.5)
                    } else {
                        Avatar(path: officialRowAvatar,
                               size: ChatListVisual.avatarSize,
                               radius: 14,
                               circle: true)
                    }

                    ChatListTextColumn {
                        Text(officialRowDisplayName)
                            .font(systemTextFont(
                                17,
                                .semibold,
                                relativeTo: .headline
                            ))
                            .foregroundStyle(
                                chatsIsDark ? Color(hex: 0xFAFAFC) : ChatListVisual.ink
                            )
                            .shadow(
                                color: chatsIsDark ? Color.black.opacity(0.22) : Color.clear,
                                radius: 0.45,
                                y: 0.5
                            )
                            .lineLimit(1)
                    } subtitle: {
                        Text(officialRowSubtitle)
                            .font(systemTextFont(
                                15,
                                .regular,
                                relativeTo: .subheadline
                            ))
                            .foregroundStyle(ChatListVisual.conversationPreviewInk)
                            .lineLimit(1)
                    } meta: {
                        chatListMetaSlot {
                            Text(officialRowTime("official"))
                        }
                    }
                }
                .padding(.leading, ChatListVisual.rowLeading)
                .padding(.trailing, ChatListVisual.trailing)
                .frame(height: ChatListVisual.rowHeight)
                .background(festivalChatsRowFill)
                .contentShape(Rectangle())
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(festivalChatsRule)
                        .frame(height: 0.5)
                        .padding(.leading, ChatListVisual.dividerLeading)
                }
            }
            .buttonStyle(XDesignPressStyle())
            .accessibilityLabel(officialRowDisplayName)
            .accessibilityHint(Tr("查看官方公告和反诈课堂"))
            .contextMenu {
                Button {
                    unpinOfficialRow(.announcements)
                } label: {
                    Label(Tr("取消置顶"), systemImage: "pin.slash")
                }
            }

            if app.me?.ops == true {
                Menu {
                    Button {
                        showOfficialAdminEditor = true
                    } label: {
                        Label(Tr("编辑官方账号"), systemImage: "square.and.pencil")
                    }
                    Button {
                        showOfficialIconPicker = true
                    } label: {
                        Label(Tr("更换头像"), systemImage: "photo.badge.plus")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle.fill")
                        .font(.system(size: 21, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 38, height: 38)
                        .background(C.floatingSurface, in: Circle())
                }
                .padding(.trailing, 12)
                .accessibilityLabel(Tr("管理官方账号"))
            }
        }
    }

    private var digestConversationRow: some View {
        Button {
            let count = officialAccounts.digestAccounts.count
            openOfficial(.digest(
                title: Tr("订阅号消息"),
                subtitle: "\(count) " + Tr("个订阅号"),
                unread: officialAccounts.digestUnread,
                activityAt: officialAccounts.digestActivityAt
            ))
        } label: {
            HStack(spacing: ChatListVisual.avatarGap) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(hex: 0x20C7A4),
                                    Color(hex: 0x147E75)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: ChatListVisual.avatarSize * 0.36,
                                      weight: .semibold))
                        .foregroundStyle(.white.opacity(0.95))
                    Circle()
                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 0.7)
                }
                .frame(width: ChatListVisual.avatarSize,
                       height: ChatListVisual.avatarSize)
                .shadow(color: Color.black.opacity(0.14), radius: 3, y: 1.5)
                .overlay(alignment: .topTrailing) {
                    if officialAccounts.digestUnread > 0 {
                        digestUnreadBadge(officialAccounts.digestUnread)
                            .offset(x: 2, y: -2)
                            .allowsHitTesting(false)
                    }
                }

                ChatListTextColumn {
                    Text(Tr("订阅号消息"))
                        .font(systemTextFont(17, .semibold, relativeTo: .headline))
                        .foregroundStyle(ChatListVisual.ink)
                        .lineLimit(1)
                } subtitle: {
                    Text("\(officialAccounts.digestAccounts.count) "
                         + Tr("个订阅号"))
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(ChatListVisual.conversationPreviewInk)
                        .lineLimit(1)
                } meta: {
                    chatListMetaSlot {
                        Text(officialRowTime("digest"))
                    }
                }
            }
            .padding(.leading, ChatListVisual.rowLeading)
            .padding(.trailing, ChatListVisual.trailing)
            .frame(height: ChatListVisual.rowHeight)
            .background(festivalChatsRowFill)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(festivalChatsRule)
                    .frame(height: 0.5)
                    .padding(.leading, ChatListVisual.dividerLeading)
            }
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(Tr("订阅号消息"))
        .accessibilityHint(Tr("查看已关注的订阅号"))
        .contextMenu {
            Button {
                unpinOfficialRow(.digest)
            } label: {
                Label(Tr("取消置顶"), systemImage: "pin.slash")
            }
        }
    }

    private var weatherRowName: String {
        let custom = UIConfig.text("weatherRowName", "").trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? Tr("星言天气") : custom
    }

    private var weatherRowSubtitle: String {
        let fallback = Tr("今日天气、温度与出行提醒")
        let custom = UIConfig.text("weatherRowSubtitle", "").trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? fallback : custom
    }

    private var weatherRowLook: MallWeatherLook {
        MallWeatherLook.current(mallWeather)
    }

    private var weatherRowLiveSubtitle: String {
        let custom = UIConfig.text(
            "weatherRowSubtitle",
            ""
        ).trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty { return custom }
        if mallWeather.failed { return Tr("天气暂时拿不到") }
        return weatherRowLook.conditionName
            + " · "
            + floorCity.display
    }

    private var weatherRowTemperature: String {
        guard !mallWeather.failed else { return "—" }
        let value = weatherFahrenheit
            ? mallWeather.temp * 9 / 5 + 32
            : mallWeather.temp
        return "\(Int(value.rounded()))°"
    }

    private func weatherRowGradient(
        _ look: MallWeatherLook
    ) -> LinearGradient {
        let colors: [Color]
        if look.isThunder || look.isRain || look.isDrizzle {
            colors = [
                Color(hex: 0x607A9F),
                Color(hex: 0x2C466E)
            ]
        } else if look.isSnow {
            colors = [
                Color(hex: 0x8FC7E8),
                Color(hex: 0x4B79A5)
            ]
        } else if look.isFog || look.isOvercast || look.isCloudy {
            colors = [
                Color(hex: 0x86A3C3),
                Color(hex: 0x45678E)
            ]
        } else {
            switch look.phase {
            case .night:
                colors = [
                    Color(hex: 0x314987),
                    Color(hex: 0x14214B)
                ]
            case .dawn, .dusk:
                colors = [
                    Color(hex: 0xF18A62),
                    Color(hex: 0x8759A8)
                ]
            case .day:
                colors = [
                    Color(hex: 0x55B2FF),
                    Color(hex: 0x1769D8)
                ]
            }
        }
        return LinearGradient(
            colors: colors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var weatherRowAvatar: String {
        if !localWeatherRowAvatar.isEmpty { return localWeatherRowAvatar }
        return UIConfig.text("weatherRowAvatar", "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var payOfficialRowName: String {
        let custom = UIConfig.text("payOfficialRowName", "").trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? Tr("星言支付") : custom
    }

    private var payOfficialRowSubtitle: String {
        let fallback = Tr("收付款、账单与支付安全")
        let custom = UIConfig.text("payOfficialRowSubtitle", "").trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? fallback : custom
    }

    private var payOfficialRowAvatar: String {
        if !localPayOfficialAvatar.isEmpty { return localPayOfficialAvatar }
        return UIConfig.text("payOfficialRowAvatar", "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var payOfficialConversationPreview: String {
        guard let entry = payOfficialPreviewEntry else {
            return payOfficialRowSubtitle
        }
        let title = entry.reason.isEmpty
            ? (entry.direction == "in" ? Tr("收款") : Tr("付款"))
            : entry.reason
        let sign = entry.direction == "in" ? "+" : "-"
        return title + " · " + sign + "¥" + moneyFmt(abs(entry.delta))
    }

    private var payOfficialConversationTime: String {
        guard let entry = payOfficialPreviewEntry else {
            return officialRowTime("pay")
        }
        return TimeFmt.listConversation(entry.at)
    }

    private var payOfficialPreviewSignature: String {
        guard let entry = payOfficialPreviewEntry else { return "fallback" }
        return [
            entry.id,
            entry.reason,
            entry.at,
            entry.direction,
            String(entry.delta)
        ].joined(separator: "|")
    }

    /// 支付行跟随统一会话行高，不再单独重复缩放字号。
    private var payOfficialConversationRowHeight: CGFloat {
        max(
            ChatListVisual.rowHeight,
            ceil(ChatListVisual.rowHeight * max(1, fontScale))
        )
    }

    private var fontScale: CGFloat {
        AppFontPrefs.scale
    }

    private var payOfficialConversationRow: some View {
        ZStack(alignment: .trailing) {
            Button {
                markOfficialRowTime("pay")
                openOfficial(.pay(
                    title: payOfficialRowName,
                    subtitle: payOfficialConversationPreview,
                    avatar: payOfficialRowAvatar,
                    unread: 0,
                    activityAt: payOfficialPreviewEntry?.at
                        ?? officialRowStamp("pay")
                ))
            } label: {
                HStack(spacing: ChatListVisual.avatarGap) {
                    if payOfficialRowAvatar.isEmpty {
                        StarPayAvatar(size: ChatListVisual.avatarSize)
                            .overlay {
                                Circle()
                                    .stroke(PayVisual.tint.opacity(0.20),
                                            lineWidth: 0.8)
                            }
                            .overlay(alignment: .bottomTrailing) {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 7.5, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 15, height: 15)
                                    .background(PayVisual.tint, in: Circle())
                                    .overlay {
                                        Circle().stroke(ChatListVisual.badgeRing,
                                                        lineWidth: 1.2)
                                    }
                                    .offset(x: 1.5, y: 1.5)
                            }
                    } else {
                        Avatar(path: payOfficialRowAvatar, size: ChatListVisual.avatarSize,
                               radius: 14, circle: true)
                    }

                    VStack(alignment: .leading,
                           spacing: NativeChatRowMetrics.titlePreviewSpacing) {
                        HStack(spacing: 5) {
                            Text(payOfficialRowName)
                                .font(systemTextFont(
                                    17,
                                    .semibold,
                                    relativeTo: .headline
                                ))
                                .foregroundStyle(ChatListVisual.ink)
                                .lineLimit(1)
                        }
                        Text(payOfficialConversationPreview)
                            .font(systemTextFont(ChatListVisual.previewFontSize,
                                                 .regular,
                                                 relativeTo: .subheadline))
                            .foregroundStyle(ChatListVisual.conversationPreviewInk)
                            .lineLimit(1)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)
                    Spacer(minLength: 8)
                    chatListMetaSlot {
                        Text(payOfficialConversationTime)
                    }
                }
                .padding(.leading, ChatListVisual.rowLeading)
                .padding(.trailing, ChatListVisual.trailing)
                .frame(height: payOfficialConversationRowHeight)
                .background(festivalChatsRowFill)
                .contentShape(Rectangle())
                .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(festivalChatsRule)
                    .frame(height: 0.5)
                    .padding(.leading, ChatListVisual.dividerLeading)
                }
            }
            .buttonStyle(XDesignPressStyle())
            .accessibilityLabel(payOfficialRowName)
            .accessibilityHint(Tr("查看收付款和账单"))
            .contextMenu {
                Button {
                    unpinOfficialRow(.pay)
                } label: {
                    Label(Tr("取消置顶"), systemImage: "pin.slash")
                }
            }

            if app.me?.ops == true {
                Menu {
                    Button {
                        showPayOfficialAdminEditor = true
                    } label: {
                        Label(Tr("编辑支付官方号"), systemImage: "square.and.pencil")
                    }
                    Button {
                        showPayOfficialIconPicker = true
                    } label: {
                        Label(Tr("更换头像"), systemImage: "photo.badge.plus")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle.fill")
                        .font(.system(size: 21, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 38, height: 38)
                        .background(C.floatingSurface, in: Circle())
                }
                .padding(.trailing, 12)
                .accessibilityLabel(Tr("管理支付官方号"))
            }
        }
    }

    private var weatherConversationRow: some View {
        let look = weatherRowLook
        return ZStack(alignment: .trailing) {
            Button {
                markOfficialRowTime("weather")
                openOfficial(.weather(
                    title: weatherRowName,
                    subtitle: weatherRowSubtitle,
                    avatar: weatherRowAvatar,
                    activityAt: officialRowStamp("weather")
                ))
            } label: {
                HStack(spacing: 12) {
                    if weatherRowAvatar.isEmpty {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.16))
                            Image(systemName: look.icon)
                                .font(.system(
                                    size: 22,
                                    weight: .semibold
                                ))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(
                                    Color.white.opacity(0.98),
                                    OfficialRowVisual.weatherSun
                                )
                            Circle()
                                .strokeBorder(
                                    Color.white.opacity(0.24),
                                    lineWidth: 0.7
                                )
                        }
                        .frame(width: 46, height: 46)
                    } else {
                        Avatar(
                            path: weatherRowAvatar,
                            size: 46,
                            radius: 23,
                            circle: true
                        )
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(weatherRowName)
                            .font(systemTextFont(
                                16.5,
                                .semibold,
                                relativeTo: .headline
                            ))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(weatherRowLiveSubtitle)
                            .font(systemTextFont(
                                13.5,
                                .medium,
                                relativeTo: .subheadline
                            ))
                            .foregroundStyle(.white.opacity(0.82))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    VStack(alignment: .trailing, spacing: 1) {
                        Text(weatherRowTemperature)
                            .font(.system(
                                size: 27,
                                weight: .light,
                                design: .rounded
                            ))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text(officialRowTime("weather"))
                            .font(.system(
                                size: 10.5,
                                weight: .semibold
                            ))
                            .foregroundStyle(.white.opacity(0.72))
                            .lineLimit(1)
                    }
                    .padding(.trailing, app.me?.ops == true ? 46 : 0)
                }
                .padding(.horizontal, 12)
                .frame(height: 62)
                .background {
                    RoundedRectangle(
                        cornerRadius: 20,
                        style: .continuous
                    )
                    .fill(weatherRowGradient(look))
                    .overlay {
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.16),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .center
                        )
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 20,
                                style: .continuous
                            )
                        )
                    }
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 20,
                            style: .continuous
                        )
                        .strokeBorder(
                            Color.white.opacity(0.18),
                            lineWidth: 0.7
                        )
                    }
                }
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 20,
                        style: .continuous
                    )
                )
                .shadow(
                    color: Color.black.opacity(
                        chatsIsDark ? 0.24 : 0.12
                    ),
                    radius: 7,
                    y: 3
                )
                .padding(.horizontal, 12)
                .frame(height: ChatListVisual.rowHeight)
                .background(festivalChatsRowFill)
                .contentShape(Rectangle())
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(festivalChatsRule)
                        .frame(height: 0.5)
                        .padding(
                            .leading,
                            ChatListVisual.dividerLeading
                        )
                }
            }
            .buttonStyle(XDesignPressStyle())
            .accessibilityLabel(weatherRowName)
            .accessibilityHint(Tr("查看天气和出行提醒"))
            .contextMenu {
                Button {
                    unpinOfficialRow(.weather)
                } label: {
                    Label(Tr("取消置顶"), systemImage: "pin.slash")
                }
            }

            if app.me?.ops == true {
                Menu {
                    Button {
                        showWeatherAdminEditor = true
                    } label: {
                        Label(Tr("编辑天气账号"), systemImage: "square.and.pencil")
                    }
                    Button {
                        showWeatherIconPicker = true
                    } label: {
                        Label(Tr("更换头像"), systemImage: "photo.badge.plus")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle.fill")
                        .font(.system(size: 21, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: 38, height: 38)
                        .background(C.floatingSurface, in: Circle())
                }
                .padding(.trailing, 12)
                .accessibilityLabel(Tr("管理天气账号"))
            }
        }
    }

    private func nativeChatEntries(_ snapshot: ChatFilterSnapshot) -> [NativeChatEntry] {
        ConversationRowOrderStore.shared.bind(userId: app.me?.id ?? "")
        let appearance = nativeChatAppearance
        var entries: [NativeChatEntry] = [
            NativeChatEntry(
                id: "top",
                kind: .top,
                signature: "\(appearance)-\(chatFilterOffset)-\(L.safeTop)-\(chatsHeaderH)"
            ),
            NativeChatEntry(
                id: "search",
                kind: .search,
                signature: "\(appearance)-\(Tr("搜索"))"
            )
        ]
        let chatEntries = StressChatWindow.isActive
            ? stressChatEntries
            : snapshot.list.map(nativeChatEntry(for:))
        let pinnedEntries = chatEntries.filter { $0.chat?.pinned == true }
        let rawRegularEntries = chatEntries.filter { $0.chat?.pinned != true }
        let regularEntries: [NativeChatEntry]
        if StressChatWindow.isActive {
            regularEntries = rawRegularEntries
        } else {
            let indexed: [
                (offset: Int, entry: NativeChatEntry, date: Date)
            ] = rawRegularEntries.enumerated().map { index, entry in
                (
                    index,
                    entry,
                    entry.chat?.listActivityDate ?? .distantPast
                )
            }
            let baseline = indexed.sorted { lhs, rhs in
                if lhs.date != rhs.date {
                    return lhs.date > rhs.date
                }
                return lhs.offset < rhs.offset
            }.map(\.entry)
            let byChatId = Dictionary(
                baseline.compactMap { entry -> (String, NativeChatEntry)? in
                    guard let chatId = entry.chat?.id else { return nil }
                    return (chatId, entry)
                },
                uniquingKeysWith: { first, _ in first }
            )
            let baselineIds = baseline.compactMap { $0.chat?.id }
            let tracksActivity = chatFilter == .all
                && keyword.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty
            let activityLeaderStamp: String
            if tracksActivity, let leader = baseline.first?.chat {
                activityLeaderStamp =
                    nativeConversationActivityStamp(leader)
            } else {
                activityLeaderStamp = ""
            }
            let orderedChatIds = ConversationRowOrderStore.shared
                .resolvedOrder(
                    for: baselineIds,
                    activityDriven: tracksActivity,
                    activityLeaderStamp: activityLeaderStamp
                )
            regularEntries = orderedChatIds.compactMap { byChatId[$0] }
        }
        let pinnedChats = pinnedEntries.compactMap(\.chat)
        if !pinnedChats.isEmpty {
            let pinnedSignature = pinnedChats.map { chat in
                [
                    chat.id,
                    pinnedConversationTitle(chat),
                    chat.avatar ?? "",
                    chat.type ?? "",
                    String(chat.memberCount ?? 0),
                    (chat.memberIds ?? []).joined(separator: ","),
                    chatContactVisualSignature(chat),
                    String(chat.unreadCount),
                    chat.flagged == true ? "1" : "0"
                ].joined(separator: "\u{1F}")
            }.joined(separator: "|")
            entries.append(NativeChatEntry(
                id: "pinned",
                kind: .pinned,
                signature: "\(appearance)-pinned-\(pinnedSignature)",
                chats: pinnedChats
            ))
        }

        if !sortedOfficialRowKeys.isEmpty {
            for key in sortedOfficialRowKeys {
                switch key {
                case "digest":
                    entries.append(NativeChatEntry(
                        id: "digest",
                        kind: .official,
                        signature: "\(appearance)-digest-\(officialAccounts.digestAccounts.count)-\(officialAccounts.digestUnread)-\(officialAccounts.digestActivityAt ?? "")"
                    ))
                case "official":
                    let hasSystemTeam = chatEntries.contains {
                        $0.chat?.sysTeam == true
                    }
                    if !hasSystemTeam {
                        entries.append(NativeChatEntry(
                            id: "official",
                            kind: .official,
                            signature: "\(appearance)-\(officialRowDisplayName)-\(officialRowSubtitle)-\(officialRowAvatar)-\(officialRowTime("official"))-\(app.me?.ops == true)"
                        ))
                    }
                case "pay":
                    entries.append(NativeChatEntry(
                        id: "pay",
                        kind: .pay,
                        signature: "\(appearance)-\(payOfficialRowName)-\(payOfficialPreviewSignature)-\(payOfficialRowAvatar)-\(payOfficialConversationTime)-\(app.me?.ops == true)"
                    ))
                case "weather":
                    entries.append(NativeChatEntry(
                        id: "weather",
                        kind: .weather,
                        signature: "\(appearance)-\(weatherRowName)-\(weatherRowSubtitle)-\(weatherRowAvatar)-\(officialRowTime("weather"))-\(app.me?.ops == true)"
                    ))
                default:
                    break
                }
            }
        }

        if chatEntries.isEmpty {
            entries.append(NativeChatEntry(
                id: "empty",
                kind: .empty,
                signature: "\(appearance)-\(chatListEmptyTitle)-\(chatListEmptyDetail)-\(app.loadError != nil)"
            ))
        } else {
            entries.append(contentsOf: regularEntries)
        }

        entries.append(NativeChatEntry(
            id: "bottom",
            kind: .bottom,
            signature: "\(L.tabH)-\(L.safeBottom)"
        ))
        return entries
    }

    private func nativeConversationActivityStamp(_ chat: Chat) -> String {
        guard let message = chat.lastMessage else {
            return "updated:" + (chat.updatedAt ?? "")
        }
        let id = (message.id ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !id.isEmpty { return "id:" + id }
        if let seq = message.seq, seq > 0 { return "seq:\(seq)" }
        let created = (message.createdAt ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return created.isEmpty
            ? "updated:" + (chat.updatedAt ?? "")
            : "at:" + created
    }

    private func commitConversationRowReorder(_ orderedEntryIDs: [String]) {
        guard !StressChatWindow.isActive else { return }
        let orderedChatIds = orderedEntryIDs.compactMap { entryID in
            entryID.hasPrefix("chat:")
                ? String(entryID.dropFirst("chat:".count))
                : nil
        }
        guard !orderedChatIds.isEmpty else { return }
        let baselineChatIds: [String] = cachedChatEntries.compactMap { entry in
            guard entry.kind == .chat,
                  entry.chat?.pinned != true else { return nil }
            return entry.chat?.id
        }
        ConversationRowOrderStore.shared.commit(
            reorderedVisibleChatIds: orderedChatIds,
            baselineVisibleChatIds: baselineChatIds,
            replacesFullRegularOrder: chatFilter == .all && keyword.isEmpty
        )
        let snapshot = chatSnapshot()
        let next = nativeChatEntries(snapshot)
        guard next != cachedChatEntries else { return }
        cachedSnapshot = snapshot
        cachedChatEntries = next
        cachedChatEntriesRevision &+= 1
    }

    private var nativeChatAppearance: String {
        "\(chatsIsDark)-\(scheme)-\(Lang.code)-\(UIConfig.text("chatsBackground", ""))"
    }

    private func nativeChatEntry(for chat: Chat) -> NativeChatEntry {
        NativeChatEntry(
            id: "chat:\(chat.id)",
            kind: .chat,
            signature: "\(nativeChatAppearance)-\(chatContactVisualSignature(chat))-\(chatMusicVisualSignature(chat))",
            chat: chat
        )
    }

    private func rebuildStressChatEntries(_ snapshot: ChatFilterSnapshot) {
        guard StressChatWindow.isActive else { return }
        stressChatEntries = snapshot.list.map(nativeChatEntry(for:))
    }

    private func refreshChatListCache(_ snapshot: ChatFilterSnapshot) {
        cachedSnapshot = snapshot
        rebuildStressChatEntries(snapshot)
        refreshCachedChatEntries(snapshot)
    }

    private func advanceConversationTurbulence() {
        guard ConversationTurbulenceFixture.isActive,
              StressChatWindow.isActive,
              !stressChatEntries.isEmpty else { return }
        var row = 0
        let mutated = stressChatEntries.map { entry -> NativeChatEntry in
            guard entry.kind == .chat, let chat = entry.chat else { return entry }
            let updated = ConversationTurbulenceFixture.mutate(
                chat,
                index: row,
                tick: conversationTurbulenceTick
            )
            if updated != chat { row += 1 }
            guard updated != chat else { return entry }
            return NativeChatEntry(
                id: entry.id,
                kind: entry.kind,
                signature: entry.signature,
                chat: updated
            )
        }
        let next = rotateTurbulenceEntries(
            mutated,
            tick: conversationTurbulenceTick
        )
        guard next != stressChatEntries else { return }
        stressChatEntries = next
        let snapshot = chatSnapshot()
        cachedSnapshot = snapshot
        cachedChatEntries = nativeChatEntries(snapshot)
        cachedChatEntriesRevision &+= 1
    }

    private func rotateTurbulenceEntries(
        _ entries: [NativeChatEntry],
        tick: Int
    ) -> [NativeChatEntry] {
        let indices = Array(
            entries.indices
                .filter { entries[$0].chat?.pinned != true }
                .prefix(12)
        )
        guard indices.count > 1 else { return entries }
        let values = indices.map { entries[$0] }
        let shift = max(0, tick) % indices.count
        var result = entries
        for (offset, target) in indices.enumerated() {
            result[target] = values[(offset + shift) % values.count]
        }
        return result
    }

    private func refreshCachedChatEntries(_ snapshot: ChatFilterSnapshot) {
        let next = nativeChatEntries(snapshot)
        guard next != cachedChatEntries else { return }
        cachedChatEntries = next
        cachedChatEntriesRevision &+= 1
    }

    private func chatContactVisualSignature(_ chat: Chat) -> String {
        if chat.type == "group" || (chat.memberCount ?? 0) > 2 {
            let memberIds = chat.memberIds ?? []
            let memberNames = memberIds.map {
                app.contact(for: $0)?.groupName ?? ""
            }
            return "group:\(memberIds.joined(separator: ",")):"
                + memberNames.joined(separator: ",")
        }
        let sender = chat.lastMessage?.senderId
        let peerId = (chat.memberIds ?? []).first { $0 != app.me?.id }
            ?? (sender != app.me?.id ? sender : nil)
            ?? ""
        guard !peerId.isEmpty else { return "peer:" }
        let peer = app.contact(for: peerId)
        return [
            peerId,
            peer?.name ?? "",
            peer?.avatarPath ?? "",
            peer?.online == true ? "1" : "0"
        ].joined(separator: "|")
    }

    private func chatMusicVisualSignature(_ chat: Chat) -> String {
        let sender = chat.lastMessage?.senderId
        let peerId = (chat.memberIds ?? []).first { $0 != app.me?.id }
            ?? (sender != app.me?.id ? sender : nil)
        let isGroup = chat.type == "group" || (chat.memberCount ?? 0) > 2
        guard let item = nativeMusicPresenceItem(
            for: chat,
            isGroup: isGroup,
            peerId: peerId
        ) else { return "music:none" }
        return [
            "music",
            item.id,
            item.trackId,
            item.title,
            item.artist ?? "",
            item.playing == true ? "1" : "0",
            String(item.at ?? 0)
        ].joined(separator: "|")
    }

    @ViewBuilder
    private func nativeChatEntry(_ entry: NativeChatEntry) -> some View {
        switch entry.kind {
        case .top:
            Color.clear
                .frame(height: L.safeTop + chatsHeaderH + chatFilterOffset)
        case .search:
            chatsSearchBar
        case .pinned:
            pinnedConversationStrip(entry.chats)
        case .official:
            if entry.id == "digest" {
                digestConversationRow
            } else {
                officialConversationRow
            }
        case .pay:
            payOfficialConversationRow
        case .weather:
            weatherConversationRow
        case .chat:
            if let chat = entry.chat {
                ChatRow(
                    chat: chat,
                    app: app,
                    contactRevision: app.contactVisualRevision,
                    draft: ChatDraftStore.shared.text(for: chat.id),
                    onTapAvatar: ((chat.botRank ?? 9) < 9)
                        ? { botCardChat = chat } : nil
                )
            }
        case .empty:
            chatListEmptyState
        case .bottom:
            Color.clear
                .frame(height: L.tabH + L.safeBottom + 10)
        }
    }

    private func nativeChatHeight(_ entry: NativeChatEntry) -> CGFloat {
        switch entry.kind {
        case .top:
            return L.safeTop + chatsHeaderH + chatFilterOffset
        case .search:
            return chatsSearchH
        case .pinned:
            return pinnedStripHeight
        case .official, .weather, .chat:
            return ChatListVisual.rowHeight
        case .pay:
            return payOfficialConversationRowHeight
        case .empty:
            return chatFilter == .unread && keyword.isEmpty &&
                !app.loadingChats && app.loadError == nil ? 248 : 96
        case .bottom:
            return L.tabH + L.safeBottom + 10
        }
    }

    private func pinnedConversationTitle(_ chat: Chat) -> String {
        let isGroup = chat.type == "group" || (chat.memberCount ?? 0) > 2
        let rawTitle = imessageConversationTitle(
            normalizedConversationLine(chat.title ?? "", limit: 40),
            isGroup: isGroup
        )
        let sender = chat.lastMessage?.senderId
        let peerId = (chat.memberIds ?? []).first { $0 != app.me?.id }
            ?? (sender != app.me?.id ? sender : nil)
        let peerName = peerId.flatMap { app.contact(for: $0)?.name } ?? ""
        return wechatSmallGroupTitle(for: chat, app: app)
            ?? (rawTitle.isEmpty || rawTitle == "未知用户"
                ? (peerName.isEmpty ? Tr("会话") : peerName)
                : rawTitle)
    }

    @ViewBuilder
    private func pinnedConversationAvatar(
        _ chat: Chat,
        title: String
    ) -> some View {
        let rawAvatar = (chat.avatar ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let sender = chat.lastMessage?.senderId
        let peerId = (chat.memberIds ?? []).first { $0 != app.me?.id }
            ?? (sender != app.me?.id ? sender : nil)
        let peer = peerId.flatMap { app.contact(for: $0) }
        let isGroup = chat.type == "group" || (chat.memberCount ?? 0) > 2
        let displayAvatar = rawAvatar.isEmpty
            ? (peer?.avatarPath ?? "")
            : rawAvatar
        let mosaic = isGroup
            && (rawAvatar.isEmpty || rawAvatar.contains("/uploads/group-"))
        if mosaic {
            GroupAvatarMosaic(
                chatId: chat.id,
                memberIds: Array((chat.memberIds ?? []).prefix(
                    GroupMosaicGeometry.previewMemberLimit
                )),
                size: 60,
                radius: 30,
                sphereIntensity: 0
            )
            .environmentObject(app)
        } else {
            Avatar(
                path: displayAvatar,
                size: 60,
                radius: 30,
                circle: true,
                group: isGroup,
                fallbackIcon: isGroup ? "person.3.fill" : "person.fill",
                fallbackName: title
            )
        }
    }

    private func pinnedConversationStrip(_ chats: [Chat]) -> some View {
        let liveChats = livePinnedConversationChats(chats)
        return LandscapePinnedSelectionObserver(
            selection: landscapeSelection
        ) { selectedChatID in
            ScrollViewReader { proxy in
                pinnedConversationScroll(
                    liveChats,
                    selectedChatID: selectedChatID
                )
                    .onAppear {
                        recordPinnedStripAnchorIfNeeded(liveChats)
                    }
                    .onChange(of: liveChats.map(\.id)) { _ in
                        restoreRemovedPinnedStripAnchor(
                            proxy,
                            chats: liveChats
                        )
                    }
            }
        }
        .frame(maxWidth: chatsContentMaxWidth)
        .frame(maxWidth: .infinity)
        .frame(height: pinnedStripHeight)
        .background(festivalChatsRowFill)
    }

    private func livePinnedConversationChats(_ fallback: [Chat]) -> [Chat] {
        let byID = Dictionary(
            app.chats.map { ($0.id, $0) },
            uniquingKeysWith: { _, latest in latest }
        )
        return fallback.map { byID[$0.id] ?? $0 }
    }

    private func pinnedConversationScroll(
        _ chats: [Chat],
        selectedChatID: String?
    ) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(chats) { chat in
                    pinnedConversationButton(
                        chat,
                        selected: selectedChatID == chat.id
                    )
                        .id(chat.id)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
        }
    }

    private func recordPinnedStripAnchorIfNeeded(_ chats: [Chat]) {
        let ids = chats.map(\.id)
        if let anchor = pinnedStripAnchor, ids.contains(anchor) { return }
        pinnedStripAnchor = ids.first
    }

    /// Only move the strip when the remembered leading item actually leaves.
    /// Signature-only updates must never re-anchor a live horizontal
    /// ScrollView: doing that makes the pinned avatars visibly jump while
    /// unread counts and avatars refresh.
    private func restoreRemovedPinnedStripAnchor(
        _ proxy: ScrollViewProxy,
        chats: [Chat]
    ) {
        let ids = chats.map(\.id)
        guard let anchor = pinnedStripAnchor,
              !ids.contains(anchor),
              let target = ids.first else {
            recordPinnedStripAnchorIfNeeded(chats)
            return
        }
        pinnedStripAnchor = target
        DispatchQueue.main.async {
            proxy.scrollTo(target, anchor: .leading)
        }
    }

    private func pinnedConversationButton(
        _ chat: Chat,
        selected: Bool
    ) -> some View {
        let title = pinnedConversationTitle(chat)
        let unreadCopy = chat.unreadCount > 0
            ? Tr("未读消息")
            : ""
        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            openRow(chat)
        } label: {
            pinnedConversationLabel(
                chat,
                title: title,
                selected: selected
            )
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(title)
        .accessibilityValue(unreadCopy)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .contextMenu {
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                togglePin(chat, pinned: false)
            } label: {
                Label(Tr("取消置顶"), systemImage: "pin.slash")
            }

            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                if chat.flagged == true {
                    markRead(chat)
                } else {
                    markUnread(chat)
                }
            } label: {
                Label(
                    chat.flagged == true
                        ? Tr("取消未读")
                        : Tr("标为未读"),
                    systemImage: chat.flagged == true
                        ? "bell.slash"
                        : "bell"
                )
            }

            Button {
                hide(chat, clear: false)
            } label: {
                Label(Tr("不显示"), systemImage: "eye.slash")
            }

            Button(role: .destructive) {
                pinnedDeleteChat = chat
            } label: {
                Label(Tr("删除"), systemImage: "trash")
            }
        }
    }

    private func pinnedConversationLabel(
        _ chat: Chat,
        title: String,
        selected: Bool
    ) -> some View {
        VStack(spacing: 4) {
            pinnedConversationAvatarBadge(chat, title: title)
                .overlay {
                    if selected {
                        Circle()
                            .stroke(
                                Color(uiColor: .systemBlue),
                                lineWidth: 2.15
                            )
                            .frame(width: 74, height: 74)
                            .shadow(
                                color: Color(uiColor: .systemBlue)
                                    .opacity(0.24),
                                radius: 5,
                                y: 2
                            )
                    }
                }
            Text(title)
                .font(systemTextFont(
                    selected ? 12 : 11.5,
                    selected ? .semibold : .medium,
                    relativeTo: .caption1
                ))
                .tracking(-0.012)
                .foregroundStyle(
                    selected
                        ? Color(uiColor: .systemBlue)
                        : ChatListVisual.previewInk
                )
                .lineLimit(1)
                .minimumScaleFactor(0.76)
                .frame(width: 86, height: 16)
        }
        .frame(width: 86, height: 88, alignment: .top)
        .background {
            RoundedRectangle(
                cornerRadius: 18,
                style: .continuous
            )
            .fill(
                Color(uiColor: .systemBlue).opacity(
                    selected ? (chatsIsDark ? 0.20 : 0.085) : 0
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: 18,
                    style: .continuous
                )
                .stroke(
                    Color(uiColor: .systemBlue).opacity(
                        selected ? 0.20 : 0
                    ),
                    lineWidth: 0.65
                )
            }
        }
        .contentShape(Rectangle())
        .animation(
            .interactiveSpring(
                response: 0.32,
                dampingFraction: 0.82,
                blendDuration: 0.04
            ),
            value: selected
        )
    }

    private func pinnedConversationAvatarBadge(
        _ chat: Chat,
        title: String
    ) -> some View {
        let dark = chatsIsDark
        return ZStack(alignment: .topTrailing) {
            ZStack {
                if dark {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(hex: 0xD5EEFF)
                                        .opacity(0.20),
                                    ChatNotificationVisual.color
                                        .opacity(0.12),
                                    Color.clear
                                ],
                                center: .bottom,
                                startRadius: 5,
                                endRadius: 48
                            )
                        )
                        .frame(width: 96, height: 76)
                        .offset(y: 18)
                        .blendMode(.screen)
                        .allowsHitTesting(false)
                }

                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(dark ? 0.19 : 0.96),
                                Color.white.opacity(dark ? 0.085 : 0.68),
                                Color.black.opacity(dark ? 0.30 : 0.10)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 68, height: 68)
                    .shadow(
                        color: Color.black.opacity(dark ? 0.34 : 0.14),
                        radius: 9,
                        y: 4
                    )
                    .shadow(
                        color: dark
                            ? Color(hex: 0x3A98FF).opacity(0.24)
                            : Color.clear,
                        radius: 12,
                        y: 8
                    )

                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(dark ? 0.30 : 0.98),
                                Color.white.opacity(dark ? 0.08 : 0.42),
                                Color.black.opacity(dark ? 0.24 : 0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.85
                    )
                    .frame(width: 67, height: 67)

                pinnedConversationAvatar(chat, title: title)
                    .frame(width: 60, height: 60)
                    .clipShape(Circle())
                    .overlay {
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(
                                            dark ? 0.38 : 0.92
                                        ),
                                        Color.white.opacity(0.12),
                                        Color.black.opacity(
                                            dark ? 0.22 : 0.08
                                        )
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.9
                            )
                    }
                    .shadow(
                        color: Color.black.opacity(dark ? 0.26 : 0.09),
                        radius: 4,
                        y: 2
                    )

                Circle()
                    .trim(from: 0.06, to: 0.34)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(dark ? 0.50 : 0.98),
                                Color.white.opacity(0.02)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(
                            lineWidth: 1.35,
                            lineCap: .round
                        )
                    )
                    .frame(width: 58, height: 58)
                    .rotationEffect(.degrees(-16))
                    .offset(y: -1.4)
                    .allowsHitTesting(false)

                if dark {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    .clear,
                                    Color(hex: 0xBDE5FF)
                                        .opacity(0.38),
                                    .clear
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 42, height: 1.6)
                        .offset(y: 28)
                        .blendMode(.screen)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: 68, height: 68)

            pinnedConversationUnreadDot(chat)
                .offset(x: 1, y: 1)
        }
        .frame(width: 68, height: 68)
    }

    @ViewBuilder
    private func pinnedConversationUnreadDot(_ chat: Chat) -> some View {
        if chat.unreadCount > 0 || chat.flagged == true {
            UnreadDot(
                size: ChatBadgeMetrics.dot,
                border: festivalChatsRowFill
            )
                .offset(x: 1, y: -1)
        }
    }

    private func nativeChatRowConfiguration(_ chat: Chat) -> NativeChatRowConfiguration {
        let sender = chat.lastMessage?.senderId
        let peerId = (chat.memberIds ?? []).first { $0 != app.me?.id }
            ?? (sender != app.me?.id ? sender : nil)
        let peer = peerId.flatMap { app.contact(for: $0) }
        let isGroup = chat.type == "group" || (chat.memberCount ?? 0) > 2
        let rawTitle = imessageConversationTitle(
            normalizedConversationLine(chat.title ?? "", limit: 80),
            isGroup: isGroup
        )
        let displayTitle = wechatSmallGroupTitle(
            for: chat,
            app: app
        )
            ?? (rawTitle.isEmpty || rawTitle == "未知用户"
                ? (peer?.name ?? "会话")
                : rawTitle)
        let resolvedTitle = chat.sysTeam == true
            ? officialRowDisplayName(for: displayTitle)
            : displayTitle
        let groupHasOnline = isGroup && (
            (chat.onlineMemberIds?.isEmpty == false)
            || (chat.memberIds ?? []).contains { id in
                id != app.me?.id && app.contact(for: id)?.online == true
            }
        )
        let musicItem = nativeMusicPresenceItem(
            for: chat,
            isGroup: isGroup,
            peerId: peerId
        )
        let musicListening = musicItem?.playing == true
        let musicLine = musicItem.map {
            nativeMusicPresenceLine($0, isGroup: isGroup)
        } ?? ""
        let rawAvatar = (chat.avatar ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let displayAvatar = rawAvatar.isEmpty ? (peer?.avatarPath ?? "") : rawAvatar
        let mosaic = isGroup && (rawAvatar.isEmpty || rawAvatar.contains("/uploads/group-"))
        let avatarPaths: [String]
        if mosaic {
            avatarPaths = Array((chat.memberIds ?? []).prefix(
                GroupMosaicGeometry.previewMemberLimit
            )).map { id in
                app.contact(for: id)?.avatarPath ?? ""
            }
        } else {
            avatarPaths = [displayAvatar]
        }

        let draft = normalizedConversationLine(ChatDraftStore.shared.text(for: chat.id))
        let rawPreview = normalizedConversationLine(chat.lastMessage?.preview ?? "")
        let kind = chat.lastMessage?.kind ?? ""
        var preview = rawPreview
        var mentioned = false
        var mentionPrefix = ""
        for prefix in ["[有人@我]", "[Mentioned you]", "[Упомянули вас]"] {
            guard preview.hasPrefix(prefix) else { continue }
            mentioned = true
            preview = String(preview.dropFirst(prefix.count))
                .trimmingCharacters(in: .whitespacesAndNewlines)
            break
        }
        if !draft.isEmpty {
            preview = sessionCopy(zh: "[草稿] ", en: "[Draft] ", ru: "[Черновик] ") + draft
        } else if preview.isEmpty, isGroup, chat.lastMessage == nil {
            let count = chat.memberCount ?? chat.memberIds?.count ?? 0
            if count > 0 {
                preview = conversationGroupCountCopy(
                    count,
                    refined: chatsIsDark
                )
            }
        }
        preview = normalizedConversationLine(
            nativeLocalizedPreview(preview, kind: kind, chat: chat)
        )
        if preview.isEmpty {
            preview = nativeEmptyPreview(chat)
        }
        let showsMusicPreview = musicListening
            && !musicLine.isEmpty
            && draft.isEmpty
            && !mentioned
            && chat.unreadCount == 0
        if showsMusicPreview { preview = musicLine }
        let lastSenderId = chat.lastMessage?.senderId ?? ""
        if isGroup, draft.isEmpty, !showsMusicPreview, !preview.isEmpty {
            let senderName: String
            if !lastSenderId.isEmpty, lastSenderId == app.me?.id {
                senderName = sessionCopy(
                    zh: "你",
                    en: "You",
                    ru: "Вы"
                )
            } else {
                let explicit = (chat.lastMessage?.senderName ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                senderName = explicit.isEmpty
                    ? (app.contact(for: lastSenderId)?.name ?? "")
                    : explicit
            }
            let compactSender = normalizedConversationLine(
                senderName,
                limit: 24
            )
            let alreadyPrefixed = [compactSender, "你", "You", "Вы", "あなた"]
            .filter { !$0.isEmpty }
                .contains {
                    preview.hasPrefix($0 + "：")
                        || preview.hasPrefix($0 + ":")
                }
            if !compactSender.isEmpty, !alreadyPrefixed {
                preview = compactSender
                    + (Lang.isNonChinese ? ": " : "：")
                    + preview
            }
        }
        let showsGroupSenderPrefix = isGroup
            && draft.isEmpty
            && !showsMusicPreview
            && (preview.contains("：") || preview.contains(":"))
        if chat.unreadCount > 0, mentioned || chat.lastMessage?.mentionMe == true {
            mentionPrefix = sessionCopy(zh: "[有人@我] ",
                                        en: "[Mentioned you] ",
                                        ru: "[Упомянули вас] ")
        }

        let isDark = chatsIsDark
        let festivalTheme = festivalOccasion?.theme
        let titleColor: UIColor = isDark ? UIColor(hex: 0xFAFAFC) : .label
        let previewColor = showsMusicPreview
            ? UIColor(hex: isDark ? 0x42D98B : 0x1F8F5F)
            : (isDark ? UIColor(hex: 0x9C9CA1) : .secondaryLabel)
        let rowBg = isDark
            ? UIColor(hex: 0x101012)
            : .systemBackground
        let timeColor = isDark
            ? UIColor(hex: 0x4D4D50)
            : .secondaryLabel
        var configuration = NativeChatRowConfiguration(
            title: resolvedTitle,
            titleColor: titleColor,
            isLight: !isDark,
            showsOfficialMark: false,
            preview: preview,
            previewStickerPath: draft.isEmpty
                && !showsMusicPreview
                && kind == "sticker"
                ? (chat.lastMessage?.sticker ?? "")
                : "",
            mentionPrefix: mentionPrefix,
            previewKind: showsMusicPreview
                ? "music"
                : (draft.isEmpty ? kind : "draft"),
            highlightMention: !mentionPrefix.isEmpty,
            previewColor: previewColor,
            time: TimeFmt.listConversation(chat.listTimestamp),
            timeColor: timeColor,
            rowBackground: rowBg,
            dividerColor: isDark
                ? UIColor(hex: 0x242427)
                : .separator,
            showsDivider: true,
            badgeRing: rowBg,
            chatId: chat.id,
            avatarPaths: avatarPaths,
            groupMemberIds: Array((chat.memberIds ?? []).prefix(
                GroupMosaicGeometry.previewMemberLimit
            )),
            groupPreviewTotal: mosaic
                ? max(chat.memberIds?.count ?? 0, chat.memberCount ?? 0)
                : 1,
            groupMemberCount: 0,
            avatarIsGroup: mosaic,
            showsGroupSenderPrefix: showsGroupSenderPrefix,
            showOnline: false,
            musicListening: false,
            moodIcon: "",
            unread: chat.unreadCount,
            unreadMuted: chat.muted == true,
            isManuallyUnread: chat.flagged == true,
            memberText: "",
            memberColor: nil,
            onOpen: { openRow(chat) },
            onAvatar: (chat.botRank ?? 9) < 9 ? { botCardChat = chat } : nil,
            onUnread: { markUnread(chat) },
            onRead: { markRead(chat) },
            onHide: { hide(chat, clear: false) },
            onDelete: { remove(chat) },
            onPin: { pinned in togglePin(chat, pinned: pinned) },
            isPinned: chat.pinned == true,
            lastMessageIsMine: chat.lastMessage?.senderId == app.me?.id,
            isSelected: landscapeSelection.chatID == chat.id
        )
        if let theme = festivalTheme, isDark {
            configuration.titleColor = UIColor(
                theme.conversationTitle(dark: true)
            )
            if !showsMusicPreview {
                configuration.previewColor = UIColor(
                    theme.conversationPreview(dark: true)
                )
            }
            configuration.timeColor = UIColor(
                theme.conversationTime(dark: true)
            )
            let festivalRow = UIColor(
                theme.rowSurface(dark: true)
            )
            configuration.rowBackground = festivalRow
            configuration.dividerColor = UIColor(
                theme.conversationDivider(dark: true)
            )
            configuration.badgeRing = festivalRow
        }
        return configuration
    }

    private func officialRowDisplayName(
        for base: String
    ) -> String {
        guard !base.contains("（"), !base.contains("(") else {
            return base
        }
        let count = OfficialNoticeCenterView.activeNoticeCount
        guard count > 0 else { return base }
        if Lang.isJapanese {
            return "\(base)（\(count)件）"
        }
        if Lang.isEnglish {
            return "\(base) (\(count))"
        }
        return "\(base)（\(count)条）"
    }

    private func sessionCopy(zh: String, en: String, ru: String) -> String {
        if Lang.isRussian { return ru }
        if Lang.isEnglish { return en }
        if Lang.isJapanese { return Tr(zh) }
        return zh
    }

    private func nativeMusicPresenceItem(
        for chat: Chat,
        isGroup: Bool,
        peerId: String?
    ) -> FriendNowPlaying? {
        let me = app.me?.id ?? ""
        var ids: [String] = []
        if isGroup {
            ids = (chat.memberIds ?? []).filter {
                !$0.isEmpty && $0 != me
            }
        } else if let peerId, !peerId.isEmpty, peerId != me {
            ids = [peerId]
        }
        var seen = Set<String>()
        return ids
            .filter { seen.insert($0).inserted }
            .compactMap { musicPresence.item(for: $0) }
            .filter { $0.playing == true }
            .max { ($0.at ?? 0) < ($1.at ?? 0) }
    }

    private func nativeMusicPresenceLine(
        _ item: FriendNowPlaying,
        isGroup: Bool
    ) -> String {
        let title = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return "" }
        let artist = (item.artist ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let person = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let body: String
        if Lang.isEnglish {
            body = isGroup
                ? "\(person.isEmpty ? Tr("Someone") : person) is listening to “\(title)”"
                : "Listening to “\(title)”"
        } else if Lang.isRussian {
            body = isGroup
                ? "\(person.isEmpty ? Tr("Кто-то") : person) слушает «\(title)»"
                : "Слушает «\(title)»"
        } else if Lang.isJapanese {
            body = isGroup
                ? "\(person.isEmpty ? "誰か" : person)が「\(title)」を再生中"
                : "「\(title)」を再生中"
        } else {
            body = isGroup
                ? "\(person.isEmpty ? "有人" : person)正在听《\(title)》"
                : "正在听《\(title)》"
        }
        return "♪ " + body + (artist.isEmpty ? "" : " · " + artist)
    }

    private func nativeLocalizedPreview(
        _ input: String,
        kind: String,
        chat: Chat
    ) -> String {
        let row = ChatRow(chat: chat, app: app)
        let raw = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.isEmpty && kind.isEmpty {
            return row.fallbackPreview(kind)
        }
        let normalizedKind = kind.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).lowercased()
        if ["chat_record", "chatrecord", "record", "preview"]
            .contains(normalizedKind)
            || ChatRecordSnapshot.compatible(
                kind: normalizedKind,
                content: input
            ) != nil
            || ChatRecordSnapshot.looksLikeSerializedRecord(raw) {
            return MessagePreviewCatalog.conversationPreview(
                kind: normalizedKind,
                content: input
            )
        }
        if raw.isEmpty || raw.hasPrefix("{") {
            let catalog = MessagePreviewCatalog.preview(
                kind: kind,
                content: input
            )
            if !catalog.isEmpty { return catalog }
        }
        let value = row.sanitizedPreviewText(input, kind: kind)
        if kind == "sticker" {
            let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if clean.isEmpty || clean == "sticker" || clean == "[动画表情]"
                || clean.contains("/") || clean.lowercased().hasSuffix(".gif") {
                return MessagePreviewCatalog.preview(
                    kind: "sticker",
                    content: ""
                )
            }
        }
        if value.isEmpty {
            return kind.isEmpty
                ? row.sessionCopy(
                    zh: "新的会话",
                    en: "New conversation",
                    ru: "Новый чат"
                )
                : row.fallbackPreview(kind)
        }
        guard Lang.isNonChinese else { return value }
        return row.localizedGeneratedPreview(value)
    }

    private func nativeEmptyPreview(_ chat: Chat) -> String {
        if chat.bot == "qqnews" {
            return sessionCopy(zh: "看看今天的热点",
                               en: "See today's trending stories",
                               ru: "Смотрите сегодняшние тренды")
        }
        if chat.type == "group" {
            let count = chat.memberCount ?? chat.memberIds?.count ?? 0
            if count > 0 {
                return conversationGroupCountCopy(
                    count,
                    refined: chatsIsDark
                )
            }
            return sessionCopy(zh: "群聊", en: "Group chat", ru: "Групповой чат")
        }
        if chat.showsOfficialMark {
            return sessionCopy(zh: "查看官方内容",
                               en: "View official updates",
                               ru: "Смотреть официальные обновления")
        }
        return sessionCopy(zh: "新的会话", en: "New conversation", ru: "Новый чат")
    }

    private func nativePeerColor(_ value: String?) -> UIColor? {
        guard var raw = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else { return nil }
        raw = raw.replacingOccurrences(of: "#", with: "")
        if raw.count == 8 { raw.removeFirst(2) }
        return UInt32(raw, radix: 16).map { UIColor(hex: $0) }
    }

    private func refreshChats() async {
        guard !refreshingChats else { return }
        refreshingChats = true
        chatsJustUpdated = false
        await app.loadChats()
        refreshingChats = false
        chatsJustUpdated = true
        try? await Task.sleep(nanoseconds: 1_600_000_000)
        chatsJustUpdated = false
    }

    private func chatHeaderAction() {
        if chatHeaderState == .connecting || chatHeaderState == .offline {
            Realtime.shared.retryNow()
        }
        Task { await refreshChats() }
    }

    private func presentGroupCreate() {
        showGroupCreate = true
    }

    private func closeGroupCreate() {
        showGroupCreate = false
    }

    var body: some View {
        let snapshot = hasInitializedChatCache ? cachedSnapshot : chatSnapshot()
        let rawEntries = hasInitializedChatCache
            ? cachedChatEntries
            : nativeChatEntries(snapshot)
        let entriesRevision = hasInitializedChatCache
            ? cachedChatEntriesRevision
            : 0
        return GeometryReader { proxy in
            let landscape = shouldUseLandscapeSplit(proxy.size)
            let visibleEntries =
                landscape
                && landscapeSplitActive
                && !StressChatWindow.isActive
                ? rawEntries.filter { $0.id != "search" }
                : rawEntries
            let splitVisible = landscape
                && landscapeSplitActive
                && !hasLandscapeAuxiliaryDestination
            let showsLandscapeSearch = splitVisible
                && landscapePresentationRouter.presentation == nil
            let landscapeLeftWidth =
                proxy.size.width * landscapeSplitRatio
            let landscapeRightWidth = max(
                1,
                proxy.size.width - landscapeLeftWidth
            )
            ZStack(alignment: .trailing) {
                NavigationStack(path: $path) {
                    // Type-erase the root before NavigationStack captures it.
                    // Letting SwiftUI infer the full modifier-stack type here
                    // makes Swift recursively decode an extremely deep
                    // generic metadata graph at launch on iOS 27.
                    AnyView(

            ZStack(alignment: .top) {
                if !landscape {
                    chatsHeaderBackdrop
                }

                NativeChatList(
                    items: visibleEntries,
                    revision: entriesRevision,
                    dark: chatsIsDark,
                    height: { entry in
                        nativeChatHeight(entry)
                    },
                    nativeRow: { entry in
                        guard entry.kind == .chat, let chat = entry.chat else { return nil }
                        return nativeChatRowConfiguration(chat)
                    },
                    onOffsetChange: { y in
                        let next: CGFloat = y > 8 ? 1 : 0
                        if chatTopScrolled != next { chatTopScrolled = next }
                        let pinned = y > CGFloat(chatsSearchH * 0.88)
                        if chatSearchPinned != pinned {
                            chatSearchPinned = pinned
                        }
                    },
                    onZoneChange: { zone in
                        handleScrollZone(zone)
                    },
                    onApproachingStart: {
                        loadPreviousStressChatsIfNeeded()
                    },
                    onApproachingEnd: {
                        loadMoreStressChatsIfNeeded()
                    },
                    onRefresh: {
                        Task { await refreshChats() }
                    },
                    allowInsertionDuringScroll: false,
                    allowsReorder: !StressChatWindow.isActive,
                    canReorderItem: { entry in
                        entry.kind == .chat
                            && entry.chat?.pinned != true
                    },
                    onReorder: { orderedEntryIDs in
                        commitConversationRowReorder(orderedEntryIDs)
                    },
                    darkSurface: UIColor(festivalChatsRowFill),
                    selectedItemID: landscapeSelection.chatID.map {
                        "chat:\($0)"
                    }
                ) { entry in
                    nativeChatEntry(entry)
                }
                .id(
                    "\(app.me?.id ?? "")-\(chatFilter)-\(festivalOccasion?.id ?? "standard")"
                )
                .ignoresSafeArea(edges: .top)
                .background(Color.clear)

                if pullDown > 0.5 || floorUp {
                    ZStack(alignment: .top) {

                        if floorUp || pullDown >= floorPull {
                            miniFloor
                                .frame(maxWidth: .infinity, alignment: .top)
                        }

                        VStack(spacing: 0) {
                            Spacer().frame(height: floorUp ? L.safeTop + 10 : 8)
                            pullDots
                            Spacer()
                        }
                        .frame(maxWidth: .infinity)
                        .opacity(floorUp ? 0 : 1)
                    }
                        .frame(height: floorReveal)
                        .frame(maxWidth: .infinity, alignment: .top)

                        .padding(.top, floorInset)

                        .frame(maxWidth: .infinity, alignment: .top)
                        .clipped()

                        .background {
                            chatsTopFill
                                .padding(.top, -(L.safeTop + chatsHeaderH + chatsSearchH))
                                .ignoresSafeArea()
                        }
                        .allowsHitTesting(floorOn && (pullDown > floorPull * 0.6 || floorUp))

                        .animation(floorBounce
                                   ? .spring(response: floorAnimDur, dampingFraction: 1.0)
                                   : .easeOut(duration: floorAnimDur),
                                   value: floorUp)
                }

                if festivalOccasion?.kind == .winter {
                    FestivalSnowOverlay(
                        dark: chatsIsDark,
                        count: 10
                    )
                    .ignoresSafeArea()
                    .zIndex(2)
                }

                VStack(spacing: 0) {
                    chatTopHeader
                        .background {
                            ZStack {
                                if UIConfig.num("navBarSwallowTouch", 1) > 0 {
                                    Color.clear
                                        .contentShape(Rectangle())
                                }
                                if !landscape {
                                    NativeTopBlurMask(
                                        active: chatTopScrolled > 0,
                                        tracksChatListScroll: true,
                                        scrollDistance: 24,
                                        sameBaseVeil: true,
                                        bottomOverscan: 56
                                    )
                                        .frame(
                                            maxWidth: .infinity,
                                            maxHeight: .infinity
                                        )
                                        .allowsHitTesting(false)
                                }
                            }
                            .ignoresSafeArea(edges: .top)
                        }
                        .opacity(navFadeForFloor)
                        .allowsHitTesting(!floorUp)

                    Spacer(minLength: 0)
                }
                // 顶栏交互层必须高于其下方的分隔线、筛选条和透明占位。
                // 横屏时尤其不能让全宽透明层盖住右上角菜单的 UIKit 命中区。
                .zIndex(4)

                VStack(spacing: 0) {
                    Color.clear
                        .frame(height: L.safeTop + chatsHeaderH)
                        .allowsHitTesting(false)
                    if landscape {
                        Color.clear
                            .frame(height: chatsSearchH)
                            .allowsHitTesting(false)
                    } else {
                        chatsPinnedSearchOverlay
                    }
                    if chatFilterVisible {
                        chatFilterBar(unreadCounts: snapshot.unreadCounts)
                            .frame(maxWidth: .infinity)
                            .offset(y: filterHidden ? -chatFilterH : 0)
                            .opacity(filterHidden ? 0 : 1)
                            .allowsHitTesting(!filterHidden)
                    }
                    Spacer(minLength: 0)
                        .allowsHitTesting(false)
                }
                .ignoresSafeArea(edges: .top)
                .opacity(navFadeForFloor)
                .allowsHitTesting(!floorUp)
                .zIndex(3)

            }

            .background(chatsPageBackground)
            .fullScreenCover(isPresented: $showSearch) {
                SearchPage(onOpenChat: { c in
                    pushChatRoute(c)
                }, showsDiscovery: false)
                    .environmentObject(app)
            }
            .fullScreenCover(isPresented: $showGroupCreate) {
                NavigationStack {
                    GroupCreateView(
                        hidesRootTabBar: true,
                        onCancel: {
                            closeGroupCreate()
                        },
                        onCreated: { chat in
                            closeGroupCreate()
                            DispatchQueue.main.asyncAfter(
                                deadline: .now() + XDesign.Motion.page
                            ) {
                                pushChatRoute(chat)
                            }
                        }
                    )
                    .environmentObject(app)
                }
            }
            .sheet(isPresented: $showChatFilterSheet) {
                chatFilterSheet
            }
            .confirmationDialog(
                Tr("删除这个会话？"),
                isPresented: Binding(
                    get: { pinnedDeleteChat != nil },
                    set: { visible in
                        if !visible { pinnedDeleteChat = nil }
                    }
                ),
                titleVisibility: .visible,
                presenting: pinnedDeleteChat
            ) { chat in
                Button(Tr("删除"), role: .destructive) {
                    pinnedDeleteChat = nil
                    remove(chat)
                }
                Button(Tr("取消"), role: .cancel) {
                    pinnedDeleteChat = nil
                }
            } message: { _ in
                Text(Tr("删除后，这台设备上的聊天记录会被清除。"))
            }
            .navigationTitle(chatListBrandTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .overlay {
                MiniPlayerBall()
                    .zIndex(260)
            }
            .overlay {
                if let greeting = festivalGreeting {
                    FestivalGreetingOverlay(
                        occasion: greeting,
                        onClose: {
                            withAnimation(
                                reduceMotion
                                    ? nil
                                    : .easeOut(duration: 0.22)
                            ) {
                                festivalGreeting = nil
                            }
                        }
                    )
                }
            }
            .animation(
                reduceMotion
                    ? nil
                    : .spring(response: 0.42, dampingFraction: 0.88),
                value: festivalGreeting
            )

            .onChange(of: path.count) { n in
                if n == 0 {
                    if !landscapeSplitActive {
                        app.resetTabBarOcclusion()
                        chatRouteStack.removeAll()
                    }
                }
            }

            .onAppear {
                if !hasInitializedChatCache {
                    let first = chatSnapshot()
                    cachedSnapshot = first
                    rebuildStressChatEntries(first)
                    cachedChatEntries = nativeChatEntries(first)
                    hasInitializedChatCache = true
                }
                if MessageStressFixture.autoOpen,
                   !stressAutoOpened,
                   let first = MessageStressFixture.firstChat {
                    stressAutoOpened = true
                    pushChatRoute(first)
                }
                localOfficialRowAvatar = UserDefaults.standard.string(forKey: "chris.accountIcon.officialRowAvatar") ?? ""
                localPayOfficialAvatar = UserDefaults.standard.string(forKey: "chris.accountIcon.payOfficialRowAvatar") ?? ""
                localWeatherRowAvatar = UserDefaults.standard.string(forKey: "chris.accountIcon.weatherRowAvatar") ?? ""
            }
            .onChange(of: chatHeaderState) { state in
                updateHeaderFlash(state)
            }
            .onDisappear {
                headerFlashTask?.cancel()
                headerFlashTask = nil
                headerFlashState = nil
            }
            .onReceive(Realtime.shared.$event) { event in
                guard event.tick > 0,
                      event.type == "transfer" || event.type == "balance" else {
                    return
                }
                Task { await refreshPayOfficialPreview() }
            }
            .onChange(of: app.chats) { _ in
                guard !StressChatWindow.isActive else { return }
                let next = chatSnapshot()
                refreshChatListCache(next)
            }
            .onChange(of: musicPresence.byUser) { _ in
                guard !StressChatWindow.isActive else { return }
                refreshChatListCache(chatSnapshot())
            }
            .onChange(of: officialAccounts.accounts) { _ in
                guard !StressChatWindow.isActive else { return }
                refreshChatListCache(chatSnapshot())
            }
            .onChange(of: chatFilter) { _ in
                let next = chatSnapshot()
                refreshChatListCache(next)
            }
            .onChange(of: keyword) { _ in
                let next = chatSnapshot()
                refreshChatListCache(next)
            }
            .onChange(of: stressLoadedCount) { _ in
                if !StressChatWindow.isActive {
                    refreshChatListCache(chatSnapshot())
                }
            }

            .onChange(of: floorUp) { v in
                withAnimation(.easeOut(duration: 0.2)) { app.floorFull = v }
            }
            .onChange(of: conversationTurbulenceTick) { _ in
                advanceConversationTurbulence()
            }

            .navigationDestination(for: Chat.self) { chat in
                chatDest(chat) {
                    guard !landscapeSplitActive else { return }
                    popChatRoute(chat.id)
                }
            }

            .onAppear { openPendingPushChat(app.pendingPushChatId) }
            .onChange(of: app.pendingPushChatId) { v in openPendingPushChat(v) }

            .navigationDestination(isPresented: $showOA) {
                OfficialAccountPage(accountId: oaOpenId)
            }
            .navigationDestination(isPresented: $showOAList) {
                OfficialAccountsView()
            }
            .navigationDestination(isPresented: $showOfficialConversation) {
                OfficialNoticeCenterView().environmentObject(app)
            }
            .navigationDestination(isPresented: $showPayOfficial) {
                PayOfficialView(name: payOfficialRowName,
                                subtitle: payOfficialRowSubtitle,
                                avatar: payOfficialRowAvatar)
                    .environmentObject(app)
            }
            .navigationDestination(isPresented: $showWeatherConversation) {
                WeatherOfficialView(name: weatherRowName,
                                    subtitle: weatherRowSubtitle,
                                    avatar: weatherRowAvatar)
            }
            .navigationDestination(for: String.self) { key in
                if key == "newGroup" {
                    GroupCreateView { chat in
                        pushChatRoute(chat)
                    }
                } else if key == "faceGroup" {
                    FaceGroupView { chat in
                        pushChatRoute(chat)
                    }
                } else if key == "addFriend" {
                    AddFriendView()
                } else if key == "myQR" {
                    MyQRView()
                } else if key == "miniapps" {

                    MiniAppsView()
                } else {
                    ComingSoonView(title: key)
                }
            }
                    )
        }

        .fullScreenCover(isPresented: $showScan) {
            ScannerView { text in handleScanned(text, app: app) }
        }

        .sheet(isPresented: $showAppSearch) {
            MiniAppSearchView(apps: floorApps) { m in
                showAppSearch = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
                    app.launchMiniApp(m)
                }
            }
            .environmentObject(app)
        }

        .sheet(isPresented: $showFloorCity) {
            DDCityPickerView().environmentObject(app)
        }

        .onChange(of: floorUp) { up in
            if up { MallWeather.shared.refresh() }
        }
        .sheet(item: $botCardChat) { c in
            BotCardView(chat: c).environmentObject(app)
        }
        .sheet(isPresented: $showPayCode) {
            NavigationStack { PayCodePage() }
                .environmentObject(app)
        }
        .sheet(isPresented: $showOfficialAdminEditor) {
            OfficialRowAdminEditor(name: officialRowName,
                                   subtitle: officialRowSubtitle,
                                   nameKey: "officialRowName",
                                   subtitleKey: "officialRowSubtitle",
                                   screenTitle: Tr("编辑官方账号"))
                .environmentObject(app)
        }
        .sheet(isPresented: $showOfficialIconPicker) {
            PhotoPicker { image in
                Task {
                    await saveAccountIcon(image,
                                          key: "officialRowAvatar",
                                          success: Tr("官方头像已更新"))
                }
            }
        }
        .sheet(isPresented: $showPayOfficialAdminEditor) {
            OfficialRowAdminEditor(name: payOfficialRowName,
                                   subtitle: payOfficialRowSubtitle,
                                   nameKey: "payOfficialRowName",
                                   subtitleKey: "payOfficialRowSubtitle",
                                   screenTitle: Tr("编辑支付官方号"))
                .environmentObject(app)
        }
        .sheet(isPresented: $showPayOfficialIconPicker) {
            PhotoPicker { image in
                Task {
                    await saveAccountIcon(image,
                                          key: "payOfficialRowAvatar",
                                          success: Tr("支付官方号头像已更新"))
                }
            }
        }
        .sheet(isPresented: $showWeatherAdminEditor) {
            OfficialRowAdminEditor(name: weatherRowName,
                                   subtitle: weatherRowSubtitle,
                                   nameKey: "weatherRowName",
                                   subtitleKey: "weatherRowSubtitle",
                                   screenTitle: Tr("编辑天气账号"))
                .environmentObject(app)
        }
        .sheet(isPresented: $showWeatherIconPicker) {
            PhotoPicker { image in
                Task {
                    await saveAccountIcon(image,
                                          key: "weatherRowAvatar",
                                          success: Tr("天气头像已更新"))
                }
            }
        }
        .task {
            HitchWatch.shared.start("会话列表")
            /* The local stress fixture is a deterministic list kernel test.
               Real conversation polling must not mutate the backing state in
               the middle of a frame measurement. */
            if !StressChatWindow.isActive {
                if app.chats.isEmpty {
                    await app.loadChats()
                }
                try? await Task.sleep(nanoseconds: 250_000_000)
                while !Task.isCancelled {
                    let pollSeconds: UInt64 = Realtime.shared.connected ? 60 : 4
                    try? await Task.sleep(nanoseconds: pollSeconds * 1_000_000_000)
                    guard !Task.isCancelled else { break }
                    await app.loadChats()
                }
            }
        }
        .task {
            await refreshPayOfficialPreview()
        }
        .task {
            guard ConversationTurbulenceFixture.isActive else { return }
            while !Task.isCancelled {
                try? await Task.sleep(
                    nanoseconds: ConversationTurbulenceFixture.cadenceNanoseconds
                )
                guard !Task.isCancelled else { break }
                conversationTurbulenceTick &+= 1
            }
        }
        .task(
            id: "\(app.me?.id ?? "guest")|\(festival.current?.id ?? "none")"
        ) {
            festival.restorePreview(
                accountID: app.me?.id ?? "",
                allowed: app.me?.ops == true
            )
            festival.refresh()
            festivalGreeting = {
                guard !StressChatWindow.isActive,
                      let current = festival.current else {
                    return nil
                }
                return festival.claimGreeting(
                    accountID: app.me?.id ?? "guest"
                )
            }()
        }
        .task(id: app.me?.id ?? "") {
            officialAccounts.activateAccountScope(
                app.me?.username ?? ""
            )
            await officialAccounts.refreshIfNeeded(force: true)
        }
        .task {
            try? await Task.sleep(nanoseconds: 900_000_000)
            guard !Task.isCancelled, !StressChatWindow.isActive else { return }

            let got = await API.shared.miniApps()
            guard !Task.isCancelled else { return }
            if !got.isEmpty {
                floorApps = got
                if let d = try? JSONEncoder().encode(got) {
                    UserDefaults.standard.set(d, forKey: "chris.floorApps")
                }
            } else if floorApps.isEmpty,
                      let d = UserDefaults.standard.data(forKey: "chris.floorApps"),
                      let cached = try? JSONDecoder().decode([MiniApp].self, from: d) {
                floorApps = cached
            }

            MallWeather.shared.refresh()
        }
                .padding(
                    .trailing,
                    splitVisible ? landscapeRightWidth : 0
                )
                .animation(
                    reduceMotion
                        ? nil
                        : .easeInOut(duration: 0.24),
                    value: splitVisible
                )

                if splitVisible {
                    landscapeChatPane(
                        width: landscapeRightWidth,
                        auxiliaryWidth: landscapeLeftWidth
                    )
                    chatLandscapeDivider(
                        at: landscapeLeftWidth,
                        width: proxy.size.width,
                        height: proxy.size.height
                    )
                    if showsLandscapeSearch {
                        landscapeFloatingSearch(
                            width: landscapeLeftWidth
                        )
                        .frame(
                            width: proxy.size.width,
                            height: proxy.size.height,
                            alignment: .bottomLeading
                        )
                        .zIndex(6)
                    }
                }
            }
            .coordinateSpace(name: "chat-landscape-split")
            .onAppear {
                syncLandscapeSplit(landscape)
                syncLandscapeReturnDock()
            }
            .onChange(of: landscape) { active in
                withAnimation(
                    reduceMotion
                        ? nil
                        : .easeInOut(duration: 0.24)
                ) {
                    syncLandscapeSplit(active)
                }
                syncLandscapeReturnDock()
            }
            .onChange(of: landscapeReturnSignature) { _ in
                syncLandscapeReturnDock()
            }
            .onDisappear {
                DeviceLandscapeReturnCenter.shared.clear(
                    owner: landscapeReturnOwner
                )
            }
        }

    }

    private func landscapeFloatingSearch(
        width: CGFloat
    ) -> some View {
        IOS27ConversationSearchControl(
            title: Tr("搜索会话、联系人与消息"),
            ink: festivalChatsSearchInk,
            tint: chatsSearchGlassTint,
            width: max(120, width - 24),
            presentation: .prominent
        ) {
            showSearch = true
        }
        .padding(.leading, 12)
        .padding(.bottom, max(10, L.safeBottom + 10))
    }

    private func refreshPayOfficialPreview() async {
        guard !StressChatWindow.isActive else { return }
        guard let payload = try? await API.shared.ledgerBills(limit: 1),
              let latest = payload.entries.first else { return }
        if let current = payOfficialPreviewEntry, current == latest { return }
        payOfficialPreviewEntry = latest
        if !latest.at.isEmpty {
            UserDefaults.standard.set(latest.at, forKey: officialRowTimeKey("pay"))
        }
    }

    private func saveAccountIcon(_ image: UIImage, key: String, success: String) async {
        let inlineIcon = await Task.detached(priority: .userInitiated) {
            image.resizedJPEG(maxSide: 384, quality: 0.82).map {
                "data:image/jpeg;base64," + $0.base64EncodedString()
            }
        }.value

        do {
            let path = try await API.shared.upload(image: image)
            if await API.shared.opsSetUIKey(key, path) {
                clearLocalAccountIcon(key)
                await app.refreshUI(force: true)
                app.show(success)
                return
            }
        } catch {
            // 上传链路失败时继续尝试内嵌头像，避免官方头像无法保存。
        }

        if let inlineIcon, await API.shared.opsSetUIKey(key, inlineIcon) {
            clearLocalAccountIcon(key)
            await app.refreshUI(force: true)
            app.show(success)
        } else if let inlineIcon {
            rememberLocalAccountIcon(key, inlineIcon)
            app.show(success + Tr("（已在本机保存）"))
        } else {
            app.show(Tr("头像保存失败，请确认当前账号有管理权限"))
        }
    }

    private func rememberLocalAccountIcon(_ key: String, _ value: String) {
        UserDefaults.standard.set(value, forKey: "chris.accountIcon." + key)
        if key == "officialRowAvatar" { localOfficialRowAvatar = value }
        if key == "payOfficialRowAvatar" { localPayOfficialAvatar = value }
        if key == "weatherRowAvatar" { localWeatherRowAvatar = value }
    }

    private func clearLocalAccountIcon(_ key: String) {
        UserDefaults.standard.removeObject(forKey: "chris.accountIcon." + key)
        if key == "officialRowAvatar" { localOfficialRowAvatar = "" }
        if key == "payOfficialRowAvatar" { localPayOfficialAvatar = "" }
        if key == "weatherRowAvatar" { localWeatherRowAvatar = "" }
    }

    private var chatListEmptyTitle: String {
        if app.loadError != nil {
            return sessionCopy(zh: "会话加载失败",
                               en: "Couldn't load conversations",
                               ru: "Не удалось загрузить чаты")
        }
        if app.loadingChats && app.chats.isEmpty {
            return sessionCopy(zh: "正在加载会话…",
                               en: "Loading conversations…",
                               ru: "Загрузка чатов…")
        }
        if !keyword.isEmpty {
            return sessionCopy(zh: "未找到相关会话",
                               en: "No conversations found",
                               ru: "Чаты не найдены")
        }
        switch chatFilter {
        case .all:
            return sessionCopy(zh: "暂无会话",
                               en: "No conversations",
                               ru: "Нет чатов")
        case .unread:
            return sessionCopy(zh: "暂无未读会话",
                               en: "No unread conversations",
                               ru: "Нет непрочитанных чатов")
        case .group:
            return sessionCopy(zh: "暂无群聊",
                               en: "No group chats",
                               ru: "Нет групповых чатов")
        case .official:
            return sessionCopy(zh: "暂无公众号会话",
                               en: "No official account chats",
                               ru: "Нет чатов официальных аккаунтов")
        case .pinned:
            return sessionCopy(zh: "暂无置顶会话",
                               en: "No pinned conversations",
                               ru: "Нет закрепленных чатов")
        }
    }

    private var chatListEmptyDetail: String {
        if app.loadError != nil {
            return sessionCopy(zh: "下拉可重新同步",
                               en: "Pull down to try again",
                               ru: "Потяните вниз, чтобы повторить")
        }
        if app.loadingChats && app.chats.isEmpty {
            return ""
        }
        if !keyword.isEmpty {
            return sessionCopy(zh: "换个关键词试试",
                               en: "Try another search",
                               ru: "Попробуйте другой запрос")
        }
        if chatFilter != .all {
            return sessionCopy(zh: "新会话会显示在这里",
                               en: "New conversations will appear here",
                               ru: "Новые чаты появятся здесь")
        }
        return app.chats.isEmpty
            ? sessionCopy(zh: "收到的新消息会显示在这里",
                          en: "New messages will appear here",
                          ru: "Новые сообщения появятся здесь")
            : ""
    }

    @ViewBuilder
    private var chatListEmptyState: some View {
        if chatFilter == .unread,
           keyword.isEmpty,
           !app.loadingChats,
           app.loadError == nil {
            unreadClearedState
        } else {
            genericChatListEmptyState
        }
    }

    private var unreadClearedState: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 18)

            ZStack {
                Circle()
                    .fill(Color(uiColor: .tertiarySystemFill))
                Circle()
                    .strokeBorder(Color.primary.opacity(0.055), lineWidth: 0.7)
                Image(systemName: "message.fill")
                    .font(.system(size: 29, weight: .semibold))
                    .foregroundStyle(Color(uiColor: .systemBlue))
                    .offset(y: -2)
                Image(systemName: "checkmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 21, height: 21)
                    .background(Circle().fill(Color(uiColor: .systemBlue)))
                    .overlay(Circle().stroke(festivalChatsRowFill, lineWidth: 2))
                    .offset(x: 23, y: 23)
            }
            .frame(width: 76, height: 76)
            .accessibilityHidden(true)

            Text(sessionCopy(zh: "未读消息已清零",
                             en: "You're all caught up",
                             ru: "Все сообщения прочитаны"))
                .font(pfStyled(size: 20, weight: .semibold))
                .foregroundStyle(C.label)
                .padding(.top, 16)

            Text(sessionCopy(zh: "新的未读会话会出现在这里",
                             en: "New unread conversations will appear here",
                             ru: "Новые непрочитанные чаты появятся здесь"))
                .font(pfStyled(size: 13.5, weight: .regular))
                .foregroundStyle(C.subLabel)
                .multilineTextAlignment(.center)
                .padding(.top, 6)

            HStack(spacing: 5) {
                Image(systemName: "checkmark.circle.fill")
                Text(sessionCopy(zh: "已同步到最新",
                                 en: "Synced to latest",
                                 ru: "Синхронизировано"))
            }
            .font(pfStyled(size: 11.5, weight: .medium))
            .foregroundStyle(C.subLabel)
            .padding(.horizontal, 10)
            .frame(height: 26)
            .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
            .padding(.top, 12)

            Button {
                chooseFilter(.all)
            } label: {
                Text(sessionCopy(zh: "查看全部会话",
                                 en: "View all conversations",
                                 ru: "Все чаты"))
                    .font(pfStyled(size: 13.5, weight: .semibold))
                    .foregroundStyle(Color(uiColor: .systemBlue))
                    .padding(.horizontal, 18)
                    .frame(height: 38)
                    .background(
                        Color(uiColor: .systemBlue).opacity(0.10),
                        in: Capsule()
                    )
            }
            .buttonStyle(XDesignPressStyle())
            .padding(.top, 14)

            Spacer(minLength: 16)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 248)
        .background(festivalChatsRowFill)
        .accessibilityElement(children: .combine)
    }

    private var genericChatListEmptyState: some View {
        VStack(spacing: 4) {
            if app.loadingChats && app.chats.isEmpty && app.loadError == nil {
                ProgressView()
                    .controlSize(.small)
                    .padding(.bottom, 2)
            }
            Text(chatListEmptyTitle)
                .font(pf(14))
                .foregroundColor(C.subLabel)
                .multilineTextAlignment(.center)
            if !chatListEmptyDetail.isEmpty {
                Text(chatListEmptyDetail)
                    .font(pf(12))
                    .foregroundColor(Color(.tertiaryLabel))
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 96)
        .background(festivalChatsRowFill)
        .accessibilityElement(children: .combine)
    }

    private func markUnread(_ chat: Chat) {
        let oldUnread = chat.unread
        let oldFlagged = chat.flagged
        app.setChatUnreadLocally(chat.id, unread: max(1, chat.unreadCount), flagged: true)
        Task {
            guard await API.shared.markUnread(chatId: chat.id) else {
                app.setChatUnreadLocally(chat.id, unread: oldUnread, flagged: oldFlagged)
                app.show(Tr("标为未读失败"))
                return
            }
            await app.loadChats()
        }
    }

    private func markRead(_ chat: Chat) {
        let oldUnread = chat.unread
        let oldFlagged = chat.flagged
        app.setChatUnreadLocally(
            chat.id,
            unread: 0,
            flagged: false
        )
        Task {
            await API.shared.markRead(chatId: chat.id)
            await app.loadChats()
            if let latest = app.chats.first(where: { $0.id == chat.id }),
               latest.unreadCount > 0,
               latest.flagged == true {
                app.setChatUnreadLocally(
                    chat.id,
                    unread: oldUnread,
                    flagged: oldFlagged
                )
            }
        }
    }

    private func hide(_ chat: Chat, clear: Bool) {
        if clear {
            remove(chat)
            return
        }
        let through = app.chatVisibilityThrough(chat)
        withAnimation(.easeOut(duration: 0.18)) {
            app.hideChatLocally(
                chat.id,
                operation: "hide",
                clearThrough: through
            )
        }
        Task {
            let err = await API.shared.hideChat(
                chatId: chat.id,
                through: through
            )
            if let err {
                app.dropOptimisticSummary(chat.id)
                app.show(err + "；" + Tr("已在本机隐藏"))
                return
            }
            app.markChatVisibilitySynced(chat.id)
            app.dropOptimisticSummary(chat.id)
            showConversationRemovalFeedback(deleted: false)
            await app.loadChats()
        }
    }

    private func remove(_ chat: Chat) {
        let through = app.chatVisibilityThrough(chat)
        ChatDraftStore.shared.clear(chat.id)
        withAnimation(.easeOut(duration: 0.18)) {
            app.beginChatDeletionLocally(chat)
        }
        Task {
            let err = await API.shared.deleteChat(
                chatId: chat.id,
                through: through
            )
            if let err {
                app.show(err + "；" + Tr("已在本机删除"))
                return
            }
            app.markChatVisibilitySynced(chat.id)
            showConversationRemovalFeedback(deleted: true)
            await app.loadChats()
        }
    }

    private func showConversationRemovalFeedback(deleted: Bool) {
        SystemHaptics.success()
        app.show(
            deleted ? Tr("会话已删除") : Tr("会话已隐藏"),
            tone: deleted ? .destructive : .info,
            force: true
        )
    }

    private func togglePin(_ chat: Chat, pinned: Bool) {
        guard let operation = app.beginPinnedTransition(
            chatId: chat.id,
            pinned: pinned
        ) else { return }
        Task { @MainActor in
            let confirmed = await API.shared.setPinned(
                chatId: chat.id,
                pinned: pinned
            )
            guard let finalPinned = app.finishPinnedTransition(
                operation,
                chatId: chat.id,
                serverPinned: confirmed?.pinned,
                serverRevision: confirmed?.revision
            ) else { return }
            guard let confirmed else {
                app.show(Tr("置顶设置失败"))
                return
            }
            app.show(finalPinned ? Tr("已置顶") : Tr("已取消置顶"))
            await app.loadChats()
        }
    }

    private func openPendingPushChat(_ id: String?) {
        guard let id, !id.isEmpty else { return }
        Task { @MainActor in
            for _ in 0..<40 {
                if app.chats.contains(where: { $0.id == id }) { break }
                await app.loadChats()
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
            guard let c = app.chats.first(where: { $0.id == id }) else {
                app.pendingPushChatId = nil
                app.show(Tr("找不到这个会话"))
                CrashCatcher.note("推送", "列表里没有这个会话 " + id)
                return
            }
            app.pendingPushChatId = nil
            CrashCatcher.note("推送", "交给会话列表打开 " + id)

            await Task.yield()
            guard !Task.isCancelled else { return }
            pushChatRoute(c)
        }
    }
}

struct NavPlusPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Circle()
                    .fill(Color.primary.opacity(configuration.isPressed ? 0.055 : 0))
            }
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.94,
                opacity: 0.92
            )
    }
}

private struct FloorPop: ViewModifier {
    var up: Bool
    var t: CGFloat
    var delay: Double

    func body(content: Content) -> some View {
        content
    }
}

    private func chatDest(_ chat: Chat,
                          onExit: @escaping () -> Void) -> some View {

        CrashCatcher.note("聊天页", "8 准备打开 " + chat.id + memNote())

        return DeferredChatView(chat: chat, onExit: onExit)
    }

    private func memNote() -> String {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let kr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard kr == KERN_SUCCESS else { return " 内存读不到" }
        let used = Int(Double(info.phys_footprint) / 1_048_576.0)
        let left = Int(Double(info.limit_bytes_remaining) / 1_048_576.0)
        return " 内存\(used)MB(剩\(left)MB)"
    }

struct MiniAppSearchView: View {
    let apps: [MiniApp]
    var onOpen: (MiniApp) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var q = ""

    private var hits: [MiniApp] {
        let key = q.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return apps }
        return apps.filter { $0.name.contains(key) }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundColor(C.subLabel)
                    TextField(Tr("搜索小程序"), text: $q)
                        .font(pf(14.5))
                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)
                        .submitLabel(.search)
                    if !q.isEmpty {
                        Button { q = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 15))
                                .foregroundColor(C.subLabel)
                        }
                        .buttonStyle(XDesignPressStyle())
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 36)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(C.fieldBg))

                Button(Tr("取消")) { dismiss() }
                    .font(pf(15))
                    .foregroundColor(C.label)
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 10)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    ForEach(hits) { m in
                        Button {
                            dismiss()
                            onOpen(m)
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(LinearGradient(colors: [Color(hex: 0x2B2F3A), Color(hex: 0x171B22)],
                                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                                    Text(m.iconText).font(pfStyled(size: 18))
                                    if let cv = m.cover, !cv.isEmpty {
                                        RemoteImage(path: cv)
                                            .frame(width: 36, height: 36)
                                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    }
                                }
                                .frame(width: 36, height: 36)
                                Text(m.name)
                                    .font(pf(16))
                                    .foregroundColor(C.label)
                                    .lineLimit(1)
                                Spacer(minLength: 8)
                                Chevron(size: 9, line: 1.6)
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 56)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(XDesignPressStyle())
                        HairLine(inset: 64)
                    }
                    if hits.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 26))
                                .foregroundColor(C.subLabel.opacity(0.6))
                            Text(Tr("没有找到这个小程序"))
                                .font(pf(14))
                                .foregroundColor(C.subLabel)
                        }
                        .padding(.top, 60)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .background(C.pageBg.ignoresSafeArea())
    }
}
