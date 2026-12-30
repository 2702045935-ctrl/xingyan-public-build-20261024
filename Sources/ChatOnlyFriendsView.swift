import SwiftUI

struct ChatOnlyFriendsView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var keyword = ""

    var onOpenChat: (Chat) -> Void

    private struct FriendChat: Identifiable {
        let chat: Chat
        let peer: User

        var id: String { chat.id }
        var title: String { peer.name }
        var preview: String {
            normalizedConversationLine(chat.lastMessage?.preview ?? "")
        }
        var activityDate: Date { chat.listActivityDate }
        var unread: Int { max(0, chat.unread ?? 0) }
    }

    private struct DateSection: Identifiable {
        let id: String
        let title: String
        let rows: [FriendChat]
    }

    private var usesDark: Bool {
        AppCanvas.isDark(appearance: app.appearance, scheme: scheme)
    }

    private var allRows: [FriendChat] {
        let me = app.me?.id ?? ""
        let friends = Set(app.contacts.map(\.id))
        return app.chats.compactMap { chat in
            guard (chat.type ?? "direct") == "direct",
                  !chat.isOfficialConversation,
                  chat.sysTeam != true,
                  chat.bot == nil,
                  let peerId = (chat.memberIds ?? []).first(where: {
                      !$0.isEmpty && $0 != me
                  }),
                  friends.contains(peerId),
                  let peer = app.contact(for: peerId) else {
                return nil
            }
            return FriendChat(chat: chat, peer: peer)
        }
        .sorted {
            if $0.activityDate == $1.activityDate {
                return $0.title.localizedCompare($1.title) == .orderedAscending
            }
            return $0.activityDate > $1.activityDate
        }
    }

    private var rows: [FriendChat] {
        let key = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return allRows }
        return allRows.filter {
            $0.title.localizedCaseInsensitiveContains(key)
                || $0.preview.localizedCaseInsensitiveContains(key)
        }
    }

    private var sections: [DateSection] {
        guard !keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return makeSections(rows)
        }
        return [DateSection(id: "search", title: Tr("搜索结果"), rows: rows)]
    }

    private var unreadTotal: Int {
        allRows.reduce(0) { $0 + $1.unread }
    }

    private var canvas: Color {
        AppCanvas.color(appearance: app.appearance, scheme: scheme)
    }

    private var cardFill: Color {
        usesDark ? C.cardBg : Color(uiColor: .secondarySystemGroupedBackground)
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("仅聊天的朋友"), back: { dismiss() })

            List {
                overview
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)

                Section {
                    searchField
                        .listRowInsets(EdgeInsets(top: 4, leading: 0,
                                                  bottom: 4, trailing: 0))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                if rows.isEmpty {
                    emptyState
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                } else {
                    ForEach(sections) { section in
                        Section {
                            ForEach(section.rows) { row in
                                Button {
                                    app.prepareChatForImmediatePresentation(row.chat)
                                    onOpenChat(row.chat)
                                } label: {
                                    friendRow(row)
                                }
                                .buttonStyle(.plain)
                                .listRowInsets(EdgeInsets())
                                .listRowBackground(cardFill)
                                .listRowSeparatorTint(C.hairline.opacity(0.55))
                            }
                        } header: {
                            Text(section.title)
                                .font(pf(12.5, .semibold))
                                .foregroundStyle(C.subLabel)
                                .textCase(nil)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .refreshable { await app.loadChats() }
        }
        .background(canvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .task {
            if app.chats.isEmpty { await app.loadChats() }
        }
    }

    private var overview: some View {
        HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x5E6874), Color(hex: 0x353C46)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 50, height: 50)

            VStack(alignment: .leading, spacing: 4) {
                Text("\(allRows.count) " + Tr("位朋友"))
                    .font(pf(21, .semibold))
                    .foregroundStyle(C.label)
                    .monospacedDigit()
                HStack(spacing: 6) {
                    Circle()
                        .fill(unreadTotal > 0 ? ChatNotificationVisual.color : C.green)
                        .frame(width: 6, height: 6)
                    Text(unreadTotal > 0
                         ? "\(unreadTotal) " + Tr("条未读")
                         : Tr("最近聊天"))
                        .font(pf(12.5, .medium))
                        .foregroundStyle(unreadTotal > 0
                                         ? ChatNotificationVisual.color
                                         : C.subLabel)
                }
            }

            Spacer(minLength: 8)

            if let newest = allRows.first {
                Text(TimeFmt.list(newest.chat.lastMessage?.createdAt))
                    .font(pf(12, .medium))
                    .foregroundStyle(C.subLabel)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, 15)
        .frame(height: 82)
        .background(cardFill,
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(C.hairline.opacity(usesDark ? 0.58 : 0.42),
                        lineWidth: 0.6)
        }
        .padding(.horizontal, 12)
        .padding(.top, 6)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(C.subLabel)
            TextField(Tr("搜索朋友或聊天内容"), text: $keyword)
                .font(pf(15))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !keyword.isEmpty {
                Button {
                    keyword = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(C.subLabel.opacity(0.78))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background(ContactSearchVisual.fill(dark: usesDark),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(ContactSearchVisual.border(dark: usesDark),
                        lineWidth: 0.5)
        }
        .padding(.horizontal, 12)
    }

    private func friendRow(_ row: FriendChat) -> some View {
        HStack(spacing: 13) {
            ZStack(alignment: .bottomTrailing) {
                Avatar(path: row.peer.avatarPath,
                       size: 48,
                       radius: 24,
                       circle: true,
                       level: (row.peer.qqLevel ?? 0) > 1 ? (row.peer.qqLevel ?? 0) : 0)
                if row.peer.online == true {
                    Circle()
                        .fill(C.green)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(cardFill, lineWidth: 2))
                        .offset(x: 1, y: 1)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(row.title)
                        .font(pf(16, .medium))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    if row.peer.moodIcon?.isEmpty == false {
                        Text(row.peer.moodIcon ?? "")
                            .font(.system(size: 12))
                    }
                }

                Text(row.preview.isEmpty ? Tr("还没有消息") : row.preview)
                    .font(pf(13))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 8) {
                Text(TimeFmt.list(row.chat.listTimestamp))
                    .font(pf(11.5, row.unread > 0 ? .semibold : .regular))
                    .foregroundStyle(row.unread > 0
                                     ? C.subLabel.opacity(0.92)
                                     : C.subLabel.opacity(0.68))
                    .monospacedDigit()

                if row.unread > 0 {
                    Text(UnreadBadgeText.value(row.unread))
                        .font(pf(10.5, .semibold))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .padding(.horizontal, row.unread > 9 ? 6 : 0)
                        .frame(
                            minWidth: ChatBadgeMetrics.minSide,
                            minHeight: ChatBadgeMetrics.minSide
                        )
                        .background(Capsule().fill(ChatNotificationVisual.color))
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(C.subLabel.opacity(0.42))
                        .frame(height: 20)
                }
            }
        }
        .padding(.horizontal, 15)
        .frame(height: 76)
        .contentShape(Rectangle())
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: keyword.isEmpty
                  ? "bubble.left.and.bubble.right"
                  : "magnifyingglass")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(C.subLabel)
            Text(keyword.isEmpty ? Tr("还没有和朋友的聊天") : Tr("没有匹配的聊天"))
                .font(pf(15, .medium))
                .foregroundStyle(C.label)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 42)
    }

    private func makeSections(_ source: [FriendChat]) -> [DateSection] {
        let calendar = Calendar.current
        var order: [String] = []
        var grouped: [String: [FriendChat]] = [:]
        for row in source {
            let date = row.activityDate == .distantPast ? nil : row.activityDate
            let key: String
            if let date {
                key = ISO8601DateFormatter().string(
                    from: calendar.startOfDay(for: date)
                )
            } else {
                key = "earlier"
            }
            if grouped[key] == nil { order.append(key) }
            grouped[key, default: []].append(row)
        }
        return order.map { key in
            let list = grouped[key] ?? []
            let date = list.first.flatMap {
                $0.activityDate == .distantPast ? nil : $0.activityDate
            }
            return DateSection(id: key,
                               title: sectionTitle(for: date),
                               rows: list)
        }
    }

    private func sectionTitle(for date: Date?) -> String {
        guard let date else { return Tr("更早") }
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return Tr("今天") }
        if calendar.isDateInYesterday(date) { return Tr("昨天") }
        return calendar.isDate(date,
                               equalTo: Date(),
                               toGranularity: .year)
            ? TimeFmt.monthDay(date)
            : TimeFmt.yearMonthDay(date)
    }
}
