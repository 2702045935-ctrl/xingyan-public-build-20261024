import SwiftUI

struct ProfileEditViewOld: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var nickname = ""
    @ObservedObject private var ring = Ringtone.shared
    @State private var showRingtone = false
    @State private var bio = ""
    @State private var region = ""
    @State private var gender = "male"
    @State private var phone = ""
    @State private var birthday = ""
    @State private var showBirthday = false
    @State private var showRegion = false
    @State private var showPhone = false
    @State private var showPhoto = false
    @State private var busy = false
    @State private var avatarChangeRevision = 0
    @State private var showMyQR = false

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("个人信息"), back: { dismiss() }) {
                Button {
                    save()
                } label: {
                    Text(busy ? Tr("保存中…") : Tr("保存"))
                        .font(pf(17))
                        .foregroundColor(C.green)
                        .frame(height: L.navH)
                        .padding(.trailing, 16)
                }
                .buttonStyle(.plain)
            }

            ScrollView {
                VStack(spacing: 0) {
                    GroupCard {
                        Button {
                            showPhoto = true
                        } label: {
                            HStack(spacing: 12) {
                                Text(Tr("头像")).font(pf(17)).foregroundColor(C.label)
                                Spacer()
                                Avatar(path: app.me?.avatarPath ?? "", size: 56, radius: 6)
                                Chevron(size: 9, line: 1.6).padding(.trailing, 3)
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 72)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        HairLine(inset: 16)
                        field("昵称", $nickname)

                        HStack(spacing: 8) {
                            Text(Tr("最多 16 个字符；不能用 < > \" ' / \\ 等符号，不能冒用官方或客服"))
                                .font(pf(12)).foregroundColor(C.subLabel)
                            Spacer(minLength: 0)
                            Text("\(nickname.count)/16")
                                .font(pf(12)).foregroundColor(nickname.count > 16 ? C.red : C.subLabel)
                        }
                        .padding(.horizontal, 16).padding(.bottom, 10)
                        HairLine(inset: 16)

                        HStack(spacing: 12) {
                            Text(Tr("星言号")).font(pf(17)).foregroundColor(C.label)
                                .frame(width: 76, alignment: .leading)
                            Text(app.me?.username ?? "-")
                                .font(pf(17))
                                .foregroundColor(C.subLabel)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 56)
                    }

                    Rectangle().fill(C.pageBg).frame(height: 8)

                    GroupCard {
                        HStack(spacing: 12) {
                            Text(Tr("性别")).font(pf(17)).foregroundColor(C.label)
                            Spacer()
                            Picker("", selection: $gender) {
                                Text(Tr("男")).tag("male")
                                Text(Tr("女")).tag("female")
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 140)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 56)
                        HairLine(inset: 16)

                        Button {
                            showRegion = true
                        } label: {
                            HStack(spacing: 12) {
                                Text(Tr("地区")).font(pf(17)).foregroundColor(C.label)
                                Spacer()
                                Text(region.isEmpty ? Tr("未设置") : region)
                                    .font(pf(15)).foregroundColor(C.subLabel)
                                Chevron(size: 9, line: 1.6).padding(.trailing, 3)
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 56)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        HairLine(inset: 16)

                        Button {
                            showBirthday = true
                        } label: {
                            HStack(spacing: 12) {
                                Text(Tr("生日")).font(pf(17)).foregroundColor(C.label)
                                Spacer()
                                Text(birthday.isEmpty ? Tr("未设置") : birthday)
                                    .font(pf(15))
                                    .foregroundColor(C.subLabel)
                                Chevron(size: 9, line: 1.6).padding(.trailing, 3)
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 56)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        HairLine(inset: 16)
                        field("个性签名", $bio)
                    }

                    Rectangle().fill(C.pageBg).frame(height: 8)

                    GroupCard {

                        Button {
                            showPhone = true
                        } label: {
                            HStack(spacing: 12) {
                                Text(Tr("手机号"))
                                    .font(pf(17)).foregroundColor(C.label)
                                    .frame(width: 76, alignment: .leading)
                                Spacer(minLength: 0)
                                Text(phone.isEmpty ? Tr("未绑定") : maskPhone(phone))
                                    .font(pf(17)).foregroundColor(C.subLabel)
                                Chevron(size: 9, line: 1.6).padding(.trailing, 3)
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 56)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    GroupCard {
                        Button {
                            showRingtone = true
                        } label: {
                            HStack(spacing: 12) {
                                Text(Tr("来电铃声")).font(pf(17)).foregroundColor(C.label)
                                Spacer()
                                Text(ring.currentName)
                                    .font(pf(15))
                                    .foregroundColor(C.subLabel)
                                Chevron(size: 9, line: 1.6).padding(.trailing, 3)
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 56)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    Text(Tr("手机号一年只能改一次；头像、昵称、地区、签名想改就改。"))
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 18)
                        .padding(.top, 10)

                    Spacer().frame(height: 30)
                }
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .onAppear {
            nickname = app.me?.nickname ?? ""
            bio = app.me?.bio ?? ""
            region = app.me?.region ?? ""
            gender = app.me?.gender == "female" ? "female" : "male"
            phone = app.me?.phone ?? ""
            birthday = app.me?.birthday ?? ""
        }
        .sheet(isPresented: $showPhoto) {
            NativeAvatarPicker { image in
                changeAvatar(image)
            }
        }
        .sheet(isPresented: $showRingtone) {
            RingtonePicker()
        }
        .sheet(isPresented: $showBirthday) {
            BirthdayPickerSheet(birthday: $birthday)
        }
        .sheet(isPresented: $showRegion) {
            RegionPickerSheet { r in region = r }
        }
        .sheet(isPresented: $showPhone) {
            PhoneChangeSheet().environmentObject(app)
        }
        .sheet(isPresented: $showMyQR) { MyQRView() }

        .onChange(of: region) { v in
            if v != (app.me?.region ?? "") { saveNow(["region": v]) }
        }
        .onChange(of: birthday) { v in
            if v != (app.me?.birthday ?? "") { saveNow(["birthday": v]) }
        }
    }

    private func field(_ title: String, _ text: Binding<String>) -> some View {
        HStack(spacing: 12) {
            Text(title).font(pf(17)).foregroundColor(C.label).frame(width: 76, alignment: .leading)
            TextField("", text: text)
                .font(pf(17))
                .foregroundColor(C.label)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
    }

    private func changeAvatar(_ image: UIImage) {
        busy = true
        avatarChangeRevision += 1
        let revision = avatarChangeRevision
        let localPath = stageLocalAvatarPreview(image)
        app.markMyAvatarPending(path: localPath)
        // The visible profile is already updated. Do not keep the whole edit
        // surface in a busy state while upload and server acknowledgement run.
        busy = false
        Task {
            let retryDelays: [UInt64] = [3, 10, 30]
            for attempt in 0...retryDelays.count {
                guard revision == avatarChangeRevision else { return }
                do {
                    let url = try await API.shared.uploadAvatar(image)
                    guard revision == avatarChangeRevision else { return }
                    await cacheUploadedImage(image, path: url)
                    guard revision == avatarChangeRevision else { return }
                    guard let updated = try await API.shared.updateMyAvatar(url) else {
                        throw APIError.message("服务器没有确认新头像")
                    }
                    guard revision == avatarChangeRevision else { return }
                    app.confirmMyAvatar(url)
                    LocalStore.remove(localPath)
                    app.applyMyProfileUser(updated)
                    await app.refreshMyProfile()
                    return
                } catch {
                    guard attempt < retryDelays.count else {
                        guard revision == avatarChangeRevision else { return }
                        app.schedulePendingMyAvatarSync()
                        app.show(Tr("新头像已保存在本机，网络恢复后会自动同步"))
                        return
                    }
                    try? await Task.sleep(
                        nanoseconds: retryDelays[attempt] * 1_000_000_000
                    )
                }
            }
        }
    }

    private func saveNow(_ fields: [String: Any]) {
        Task {
            do {
                try await API.shared.updateMeChecked(fields)
                app.applyMyProfileFields(fields)
            } catch {
                app.show(error.localizedDescription)
            }
        }
    }

    private func save() {
        busy = true
        Task {
            var fields: [String: Any] = [
                "nickname": nickname,
                "bio": bio,
                "region": region,
                "gender": gender,
                "birthday": birthday
            ]
            if !phone.isEmpty && phone != (app.me?.phone ?? "") { fields["phone"] = phone }
            do {
                try await API.shared.updateMeChecked(fields)
            } catch {

                busy = false
                app.show(error.localizedDescription)
                return
            }
            app.applyMyProfileFields(fields)
            await app.loadContacts()
            busy = false
            app.show(Tr("已保存"))
            dismiss()
        }
    }
}

private struct FriendRequestDateGroup: Identifiable {
    let title: String
    let users: [User]
    var id: String { title }
}

struct NewFriendsView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var incoming: [User] = []
    @State private var outgoing: [User] = []
    @State private var added: [User] = []
    @State private var loading = true
    @State private var keyword = ""
    @State private var busy: Set<String> = []
    @State private var confirmClearFriends = false
    @State private var clearingFriends = false
    @State private var showAddFriend = false
    @State private var hiddenRequestIds: Set<String> = []

    @State private var locallyAccepted: [String: User] = [:]
    private var clearableFriends: [User] {
        app.contacts.filter { $0.bot != true && $0.relation != "self" }
    }

    private func hit(_ u: User) -> Bool {
        if keyword.isEmpty { return true }
        let query = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        return u.name.localizedCaseInsensitiveContains(query)
            || (u.username ?? "").localizedCaseInsensitiveContains(query)
            || (u.requestMessage ?? "").localizedCaseInsensitiveContains(query)
    }
    private var effectiveIncoming: [User] {
        var rows = incoming
        for user in locallyAccepted.values
            where !rows.contains(where: { $0.id == user.id }) {
            rows.insert(user, at: 0)
        }
        return rows.filter { !hiddenRequestIds.contains(requestKey($0)) }
    }
    private var shownIncoming: [User] { effectiveIncoming.filter(hit) }
    private var shownOutgoing: [User] {
        outgoing.filter { hit($0) && !hiddenRequestIds.contains(requestKey($0)) }
    }
    private var shownAdded: [User] {
        added.filter { hit($0) && !hiddenRequestIds.contains(requestKey($0)) }
    }
    private var shownRequests: [User] {
        var seen = Set<String>()
        return (shownIncoming + shownAdded + shownOutgoing).filter {
            seen.insert($0.id).inserted
        }
    }
    private var requestGroups: [FriendRequestDateGroup] {
        var order: [String] = []
        var buckets: [String: [User]] = [:]
        let dated = shownRequests.map { (user: $0, date: requestDate($0)) }
            .sorted { $0.date > $1.date }
        for item in dated {
            let title = requestDayTitle(item.date)
            if buckets[title] == nil { order.append(title) }
            buckets[title, default: []].append(item.user)
        }
        return order.map {
            FriendRequestDateGroup(title: $0, users: buckets[$0] ?? [])
        }
    }
    private var pageCanvas: Color { Color.dyn(0xFFFFFF, 0x000000) }
    private var pageChrome: Color { C.pageBg }
    private var searchFill: Color { C.fieldBg }
    private var pageRule: Color { C.hairline }

    var body: some View {
        let incomingRows = shownIncoming
        let incomingIds = Set(incomingRows.map(\.id))
        let addedIds = Set(shownAdded.map(\.id))
        let expiredIds = Set(incomingRows.filter(requestExpired).map(\.id))

        return VStack(spacing: 0) {
            newFriendsTopBar
            newFriendsSearchBar
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 14)
                .background(pageChrome.ignoresSafeArea(edges: .top))

            List {
                Color.clear
                    .frame(height: 8)
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                if loading && requestGroups.isEmpty {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                    .frame(height: 76)
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(pageCanvas)
                } else if !loading && requestGroups.isEmpty {
                    Text(keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                         ? Tr("暂无朋友验证消息")
                         : Tr("没有匹配的朋友验证消息"))
                        .font(pf(15))
                        .foregroundColor(C.subLabel)
                        .frame(maxWidth: .infinity)
                        .frame(height: 120)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(pageCanvas)
                }

                ForEach(requestGroups) { group in
                    requestSectionHeader(group.title)
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(pageCanvas)
                    ForEach(group.users) { user in
                        requestRow(
                            user,
                            isIncoming: incomingIds.contains(user.id),
                            isAdded: locallyAccepted[user.id] != nil || addedIds.contains(user.id),
                            isExpired: expiredIds.contains(user.id)
                        )
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(pageCanvas)
                    }
                }

                Color.clear
                    .frame(height: max(24, L.safeBottom + 12))
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
            .listStyle(.plain)
            .environment(\.defaultMinListRowHeight, 0)
            .scrollContentBackground(.hidden)
            .scrollIndicators(.hidden)
            .refreshable { await load() }
        }
        .background(pageCanvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .navigationDestination(isPresented: $showAddFriend) {
            AddFriendView()
        }
        .task {
            loadHiddenRequests()
            await load()

            while !Task.isCancelled {
                let pollSeconds: UInt64 = Realtime.shared.connected ? 60 : 4
                try? await Task.sleep(nanoseconds: pollSeconds * 1_000_000_000)
                if Task.isCancelled { break }
                await load()
            }
        }

        .onReceive(Realtime.shared.$event) { ev in
            guard ev.tick > 0 else { return }
            if ev.type == "friend" { Task { await load() } }
        }
        .onChange(of: app.localOutgoingFriendRequests) { _ in
            mergeLocalOutgoing()
        }
        .confirmationDialog(Tr("清除已添加的朋友？"),
                            isPresented: $confirmClearFriends,
                            titleVisibility: .visible) {
            Button(Tr("清除") + " \(clearableFriends.count) " + Tr("位朋友"), role: .destructive) {
                clearAllAddedFriends()
            }
            Button(Tr("取消"), role: .cancel) { }
        } message: {
            Text(Tr("将解除双方朋友关系，并移除当前账号的单聊入口和本机聊天记录。机器人、系统号和群聊会保留，此操作不可撤销。"))
        }
    }

    private var newFriendsTopBar: some View {
        ZStack {
            Text(Tr("新的朋友"))
                .font(pfStyled(size: 17, weight: .semibold))
                .foregroundStyle(C.label)
                .frame(maxWidth: .infinity)

            HStack(spacing: 0) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(C.label)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("返回"))

                Spacer(minLength: 0)

                Menu {
                    Button {
                        showAddFriend = true
                    } label: {
                        Label(Tr("添加朋友"), systemImage: "person.badge.plus")
                    }
                    if !clearableFriends.isEmpty {
                        Button(role: .destructive) {
                            confirmClearFriends = true
                        } label: {
                            Label(Tr("清除已添加的朋友"), systemImage: "person.badge.minus")
                        }
                        .disabled(clearingFriends)
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(C.label)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(Tr("更多"))
                .padding(.trailing, 8)
            }
            .padding(.leading, 4)
        }
        .frame(height: 44)
        .background(pageChrome)
    }

    private var newFriendsSearchBar: some View {
        HStack(spacing: 6) {
            Spacer(minLength: 0)
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(C.subLabel)
            TextField(Tr("账号/手机号"), text: $keyword)
                .font(pfStyled(size: 15))
                .foregroundColor(C.label)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .multilineTextAlignment(.center)
                .frame(maxWidth: 180)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(height: 36)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(searchFill))
    }

    private func requestSectionHeader(_ title: String) -> some View {
        HStack(spacing: 0) {
            Text(title)
                .font(pfStyled(size: 13, weight: .regular))
                .foregroundStyle(C.subLabel)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .frame(height: 30)
        .background(pageCanvas)
    }

    private func requestDate(_ user: User) -> Date {
        TimeFmt.date(user.createdAt ?? "")
            ?? TimeFmt.date(user.addedAt ?? "")
            ?? .distantPast
    }

    private func requestDayTitle(_ date: Date) -> String {
        guard date != .distantPast else { return Tr("三天前") }
        let calendar = Calendar.current
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: date),
            to: calendar.startOfDay(for: Date())
        ).day ?? 0
        return days < 3 ? Tr("近三天") : Tr("三天前")
    }

    private var orbitHeader: some View {
        StarOrbitSearchField(
            placeholder: Tr("搜索昵称、星言号或验证消息"),
            text: $keyword
        )
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 2)
    }

    private var addFriendRow: some View {
        HStack(spacing: L.ctGap) {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color(hex: 0x4C93DD))
                Image(systemName: "person.badge.plus").font(.system(size: 18)).foregroundColor(.white)
            }
            .frame(width: L.ctIcon, height: L.ctIcon)
            Text(Tr("添加朋友")).font(pf(L.ctNameSize)).foregroundColor(C.label)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 13)).foregroundColor(C.subLabel)
        }
        .padding(.leading, L.ctPadL)
        .padding(.trailing, 16)
        .frame(height: L.ctRowH)
        .background(OrbitTheme.cardBackground())
        .clipShape(OrbitTheme.card)
        .contentShape(Rectangle())
    }

    private var clearFriendsRow: some View {
        HStack(spacing: L.ctGap) {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(C.red)
                Image(systemName: "person.badge.minus")
                    .font(.system(size: 18))
                    .foregroundColor(.white)
            }
            .frame(width: L.ctIcon, height: L.ctIcon)
            Text(Tr("清除已添加的朋友"))
                .font(pf(L.ctNameSize))
                .foregroundColor(C.red)
            Spacer(minLength: 0)
            if clearingFriends {
                ProgressView().scaleEffect(0.72)
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13))
                    .foregroundColor(C.subLabel)
            }
        }
        .padding(.leading, L.ctPadL)
        .padding(.trailing, 16)
        .frame(height: L.ctRowH)
        .background(OrbitTheme.cardBackground())
        .clipShape(OrbitTheme.card)
        .contentShape(Rectangle())
    }

    private func clearAllAddedFriends() {
        guard !clearingFriends else { return }
        clearingFriends = true
        app.show(Tr("正在清除已添加的朋友…"))
        Task { @MainActor in
            let result = await API.shared.clearAddedFriends()
            await app.loadContacts()
            await app.loadChats()
            await load()
            clearingFriends = false
            if let error = result.error {
                app.show(Tr("清除失败：") + error)
            } else {
                app.show(Tr("已清除") + " \(result.removed) " + Tr("位朋友"))
            }
        }
    }

    private func sectionHeader(_ t: String, count: Int? = nil) -> some View {
        OrbitSectionLabel(text: t, count: count)
        .frame(height: 30)
    }

    private func requestRow(
        _ user: User,
        isIncoming: Bool,
        isAdded: Bool,
        isExpired: Bool
    ) -> some View {
        let rowHeight: CGFloat = isIncoming && !isExpired ? 66 : 60

        return HStack(spacing: 11) {
            Avatar(path: user.avatarPath, size: 40, radius: 6)

            VStack(alignment: .leading, spacing: 2) {
                Text(user.name)
                    .nicknameStyle(.contact)
                    .foregroundColor(C.label)
                    .lineLimit(1)
                Text(noteOf(user))
                    .font(pfStyled(size: 14, weight: .regular))
                    .foregroundColor(C.subLabel)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            if isAdded {
                Text(Tr("已添加"))
                    .font(pfStyled(size: 15, weight: .regular))
                    .foregroundColor(C.subLabel)
            } else if busy.contains(user.id) {
                ProgressView().scaleEffect(0.72)
            } else if isIncoming && !isExpired {
                Button {
                    respond(user, true)
                } label: {
                    Text(Tr("接受"))
                        .font(pfStyled(size: 15, weight: .medium))
                        .foregroundColor(C.green)
                        .frame(height: 28)
                }
                .buttonStyle(.plain)
            } else if isExpired {
                Text(Tr("已过期"))
                    .font(pfStyled(size: 15, weight: .regular))
                    .foregroundColor(C.subLabel)
            } else {
                Text(Tr("等待验证"))
                    .font(pfStyled(size: 15, weight: .regular))
                    .foregroundColor(C.subLabel)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 24)
        .frame(height: rowHeight)
        .background(pageCanvas)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(pageRule)
                .frame(height: 0.5)
                .padding(.leading, 20)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if isAdded { openChat(user) }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                deleteRequestRecord(user, isIncoming: isIncoming)
            } label: {
                Label(Tr("删除"), systemImage: "trash")
            }
        }
        .contextMenu {
            if isIncoming {
                Button(role: .destructive) {
                    respond(user, false)
                } label: {
                    Label(Tr("拒绝"), systemImage: "xmark")
                }
            }
        }
    }

    private func requestKey(_ user: User) -> String {
        let requestId = user.requestId ?? ""
        return requestId.isEmpty ? user.id : requestId
    }

    private func requestExpired(_ user: User) -> Bool {
        let date = requestDate(user)
        guard date != .distantPast else { return true }
        let days = Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: date),
            to: Calendar.current.startOfDay(for: Date())
        ).day ?? 0
        return days >= 3
    }

    private func loadHiddenRequests() {
        let raw = UserDefaults.standard.string(forKey: hiddenRequestsStorageKey) ?? ""
        hiddenRequestIds = Set(raw.split(separator: "\n").map(String.init))
    }

    private func saveHiddenRequests() {
        UserDefaults.standard.set(
            hiddenRequestIds.sorted().joined(separator: "\n"),
            forKey: hiddenRequestsStorageKey
        )
    }

    private var hiddenRequestsStorageKey: String {
        "chris.newFriends.hidden.v1." + (app.me?.id ?? "anonymous")
    }

    private func deleteRequestRecord(_ user: User, isIncoming: Bool) {
        let key = requestKey(user)
        hiddenRequestIds.insert(key)
        saveHiddenRequests()
        if isIncoming {
            respond(user, false, quiet: true)
            return
        }
        withAnimation(.easeOut(duration: 0.18)) {
            outgoing.removeAll { $0.id == user.id }
            added.removeAll { $0.id == user.id }
            locallyAccepted.removeValue(forKey: user.id)
            app.friendRequests = effectiveIncoming.filter(hit).count
        }
    }

    private func doneRow(_ user: User) -> some View {
        HStack(spacing: L.ctGap) {
            Avatar(path: user.avatarPath, size: L.ctAvatar, radius: 6)
            VStack(alignment: .leading, spacing: 3) {
                Text(user.name).nicknameStyle(.contact).foregroundColor(C.label).lineLimit(1)
                Text(noteOf(user)).font(pf(13)).foregroundColor(C.subLabel).lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(Tr("已添加")).font(pf(14)).foregroundColor(C.subLabel)
        }
        .padding(.leading, L.ctPadL)
        .padding(.trailing, 16)
        .frame(height: 68)
        .contentShape(Rectangle())
    }

    private func removeAddedFriend(_ user: User) {
        guard !busy.contains(user.id) else { return }
        busy.insert(user.id)
        let removedChatIds = app.chats.filter {
            ($0.type ?? "direct") == "direct" && ($0.memberIds ?? []).contains(user.id)
        }.map(\.id)
        Task { @MainActor in
            if let error = await API.shared.removeFriend(userId: user.id) {
                busy.remove(user.id)
                app.show(Tr("删除失败：") + error)
                return
            }

            added.removeAll { $0.id == user.id }
            locallyAccepted.removeValue(forKey: user.id)
            app.applyFriendRemoved(userId: user.id)
            for chatId in removedChatIds { app.forgetChatHistory(chatId, notify: false) }
            await app.loadContacts()
            await app.loadChats()
            await load()
            busy.remove(user.id)
        }
    }

    private func waitingRow(_ user: User) -> some View {
        HStack(spacing: L.ctGap) {
            Avatar(path: user.avatarPath, size: L.ctAvatar, radius: 6)
            VStack(alignment: .leading, spacing: 3) {
                Text(user.name).nicknameStyle(.contact).foregroundColor(C.label).lineLimit(1)
                let n = (user.requestMessage ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                if !n.isEmpty {
                    Text(n).font(pf(13)).foregroundColor(C.subLabel).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Text(Tr("等待验证")).font(pf(14)).foregroundColor(C.subLabel)
        }
        .padding(.leading, L.ctPadL)
        .padding(.trailing, 16)
        .frame(height: 68)
        .contentShape(Rectangle())
    }

    private func noteOf(_ user: User) -> String {
        let n = (user.requestMessage ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return n.isEmpty ? Tr("请求添加你为朋友") : n
    }

    private func openChat(_ user: User) {
        Task {
            guard let chat = try? await API.shared.openDirect(userId: user.id) else {
                app.show(Tr("打不开聊天"))
                return
            }
            await app.prepareChatForExplicitOpen(chat)
            app.openChat = chat
            dismiss()
        }
    }

    private func load() async {
        if let d = try? await API.shared.friendRequests() {
            let localIds = Set(locallyAccepted.keys)
            incoming = d.incoming.filter {
                !localIds.contains($0.id)
            }
            outgoing = d.outgoing
            var mergedAdded = d.added
            mergedAdded.removeAll { localIds.contains($0.id) }
            added = mergedAdded
            mergeLocalOutgoing()
            app.contacts = d.friends
            app.friendRequests = incoming.count
        }
        loading = false
    }

    private func mergeLocalOutgoing() {
        let friendIds = Set(app.contacts.map(\.id))
        var merged = outgoing
        for user in app.localOutgoingFriendRequests
            where !friendIds.contains(user.id) && !merged.contains(where: { $0.id == user.id }) {
            merged.insert(user, at: 0)
        }
        outgoing = merged
    }

    private func respond(_ user: User, _ accept: Bool, quiet: Bool = false) {

        guard !busy.contains(user.id) else { return }

        let backup = incoming
        busy.insert(user.id)
        if accept { locallyAccepted[user.id] = user }
        if accept { app.applyFriendAccepted(user) }
        withAnimation(.easeOut(duration: 0.18)) {
            incoming.removeAll { $0.id == user.id }
        }
        app.friendRequests = incoming.count
        Task {
            let res: (ok: Bool, pending: Int?, chat: Chat?) = (user.requestId ?? "").isEmpty
                ? await API.shared.respondFriend(userId: user.id, accept: accept)
                : await API.shared.respondFriend(requestId: user.requestId ?? "", accept: accept)
            busy.remove(user.id)
            guard res.ok else {

                locallyAccepted[user.id] = nil
                incoming = backup
                app.friendRequests = incoming.count
                app.show(Tr("网络不太好，再试一次"))
                await app.loadContacts()
                await load()
                return
            }
            if let n = res.pending { app.friendRequests = n }
            if !quiet {
                app.show(accept ? Tr("已通过朋友验证") : Tr("已拒绝朋友验证"))
            }
            if accept { UINotification.lightTap() }

            if accept {
                if let chat = res.chat {
                    app.ensureChatVisible(chat)
                    app.openChat = chat
                } else {
                    app.wantChatsTab = true
                }
                dismiss()
                Task {
                    await app.loadContacts()
                    await app.loadChats()
                }
                return
            }

            Task {
                await app.loadContacts()
                await app.loadChats()
                await load()
            }
        }
    }
}

private struct SwipeDeleteFriendRow: View {
    let user: User
    let note: String
    var onOpen: () -> Void
    var onDelete: () -> Void

    @State private var offset: CGFloat = 0
    @State private var startOffset: CGFloat = 0
    @State private var crossedOpen = false

    private let rowHeight: CGFloat = 68
    private let deleteWidth: CGFloat = 80
    private let haptic = UIImpactFeedbackGenerator(style: .light)

    private var swipeAnimation: Animation {
        .interactiveSpring(response: 0.28, dampingFraction: 0.82, blendDuration: 0.08)
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            rowContent
                .frame(height: rowHeight)
                .background(OrbitTheme.cardBackground())
                .offset(x: offset)
                .contentShape(Rectangle())
                .zIndex(1)

            Button {
                close()
                onDelete()
            } label: {
                VStack(spacing: 4) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 17, weight: .medium))
                    Text(Tr("删除"))
                        .font(pf(14, .medium))
                        .lineLimit(1)
                }
                .foregroundColor(.white)
                .frame(width: deleteWidth, height: rowHeight)
                .background(C.red)
            }
            .buttonStyle(.plain)
            .frame(width: max(0, -offset), height: rowHeight, alignment: .trailing)
            .clipped()
            .allowsHitTesting(offset < -1)
            .zIndex(2)
        }
        .frame(height: rowHeight)
        .background(OrbitTheme.cardBackground())
        .clipShape(OrbitTheme.card)
        .overlay(alignment: .leading) {
            GeometryReader { geo in
                RowSwipeCatcher(
                    onTap: { _ in
                        if offset != 0 {
                            close()
                        } else {
                            onOpen()
                        }
                    },
                    onBegan: {
                        startOffset = offset
                        crossedOpen = -offset > deleteWidth * 0.42
                        NotificationCenter.default.post(name: .chrisRowSwipe, object: user.id)
                    },
                    onChanged: { dx in
                        var next = startOffset + dx
                        if next > 0 {
                            next = min(8, next * 0.22)
                        } else if next < -deleteWidth {
                            next = -(deleteWidth + min(42, (-next - deleteWidth) * 0.28))
                        }
                        offset = next

                        let nowOpen = -offset > deleteWidth * 0.42
                        if nowOpen != crossedOpen {
                            crossedOpen = nowOpen
                            haptic.impactOccurred(intensity: nowOpen ? 0.55 : 0.32)
                        }
                    },
                    onEnded: { _, velocity in
                        let shouldOpen: Bool
                        if velocity <= -420 {
                            shouldOpen = true
                        } else if velocity >= 420 {
                            shouldOpen = false
                        } else {
                            shouldOpen = -offset > deleteWidth * 0.42
                        }
                        if shouldOpen { haptic.impactOccurred() }
                        withAnimation(swipeAnimation) {
                            offset = shouldOpen ? -deleteWidth : 0
                        }
                    }
                )
                .frame(width: max(0, geo.size.width + offset), height: geo.size.height)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .chrisRowSwipe)) { note in
            if let id = note.object as? String, id != user.id {
                close()
            }
        }
    }

    private var rowContent: some View {
        HStack(spacing: L.ctGap) {
            Avatar(path: user.avatarPath, size: L.ctAvatar, radius: 6)
            VStack(alignment: .leading, spacing: 3) {
                Text(user.name)
                    .nicknameStyle(.contact)
                    .foregroundColor(C.label)
                    .lineLimit(1)
                Text(note)
                    .font(pf(13))
                    .foregroundColor(C.subLabel)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(Tr("已添加"))
                .font(pf(14))
                .foregroundColor(C.subLabel)
        }
        .padding(.leading, L.ctPadL)
        .padding(.trailing, 16)
    }

    private func close() {
        guard offset != 0 else { return }
        withAnimation(swipeAnimation) { offset = 0 }
    }
}

struct AddFriendView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var keyword = ""
    @State private var results: [User] = []
    @State private var searching = false
    @State private var searched = false
    @State private var errorText: String?
    @State private var target: User?
    @State private var sentTo: Set<String> = []
    @State private var showScan = false
    @State private var showPhoneContacts = false
    @State private var phoneSelectedUser: User?
    @State private var showShareInvite = false
    @State private var searchDebounce: Task<Void, Never>?
    @State private var recentSearches: [String] = UserDefaults.standard
        .stringArray(forKey: "friend.recentSearches") ?? []

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("添加朋友"), back: { dismiss() })

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 16) {
                    addFriendHero

                    if let errorText = errorText {
                        Text(errorText)
                            .font(pf(14))
                            .foregroundColor(C.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 20)
                    }

                    if searching {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text(Tr("正在搜索…"))
                                .font(pf(14))
                                .foregroundStyle(C.subLabel)
                        }
                        .frame(maxWidth: .infinity, minHeight: 108)
                    } else if searched && results.isEmpty {
                        addFriendEmptyState
                    }

                    if !results.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(Tr("搜索结果"))
                                .font(pf(13, .semibold))
                                .foregroundColor(C.subLabel)
                                .padding(.horizontal, 4)

                            ForEach(results) { user in
                                addFriendSurface {
                                    resultRow(user)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    } else if keyword.isEmpty {
                        if !recentSearches.isEmpty {
                            recentSearchSection
                        }
                        addFriendActions
                    }

                    Color.clear.frame(height: max(18, L.safeBottom))
                }
                .padding(.top, 8)
            }
        }
        .background(C.pageBg.ignoresSafeArea(edges: .bottom))
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .fullScreenCover(isPresented: $showScan) {
            ScannerView { text in handleScanned(text, app: app) }
        }
        .sheet(item: $target) { u in
            FriendApplySheet(user: u) {
                sentTo.insert(u.id)
                Task { await app.loadContacts() }
            }
            .environmentObject(app)
        }
        .sheet(isPresented: $showPhoneContacts, onDismiss: {
            guard let user = phoneSelectedUser else { return }
            phoneSelectedUser = nil
            target = user
        }) {
            PhoneContactsView { user in
                phoneSelectedUser = user
                showPhoneContacts = false
            }
            .environmentObject(app)
        }
        .sheet(isPresented: $showShareInvite) {
            ShareSheet(items: [
                Tr("我正在使用星言，点这里下载后可以通过星言号找到我：")
                    + " https://aa.x8iu.com/download.html"
            ])
        }
        .onReceive(Realtime.shared.$event) { ev in
            guard ev.tick > 0 else { return }
            if ev.type == "friend" && !results.isEmpty { search() }
        }
        .onDisappear {
            searchDebounce?.cancel()
            searchDebounce = nil
        }
    }

    private var addFriendHero: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(.white.opacity(0.13))
                    Image(systemName: "person.badge.plus")
                        .font(.system(size: 23, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(width: 52, height: 52)

                VStack(alignment: .leading, spacing: 3) {
                    Text(Tr("发现朋友"))
                        .font(pf(23, .bold))
                        .foregroundStyle(.white)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(app.friendRequests > 0
                                  ? Color(hex: 0xFF7EA4)
                                  : Color(hex: 0x54E5AF))
                            .frame(width: 6, height: 6)
                        Text(app.friendRequests > 0
                             ? "\(app.friendRequests) " + Tr("个新申请")
                             : Tr("通讯录已同步"))
                            .font(pf(11.5, .medium))
                            .foregroundStyle(.white.opacity(0.68))
                    }
                }
                Spacer(minLength: 0)
            }

            searchRow
        }
        .padding(17)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x1D5949),
                                     Color(hex: 0x102A25)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Circle()
                    .fill(Color(hex: 0x45E5B4).opacity(0.22))
                    .frame(width: 160, height: 160)
                    .blur(radius: 46)
                    .offset(x: 126, y: -76)
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .stroke(.white.opacity(0.10), lineWidth: 0.7)
            }
        }
        .shadow(color: .black.opacity(0.16), radius: 18, y: 9)
        .padding(.horizontal, 16)
    }

    private var recentSearchSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(Tr("最近搜索"))
                .font(pf(13, .semibold))
                .foregroundStyle(C.subLabel)
                .padding(.horizontal, 4)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(recentSearches.prefix(6), id: \.self) { value in
                        Button {
                            keyword = value
                            search()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "clock.arrow.circlepath")
                                    .font(.system(size: 11, weight: .medium))
                                Text(value)
                                    .font(pf(12.5, .medium))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(C.label)
                            .padding(.horizontal, 11)
                            .frame(height: 34)
                            .background(C.cardBg, in: Capsule())
                            .overlay {
                                Capsule().stroke(C.hairline.opacity(0.45),
                                                 lineWidth: 0.5)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private var searchRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(C.subLabel)
            TextField(Tr("星言号/手机号"), text: $keyword)
                .font(pf(15.5))
                .foregroundColor(C.label)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .submitLabel(.search)
                .onSubmit { search() }
                .onChange(of: keyword) { value in
                    scheduleSearch(value)
                }
            if !keyword.isEmpty {
                Button {
                    keyword = ""
                    results = []
                    searched = false
                    errorText = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundColor(C.searchIcon)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 13)
        .frame(height: 46)
        .background(C.fieldBg,
                    in: RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .stroke(C.hairline.opacity(0.48), lineWidth: 0.55)
        }
    }

    private func resultRow(_ u: User) -> some View {
        HStack(spacing: 12) {
            Avatar(path: u.avatarPath, size: 50, radius: 25, circle: true)
            VStack(alignment: .leading, spacing: 3) {
                Text(u.name)
                    .nicknameStyle(.identity)
                    .foregroundColor(C.label)
                    .lineLimit(1)
                if let un = u.username, !un.isEmpty {
                    Text(Tr("星言号") + "：" + un)
                        .font(pf(13))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            resultAction(u)
        }
        .padding(.horizontal, 16)
        .frame(height: 72)
        .contentShape(Rectangle())
        .onTapGesture {
            target = u
        }
    }

    @ViewBuilder
    private func resultAction(_ u: User) -> some View {
        let rel = u.relation ?? "none"
        let state = sentTo.contains(u.id) ? "requested" : (u.addState ?? rel)
        if state == "self" {
            Text(Tr("这是你自己")).font(pf(14)).foregroundColor(C.subLabel)
        } else if state == "blocked" {
            HStack(spacing: 5) {
                UnreadDot(size: 7, border: C.cardBg)
                disabledResultChip(Tr("已加入黑名单"))
            }
        } else if state == "blocked_by_peer" || state == "banned" {
            disabledResultChip(Tr("暂时无法添加"))
        } else if state == "requested" {
            Text(Tr("等待验证")).font(pf(14)).foregroundColor(C.subLabel)
        } else if state == "friend" {
            Text(Tr("已添加")).font(pf(14)).foregroundColor(C.subLabel)
        } else if state == "incoming" {
            Button { accept(u) } label: {
                greenChip(Tr("接受"))
            }
            .buttonStyle(MenuPressStyle())
        } else {
            Button { openApply(u) } label: {
                greenChip(Tr("添加到通讯录"))
            }
            .buttonStyle(MenuPressStyle())
        }
    }

    private func disabledResultChip(_ title: String) -> some View {
        Text(title)
            .font(pf(13, .medium))
            .foregroundColor(C.subLabel)
            .padding(.horizontal, 11)
            .frame(height: 30)
            .background(C.fieldBg,
                        in: RoundedRectangle(cornerRadius: 9,
                                             style: .continuous))
    }

    private func greenChip(_ t: String) -> some View {
        Text(t)
            .font(pf(13, .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 13)
            .frame(height: 30)
            .background(Color(hex: 0x25D366),
                        in: RoundedRectangle(cornerRadius: 9,
                                             style: .continuous))
    }

    private var addFriendActions: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Tr("添加朋友"))
                .font(pf(13, .semibold))
                .foregroundColor(C.subLabel)
                .padding(.horizontal, 4)

            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10)
            ], spacing: 10) {
                addFriendActionTile(
                    icon: "qrcode.viewfinder",
                    title: Tr("扫一扫"),
                    tint: Color(hex: 0x19A974)
                ) { showScan = true }
                addFriendActionTile(
                    icon: "person.text.rectangle",
                    title: Tr("手机联系人"),
                    tint: Color(hex: 0x2F80ED)
                ) { showPhoneContacts = true }
                NavigationLink(value: "myQR") {
                    addFriendTileLabel(
                        icon: "qrcode",
                        title: Tr("我的二维码"),
                        tint: Color(hex: 0x8B5CF6)
                    )
                }
                .buttonStyle(.plain)
                NavigationLink(value: "newFriends") {
                    addFriendTileLabel(
                        icon: "person.crop.circle.badge.clock",
                        title: Tr("新的朋友"),
                        tint: Color(hex: 0xE79A2D)
                    )
                }
                .buttonStyle(.plain)
                addFriendActionTile(
                    icon: "square.and.arrow.up",
                    title: Tr("分享星言"),
                    tint: Color(hex: 0x5D6B82)
                ) { showShareInvite = true }
            }
        }
        .padding(.horizontal, 16)
    }

    private func addFriendActionTile(
        icon: String,
        title: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            addFriendTileLabel(icon: icon, title: title, tint: tint)
        }
        .buttonStyle(MenuPressStyle())
    }

    private func addFriendTileLabel(
        icon: String,
        title: String,
        tint: Color
    ) -> some View {
        VStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(
                    LinearGradient(
                        colors: [tint.opacity(0.95), tint.opacity(0.70)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                )
            Text(title)
                .font(pf(11.5, .medium))
                .foregroundStyle(C.label)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 92)
        .background(C.cardBg,
                    in: RoundedRectangle(cornerRadius: 16,
                                         style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(C.hairline.opacity(0.45), lineWidth: 0.55)
        }
    }

    private func addFriendActionRow(icon: String,
                                    title: String,
                                    detail: String,
                                    action: @escaping () -> Void) -> some View {
        Button(action: action) {
            addFriendActionLabel(icon: icon, title: title, detail: detail)
        }
        .buttonStyle(.plain)
    }

    private func addFriendActionLabel(icon: String,
                                      title: String,
                                      detail: String) -> some View {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(Color(hex: 0x25D366), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(pf(16, .medium))
                    .foregroundColor(C.label)
                Text(detail)
                    .font(pf(12.5))
                    .foregroundColor(C.subLabel)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(C.subLabel.opacity(0.72))
        }
        .padding(.horizontal, 14)
        .frame(height: 64)
        .contentShape(Rectangle())
    }

    private func addFriendSurface<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(spacing: 0) { content() }
            .background(C.cardBg)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(C.hairline.opacity(0.45), lineWidth: 0.55)
            }
    }

    private var addFriendEmptyState: some View {
        VStack(spacing: 9) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 32, weight: .light))
                .foregroundColor(C.subLabel)
            Text(Tr("未找到相关用户"))
                .font(pf(15, .medium))
                .foregroundColor(C.label)
            Text(Tr("检查星言号或手机号后再试"))
                .font(pf(12.5))
                .foregroundColor(C.subLabel)
        }
        .frame(maxWidth: .infinity, minHeight: 180)
    }

    private func otherRow(icon: String, title: String, tap: @escaping () -> Void) -> some View {
        Button(action: tap) { otherRowLabel(icon: icon, title: title) }
            .buttonStyle(MenuPressStyle())
    }

    private func otherRowLabel(icon: String, title: String) -> some View {
        HStack(spacing: L.ctGap) {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color(hex: 0x4C93DD))
                Image(systemName: icon).font(.system(size: 17)).foregroundColor(.white)
            }
            .frame(width: L.ctIcon, height: L.ctIcon)
            Text(title).font(pf(L.ctNameSize)).foregroundColor(C.label)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 13)).foregroundColor(C.subLabel)
        }
        .padding(.leading, L.ctPadL)
        .padding(.trailing, 16)
        .frame(height: L.ctRowH)
        .background(C.cardBg)
        .contentShape(Rectangle())
    }

    private func search() {
        searchDebounce?.cancel()
        searchDebounce = nil
        let q = keyword.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return }
        recentSearches.removeAll { $0.caseInsensitiveCompare(q) == .orderedSame }
        recentSearches.insert(q, at: 0)
        recentSearches = Array(recentSearches.prefix(8))
        UserDefaults.standard.set(recentSearches, forKey: "friend.recentSearches")
        searching = true
        errorText = nil
        Task {
            do {
                let list = try await API.shared.searchUsers(q)
                results = list
                searched = true
            } catch {
                results = []
                searched = true
                errorText = (error as? APIError)?.errorDescription ?? Tr("未找到相关用户")
            }
            searching = false
        }
    }

    private func scheduleSearch(_ value: String) {
        searchDebounce?.cancel()
        let query = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            results = []
            searched = false
            errorText = nil
            searching = false
            return
        }
        searchDebounce = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 360_000_000)
            guard !Task.isCancelled else { return }
            search()
        }
    }

    private func openApply(_ u: User) {
        target = u
    }

    private func accept(_ u: User) {
        Task {

            let res = await API.shared.respondFriend(userId: u.id, accept: true)
            guard res.ok else {
                app.show(Tr("到「通讯录 → 新的朋友」里同意"))
                return
            }
            UINotification.lightTap()
            if let n = res.pending { app.friendRequests = n }
            app.show(Tr("已通过朋友验证"))
            if let chat = res.chat {
                app.ensureChatVisible(chat)
                app.openChat = chat
            } else {
                app.wantChatsTab = true
            }
            dismiss()
            Task {
                await app.loadContacts()
                await app.loadChats()
            }
        }
    }
}

struct FriendApplySheet: View {
    let user: User
    var onSent: () -> Void = {}

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var note = ""
    @State private var sending = false
    @FocusState private var noteFocused: Bool

    private var trimmed: String { note.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canSend: Bool { !sending && !trimmed.isEmpty }
    private var canvas: Color {
        scheme == .dark ? Color(hex: 0x151517) : C.luminousCanvas
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(
                title: Tr("发送添加朋友申请"),
                back: { dismiss() },
                backColor: AppSemanticColor.highlight,
                rightGlass: false
            ) {
                Button { send() } label: {
                    Text(sending ? Tr("发送中…") : Tr("发送"))
                        .font(systemTextFont(17, .semibold, relativeTo: .body))
                        .foregroundStyle(
                            canSend
                                ? AppSemanticColor.highlight
                                : C.subLabel.opacity(0.62)
                        )
                        .frame(minWidth: 48, minHeight: 44, alignment: .trailing)
                        .padding(.trailing, 8)
                        .contentShape(Rectangle())
                }
                .buttonStyle(XDesignPressStyle(scale: 0.94))
                .disabled(!canSend)
                .accessibilityLabel(
                    sending ? Tr("发送中…") : Tr("发送")
                )
            }

            List {
                Section {
                    HStack(spacing: 14) {
                        Avatar(
                            path: user.avatarPath,
                            size: 56,
                            radius: 28
                        )
                        .overlay {
                            Circle().stroke(
                                scheme == .dark
                                    ? Color.white.opacity(0.10)
                                    : Color.black.opacity(0.06),
                                lineWidth: 0.5
                            )
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(user.name)
                                .nicknameStyle(.identity)
                                .foregroundStyle(C.label)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                            if let username = user.username,
                               !username.isEmpty {
                                Text(Tr("星言号") + "：" + username)
                                    .font(systemTextFont(
                                        13,
                                        .medium,
                                        relativeTo: .footnote
                                    ))
                                    .foregroundStyle(C.subLabel)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.82)
                            }
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 5)
                    .listRowSeparator(.hidden)
                }

                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(Tr("验证消息"))
                                .font(systemTextFont(
                                    13,
                                    .medium,
                                    relativeTo: .footnote
                                ))
                                .foregroundStyle(C.subLabel)
                            Spacer(minLength: 8)
                            Text("\(note.count)/100")
                                .font(systemTextFont(
                                    12,
                                    .regular,
                                    relativeTo: .caption1
                                ))
                                .foregroundStyle(C.subLabel.opacity(0.78))
                                .monospacedDigit()
                        }

                        ZStack(alignment: .topLeading) {
                            if note.isEmpty {
                                Text(Tr("填写朋友验证申请"))
                                    .font(systemTextFont(
                                        16,
                                        .regular,
                                        relativeTo: .body
                                    ))
                                    .foregroundStyle(C.subLabel.opacity(0.72))
                                    .padding(.top, 8)
                                    .padding(.leading, 5)
                                    .allowsHitTesting(false)
                            }

                            TextField("", text: $note, axis: .vertical)
                                .font(systemTextFont(
                                    16,
                                    .regular,
                                    relativeTo: .body
                                ))
                                .foregroundStyle(C.label)
                                .tint(AppSemanticColor.highlight)
                                .textFieldStyle(.plain)
                                .focused($noteFocused)
                                .lineLimit(3...6)
                                .submitLabel(.done)
                        }
                        .frame(minHeight: 84, alignment: .topLeading)
                    }
                    .padding(.vertical, 7)
                } footer: {
                    Text(Tr("对方通过验证后，你们就能聊天了。"))
                        .font(systemTextFont(
                            13,
                            .regular,
                            relativeTo: .footnote
                        ))
                        .foregroundStyle(C.subLabel)
                }
            }
            .listStyle(.insetGrouped)
            .environment(\.defaultMinListRowHeight, XDesign.Hit.minimum)
            .scrollContentBackground(.hidden)
            .background(canvas.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
        }
        .background(canvas.ignoresSafeArea())
        .tint(AppSemanticColor.highlight)
        .onAppear {
            if note.isEmpty { note = defaultNote() }
        }
        .onChange(of: note) { value in
            if value.count > 100 {
                note = String(value.prefix(100))
            }
        }
        .interactiveDismissDisabled(sending)
    }

    private func defaultNote() -> String {
        let me = (app.me?.name ?? "").trimmingCharacters(in: .whitespaces)
        let u = (app.me?.username ?? "").trimmingCharacters(in: .whitespaces)
        let who = me.isEmpty ? u : me
        return who.isEmpty ? Tr("我是") : Tr("我是") + who
    }

    private func send() {
        guard canSend else { return }
        SystemHaptics.selection()
        sending = true
        Task {
            do {
                let result: (accepted: Bool, friend: User?, chat: Chat?)
                if !user.id.isEmpty {
                    result = try await API.shared.addFriend(userId: user.id, note: trimmed)
                } else if let un = user.username, !un.isEmpty {
                    result = try await API.shared.addFriend(username: un, note: trimmed)
                } else {
                    throw APIError.message(Tr("用户信息不完整，请重新搜索"))
                }
                if result.accepted {
                    app.applyFriendAccepted(result.friend ?? user)
                    app.show(Tr("你们已经是朋友了"))
                    if let chat = result.chat {
                        app.ensureChatVisible(chat)
                        app.openChat = chat
                    } else {
                        app.wantChatsTab = true
                    }
                    Task { await app.loadChats() }
                    dismiss()
                } else {
                    app.noteFriendRequestSent(user, note: trimmed)
                    app.show(Tr("朋友验证申请已发送"))
                }
                onSent()
                dismiss()
            } catch {
                app.show((error as? APIError)?.errorDescription ?? Tr("发送失败"))
            }
            sending = false
        }
    }
}

struct FriendRemarkSheet: View {
    let user: User
    var meta: API.FriendMeta?
    var onSaved: () async -> Void

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var remark = ""
    @State private var tags = ""
    @State private var saving = false

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("设置备注和标签"), back: { dismiss() }) {
                Button { save() } label: {
                    Text(saving ? Tr("保存中…") : Tr("完成"))
                        .font(pf(17))
                        .foregroundColor(C.green)
                        .frame(height: L.navH)
                        .padding(.trailing, 16)
                }
                .buttonStyle(.plain)
                .disabled(saving)
            }

            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Text(Tr("备注名")).font(pf(16)).foregroundColor(C.label)
                        .frame(width: 76, alignment: .leading)
                    TextField(Tr("填写备注名"), text: $remark)
                        .font(pf(16)).foregroundColor(C.label)
                    if !remark.isEmpty {
                        Button { remark = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 15)).foregroundColor(C.searchIcon)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(C.cardBg)

                HairLine(inset: 16)
                HStack(spacing: 12) {
                    Text(Tr("标签")).font(pf(16)).foregroundColor(C.label)
                        .frame(width: 76, alignment: .leading)
                    TextField(Tr("多个标签用顿号隔开"), text: $tags)
                        .font(pf(16)).foregroundColor(C.label)
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(C.cardBg)
            }
            .padding(.top, 12)

            Text(Tr("备注名只你自己看得见：设了以后通讯录和会话列表都显示备注。"))
                .font(pf(12.5))
                .foregroundColor(C.subLabel)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18)
                .padding(.top, 12)
            Spacer()
        }
        .background(C.pageBg.ignoresSafeArea(edges: .bottom))
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .onAppear {
            remark = meta?.remark ?? ""
            tags = (meta?.tags ?? []).joined(separator: "、")
        }
    }

    private func save() {
        saving = true
        let list = tags.split(whereSeparator: { "、,，;； ".contains($0) })
            .map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        Task {
            let cleanRemark = remark.trimmingCharacters(in: .whitespaces)
            let saved = await API.shared.setFriendMeta(userId: user.id,
                                                       remark: cleanRemark,
                                                       tags: list)
            guard saved else {
                saving = false
                app.show(Tr("保存失败"))
                return
            }
            let fallback = user.realNickname?.trimmingCharacters(in: .whitespacesAndNewlines)
            let realName = (fallback?.isEmpty == false) ? fallback! : user.name
            app.applyFriendRemarkLocally(userId: user.id,
                                         displayName: cleanRemark.isEmpty ? realName : cleanRemark,
                                         remark: cleanRemark)
            await app.loadContacts()
            await app.loadChats()
            await onSaved()
            saving = false
            dismiss()
            app.show(Tr("已保存"))
        }
    }
}

struct FriendPermSheet: View {
    let user: User
    var meta: API.FriendMeta?
    var onSaved: () async -> Void

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var noMoments = false
    @State private var hideMine = false
    @State private var blocked = false
    @State private var confirmBlock = false
    @State private var confirmUnblock = false

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("朋友权限"), back: { dismiss() })

            VStack(spacing: 0) {
                toggleRow(Tr("聊天"), true, locked: true)
                HairLine(inset: 16)
                toggleRow(Tr("不看他的朋友圈"), noMoments) { noMoments = $0; save() }
                HairLine(inset: 16)
                toggleRow(Tr("不让他看我的朋友圈"), hideMine) { hideMine = $0; save() }
            }
            .padding(.top, 12)
            .background(C.cardBg)

            VStack(spacing: 8) {
                PanelSectionTitle(text: Tr("安全"))
                PanelCard(solid: true) {
                    if blocked {
                        PanelRow(
                            symbol: "hand.raised.slash.fill",
                            colors: PanelTint.blue,
                            title: Tr("移出黑名单"),
                            subtitle: Tr("恢复接收消息和查看朋友圈")
                        ) {
                            confirmUnblock = true
                        }
                    } else {
                        PanelRow(
                            symbol: "hand.raised.fill",
                            colors: PanelTint.gray,
                            title: Tr("加入黑名单"),
                            subtitle: Tr("阻止对方发消息并隐藏你的朋友圈")
                        ) {
                            confirmBlock = true
                        }
                    }
                }
            }
            .padding(.horizontal, 16)

            Text(Tr("对方将无法给你发消息，也看不到你的朋友圈。聊天记录会保留。"))
                .font(pf(12.5))
                .foregroundColor(C.subLabel)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18)
                .padding(.top, 12)
            Spacer()
        }
        .background(C.pageBg.ignoresSafeArea(edges: .bottom))
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .onAppear {
            noMoments = meta?.noMoments == true
            hideMine = meta?.hideMyMoments == true
            let localBlocked = app.isFriendBlocked(user.id)
            if let meta, let fetchedBlocked = meta.block {
                blocked = fetchedBlocked || localBlocked
                app.applyFriendBlocked(
                    userId: user.id,
                    blocked: blocked
                )
            } else {
                blocked = localBlocked
            }
        }
        .overlay {
            if confirmBlock {
                PanelConfirmDialog(
                    title: Tr("加入黑名单？"),
                    okText: Tr("加入黑名单"),
                    danger: true,
                    message: Tr("对方将无法给你发消息，也看不到你的朋友圈。聊天记录会保留。"),
                    symbol: "hand.raised.fill",
                    onOk: {
                        confirmBlock = false
                        setBlocked(true)
                    },
                    onCancel: { confirmBlock = false }
                )
            }
        }
        .overlay {
            if confirmUnblock {
                PanelConfirmDialog(
                    title: Tr("移出黑名单？"),
                    okText: Tr("移出黑名单"),
                    danger: false,
                    message: Tr("移出后对方可以继续给你发消息。"),
                    symbol: "hand.raised.slash.fill",
                    onOk: {
                        confirmUnblock = false
                        setBlocked(false)
                    },
                    onCancel: { confirmUnblock = false }
                )
            }
        }
    }

    private func toggleRow(_ title: String, _ on: Bool, locked: Bool = false,
                           set: @escaping (Bool) -> Void = { _ in }) -> some View {
        HStack(spacing: 10) {
            Text(title).font(pf(16)).foregroundColor(C.label)
            Spacer(minLength: 8)
            if locked {
                Text(Tr("已开启")).font(pf(14)).foregroundColor(C.subLabel)
            } else {
                Toggle("", isOn: Binding(get: { on }, set: { set($0) }))
                    .labelsHidden()
                    .tint(C.green)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
    }

    private func save(previousBlocked: Bool? = nil) {
        let oldNoMoments = noMoments
        let oldHideMine = hideMine
        let oldBlocked = previousBlocked ?? blocked
        Task {
            let saved = await API.shared.setFriendMeta(userId: user.id, block: blocked,
                                                       noMoments: noMoments, hideMyMoments: hideMine)
            guard saved else {
                noMoments = oldNoMoments
                hideMine = oldHideMine
                blocked = oldBlocked
                app.applyFriendBlocked(
                    userId: user.id,
                    blocked: oldBlocked
                )
                app.show(Tr("没保存上，再试一次"))
                return
            }
            if blocked != oldBlocked {
                app.applyFriendBlocked(
                    userId: user.id,
                    blocked: blocked
                )
            }
            await onSaved()
            if blocked != oldBlocked {
                app.show(
                    blocked ? Tr("已加入黑名单") : Tr("已移出黑名单"),
                    tone: blocked ? .warning : .success
                )
            } else {
                app.show(Tr("朋友权限已保存"))
            }
        }
    }

    private func setBlocked(_ value: Bool) {
        guard blocked != value else { return }
        let previous = blocked
        blocked = value
        app.applyFriendBlocked(userId: user.id, blocked: value)
        save(previousBlocked: previous)
    }
}

private struct GroupMemberChipPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.97 : 1))
            .opacity(configuration.isPressed ? 0.80 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.09),
                       value: configuration.isPressed)
    }
}

private struct GroupPickerContactSection: Identifiable {
    let letter: String
    let users: [User]
    var id: String { letter }
}

private enum GroupPickerStressFixture {
    private static let names = [
        "国际设计与实时通信联合评审组 · 特别长的中文联系人名字（华东区）",
        "Alexandria Montgomery-Wellington",
        "Екатерина Александровна Соколова",
        "عبد الرحمن محمد الطويل",
        "👩🏻‍💻 产品、设计与研发联合工作台",
        "Christopher Wu",
        "王小明👨‍👩‍👧‍👦",
        "Мария",
        "Noah-James O'Connor",
        "备注名与真实姓名都很长仍然需要稳定省略",
        "星友🎧",
        "Emily Chen"
    ]

    static func contacts(from base: [User]) -> [User] {
        base.enumerated().map { index, original in
            var user = original
            user.nickname = names[index % names.count]
                + (index >= names.count ? " \(index + 1)" : "")
            user.username = index % 4 == 0
                ? "invite_layout_\(index + 1)_very_long_username"
                : original.username
            user.avatar = index % 13 == 0 ? "" : original.avatar
            return user
        }
    }
}

struct GroupCreateView: View {
    private enum Step: Equatable { case participants, details }

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    var hidesRootTabBar = true
    var onCancel: (() -> Void)? = nil
    var onCreated: (Chat) -> Void

    @State private var step: Step = .participants
    @State private var name = ""
    @State private var picked: Set<String> = []
    @State private var keyword = ""
    @State private var busy = false
    @State private var groupCreateRequestId = UUID().uuidString
    @State private var highlightedGroupLetter = ""
    @State private var showFaceGroup = false
    @State private var showExistingGroups = false
    @State private var groupPickerStressApplied = false
    @State private var displayedContactSections: [GroupPickerContactSection] = []
    @State private var displayedContactCount = 0
    @State private var selectedContactCache: [User] = []
    @State private var groupDirectoryBuilding = true
    @State private var groupDirectoryTask: Task<Void, Never>?
    @FocusState private var nameFocused: Bool

    private var groupPickerStressTarget: Int {
        Int(ProcessInfo.processInfo.environment[
            "XINGYAN_GROUP_PICKER_STRESS"
        ] ?? "") ?? 0
    }

    private var pickerContacts: [User] {
        let humanContacts = app.contacts.filter { $0.bot != true }
        guard groupPickerStressTarget > 0 else { return humanContacts }
        let visible = min(
            humanContacts.count,
            groupPickerStressTarget + 120
        )
        return GroupPickerStressFixture.contacts(
            from: Array(humanContacts.prefix(visible))
        )
    }

    private var selectedContacts: [User] {
        selectedContactCache
    }

    private var filteredContacts: [User] {
        let query = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        let rows = query.isEmpty ? pickerContacts : pickerContacts.filter { user in
            [user.name, user.username ?? "", user.phone ?? "", user.bio ?? ""]
                .contains { $0.localizedCaseInsensitiveContains(query) }
        }
        return rows.sorted {
            $0.name.localizedCompare($1.name) == .orderedAscending
        }
    }

    private var contactSections: [GroupPickerContactSection] {
        displayedContactSections
    }
    private var pageCanvas: Color { C.pageBg }
    private var pageChrome: Color { C.chrome }
    private var searchFill: Color { C.fieldBg }
    private var pageRule: Color { C.hairline }

    var body: some View {
        VStack(spacing: 0) {
            groupTopBar

            if step == .participants {
                participantPicker
                    .transition(.opacity)
            } else {
                groupDetails
                    .transition(.opacity)
            }
        }
        .background(pageCanvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { goBack() }
        .hidesTabBar(hidesRootTabBar)
        .navigationDestination(isPresented: $showFaceGroup) {
            FaceGroupView { chat in
                onCreated(chat)
            }
        }
        .navigationDestination(isPresented: $showExistingGroups) {
            GroupListView { chat in
                onCreated(chat)
            }
        }
        .onAppear {
            applyGroupPickerStressIfNeeded()
            rebuildGroupDirectory()
        }
        .onChange(of: keyword) { _ in
            rebuildGroupDirectory()
        }
        .onChange(of: app.contacts.count) { _ in
            rebuildGroupDirectory()
        }
        .onDisappear {
            groupDirectoryTask?.cancel()
        }
    }

    private var groupTopBar: some View {
        ZStack {
            Text(step == .participants ? Tr("发起群聊") : Tr("群聊详情"))
                .font(pfStyled(size: 17, weight: .semibold))
                .foregroundStyle(C.label)

            HStack(spacing: 0) {
                Button {
                    goBack()
                } label: {
                    Text(step == .participants ? Tr("取消") : Tr("返回"))
                        .font(pfStyled(size: 16, weight: .regular))
                        .foregroundColor(C.label)
                        .frame(minWidth: 62, minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.plain)
                .padding(.leading, 16)

                Spacer(minLength: 0)

                Button {
                    primaryAction()
                } label: {
                    Text(Tr("完成"))
                        .font(pfStyled(size: 16, weight: .semibold))
                        .foregroundColor(picked.isEmpty
                                         ? C.subLabel
                                         : GroupInviteVisual.accent)
                        .frame(minWidth: 62, minHeight: 44, alignment: .trailing)
                }
                .buttonStyle(.plain)
                .disabled(picked.isEmpty || busy)
                .padding(.trailing, 16)
            }
        }
        .frame(height: 44)
        .background(pageChrome)
    }

    private var canContinue: Bool {
        !picked.isEmpty
            && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var participantPicker: some View {
        VStack(spacing: 0) {
            contactSearch
                .padding(.horizontal, 8)
                .padding(.top, 4)
                .padding(.bottom, 14)
                .background(pageChrome.ignoresSafeArea(edges: .top))

            if !picked.isEmpty {
                selectedPeopleStrip
            }

            ScrollViewReader { proxy in
                ZStack(alignment: .trailing) {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                            existingGroupsEntry
                            groupSectionTitle(Tr("创建新群聊"))
                            groupOptionRow(Tr("面对面建群")) {
                                showFaceGroup = true
                            }
                            groupOptionRow(Tr("选择群聊中的朋友")) {
                                showExistingGroups = true
                            }
                            groupOptionRow(Tr("选择企业微信联系人")) {
                                app.show(Tr("企业微信联系人暂不可用"))
                            }
                            groupSectionTitle(Tr("联系人"))

                            if groupDirectoryBuilding {
                                HStack(spacing: 9) {
                                    ProgressView()
                                    Text(Tr("正在整理联系人…"))
                                        .font(pf(13))
                                        .foregroundColor(C.subLabel)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 96)
                            } else if displayedContactCount == 0 {
                                Text(Tr("没有找到联系人"))
                                    .font(pfStyled(size: 15, weight: .regular))
                                    .foregroundColor(C.subLabel)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 120)
                            }

                            ForEach(contactSections) { section in
                                Section {
                                    ForEach(section.users) { user in
                                        Button {
                                            toggle(user)
                                        } label: {
                                            contactRow(user)
                                        }
                                        .buttonStyle(MenuPressStyle())
                                        .accessibilityAddTraits(
                                            picked.contains(user.id) ? .isSelected : []
                                        )
                                        .id(user.id)
                                    }
                                } header: {
                                    HStack(spacing: 0) {
                                        Text(section.letter)
                                            .font(pfStyled(size: 13, weight: .semibold))
                                            .foregroundColor(
                                                highlightedGroupLetter == section.letter
                                                    ? GroupInviteVisual.accent
                                                    : C.subLabel
                                            )
                                        Spacer(minLength: 0)
                                    }
                                    .padding(.horizontal, 16)
                                    .frame(height: 28)
                                    .background(C.cardBg)
                                    .id("group-letter-\(section.letter)")
                                }
                            }

                        }
                    }
                    .scrollDismissesKeyboard(.interactively)

                    if keyword.isEmpty, !contactSections.isEmpty {
                        ContactIndexBar(
                            available: Set(contactSections.map(\.letter)),
                            onPick: { letter in
                                proxy.scrollTo("group-letter-\(letter)", anchor: .top)
                            },
                            onSearch: {},
                            onHighlight: { letter in
                                highlightedGroupLetter = letter ?? ""
                            }
                        )
                    }
                }
            }
        }
        .background(pageCanvas)
    }

    private var existingGroupsEntry: some View {
        Button {
            showExistingGroups = true
        } label: {
            HStack(spacing: 0) {
                Text(Tr("选择一个已有的群"))
                    .font(pfStyled(size: 16.5, weight: .regular))
                    .foregroundColor(C.label)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(C.subLabel)
            }
            .padding(.horizontal, 16)
            .frame(height: 64)
            .background(C.chatRowBg)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(pageRule)
                    .frame(height: 0.5)
                    .padding(.leading, 16)
            }
        }
        .buttonStyle(MenuPressStyle())
    }

    private func groupSectionTitle(_ title: String) -> some View {
        HStack(spacing: 0) {
            Text(title)
                .font(pfStyled(size: 13, weight: .regular))
                .foregroundColor(C.subLabel)
            Spacer(minLength: 0)
        }
        .padding(.leading, 16)
        .frame(height: 33)
        .background(pageChrome)
    }

    private func groupOptionRow(_ title: String,
                                action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 0) {
                Text(title)
                    .font(pfStyled(size: 16.5, weight: .regular))
                    .foregroundColor(C.label)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(C.subLabel)
            }
            .padding(.horizontal, 16)
            .frame(height: 64)
            .background(C.chatRowBg)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(pageRule)
                    .frame(height: 0.5)
                    .padding(.leading, 16)
            }
        }
        .buttonStyle(MenuPressStyle())
    }

    private var identityCard: some View {
        HStack(spacing: 15) {
            GroupCreationAvatar(users: selectedContacts, size: 64)
                .overlay(Circle().stroke(Color.primary.opacity(0.08), lineWidth: 0.7))
                .shadow(color: Color.black.opacity(0.10), radius: 8, y: 3)

            VStack(alignment: .leading, spacing: 6) {
                Text(Tr("群名称"))
                    .font(pf(12.5, .semibold))
                    .foregroundColor(C.subLabel)

                HStack(spacing: 7) {
                    TextField(Tr("输入群名称"), text: $name)
                        .font(pf(18, .semibold))
                        .foregroundColor(C.label)
                        .focused($nameFocused)
                        .submitLabel(.done)
                        .onSubmit { nameFocused = false }

                    if !name.isEmpty {
                        Button {
                            name = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 16))
                                .foregroundColor(C.subLabel.opacity(0.72))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("\(picked.count) " + Tr("群成员"))
                    .font(pf(12))
                    .foregroundColor(picked.isEmpty ? C.subLabel.opacity(0.78) : C.green)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .background {
            GlassBackground(
                shape: RoundedRectangle(cornerRadius: 22, style: .continuous),
                opacity: 0.90,
                edgeAlpha: 0.22,
                seed: 0.23,
                native: true
            )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.primary.opacity(0.055), lineWidth: 0.7)
        }
    }

    private var createDock: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(canContinue ? Tr("群聊详情") : Tr("选择联系人"))
                    .font(pf(13.5, .semibold))
                    .foregroundColor(C.label)
                Text("\(picked.count) · \(name.isEmpty ? Tr("群名称") : name)")
                    .font(pf(11.5))
                    .foregroundColor(C.subLabel)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            groupCreatePrimaryButton(
                fillsWidth: false,
                height: 44,
                compact: true
            )
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 11)
        .background {
            GlassBackground(
                shape: RoundedRectangle(cornerRadius: 22, style: .continuous),
                opacity: 0.92,
                edgeAlpha: 0.24,
                seed: 0.31,
                native: true
            )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 0.7)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, max(8, L.safeBottom))
    }

    private var selectionSummary: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(C.green.opacity(picked.isEmpty ? 0.11 : 0.17))
                    Image(systemName: picked.isEmpty ? "person.2.fill" : "checkmark")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(C.green)
                }
                .frame(width: 40, height: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(picked.isEmpty
                         ? Tr("选择联系人")
                         : String(format: Tr("已选择 %d 位联系人"), picked.count))
                        .font(pf(16, .semibold))
                        .foregroundColor(C.label)
                    Text(picked.isEmpty ? Tr("至少选择一位好友开始群聊") : Tr("可以继续添加或移除联系人"))
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                }

                Spacer(minLength: 8)

                if !picked.isEmpty {
                    Button {
                        withAnimation(.easeOut(duration: 0.18)) {
                            clearSelectedContacts()
                        }
                    } label: {
                        Text(Tr("清除"))
                            .font(pf(13, .semibold))
                            .foregroundColor(C.green)
                            .padding(.horizontal, 10)
                            .frame(height: 30)
                            .background(Capsule().fill(C.green.opacity(0.1)))
                    }
                    .buttonStyle(.plain)
                }
            }

            if !selectedContacts.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(selectedContacts) { user in
                            Button { toggle(user) } label: {
                                HStack(spacing: 7) {
                                    Avatar(path: user.avatarPath, size: 30, circle: true)
                                    Text(user.name)
                                        .nicknameStyle(.participant)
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
                                    Capsule().fill(C.fieldBg)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(16)
        .background {
            GlassBackground(
                shape: RoundedRectangle(cornerRadius: 20, style: .continuous),
                opacity: 0.88,
                edgeAlpha: 0.20,
                seed: 0.19,
                native: true
            )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(C.hairline, lineWidth: 0.6)
        }
    }

    private var selectedPeopleStrip: some View {
        let visible = Array(selectedContacts.prefix(24))
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(String(format: Tr("已选择 %d 位联系人"), picked.count))
                    .font(pf(12.5, .semibold))
                    .foregroundColor(C.subLabel)
                Spacer(minLength: 0)
                Button {
                    withAnimation(.easeOut(duration: 0.18)) {
                        clearSelectedContacts()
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
                    ForEach(visible) { user in
                        Button { toggle(user) } label: {
                            HStack(spacing: 7) {
                                Avatar(path: user.avatarPath, size: 30, circle: true)
                                Text(user.name)
                                    .nicknameStyle(.participant)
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
                                Capsule().fill(C.fieldBg)
                            )
                        }
                        .buttonStyle(GroupMemberChipPressStyle())
                    }
                    if selectedContacts.count > visible.count {
                        Text("+\(selectedContacts.count - visible.count)")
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

    private var contactSearch: some View {
        HStack(spacing: 6) {
            Spacer(minLength: 0)
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(C.subLabel)
            TextField(Tr("搜索"), text: $keyword)
                .font(pfStyled(size: 15, weight: .regular))
                .foregroundColor(C.label)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .multilineTextAlignment(.center)
                .frame(maxWidth: 180)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(height: 36)
        .background {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(searchFill)
        }
    }

    private func contactRow(_ user: User) -> some View {
        let selected = picked.contains(user.id)
        return HStack(spacing: 0) {
            SelectionCheck(
                selected: selected,
                size: 24,
                tint: GroupInviteVisual.accent,
                idleInk: C.subLabel
            )
            .padding(.leading, 16)

            Avatar(path: user.avatarPath, size: 40, radius: 6)
                .padding(.leading, 16)

            Text(user.name)
                .nicknameStyle(.contact)
                .foregroundColor(C.label)
                .lineLimit(1)
                .layoutPriority(1)
                .padding(.leading, 13)

            Spacer(minLength: 8)
        }
        .padding(.trailing, 18)
        .frame(height: 64)
        .background(C.chatRowBg)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(pageRule)
                .frame(height: 0.5)
                .padding(.leading, 109)
        }
        .contentShape(Rectangle())
    }

    private var groupDetails: some View {
        ScrollView {
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    GroupInviteVisual.accent.opacity(0.18),
                                    GroupInviteVisual.accent.opacity(0.05),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 18,
                                endRadius: 82
                            )
                        )
                        .frame(width: 164, height: 164)

                    Circle()
                        .fill(C.cardBg)
                        .frame(width: 126, height: 126)
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    Color.primary.opacity(0.06),
                                    lineWidth: 0.8
                                )
                        }
                        .shadow(
                            color: Color.black.opacity(0.10),
                            radius: 16,
                            y: 8
                        )

                    GroupCreationAvatar(
                        users: selectedContacts,
                        size: 104
                    )
                    .overlay {
                        Circle()
                            .strokeBorder(
                                Color.white.opacity(0.34),
                                lineWidth: 0.8
                            )
                    }
                    .shadow(
                        color: GroupInviteVisual.accent.opacity(0.18),
                        radius: 12,
                        y: 5
                    )
                }
                .padding(.top, 18)

                VStack(alignment: .leading, spacing: 8) {
                    Text(Tr("群名称"))
                        .font(pf(12.5, .semibold))
                        .foregroundColor(C.subLabel)
                        .padding(.horizontal, 4)

                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(
                                cornerRadius: 10,
                                style: .continuous
                            )
                            .fill(GroupInviteVisual.accent.opacity(0.10))
                            Image(systemName: "person.2.wave.2.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(GroupInviteVisual.accent)
                        }
                        .frame(width: 32, height: 32)

                        TextField(Tr("输入群名称"), text: $name)
                            .font(pf(17, .semibold))
                            .foregroundColor(C.label)
                            .focused($nameFocused)
                            .submitLabel(.done)
                            .onSubmit { nameFocused = false }

                        if !name.isEmpty {
                            Button {
                                name = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundColor(C.subLabel.opacity(0.72))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Tr("清除"))
                        }
                    }
                    .padding(.horizontal, 13)
                    .frame(height: 54)
                    .background(
                        RoundedRectangle(
                            cornerRadius: 15,
                            style: .continuous
                        )
                        .fill(C.cardBg)
                    )
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 15,
                            style: .continuous
                        )
                        .strokeBorder(
                            Color.primary.opacity(0.055),
                            lineWidth: 0.8
                        )
                    }
                    .shadow(
                        color: Color.black.opacity(0.06),
                        radius: 8,
                        y: 3
                    )

                    Text(Tr("群名称创建后仍可修改"))
                        .font(pf(12))
                        .foregroundColor(C.subLabel)
                        .padding(.horizontal, 4)
                }
                .padding(.horizontal, 18)

                VStack(alignment: .leading, spacing: 13) {
                    HStack(spacing: 8) {
                        Text(Tr("群成员"))
                            .font(pf(16, .semibold))
                            .foregroundColor(C.label)

                        Text("\(selectedContacts.count)")
                            .font(pf(11.5, .semibold))
                            .monospacedDigit()
                            .foregroundColor(GroupInviteVisual.accent)
                            .padding(.horizontal, 8)
                            .frame(height: 22)
                            .background(
                                GroupInviteVisual.accent.opacity(0.10),
                                in: Capsule()
                            )

                        Spacer(minLength: 0)

                        Button {
                            withAnimation(.easeOut(duration: 0.2)) {
                                step = .participants
                            }
                        } label: {
                            Label(
                                Tr("添加"),
                                systemImage: "plus"
                            )
                            .font(pf(12.5, .semibold))
                            .foregroundColor(GroupInviteVisual.accent)
                            .padding(.horizontal, 10)
                            .frame(height: 28)
                            .background(
                                GroupInviteVisual.accent.opacity(0.10),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(MenuPressStyle())
                    }

                    LazyVGrid(
                        columns: Array(
                            repeating: GridItem(
                                .flexible(),
                                spacing: 8
                            ),
                            count: 4
                        ),
                        spacing: 12
                    ) {
                        ForEach(
                            Array(selectedContacts.prefix(7))
                        ) { user in
                            VStack(spacing: 5) {
                                Avatar(
                                    path: user.avatarPath,
                                    size: 42,
                                    circle: true
                                )
                                .overlay {
                                    Circle().strokeBorder(
                                        Color.white.opacity(0.28),
                                        lineWidth: 0.7
                                    )
                                }

                                Text(user.name)
                                    .font(pf(10.5, .regular))
                                    .foregroundColor(C.subLabel)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)
                            }
                        }

                        Button {
                            withAnimation(.easeOut(duration: 0.2)) {
                                step = .participants
                            }
                        } label: {
                            VStack(spacing: 5) {
                                ZStack {
                                    Circle()
                                        .fill(
                                            GroupInviteVisual.accent.opacity(0.09)
                                        )
                                    Circle()
                                        .strokeBorder(
                                            GroupInviteVisual.accent.opacity(0.28),
                                            style: StrokeStyle(
                                                lineWidth: 1,
                                                dash: [3.2, 2.8]
                                            )
                                        )
                                    Image(systemName: "plus")
                                        .font(.system(
                                            size: 15,
                                            weight: .semibold
                                        ))
                                        .foregroundColor(
                                            GroupInviteVisual.accent
                                        )
                                }
                                .frame(width: 42, height: 42)

                                Text(
                                    selectedContacts.count > 7
                                        ? "+\(selectedContacts.count - 7)"
                                        : Tr("添加")
                                )
                                .font(pf(10.5, .medium))
                                .foregroundColor(GroupInviteVisual.accent)
                                .lineLimit(1)
                            }
                        }
                        .buttonStyle(MenuPressStyle())
                    }
                }
                .padding(16)
                .background(
                    RoundedRectangle(
                        cornerRadius: 22,
                        style: .continuous
                    )
                    .fill(C.cardBg)
                )
                .overlay {
                    RoundedRectangle(
                        cornerRadius: 22,
                        style: .continuous
                    )
                    .strokeBorder(
                        Color.primary.opacity(0.055),
                        lineWidth: 0.8
                    )
                }
                .shadow(
                    color: Color.black.opacity(0.07),
                    radius: 10,
                    y: 4
                )
                .padding(.horizontal, 18)

                groupCreatePrimaryButton(
                    fillsWidth: true,
                    height: 52,
                    compact: false
                )
                .padding(.horizontal, 18)
                .padding(.top, 4)
            }
            .padding(.bottom, max(24, L.safeBottom + 20))
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            Task { @MainActor in
                await Task.yield()
                nameFocused = true
            }
        }
    }

    private func primaryAction() {
        if step == .participants {
            guard !picked.isEmpty else { app.show(Tr("至少选一个好友")); return }
            if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                name = defaultGroupName()
            }
            withAnimation(.easeOut(duration: 0.2)) { step = .details }
        } else {
            create()
        }
    }

    private func groupCreatePrimaryButton(
        fillsWidth: Bool,
        height: CGFloat,
        compact: Bool
    ) -> some View {
        let enabled = canContinue && !busy
        return Button(action: create) {
            HStack(spacing: compact ? 7 : 9) {
                if busy {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(compact ? 0.72 : 0.80)
                } else {
                    Image(systemName: "person.3.fill")
                        .font(.system(
                            size: compact ? 14 : 16,
                            weight: .semibold
                        ))
                }
                Text(busy ? Tr("创建中…") : Tr("创建群聊"))
                    .font(pf(compact ? 15 : 17, .semibold))
            }
            .foregroundStyle(Color.white.opacity(enabled ? 1 : 0.72))
            .padding(.horizontal, compact ? 18 : 0)
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .frame(height: height)
            .background {
                RoundedRectangle(
                    cornerRadius: compact ? height / 2 : 16,
                    style: .continuous
                )
                .fill(
                    enabled
                        ? LinearGradient(
                            colors: [
                                Color(hex: 0xFF5B63),
                                Color(hex: 0xD82F4F),
                                Color(hex: 0x9D1B3D)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                          )
                        : LinearGradient(
                            colors: [
                                Color.dyn(0x9AA09C, 0x4A4F4C),
                                Color.dyn(0x7E8580, 0x353936)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                          )
                )
                .overlay {
                    RoundedRectangle(
                        cornerRadius: compact ? height / 2 : 16,
                        style: .continuous
                    )
                    .stroke(Color.white.opacity(enabled ? 0.22 : 0.10),
                            lineWidth: 0.8)
                }
                .overlay(alignment: .top) {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(
                                        enabled ? 0.24 : 0.05
                                    ),
                                    Color.white.opacity(0.02),
                                    Color.clear
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: max(7, height * 0.24))
                        .padding(.horizontal, height * 0.34)
                        .blur(radius: 1.2)
                        .offset(y: 1.2)
                        .allowsHitTesting(false)
                }
                .shadow(
                    color: enabled
                        ? Color(hex: 0xA8173C).opacity(0.24)
                        : Color.clear,
                    radius: 12,
                    y: 6
                )
            }
        }
        .buttonStyle(GroupCreatePrimaryButtonStyle(enabled: enabled))
        .disabled(!enabled)
        .accessibilityLabel(busy ? Tr("创建中…") : Tr("创建群聊"))
    }

    private func defaultGroupName() -> String {
        let names = selectedContacts.prefix(3).map(\.name)
        guard !names.isEmpty else { return "" }
        return names.joined(separator: "、") + (selectedContacts.count > 3 ? "…" : "")
    }

    private func goBack() {
        if step == .details {
            nameFocused = false
            withAnimation(.easeOut(duration: 0.2)) { step = .participants }
        } else {
            if let onCancel {
                onCancel()
            } else {
                dismiss()
            }
        }
    }

    private func toggle(_ user: User) {
        guard user.bot != true else { return }
        if picked.contains(user.id) {
            picked.remove(user.id)
            selectedContactCache.removeAll { $0.id == user.id }
        } else {
            picked.insert(user.id)
            selectedContactCache.append(user)
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func clearSelectedContacts() {
        picked.removeAll()
        selectedContactCache.removeAll()
    }

    private func rebuildGroupDirectory() {
        groupDirectoryTask?.cancel()
        groupDirectoryBuilding = true
        let source = pickerContacts
        let query = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        groupDirectoryTask = Task {
            if !query.isEmpty {
                try? await Task.sleep(nanoseconds: 120_000_000)
            }
            guard !Task.isCancelled else { return }
            let built = await Task.detached(priority: .userInitiated) {
                var rows = query.isEmpty ? source : source.filter { user in
                    [user.name, user.username ?? "", user.phone ?? "", user.bio ?? ""]
                        .contains { $0.localizedCaseInsensitiveContains(query) }
                }
                rows.sort {
                    $0.name.localizedCompare($1.name) == .orderedAscending
                }
                var order: [String] = []
                var groups: [String: [User]] = [:]
                for user in rows {
                    let letter = pinyinInitial(user.name)
                    if groups[letter] == nil { order.append(letter) }
                    groups[letter, default: []].append(user)
                }
                order.sort {
                    if $0 == "#" { return false }
                    if $1 == "#" { return true }
                    return $0 < $1
                }
                let sections = order.map {
                    GroupPickerContactSection(letter: $0,
                                              users: groups[$0] ?? [])
                }
                return (sections, rows.count)
            }.value
            guard !Task.isCancelled else { return }
            displayedContactSections = built.0
            displayedContactCount = built.1
            groupDirectoryBuilding = false
        }
    }

    private func applyGroupPickerStressIfNeeded() {
        guard !groupPickerStressApplied else { return }
        guard groupPickerStressTarget > 0 else { return }
        let count = min(groupPickerStressTarget, pickerContacts.count)
        guard count > 0 else { return }
        groupPickerStressApplied = true
        let selected = Array(pickerContacts.prefix(count))
        picked = Set(selected.map(\.id))
        selectedContactCache = selected
    }

    private func create() {
        guard !busy else { return }
        let groupName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if groupName.isEmpty { app.show(Tr("先填个群名称")); return }
        let humanIds = Set(
            app.contacts.lazy
                .filter { $0.bot != true }
                .map(\.id)
        )
        let memberIds = picked.filter { humanIds.contains($0) }
        if memberIds.isEmpty { app.show(Tr("至少选一个好友")); return }
        busy = true
        nameFocused = false
        Task {
            do {
                if let chat = try await API.shared.createGroup(
                    name: groupName,
                    memberIds: Array(memberIds),
                    requestId: groupCreateRequestId
                ) {
                    groupCreateRequestId = UUID().uuidString
                    app.ensureChatVisible(chat)
                    onCreated(chat)
                    dismiss()
                    Task { await app.loadChats() }
                }
            } catch {
                app.show((error as? APIError)?.errorDescription ?? Tr("创建失败"))
            }
            busy = false
        }
    }
}

private struct GroupCreatePrimaryButtonStyle: ButtonStyle {
    let enabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && enabled ? 0.982 : 1)
            .brightness(configuration.isPressed && enabled ? 0.025 : 0)
            .opacity(configuration.isPressed && enabled ? 0.96 : 1)
            .animation(
                .spring(response: 0.20, dampingFraction: 0.82),
                value: configuration.isPressed
            )
    }
}

private struct GroupCreationAvatar: View {
    let users: [User]
    let size: CGFloat

    var body: some View {
        GeometryReader { geo in
            let gap = GroupMosaicGeometry.tileGap(for: size)
            let halfW = (geo.size.width - gap) / 2
            let halfH = (geo.size.height - gap) / 2
            if users.count <= 1 {
                tile(0, width: geo.size.width, height: geo.size.height)
            } else if users.count == 2 || users.count == 3 {
                let frames = GroupMosaicGeometry.frames(
                    in: CGRect(origin: .zero, size: geo.size),
                    count: users.count,
                    gap: gap
                )
                ZStack(alignment: .topLeading) {
                    ForEach(Array(frames.enumerated()), id: \.offset) {
                        index, frame in
                        let corner = GroupMosaicGeometry.tileCornerRadius(
                            for: frame,
                            avatarSide: size,
                            count: users.count
                        )
                        tile(
                            index,
                            width: frame.width,
                            height: frame.height
                        )
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: corner,
                                style: .continuous
                            )
                        )
                        .position(x: frame.midX, y: frame.midY)
                    }
                }
            } else {
                VStack(spacing: gap) {
                    HStack(spacing: gap) {
                        tile(0, width: halfW, height: halfH)
                        tile(1, width: halfW, height: halfH)
                    }
                    HStack(spacing: gap) {
                        tile(2, width: halfW, height: halfH)
                        tile(3, width: halfW, height: halfH)
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    @ViewBuilder
    private func tile(_ index: Int, width: CGFloat, height: CGFloat) -> some View {
        Group {
            if index < users.count, !users[index].avatarPath.isEmpty {
                RemoteImage(path: users[index].avatarPath, icon: "person.fill",
                            maxSide: max(120, size * 2))
                    .frame(width: width, height: height)
                    .clipped()
            } else {
                ZStack {
                    C.fieldBg
                    Image(systemName: "person.fill")
                        .font(.system(size: 22, weight: .regular))
                        .foregroundColor(C.subLabel)
                }
                .frame(width: width, height: height)
            }
        }
    }
}

private struct AvatarStack: View {
    let users: [User]

    var body: some View {
        HStack(spacing: -8) {
            ForEach(Array(users.prefix(3))) { user in
                Avatar(path: user.avatarPath, size: 30, circle: true)
                    .overlay(Circle().stroke(C.cardBg, lineWidth: 1.5))
            }
        }
    }
}

struct FaceGroupView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var onJoined: (Chat) -> Void

    @State private var digits = ""
    @State private var busy = false
    @State private var tip = ""
    @State private var entered = false
    private let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "⌫"]

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                faceHeader
                codeEntry

                if !tip.isEmpty {
                    Label(
                        tip,
                        systemImage: "exclamationmark.circle.fill"
                    )
                    .font(systemTextFont(
                        13.5,
                        .medium,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(Color(uiColor: .systemRed))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .transition(
                        .opacity.combined(
                            with: .scale(scale: 0.96)
                        )
                    )
                }

                primaryAction

                keypad
                    .padding(.top, 2)
                    .allowsHitTesting(!busy)
                    .opacity(busy ? 0.58 : 1)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, max(24, L.safeBottom + 18))
        }
        .scrollIndicators(.hidden)
        .background(
            Color(uiColor: .systemGroupedBackground)
                .ignoresSafeArea()
        )
        .navigationTitle(Tr("面对面建群"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .onAppear {
            if reduceMotion {
                entered = true
            } else {
                withAnimation(
                    .spring(
                        response: 0.44,
                        dampingFraction: 0.88,
                        blendDuration: 0.04
                    )
                ) {
                    entered = true
                }
            }
        }
    }

    private var faceHeader: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        Color(uiColor: .systemBlue)
                            .opacity(0.11)
                    )
                Image(systemName: "person.3.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(Color(uiColor: .systemBlue))
            }
            .frame(width: 70, height: 70)

            Text(Tr("和附近的人一起进群"))
                .font(systemTextFont(
                    23,
                    .bold,
                    relativeTo: .title2
                ))
                .tracking(-0.28)
                .foregroundStyle(C.label)
                .multilineTextAlignment(.center)

            Text(Tr("输入同样的 4 位数字"))
                .font(systemTextFont(
                    15,
                    .regular,
                    relativeTo: .body
                ))
                .foregroundStyle(C.subLabel)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .opacity(entered ? 1 : 0)
        .offset(y: entered ? 0 : 6)
    }

    private var codeEntry: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                ForEach(0..<4, id: \.self) { i in
                    let chars = Array(digits)
                    let active = i == digits.count
                        && digits.count < 4
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(
                            active
                                ? Color(uiColor: .systemBlue)
                                    .opacity(0.07)
                                : Color(uiColor: .tertiarySystemFill)
                        )
                        .frame(maxWidth: .infinity)
                        .frame(height: 68)
                        .overlay {
                            Text(i < chars.count ? String(chars[i]) : "")
                                .font(.system(
                                    size: 30,
                                    weight: .semibold,
                                    design: .rounded
                                ))
                                .monospacedDigit()
                                .foregroundColor(C.label)
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .stroke(
                                    active
                                        ? Color(uiColor: .systemBlue)
                                        : Color.primary.opacity(0.055),
                                    lineWidth: active ? 2 : 0.6
                                )
                        }
                }
            }
            .animation(
                reduceMotion
                    ? nil
                    : .spring(
                        response: 0.24,
                        dampingFraction: 0.82
                    ),
                value: digits
            )

            HStack(spacing: 6) {
                Image(systemName: "clock")
                    .font(.system(size: 12, weight: .medium))
                Text(Tr("数字 3 分钟内有效"))
            }
            .font(systemTextFont(
                13,
                .regular,
                relativeTo: .footnote
            ))
            .foregroundStyle(C.subLabel)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 18)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    Color.primary.opacity(0.055),
                    lineWidth: 0.6
                )
        }
        .opacity(entered ? 1 : 0)
        .offset(y: entered ? 0 : 8)
    }

    private var primaryAction: some View {
        Button {
            enter()
        } label: {
            HStack(spacing: 8) {
                if busy {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.78)
                }
                Text(busy ? Tr("正在进入…") : Tr("进入群聊"))
                    .font(systemTextFont(
                        17,
                        .semibold,
                        relativeTo: .headline
                    ))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                digits.count == 4 && !busy
                    ? Color(uiColor: .systemBlue)
                    : Color(uiColor: .systemGray3),
                in: RoundedRectangle(
                    cornerRadius: 15,
                    style: .continuous
                )
            )
        }
        .buttonStyle(FacePrimaryPressStyle(reduceMotion: reduceMotion))
        .disabled(digits.count != 4 || busy)
        .accessibilityLabel(
            busy ? Tr("正在进入…") : Tr("进入群聊")
        )
    }

    private var keypad: some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(
                    .flexible(),
                    spacing: 12
                ),
                count: 3
            ),
            spacing: 10
        ) {
            ForEach(keys, id: \.self) { key in
                if key.isEmpty {
                    Color.clear.frame(height: 72)
                } else {
                    Button { press(key) } label: {
                        Group {
                            if key == "⌫" {
                                Image(systemName: "delete.left")
                                    .font(.system(
                                        size: 21,
                                        weight: .medium
                                    ))
                            } else {
                                Text(key)
                                    .font(.system(
                                        size: 30,
                                        weight: .regular,
                                        design: .rounded
                                    ))
                            }
                        }
                        .foregroundColor(C.label)
                        .frame(width: 72, height: 72)
                        .contentShape(Circle())
                    }
                    .buttonStyle(
                        FaceKeypadButtonStyle(
                            reduceMotion: reduceMotion
                        )
                    )
                    .accessibilityLabel(
                        key == "⌫" ? Tr("删除") : key
                    )
                }
            }
        }
        .frame(maxWidth: 330)
        .frame(maxWidth: .infinity)
    }

    private func press(_ key: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if key == "⌫" {
            if !digits.isEmpty { digits.removeLast() }
            return
        }
        guard digits.count < 4 else { return }
        digits += key
        tip = ""
    }

    private func enter() {
        guard digits.count == 4, !busy else { return }
        busy = true
        tip = ""
        Task {
            do {
                guard let chat = try await API.shared.faceGroup(code: digits) else {
                    tip = Tr("没进去，再试一次")
                    digits = ""
                    busy = false
                    return
                }
                await app.loadChats()
                onJoined(chat)
                dismiss()
            } catch {
                tip = (error as? APIError)?.errorDescription ?? Tr("没进去，再试一次")
                digits = ""
            }
            busy = false
        }
    }
}

private struct FacePrimaryPressStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(
                configuration.isPressed && !reduceMotion
                    ? 0.985
                    : 1
            )
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(
                reduceMotion
                    ? nil
                    : .spring(
                        response: 0.24,
                        dampingFraction: 0.78
                    ),
                value: configuration.isPressed
            )
    }
}

private struct FaceKeypadButtonStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Circle()
                    .fill(
                        Color.primary.opacity(
                            configuration.isPressed ? 0.09 : 0
                        )
                    )
            }
            .scaleEffect(
                configuration.isPressed && !reduceMotion
                    ? 0.93
                    : 1
            )
            .animation(
                reduceMotion
                    ? nil
                    : .spring(
                        response: 0.22,
                        dampingFraction: 0.74
                    ),
                value: configuration.isPressed
            )
    }
}

struct ServiceView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var eyes = EyesStore.shared

    @State private var cfg: ServiceConfig?
    @State private var bills: [BillItem] = []
    @State private var loading = true
    @State private var rechargeAmount = ""
    @State private var showRecharge = false
    @State private var showMore = false
    @State private var showWallet = false

    @State private var showServiceSupport = false
    @State private var showBillsPage = false

    @State private var showPayCode = false
    @State private var detailChat: Chat?
    @State private var detailInfo: TransferInfo?

    @State private var showAIPage = false
    @State private var rechargeBusy = false
    @State private var rechargeRequestKey = ""
    @State private var rechargeRequestId = ""

    struct BillItem: Identifiable {
        let id: String
        let title: String
        let amount: Double
        let date: String
        let status: String
        var chat: Chat? = nil
        var info: TransferInfo? = nil
    }

    private struct Cell: Identifiable {
        let id: String
        let label: String
        let color: Color
        let svg: String
        let action: String
    }

    private struct Group: Identifiable {
        let id: String
        let title: String
        let cells: [Cell]
        var style: ServiceGroupStyle? = nil
    }

    private let cols = Array(repeating: GridItem(.flexible(), spacing: 0), count: 4)

    private var st: ServiceStyle { cfg?.style ?? ServiceStyle() }

    private var bt: ServiceBottom { cfg?.bottom ?? ServiceBottom() }

    private var groups: [Group] {
        var out: [Group] = []
        if let list = cfg?.groups, !list.isEmpty {
            out = list.compactMap { g in
                let cells = (g.items ?? []).filter { $0.enabled != false }.map { it in
                    Cell(id: it.id,
                         label: it.label,
                         color: Color(hexString: it.color ?? "#1180E0", fallback: 0x1180E0),
                         svg: SvcIcon.markup(it.icon, it.svg),
                         action: it.action ?? "soon")
                }
                return cells.isEmpty ? nil : Group(id: g.id, title: g.title, cells: cells, style: g.style)
            }
        } else {
            out = ServiceFallback.groups.map { pair in
                Group(id: pair.0, title: pair.0, cells: pair.1.map { row in
                    Cell(id: row.0, label: row.0,
                         color: Color(hexString: row.2, fallback: 0x1180E0),
                         svg: SvcIcon.markup(row.1, nil), action: "soon")
                })
            }
        }

        if let last = out.last {
            let ai = Cell(id: "ai.assistant",
                          label: Tr("AI 助手"),
                          color: C.green,
                          svg: #"<svg data-key="svc.ai" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3.4l1.9 5.1 5.1 1.9-5.1 1.9-1.9 5.1-1.9-5.1L5 10.4l5.1-1.9z"/><path d="M18.6 16.4l.8 2 2 .8-2 .8-.8 2-.8-2-2-.8 2-.8z"/></svg>"#,
                          action: "ai")
            out[out.count - 1] = Group(id: last.id, title: last.title,
                                       cells: last.cells + [ai], style: last.style)
        }
        return out
    }

    private var balanceText: String { "¥" + moneyFmt(app.me?.balance ?? 0) }

    private var walletSubText: String { (st.maskAmount ?? true) ? "¥****" : balanceText }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: cfg?.title ?? Tr("服务"), back: { dismiss() }) {
                Button { showMore = true } label: {
                    WeChatDots()
                        .frame(width: 44, height: L.navH)
                }
                .buttonStyle(.plain)
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    if cfg?.card?.enabled != false { greenCard.padding(.top, 13) }
                    ForEach(Array(groups.enumerated()), id: \.element.id) { idx, g in
                        groupCard(g).padding(.top, topGap(idx))
                    }
                    billsCard.padding(.top, 8)
                    Color.clear.frame(height: 24)
                }
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .navigationDestination(isPresented: $showWallet) { WalletView() }
        .sheet(isPresented: $showServiceSupport) { SupportView().environmentObject(app) }
        .navigationDestination(isPresented: $showBillsPage) { BillsView() }
        .navigationDestination(isPresented: $showPayCode) { PayCodePage() }

        .fullScreenCover(isPresented: $showAIPage) {
            XiaoxingAssistantHostView().environmentObject(app)
        }
        .confirmationDialog(Tr("服务"), isPresented: $showMore, titleVisibility: .hidden) {
            Button(Tr(bt.moreRefresh ?? "刷新账单")) { Task { await loadBills() } }
            Button(Tr(bt.moreRecharge ?? "充值")) { rechargeAmount = ""; showRecharge = true }
            Button(Tr(bt.moreCancel ?? "取消"), role: .cancel) { }
        }
        .sheet(isPresented: Binding(
            get: { detailInfo != nil },
            set: { if !$0 { detailInfo = nil; detailChat = nil } }
        )) {
            if let c = detailChat, let i = detailInfo {
                BillDetailView(chat: c, info: i)
            }
        }
        .alert(Tr("充值"), isPresented: $showRecharge) {
            TextField(Tr("金额"), text: $rechargeAmount).keyboardType(.decimalPad)
            Button(Tr("充值")) { doRecharge() }
            Button(Tr("取消"), role: .cancel) { }
        }
        .task {
            await loadConfig()
            await loadBills()

            if !eyes.loaded { await eyes.refresh() }
        }

        .onReceive(Realtime.shared.$event) { ev in
            guard ev.tick > 0 else { return }
            if ev.type == "transfer" || ev.type == "balance" { Task { await loadBills() } }
            if ev.type == "ui" { Task { await loadConfig() } }
        }
    }

    private var greenCard: some View {
        let c = cfg?.card

        let bg = Color(hexString: c?.bg ?? "#E02F24", fallback: 0xE02F24)
        let s = st
        return ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(bg)

            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(LinearGradient(colors: [Color.white.opacity(0.18), Color.clear, Color.black.opacity(0.07)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))

            if let img = s.cardImage, !img.isEmpty {
                RemoteImage(path: img)
                    .frame(maxWidth: .infinity)
                    .frame(height: s.cardHeight)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            HStack(alignment: .top, spacing: 0) {
                halfView(c?.left, label: "收付款", icon: "svc.pay", action: "pay", sub: "")

                Rectangle().fill(Color.white.opacity(0.18))
                    .frame(width: 0.7, height: 46)
                    .padding(.top, 6)
                halfView(c?.right, label: "钱包", icon: "svc.wallet", action: "wallet", sub: walletSubText)
            }
            .padding(.horizontal, 25)
            .padding(.top, 33)
        }
        .frame(height: s.cardHeight)
        .padding(.horizontal, 8)
        .shadow(color: Color.black.opacity(0.12), radius: 12, y: 6)
    }

    private func halfView(_ h: ServiceHalf?, label fallbackLabel: String,
                          icon fallbackIcon: String, action fallbackAction: String, sub fallbackSub: String) -> some View {
        let rawLabel = h?.label ?? ""
        let label = rawLabel.isEmpty ? fallbackLabel : rawLabel
        let rawSub = h?.sub ?? ""
        let sub = rawSub.isEmpty ? fallbackSub : rawSub
        let s = st
        return Button {
            run(h?.action ?? fallbackAction, label)
        } label: {
            VStack(spacing: 0) {
                SVGIcon(markup: SvcIcon.markup(h?.icon ?? fallbackIcon, h?.svg), size: s.icon, color: s.cardText)
                    .frame(width: s.icon, height: s.icon)
                Text(label)
                    .font(pf(s.cardNameSize))
                    .foregroundColor(s.cardText)
                    .padding(.top, 17)
                if !sub.isEmpty {
                    MoneyLabel(text: sub, size: s.cardSubSizeV, curSize: s.curFontSize,
                               color: s.cardText.opacity(s.cardSubOpacityV))
                        .padding(.top, 10)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private func groupCard(_ g: Group) -> some View {
        let s = st

        return VStack(spacing: 0) {
            Text(g.title)
                .font(pf(s.titleSize))
                .foregroundColor(s.titleColor)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 16.7)
                .frame(height: s.titleHeight)

            LazyVGrid(columns: cols, spacing: 0) {
                ForEach(g.cells) { c in
                    Button {
                        run(c.action, c.label)
                    } label: {
                        VStack(spacing: 0) {

                            ZStack {
                                RoundedRectangle(cornerRadius: (s.icon + 14) * 0.29, style: .continuous)
                                    .fill(LinearGradient(colors: [c.color.opacity(0.18), c.color.opacity(0.07)],
                                                         startPoint: .topLeading,
                                                         endPoint: .bottomTrailing))
                                    .frame(width: s.icon + 14, height: s.icon + 14)
                                SVGIcon(markup: c.svg, size: s.icon, color: c.color)
                                    .frame(width: s.icon, height: s.icon)
                            }
                            Text(c.label)
                                .font(pf(s.textSize))
                                .foregroundColor(s.gridText)
                                .lineLimit(1)
                                .padding(.top, 10)
                        }
                        .padding(.top, 14)
                        .frame(maxWidth: .infinity)
                        .frame(height: s.cellHeight, alignment: .top)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.bottom, 20)
        }
        .background { CardGlassBox(radius: 16) }
        .padding(.horizontal, 8)
        .shadow(color: Color.black.opacity(0.055), radius: 9, y: 3)
    }

    private func topGap(_ idx: Int) -> CGFloat {
        guard idx > 0 else { return 8 }
        let prev = groups[idx - 1].style?.gapBottom ?? 8
        let cur = groups[idx].style?.gapTop ?? 0
        return CGFloat(max(8, prev + cur))
    }

    private var billsCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text(Tr(bt.billTitle ?? "账单"))
                    .font(pf(14))
                    .foregroundColor(Color.dyn(0x7A7A7A, 0x8A8A8A))
                Spacer(minLength: 0)
                Text(balanceText)
                    .font(pf(13))
                    .foregroundColor(C.subLabel)

                if UIConfig.num("billsShow", 1) > 0 {
                    Button { showBillsPage = true } label: {
                        Text(Tr(bt.billAll ?? "全部账单"))
                            .font(pf(13))
                            .foregroundColor(C.green)
                            .padding(.leading, 14)
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    rechargeAmount = ""
                    showRecharge = true
                } label: {
                    Text(Tr(bt.billRecharge ?? "充值"))
                        .font(pf(13))
                        .foregroundColor(C.green)
                        .padding(.leading, 14)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16.7)
            .frame(height: 48)

            if loading {
                ProgressView().padding(.vertical, 26)
            } else if bills.isEmpty {
                Text(Tr(bt.billEmpty ?? "还没有账单项"))
                    .font(pf(14))
                    .foregroundColor(C.subLabel)
                    .padding(.vertical, 26)
            } else {
                ForEach(bills) { bill in
                    Button {
                        if let chat = bill.chat, let info = bill.info {
                            detailChat = chat
                            detailInfo = info
                        }
                    } label: {
                        VStack(spacing: 0) {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(bill.title).font(pf(16)).foregroundColor(C.label)
                                    Text(bill.date).font(pf(12.5)).foregroundColor(C.subLabel)
                                }
                                Spacer(minLength: 0)
                                VStack(alignment: .trailing, spacing: 3) {
                                    Text("¥\(moneyFmt(bill.amount))")
                                        .font(pfMoney(16))
                                        .foregroundColor(C.label)
                                    Text(bill.status).font(pf(12.5)).foregroundColor(C.subLabel)
                                }
                                Chevron(size: 9, line: 1.6)
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 66)
                            HairLine(inset: 16)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .background { CardGlassBox(radius: 16) }
        .padding(.horizontal, 8)
        .padding(.bottom, 20)
    }

    private func run(_ action: String, _ label: String) {
        switch action {
        case "wallet":
            showWallet = true
        case "pay":
            showPayCode = true
        case "ai":
            openAI()
        default:

            if label.contains("客服") { showServiceSupport = true }
            else if label.contains("经营") { showWallet = true }
            else { app.show(soonTip(label)) }
        }
    }

    private func soonTip(_ label: String) -> String {
        Tr((bt.soonTip ?? "「{label}」还没接后端，先把页面做出来").replacingOccurrences(of: "{label}", with: label))
    }

    private func loadConfig() async {
        if let got = try? await API.shared.serviceConfig() {
            cfg = got
        }
    }

    private func openAI() {
        showAIPage = true
    }

    private func doRecharge() {
        guard !rechargeBusy else { return }
        guard let amount = Double(rechargeAmount), amount > 0 else {
            app.show(Tr("金额不对"))
            return
        }
        rechargeBusy = true
        let requestKey = String(format: "%.2f", amount)
        if rechargeRequestKey != requestKey || rechargeRequestId.isEmpty {
            rechargeRequestKey = requestKey
            rechargeRequestId = UUID().uuidString
        }
        Task {
            if let balance = try? await API.shared.recharge(
                amount,
                requestId: rechargeRequestId
            ) {
                app.me = try? await API.shared.me()
                rechargeRequestKey = ""
                rechargeRequestId = ""
                rechargeBusy = false
                app.show(Lang.isJapanese
                         ? "チャージ完了。残高 ¥\(moneyFmt(balance))"
                         : "充值成功，余额 ¥\(moneyFmt(balance))")
            } else {
                rechargeBusy = false
                app.show(Tr("充值失败"))
            }
        }
    }

    private func loadBills() async {
        loading = true
        var found: [BillItem] = []
        for chat in app.chats.prefix(14) {
            guard let result = try? await API.shared.messages(chatId: chat.id, limit: 40) else { continue }
            for m in result.messages where m.kindName == "transfer" {
                guard let data = m.body.data(using: .utf8),
                      let o = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
                let mine = (o["fromId"] as? String) == app.me?.id
                let amount = (o["amount"] as? Double) ?? 0
                let status = (o["status"] as? String) ?? "pending"
                let state = status == "received" ? "已收款" :
                            (status == "refunded" ? "已退回" : "待收款")
                found.append(BillItem(id: (o["id"] as? String) ?? m.id,
                                      title: mine ? "转账给 \(chat.name)" : "\(chat.name) 转账给你",
                                      amount: amount,
                                      date: TimeFmt.bill(o["createdAt"] as? String ?? m.createdAt),
                                      status: state,
                                      chat: chat,
                                      info: TransferInfo(json: m.body)))
            }
        }
        bills = found.sorted { $0.date > $1.date }
        loading = false
    }
}
