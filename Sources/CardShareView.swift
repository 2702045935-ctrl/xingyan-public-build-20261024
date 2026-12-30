import SwiftUI

struct CardShareView: View {

    let user: User

    var onSent: () -> Void = {}

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var query = ""
    @State private var picked: Set<String> = []
    @State private var sending = false

    private var recentRows: [Chat] {
        let list = app.chats.filter { c in
            if (c.type ?? "direct") == "group" { return true }
            return c.memberIds?.contains(user.id) != true
        }
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return list }
        return list.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    private var contactRows: [User] {
        let q = query.trimmingCharacters(in: .whitespaces)
        let recentUserIds = Set(recentRows.compactMap { chat -> String? in
            guard (chat.type ?? "direct") != "group" else { return nil }
            return chat.memberIds?.first(where: { $0 != app.me?.id })
        })
        return app.contacts.filter { u in
            guard u.id != user.id, u.bot != true, !recentUserIds.contains(u.id) else { return false }
            if q.isEmpty { return true }
            let name = u.name + " " + (u.username ?? "")
            return name.localizedCaseInsensitiveContains(q)
        }
    }

    private var pickedCount: Int { picked.count }
    private var pageCanvas: Color { C.pageBg }
    private var pageChrome: Color { C.chrome }
    private var searchFill: Color { C.fieldBg }
    private var pageRule: Color { C.hairline }

    private func pickKey(_ c: Chat) -> String { "chat:" + c.id }

    private func pickKey(_ u: User) -> String {
        if let c = app.chats.first(where: {
            ($0.type ?? "direct") != "group" && ($0.memberIds?.contains(u.id) == true)
        }) {
            return pickKey(c)
        }
        return "user:" + u.id
    }

    var body: some View {
        VStack(spacing: 0) {
            cardTopBar

            VStack(spacing: 0) {
                cardSearch
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 10)

                XingyanIdentityCompactCard(
                    name: decode(user.name),
                    username: decode(user.username ?? ""),
                    avatar: user.avatarPath
                )
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }
            .background(Color.clear)

            if !picked.isEmpty {
                selectedStrip
            }

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if !recentRows.isEmpty {
                        sectionTitle(Tr("最近聊天"))
                        ShareActionGroup {
                            let rows = Array(recentRows.prefix(30))
                            ForEach(Array(rows.enumerated()),
                                    id: \.offset) { index, c in
                                chatRow(
                                    c,
                                    showsDivider: index < rows.count - 1
                                )
                            }
                        }
                    }
                    if !contactRows.isEmpty {
                        sectionTitle(Tr("联系人"))
                        ShareActionGroup {
                            let rows = Array(contactRows.prefix(80))
                            ForEach(Array(rows.enumerated()),
                                    id: \.offset) { index, u in
                                contactRow(
                                    u,
                                    showsDivider: index < rows.count - 1
                                )
                            }
                        }
                    }
                    if recentRows.isEmpty && contactRows.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 24)).foregroundColor(C.subLabel)
                            Text(Tr("没有找到联系人")).font(pf(14)).foregroundColor(C.subLabel)
                        }
                        .frame(maxWidth: .infinity).padding(.top, 56)
                    }
                    Spacer(minLength: max(24, L.safeBottom))
                }
            }
            .background(pageCanvas)
        }
        .background(pageCanvas.ignoresSafeArea())
        .presentationDetents([.fraction(0.82), .large])
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
    }

    private var cardTopBar: some View {
        ZStack {
            Text(Tr("发送名片"))
                .font(systemTextFont(
                    17,
                    .semibold,
                    relativeTo: .headline
                ))
                .foregroundColor(C.label)
            HStack(spacing: 0) {
                Button { dismiss() } label: {
                    Text(Tr("取消"))
                        .font(systemTextFont(
                            16,
                            .regular,
                            relativeTo: .body
                        ))
                        .foregroundStyle(Color(uiColor: .systemBlue))
                        .frame(minWidth: 54, minHeight: 36,
                               alignment: .leading)
                }
                .buttonStyle(XDesignPressStyle(scale: 0.96))
                .disabled(sending)

                Spacer(minLength: 0)

                Button {
                    sendPicked()
                } label: {
                    Group {
                        if sending {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Text(picked.isEmpty
                                 ? Tr("发送")
                                 : Tr("发送") + "(\(pickedCount))")
                                .font(systemTextFont(
                                    16,
                                    .semibold,
                                    relativeTo: .body
                                ))
                                .foregroundStyle(
                                    picked.isEmpty
                                        ? C.subLabel
                                        : CheckmarkVisual.blue
                                )
                        }
                    }
                    .frame(minWidth: 54, minHeight: 36,
                           alignment: .trailing)
                }
                .buttonStyle(XDesignPressStyle(scale: 0.96))
                .disabled(picked.isEmpty || sending)
            }
            .padding(.horizontal, 14)
        }
        .frame(height: 48)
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

    private var cardSearch: some View {
        HStack(spacing: 6) {
            Spacer(minLength: 0)
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(C.subLabel)
            TextField(Tr("搜索"), text: $query)
                .font(systemTextFont(
                    15,
                    .regular,
                    relativeTo: .body
                ))
                .foregroundColor(C.label)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .multilineTextAlignment(.center)
                .frame(maxWidth: 180)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(searchFill)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(pageRule.opacity(0.52), lineWidth: 0.5)
        }
    }

    private var selectedStrip: some View {
        HStack(spacing: 8) {
            Text(Tr("已选择") + " \(pickedCount) " + Tr("位联系人"))
                .font(systemTextFont(
                    12.5,
                    .semibold,
                    relativeTo: .footnote
                ))
                .foregroundColor(C.subLabel)
            Spacer(minLength: 0)
            Button {
                withAnimation(.easeOut(duration: 0.16)) {
                    picked.removeAll()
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
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .background(Color.clear)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(systemTextFont(
                13,
                .semibold,
                relativeTo: .footnote
            ))
            .foregroundColor(C.subLabel)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 20)
            .frame(height: 30)
            .background(Color.clear)
    }

    @ViewBuilder
    private func chatAvatar(_ chat: Chat, size: CGFloat) -> some View {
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

    private func chatRow(
        _ c: Chat,
        showsDivider: Bool = true
    ) -> some View {
        let key = pickKey(c)
        let on = picked.contains(key)
        return Button {
            if on { picked.remove(key) } else { picked.insert(key) }
        } label: {
            HStack(spacing: 0) {
                SelectionCheck(
                    selected: on,
                    size: 24,
                    tint: CheckmarkVisual.blue,
                    idleInk: C.subLabel
                )
                .padding(.leading, 16)
                chatAvatar(c, size: 40)
                    .padding(.leading, 16)
                Text(c.name)
                    .font(systemTextFont(
                        16,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundColor(C.label)
                    .lineLimit(1)
                    .layoutPriority(1)
                    .padding(.leading, 13)
                Spacer(minLength: 8)
            }
            .padding(.trailing, 18)
            .frame(height: 62)
            .background(Color.clear)
            .overlay(alignment: .bottom) {
                if showsDivider {
                    Rectangle()
                        .fill(pageRule.opacity(0.72))
                        .frame(height: 0.5)
                        .padding(.leading, 109)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(sending)
    }

    private func contactRow(
        _ u: User,
        showsDivider: Bool = true
    ) -> some View {
        let key = pickKey(u)
        let on = picked.contains(key)
        return Button {
            if on { picked.remove(key) } else { picked.insert(key) }
        } label: {
            HStack(spacing: 0) {
                SelectionCheck(
                    selected: on,
                    size: 24,
                    tint: CheckmarkVisual.blue,
                    idleInk: C.subLabel
                )
                .padding(.leading, 16)
                Avatar(path: u.avatarPath, size: 40, radius: 20, circle: true)
                    .padding(.leading, 16)
                Text(u.name)
                    .nicknameStyle(.contact)
                    .foregroundColor(C.label)
                    .lineLimit(1)
                    .layoutPriority(1)
                    .padding(.leading, 13)
                Spacer(minLength: 8)
            }
            .padding(.trailing, 18)
            .frame(height: 62)
            .background(Color.clear)
            .overlay(alignment: .bottom) {
                if showsDivider {
                    Rectangle()
                        .fill(pageRule.opacity(0.72))
                        .frame(height: 0.5)
                        .padding(.leading, 109)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(sending)
    }

    private func sendPicked() {
        let chatIds = picked.compactMap { key -> String? in
            key.hasPrefix("chat:") ? String(key.dropFirst(5)) : nil
        }
        let userIds = picked.compactMap { key -> String? in
            key.hasPrefix("user:") ? String(key.dropFirst(5)) : nil
        }
        guard !chatIds.isEmpty || !userIds.isEmpty else {
            app.show(Tr("先选一个聊天"))
            return
        }
        let payload = [
            "userId": user.id,
            "name": user.name,
            "username": user.username ?? "",
            "avatar": user.avatarPath
        ]
        let content = (try? JSONSerialization.data(withJSONObject: payload))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{\"userId\":\"\(user.id)\"}"

        sending = true
        Task { @MainActor in
            var sent = 0
            var failed = 0
            for chatId in chatIds {
                do {
                    _ = try await API.shared.send(chatId: chatId, kind: "card", content: content)
                    sent += 1
                } catch {
                    failed += 1
                }
            }
            for userId in userIds {
                do {
                    let chat = try await API.shared.directChat(userId: userId)
                    _ = try await API.shared.send(chatId: chat.id, kind: "card", content: content)
                    sent += 1
                } catch {
                    failed += 1
                }
            }
            sending = false
            guard sent > 0 else {
                app.show(Tr("名片没发出去"))
                return
            }
            onSent()
            dismiss()
            app.show(failed == 0 ? Tr("已发送") : Tr("已发送 \(sent) 个，\(failed) 个失败"))
        }
    }

    private func decode(_ s: String) -> String {
        s.removingPercentEncoding ?? s
    }
}
