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

            aggregateContent(
                rows: rows,
                totalText: totalText
            )
            .padding(.top, 6)
            .padding(.bottom, max(8, L.safeBottom * 0.22))
        }
        .modifier(UnreadAggregatePresentationModifier())
        .task {
            // 底栏总数可能来自权威未读快照，打开聚合页时补齐每一行的
            // 未读状态；此请求只读取，不会清任何会话的未读。
            await app.loadChats()
        }
    }

    private func aggregateContent(
        rows: [Chat],
        totalText: String
    ) -> some View {
        VStack(spacing: 0) {
            aggregateHeader

            if rows.isEmpty {
                emptyState
            } else {
                aggregateSummary(
                    rows: rows,
                    totalText: totalText
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 12)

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
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(UnreadAggregateVisual.surface)
                .clipShape(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(
                            UnreadAggregateVisual.hairlineColor,
                            lineWidth: 0.6
                        )
                }
                .padding(.horizontal, 16)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(UnreadAggregateVisual.canvas)
    }

    private var aggregateHeader: some View {
        HStack(alignment: .center, spacing: 12) {
            highlighted(Tr("通知中心"), base: C.label)
                .font(.system(size: 32, weight: .bold))
                .tracking(-0.4)
                .lineLimit(1)

            Spacer(minLength: 8)

            Button {
                dismiss()
            } label: {
                Text(Tr("完成"))
                    .font(.system(size: 16.5, weight: .semibold))
                    .foregroundStyle(AppSemanticColor.highlight)
                    .frame(minWidth: 52, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("关闭"))
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    private func aggregateSummary(
        rows: [Chat],
        totalText: String
    ) -> some View {
        HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppSemanticColor.highlight.opacity(0.12))
                Image(systemName: "tray.full.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppSemanticColor.highlight)
            }
            .frame(width: 40, height: 40)
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        AppSemanticColor.highlight.opacity(0.16),
                        lineWidth: 0.6
                    )
            }

            VStack(alignment: .leading, spacing: 3) {
                highlighted(Tr("有通知的会话"), base: C.label)
                    .font(.system(size: 16, weight: .semibold))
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

            VStack(alignment: .trailing, spacing: 0) {
                Text(totalText)
                    .font(
                        .system(
                            size: 25,
                            weight: .semibold,
                            design: .rounded
                        )
                    )
                    .foregroundStyle(AppSemanticColor.highlight)
                    .monospacedDigit()
                    .lineLimit(1)
                Text(Tr("条未读"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(C.subLabel)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(
            UnreadAggregateVisual.surface,
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    UnreadAggregateVisual.hairlineColor,
                    lineWidth: 0.6
                )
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
            ? UIColor(hex: 0x1C1C1E)
            : UIColor(hex: 0xFFFFFF)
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
                ? UIColor(hex: 0x76767C)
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
    static var canvas: Color {
        Color.dyn(0xF2F2F7, 0x151517)
    }
    static var surface: Color {
        Color.dyn(0xFFFFFF, 0x1C1C1E)
    }
    static var hairlineColor: Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(white: 1, alpha: 0.08)
                : UIColor(white: 0, alpha: 0.06)
        })
    }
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
