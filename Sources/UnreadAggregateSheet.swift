import SwiftUI
import UIKit

/// WeChat-style unread inbox opened by long-pressing the first dock item.
/// Read/unread ownership stays in the shared state machine; this screen only
/// reads and presents the authoritative unread rows.
struct UnreadAggregateSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    private var unreadRows: [Chat] {
        app.chats.filter { $0.unreadCount > 0 }
    }

    private var mentionPrefix: String {
        if Lang.isRussian { return "[Упомянули вас] " }
        if Lang.isEnglish { return "[Mentioned you] " }
        return "[有人@我] "
    }

    private var highlightTerms: [String] {
        if Lang.isRussian {
            return ["уведомл", "непрочит", "упомянули", "нужно"]
        }
        if Lang.isEnglish {
            return ["notification", "unread", "mentioned", "new"]
        }
        return ["通知", "未读", "有人@我", "仍需查看", "新消息"]
    }

    private func highlighted(
        _ text: String,
        base: Color,
        accent: Color = AppSemanticColor.highlight
    ) -> Text {
        let source = text as NSString
        let terms = highlightTerms
            .filter { !$0.isEmpty }
            .sorted { $0.count > $1.count }
        var output = Text("")
        var cursor = 0
        while cursor < source.length {
            var best: NSRange?
            for term in terms {
                let range = source.range(
                    of: term,
                    options: [.caseInsensitive],
                    range: NSRange(
                        location: cursor,
                        length: source.length - cursor
                    )
                )
                guard range.location != NSNotFound else { continue }
                if best == nil || range.location < best!.location {
                    best = range
                }
            }
            guard let match = best else {
                let tail = Text(source.substring(from: cursor))
                    .foregroundColor(base)
                output = output + tail
                break
            }
            if match.location > cursor {
                let prefix = Text(
                    source.substring(
                        with: NSRange(
                            location: cursor,
                            length: match.location - cursor
                        )
                    )
                )
                .foregroundColor(base)
                output = output + prefix
            }
            let hit = Text(source.substring(with: match))
                .foregroundColor(accent)
                .fontWeight(.semibold)
            output = output + hit
            cursor = match.location + match.length
        }
        return output
    }

    private var aggregateIsDark: Bool {
        AppCanvas.isDark(appearance: app.appearance, scheme: scheme)
    }

    private func aggregateRevision(_ rows: [Chat]) -> Int {
        rows.map { chat in
            [
                chat.id,
                String(chat.unreadCount),
                chat.lastMessage?.id ?? "",
                chat.lastMessage?.preview ?? "",
                chat.avatar ?? "",
                chat.muted == true ? "muted" : "ring"
            ].joined(separator: "|")
        }
        .joined(separator: "\n")
        .hashValue
    }

    var body: some View {
        let rows = unreadRows
        let total = rows.reduce(0) { $0 + max(0, $1.unreadCount) }
        let totalText = total > 99 ? "99+" : "\(total)"

        return ZStack {
            UnreadAggregateVisual.canvas
                .ignoresSafeArea()

            tvDisplay(
                rows: rows,
                totalText: totalText
            )
            .padding(.horizontal, 10)
            .padding(.top, 12)
            .padding(.bottom, max(8, L.safeBottom * 0.34))
        }
        .modifier(UnreadAggregatePresentationModifier())
        .task {
            // 底栏总数可能来自权威未读快照，打开聚合页时补齐每一行的
            // 未读状态；此请求只读取，不会清任何会话的未读。
            await app.loadChats()
        }
    }

    private func tvDisplay(
        rows: [Chat],
        totalText: String
    ) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Circle()
                    .fill(Color.white.opacity(0.18))
                    .frame(width: 4, height: 4)
                Spacer(minLength: 0)
                Capsule(style: .continuous)
                    .fill(Color.black.opacity(0.52))
                    .frame(width: 42, height: 4)
                Spacer(minLength: 0)
                Circle()
                    .fill(
                        AppSemanticColor.highlight.opacity(
                            rows.isEmpty ? 0.24 : 0.92
                        )
                    )
                    .frame(width: 5, height: 5)
                    .shadow(
                        color: AppSemanticColor.highlight.opacity(
                            rows.isEmpty ? 0 : 0.48
                        ),
                        radius: 4
                    )
            }
            .padding(.horizontal, 22)
            .frame(height: 22)

            VStack(spacing: 0) {
                aggregateNavigationBar

                if rows.isEmpty {
                    emptyState
                } else {
                    aggregateSectionHeader(
                        rows: rows,
                        totalText: totalText
                    )

                    NativeChatList(
                        items: rows,
                        revision: aggregateRevision(rows),
                        dark: aggregateIsDark,
                        height: { _ in NativeChatRowMetrics.rowHeight },
                        nativeRow: { chat in
                            aggregateRowConfiguration(
                                chat,
                                isLast: chat.id == rows.last?.id
                            )
                        },
                        onOffsetChange: { _ in },
                        onZoneChange: { _ in },
                        onApproachingStart: {},
                        onApproachingEnd: {},
                        onRefresh: {},
                        allowInsertionDuringScroll: false,
                        allowsContextMenu: false,
                        registersScroll: false
                    ) { _ in
                        EmptyView()
                    }
                    .background(UnreadAggregateVisual.canvas)
                    .ignoresSafeArea(edges: .bottom)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(UnreadAggregateVisual.canvas)
            .clipShape(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(
                        Color.white.opacity(
                            aggregateIsDark ? 0.08 : 0.14
                        ),
                        lineWidth: 0.7
                    )
            }
            .padding(.horizontal, 8)

            HStack(spacing: 0) {
                Spacer(minLength: 0)
                Capsule(style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 38, height: 3)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 22)
            .frame(height: 20)
        }
        .padding(.bottom, 4)
        .background {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(UnreadAggregateVisual.chassis)
                .overlay {
                    RoundedRectangle(
                        cornerRadius: 30,
                        style: .continuous
                    )
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(
                                    aggregateIsDark ? 0.16 : 0.24
                                ),
                                Color.white.opacity(0.025)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 0.8
                    )
                }
                .shadow(
                    color: Color.black.opacity(
                        aggregateIsDark ? 0.42 : 0.20
                    ),
                    radius: 26,
                    y: 14
                )
        }
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
    }

    private var aggregateNavigationBar: some View {
        ZStack {
            highlighted(Tr("通知中心"), base: C.label)
                .font(.system(size: 17, weight: .semibold))
                .lineLimit(1)

            HStack {
                Spacer(minLength: 0)
                Button {
                    dismiss()
                } label: {
                    Text(Tr("完成"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppSemanticColor.highlight)
                        .padding(.horizontal, 12)
                        .frame(minWidth: 52, minHeight: 32)
                        .background(
                            C.fieldBg,
                            in: Capsule(style: .continuous)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(XDesignPressStyle(scale: 0.94))
                .accessibilityLabel(Tr("关闭"))
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .frame(height: 52)
    }

    private func aggregateSectionHeader(
        rows: [Chat],
        totalText: String
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "tray.full.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(AppSemanticColor.highlight)
                .frame(width: 38, height: 38)
                .background(
                    AppSemanticColor.highlight.opacity(0.10),
                    in: RoundedRectangle(
                        cornerRadius: 11,
                        style: .continuous
                    )
                )

            VStack(alignment: .leading, spacing: 2) {
                highlighted(Tr("有通知的会话"), base: C.label)
                    .font(.system(size: 15.5, weight: .semibold))
                    .lineLimit(1)
                highlighted(
                    "\(rows.count) \(Tr("个会话")) · "
                        + Tr("只显示仍需查看的消息"),
                    base: C.subLabel
                )
                .font(.system(size: 12.5, weight: .regular))
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 1) {
                Text(totalText)
                    .font(
                        .system(
                            size: 20,
                            weight: .semibold,
                            design: .rounded
                        )
                    )
                    .foregroundStyle(AppSemanticColor.highlight)
                    .monospacedDigit()
                    .lineLimit(1)
                highlighted(Tr("条未读"), base: C.time)
                    .font(.system(size: 11.5, weight: .medium))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 68)
        .background(UnreadAggregateVisual.canvas)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(UnreadAggregateVisual.divider)
                .frame(height: UnreadAggregateVisual.hairline)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Spacer(minLength: 24)

            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 34, weight: .regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(C.time.opacity(0.76))

            highlighted(Tr("没有未读消息"), base: C.label)
                .font(.system(size: 17, weight: .semibold))

            Text(Tr("所有会话都已读完"))
                .font(.system(size: 13.5, weight: .regular))
                .foregroundStyle(C.subLabel)

            Spacer(minLength: 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, max(16, L.safeBottom))
    }

    private func aggregateRowConfiguration(
        _ chat: Chat,
        isLast: Bool
    ) -> NativeChatRowConfiguration {
        let isGroup = chat.type == "group"
            || (chat.memberCount ?? 0) > 2
        let sender = chat.lastMessage?.senderId
        let peerId = (chat.memberIds ?? []).first {
            !$0.isEmpty && $0 != app.me?.id
        } ?? (sender != app.me?.id ? sender : nil)
        let peer = peerId.flatMap { app.contact(for: $0) }
        let rawTitle = normalizedConversationLine(
            chat.title ?? "",
            limit: 80
        )
        let title = (rawTitle.isEmpty || rawTitle == "未知用户")
            ? (peer?.name ?? (chat.name.isEmpty ? Tr("会话") : chat.name))
            : rawTitle
        let rawAvatar = (chat.avatar ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let displayAvatar = rawAvatar.isEmpty
            ? (peer?.avatarPath ?? "")
            : rawAvatar
        let mosaic = isGroup
            && (rawAvatar.isEmpty || rawAvatar.contains("/uploads/group-"))
        let memberIds = Array(
            (chat.memberIds ?? []).prefix(
                GroupMosaicGeometry.previewMemberLimit
            )
        )
        let avatarPaths = mosaic
            ? memberIds.map {
                app.contact(for: $0)?.avatarPath ?? ""
            }
            : [displayAvatar]
        let preview = aggregatePreview(chat)
        let kind = chat.lastMessage?.kind ?? ""
        let isDark = aggregateIsDark
        let rowBackground = isDark
            ? UIColor(hex: 0x1B1C20)
            : UIColor(C.chatsRowBg)
        let groupHasOnline = isGroup && (
            chat.onlineMemberIds?.isEmpty == false
            || (chat.memberIds ?? []).contains { id in
                id != app.me?.id
                    && app.contact(for: id)?.online == true
            }
        )
        let lastSenderId = chat.lastMessage?.senderId ?? ""
        let showsGroupSenderPrefix = isGroup
            && !lastSenderId.isEmpty
            && lastSenderId != app.me?.id

        return NativeChatRowConfiguration(
            title: title,
            titleColor: isDark
                ? UIColor(hex: 0xF1F2F4)
                : .label,
            isLight: !isDark,
            showsOfficialMark: chat.showsOfficialMark,
            preview: preview.text,
            previewStickerPath: kind == "sticker"
                ? (chat.lastMessage?.sticker ?? "")
                : "",
            mentionPrefix: preview.mentioned
                ? mentionPrefix
                : "",
            previewKind: kind,
            highlightMention: preview.mentioned,
            previewColor: isDark
                ? UIColor(hex: 0x9EA1A8)
                : .secondaryLabel,
            time: TimeFmt.listConversation(chat.listTimestamp),
            timeColor: isDark
                ? UIColor(hex: 0x61656C)
                : .tertiaryLabel,
            rowBackground: rowBackground,
            dividerColor: isDark
                ? UIColor(hex: 0x32343A)
                : .separator,
            showsDivider: !isLast,
            badgeRing: rowBackground,
            chatId: chat.id,
            avatarPaths: avatarPaths,
            groupMemberIds: memberIds,
            groupPreviewTotal: mosaic
                ? max(chat.memberIds?.count ?? 0, chat.memberCount ?? 0)
                : 1,
            groupMemberCount: isGroup
                ? max(chat.memberIds?.count ?? 0, chat.memberCount ?? 0)
                : 0,
            avatarIsGroup: mosaic,
            showsGroupSenderPrefix: showsGroupSenderPrefix,
            showOnline: (!isGroup && peer?.online == true)
                || groupHasOnline,
            musicListening: false,
            moodIcon: chat.moodIcon ?? "",
            unread: chat.unreadCount,
            unreadMuted: chat.muted == true,
            isManuallyUnread: chat.flagged == true,
            memberText: !isGroup && (chat.memberTier?.isEmpty == false)
                ? (chat.memberShort ?? "")
                : "",
            memberColor: nil,
            onOpen: { open(chat) },
            onAvatar: nil,
            onUnread: {},
            onHide: {},
            onDelete: {},
            onPin: { _ in },
            isPinned: chat.pinned == true
        )
    }

    private func aggregatePreview(
        _ chat: Chat
    ) -> (text: String, mentioned: Bool) {
        var value = (chat.lastMessage?.preview ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        var mentioned = chat.lastMessage?.mentionMe == true

        for prefix in [
            "[有人@我]",
            "[Mentioned you]",
            "[Упомянули вас]"
        ] where value.hasPrefix(prefix) {
            mentioned = true
            value = String(value.dropFirst(prefix.count))
                .trimmingCharacters(in: .whitespacesAndNewlines)
            break
        }

        let kind = chat.lastMessage?.kind ?? ""
        if value.isEmpty || value.hasPrefix("{")
            || ["chat_record", "chatrecord", "record", "preview"].contains(kind) {
            value = MessagePreviewCatalog.conversationPreview(
                kind: kind,
                content: value
            )
        }
        if value.isEmpty {
            value = Tr("未读消息")
        }
        return (value, mentioned && chat.unreadCount > 0)
    }

    private func open(_ chat: Chat) {
        let selected = chat
        dismiss()
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 240_000_000)
            app.openChatViaList(selected)
        }
    }
}

private enum UnreadAggregateVisual {
    static var canvas: Color { C.pageBg }
    static var chassis: Color {
        Color.dyn(0x15171B, 0x090A0D)
    }
    static let divider = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 1, alpha: 0.09)
            : UIColor(white: 0, alpha: 0.065)
    })
    static let hairline = 1 / max(1, UIScreen.main.scale)
}

private struct UnreadAggregatePresentationModifier: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16.4, *) {
            content
                .presentationDetents([.fraction(0.72), .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(30)
                .presentationBackgroundInteraction(
                    .enabled(upThrough: .fraction(0.72))
                )
        } else {
            content
                .presentationDetents([.fraction(0.72), .large])
                .presentationDragIndicator(.visible)
        }
    }
}
