import SwiftUI

/// Long-press unread aggregate opened from the first dock item.
/// Read/unread ownership stays in the shared state machine; this is display-only.
struct UnreadAggregateSheet: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    private var unreadRows: [Chat] {
        app.chats.filter { $0.unreadCount > 0 }
    }

    private var sheetBackground: Color {
        Color.dyn(0xF2F2F7, 0x151517)
    }

    private var cardBackground: Color {
        Color.dyn(0xFFFFFF, 0x1C1C1E)
    }

    private var separator: Color {
        Color.primary.opacity(scheme == .dark ? 0.13 : 0.075)
    }

    var body: some View {
        let rows = unreadRows
        let total = rows.reduce(0) { $0 + max(0, $1.unreadCount) }
        return ZStack {
            sheetBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                aggregateHeader(rows: rows, total: total)

                if rows.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(rows.enumerated()), id: \.element.id) { index, chat in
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
                                    "\(chat.name)，\(chat.unreadCount) \(Tr("条未读"))"
                                )
                                .accessibilityHint(Tr("打开会话"))
                            }
                        }
                        .background(cardBackground)
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 20,
                                style: .continuous
                            )
                        )
                        .overlay {
                            RoundedRectangle(
                                cornerRadius: 20,
                                style: .continuous
                            )
                            .stroke(
                                separator,
                                lineWidth: 0.6
                            )
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, max(18, L.safeBottom + 8))
                    }
                    .scrollIndicators(.hidden)
                }
            }
        }
        .modifier(UnreadAggregatePresentationModifier())
    }

    private func aggregateHeader(rows: [Chat],
                                 total: Int) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(Tr("未读消息"))
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(C.label)
                if rows.isEmpty {
                    Text(Tr("所有会话都已读完"))
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundStyle(C.subLabel)
                } else {
                    Text(
                        "\(rows.count) \(Tr("个会话")) · "
                        + "\(UnreadBadgeText.value(total)) \(Tr("条未读"))"
                    )
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(C.subLabel)
                    .monospacedDigit()
                }
            }

            Spacer(minLength: 8)

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(C.subLabel)
                    .frame(width: 32, height: 32)
                    .background(
                        Circle().fill(
                            Color.primary.opacity(scheme == .dark ? 0.10 : 0.055)
                        )
                    )
                    .overlay {
                        Circle().stroke(
                            C.hairline.opacity(scheme == .dark ? 0.55 : 0.75),
                            lineWidth: 0.5
                        )
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("关闭"))
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 14)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 24)
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 42, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color(uiColor: .systemGreen))
            Text(Tr("没有未读消息"))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(C.label)
            Text(Tr("所有会话都已读完"))
                .font(.system(size: 13.5, weight: .regular))
                .foregroundStyle(C.subLabel)
            Spacer(minLength: 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, L.safeBottom + 16)
    }

    private func aggregateRow(_ chat: Chat,
                              showsDivider: Bool) -> some View {
        let preview = (chat.lastMessage?.preview ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return VStack(spacing: 0) {
            HStack(spacing: 12) {
                Avatar(
                    path: chat.avatar ?? "",
                    size: 46,
                    radius: 23,
                    circle: true
                )
                .overlay {
                    Circle().stroke(
                        Color.primary.opacity(scheme == .dark ? 0.12 : 0.07),
                        lineWidth: 0.6
                    )
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(chat.name)
                            .font(.system(size: 16.5, weight: .semibold))
                            .foregroundStyle(C.label)
                            .lineLimit(1)
                        if chat.muted == true {
                            Image(systemName: "bell.slash.fill")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(C.subLabel.opacity(0.86))
                        }
                    }
                    Text(preview.isEmpty ? Tr("未读消息") : preview)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .trailing, spacing: 7) {
                    Text(TimeFmt.listConversation(chat.listTimestamp))
                        .font(.system(size: 11.5, weight: .regular))
                        .foregroundStyle(C.subLabel.opacity(0.88))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)

                    Text(UnreadBadgeText.value(chat.unreadCount))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .padding(.horizontal, chat.unreadCount > 9 ? 6 : 0)
                        .frame(minWidth: 22, minHeight: 22)
                        .background(
                            Capsule().fill(
                                Color(uiColor: ChatNotificationVisual.ui)
                            )
                        )
                        .overlay {
                            Capsule().stroke(
                                Color.white.opacity(scheme == .dark ? 0.18 : 0.28),
                                lineWidth: 0.6
                            )
                        }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(minHeight: 72, alignment: .center)

            if showsDivider {
                Rectangle()
                    .fill(separator)
                    .frame(height: 0.5)
                    .padding(.leading, 72)
            }
        }
        .contentShape(Rectangle())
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
            .background(
                configuration.isPressed
                    ? Color.primary.opacity(0.055)
                    : Color.clear
            )
            .animation(
                .easeOut(duration: 0.10),
                value: configuration.isPressed
            )
    }
}
