import SwiftUI
import UIKit

struct ContactSection: Identifiable {
    var id: String { letter }
    let letter: String
    let users: [User]
    var virtualStart: Int? = nil
    var virtualCount: Int = 0

    var count: Int {
        virtualStart == nil ? users.count : virtualCount
    }

    func user(at index: Int) -> User? {
        if let virtualStart {
            return ContactStressFixture.contact(at: virtualStart + index)
        }
        guard users.indices.contains(index) else { return nil }
        return users[index]
    }
}

enum ContactVisual {
    static var accent: Color { AppSemanticColor.highlight }
    static var indexFill: Color { AppSemanticColor.highlight }
    static var star: Color { Color.dyn(0xF2B43B, 0xFFD60A) }
}

enum ContactSearchVisual {
    static func fill(dark: Bool) -> Color {
        dark ? C.chatRowBg : Color(uiColor: .secondarySystemGroupedBackground)
    }

    static func border(dark: Bool) -> Color {
        dark ? C.hairline.opacity(0.38) : Color.black.opacity(0.045)
    }
}

private struct ContactDirectorySnapshot {
    var sections: [ContactSection] = []
    var usersByID: [String: User] = [:]
    var letters: Set<String> = []
    var isEmpty = true

    static func build(contacts: [User], keyword: String) -> Self {
        var contactByID: [String: User] = [:]
        contactByID.reserveCapacity(contacts.count)
        var unique: [User] = []
        unique.reserveCapacity(contacts.count)
        var identityIndex: [String: Int] = [:]
        identityIndex.reserveCapacity(contacts.count)
        var initialCache: [Character: String] = [:]
        initialCache.reserveCapacity(96)
        for user in contacts where !contactIsHidden(user) {
            let username = (user.username ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            let identity = username.isEmpty
                ? "id:" + user.id
                : "username:" + username
            if let index = identityIndex[identity] {
                if preferContact(user, over: unique[index]) {
                    unique[index] = user
                }
                continue
            }
            identityIndex[identity] = unique.count
            unique.append(user)
        }
        unique.forEach { contactByID[$0.id] = $0 }
        var sorted = unique
        sorted.sort {
            $0.name.localizedCompare($1.name) == .orderedAscending
        }
        if !keyword.isEmpty {
            sorted = sorted.filter {
                $0.name.contains(keyword)
                    || ($0.username ?? "").contains(keyword)
            }
        }

        var order: [String] = []
        var groups: [String: [User]] = [:]
        groups.reserveCapacity(28)
        for user in sorted {
            let key = initial(for: user.name, cache: &initialCache)
            if groups[key] == nil {
                order.append(key)
            }
            groups[key, default: []].append(user)
        }
        order.sort {
            if $0 == "#" { return false }
            if $1 == "#" { return true }
            return $0 < $1
        }
        let sections = order.map {
            ContactSection(letter: $0, users: groups[$0] ?? [])
        }
        return Self(
            sections: sections,
            usersByID: contactByID,
            letters: Set(order),
            isEmpty: sorted.isEmpty
        )
    }

    private static func preferContact(_ candidate: User,
                                      over current: User) -> Bool {
        let left = candidate.createdAt ?? ""
        let right = current.createdAt ?? ""
        if left.isEmpty != right.isEmpty { return !left.isEmpty }
        if left != right { return left < right }
        return candidate.id < current.id
    }

    static func buildVirtualContacts(count: Int) -> Self {
        guard count > 0 else { return Self() }
        let letters = ContactIndexBar.letters
        var sections: [ContactSection] = []
        sections.reserveCapacity(letters.count)
        var lower = 0
        for (index, letter) in letters.enumerated() {
            let remainingSections = letters.count - index
            let upper = lower + (count - lower) / max(1, remainingSections)
            if upper > lower {
                sections.append(
                    ContactSection(
                        letter: letter,
                        users: [],
                        virtualStart: lower,
                        virtualCount: upper - lower
                    )
                )
            }
            lower = upper
        }
        return Self(
            sections: sections,
            usersByID: [:],
            letters: Set(sections.map(\.letter)),
            isEmpty: false
        )
    }

    private static func initial(
        for text: String,
        cache: inout [Character: String]
    ) -> String {
        guard let first = text.first else { return "#" }
        if let hit = cache[first] { return hit }
        let value: String
        if first.isASCII, first.isLetter {
            value = String(first).uppercased()
        } else {
            var latin = String(first).applyingTransform(
                StringTransform.toLatin,
                reverse: false
            ) ?? String(first)
            latin = latin.applyingTransform(
                StringTransform.stripDiacritics,
                reverse: false
            ) ?? latin
            if let letter = latin.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).first, letter.isLetter {
                value = String(letter).uppercased()
            } else {
                value = "#"
            }
        }
        cache[first] = value
        return value
    }
}

private func contactIsHidden(_ user: User) -> Bool {
    let username = (user.username ?? "").lowercased()
    if username == "ai" || username == "housekeeper" { return true }
    let name = user.name
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .lowercased()
    return name == "ai助手" || name == "ai 助手" || name == "小星"
}

private func contactDetailLine(_ label: String, _ value: String) -> String {
    if Lang.isNonChinese {
        return "\(Tr(label)): \(value)"
    }
    return "\(Tr(label))：\(value)"
}

private struct ContactAvatarPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.09),
                       value: configuration.isPressed)
    }
}

private struct ContactSearchPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.primary.opacity(configuration.isPressed ? 0.055 : 0))
                    .allowsHitTesting(false)
            }
            .animation(.easeOut(duration: 0.09), value: configuration.isPressed)
    }
}

struct ContactsView: View {

    @ObservedObject private var lang = LangStore.shared
    @EnvironmentObject var app: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var keyword = ""
    @State private var path = NavigationPath()
    @State private var activeChatRouteID: String?
    @State private var bubble: String?
    @State private var bubbleTask: Task<Void, Never>?
    @State private var activeContactLetter: String?
    @State private var showScan = false
    @State private var showPhoneContacts = false
    @State private var phoneSelectedUser: User?
    @State private var initialLoading = false
    @State private var contactsTopScrolled: CGFloat = 0

    @State private var showSearch = false
    @ObservedObject private var realtime = RealtimeLinkState.shared
    @StateObject private var festival = FestivalCenter.shared

    @State private var starIds: [String] = []
    @State private var directory = ContactDirectorySnapshot()
    @State private var directoryBuildTask: Task<Void, Never>?
    @State private var stressContactController =
        NativeStressContactListController()

    init(initialContacts: [User]) {
        _ = initialContacts
        _initialLoading = State(initialValue: true)
    }

    private var contactsHeaderHeight: CGFloat {
        let preferred = 30 * fontScale * CareMode.scale
        let titleHeight = UIFontMetrics(forTextStyle: .largeTitle)
            .scaledValue(for: preferred)
        return max(L.navH, ceil(titleHeight + 18))
    }
    private var usesDarkContacts: Bool {
        AppCanvas.isDark(appearance: app.appearance, scheme: scheme)
    }
    private var festivalOccasion: FestivalOccasion? {
        festival.current
    }
    private var contactsCanvas: Color {
        if let occasion = festivalOccasion {
            return occasion.theme.canvas(dark: usesDarkContacts)
        }
        return usesDarkContacts ? Color(hex: 0x101012) : C.chatsRowBg
    }
    private var contactsRule: Color {
        if let occasion = festivalOccasion {
            return occasion.theme.conversationDivider(dark: usesDarkContacts)
        }
        return usesDarkContacts ? C.hairline : Color.clear
    }
    private var contactsLabel: Color {
        usesDarkContacts ? C.label : Color(uiColor: .label)
    }
    private var contactsSecondary: Color {
        usesDarkContacts ? C.subLabel : Color(uiColor: .secondaryLabel)
    }
    private var contactsRowFill: Color {
        if let occasion = festivalOccasion {
            return occasion.theme.rowSurface(dark: usesDarkContacts)
        }
        return usesDarkContacts ? Color(hex: 0x101012) : C.chatsRowBg
    }
    private var contactsSearchFill: Color {
        if let occasion = festivalOccasion {
            return occasion.theme.rowSurface(dark: usesDarkContacts)
        }
        return usesDarkContacts ? Color(hex: 0x101012) : Color(hex: 0xEEF0F4)
    }
    private var contactsSearchBorder: Color {
        if let occasion = festivalOccasion {
            return occasion.theme.conversationDivider(dark: usesDarkContacts)
        }
        return usesDarkContacts ? C.hairline.opacity(0.38) : Color.black.opacity(0.055)
    }
    private var contactsBackdrop: some View {
        ZStack {
            contactsCanvas
            if let occasion = festivalOccasion {
                FestivalAtmosphereBackdrop(
                    theme: occasion.theme,
                    mode: .conversation,
                    dark: usesDarkContacts
                )
                .opacity(
                    occasion.kind == .winter
                        ? (usesDarkContacts ? 0.38 : 0.30)
                        : (usesDarkContacts ? 0.66 : 0.76)
                )
            }
        }
    }
    private var contactsAccessibilityScale: CGFloat {
        switch dynamicTypeSize {
        case .accessibility1: return 1.10
        case .accessibility2: return 1.18
        case .accessibility3: return 1.26
        case .accessibility4: return 1.34
        case .accessibility5: return 1.42
        default: return 1
        }
    }
    private var contactAvatarSize: CGFloat {
        44 * min(1.25, contactsAccessibilityScale)
    }
    private var contactRowHeight: CGFloat {
        min(84, max(contactAvatarSize + 20, 64 * contactsAccessibilityScale))
    }
    private var utilityIconSize: CGFloat {
        40 * min(1.18, contactsAccessibilityScale)
    }
    private var utilityRowHeight: CGFloat {
        min(76, max(utilityIconSize + 18, 60 * contactsAccessibilityScale))
    }
    private var sectionHeaderHeight: CGFloat {
        min(36, 27 * contactsAccessibilityScale)
    }
    private var searchHeight: CGFloat {
        min(46, 36 * contactsAccessibilityScale)
    }
    private var starAvatarSize: CGFloat {
        min(56, 44 * contactsAccessibilityScale)
    }
    private func contactsFont(_ size: CGFloat,
                              _ weight: Font.Weight = .regular) -> Font {
        pfStyled(size: size * contactsAccessibilityScale, weight: weight)
    }
    private var contactsAccent: Color { ContactVisual.accent }

private var funcs: [(String, String, Color, String)] {
    [
        (Tr("新的朋友"), I.newFriends, Color(hex: 0x30D158), "newFriends"),
        (Tr("标签"), I.tag, Color(hex: 0x7D7AFF), "tags"),
        (Tr("群聊"), I.groups, Color(hex: 0x32D583), "groups"),
        (Tr("仅聊天的朋友"), I.chatOnly, Color(hex: 0x8E8E93), "chatOnly"),
        (Tr("公众号"), I.service, Color(hex: 0x0A84FF), "officialAccounts")
    ]
}

    private var filteredIsEmpty: Bool {
        directory.isEmpty
    }

    private var starUsers: [User] {
        guard !starIds.isEmpty else { return [] }
        return starIds.compactMap { id in
            directory.usersByID[id]
        }
    }

    private var sections: [ContactSection] {
        directory.sections
    }

    private var stressContactUtilityHeight: CGFloat {
        let utilityRows = CGFloat(ctFuncs.count)
        let utilityDividers = CGFloat(max(0, ctFuncs.count - 1)) * 0.5
        return 6 + searchHeight + 10
            + utilityRows * utilityRowHeight
            + utilityDividers
            + 4 + 8
    }

    private var stressContactDirectory: some View {
        NativeStressContactList(
            sections: sections,
            controller: stressContactController,
            topInset: contactsHeaderHeight,
            bottomInset: L.tabH + L.safeBottom + 12,
            rowHeight: contactRowHeight,
            headerHeight: sectionHeaderHeight,
            utilityHeight: stressContactUtilityHeight,
            onOpen: { user in
                path.append(user)
            },
            utility: {
                AnyView(
                    VStack(spacing: 0) {
                        contactsSearchBar
                            .padding(.leading, max(12, L.safeLeft + 12))
                            .padding(.trailing, max(12, L.safeRight + 12))
                            .padding(.top, 6)
                            .padding(.bottom, 10)
                        funcStrip
                        Color.clear.frame(height: 8)
                    }
                )
            },
            row: { user in
                AnyView(contactRow(user))
            }
        )
        .background(contactsCanvas)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
    }

    private func jumpToContactSection(_ letter: String,
                                     proxy: ScrollViewProxy) {
        guard let targetIndex = sections.firstIndex(where: {
            $0.letter == letter
        }) else { return }

        if ContactStressFixture.isActive {
            stressContactController.scroll(to: targetIndex)
            return
        }

        proxy.scrollTo("letter-\(letter)", anchor: .top)
    }

    private func rebuildDirectory() {
        directoryBuildTask?.cancel()
        if ContactStressFixture.isActive {
            directory = ContactDirectorySnapshot.buildVirtualContacts(
                count: ContactStressFixture.count
            )
            initialLoading = false
            scheduleContactsPrewarm(directory)
            return
        }
        let contacts = app.contacts
        let query = keyword
        directoryBuildTask = Task {
            let snapshot = await Task.detached(priority: .userInitiated) {
                ContactDirectorySnapshot.build(contacts: contacts, keyword: query)
            }.value
            guard !Task.isCancelled else { return }
            directory = snapshot
            initialLoading = false
            scheduleContactsPrewarm(snapshot)
        }
    }

    private func scheduleContactsPrewarm(_ snapshot: ContactDirectorySnapshot) {
        var avatarPaths: [String] = []
        avatarPaths.reserveCapacity(96)
        for section in snapshot.sections {
            for user in section.users {
                let path = user.avatarPath
                if !path.isEmpty {
                    avatarPaths.append(path)
                }
                if avatarPaths.count >= 96 { break }
            }
            if avatarPaths.count >= 96 { break }
        }
        if !avatarPaths.isEmpty {
            ImageStore.shared.prefetchAvatars(avatarPaths)
        }
        guard let scroll = NativeTopScrollRegistry.shared.contacts else {
            return
        }
        let total = snapshot.sections.reduce(0) { $0 + $1.count }
        NativeScrollPrewarmer.schedule(
            scroll,
            fingerprint: "contacts:\(snapshot.sections.count):\(total):\(keyword)"
        )
    }

    private func contactDetailLine(_ label: String, _ value: String) -> String {
        if Lang.isRussian { return "\(Tr(label)): \(value)" }
        if Lang.isEnglish { return "\(Tr(label)): \(value)" }
        if Lang.isJapanese { return "\(Tr(label)): \(value)" }
        return "\(Tr(label))：\(value)"
    }

    private var contactsTopHeader: some View {
        HStack(spacing: 8) {
            Text(C.tabText1)
                .font(systemTextFont(
                    30,
                    .bold,
                    relativeTo: .largeTitle
                ))
                .tracking(-0.34)
                .foregroundStyle(contactsLabel)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            plusButton
        }
        .padding(.leading, max(16, L.safeLeft + 16))
        .padding(.trailing, max(16, L.safeRight + 16))
        .frame(height: contactsHeaderHeight)
    }

    private var plusButton: some View {
        NativeNavMenuButton(
            title: Tr("添加"),
            symbol: "plus",
            tint: .white,
            items: [
                NativeNavMenuAction(
                    id: "new-group",
                    title: Tr("发起群聊"),
                    symbol: "person.2.fill"
                ) {
                    path.append("newGroup")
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
                    id: "phone-contacts",
                    title: Tr("手机联系人"),
                    symbol: "person.text.rectangle"
                ) {
                    showPhoneContacts = true
                },
                NativeNavMenuAction(
                    id: "scan",
                    title: Tr("扫一扫"),
                    symbol: "qrcode.viewfinder"
                ) {
                    showScan = true
                }
            ],
            showsGlassBackground: true,
            pressHighlight: .white,
            glassTint: UIColor.dyn(0x0052D9, 0x0A62E8)
        )
        .frame(width: 44, height: 44)
        .zIndex(20)
    }

    var body: some View {
        GeometryReader { viewport in
            NavigationStack(path: $path) {
                ZStack(alignment: .top) {

                VStack(spacing: 0) {

                    contactsTopHeader

                    .background {
                        ZStack {
                            NativeTopGlassMask(
                                active: contactsTopScrolled > 0,
                                base: contactsCanvas,
                                messagesStyle: true,
                                baseFrosted: true,
                                matchesBaseSurface: !usesDarkContacts,
                                materialStrength: Double(
                                    contactsTopScrolled
                                ),
                                washStrength: Double(
                                    contactsTopScrolled
                                )
                            )
                            .animation(
                                reduceMotion
                                    ? nil
                                    : .easeOut(duration: 0.10),
                                value: contactsTopScrolled
                            )
                            if #available(iOS 26.0, *) {
                                NativeScrollEdgeElementBridge(
                                    scrollView: { NativeTopScrollRegistry.shared.contacts }
                                )
                                .saturation(0.30)
                                .brightness(-0.16)
                                .opacity(0.08)
                                .blendMode(.multiply)
                                .allowsHitTesting(false)
                            }
                        }
                        .ignoresSafeArea(edges: .top)
                    }

                }
                .zIndex(1)

                ScrollViewReader { proxy in
                    ZStack(alignment: .trailing) {
                        if ContactStressFixture.isActive {
                            stressContactDirectory
                        } else {
                            ScrollView {

                            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                                Color.clear
                                    .frame(height: contactsHeaderHeight)

                                contactsSearchBar
                                    .padding(.leading, max(12, L.safeLeft + 12))
                                    .padding(.trailing, max(12, L.safeRight + 12))
                                    .padding(.top, 6)
                                    .padding(.bottom, 10)

                                if keyword.isEmpty {

                                    funcStrip
                                    Color.clear.frame(height: 8)
                                }

                                if keyword.isEmpty, !starUsers.isEmpty {
                                    starStrip
                                    Color.clear.frame(height: 8)
                                }

                                ForEach(sections) { section in
                                    Section {
                                      ForEach(0..<section.count, id: \.self) { i in
                                        if let user = section.user(at: i) {
                                        VStack(spacing: 0) {
                                            NavigationLink(value: user) {
                                                contactRow(user)
                                            }
                                            .buttonStyle(MenuPressStyle())
                                        }
                                        .id(user.id)
                                        }
                                      }
                                    } header: {

                                        HStack(spacing: 0) {
                                            Text(section.letter)
                                                 .font(contactsFont(13, .semibold))
                                                 .tracking(0.35)
                                                 .foregroundStyle(
                                                    activeContactLetter == section.letter
                                                        ? Color.white
                                                        : contactsSecondary
                                                 )
                                                 .padding(.horizontal, 10)
                                                 .frame(height: 24)
                                                 .background {
                                                     if activeContactLetter == section.letter {
                                                         Capsule(style: .continuous)
                                                             .fill(ContactVisual.indexFill)
                                                             .overlay {
                                                                 Capsule(style: .continuous)
                                                                     .strokeBorder(
                                                                         Color.white.opacity(0.28),
                                                                         lineWidth: 0.6
                                                                     )
                                                             }
                                                     }
                                                 }
                                                 .accessibilityAddTraits(.isHeader)
                                            Spacer(minLength: 0)
                                        }
                                        .padding(.leading, max(16, L.safeLeft + 16))
                                        .padding(.trailing, L.safeRight)
                                        .frame(height: sectionHeaderHeight)
                                        .background(contactsCanvas)
                                        .id("letter-\(section.letter)")
                                    }
                                }

                                if initialLoading && keyword.isEmpty {
                                    PrefetchWaitingIndicator(
                                        waiting: true,
                                        label: Tr("正在加载联系人…")
                                    )
                                    .frame(height: 56)
                                } else if filteredIsEmpty {
                                    VStack(spacing: 5) {
                                        Text(keyword.isEmpty
                                             ? Tr("还没有联系人")
                                             : Tr("未找到相关联系人"))
                                            .font(pf(15))
                                            .foregroundColor(contactsLabel)
                                        Text(keyword.isEmpty
                                             ? Tr("点右上角 ＋ 添加联系人")
                                             : Tr("换个关键词试试"))
                                            .font(pf(12.5))
                                            .foregroundColor(contactsSecondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.top, 44)
                                }

                                Color.clear
                                    .frame(height: L.tabH + L.safeBottom + 12)
                            }
                            }
                            .background(contactsBackdrop)
                            .background {
                                NativeTopScrollObserver(
                                    onChange: { y in
                                        let raw = min(
                                            1,
                                            max(0, (y - 2) / 44)
                                        )
                                        let next = (
                                            raw * 24
                                        ).rounded() / 24
                                        if contactsTopScrolled != next {
                                            contactsTopScrolled = next
                                        }
                                    },
                                    onScrollViewReady: { scroll in
                                        NativeTopScrollRegistry.shared.contacts = scroll
                                    }
                                )
                            }
                            .refreshable { await app.loadContacts() }
                            .frame(
                                maxWidth: .infinity,
                                maxHeight: .infinity,
                                alignment: .topLeading
                            )
                        }

                        if keyword.isEmpty && !sections.isEmpty {
                            ContactIndexBar(
                                available: directory.letters,
                                onPick: { L in
                                    jumpToContactSection(L, proxy: proxy)
                                    if !ContactStressFixture.isActive {
                                        showBubble(L)
                                    }
                                },
                                 onSearch: {
                                     showSearch = true
                                 },
                                 onHighlight: { letter in
                                     guard !ContactStressFixture.isActive else {
                                         return
                                     }
                                     activeContactLetter = letter
                                 },
                                 showsSearch: false,
                                 onStar: starUsers.isEmpty ? nil : {
                                     activeContactLetter = nil
                                     proxy.scrollTo(
                                         "contacts-star",
                                         anchor: .top
                                     )
                                     if !ContactStressFixture.isActive {
                                         showBubble("★")
                                     }
                                 }
                             )
                            .padding(.trailing, L.safeRight)
                            .frame(maxHeight: .infinity, alignment: .center)
                        }

                        if let b = bubble {
                            LetterBubble(
                                letter: b,
                                detail: contactIndexPreviewDetail(for: b)
                            )
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                                .offset(y: -56)
                                }
                            }
                        }
                }
                .frame(
                    width: viewport.size.width,
                    height: viewport.size.height,
                    alignment: .topLeading
                )
                .background(contactsBackdrop.ignoresSafeArea())
                .overlay {
                    if festivalOccasion?.kind == .winter {
                        VStack(spacing: 0) {
                            Color.clear.frame(
                                height: L.safeTop
                                    + contactsHeaderHeight
                            )
                            FestivalSnowOverlay(
                                dark: usesDarkContacts,
                                count: 14
                            )
                        }
                    }
                }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: User.self) { user in
                    ContactCardView(user: user,
                                    onOpenChat: { chat in
                                        pushChatRoute(chat)
                                    },
                                    onOpenMoments: { id in path.append("moments:" + id) })
                }
                .navigationDestination(for: Chat.self) { chat in
                    DeferredChatView(chat: chat) {
                        popChatRoute(chat.id)
                    }
                }
                .navigationDestination(for: String.self) { key in
                    if key.hasPrefix("moments:") {
                        let uid = String(key.dropFirst(8))
                        MomentsView(target: app.contacts.first { $0.id == uid })
                    } else if key == "newFriends" {
                        NewFriendsView()
                    } else if key == "addFriend" {
                        AddFriendView()
                    } else if key == "newGroup" {
                        GroupCreateView { chat in
                            Task { @MainActor in
                                await Task.yield()
                                pushChatRoute(chat)
                            }
                        }
                    } else if key == "faceGroup" {
                        FaceGroupView { chat in
                            Task { @MainActor in
                                await Task.yield()
                                pushChatRoute(chat)
                            }
                        }
                    } else if key == "myQR" {
                        MyQRView()
                    } else if key == "groupList" {
                        GroupListView(onOpenChat: { chat in
                            pushChatRoute(chat)
                        })
                    } else if key == "chatOnly" {
                        ChatOnlyFriendsView { chat in
                            pushChatRoute(chat)
                        }
                        .environmentObject(app)
                    } else if key == "starTags" {
                        StarOrbitTagsView()
                            .environmentObject(app)
                    } else if key == "officialAccounts" {
                        OfficialAccountsView()
                    } else {
                        ComingSoonView(title: key)
                    }
                }
            }
            .frame(
                width: viewport.size.width,
                height: viewport.size.height,
                alignment: .topLeading
            )
        }
        .environment(
            \.colorScheme,
            usesDarkContacts ? .dark : scheme
        )

        .fullScreenCover(isPresented: $showScan) {
            ScannerView { text in handleScanned(text, app: app) }
        }
        .sheet(isPresented: $showPhoneContacts, onDismiss: {
            guard let user = phoneSelectedUser else { return }
            phoneSelectedUser = nil
            path.append(user)
        }) {
            PhoneContactsView { user in
                phoneSelectedUser = user
            }
            .environmentObject(app)
        }

        .fullScreenCover(isPresented: $showSearch) {
            SearchPage(onOpenChat: { c in pushChatRoute(c) },
                       onOpenUser: { u in path.append(u) },
                       contactsOnly: true)
                .environmentObject(app)
        }
        .task {
            rebuildDirectory()
            initialLoading = true
            await app.loadContacts()
            rebuildDirectory()

            if let ids = try? await API.shared.starredFriends() { starIds = ids }

            while !Task.isCancelled {
                let pollSeconds: UInt64 = realtime.connected ? 60 : 5
                try? await Task.sleep(nanoseconds: pollSeconds * 1_000_000_000)
                if Task.isCancelled { break }
                await app.loadContacts()
            }
        }
        .onChange(of: path.count) { count in
            if count == 0 { activeChatRouteID = nil }
        }
        .onChange(of: app.contacts) { _ in
            rebuildDirectory()
        }
        .onChange(of: keyword) { _ in
            rebuildDirectory()
        }
        .onDisappear {
            directoryBuildTask?.cancel()
        }

        .onReceive(Realtime.shared.$event) { ev in
            guard ev.tick > 0 else { return }
            if ev.type == "friend" || ev.type == "presence" || ev.type == "profile" || ev.user != nil {
                Task { await app.loadContacts() }
            }
        }
    }

    private func showBubble(_ letter: String) {
        bubble = letter
        bubbleTask?.cancel()
        bubbleTask = Task {
            try? await Task.sleep(nanoseconds: 700_000_000)
            if !Task.isCancelled { bubble = nil }
        }
    }

    private func contactIndexPreviewDetail(for letter: String) -> String {
        if letter == "★" {
            switch Lang.code {
            case "en": return "Starred"
            case "ru": return "Избранные"
            case "ja": return "お気に入り"
            default: return "星标朋友"
            }
        }
        guard let section = sections.first(where: {
            $0.letter == letter
        }) else { return "" }
        switch Lang.code {
        case "en": return "\(section.count) contacts"
        case "ru": return "\(section.count) чел."
        case "ja": return "\(section.count) 人"
        default: return "\(section.count) 位"
        }
    }

    private var contactsSearchBar: some View {
        Button {
            showSearch = true
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(Color(uiColor: .systemGray))
                Text(Tr("搜索联系人"))
                    .font(contactsFont(15))
                    .foregroundColor(contactsSecondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: searchHeight)
            .background {
                Capsule(style: .continuous)
                    .fill(contactsSearchFill)
                    .overlay {
                        Capsule(style: .continuous)
                            .stroke(contactsSearchBorder, lineWidth: 0.5)
                    }
            }
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(ContactSearchPressStyle())
        .accessibilityLabel(Tr("搜索联系人"))
    }

    private var funcStrip: some View {
        VStack(spacing: 0) {
            ForEach(Array(ctFuncs.enumerated()), id: \.offset) { index, item in
                entryRow(item)
                if index < ctFuncs.count - 1 {
                    Rectangle()
                        .fill(contactsRule)
                        .frame(height: 0.5)
                        .padding(.leading, L.safeLeft + 69)
                }
            }
        }
        .background(contactsRowFill)
        .padding(.bottom, 4)
    }

    private func entryRow(_ item: (String, String, Color, String)) -> some View {
        return Button {
            openFunc(item.3)
        } label: {
            HStack(spacing: 13) {
                nativeQuickIcon(item, size: utilityIconSize)

                Text(item.0)
                    .font(contactsFont(16.5))
                    .foregroundColor(contactsLabel)

                Spacer(minLength: 8)

                if item.3 == "newFriends" && app.showDot("newFriends", auto: app.friendRequests > 0) {
                    Text(UnreadBadgeText.value(app.friendRequests))
                        .font(pf(11.5, .semibold))
                        .foregroundColor(.white)
                        .monospacedDigit()
                        .padding(.horizontal, app.friendRequests > 9 ? 5.5 : 0)
                        .frame(
                            minWidth: ChatBadgeMetrics.minSide,
                            minHeight: ChatBadgeMetrics.minSide
                        )
                        .background(Capsule().fill(ChatNotificationVisual.color))
                }
            }
            .padding(.leading, max(16, L.safeLeft + 16))
            .padding(.trailing, max(18, L.safeRight + 18))
            .frame(height: utilityRowHeight)
            .background(Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
    }

    private var ctFuncs: [(String, String, Color, String)] {
        let want = ["newFriends", "tags", "groups", "chatOnly", "officialAccounts"]
        var out: [(String, String, Color, String)] = []
        for k in want {
            if let f = funcs.first(where: { $0.3 == k }) { out.append(f) }
        }
        return out
    }

    private var starStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(Tr("星标朋友"))
                .font(contactsFont(13, .semibold))
                .tracking(0.28)
                .foregroundStyle(contactsSecondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 15) {
                    ForEach(starUsers) { u in
                        NavigationLink(value: u) {
                            VStack(spacing: 7) {
                                Avatar(path: u.avatarPath, size: starAvatarSize,
                                       radius: starAvatarSize / 2, circle: true,
                                       fallbackName: u.name,
                                       level: 0)
                                    .overlay(alignment: .bottomTrailing) {
                                        Image(systemName: "star.fill")
                                            .font(.system(size: 7.5))
                                            .foregroundStyle(.white)
                                            .frame(width: 17, height: 17)
                                            .background(Circle().fill(ContactVisual.star))
                                            .overlay(Circle().stroke(OrbitTheme.raised, lineWidth: 1.4))
                                            .offset(x: 3, y: 3)
                                    }
                                Text(u.name)
                                    .font(contactsFont(12))
                                    .foregroundColor(contactsSecondary)
                                    .lineLimit(1)
                                    .frame(width: max(58, starAvatarSize * 1.32))
                            }
                        }
                        .buttonStyle(ContactAvatarPressStyle())
                    }
                }
                .padding(.vertical, 1)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(contactsRowFill)
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(contactsRule.opacity(0.55), lineWidth: 0.5)
                }
        }
        .padding(.leading, max(12, L.safeLeft + 12))
        .padding(.trailing, max(12, L.safeRight + 12))
        .padding(.bottom, 8)
        .id("contacts-star")
    }

    private func funcCell(_ item: (String, String, Color, String)) -> some View {
        Button {
            openFunc(item.3)
        } label: {
            VStack(spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    funcIcon(item, size: 45)

                    if item.3 == "newFriends" && app.showDot("newFriends", auto: app.friendRequests > 0) {
                        Text(UnreadBadgeText.value(app.friendRequests))
                            .font(pf(10.5, .semibold))
                            .foregroundColor(.white)
                            .monospacedDigit()
                            .padding(.horizontal, app.friendRequests > 9 ? 4 : 0)
                            .frame(minWidth: 18, minHeight: 18)
                            .background(Capsule().fill(ChatNotificationVisual.color))
                            .offset(x: 6, y: -5)
                    }
                }
                Text(item.0)
                    .font(pfStyled(size: 12, weight: .regular))
                    .foregroundColor(contactsLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
    }

    private func openFunc(_ key: String) {
        switch key {
        case "newFriends": path.append("newFriends")
        case "groups": path.append("groupList")
        case "chatOnly": path.append("chatOnly")
        case "tags": path.append("starTags")
        case "officialAccounts": path.append("officialAccounts")
        case "service": path.append("officialAccounts")
        case "work": app.show(Tr("企业联系人：还没绑定企业"))
        default: app.show(Tr("我的企业：还没创建企业"))
        }
    }

    private func pushChatRoute(_ chat: Chat) {
        guard activeChatRouteID != chat.id else { return }
        app.prepareChatForImmediatePresentation(chat)
        activeChatRouteID = chat.id
        var singleChatRoute = NavigationPath()
        singleChatRoute.append(chat)
        path = singleChatRoute
    }

    private func popChatRoute(_ id: String) {
        guard activeChatRouteID == id else { return }
        activeChatRouteID = nil
        if !path.isEmpty { path.removeLast() }
    }

    private func funcRow(_ item: (String, String, Color, String)) -> some View {
        Button {
            switch item.3 {
            case "newFriends": path.append("newFriends")
            case "groups": path.append("groupList")
            case "chatOnly": path.append("chatOnly")
            case "tags": path.append("starTags")

            case "officialAccounts": path.append("officialAccounts")
            case "service": path.append("officialAccounts")
            case "work": app.show(Tr("企业联系人：还没绑定企业"))
            default: app.show(Tr("我的企业：还没创建企业"))
            }
        } label: {
            HStack(spacing: L.ctGap) {
                funcIcon(item, size: L.ctIcon)
                Text(item.0)
                    .font(pf(L.ctNameSize))
                    .foregroundColor(contactsLabel)
                Spacer(minLength: 0)

                if item.3 == "newFriends" && app.showDot("newFriends", auto: app.friendRequests > 0) {
                    Text(UnreadBadgeText.value(app.friendRequests))
                        .font(pf(11.5, .semibold))
                        .foregroundColor(.white)
                        .monospacedDigit()
                        .padding(.horizontal, app.friendRequests > 9 ? 5.5 : 0)
                        .frame(
                            minWidth: ChatBadgeMetrics.minSide,
                            minHeight: ChatBadgeMetrics.minSide
                        )
                        .background(Capsule().fill(ChatNotificationVisual.color))
                        .padding(.trailing, 16)
                }
            }
            .padding(.leading, L.ctPadL)
            .frame(height: L.ctRowH)
            .background(contactsRowFill)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
    }

    @ViewBuilder
    private func funcIcon(_ item: (String, String, Color, String), size: CGFloat) -> some View {
        if ["newFriends", "groups", "tags", "chatOnly", "officialAccounts"].contains(item.3) {
            nativeQuickIcon(item, size: size)
        } else if let custom = IconOverrides.custom("quick." + item.3) {
            FlexIcon(custom: custom, size: size, color: .white,
                     symbol: RowIcon.sf(action: item.3, label: item.0))
        } else if let kind = StarOrbitContactKind(rawValue: item.3) {
            StarOrbitContactIcon(kind: kind, size: size)
        } else {
            FuncIcon(markup: item.1, bg: item.2, size: size,
                     iconSize: size * 0.44)
        }
    }

    private func nativeQuickIcon(_ item: (String, String, Color, String),
                                 size: CGFloat) -> some View {
        let symbol: String
        let fill: Color
        switch item.3 {
        case "newFriends":
            symbol = "person.badge.plus"
            fill = Color(hex: 0x30D158)
        case "tags":
            symbol = "tag"
            fill = Color(hex: 0x7D7AFF)
        case "groups":
            symbol = "person.3"
            fill = Color(hex: 0x32D583)
        case "chatOnly":
            symbol = "bubble.left.and.bubble.right"
            fill = Color(hex: 0x8E8E93)
        default:
            symbol = "megaphone"
            fill = Color(hex: 0x0A84FF)
        }
        let radius = size * 0.24
        return ZStack {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(
                        cornerRadius: radius,
                        style: .continuous
                    )
                ),
                interactive: true,
                showsEdge: true,
                tint: fill,
                veilStrength: 0.18
            )

            Image(systemName: symbol)
                .font(.system(size: size * 0.46, weight: .semibold))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(.white.opacity(0.98))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func contactRow(_ user: User) -> some View {
        HStack(spacing: 12) {
            contactAvatar(user)
            VStack(alignment: .leading, spacing: 2) {
                Text(user.name)
                    .nicknameStyle(.contact)
                    .foregroundStyle(contactsLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.94)
                    .layoutPriority(1)
            }

            Spacer(minLength: 0)
            if starIds.contains(user.id) {
                Image(systemName: "star.fill")
                    .font(.system(size: 10))
                    .foregroundColor(ContactVisual.star)
                    .frame(width: 14, height: 14)
            }
        }
        .padding(.leading, max(16, L.safeLeft + 16))
        .padding(.trailing, max(28, L.safeRight + 28))
        .frame(height: contactRowHeight)
        .background(contactsRowFill)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(contactsRule)
                .frame(height: 0.5)
                .padding(.leading, L.safeLeft + 68)
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func contactAvatar(_ user: User) -> some View {
        let path = user.avatarPath.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        Avatar(
            path: path,
            size: contactAvatarSize,
            radius: contactAvatarSize / 2,
            circle: true,
            fallbackName: user.name,
            level: 0
        )
    }

}

struct ContactCardView: View {
    let user: User
    var onOpenChat: (Chat) -> Void
    var onOpenMoments: (String) -> Void

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var full: User?
    @State private var thumbs: [String] = []
    @State private var hasMoments = false
    @State private var busy = false
    @State private var showMore = false
    @State private var showInfo = false
    @State private var showPhone = false
    @State private var showApply = false

    @State private var meta: API.FriendMeta?
    @State private var showRemark = false
    @State private var showPerm = false
    @State private var confirmBlock = false
    @State private var confirmUnblock = false
    @State private var confirmRemove = false

    @State private var showStatus = false

    @State private var aiCall: Chat?

    @State private var showBigAvatar = false

    @State private var showShare = false

    @State private var cardIn = false

    @State private var relationOverride: String?

    @State private var returnArmed = false

    private var avatarPath: String { u.avatarPath }

    private var u: User { full ?? user }

    private var statusAlive: Bool {
        !((u.moodIcon ?? "").isEmpty && (u.moodText ?? "").isEmpty)
    }

    private var displayName: String {
        if let r = meta?.remark, !r.trimmingCharacters(in: .whitespaces).isEmpty { return r }
        if let r = u.remark, !r.trimmingCharacters(in: .whitespaces).isEmpty { return r }
        if let r = app.contact(for: u.id)?.remark, !r.trimmingCharacters(in: .whitespaces).isEmpty {
            return r
        }
        return u.name
    }
    private var phone: String { (u.phone ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
    private var realNicknameText: String {
        if let name = u.realNickname?.trimmingCharacters(in: .whitespacesAndNewlines),
           !name.isEmpty { return name }
        if let name = app.contact(for: u.id)?.realNickname?
            .trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty { return name }
        return u.name
    }
    private var isBot: Bool { u.bot == true }
    private var isBlocked: Bool {
        app.isFriendBlocked(u.id)
    }
    private var networkProvinceText: String {
        let v = (u.ipProvince ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return v.isEmpty ? Tr("未知") : v
    }
    private var deviceModelText: String {
        let v = (u.deviceModel ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return v.isEmpty ? Tr("未知") : v
    }

    private var isEyesBot: Bool { (u.username ?? "").lowercased() == "housekeeper" }
    private var relation: String {
        if let r = relationOverride, !r.isEmpty { return r }
        if let r = u.relation, !r.isEmpty { return r }
        return u.id == app.me?.id ? "self" : "none"
    }

    private var relationLabel: String {
        switch relation {
        case "friend": return Tr("朋友")
        case "self": return Tr("我")
        case "incoming": return Tr("待验证")
        case "requested": return Tr("等待验证")
        default: return Tr("非好友")
        }
    }

    private var sheetBg: Color { C.cardBg }
    private var scrollBg: Color { C.pageBg }
    private var ink: Color { C.label }
    private var gray: Color { C.subLabel }
    private var link: Color { scheme == .dark ? Color(hex: 0x7D90B8) : Color(hex: 0x576B95) }
    private var lineColor: Color { C.hairline }

    var body: some View {
        ZStack {
            wechatCard

            if showMore { morePanel.transition(.opacity) }
        }
        .systemAnimation(.easeOut(duration: 0.18), value: showMore)
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismissContactCard() }
        .hidesTabBar()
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
                        toggleBlock()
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
                        toggleBlock()
                    },
                    onCancel: { confirmUnblock = false }
                )
            }
        }
        .overlay {
            if confirmRemove {
                PanelConfirmDialog(
                    title: Tr("删除好友？"),
                    okText: Tr("删除好友"),
                    danger: true,
                    message: Tr("删除后将解除好友关系并移除本机会话，之后需要重新添加。"),
                    symbol: "person.badge.minus",
                    onOk: {
                        confirmRemove = false
                        removeFriend()
                    },
                    onCancel: { confirmRemove = false }
                )
            }
        }
        .navigationDestination(isPresented: $showRemark) {
            FriendRemarkSheet(user: u, meta: meta) { await load() }
                .environmentObject(app)
        }
        .navigationDestination(isPresented: $showPerm) {
            FriendPermSheet(user: u, meta: meta) { await load() }
                .environmentObject(app)
        }

        .navigationDestination(isPresented: $showStatus) {
            FriendStatusView(user: u)
                .environmentObject(app)
        }

        .fullScreenCover(isPresented: $showBigAvatar) {
            PhotoPager(paths: [avatarPath], startIndex: 0) { showBigAvatar = false }
        }
        .confirmationDialog("", isPresented: $showInfo, titleVisibility: .hidden) {
            if isBot {
                Button(contactDetailLine("昵称", realNicknameText)) { }
                Button(contactDetailLine("账号", u.username ?? "—")) { }
                if let b = u.bio, !b.isEmpty {
                    Button(contactDetailLine("简介", b)) { }
                }
            } else {
                Button(contactDetailLine("昵称", realNicknameText)) { }
                Button(contactDetailLine("账号", u.username ?? "—")) { }
                if let r = meta?.remark ?? u.remark, !r.trimmingCharacters(in: .whitespaces).isEmpty {
                    Button(contactDetailLine("备注", r)) { }
                }

                if let b = u.bio, !b.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button(contactDetailLine("个性签名", b)) { }
                }
                Button(contactDetailLine("地区",
                                         (u.region?.isEmpty == false) ? u.region! : Tr("未知"))) { }
                Button(contactDetailLine("网络属地", networkProvinceText)) { }
                Button(contactDetailLine("手机型号", deviceModelText)) { }
            }
            Button(Tr("取消"), role: .cancel) { }
        }
        .confirmationDialog("", isPresented: $showPhone, titleVisibility: .hidden) {
            Button(contactDetailLine("拨打", phone)) { dial() }
            Button(Tr("取消"), role: .cancel) { }
        }
        .task { await load() }
        .onAppear {
            seedMomentPreview()
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 350_000_000)
                guard !Task.isCancelled else { return }
                returnArmed = true
            }
        }
        .fullScreenCover(item: $aiCall) { c in
            AICallView(chat: c).environmentObject(app)
        }

        .navigationDestination(isPresented: $showApply) {
            FriendApplySheet(user: u) {
                Task {
                    await app.loadContacts()
                    await load()
                }
            }
            .environmentObject(app)
        }

        .sheet(isPresented: $showShare) {
            CardShareView(user: u) {
                Task { await app.loadChats() }
            }
            .environmentObject(app)
        }
    }

    private var wechatCard: some View {
        ContactCardWechat(userId: u.id,
                          name: displayName,
                          wxId: (u.username?.isEmpty == false) ? u.username! : "—",
                          bio: (u.bio?.isEmpty == false)
                            ? (u.bio ?? "")
                            : (u.moodText ?? ""),
                          initialLikedByMe: (u.moodLikes ?? []).contains(
                            app.me?.id ?? ""
                          ),
                          initialProfileLikeCount: u.moodLikeCount
                            ?? (u.moodLikes ?? []).count,
                          region: regionText,
                          avatarPath: avatarPath,
                          isEyes: isEyesBot,
                          remarkLine: tagText,
                          permLine: permText,
                          moreLine: moreText,
                          momentsHint: momentsHint,
                          thumbs: thumbs,
                          isBot: isBot,
                          relation: relation,
                          networkProvince: networkProvinceText,
                          deviceModel: deviceModelText,
                          onClose: { dismissContactCard() },
                          onAvatar: { if !avatarPath.isEmpty { showBigAvatar = true } },
                          onMessage: { openChat() },
                          onVoice: { startCall(video: false) },
                          onVideo: { startCall(video: true) },
                          onAICall: { startAICall() },
                          onMoments: { onOpenMoments(u.id) },
                          onRemark: { showRemark = true },
                          onPerm: { showPerm = true },
                          onMore: { showInfo = true },
                          onMenu: {
                              CrashCatcher.markStep("三点", "联系人三点点击 \(u.id)")
                              showMore = true
                          },
                          onApply: { showApply = true },
                          onAgree: { run(CardAct(title: Tr("通过朋友验证"), key: "agree")) })
    }

    private var regionText: String {
        (u.region?.isEmpty == false) ? u.region! : Tr("未知")
    }

    private func dismissContactCard() {
        guard returnArmed else { return }
        dismiss()
    }

    private var momentsHint: String {
        if !thumbs.isEmpty { return "" }
        switch u.momentsRange ?? "all" {
        case "3d": return "朋友仅展示最近三天的朋友圈"
        case "6m": return "朋友仅展示最近半年的朋友圈"
        default:   return ""
        }
    }

    private func startCall(video: Bool) {
        if CallCenter.shared.phase != .idle {
            app.show(Tr("正在通话中"))
            return
        }
        CallCenter.shared.start(peerId: u.id,
                                name: u.nickname ?? u.username ?? "对方",
                                avatar: u.avatar ?? "",
                                video: video)
    }

    private var cardBody: some View {
        ZStack {
            VStack(spacing: 0) {
                nav
                ScrollView {
                    VStack(spacing: 12) {
                        hero
                        infoCard
                        if hasMoments { momentsCard }
                        acts
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 10)
                    .padding(.bottom, 24)

                    .opacity(cardIn ? 1 : 0)
                    .offset(y: cardIn ? 0 : 8)
                }
                .background(scrollBg)
            }
            .background(sheetBg.ignoresSafeArea())
        }
        .onAppear { withSystemAnimation(.easeOut(duration: 0.30)) { cardIn = true } }
    }

    private var morePanel: some View {
        let preferredHeight: CGFloat = isBot ? 390 : 690
        let sheetHeight = min(
            preferredHeight,
            max(
                360,
                L.height - max(84, L.safeTop + 24) - L.safeBottom
            )
        )
        return ZStack(alignment: .bottom) {
            Color.black.opacity(0.42)
                .ignoresSafeArea()
                .onTapGesture { showMore = false }
                .transition(.opacity)

            VStack(spacing: 0) {
                Capsule()
                    .fill(C.subLabel.opacity(0.24))
                    .frame(width: 38, height: 5)
                    .padding(.top, 8)

                HStack(spacing: 12) {
                    Avatar(
                        path: avatarPath,
                        size: 52,
                        radius: 26,
                        circle: true,
                        fallbackName: displayName
                    )
                    .messageContactPortraitFrame(52)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(displayName)
                            .font(systemTextFont(
                                17.5,
                                .semibold,
                                relativeTo: .headline
                            ))
                            .foregroundStyle(C.label)
                            .lineLimit(1)

                        Text(relationLabel)
                            .font(systemTextFont(
                                12.5,
                                .medium,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(C.subLabel)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    Button {
                        showMore = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(C.subLabel)
                            .frame(width: 34, height: 34)
                            .background(
                                Circle().fill(C.fieldBg)
                            )
                            .overlay {
                                Circle().stroke(
                                    C.hairline.opacity(0.72),
                                    lineWidth: 0.6
                                )
                            }
                    }
                    .buttonStyle(XDesignPressStyle(scale: 0.90))
                    .accessibilityLabel(Tr("取消"))
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 14)

                Rectangle()
                    .fill(C.hairline.opacity(0.72))
                    .frame(height: 0.5)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        if isBot {
                            contactMoreSection(Tr("联系")) {
                                contactMoreRow(
                                    symbol: "message.fill",
                                    tint: Color(uiColor: .systemBlue),
                                    title: Tr("发消息")
                                ) {
                                    closeMore { openChat() }
                                }
                                contactMoreDivider
                                contactMoreRow(
                                    symbol: "phone.fill",
                                    tint: Color(uiColor: .systemGreen),
                                    title: Tr("语音通话")
                                ) {
                                    closeMore { startAICall() }
                                }
                            }
                        } else {
                            contactMoreSection(Tr("联系")) {
                                contactMoreRow(
                                    symbol: "tag.fill",
                                    tint: Color(uiColor: .systemGreen),
                                    title: Tr("设置备注和标签")
                                ) {
                                    closeMore { showRemark = true }
                                }
                                contactMoreDivider
                                contactMoreRow(
                                    symbol: "square.and.arrow.up",
                                    tint: Color(uiColor: .systemBlue),
                                    title: Tr("推荐给朋友")
                                ) {
                                    closeMore { showShare = true }
                                }
                                contactMoreDivider
                                contactMoreRow(
                                    symbol: "lock.shield.fill",
                                    tint: Color(uiColor: .systemIndigo),
                                    title: Tr("朋友权限")
                                ) {
                                    closeMore { showPerm = true }
                                }
                            }

                            contactMoreSection(Tr("朋友设置")) {
                                contactMoreRow(
                                    symbol: meta?.star == true
                                        ? "star.slash.fill"
                                        : "star.fill",
                                    tint: Color(hex: 0xF5A623),
                                    title: meta?.star == true
                                        ? Tr("取消星标朋友")
                                        : Tr("设为星标朋友")
                                ) {
                                    closeMore { toggleStar() }
                                }
                            }

                            contactMoreSection(Tr("安全与支持")) {
                                contactMoreRow(
                                    symbol: "exclamationmark.bubble.fill",
                                    tint: Color(uiColor: .systemGray),
                                    title: Tr("投诉")
                                ) {
                                    closeMore {
                                        app.show(Tr("已收到你的投诉，我们会尽快处理"))
                                    }
                                }
                                contactMoreDivider
                                if isBlocked {
                                    contactMoreRow(
                                        symbol: "hand.raised.slash.fill",
                                        tint: Color(uiColor: .systemBlue),
                                        title: Tr("移出黑名单"),
                                        subtitle: Tr("恢复接收消息和查看朋友圈")
                                    ) {
                                        closeMore { confirmUnblock = true }
                                    }
                                } else {
                                    contactMoreRow(
                                        symbol: "hand.raised.fill",
                                        tint: Color(uiColor: .systemGray),
                                        title: Tr("加入黑名单"),
                                        subtitle: Tr("阻止对方发消息并隐藏你的朋友圈")
                                    ) {
                                        closeMore { confirmBlock = true }
                                    }
                                }
                            }

                            contactMoreSection(Tr("危险操作")) {
                                contactMoreRow(
                                    symbol: "person.badge.minus",
                                    tint: contactMoreDangerInk,
                                    title: Tr("删除好友"),
                                    subtitle: Tr("解除好友关系并从通讯录移除"),
                                    destructive: true
                                ) {
                                    closeMore { confirmRemove = true }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 16)
                }

                Rectangle()
                    .fill(C.hairline.opacity(0.72))
                    .frame(height: 0.5)

                Button {
                    showMore = false
                } label: {
                    Text(Tr("取消"))
                        .font(systemTextFont(
                            16,
                            .semibold,
                            relativeTo: .body
                        ))
                        .foregroundStyle(C.label)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            RoundedRectangle(
                                cornerRadius: 16,
                                style: .continuous
                            )
                            .fill(C.cardBg)
                        )
                        .overlay {
                            RoundedRectangle(
                                cornerRadius: 16,
                                style: .continuous
                            )
                            .stroke(C.hairline.opacity(0.76), lineWidth: 0.6)
                        }
                }
                .buttonStyle(XDesignPressStyle(scale: 0.985))
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 12)
            }
            .frame(height: sheetHeight)
            .background {
                ZStack {
                    C.pageBg
                    NativeUltraThinFrostedSurface(
                        shape: AnyShape(Rectangle()),
                        showsEdge: false
                    )
                    .opacity(0.16)
                }
            }
            .clipShape(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(
                        Color.primary.opacity(scheme == .dark ? 0.12 : 0.06),
                        lineWidth: 0.7
                    )
            }
            .shadow(
                color: Color.black.opacity(scheme == .dark ? 0.42 : 0.22),
                radius: 30,
                y: -4
            )
            .padding(.horizontal, 10)
            .padding(.bottom, max(10, L.safeBottom + 4))
            .transition(
                .move(edge: .bottom)
                .combined(with: .opacity)
            )
        }
    }

    private var contactMoreDangerInk: Color {
        Color.dyn(0xEA0038, 0xF15C6D)
    }

    private var contactMoreDivider: some View {
        Rectangle()
            .fill(C.hairline.opacity(0.62))
            .frame(height: 0.5)
            .padding(.leading, 62)
    }

    private func contactMoreSection<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(systemTextFont(
                    12.5,
                    .semibold,
                    relativeTo: .footnote
                ))
                .foregroundStyle(C.subLabel)
                .padding(.horizontal, 6)

            VStack(spacing: 0) {
                content()
            }
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(
                    cornerRadius: 18,
                    style: .continuous
                )
                .fill(C.cardBg)
            }
            .overlay {
                RoundedRectangle(
                    cornerRadius: 18,
                    style: .continuous
                )
                .stroke(C.hairline.opacity(0.68), lineWidth: 0.6)
            }
        }
    }

    private func contactMoreRow(
        symbol: String,
        tint: Color,
        title: String,
        subtitle: String? = nil,
        destructive: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(
                        cornerRadius: 10,
                        style: .continuous
                    )
                    .fill(tint.opacity(destructive ? 0.14 : 0.12))

                    Image(systemName: symbol)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(tint)
                }
                .frame(width: 36, height: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(systemTextFont(
                            16,
                            destructive ? .semibold : .medium,
                            relativeTo: .body
                        ))
                        .foregroundStyle(
                            destructive ? tint : C.label
                        )
                        .lineLimit(1)

                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(systemTextFont(
                                12.5,
                                .regular,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(C.subLabel)
                            .lineLimit(2)
                    }
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(
                        C.subLabel.opacity(destructive ? 0.46 : 0.58)
                    )
            }
            .padding(.horizontal, 14)
            .padding(.vertical, subtitle == nil ? 11 : 10)
            .frame(minHeight: subtitle == nil ? 58 : 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
        .accessibilityLabel(title)
    }

    private func closeMore(_ then: @escaping () -> Void) {
        showMore = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { then() }
    }

    private var nav: some View {
        NavBar(title: "", back: { dismiss() }) {
            Button { showMore = true } label: {
                FlexIcon(custom: IconOverrides.custom("nav.more"), size: 22,
                         color: ink, symbol: "ellipsis")
                    .frame(width: 54, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(XDesignPressStyle(scale: 0.94))
            .xHitExpansion()
            .accessibilityLabel(Tr("更多"))
        }
        .background(sheetBg)
    }

    private var hero: some View {

        PanelHeroCard(glow: Color(hex: 0xF0C24B)) {
            ZStack(alignment: .topTrailing) {
                StarOrbitProfileAccent()

                HStack(alignment: .top, spacing: L.cdHeroGap) {
                    avatarHead
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {

                            Text(displayName)
                                .nicknameStyle(.profile)
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .layoutPriority(1)

                            if (u.qqLevel ?? 0) > 0, GrowthFlags.showInProfile != false {
                                QQLevelBadge(level: u.qqLevel ?? 0, size: L.v(15, 4.2, 17), maxIcons: 4)
                                    .fixedSize()
                            }

                            GenderMark(gender: u.gender, size: max(15, L.cdGender))
                            Spacer(minLength: 0)
                        }

                        if statusAlive { statusChip }

                        VStack(alignment: .leading, spacing: 5) {
                            heroLine("昵称：" + ((u.realNickname?.isEmpty == false) ? u.realNickname! : u.name))
                            heroLine("账号：" + ((u.username?.isEmpty == false) ? u.username! : "—"))
                            if isBot {
                                heroLine("简介：" + ((u.bio?.isEmpty == false) ? u.bio! : "您的私人助理"))
                            } else {
                                heroLine("地区：" + ((u.region?.isEmpty == false) ? u.region! : "未知"))
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private var avatarHead: some View {
        Group {
            if isEyesBot {
                JarvisEyesAvatar(size: L.cdAvatar * 0.84)
                    .frame(width: L.cdAvatar, height: L.cdAvatar)
                    .background(RoundedRectangle(cornerRadius: max(12, L.cdAvatarRadius), style: .continuous)
                        .fill(Color.white.opacity(0.1)))
            } else {
            Avatar(path: u.avatarPath, size: L.cdAvatar,
                   radius: max(12, L.cdAvatarRadius),
                   fallbackName: u.name,
                   level: (u.qqLevel ?? 0) > 1 ? (u.qqLevel ?? 0) : 0)
                    .contentShape(Rectangle())
                    .onTapGesture { if !avatarPath.isEmpty { showBigAvatar = true } }
            }
        }
        .overlay(RoundedRectangle(cornerRadius: max(12, L.cdAvatarRadius), style: .continuous)

            .stroke(LinearGradient(colors: [Color.white.opacity(0.85),
                                            Color(hex: 0xF0C24B).opacity(0.75),
                                            Color.white.opacity(0.25)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1.6))
        .shadow(color: Color.black.opacity(0.38), radius: 12, y: 5)
        .shadow(color: Color(hex: 0xF0C24B).opacity(0.18), radius: 14, y: 2)
    }

    private func heroLine(_ text: String) -> some View {

        let parts = text.split(separator: "：", maxSplits: 1).map(String.init)
        return HStack(spacing: 3) {
            if parts.count == 2 {
                Text(parts[0] + "：")
                    .foregroundColor(.white.opacity(0.48))
                Text(parts[1])
                    .foregroundColor(.white.opacity(0.9))
            } else {
                Text(text).foregroundColor(.white.opacity(0.82))
            }
        }
        .font(pf(12.5))
        .lineLimit(1)
    }

    private var statusChip: some View {
        let c = MoodColor.clean(u.moodColor)
        let cap = (u.moodCaption ?? "").trimmingCharacters(in: .whitespaces)
        let lab = (u.moodLabel ?? "").trimmingCharacters(in: .whitespaces)
        let text = cap.isEmpty ? (lab.isEmpty ? (u.moodText ?? "") : lab) : cap
        return Button { showStatus = true } label: {
            HStack(spacing: 4) {
                Text(u.moodIcon ?? "🙂")
                Text(text).lineLimit(1)
            }
            .font(pf(12))
            .foregroundColor(.white)
            .padding(.horizontal, 9)
            .frame(height: 24)
            .background(Capsule().fill(c.isEmpty ? Color.white.opacity(0.16) : Color(hexString: c)))
            .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 0.7))
        }
        .buttonStyle(.plain)
    }

    private var infoCard: some View {
        PanelCard(solid: true) {
            PanelRow(symbol: "person.text.rectangle.fill", colors: PanelTint.blue,
                     title: Tr("朋友资料")) { showInfo = true }

            if !phone.isEmpty {
                PanelDivider()
                PanelRow(symbol: "phone.fill", colors: PanelTint.green,
                         title: Tr("电话"), value: phone) { showPhone = true }
            }
            PanelDivider()
            PanelRow(symbol: "network", colors: PanelTint.blue,
                     title: Tr("网络属地"), value: networkProvinceText, chevron: false) { }
            PanelDivider()
            PanelRow(symbol: "iphone", colors: PanelTint.gray,
                     title: Tr("手机型号"), value: deviceModelText, chevron: false) { }

            if !isBot && relation == "friend" {

                PanelDivider()
                PanelRow(symbol: "tag.fill", colors: PanelTint.orange,
                         title: Tr("标签"), value: tagText) { showRemark = true }

                PanelDivider()
                PanelRow(symbol: "lock.shield.fill", colors: PanelTint.purple,
                         title: Tr("朋友权限"), value: permText) { showPerm = true }

                PanelDivider()
                PanelRow(symbol: "info.circle.fill", colors: PanelTint.gray,
                         title: Tr("更多信息"), value: moreText) { showInfo = true }
            }
        }
    }

    private var momentsCard: some View {
        PanelCard(solid: true) {
            Button { onOpenMoments(u.id) } label: {
                HStack(spacing: 11) {
                    PanelIcon(symbol: "photo.on.rectangle.angled", colors: PanelTint.teal)
                    Text(Tr("朋友圈"))
                        .font(pf(16))
                        .foregroundColor(C.label)
                    Spacer(minLength: 8)

                    HStack(spacing: 6) {
                        ForEach(thumbs.prefix(3).indices, id: \.self) { i in
                            RemoteImage(path: thumbs[i])
                                .frame(width: 38, height: 38)
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                    }
                    Chevron(size: 9, line: 1.6)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 62)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private struct CardAct {
        var title: String
        var key: String
    }

    private var actList: [CardAct] {

        if isBot {
            return [CardAct(title: Tr("发消息"), key: "msg"),
                    CardAct(title: Tr("语音通话"), key: "aicall")]
        }
        switch relation {
        case "friend", "self":
            return [CardAct(title: Tr("发消息"), key: "msg"),
                    CardAct(title: Tr("音视频通话"), key: "call")]
        case "incoming":
            return [CardAct(title: Tr("通过朋友验证"), key: "agree"),
                    CardAct(title: Tr("发消息"), key: "msg")]
        case "requested":
            return [CardAct(title: Tr("等待验证"), key: "pending")]
        default:
            return [CardAct(title: Tr("添加到通讯录"), key: "add")]
        }
    }

    private var acts: some View {
        PanelCard(solid: true) {
            ForEach(actList.indices, id: \.self) { i in
                if i > 0 { PanelDivider() }
                actRow(actList[i])
            }
        }
    }

    private func actRow(_ act: CardAct) -> some View {
        let symbol: String
        let colors: [Color]
        switch act.key {
        case "msg":     symbol = "message.fill";        colors = PanelTint.green
        case "call":    symbol = "video.fill";          colors = PanelTint.blue
        case "aicall":  symbol = "phone.fill";          colors = PanelTint.blue
        case "agree":   symbol = "person.badge.plus";   colors = PanelTint.green
        case "add":     symbol = "person.badge.plus";   colors = PanelTint.green
        default:        symbol = "clock.fill";          colors = PanelTint.gray
        }
        let pending = act.key == "pending"
        return Button { run(act) } label: {
            HStack(spacing: 11) {
                PanelIcon(symbol: symbol, colors: colors)
                Text(act.title)
                    .font(pf(16, .regular))
                    .foregroundColor(pending ? C.subLabel : C.label)
                Spacer(minLength: 0)
                if !pending { Chevron(size: 9, line: 1.6) }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(pending)
    }

    private func run(_ act: CardAct) {
        switch act.key {
        case "msg":
            openChat()
        case "aicall":
            startAICall()
        case "call":

            if CallCenter.shared.phase != .idle {
                app.show(Tr("正在通话中"))
            } else {
                CallCenter.shared.start(peerId: u.id, name: u.nickname ?? u.username ?? "对方",
                                        avatar: u.avatar ?? "", video: false)
            }
        case "add":
            showApply = true
        case "agree":
            busy = true
            relationOverride = "friend"
            app.applyFriendAccepted(u)
            Task {

                let res = await API.shared.respondFriend(userId: u.id, accept: true)
                if res.ok {
                    UINotification.lightTap()
                    app.show(Tr("已通过朋友验证，现在可以聊天了"))
                    if let n = res.pending { app.friendRequests = n }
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
                        await load()
                    }
                } else {
                    relationOverride = nil
                    await app.loadContacts()
                    await app.loadChats()
                    app.show(Tr("到「通讯录 → 新的朋友」里同意"))
                }
                busy = false
            }
        default:
            app.show(Tr("好友申请已发送，请等待对方通过"))
        }
    }

    private func openChat(then after: (() -> Void)? = nil) {
        if let cached = cachedDirectChat() {
            app.prepareChatForImmediatePresentation(cached)
            onOpenChat(cached)
            after?()
            return
        }
        busy = true
        Task {
            if let chat = try? await API.shared.openDirect(userId: u.id) {
                await app.prepareChatForExplicitOpen(chat)
                onOpenChat(chat)
                after?()
            } else {
                app.show(Tr("打不开聊天"))
            }
            busy = false
        }
    }

    private func cachedDirectChat() -> Chat? {
        guard let myId = app.me?.id, !myId.isEmpty else {
            return nil
        }
        return app.chats.first { chat in
            guard (chat.type ?? "direct") == "direct",
                  let memberIds = chat.memberIds,
                  memberIds.count == 2 else {
                return false
            }
            if u.id == myId {
                return memberIds.allSatisfy { $0 == myId }
            }
            return memberIds.contains(myId)
                && memberIds.contains(u.id)
        }
    }

    private var tagText: String {
        let tags = (meta?.tags ?? []).filter { !$0.isEmpty }
        return tags.isEmpty ? Tr("未设置") : tags.joined(separator: "、")
    }

    private var permText: String {
        if isBlocked { return Tr("已加入黑名单") }
        if meta?.noMoments == true { return Tr("不看他的朋友圈") }
        if meta?.hideMyMoments == true { return Tr("不让他看我的朋友圈") }
        return Tr("聊天、朋友圈")
    }

    private var moreText: String {
        var bits: [String] = []
        if let g = u.mutualGroups, g > 0 { bits.append("共同群聊 \(g) 个") }
        if let s = meta?.source, !s.isEmpty { bits.append(s == "me" ? "我添加的" : "他添加的我") }
        bits.append("添加时间 " + (addedText.isEmpty ? "—" : addedText))
        return bits.joined(separator: " · ")
    }

    private var addedText: String {
        guard let s = meta?.addedAt, s.count >= 10 else { return "" }
        let y = s.prefix(4), m = s.dropFirst(5).prefix(2), d = s.dropFirst(8).prefix(2)
        return "\(Int(y) ?? 0)年\(Int(m) ?? 0)月\(Int(d) ?? 0)日"
    }

    private func startAICall() {
        busy = true
        Task {
            if let chat = try? await API.shared.openDirect(userId: u.id) {
                aiCall = chat
            } else {
                app.show(Tr("打不开对话"))
            }
            busy = false
        }
    }

    private func dial() {
        let digits = phone.filter { $0.isNumber || $0 == "+" }
        guard !digits.isEmpty, let url = URL(string: "tel://\(digits)") else { return }
        UIApplication.shared.open(url)
    }

    private func load() async {
        /* Concurrent child-task teardown currently aborts in Swift concurrency
           on the supported iOS runtime when this card closes. Keep the cached
           identity on screen and load the three sections serially. */
        if let fresh = try? await API.shared.user(id: user.id) {
            full = fresh
        }
        if let m = await loadFriendMeta() {
            meta = m
            if let blocked = m.block,
               blocked || !app.isFriendBlocked(user.id) {
                app.applyFriendBlocked(
                    userId: user.id,
                    blocked: blocked
                )
            }
        }
        if let list = try? await API.shared.moments(
            limit: 6,
            userId: user.id
        ) {
            var images: [String] = []
            for m in list {
                for src in (m.images ?? []) where images.count < 5 {
                    images.append(src)
                }

                if let c = m.videoCover, !c.isEmpty, images.count < 5 {
                    images.append(c)
                }
            }
            thumbs = images
            hasMoments = !list.isEmpty
        }
    }

    private func loadFriendMeta() async -> API.FriendMeta? {
        guard relation == "friend" || relation == "self" else { return nil }
        return try? await API.shared.friendMeta(userId: user.id)
    }

    private func seedMomentPreview() {
        var images: [String] = []
        for moment in app.moments
            where moment.authorId == user.id || moment.author?.id == user.id {
            images.append(contentsOf: moment.images ?? [])
            if let cover = moment.videoCover, !cover.isEmpty {
                images.insert(cover, at: 0)
            }
            if images.count >= 5 { break }
        }
        if images.isEmpty, let cover = u.momentCover?.trimmingCharacters(
            in: .whitespacesAndNewlines
        ), !cover.isEmpty {
            images = [cover]
        }
        if !images.isEmpty {
            thumbs = Array(images.prefix(5))
            hasMoments = true
        }
        if let cover = u.momentCover, !cover.isEmpty {
            ImageStore.shared.prefetchImage(cover, maxSide: 720)
        }
    }

    private func toggleStar() {
        let next = !(meta?.star == true)
        let previous = meta
        var optimistic = meta ?? API.FriendMeta()
        optimistic.star = next
        meta = optimistic
        Task {
            if await API.shared.setFriendMeta(userId: u.id, star: next) {
                app.show(next ? Tr("已设为星标朋友") : Tr("已取消星标"))
            } else {
                meta = previous
                app.show(Tr("没保存上，再试一次"))
            }
        }
    }

    private func toggleBlock() {
        let previousBlocked = isBlocked
        let next = !previousBlocked
        let previous = meta
        var optimistic = meta ?? API.FriendMeta()
        optimistic.block = next
        meta = optimistic
        app.applyFriendBlocked(userId: u.id, blocked: next)
        Task {
            if await API.shared.setFriendMeta(userId: u.id, block: next) {
                await app.loadContacts()
                await app.loadChats()
                app.show(
                    next ? Tr("已加入黑名单") : Tr("已移出黑名单"),
                    tone: next ? .warning : .success
                )
            } else {
                meta = previous
                app.applyFriendBlocked(
                    userId: u.id,
                    blocked: previousBlocked
                )
                app.show(Tr("没保存上，再试一次"))
            }
        }
    }

    private func removeFriend() {
        let userId = u.id
        let removedChatIds = app.chats.filter {
            ($0.type ?? "direct") == "direct" && ($0.memberIds ?? []).contains(userId)
        }.map(\.id)
        app.applyFriendRemoved(userId: userId)
        app.returnToChatsList()
        dismiss()
        Task {
            if let err = await API.shared.removeFriend(userId: userId) {
                app.show(Tr("删除失败，已恢复：") + err)
                app.applyFriendAccepted(u)
                for chatId in removedChatIds { app.revealChatLocally(chatId) }
                await app.loadContacts()
                await app.loadChats()
                return
            }

            for chatId in removedChatIds { app.forgetChatHistory(chatId, notify: false) }
            await app.loadContacts()
            await app.loadChats()
            app.show(Tr("已删除好友"), tone: .destructive)
        }
    }
}

struct GenderMark: View {
    let gender: String?
    var size: CGFloat = 14

    var body: some View {
        Group {
            if gender == "male" {
                figure(male: true)
            } else if gender == "female" {
                figure(male: false)
            } else {
                Color.clear.frame(width: 0, height: 0)
            }
        }
    }

    private func figure(male: Bool) -> some View {
        let tint = male ? Color(hex: 0x10AEFF) : Color(hex: 0xFF7BA9)
        return ZStack {
            Path { p in
                p.addEllipse(in: CGRect(x: 8.1, y: 1.8, width: 7.8, height: 7.8))
            }
            .fill(tint)

            Path { p in
                if male {
                    p.move(to: CGPoint(x: 5.6, y: 22.2))
                    p.addLine(to: CGPoint(x: 8.1, y: 11.4))
                    p.addLine(to: CGPoint(x: 15.9, y: 11.4))
                    p.addLine(to: CGPoint(x: 18.4, y: 22.2))
                    p.addLine(to: CGPoint(x: 14.2, y: 22.2))
                    p.addLine(to: CGPoint(x: 12.0, y: 16.6))
                    p.addLine(to: CGPoint(x: 9.8, y: 22.2))
                } else {
                    p.move(to: CGPoint(x: 12.0, y: 11.0))
                    p.addLine(to: CGPoint(x: 18.8, y: 22.2))
                    p.addLine(to: CGPoint(x: 5.2, y: 22.2))
                }
                p.closeSubpath()
            }
            .fill(tint)
        }
        .frame(width: 24, height: 24)
        .scaleEffect(size / 24, anchor: .center)
        .frame(width: size, height: size)
    }
}
