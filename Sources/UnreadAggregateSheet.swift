import SwiftUI
import UIKit

private func aggregateCopy(
    _ zh: String,
    _ en: String,
    _ ru: String
) -> String {
    if Lang.isEnglish { return en }
    if Lang.isRussian { return ru }
    if Lang.isJapanese { return Tr(zh) }
    return zh
}

private enum AggregateScope: String, CaseIterable, Hashable {
    case all
    case mentions

    var title: String {
        switch self {
        case .all:
            return aggregateCopy("全部", "All", "Все")
        case .mentions:
            return aggregateCopy("提及我", "Mentions", "Упоминания")
        }
    }
}

private struct AggregateSection: Identifiable {
    let id: String
    let title: String
    let chats: [Chat]
    let isPriority: Bool
}

/// iOS 27 notification-center presentation of the authoritative unread rows.
/// The sheet is read-only: opening a row hands off to the existing chat route,
/// while the shared unread state machine remains the single source of truth.
struct UnreadAggregateSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Namespace private var scopeSelectionNS
    @State private var scope: AggregateScope = .all

    private var unreadRows: [Chat] {
        app.chats.filter { $0.unreadCount > 0 }
    }

    private var aggregateIsDark: Bool {
        AppCanvas.isDark(appearance: app.appearance, scheme: scheme)
    }

    private var mentionCount: Int {
        unreadRows.filter { isMentioned($0) }.count
    }

    var body: some View {
        let rows = unreadRows
        let total = rows.reduce(0) { $0 + max(0, $1.unreadCount) }
        let totalText = total > 99 ? "99+" : "\(total)"
        let visible = scope == .mentions
            ? rows.filter { isMentioned($0) }
            : rows
        let sections = makeSections(from: visible)

        ZStack {
            UnreadAggregateVisual.canvas
                .ignoresSafeArea()

            VStack(spacing: 0) {
                aggregateHeader(
                    rows: rows,
                    totalText: totalText
                )

                if rows.isEmpty {
                    emptyState
                } else {
                    aggregateScopeSelector(
                        rows: rows
                    )
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)

                    if visible.isEmpty {
                        scopeEmptyState
                    } else {
                        notificationScroll(sections: sections)
                    }
                }
            }
        }
        .environment(
            \.colorScheme,
            aggregateIsDark ? .dark : .light
        )
        .modifier(UnreadAggregatePresentationModifier())
        .task {
            // 只补齐权威未读行，不清任何会话的未读。
            await app.loadChats()
        }
    }

    private func aggregateHeader(
        rows: [Chat],
        totalText: String
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(Tr("通知中心"))
                    .font(.system(
                        size: 34,
                        weight: .bold
                    ))
                    .tracking(-0.45)
                    .foregroundStyle(C.label)
                    .lineLimit(1)

                Text(
                    "\(totalText) \(aggregateCopy("条未读", "unread", "непрочит."))"
                        + " · \(rows.count) "
                        + aggregateCopy("个会话", "chats", "чатов")
                )
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(C.subLabel)
                .lineLimit(1)
                .monospacedDigit()
            }

            Spacer(minLength: 8)

            Button {
                SystemHaptics.soft()
                dismiss()
            } label: {
                Text(Tr("完成"))
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(AppSemanticColor.highlight)
                    .padding(.horizontal, 15)
                    .frame(height: 38)
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(Capsule()),
                            interactive: true,
                            showsEdge: true,
                            clear: true
                        )
                    }
            }
            .buttonStyle(XDesignPressStyle(scale: 0.94))
            .accessibilityLabel(Tr("关闭"))
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }

    private func aggregateScopeSelector(
        rows: [Chat]
    ) -> some View {
        HStack(spacing: 2) {
            ForEach(
                Array(AggregateScope.allCases.enumerated()),
                id: \.offset
            ) { _, item in
                let selected = scope == item
                let count = item == .mentions
                    ? mentionCount
                    : rows.count
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(
                        .interactiveSpring(
                            response: 0.30,
                            dampingFraction: 0.80,
                            blendDuration: 0.04
                        )
                    ) {
                        scope = item
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(item.title)
                        Text("\(count)")
                            .monospacedDigit()
                            .opacity(0.72)
                    }
                    .font(.system(
                        size: 13,
                        weight: selected ? .semibold : .medium
                    ))
                    .foregroundStyle(selected ? C.label : C.subLabel)
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)
                    .background {
                        if selected {
                            Capsule()
                                .fill(
                                    Color.dyn(
                                        0xFFFFFF,
                                        0x38383C
                                    )
                                )
                                .shadow(
                                    color: Color.black.opacity(
                                        aggregateIsDark ? 0.22 : 0.09
                                    ),
                                    radius: 6,
                                    y: 2
                                )
                                .matchedGeometryEffect(
                                    id: "unread-aggregate-scope",
                                    in: scopeSelectionNS
                                )
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(
                    selected ? .isSelected : []
                )
            }
        }
        .padding(3)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Capsule(style: .continuous)),
                interactive: true,
                showsEdge: true,
                clear: false
            )
        }
    }

    private func notificationScroll(
        sections: [AggregateSection]
    ) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(
                alignment: .leading,
                spacing: 14,
                pinnedViews: [.sectionHeaders]
            ) {
                ForEach(sections) { section in
                    Section {
                        LazyVStack(spacing: 8) {
                            ForEach(section.chats) { chat in
                                notificationCard(chat)
                            }
                        }
                    } header: {
                        aggregateSectionHeader(section)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, max(24, L.safeBottom + 18))
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private func aggregateSectionHeader(
        _ section: AggregateSection
    ) -> some View {
        HStack(spacing: 8) {
            if section.isPriority {
                Image(systemName: "bell.badge.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppSemanticColor.highlight)
            }
            Text(section.title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(
                    section.isPriority
                        ? AppSemanticColor.highlight
                        : C.subLabel
                )
            Spacer(minLength: 0)
            Text("\(section.chats.count)")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(C.subLabel)
                .monospacedDigit()
        }
        .padding(.horizontal, 5)
        .frame(height: 28)
        .frame(maxWidth: .infinity)
        .background(
            UnreadAggregateVisual.canvas.opacity(0.96)
        )
        .textCase(nil)
    }

    private func notificationCard(_ chat: Chat) -> some View {
        let preview = aggregatePreview(chat)
        let title = aggregateTitle(chat)
        let time = TimeFmt.listConversation(chat.listTimestamp)
        let mentioned = preview.mentioned
        let isMuted = chat.muted == true
        let isFlagged = chat.flagged == true
        let isPinned = chat.pinned == true

        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            open(chat)
        } label: {
            HStack(alignment: .top, spacing: 12) {
                aggregateAvatar(
                    chat,
                    title: title
                )
                .overlay(alignment: .topTrailing) {
                    if mentioned {
                        Circle()
                            .fill(AppSemanticColor.highlight)
                            .frame(width: 18, height: 18)
                            .overlay {
                                Image(
                                    systemName: "at"
                                )
                                .font(.system(
                                    size: 9.5,
                                    weight: .bold
                                ))
                                .foregroundStyle(.white)
                            }
                            .overlay {
                                Circle().stroke(
                                    UnreadAggregateVisual.surface,
                                    lineWidth: 1.5
                                )
                            }
                            .offset(x: 3, y: -3)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(
                        alignment: .firstTextBaseline,
                        spacing: 7
                    ) {
                        Text(title)
                            .font(.system(
                                size: 16.5,
                                weight: .semibold
                            ))
                            .tracking(-0.16)
                            .foregroundStyle(C.label)
                            .lineLimit(1)

                        if isMuted {
                            Image(systemName: "bell.slash.fill")
                                .font(.system(
                                    size: 10.5,
                                    weight: .semibold
                                ))
                                .foregroundStyle(C.subLabel)
                                .accessibilityLabel(
                                    aggregateCopy(
                                        "已静音",
                                        "Muted",
                                        "Без звука"
                                    )
                                )
                        }

                        Spacer(minLength: 8)

                        Text(time)
                            .font(.system(
                                size: 12,
                                weight: .medium
                            ))
                            .foregroundStyle(C.subLabel)
                            .lineLimit(1)
                            .layoutPriority(1)
                    }

                    Text(preview.text)
                        .font(.system(
                            size: 14.5,
                            weight: .regular
                        ))
                        .foregroundStyle(
                            mentioned
                                ? C.label.opacity(0.88)
                                : C.subLabel
                        )
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(
                            horizontal: false,
                            vertical: true
                        )

                    HStack(spacing: 6) {
                        if mentioned {
                            notificationTag(
                                aggregateCopy(
                                    "提到了你",
                                    "Mentioned you",
                                    "Упомянули вас"
                                ),
                                symbol: "at",
                                accent: AppSemanticColor.highlight
                            )
                        } else if isFlagged {
                            notificationTag(
                                aggregateCopy(
                                    "标为未读",
                                    "Marked unread",
                                    "Отмечено"
                                ),
                                symbol: "envelope.badge.fill",
                                accent: AppSemanticColor.highlight
                            )
                        }

                        if isPinned {
                            notificationTag(
                                aggregateCopy(
                                    "置顶",
                                    "Pinned",
                                    "Закреплено"
                                ),
                                symbol: "pin.fill",
                                accent: C.subLabel
                            )
                        }

                        Spacer(minLength: 4)

                        Text(
                            UnreadBadgeText.value(
                                chat.unreadCount
                            )
                        )
                        .font(.system(
                            size: 11.5,
                            weight: .semibold
                        ))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                        .padding(
                            .horizontal,
                            chat.unreadCount > 9 ? 5.5 : 0
                        )
                        .frame(minWidth: 22, minHeight: 22)
                        .background(
                            Capsule().fill(
                                ChatNotificationVisual.gradient
                            )
                        )
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                UnreadAggregateVisual.surface,
                in: RoundedRectangle(
                    cornerRadius: 22,
                    style: .continuous
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: 22,
                    style: .continuous
                )
                .strokeBorder(
                    mentioned
                        ? AppSemanticColor.highlight.opacity(0.28)
                        : UnreadAggregateVisual.hairlineColor,
                    lineWidth: mentioned ? 0.9 : 0.6
                )
            }
            .contentShape(
                RoundedRectangle(
                    cornerRadius: 22,
                    style: .continuous
                )
            )
        }
        .buttonStyle(XDesignPressStyle(scale: 0.985))
        .accessibilityLabel(
            "\(title)，\(preview.text)，"
                + "\(chat.unreadCount) "
                + aggregateCopy(
                    "条未读",
                    "unread",
                    "непрочитанных"
                )
        )
    }

    private func notificationTag(
        _ title: String,
        symbol: String,
        accent: Color
    ) -> some View {
        HStack(spacing: 3.5) {
            Image(systemName: symbol)
                .font(.system(size: 8.5, weight: .bold))
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
        }
        .foregroundStyle(accent)
        .padding(.horizontal, 7)
        .frame(height: 21)
        .background(
            Capsule().fill(accent.opacity(0.12))
        )
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 42)

            ZStack {
                NativeUltraThinFrostedSurface(
                    shape: AnyShape(Circle()),
                    showsEdge: true
                )
                Image(systemName: "checkmark.message.fill")
                    .font(.system(size: 30, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(AppSemanticColor.highlight)
            }
            .frame(width: 76, height: 76)

            Text(Tr("没有未读消息"))
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(C.label)

            Text(Tr("所有会话都已读完"))
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(C.subLabel)

            Spacer(minLength: 60)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var scopeEmptyState: some View {
        VStack(spacing: 11) {
            Spacer(minLength: 30)
            Image(systemName: "at.circle")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(C.subLabel.opacity(0.78))
            Text(aggregateCopy(
                "没有提及你的未读消息",
                "No unread mentions",
                "Нет непрочитанных упоминаний"
            ))
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(C.label)
            Text(aggregateCopy(
                "可以切回“全部”查看其他通知",
                "Switch to All to see other notifications",
                "Переключитесь на «Все», чтобы увидеть остальные"
            ))
            .font(.system(size: 13.5, weight: .regular))
            .foregroundStyle(C.subLabel)
            .multilineTextAlignment(.center)
            Spacer(minLength: 60)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 28)
    }

    @ViewBuilder
    private func aggregateAvatar(
        _ chat: Chat,
        title: String
    ) -> some View {
        let isGroup = chat.type == "group"
            || (chat.memberCount ?? 0) > 2
        let sender = chat.lastMessage?.senderId
        let peerId = (chat.memberIds ?? []).first {
            !$0.isEmpty && $0 != app.me?.id
        } ?? (sender != app.me?.id ? sender : nil)
        let peer = peerId.flatMap { app.contact(for: $0) }
        let rawAvatar = (chat.avatar ?? "")
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        let displayAvatar = rawAvatar.isEmpty
            ? (peer?.avatarPath ?? "")
            : rawAvatar
        let mosaic = isGroup
            && (
                rawAvatar.isEmpty
                    || rawAvatar.contains("/uploads/group-")
            )

        if mosaic {
            GroupAvatarMosaic(
                chatId: chat.id,
                memberIds: Array(
                    (chat.memberIds ?? []).prefix(
                        GroupMosaicGeometry.previewMemberLimit
                    )
                ),
                size: 48,
                radius: 24,
                sphereIntensity: 0
            )
            .frame(width: 48, height: 48)
            .environmentObject(app)
        } else {
            Avatar(
                path: displayAvatar,
                size: 48,
                radius: 24,
                circle: true,
                group: isGroup,
                fallbackIcon: isGroup
                    ? "person.3.fill"
                    : "person.fill",
                fallbackName: title
            )
            .frame(width: 48, height: 48)
        }
    }

    private func aggregateTitle(_ chat: Chat) -> String {
        let isGroup = chat.type == "group"
            || (chat.memberCount ?? 0) > 2
        let rawTitle = normalizedConversationLine(
            chat.title ?? "",
            limit: 80
        )
        let sender = chat.lastMessage?.senderId
        let peerId = (chat.memberIds ?? []).first {
            !$0.isEmpty && $0 != app.me?.id
        } ?? (sender != app.me?.id ? sender : nil)
        let peerName = peerId
            .flatMap { app.contact(for: $0)?.name }
            ?? ""
        if rawTitle.isEmpty || rawTitle == "未知用户" {
            if !peerName.isEmpty { return peerName }
            return chat.name.isEmpty
                ? Tr("会话")
                : chat.name
        }
        if isGroup, rawTitle.allSatisfy({
            $0.isNumber || $0 == "-"
        }) {
            return Tr("群聊")
        }
        return rawTitle
    }

    private func isMentioned(_ chat: Chat) -> Bool {
        aggregatePreview(chat).mentioned
    }

    private func aggregatePreview(
        _ chat: Chat
    ) -> (text: String, mentioned: Bool) {
        var value = (chat.lastMessage?.preview ?? "")
            .trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        var mentioned = chat.lastMessage?.mentionMe == true

        for prefix in [
            "[有人@我]",
            "[Mentioned you]",
            "[Упомянули вас]"
        ] where value.hasPrefix(prefix) {
            mentioned = true
            value = String(value.dropFirst(prefix.count))
                .trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
            break
        }

        let kind = chat.lastMessage?.kind ?? ""
        if value.isEmpty || value.hasPrefix("{")
            || [
                "chat_record",
                "chatrecord",
                "record",
                "preview"
            ].contains(kind) {
            value = MessagePreviewCatalog.conversationPreview(
                kind: kind,
                content: value
            )
        }
        if value.isEmpty {
            value = Tr("未读消息")
        }
        return (
            value,
            mentioned && chat.unreadCount > 0
        )
    }

    private func makeSections(
        from rows: [Chat]
    ) -> [AggregateSection] {
        let sorted = rows.sorted {
            $0.listActivityDate > $1.listActivityDate
        }
        var priority: [Chat] = []
        var today: [Chat] = []
        var yesterday: [Chat] = []
        var earlier: [Chat] = []
        let calendar = Calendar.current

        for chat in sorted {
            let mentioned = isMentioned(chat)
            if scope == .mentions {
                if mentioned { priority.append(chat) }
                continue
            }
            if mentioned || chat.flagged == true {
                priority.append(chat)
                continue
            }
            let date = chat.listActivityDate
            if calendar.isDateInToday(date) {
                today.append(chat)
            } else if calendar.isDateInYesterday(date) {
                yesterday.append(chat)
            } else {
                earlier.append(chat)
            }
        }

        var sections: [AggregateSection] = []
        if !priority.isEmpty {
            sections.append(
                AggregateSection(
                    id: scope == .mentions
                        ? "mentions"
                        : "priority",
                    title: scope == .mentions
                        ? aggregateCopy(
                            "提及我的通知",
                            "Mentions",
                            "Упоминания"
                        )
                        : aggregateCopy(
                            "优先通知",
                            "Priority",
                            "Важное"
                        ),
                    chats: priority,
                    isPriority: true
                )
            )
        }
        if !today.isEmpty {
            sections.append(
                AggregateSection(
                    id: "today",
                    title: aggregateCopy(
                        "今天",
                        "Today",
                        "Сегодня"
                    ),
                    chats: today,
                    isPriority: false
                )
            )
        }
        if !yesterday.isEmpty {
            sections.append(
                AggregateSection(
                    id: "yesterday",
                    title: aggregateCopy(
                        "昨天",
                        "Yesterday",
                        "Вчера"
                    ),
                    chats: yesterday,
                    isPriority: false
                )
            )
        }
        if !earlier.isEmpty {
            sections.append(
                AggregateSection(
                    id: "earlier",
                    title: aggregateCopy(
                        "更早",
                        "Earlier",
                        "Ранее"
                    ),
                    chats: earlier,
                    isPriority: false
                )
            )
        }
        return sections
    }

    private func open(_ chat: Chat) {
        let selected = chat
        dismiss()
        Task { @MainActor in
            try? await Task.sleep(
                nanoseconds: 240_000_000
            )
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
                .presentationDetents([.fraction(0.82), .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(32)
                .presentationBackgroundInteraction(
                    .enabled(upThrough: .fraction(0.82))
                )
        } else {
            content
                .presentationDetents([.fraction(0.82), .large])
                .presentationDragIndicator(.visible)
        }
    }
}
