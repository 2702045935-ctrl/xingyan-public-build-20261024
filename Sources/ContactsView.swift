import SwiftUI
import UIKit
import CoreImage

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
    static var accent: Color { Color.dyn(0x0F8B65, 0x36CA95) }
    static var indexFill: Color { Color.dyn(0x0F8B65, 0x1FAE79) }
    static var star: Color { Color.dyn(0xF2B43B, 0xFFD60A) }
}

private struct ContactDirectorySnapshot {
    var sections: [ContactSection] = []
    var usersByID: [String: User] = [:]
    var letters: Set<String> = []
    var isEmpty = true

    static func build(contacts: [User], keyword: String) -> Self {
        var contactByID: [String: User] = [:]
        contactByID.reserveCapacity(contacts.count)
        var sorted: [User] = []
        sorted.reserveCapacity(contacts.count)
        var initialCache: [Character: String] = [:]
        initialCache.reserveCapacity(96)
        for user in contacts where !contactIsHidden(user) {
            contactByID[user.id] = user
            sorted.append(user)
        }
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
    if Lang.isRussian || Lang.isEnglish {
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

private struct ContactAmbientSample: Equatable {
    let path: String
    let y: CGFloat
}

private struct ContactAmbientPreferenceKey: PreferenceKey {
    static var defaultValue: [ContactAmbientSample] = []

    static func reduce(value: inout [ContactAmbientSample],
                       nextValue: () -> [ContactAmbientSample]) {
        value.append(contentsOf: nextValue())
    }
}

private struct ContactTopAmbientImage: View {
    let path: String
    let base: Color
    let dark: Bool
    @State private var tint: Color?
    @State private var activePath = ""

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                if let tint {
                    RadialGradient(
                        colors: [
                            tint.opacity(dark ? 0.44 : 0.34),
                            tint.opacity(dark ? 0.20 : 0.14),
                            .clear
                        ],
                        center: UnitPoint(x: 0.12, y: 0.24),
                        startRadius: 4,
                        endRadius: min(190, geo.size.width * 0.48)
                    )
                    .frame(width: min(270, geo.size.width * 0.64),
                           height: geo.size.height)
                    .allowsHitTesting(false)
                }

                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .clear, location: 0.52),
                        .init(color: base.opacity(dark ? 0.56 : 0.66),
                              location: 0.82),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .frame(width: geo.size.width,
                   height: geo.size.height,
                   alignment: .topLeading)
        }
        .background {
            RemoteImage(
                path: path,
                cacheKey: ImageCacheKey.stablePath(path),
                icon: "person.fill",
                maxSide: 96,
                onLoaded: { image in
                    updateTint(from: image)
                }
            )
            .frame(width: 1, height: 1)
            .opacity(0.001)
        }
        .clipped()
        .allowsHitTesting(false)
        .animation(.easeOut(duration: 0.26), value: tint)
        .onAppear {
            prepareTint()
        }
        .onChange(of: path) { _ in
            prepareTint()
        }
    }

    private func prepareTint() {
        activePath = path
        if path.isEmpty {
            tint = nil
            return
        }
        guard let cached = ContactAmbientColorCache.shared.color(for: path) else {
            if let image = ImageStore.shared.getBestAvailable(
                ImageCacheKey.stablePath(path)
            ) {
                updateTint(from: image)
            }
            return
        }
        tint = Color(uiColor: cached)
    }

    private func updateTint(from image: UIImage) {
        if let cached = ContactAmbientColorCache.shared.color(for: path) {
            tint = Color(uiColor: cached)
            return
        }
        let key = path
        Task.detached(priority: .utility) {
            guard let color = ContactAmbientColorSampler.color(from: image) else {
                return
            }
            ContactAmbientColorCache.shared.put(color, for: key)
            await MainActor.run {
                if activePath == key {
                    tint = Color(uiColor: color)
                }
            }
        }
    }
}

private final class ContactAmbientColorCache {
    static let shared = ContactAmbientColorCache()
    private let cache = NSCache<NSString, UIColor>()

    func color(for path: String) -> UIColor? {
        cache.object(forKey: path as NSString)
    }

    func put(_ color: UIColor, for path: String) {
        cache.setObject(color, forKey: path as NSString)
    }
}

private enum ContactAmbientColorSampler {
    private static let context = CIContext(options: [
        .cacheIntermediates: false,
        .useSoftwareRenderer: false
    ])

    static func color(from image: UIImage) -> UIColor? {
        guard let input = CIImage(image: image),
              let filter = CIFilter(name: "CIAreaAverage") else {
            return nil
        }
        filter.setValue(input, forKey: kCIInputImageKey)
        filter.setValue(CIVector(cgRect: input.extent),
                        forKey: kCIInputExtentKey)
        guard let output = filter.outputImage else { return nil }
        var pixel = [UInt8](repeating: 0, count: 4)
        context.render(
            output,
            toBitmap: &pixel,
            rowBytes: 4,
            bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
            format: .RGBA8,
            colorSpace: CGColorSpaceCreateDeviceRGB()
        )

        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        UIColor(red: CGFloat(pixel[0]) / 255,
                green: CGFloat(pixel[1]) / 255,
                blue: CGFloat(pixel[2]) / 255,
                alpha: 1).getHue(&hue,
                                 saturation: &saturation,
                                 brightness: &brightness,
                                 alpha: &alpha)
        let tunedSaturation = min(0.78, max(0.36, saturation * 1.34))
        let tunedBrightness = min(0.82, max(0.42, brightness * 0.94))
        return UIColor(hue: hue,
                       saturation: tunedSaturation,
                       brightness: tunedBrightness,
                       alpha: 1)
    }
}

struct ContactsView: View {

    @ObservedObject private var lang = LangStore.shared
    @EnvironmentObject var app: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var keyword = ""
    @State private var path = NavigationPath()
    @State private var bubble: String?
    @State private var bubbleTask: Task<Void, Never>?
    @State private var activeContactLetter: String?
    @State private var showScan = false
    @State private var showPhoneContacts = false
    @State private var phoneSelectedUser: User?
    @State private var initialLoading = false

    @State private var showSearch = false
    @State private var navScrolled: CGFloat = 0
    @State private var ambientAvatarPath = ""
    @ObservedObject private var realtime = Realtime.shared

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
        let preferred = 26 * fontScale * CareMode.scale
        let titleHeight = UIFontMetrics(forTextStyle: .largeTitle)
            .scaledValue(for: preferred)
        return max(L.navH, ceil(titleHeight + 14))
    }
    private var usesDarkContacts: Bool {
        AppCanvas.isDark(appearance: app.appearance, scheme: scheme)
    }
    private var contactsCanvas: Color {
        AppCanvas.color(appearance: app.appearance, scheme: scheme)
    }
    private var contactsRule: Color {
        usesDarkContacts ? C.hairline
                         : Color(uiColor: .separator)
    }
    private var contactsLabel: Color {
        usesDarkContacts ? C.label : Color(uiColor: .label)
    }
    private var contactsSecondary: Color {
        usesDarkContacts ? C.subLabel : Color(uiColor: .secondaryLabel)
    }
    private var contactsRowFill: Color {
        usesDarkContacts
            ? C.chatRowBg
            : Color(uiColor: .secondarySystemGroupedBackground)
    }
    private var contactsSearchFill: Color {
        usesDarkContacts ? C.searchBg : Color(uiColor: .tertiarySystemFill)
    }
    private var contactsSearchBorder: Color {
        usesDarkContacts
            ? Color.white.opacity(0.065)
            : Color.black.opacity(0.045)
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
        40 * min(1.25, contactsAccessibilityScale)
    }
    private var contactRowHeight: CGFloat {
        min(78, max(contactAvatarSize + 16, 56 * contactsAccessibilityScale))
    }
    private var utilityIconSize: CGFloat {
        40 * min(1.18, contactsAccessibilityScale)
    }
    private var utilityRowHeight: CGFloat {
        min(72, max(utilityIconSize + 16, 56 * contactsAccessibilityScale))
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
        (Tr("新的朋友"), I.newFriends, C.green, "newFriends"),
        (Tr("标签"), I.tag, Color(hex: 0x5A4FD1), "tags"),
        (Tr("群聊"), I.groups, Color(hex: 0x0E8065), "groups"),
        (Tr("仅聊天的朋友"), I.chatOnly, Color(hex: 0x586171), "chatOnly"),
        (Tr("公众号"), I.service, Color(hex: 0x156FD1), "officialAccounts")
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
            onScroll: { y in
                updateContactsScrollMask(y)
            },
            onOpen: { user in
                path.append(user)
            },
            utility: {
                AnyView(
                    VStack(spacing: 0) {
                        contactsSearchBar
                            .padding(.horizontal, 16)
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
        }
    }

    private func updateContactsScrollMask(_ y: CGFloat) {
        let next: CGFloat = y > 8 ? 1 : 0
        if navScrolled != next { navScrolled = next }
        if ContactStressFixture.isActive {
            let index = max(0, Int(y / max(1, contactRowHeight)))
            let path = ContactStressFixture.contact(at: index)?
                .avatarPath.trimmingCharacters(in: .whitespacesAndNewlines)
                ?? ""
            if ambientAvatarPath != path { ambientAvatarPath = path }
        }
    }

    private func contactDetailLine(_ label: String, _ value: String) -> String {
        if Lang.isRussian { return "\(Tr(label)): \(value)" }
        if Lang.isEnglish { return "\(Tr(label)): \(value)" }
        return "\(Tr(label))：\(value)"
    }

    private var contactsTopHeader: some View {
        ZStack {
            Text(C.tabText1)
                .font(systemTextFont(17, .semibold, relativeTo: .headline))
                .foregroundStyle(contactsLabel)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity)

            HStack {
                Spacer(minLength: 0)
                plusButton
            }
        }
        .padding(.horizontal, 16)
        .frame(height: contactsHeaderHeight)
        .offset(y: -16)
    }

    private var plusButton: some View {
        NativeNavMenuButton(
            title: Tr("添加"),
            symbol: "plus",
            tint: UIColor(contactsLabel),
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
            showsGlassBackground: false
        )
        .frame(width: 44, height: 44)
        .zIndex(20)
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack(alignment: .top) {

                VStack(spacing: 0) {

                    contactsTopHeader

                    .background {
                        ZStack {
                            NativeTopGlassMask(
                                active: navScrolled > 0,
                                base: contactsCanvas,
                                baseFrosted: usesDarkContacts,
                                matchesBaseSurface: true
                            )
                            if navScrolled > 0, !ambientAvatarPath.isEmpty {
                                ContactTopAmbientImage(
                                    path: ambientAvatarPath,
                                    base: contactsCanvas,
                                    dark: usesDarkContacts
                                )
                                .transition(.opacity)
                            }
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
                                    .padding(.horizontal, 16)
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
                                                        ? ContactVisual.indexFill
                                                        : contactsSecondary
                                                 )
                                                 .padding(.horizontal, 8)
                                                 .frame(height: 22)
                                                 .background {
                                                     if activeContactLetter == section.letter {
                                                         Capsule(style: .continuous)
                                                             .fill(ContactVisual.indexFill.opacity(0.13))
                                                             .overlay {
                                                                 Capsule(style: .continuous)
                                                                     .stroke(
                                                                         ContactVisual.indexFill.opacity(0.20),
                                                                         lineWidth: 0.6
                                                                     )
                                                             }
                                                     }
                                                 }
                                                 .accessibilityAddTraits(.isHeader)
                                            Spacer(minLength: 0)
                                        }
                                        .padding(.leading, 16)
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
                            .background(contactsCanvas)
                            .background {
                                NativeTopScrollObserver { y in
                                    updateContactsScrollMask(y)
                                } onScrollViewReady: { scroll in
                                    NativeTopScrollRegistry.shared.contacts = scroll
                                }
                            }
                            .onPreferenceChange(
                                ContactAmbientPreferenceKey.self
                            ) { samples in
                                guard !ContactStressFixture.isActive else {
                                    return
                                }
                                let target = max(
                                    54,
                                    L.safeTop + contactsHeaderHeight * 0.45
                                )
                                let best = samples
                                    .filter { !$0.path.isEmpty }
                                    .min {
                                        abs($0.y - target)
                                            < abs($1.y - target)
                                    }
                                let path = best?.path ?? ""
                                if ambientAvatarPath != path {
                                    ambientAvatarPath = path
                                }
                            }
                            .refreshable { await app.loadContacts() }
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
                                 }
                             )
                            .frame(maxHeight: .infinity, alignment: .center)
                        }

                        if let b = bubble {
                            LetterBubble(letter: b)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                                .offset(y: -56)
                                }
                            }
                        }
            }
            .background(contactsCanvas.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: User.self) { user in
                ContactCardView(user: user,
                                onOpenChat: { chat in
                                    app.prepareChatForImmediatePresentation(chat)
                                    path.append(chat)
                                },
                                onOpenMoments: { id in path.append("moments:" + id) })
            }
            .navigationDestination(for: Chat.self) { chat in
                DeferredChatView(chat: chat)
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
                        app.prepareChatForImmediatePresentation(chat)
                        Task { @MainActor in
                            await Task.yield()
                            path.append(chat)
                        }
                    }
                } else if key == "faceGroup" {
                    FaceGroupView { chat in
                        app.prepareChatForImmediatePresentation(chat)
                        Task { @MainActor in
                            await Task.yield()
                            path.append(chat)
                        }
                    }
                } else if key == "myQR" {
                    MyQRView()
                } else if key == "groupList" {
                    GroupListView(onOpenChat: { chat in
                        app.prepareChatForImmediatePresentation(chat)
                        path.append(chat)
                    })
                } else if key == "chatOnly" {
                    ChatOnlyFriendsView { chat in
                        app.prepareChatForImmediatePresentation(chat)
                        path.append(chat)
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
            SearchPage(onOpenChat: { c in path.append(c) },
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
        .onChange(of: app.contacts) { _ in
            rebuildDirectory()
        }
        .onChange(of: keyword) { _ in
            rebuildDirectory()
        }
        .onDisappear {
            directoryBuildTask?.cancel()
        }

        .onChange(of: realtime.event) { ev in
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

    private var contactsSearchBar: some View {
        Button {
            showSearch = true
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(contactsSecondary)
                Text(Tr("搜索联系人"))
                    .font(contactsFont(16))
                    .foregroundColor(contactsSecondary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 13)
            .frame(maxWidth: .infinity)
            .frame(height: searchHeight)
            .background {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(contactsSearchFill)
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(contactsSearchBorder, lineWidth: 0.5)
                    }
                    .shadow(
                        color: usesDarkContacts
                            ? Color.clear
                            : Color.black.opacity(0.025),
                        radius: 1.5,
                        y: 1
                    )
            }
            .contentShape(Rectangle())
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
                        .padding(.leading, 69)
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
                    Text(app.friendRequests > 99 ? "99+" : "\(app.friendRequests)")
                        .font(pf(12, .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, app.friendRequests > 9 ? 6 : 0)
                        .frame(minWidth: 20, minHeight: 20)
                        .background(Capsule().fill(ChatNotificationVisual.color))
                }
            }
            .padding(.leading, 16)
            .padding(.trailing, 18)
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

                                       level: (u.qqLevel ?? 0) > 1 ? (u.qqLevel ?? 0) : 0)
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
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(contactsRowFill)
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(contactsRule.opacity(0.55), lineWidth: 0.5)
                }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private func funcCell(_ item: (String, String, Color, String)) -> some View {
        Button {
            openFunc(item.3)
        } label: {
            VStack(spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    funcIcon(item, size: 45)

                    if item.3 == "newFriends" && app.showDot("newFriends", auto: app.friendRequests > 0) {
                        Text(app.friendRequests > 99 ? "99+" : "\(app.friendRequests)")
                            .font(pf(11, .medium))
                            .foregroundColor(.white)
                            .padding(.horizontal, app.friendRequests > 9 ? 4 : 0)
                            .frame(minWidth: 16, minHeight: 16)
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
                    Text(app.friendRequests > 99 ? "99+" : "\(app.friendRequests)")
                        .font(pf(12.5, .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, app.friendRequests > 9 ? 6 : 0)
                        .frame(minWidth: 18, minHeight: 18)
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
        if ["newFriends", "groups", "tags", "officialAccounts"].contains(item.3) {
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
            fill = Color(hex: 0x2FB985)
        case "tags":
            symbol = "tag"
            fill = Color(hex: 0x7466E8)
        case "groups":
            symbol = "person.3"
            fill = Color(hex: 0x18A97B)
        case "chatOnly":
            symbol = "bubble.left.and.bubble.right"
            fill = Color(hex: 0x727982)
        default:
            symbol = "megaphone"
            fill = Color(hex: 0x287ED6)
        }
        let radius = size * 0.24
        return ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(fill)

            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.10), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            Image(systemName: symbol)
                .font(.system(size: size * 0.46, weight: .medium))
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(.white.opacity(0.98))

            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(Color.black.opacity(0.075), lineWidth: 0.5)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.10), radius: 2.2, y: 1)
        .accessibilityHidden(true)
    }

    private func contactRow(_ user: User) -> some View {
        HStack(spacing: 12) {
            contactAvatar(user)
            HStack(spacing: 5) {
                Text(user.name)
                    .nicknameStyle(.contact)
                    .foregroundStyle(contactsLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.94)
                    .layoutPriority(1)

                if (user.qqLevel ?? 0) > 1, GrowthFlags.showInContacts != false {
                    QQLevelBadge(level: user.qqLevel ?? 0, size: L.v(14, 4, 16), maxIcons: 3)
                        .fixedSize()
                }

                MemberBadge(tier: user.memberTier,
                            short: user.memberShort,
                            color: user.memberColor,
                            color2: user.memberColor2,
                            height: L.v(12, 3.4, 14))
                    .fixedSize()
            }

            Spacer(minLength: 0)
            if starIds.contains(user.id) {
                Image(systemName: "star.fill")
                    .font(.system(size: 10))
                    .foregroundColor(ContactVisual.star)
                    .frame(width: 14, height: 14)
            }
        }
        .padding(.leading, 16)
        .padding(.trailing, 16)
        .frame(height: contactRowHeight)
        .background(contactsRowFill)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(contactsRule)
                .frame(height: 0.5)
                .padding(.leading, 68)
        }
        .contentShape(Rectangle())
        .background {
            if !ContactStressFixture.isActive {
                GeometryReader { geo in
                    Color.clear.preference(
                        key: ContactAmbientPreferenceKey.self,
                        value: [
                            ContactAmbientSample(
                                path: user.avatarPath.trimmingCharacters(
                                    in: .whitespacesAndNewlines
                                ),
                                y: geo.frame(in: .global).minY
                            )
                        ]
                    )
                }
            }
        }
    }

    @ViewBuilder
    private func contactAvatar(_ user: User) -> some View {
        let path = user.avatarPath.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if path.isEmpty {
            let initial = String(user.name.prefix(1)).uppercased()
            Circle()
                .fill(
                    LinearGradient(
                        colors: usesDarkContacts
                            ? [Color(hex: 0x313834), Color(hex: 0x202522)]
                            : [Color(hex: 0xE5EAE6), Color(hex: 0xD5DDD7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: contactAvatarSize,
                       height: contactAvatarSize)
                .overlay {
                    Text(initial.isEmpty ? "?" : initial)
                        .font(contactsFont(contactAvatarSize * 0.38, .medium))
                        .foregroundStyle(
                            usesDarkContacts ? C.label : C.subLabel
                        )
                }
                .overlay {
                    Circle()
                        .stroke(
                            usesDarkContacts
                                ? Color.white.opacity(0.08)
                                : Color.black.opacity(0.06),
                            lineWidth: 0.5
                        )
                }
        } else {
            Avatar(
                path: path,
                size: contactAvatarSize,
                radius: contactAvatarSize / 2,
                circle: true,
                level: (user.qqLevel ?? 0) > 1 ? (user.qqLevel ?? 0) : 0
            )
        }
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
                    title: Tr("屏蔽联系人？"),
                    okText: Tr("屏蔽联系人"),
                    danger: true,
                    message: Tr("被屏蔽的联系人将无法给你打电话或发送消息。聊天记录会保留。"),
                    symbol: "hand.raised.fill",
                    onOk: {
                        confirmBlock = false
                        toggleBlock()
                    },
                    onCancel: { confirmBlock = false }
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
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.36)
                .ignoresSafeArea()
                .onTapGesture { showMore = false }
                .transition(.opacity)

            VStack(spacing: 10) {

                HStack(spacing: 10) {
                    if isEyesBot {
                        JarvisEyesAvatar(size: 34)
                            .frame(width: 40, height: 40)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(sheetBg))
                    } else {
                        Avatar(path: avatarPath, size: 40, radius: 10,
                               level: (u.qqLevel ?? 0) > 1 ? (u.qqLevel ?? 0) : 0)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(displayName)
                            .nicknameStyle(.identity)
                            .foregroundColor(C.label)
                            .lineLimit(1)
                        HStack(spacing: 4) {
                            Text(Tr("星言号"))
                                .font(pf(11.5))
                            Text(u.username ?? "-")
                                .font(pfStyled(size: 11.5, weight: .regular,
                                               design: .monospaced))
                                .tracking(0.40)
                        }
                        .foregroundColor(C.subLabel.opacity(0.86))
                        .lineLimit(1)
                        .copyOnLongPress(u.username ?? "") { app.show($0) }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(C.cardBg))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(C.hairline, lineWidth: 0.6))

                PanelCard(solid: true) {
                    if isBot {
                        PanelRow(symbol: "message.fill", colors: PanelTint.green,
                                 title: Tr("发消息")) { closeMore { openChat() } }
                        PanelDivider()
                        PanelRow(symbol: "phone.fill", colors: PanelTint.blue,
                                 title: Tr("语音通话")) { closeMore { startAICall() } }
                    } else {

                        PanelRow(symbol: "tag.fill", colors: PanelTint.green,
                                 title: Tr("设置备注和标签")) { closeMore { showRemark = true } }
                        PanelDivider()

                        PanelRow(symbol: "square.and.arrow.up", colors: PanelTint.blue,
                                 title: Tr("推荐给朋友")) { closeMore { showShare = true } }
                        PanelDivider()
                        PanelRow(symbol: "lock.shield.fill", colors: PanelTint.blue,
                                 title: Tr("朋友权限")) { closeMore { showPerm = true } }
                        PanelDivider()
                        PanelRow(symbol: meta?.star == true ? "star.slash.fill" : "star.fill",
                                 colors: PanelTint.orange,
                                 title: meta?.star == true ? Tr("取消星标朋友") : Tr("设为星标朋友")) {
                            closeMore { toggleStar() }
                        }
                        PanelRow(symbol: "exclamationmark.bubble.fill", colors: PanelTint.gray,
                                 title: Tr("投诉")) {
                            closeMore { app.show(Tr("已收到你的投诉，我们会尽快处理")) }
                        }
                    }
                }

                PanelSectionTitle(text: Tr("联系人"))
                PanelCard(solid: true) {
                    if meta?.block == true {
                        PanelRow(
                            symbol: "hand.raised.slash.fill",
                            colors: PanelTint.blue,
                            title: Tr("解除屏蔽"),
                            subtitle: Tr("解除后，此联系人可以再次给你打电话和发送消息。")
                        ) {
                            closeMore { toggleBlock() }
                        }
                    } else {
                        PanelDangerRow(
                            symbol: "hand.raised.fill",
                            title: Tr("屏蔽联系人"),
                            subtitle: Tr("屏蔽后，此联系人将无法给你打电话或发送消息。")
                        ) {
                            closeMore { confirmBlock = true }
                        }
                    }
                    PanelDivider()
                    PanelDangerRow(
                        symbol: "person.badge.minus",
                        title: Tr("删除联系人"),
                        subtitle: Tr("从通讯录删除此联系人，并清理本机聊天入口。")
                    ) {
                        closeMore { removeFriend() }
                    }
                }

                Button { showMore = false } label: {
                    Text(Tr("取消"))
                        .font(pf(16))
                        .foregroundColor(C.label)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background { CardGlassBox(radius: 14) }
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(C.hairline, lineWidth: 0.6))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 14)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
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
            .buttonStyle(.plain)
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
            Avatar(path: u.avatarPath, size: L.cdAvatar, radius: max(12, L.cdAvatarRadius),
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
                    await app.loadContacts()
                    await app.loadChats()
                    if let chat = res.chat {
                        app.ensureChatVisible(chat)
                        app.openChat = chat
                    } else {
                        app.wantChatsTab = true
                    }
                    dismiss()
                    await load()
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
        busy = true
        Task {
            if let chat = try? await API.shared.openDirect(userId: u.id) {
                app.revealChatLocally(chat.id)
                app.ensureChatVisible(chat)
                onOpenChat(chat)
                after?()
            } else {
                app.show(Tr("打不开聊天"))
            }
            busy = false
        }
    }

    private var tagText: String {
        let tags = (meta?.tags ?? []).filter { !$0.isEmpty }
        return tags.isEmpty ? Tr("未设置") : tags.joined(separator: "、")
    }

    private var permText: String {
        if meta?.block == true { return Tr("已屏蔽") }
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
        let next = !(meta?.block == true)
        let previous = meta
        var optimistic = meta ?? API.FriendMeta()
        optimistic.block = next
        meta = optimistic
        Task {
            if await API.shared.setFriendMeta(userId: u.id, block: next) {
                app.show(next ? Tr("已屏蔽") : Tr("已解除屏蔽"))
            } else {
                meta = previous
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
                for chatId in removedChatIds { app.revealChatLocally(chatId) }
                await app.loadContacts()
                await app.loadChats()
                return
            }

            for chatId in removedChatIds { app.forgetChatHistory(chatId, notify: false) }
            await app.loadContacts()
            await app.loadChats()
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
