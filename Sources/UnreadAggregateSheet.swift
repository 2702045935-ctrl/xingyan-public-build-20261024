import SwiftUI
import UIKit

/// WeChat-style unread inbox opened by long-pressing the first dock item.
/// Read/unread ownership stays in the shared state machine; this screen only
/// reads and presents the authoritative unread rows.
struct UnreadAggregateSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    private var unreadRows: [Chat] {
        app.chats.filter { $0.unreadCount > 0 }
    }

    private var mentionPrefix: String {
        if Lang.isRussian { return "[Упомянули вас] " }
        if Lang.isEnglish { return "[Mentioned you] " }
        return "[有人@我] "
    }

    var body: some View {
        let rows = unreadRows
        let total = rows.reduce(0) { $0 + max(0, $1.unreadCount) }
        let totalText = total > 99 ? "99+" : "\(total)"

        return ZStack {
            UnreadAggregateVisual.canvas
                .ignoresSafeArea()

            VStack(spacing: 0) {
                aggregateNavigationBar

                if rows.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                            Section {
                                ForEach(
                                    Array(rows.enumerated()),
                                    id: \.element.id
                                ) { index, chat in
                                    Button {
                                        open(chat)
                                    } label: {
                                        aggregateRow(
                                            chat,
                                            showsDivider: index < rows.count - 1
                                        )
                                    }
                                    .buttonStyle(UnreadAggregateRowButtonStyle())
                                    .accessibilityElement(children: .combine)
                                    .accessibilityLabel(
                                        "\(chat.name)，\(chat.unreadCount) "
                                        + Tr("条未读")
                                    )
                                    .accessibilityHint(Tr("打开会话"))
                                }
                            } header: {
                                aggregateSectionHeader(
                                    rows: rows,
                                    totalText: totalText
                                )
                            }

                            Color.clear
                                .frame(height: max(12, L.safeBottom))
                        }
                    }
                    .scrollIndicators(.hidden)
                }
            }
        }
        .modifier(UnreadAggregatePresentationModifier())
        .task {
            // 底栏总数可能来自权威未读快照，打开聚合页时补齐每一行的
            // 未读状态；此请求只读取，不会清任何会话的未读。
            await app.loadChats()
        }
    }

    private var aggregateNavigationBar: some View {
        ZStack {
            Text(Tr("未读消息"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(C.label)
                .lineLimit(1)

            HStack {
                Spacer(minLength: 0)
                Button {
                    dismiss()
                } label: {
                    Text(Tr("完成"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppSemanticColor.highlight)
                        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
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
        HStack(spacing: 7) {
            Circle()
                .fill(AppSemanticColor.highlight)
                .frame(width: 6, height: 6)

            Text(Tr("未读会话"))
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(C.subLabel)
                .lineLimit(1)

            Spacer(minLength: 8)

            Text(
                "\(rows.count) \(Tr("个会话")) · "
                + "\(totalText) \(Tr("条未读"))"
            )
            .font(.system(size: 12, weight: .regular))
            .foregroundStyle(C.time)
            .monospacedDigit()
            .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .frame(height: 34)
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

            Text(Tr("没有未读消息"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(C.label)

            Text(Tr("所有会话都已读完"))
                .font(.system(size: 13.5, weight: .regular))
                .foregroundStyle(C.subLabel)

            Spacer(minLength: 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, max(16, L.safeBottom))
    }

    private func aggregateRow(
        _ chat: Chat,
        showsDivider: Bool
    ) -> some View {
        let isGroup = chat.type == "group"
            || (chat.memberCount ?? 0) > 2
        let preview = aggregatePreview(chat)

        return VStack(spacing: 0) {
            HStack(spacing: UnreadAggregateVisual.avatarGap) {
                aggregateAvatar(chat, isGroup: isGroup)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Text(chat.name)
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(C.label)
                            .lineLimit(1)

                        if chat.muted == true {
                            Image(systemName: "bell.slash.fill")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(C.subLabel.opacity(0.82))
                                .accessibilityLabel(Tr("消息免打扰"))
                        }
                    }

                    HStack(spacing: 0) {
                        if preview.mentioned {
                            Text(mentionPrefix)
                                .foregroundStyle(C.red)
                        }
                        Text(preview.text)
                            .foregroundStyle(C.preview)
                    }
                    .font(.system(size: 14, weight: .regular))
                    .lineLimit(1)
                    .truncationMode(.tail)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .trailing, spacing: 8) {
                    Text(TimeFmt.listConversation(chat.listTimestamp))
                        .font(.system(size: 11.5, weight: .regular))
                        .foregroundStyle(C.time)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)

                    Text(UnreadBadgeText.value(chat.unreadCount))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .tracking(
                            UnreadBadgeText.isOverflow(chat.unreadCount)
                                ? -0.7 : 0
                        )
                        .padding(.horizontal, chat.unreadCount > 9 ? 5 : 0)
                        .frame(minWidth: 18, minHeight: 18)
                        .background(Capsule().fill(C.red))
                }
                .frame(minWidth: 52, alignment: .trailing)
            }
            .padding(.horizontal, UnreadAggregateVisual.rowLeading)
            .frame(minHeight: NativeChatRowMetrics.rowHeight)

            if showsDivider {
                Rectangle()
                    .fill(UnreadAggregateVisual.divider)
                    .frame(height: UnreadAggregateVisual.hairline)
                    .padding(.leading, UnreadAggregateVisual.dividerLeading)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(UnreadAggregateVisual.rowBackground)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func aggregateAvatar(
        _ chat: Chat,
        isGroup: Bool
    ) -> some View {
        let raw = (chat.avatar ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let peerId: String? = {
            guard chat.type != "group" else { return nil }
            let sender = chat.lastMessage?.senderId
            return (chat.memberIds ?? []).first {
                !$0.isEmpty && $0 != app.me?.id
            } ?? (sender != app.me?.id ? sender : nil)
        }()
        let peerAvatar = peerId
            .flatMap { app.contact(for: $0)?.avatarPath } ?? ""
        let displayAvatar = raw.isEmpty ? peerAvatar : raw
        let mosaic = isGroup
            && (raw.isEmpty || raw.contains("/uploads/group-"))

        if mosaic {
            GroupAvatarMosaic(
                chatId: chat.id,
                memberIds: chat.memberIds ?? [],
                size: UnreadAggregateVisual.avatarSize,
                radius: UnreadAggregateVisual.avatarSize / 2
            )
        } else {
            Avatar(
                path: displayAvatar,
                size: UnreadAggregateVisual.avatarSize,
                radius: UnreadAggregateVisual.avatarSize / 2,
                circle: true,
                group: isGroup,
                fallbackName: chat.name,
                level: chat.qqLevel ?? 0
            )
        }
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
    static var rowBackground: Color { C.chatRowBg }
    static let divider = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 1, alpha: 0.09)
            : UIColor(white: 0, alpha: 0.065)
    })
    static let hairline = 1 / max(1, UIScreen.main.scale)
    static let rowLeading: CGFloat = 16
    static let avatarSize: CGFloat = 48
    static let avatarGap: CGFloat = 12
    static let dividerLeading: CGFloat = 76
}

private struct UnreadAggregatePresentationModifier: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16.4, *) {
            content
                .presentationDetents([.fraction(0.52), .large])
                .presentationDragIndicator(.visible)
                .presentationBackgroundInteraction(
                    .enabled(upThrough: .fraction(0.52))
                )
        } else {
            content
                .presentationDetents([.fraction(0.52), .large])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct UnreadAggregateRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                Color.primary
                    .opacity(configuration.isPressed ? 0.055 : 0)
                    .allowsHitTesting(false)
            }
            .animation(
                .easeOut(duration: 0.08),
                value: configuration.isPressed
            )
    }
}
