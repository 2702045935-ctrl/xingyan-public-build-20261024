import SwiftUI
import UIKit
import XingyanVideoFeature

private var searchPinyinMemo: [String: [String]] = [:]
private let searchPinyinMemoLock = NSLock()

private func searchNormalize(_ value: String) -> String {
    value.folding(
        options: [.caseInsensitive, .diacriticInsensitive,
                  .widthInsensitive],
        locale: .current
    )
    .trimmingCharacters(in: .whitespacesAndNewlines)
}

private func searchTokens(_ query: String) -> [String] {
    searchNormalize(query)
        .split(whereSeparator: { $0.isWhitespace })
        .map(String.init)
}

private func searchNormalizedFields(_ fields: [String]) -> [String] {
    fields.map(searchNormalize).filter { !$0.isEmpty }
}

private func searchFieldsContain(_ fields: [String],
                                 tokens: [String]) -> Bool {
    guard !tokens.isEmpty else { return false }
    return tokens.allSatisfy { token in
        fields.contains { searchTextContains($0, query: token) }
    }
}

private func searchPinyinVariants(_ text: String) -> [String] {
    let source = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !source.isEmpty else { return [] }
    searchPinyinMemoLock.lock()
    defer { searchPinyinMemoLock.unlock() }
    if let cached = searchPinyinMemo[source] { return cached }
    let latin = source
        .applyingTransform(.toLatin, reverse: false)?
        .applyingTransform(.stripDiacritics, reverse: false)
        ?? source
    let folded = latin.folding(
        options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
        locale: .current
    ).lowercased()
    let words = folded.split { !$0.isLetter && !$0.isNumber }
    let compact = words.map(String.init).joined()
    let initials = words.compactMap(\.first).map(String.init).joined()
    let values = Array(Set([compact, initials]))
        .filter { !$0.isEmpty }
    if searchPinyinMemo.count >= 8_000 {
        searchPinyinMemo.removeAll(keepingCapacity: true)
    }
    searchPinyinMemo[source] = values
    return values
}

private func searchInitial(_ text: String) -> String {
    let source = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let first = source.first else { return "#" }
    let firstText = String(first)
    if firstText.range(
        of: "^[A-Za-z]$",
        options: .regularExpression
    ) != nil {
        return firstText.uppercased()
    }
    for variant in searchPinyinVariants(source) {
        if let letter = variant.first, letter.isLetter {
            return String(letter).uppercased()
        }
    }
    return "#"
}

private func searchTextContains(_ text: String, query: String) -> Bool {
    guard !query.isEmpty else { return true }
    return text.contains(query)
}

private final class SearchWorkToken: @unchecked Sendable {
    private let lock = NSLock()
    private var cancelled = false

    var isCancelled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return cancelled
    }

    func cancel() {
        lock.lock()
        cancelled = true
        lock.unlock()
    }
}

private struct SearchVoiceEyes: View {
    let active: Bool
    let cancel: Bool
    let tint: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
    @State private var blink: CGFloat = 0
    @State private var lookX: CGFloat = 0

    private var shouldAnimate: Bool {
        !active && !cancel && !reduceMotion && surfaceMotionActive
    }

    private var eyeColor: Color {
        if cancel { return Color(hex: 0xFFE8E6) }
        if active { return .white.opacity(0.94) }
        return tint
    }

    var body: some View {
        HStack(spacing: 4.5) {
            eye
            eye
        }
        .frame(width: 23, height: 15)
        .scaleEffect(y: active ? 0.76 : 1)
        .scaleEffect(x: cancel ? 1.05 : 1, y: cancel ? 0.84 : 1)
        .animation(.easeInOut(duration: 0.18), value: active)
        .task(id: shouldAnimate) {
            guard shouldAnimate else {
                aliveReset()
                return
            }
            async let blinking: Void = blinkLoop()
            async let glancing: Void = glanceLoop()
            _ = await (blinking, glancing)
        }
    }

    private var eye: some View {
        RoundedRectangle(cornerRadius: 3.4, style: .continuous)
            .fill(eyeColor)
            .frame(width: 7.2, height: 10.2)
            .scaleEffect(y: max(0.15, 1 - blink * 0.92))
            .overlay(alignment: .topLeading) {
                Ellipse()
                    .fill(
                        active || cancel
                            ? Color.white.opacity(0.72)
                            : Color.white.opacity(0.58)
                    )
                    .frame(width: 2.6, height: 1.9)
                    .offset(x: 1.1, y: 1.2)
                    .opacity(blink > 0.7 ? 0 : 1)
            }
            .offset(x: lookX * 0.7)
            .shadow(
                color: active || cancel ? .clear : tint.opacity(0.16),
                radius: 2,
                y: 1
            )
    }

    private func aliveReset() {
        withAnimation(.easeOut(duration: 0.15)) {
            blink = 0
            lookX = 0
        }
    }

    private func blinkLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(
                nanoseconds: UInt64(
                    Double.random(in: 2.0...4.2) * 1_000_000_000
                )
            )
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.08)) { blink = 1 }
            try? await Task.sleep(nanoseconds: 92_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.12)) { blink = 0 }
        }
    }

    private func glanceLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(
                nanoseconds: UInt64(
                    Double.random(in: 1.1...2.3) * 1_000_000_000
                )
            )
            guard !Task.isCancelled else { return }
            let target: CGFloat = [CGFloat(-1), 1].randomElement() ?? 1
            withAnimation(.easeInOut(duration: 0.46)) {
                lookX = target
            }
        }
    }
}

private struct SearchVoiceHalfArcShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY),
            control: CGPoint(
                x: rect.midX,
                y: rect.minY - rect.height * 0.62
            )
        )
        return path
    }
}

private struct SearchVoiceWaveform: View {
    let level: Double
    let active: Bool
    let cancel: Bool
    let tint: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 1.0 / 30.0,
                paused: !active || reduceMotion
            )
        ) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let energy = min(1, max(0, level))
            HStack(alignment: .center, spacing: 2.4) {
                ForEach(0..<4, id: \.self) { index in
                    let phase = time * 8.6 - Double(index) * 1.15
                    let pulse = reduceMotion
                        ? 0.58
                        : (sin(phase) + 1) * 0.5
                    let height = active
                        ? 3.5 + (4 + energy * 12) * pulse
                        : 4.5
                    Capsule(style: .continuous)
                        .fill(tint)
                        .frame(width: 2.4, height: max(3, height))
                }
            }
        }
        .frame(width: 18, height: 20, alignment: .center)
        .accessibilityHidden(true)
    }
}

struct SearchPage: View {
    @ObservedObject private var lang = LangStore.shared
    @ObservedObject private var officialAccounts = OfficialAccountStore.shared
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    var onOpenChat: ((Chat) -> Void)? = nil
    var onOpenUser: ((User) -> Void)? = nil

    var voiceBall: Bool = false
    var contactsOnly: Bool = false
    var showsDiscovery: Bool = true

    @State private var q = ""
    @State private var scope = "all"

    @State private var history: [String] = []
    @State private var historyExpanded = false

    @State private var hot: [String] = SearchSuggest.shown
    @FocusState private var focused: Bool

    @StateObject private var dictation = Dictation()
    @State private var voiceHolding = false
    @State private var voiceCancel = false
    @State private var voiceCancelProgress: CGFloat = 0
    @State private var voiceStartQuery = ""

    @State private var kbHeight: CGFloat = 0
    @State private var inputMethodChanging = false
    @State private var inputMethodChangeToken = 0
    @State private var showAI = false
    @State private var showBrowser = false
    @State private var showDrop = false
    @State private var remote: SearchAllData?
    @State private var searchingRemote = false
    @State private var remoteFailed = false
    @State private var searchTask: Task<Void, Never>?
    @State private var localIndex: SearchLocalIndex?
    @State private var localSearchResults = SearchLocalResults()
    @State private var localIndexTask: Task<Void, Never>?
    @State private var localSearchTask: Task<Void, Never>?
    @State private var focusTask: Task<Void, Never>?
    @State private var localIndexToken = SearchWorkToken()
    @State private var localSearchToken = SearchWorkToken()
    @State private var pickedUser: User?
    @State private var showMoments = false
    @State private var showChannels = false
    @State private var showOfficialAccount = false
    @State private var showOfficialNotice = false
    @State private var showOfficialDirectory = false
    @State private var showOfficialPay = false
    @State private var showOfficialWeather = false
    @State private var officialAccountId = ""
    @State private var officialChat: Chat?
    @State private var selectedContactTag = ""
    @State private var selectedContactSource = ""
    @State private var contactAddedWindow: ContactAddedWindow = .any
    @State private var contactRecentWindow: ContactRecentChatWindow = .any
    @State private var contactTagOptions: [String] = []
    @State private var contactSourceOptions: [String] = []
    @State private var contactRecentDates: [String: Date] = [:]

    private enum ContactAddedWindow: String, CaseIterable, Identifiable {
        case any
        case today
        case week
        case month
        case quarter
        case year

        var id: String { rawValue }

        var title: String {
            switch self {
            case .any: return "全部时间"
            case .today: return "今天"
            case .week: return "近7天"
            case .month: return "近30天"
            case .quarter: return "近90天"
            case .year: return "近一年"
            }
        }

        func contains(_ date: Date?) -> Bool {
            guard self != .any else { return true }
            guard let date else { return false }
            let days: Int
            switch self {
            case .any: return true
            case .today: return Calendar.current.isDateInToday(date)
            case .week: days = 7
            case .month: days = 30
            case .quarter: days = 90
            case .year: days = 365
            }
            guard let cutoff = Calendar.current.date(
                byAdding: .day,
                value: -days,
                to: Date()
            ) else { return false }
            return date >= cutoff
        }
    }

    private enum ContactRecentChatWindow: String, CaseIterable, Identifiable {
        case any
        case week
        case month
        case quarter
        case never

        var id: String { rawValue }

        var title: String {
            switch self {
            case .any: return "全部"
            case .week: return "近7天"
            case .month: return "近30天"
            case .quarter: return "近90天"
            case .never: return "从未聊天"
            }
        }

        func contains(_ date: Date?) -> Bool {
            guard self != .any else { return true }
            guard self != .never else { return date == nil }
            guard let date else { return false }
            let days: Int
            switch self {
            case .any: return true
            case .never: return false
            case .week: days = 7
            case .month: days = 30
            case .quarter: days = 90
            }
            guard let cutoff = Calendar.current.date(
                byAdding: .day,
                value: -days,
                to: Date()
            ) else { return false }
            return date >= cutoff
        }
    }

    private struct OfficialTool: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let symbol: String
        let keywords: String
    }

    private let officialTools: [OfficialTool] = [
        OfficialTool(id: "ai", title: "小星 AI",
                     subtitle: "星言助手 · 问答、创作、联网搜索",
                     symbol: "sparkles",
                     keywords: "小星 AI ai 人工智能 星言助手 小星助手 官方助手 语音 问答 创作 搜索 助手 官方工具 工具"),
        OfficialTool(id: "browser", title: "内置浏览器",
                     subtitle: "在星言里搜索和打开网页",
                     symbol: "safari",
                     keywords: "内置浏览器 浏览器 网页 网站 打开网页 搜索 官方工具 工具"),
        OfficialTool(id: "drop", title: "文件快传",
                     subtitle: "面对面传照片、视频和文件",
                     symbol: "dot.radiowaves.left.and.right",
                     keywords: "文件快传 快传 文件 传文件 文件传输 面对面 传输 官方工具 工具")
    ]

    private struct SearchLocalResults {
        var directChats: [Chat] = []
        var groups: [Chat] = []
        var contacts: [User] = []
        var officialAccounts: [OfficialAccountState] = []
        var localMoments: [SearchAllData.Post] = []
    }

    /// Local search data is normalized once, then every query only runs a
    /// cheap containment scan off the main thread. This avoids rebuilding
    /// pinyin and repeatedly sorting every chat/contact on each keystroke.
    private struct SearchLocalIndex {
        private static let resultLimit = 30

        private struct ChatEntry {
            let chat: Chat
            let fields: [String]
            let titleScore: String
            let previewScore: String
            let isGroup: Bool
            let isAssistant: Bool
        }

        private struct ContactEntry {
            let user: User
            let fields: [String]
            let scoreFields: [String]
            let source: String
        }

        private struct MomentEntry {
            let moment: Moment
            let fields: [String]
            let post: SearchAllData.Post
        }

        private struct OfficialEntry {
            let account: OfficialAccountState
            let fields: [String]
        }

        private let chats: [ChatEntry]
        private let contacts: [ContactEntry]
        private let moments: [MomentEntry]
        private let officials: [OfficialEntry]
        private let recentDates: [String: Date]
        let knownContactIDs: Set<String>
        let knownGroupIDs: Set<String>
        private static let empty = SearchLocalIndex(
            chats: [],
            contacts: [],
            moments: [],
            officials: [],
            recentDates: [:],
            knownContactIDs: [],
            knownGroupIDs: []
        )

        static func build(
            chats sourceChats: [Chat],
            contacts sourceContacts: [User],
            moments sourceMoments: [Moment],
            me: User?,
            directory: [OfficialAccountState],
            fallbackChatTitle: String,
            officialLabels: [String],
            isCancelled: () -> Bool = { false }
        ) -> SearchLocalIndex {
            if isCancelled() { return .empty }
            var lookup: [String: User] = [:]
            for (index, user) in sourceContacts.enumerated() {
                if index & 63 == 0, isCancelled() { return .empty }
                lookup[user.id] = user
            }
            if let me {
                lookup[me.id] = me
            }
            for (index, chat) in sourceChats.enumerated() {
                if index & 63 == 0, isCancelled() { return .empty }
                for id in chat.memberIds ?? [] where lookup[id] == nil {
                    if let user = UserProfileDirectory.shared.profile(id: id) {
                        lookup[id] = user
                    }
                }
            }
            if isCancelled() { return .empty }
            var normalizedUserFields: [String: [String]] = [:]
            normalizedUserFields.reserveCapacity(lookup.count)
            for (id, user) in lookup {
                if isCancelled() { return .empty }
                normalizedUserFields[id] = searchNormalizedFields(
                    Self.contactFields(user)
                )
            }
            let meId = me?.id ?? ""

            if isCancelled() { return .empty }
            var chatEntries: [ChatEntry] = []
            chatEntries.reserveCapacity(sourceChats.count)
            for (index, chat) in sourceChats.enumerated() {
                if index & 31 == 0, isCancelled() { return .empty }
                let title: String
                if let value = chat.title, !value.isEmpty {
                    title = value
                } else if let peerId = (chat.memberIds ?? []).first(
                    where: { $0 != meId }
                ), let user = lookup[peerId] {
                    title = user.name
                } else {
                    title = fallbackChatTitle
                }

                var fields = [
                    chat.title ?? "",
                    chat.name,
                    chat.avatar ?? "",
                    chat.bot ?? "",
                    chat.oaId ?? "",
                    chat.lastMessage?.senderName ?? "",
                    chat.lastMessage?.preview ?? ""
                ]
                var normalizedFields = searchNormalizedFields(fields)
                normalizedFields.append(
                    contentsOf: searchNormalizedFields(
                        [searchInitial(title)] + searchPinyinVariants(title)
                    )
                )
                for id in chat.memberIds ?? [] {
                    guard let memberFields = normalizedUserFields[id] else {
                        continue
                    }
                    normalizedFields.append(contentsOf: memberFields)
                }

                let isGroup = chat.type == "group"
                    || (chat.memberCount ?? 0) > 2
                let isAssistant = chat.bot != nil
                    || chat.botRank != nil
                    || !(chat.oaId ?? "").isEmpty
                    || chat.oaDigest == true
                chatEntries.append(
                    ChatEntry(
                        chat: chat,
                        fields: normalizedFields,
                        titleScore: searchNormalize(title),
                        previewScore: searchNormalize(
                            chat.lastMessage?.preview ?? ""
                        ),
                        isGroup: isGroup,
                        isAssistant: isAssistant
                    )
                )
            }
            if isCancelled() { return .empty }

            if isCancelled() { return .empty }
            var contactEntries: [ContactEntry] = []
            contactEntries.reserveCapacity(sourceContacts.count)
            for (index, user) in sourceContacts.enumerated() {
                if index & 31 == 0, isCancelled() { return .empty }
                var scoreValues = [
                    user.name,
                    user.remark ?? "",
                    user.nickname ?? "",
                    user.username ?? ""
                ]
                scoreValues.append(
                    contentsOf: searchPinyinVariants(user.name)
                )
                scoreValues.append(
                    contentsOf: searchPinyinVariants(user.remark ?? "")
                )
                contactEntries.append(
                    ContactEntry(
                        user: user,
                        fields: normalizedUserFields[user.id] ?? [],
                        scoreFields: searchNormalizedFields(scoreValues),
                        source: (user.source ?? "").trimmingCharacters(
                            in: .whitespacesAndNewlines
                        )
                    )
                )
            }
            if isCancelled() { return .empty }

            if isCancelled() { return .empty }
            let meName = me?.name
            var momentEntries: [MomentEntry] = []
            momentEntries.reserveCapacity(min(sourceMoments.count, 512))
            for (index, moment) in sourceMoments.enumerated() {
                if index & 63 == 0, isCancelled() { return .empty }
                let authorName = moment.author?.name
                    ?? (moment.mine == true ? meName : nil)
                let fields = [
                    moment.content ?? "",
                    moment.author?.name ?? "",
                    moment.author?.username ?? "",
                    moment.location ?? "",
                    searchInitial(moment.author?.name ?? "")
                ]
                momentEntries.append(MomentEntry(
                    moment: moment,
                    fields: searchNormalizedFields(fields),
                    post: SearchAllData.Post(
                        id: moment.id,
                        author: authorName,
                        content: moment.content,
                        images: moment.images,
                        createdAt: moment.createdAt
                    )
                ))
            }
            if isCancelled() { return .empty }

            if isCancelled() { return .empty }
            var officialEntries: [OfficialEntry] = []
            officialEntries.reserveCapacity(directory.count)
            for (index, account) in directory.enumerated() {
                if index & 31 == 0, isCancelled() { return .empty }
                let fields = [
                    account.title,
                    account.subtitle,
                    account.kind.rawValue
                ] + officialLabels
                officialEntries.append(
                    OfficialEntry(
                        account: account,
                        fields: searchNormalizedFields(fields)
                    )
                )
            }
            if isCancelled() { return .empty }

            var recent: [String: Date] = [:]
            for chat in sourceChats
            where chat.type != "group" && !chat.isOfficialConversation {
                let date = chat.listActivityDate
                guard date != .distantPast else { continue }
                for memberId in chat.memberIds ?? [] {
                    if let previous = recent[memberId], previous >= date {
                        continue
                    }
                    recent[memberId] = date
                }
            }
            if isCancelled() { return .empty }

            return SearchLocalIndex(
                chats: chatEntries,
                contacts: contactEntries,
                moments: momentEntries,
                officials: officialEntries,
                recentDates: recent,
                knownContactIDs: Set(sourceContacts.map(\.id)),
                knownGroupIDs: Set(
                    sourceChats.filter { $0.type == "group" }.map(\.id)
                )
            )
        }

        func results(
            query: String,
            scope: String,
            contactsOnly: Bool,
            selectedTag: String,
            selectedSource: String,
            addedWindow: ContactAddedWindow,
            recentWindow: ContactRecentChatWindow,
            isCancelled: () -> Bool = { false }
        ) -> SearchLocalResults {
            var output = SearchLocalResults()
            let tokens = searchTokens(query)
            guard !tokens.isEmpty else { return output }
            if isCancelled() { return output }
            let normalizedQuery = searchNormalize(query)

            if !contactsOnly {
                let includeChats = scope == "all"
                    || scope == "messages"
                    || scope == "groups"
                if includeChats {
                    let ranked = chats.filter {
                        !isCancelled()
                            && searchFieldsContain($0.fields, tokens: tokens)
                    }.map { entry -> (ChatEntry, Int) in
                        let score: Int
                        if entry.titleScore == normalizedQuery {
                            score = 100
                        } else if entry.titleScore.hasPrefix(normalizedQuery) {
                            score = 80
                        } else if entry.titleScore.contains(normalizedQuery) {
                            score = 60
                        } else if entry.previewScore.contains(normalizedQuery) {
                            score = 40
                        } else {
                            score = 20
                        }
                        return (entry, score)
                    }.sorted { left, right in
                        if left.1 != right.1 { return left.1 > right.1 }
                        return left.0.chat.id < right.0.chat.id
                    }.map { $0.0 }
                    if isCancelled() { return output }

                    if scope == "all" || scope == "messages" {
                        output.directChats = ranked.filter {
                            !$0.isGroup
                                && !$0.isAssistant
                                && ($0.chat.memberCount ?? 0) <= 2
                        }.prefix(Self.resultLimit).map(\.chat)
                    }
                    if scope == "all" || scope == "groups" {
                        output.groups = ranked.filter(\.isGroup)
                            .prefix(Self.resultLimit)
                            .map(\.chat)
                    }
                }
            }
            if isCancelled() { return output }

            if contactsOnly || scope == "all" || scope == "people" {
                let rankedContacts = contacts.filter {
                    !isCancelled()
                        && searchFieldsContain($0.fields, tokens: tokens)
                }.map { entry -> (ContactEntry, Int) in
                    var score = 30
                    for (index, value) in entry.scoreFields.enumerated() {
                        if value == normalizedQuery {
                            score = 120 - index * 5
                            break
                        }
                        if value.hasPrefix(normalizedQuery) {
                            score = 100 - index * 5
                            break
                        } else if value.contains(normalizedQuery) {
                            score = 80 - index * 5
                            break
                        }
                    }
                    return (entry, score)
                }.sorted { left, right in
                    if left.1 != right.1 { return left.1 > right.1 }
                    return left.0.user.id < right.0.user.id
                }.map { $0.0 }
                if isCancelled() { return output }

                let filtered = rankedContacts.filter { entry in
                    guard contactsOnly else { return true }
                    if !selectedTag.isEmpty,
                       !(entry.user.tags ?? []).contains(selectedTag) {
                        return false
                    }
                    if !selectedSource.isEmpty,
                       entry.source != selectedSource {
                        return false
                    }
                    if addedWindow != .any {
                        let date = TimeFmt.date(
                            entry.user.addedAt ?? ""
                        ) ?? TimeFmt.date(entry.user.createdAt ?? "")
                        if !addedWindow.contains(date) { return false }
                    }
                    if recentWindow != .any,
                       !recentWindow.contains(recentDates[entry.user.id]) {
                        return false
                    }
                    return true
                }
                output.contacts = filtered.prefix(Self.resultLimit)
                    .map(\.user)
            }
            if isCancelled() { return output }

            if !contactsOnly && (scope == "all" || scope == "official") {
                output.officialAccounts = officials.filter {
                    !isCancelled()
                        && searchFieldsContain($0.fields, tokens: tokens)
                }.prefix(Self.resultLimit).map(\.account)
            }
            if isCancelled() { return output }

            if !contactsOnly && (scope == "all" || scope == "moments") {
                var momentHits: [SearchAllData.Post] = []
                for entry in moments {
                    if isCancelled() { return output }
                    if searchFieldsContain(entry.fields, tokens: tokens) {
                        momentHits.append(entry.post)
                        if momentHits.count >= Self.resultLimit {
                            break
                        }
                    }
                }
                output.localMoments = momentHits
            }
            return output
        }

        private static func contactFields(_ user: User) -> [String] {
            var fields: [String] = [
                user.name,
                user.realName ?? "",
                user.nickname ?? "",
                user.username ?? "",
                user.remark ?? "",
                user.alias ?? "",
                user.bio ?? "",
                user.region ?? "",
                user.moodText ?? "",
                user.phone ?? "",
                user.source ?? ""
            ]
            fields.append(contentsOf: user.tags ?? [])
            for value in [
                user.name,
                user.realName ?? "",
                user.nickname ?? "",
                user.remark ?? "",
                user.alias ?? ""
            ] {
                fields.append(contentsOf: searchPinyinVariants(value))
            }
            return fields
        }
    }

    private var scopes: [(String, String, String)] {
        if contactsOnly {
            return [("people", "联系人", "person.crop.circle")]
        }
        return [
            ("all", "全部", "magnifyingglass"),
            ("messages", "聊天记录", "bubble.left.and.bubble.right"),
            ("people", "联系人", "person.crop.circle"),
            ("groups", "群聊", "person.2"),
            ("official", "公众号", "megaphone"),
            ("moments", "生活圈", "photo.on.rectangle.angled"),
            ("videos", "视频号", "play.rectangle")
        ]
    }

    private var effectiveScope: String {
        contactsOnly ? "people" : scope
    }

    private var key: String { q.trimmingCharacters(in: .whitespaces) }

    private var searchBrowserURL: URL {
        if let direct = URL(string: key),
           ["http", "https"].contains(direct.scheme?.lowercased() ?? "") {
            return direct
        }
        let query = key.addingPercentEncoding(
            withAllowedCharacters: .urlQueryAllowed
        ) ?? ""
        return URL(string: "https://www.baidu.com/s?wd=" + query)
            ?? URL(string: "https://www.baidu.com")!
    }

    private func chatTitle(_ c: Chat) -> String {
        if let t = c.title, !t.isEmpty { return t }
        if let peerId = (c.memberIds ?? []).first(where: { $0 != (app.me?.id ?? "") }),
           let u = app.contact(for: peerId) {
            return u.name
        }
        return Tr("聊天")
    }

    private func chatAvatar(_ c: Chat) -> String {
        if let a = c.avatar, !a.isEmpty { return a }
        if let peerId = (c.memberIds ?? []).first(where: { $0 != (app.me?.id ?? "") }),
           let u = app.contact(for: peerId) {
            return u.avatarPath
        }
        return ""
    }
    private var groups: [Chat] {
        localSearchResults.groups
    }
    private var directChats: [Chat] {
        localSearchResults.directChats
    }
    private var matchedTools: [OfficialTool] {
        guard !contactsOnly else { return [] }
        guard !key.isEmpty, effectiveScope == "all" else { return [] }
        return officialTools.filter {
            searchFieldsMatch([$0.title, $0.subtitle, $0.keywords], needle: key)
        }
    }
    private var matchedOfficialAccounts: [OfficialAccountState] {
        localSearchResults.officialAccounts
    }
    private var contacts: [User] {
        localSearchResults.contacts
    }
    private var remoteMessages: [SearchAllData.ChatHit] {
        guard !contactsOnly else { return [] }
        return remote?.messages ?? []
    }
    private var remotePeople: [SearchAllData.Person] {
        guard !contactsOnly else { return [] }
        let known: Set<String> = localIndex?.knownContactIDs ?? []
        return (remote?.people ?? []).filter { !known.contains($0.id) }
    }
    private var remoteGroups: [SearchAllData.Group] {
        guard !contactsOnly else { return [] }
        let known: Set<String> = localIndex?.knownGroupIDs ?? []
        return (remote?.groups ?? []).filter { !known.contains($0.id) }
    }
    private var remoteMoments: [SearchAllData.Post] {
        guard !contactsOnly else { return [] }
        return remote?.moments ?? []
    }
    private var remoteVideos: [SearchAllData.Video] {
        guard !contactsOnly else { return [] }
        return remote?.videos ?? []
    }
    private var localMomentHits: [SearchAllData.Post] {
        localSearchResults.localMoments
    }
    private var allMomentHits: [SearchAllData.Post] {
        var seen = Set<String>()
        return (localMomentHits + remoteMoments).filter {
            seen.insert($0.id).inserted
        }
    }
    private var hasResults: Bool {
        resultCount > 0
    }

    private func normalizedSearch(_ value: String) -> String {
        value.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                      locale: .current)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func searchFieldsMatch(_ fields: [String], needle: String) -> Bool {
        let tokens = normalizedSearch(needle)
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        guard !tokens.isEmpty else { return false }
        let normalizedFields = fields.map(normalizedSearch)
        return tokens.allSatisfy { token in
            normalizedFields.contains {
                searchTextContains($0, query: token)
            }
        }
    }

    private func isAssistantChat(_ chat: Chat) -> Bool {
        chat.bot != nil || chat.botRank != nil || !(chat.oaId ?? "").isEmpty || chat.oaDigest == true
    }

    var body: some View {
        xhsSearchBody
    }

    private var xhsCanvas: Color {
        contactsOnly ? Color.dyn(0xF2F2F7, 0x151517) : C.pageBg
    }

    private var xhsCard: Color {
        C.cardBg
    }

    private var xhsField: Color {
        C.chatRowBg
    }

    private var xhsRed: Color {
        Color(hex: 0x25D366)
    }

    private var holdToTalkIdleFill: Color {
        Color.dyn(0xFFFFFF, 0x000000)
    }

    private var xhsSearchBody: some View {
        NavigationStack {
            VStack(spacing: 0) {
                xhsSearchHeader
                if contactsOnly {
                    contactFilterBar
                }

                if key.isEmpty {
                    xhsIdleContent
                } else {
                    xhsResultsContent
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if kbHeight > 1 {
                    searchVoiceDock
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .background(xhsCanvas.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .overlay(alignment: .bottom) {
                GeometryReader { g in
                    if voiceBall, kbHeight > 1, !inputMethodChanging {
                        VoiceOrb(level: dictation.listening ? 0.55 : 0.16,
                                 diameter: 92,
                                 listening: dictation.listening,
                                 metalShader: false)
                            .position(x: g.size.width / 2,
                                      y: max(70, g.size.height - kbHeight - 62))
                            .transition(.opacity.combined(with: .scale(scale: 0.86)))
                            .onTapGesture {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                dictation.toggle { value in q = value }
                            }
                    }
                }
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .allowsHitTesting(
                    voiceBall && kbHeight > 1 && !inputMethodChanging
                )
                .animation(.easeOut(duration: 0.22), value: kbHeight)
            }
        }
        .onAppear {
            if contactsOnly { scope = "people" }
            history = SearchHistory.all
            scheduleInitialFocus()
        }
        .onChange(of: q) { _ in
            scheduleLocalSearch()
            scheduleRemoteSearch()
        }
        .onChange(of: scope) { _ in
            scheduleLocalSearch()
            scheduleRemoteSearch()
        }
        .onChange(of: contactFilterSignature) { _ in
            scheduleLocalSearch()
        }
        .task {
            if !contactsOnly {
                let initialAccountCount = officialAccounts.accounts.count
                rebuildLocalSearchIndex()
                await officialAccounts.refreshIfNeeded()
                if officialAccounts.accounts.count != initialAccountCount {
                    rebuildLocalSearchIndex()
                }
                if showsDiscovery {
                    await loadHot()
                }
            } else {
                if app.contacts.isEmpty {
                    await app.loadContacts()
                }
                await loadContactFilterOptions()
                contactRecentDates = contactRecentChatDates()
                rebuildLocalSearchIndex()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notice in
            guard let frame = notice.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            let height = max(0, UIScreen.main.bounds.height - frame.minY)
            if abs(height - kbHeight) > 0.5 {
                if voiceBall { beginInputMethodTransition() }
                withAnimation(.easeOut(duration: 0.22)) { kbHeight = height }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            if kbHeight != 0 {
                dictation.stop()
                withAnimation(.easeOut(duration: 0.22)) { kbHeight = 0 }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UITextInputMode.currentInputModeDidChangeNotification)) { _ in
            beginInputMethodTransition()
        }
        .onDisappear {
            focusTask?.cancel()
            focusTask = nil
            searchTask?.cancel()
            localSearchTask?.cancel()
            localIndexTask?.cancel()
            localIndexToken.cancel()
            localSearchToken.cancel()
            dictation.stop()
            voiceHolding = false
            voiceCancel = false
        }
        .sheet(item: $pickedUser) { user in
            NavigationView {
                ContactCardView(
                    user: user,
                    onOpenChat: { chat in
                        pickedUser = nil
                        onOpenChat?(chat)
                        dismiss()
                    },
                    onOpenMoments: { _ in
                        pickedUser = nil
                        showMoments = true
                    }
                )
                .environmentObject(app)
            }
        }
        .fullScreenCover(isPresented: $showMoments) {
            MomentsView().environmentObject(app)
        }
        .fullScreenCover(isPresented: $showChannels) {
            ChannelsView().environmentObject(app)
        }
        .fullScreenCover(isPresented: $showAI) {
            PluginsView().environmentObject(app)
        }
        .fullScreenCover(isPresented: $showBrowser) {
            SafariSheet(url: searchBrowserURL)
        }
        .fullScreenCover(isPresented: $showDrop) {
            FaceToFaceFileSheet(rows: [],
                                avatar: app.me?.avatarPath ?? "",
                                name: app.me?.name ?? "")
                .environmentObject(app)
        }
    }

    private var xhsSearchHeader: some View {
        HStack(spacing: 8) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(C.label)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("返回"))

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(C.subLabel)

                TextField(
                    Tr(contactsOnly ? "搜索联系人" : "搜索人、消息与官方工具"),
                    text: $q
                )
                    .font(systemTextFont(
                        17,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(C.label)
                    .focused($focused)
                    .submitLabel(.search)
                    .onSubmit { remember(key) }

                if !key.isEmpty {
                    Button { q = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(C.subLabel)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 40)
            .background(
                xhsField,
                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
            )

            Button(Tr("取消")) { dismiss() }
                .font(systemTextFont(
                    17,
                    .regular,
                    relativeTo: .body
                ))
                .foregroundStyle(C.label)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("取消"))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(xhsCanvas)
    }

    private var searchVoiceDock: some View {
        let idleWidth = min(178, max(156, L.width * 0.44))
        let listeningWidth = min(226, max(190, L.width * 0.55))
        let capsuleWidth = voiceCancel
            ? max(168, idleWidth - 8)
            : (voiceHolding ? listeningWidth : idleWidth)
        let level = dictation.listening ? dictation.level : 0
        let arcProgress: CGFloat = voiceHolding
            ? (
                voiceCancel
                    ? max(
                        0.16,
                        0.42 - Double(voiceCancelProgress) * 0.26
                    )
                    : min(0.96, 0.30 + level * 0.66)
            )
            : 0
        let arcTint = voiceCancel
            ? Color(hex: 0xE5484D)
            : xhsRed
        let listeningTint = GroupInviteVisual.accent
        let glassTint: Color
        if voiceCancel {
            glassTint = Color(hex: 0xE5484D).opacity(0.28)
        } else if voiceHolding {
            glassTint = listeningTint.opacity(0.26)
        } else {
            glassTint = holdToTalkIdleFill.opacity(
                scheme == .dark ? 0.36 : 0.68
            )
        }
        let label: String = voiceCancel
            ? Tr("松开取消")
            : (
                voiceHolding
                    ? (dictation.listening
                        ? Tr("松开搜索")
                        : Tr("正在聆听"))
                    : Tr("按住说话")
            )
        return ZStack {
            HStack(spacing: 8) {
                SearchVoiceEyes(
                    active: voiceHolding,
                    cancel: voiceCancel,
                    tint: xhsRed
                )

                if voiceHolding {
                    SearchVoiceWaveform(
                        level: level,
                        active: dictation.listening,
                        cancel: voiceCancel,
                        tint: voiceCancel
                            ? .white.opacity(0.94)
                            : .white
                    )
                    .transition(
                        .scale(scale: 0.58, anchor: .leading)
                            .combined(with: .opacity)
                    )
                }

                Text(label)
                    .font(systemTextFont(
                        15,
                        .semibold,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(
                        voiceHolding || voiceCancel ? .white : C.label
                    )
                    .lineLimit(1)
            }
            .frame(width: capsuleWidth, height: 46)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Capsule(style: .continuous)),
                    interactive: true,
                    showsEdge: true,
                    clear: voiceHolding || voiceCancel,
                    tint: glassTint
                )
            }
            .overlay(alignment: .top) {
                SearchVoiceHalfArcShape()
                    .trim(from: 0, to: arcProgress)
                    .stroke(
                        arcTint,
                        style: StrokeStyle(
                            lineWidth: 2.2,
                            lineCap: .round
                        )
                    )
                    .frame(
                        width: max(44, capsuleWidth - 38),
                        height: 12
                    )
                    .offset(y: -20)
                    .opacity(voiceHolding ? 1 : 0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .scaleEffect(
                voiceCancel
                    ? 0.965
                    : (voiceHolding ? 1.015 : 1)
            )
            .shadow(
                color: Color.black.opacity(
                    voiceHolding || voiceCancel ? 0.13 : 0.07
                ),
                radius: voiceHolding || voiceCancel ? 9 : 4,
                y: voiceHolding || voiceCancel ? 4 : 2
            )
            .contentShape(Capsule())
            .gesture(holdToTalkGesture)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(label)

            HStack(spacing: 0) {
                Button {
                    focused = true
                } label: {
                    Image(systemName: "keyboard")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(C.label.opacity(0.72))
                        .frame(width: 36, height: 36)
                        .background(
                            Circle().fill(xhsField.opacity(0.96))
                        )
                }
                .buttonStyle(.plain)
                .opacity(voiceHolding || voiceCancel ? 0.38 : 1)
                .allowsHitTesting(!(voiceHolding || voiceCancel))
                .accessibilityLabel(Tr("切换文字输入"))

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
        }
        .padding(.vertical, 7)
        .background(xhsCanvas)
        .animation(
            reduceMotion
                ? nil
                : .interactiveSpring(
                    response: 0.28,
                    dampingFraction: 0.72,
                    blendDuration: 0.03
                ),
                    value: voiceHolding
                )
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.14),
            value: voiceCancel
        )
    }

    private var holdToTalkGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                if !voiceHolding {
                    voiceStartQuery = q
                    voiceHolding = true
                    voiceCancel = false
                    UIImpactFeedbackGenerator(style: .medium)
                        .impactOccurred(intensity: 0.85)
                    dictation.start { value in
                        q = value
                    }
                }
                let lift = max(0, -value.translation.height)
                let nextProgress = min(1, lift / 84)
                if abs(nextProgress - voiceCancelProgress) > 0.015 {
                    withAnimation(.easeOut(duration: 0.10)) {
                        voiceCancelProgress = nextProgress
                    }
                }
                let shouldCancel = lift >= 64
                if shouldCancel != voiceCancel {
                    voiceCancel = shouldCancel
                    if shouldCancel {
                        UIImpactFeedbackGenerator(style: .rigid)
                            .impactOccurred(intensity: 0.72)
                    } else {
                        UISelectionFeedbackGenerator().selectionChanged()
                    }
                }
            }
            .onEnded { _ in
                dictation.stop()
                if voiceCancel {
                    q = voiceStartQuery
                    UIImpactFeedbackGenerator(style: .soft)
                        .impactOccurred(intensity: 0.6)
                } else {
                    remember(key)
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred(intensity: 0.72)
                    if !dictation.error.isEmpty {
                        app.show(dictation.error)
                    }
                }
                voiceHolding = false
                voiceCancel = false
                voiceCancelProgress = 0
            }
    }

    private var contactTags: [String] {
        contactTagOptions
    }

    private var contactSources: [String] {
        contactSourceOptions
    }

    private func contactAddedDate(_ user: User) -> Date? {
        TimeFmt.date(user.addedAt ?? "")
            ?? TimeFmt.date(user.createdAt ?? "")
    }

    private func contactRecentChatDates() -> [String: Date] {
        var result: [String: Date] = [:]
        for chat in app.chats
        where chat.type != "group" && !chat.isOfficialConversation {
            let date = chat.listActivityDate
            guard date != .distantPast else { continue }
            for memberId in chat.memberIds ?? [] {
                if let previous = result[memberId], previous >= date {
                    continue
                }
                result[memberId] = date
            }
        }
        return result
    }

    private func loadContactFilterOptions() async {
        let snapshot = app.contacts
        let options: (tags: [String], sources: [String])? =
            await Task.detached(priority: .utility) {
                let tags = Set(snapshot.flatMap { $0.tags ?? [] })
                    .filter {
                        !$0.trimmingCharacters(in: .whitespaces).isEmpty
                    }
                    .sorted {
                        $0.localizedStandardCompare($1) == .orderedAscending
                    }
                let sources = Set(snapshot.compactMap { user -> String? in
                    let value = (user.source ?? "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    return value.isEmpty ? nil : value
                })
                .sorted {
                    $0.localizedStandardCompare($1) == .orderedAscending
                }
                return (tags: tags, sources: sources)
            }.value
        guard !Task.isCancelled, let options else { return }
        contactTagOptions = options.tags
        contactSourceOptions = options.sources
    }

    private var contactFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                contactFilterMenu(
                    title: Tr("标签"),
                    value: selectedContactTag.isEmpty
                        ? Tr("全部")
                        : selectedContactTag,
                    active: !selectedContactTag.isEmpty
                ) {
                    Button {
                        selectedContactTag = ""
                    } label: {
                        contactFilterChoice(
                            Tr("全部标签"),
                            selected: selectedContactTag.isEmpty
                        )
                    }
                    if !contactTags.isEmpty {
                        Divider()
                        ForEach(contactTags, id: \.self) { tag in
                            Button {
                                selectedContactTag = tag
                            } label: {
                                contactFilterChoice(
                                    tag,
                                    selected: selectedContactTag == tag
                                )
                            }
                        }
                    }
                }

                contactFilterSeparator

                contactFilterMenu(
                    title: Tr("来源"),
                    value: selectedContactSource.isEmpty
                        ? Tr("全部")
                        : selectedContactSource,
                    active: !selectedContactSource.isEmpty
                ) {
                    Button {
                        selectedContactSource = ""
                    } label: {
                        contactFilterChoice(
                            Tr("全部来源"),
                            selected: selectedContactSource.isEmpty
                        )
                    }
                    if !contactSources.isEmpty {
                        Divider()
                        ForEach(contactSources, id: \.self) { source in
                            Button {
                                selectedContactSource = source
                            } label: {
                                contactFilterChoice(
                                    source,
                                    selected: selectedContactSource == source
                                )
                            }
                        }
                    }
                }

                contactFilterSeparator

                contactFilterMenu(
                    title: Tr("添加时间"),
                    value: Tr(contactAddedWindow.title),
                    active: contactAddedWindow != .any
                ) {
                    ForEach(ContactAddedWindow.allCases) { window in
                        Button {
                            contactAddedWindow = window
                        } label: {
                            contactFilterChoice(
                                Tr(window.title),
                                selected: contactAddedWindow == window
                            )
                        }
                    }
                }

                contactFilterSeparator

                contactFilterMenu(
                    title: Tr("最近聊天"),
                    value: Tr(contactRecentWindow.title),
                    active: contactRecentWindow != .any
                ) {
                    ForEach(ContactRecentChatWindow.allCases) { window in
                        Button {
                            contactRecentWindow = window
                        } label: {
                            contactFilterChoice(
                                Tr(window.title),
                                selected: contactRecentWindow == window
                            )
                        }
                    }
                }

                if hasContactFilters {
                    contactFilterSeparator
                    Button {
                        selectedContactTag = ""
                        selectedContactSource = ""
                        contactAddedWindow = .any
                        contactRecentWindow = .any
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(C.subLabel)
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("清除筛选"))
                }
            }
            .padding(.horizontal, 4)
            .frame(height: 38)
        }
        .frame(maxWidth: .infinity)
        .background(xhsCard)
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(C.hairline, lineWidth: 0.6)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
        .background(xhsCanvas)
    }

    private var contactFilterSeparator: some View {
        Rectangle()
            .fill(C.hairline)
            .frame(width: 0.5, height: 18)
    }

    private var hasContactFilters: Bool {
        !selectedContactTag.isEmpty
            || !selectedContactSource.isEmpty
            || contactAddedWindow != .any
            || contactRecentWindow != .any
    }

    private var contactFilterSignature: String {
        selectedContactTag + "|" + selectedContactSource + "|"
            + contactAddedWindow.rawValue + "|"
            + contactRecentWindow.rawValue
    }

    private func contactFilterMenu<Content: View>(
        title: String,
        value: String,
        active: Bool,
        @ViewBuilder content: () -> Content
    ) -> some View {
        Menu {
            content()
        } label: {
            HStack(spacing: 4) {
                Text(title)
                    .foregroundStyle(C.subLabel)
                if active {
                    Text(value)
                        .foregroundStyle(xhsRed)
                        .lineLimit(1)
                }
                Image(systemName: "chevron.down")
                    .font(.system(size: 7.5, weight: .bold))
                    .foregroundStyle(active ? xhsRed.opacity(0.72)
                                            : C.subLabel.opacity(0.60))
            }
            .font(pfStyled(size: 11.8, weight: .medium))
            .padding(.horizontal, 9)
            .frame(height: 34)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func contactFilterChoice(_ title: String,
                                     selected: Bool) -> some View {
        Label(
            title,
            systemImage: selected ? "checkmark" : "circle"
        )
    }

    private var xhsIdleContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                if contactsOnly {
                    VStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 32, weight: .light))
                            .foregroundStyle(C.subLabel)
                        Text(Tr("搜索通讯录联系人"))
                            .font(pfStyled(size: 16, weight: .semibold))
                            .foregroundStyle(C.label)
                        Text(Tr("仅搜索已添加的联系人"))
                            .font(pfStyled(size: 13))
                            .foregroundStyle(C.subLabel)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 54)
                }

                if !contactsOnly && !showsDiscovery && history.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 32, weight: .light))
                            .foregroundStyle(C.subLabel)
                        Text(Tr("搜索会话、联系人和内容"))
                            .font(pfStyled(size: 16, weight: .semibold))
                            .foregroundStyle(C.label)
                        Text(Tr("聊天记录、公众号和生活圈都可以直接搜到"))
                            .font(pfStyled(size: 13))
                            .foregroundStyle(C.subLabel)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 54)
                }

                if !history.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            xhsSectionTitle(Tr("最近搜索"))
                            Spacer()
                            Button {
                                SearchHistory.clear()
                                withAnimation(.easeOut(duration: 0.18)) { history = [] }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(C.subLabel)
                            }
                            .buttonStyle(.plain)
                        }

                        ChipFlow(spacing: 9, lineSpacing: 9) {
                            ForEach(history, id: \.self) { term in
                                xhsTermChip(term, symbol: "clock.arrow.circlepath")
                            }
                        }
                    }
                }

                if !contactsOnly && showsDiscovery && !hot.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        xhsSectionTitle(Tr("热门搜索"))
                        VStack(spacing: 0) {
                            ForEach(Array(hot.enumerated()), id: \.offset) { index, term in
                                Button {
                                    selectTerm(term)
                                } label: {
                                    HStack(spacing: 12) {
                                        Text("\(index + 1)")
                                            .font(pfStyled(size: 15, weight: .bold))
                                            .foregroundStyle(index < 3 ? xhsRed : C.subLabel)
                                            .frame(width: 24)
                                        Text(Tr(term))
                                            .font(pfStyled(size: 15.5, weight: .regular))
                                            .foregroundStyle(C.label)
                                        Spacer(minLength: 0)
                                        if index < 3 {
                                            Text("HOT")
                                                .font(pfStyled(size: 8.5, weight: .bold))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 6)
                                                .frame(height: 18)
                                                .background(Capsule().fill(xhsRed))
                                        }
                                    }
                                    .padding(.horizontal, 14)
                                    .frame(height: 48)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if index < hot.count - 1 {
                                    Rectangle()
                                        .fill(C.hairline)
                                        .frame(height: 0.5)
                                        .padding(.leading, 50)
                                }
                            }
                        }
                        .background(xhsCard)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }

                if !contactsOnly && showsDiscovery {
                    VStack(alignment: .leading, spacing: 10) {
                        xhsSectionTitle(Tr("灵感发现"))
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10),
                                           GridItem(.flexible(), spacing: 10)],
                                  spacing: 10) {
                            ForEach(officialTools) { tool in
                                xhsToolCard(tool)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 34)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var xhsResultsContent: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 8) {
                if !contactsOnly {
                    xhsScopeRow
                }

                if searchingRemote {
                    HStack(spacing: 10) {
                        ProgressView().tint(xhsRed)
                        Text(Tr("正在搜索全部聊天记录"))
                            .font(pfStyled(size: 13.5))
                            .foregroundStyle(C.subLabel)
                    }
                    .padding(.horizontal, 16)
                }

                if remoteFailed {
                    HStack(spacing: 10) {
                        Image(systemName: "wifi.exclamationmark")
                            .foregroundStyle(C.orange)
                        Text(hasResults ? Tr("在线结果暂不可用，先显示本机结果")
                                        : Tr("在线搜索暂不可用"))
                            .font(pfStyled(size: 13))
                            .foregroundStyle(C.subLabel)
                        Spacer(minLength: 0)
                        Button(Tr("重试")) { scheduleRemoteSearch() }
                            .font(pfStyled(size: 13, weight: .semibold))
                            .foregroundStyle(xhsRed)
                    }
                    .padding(.horizontal, 16)
                }

                if !directChats.isEmpty {
                    xhsResultSection(Tr("聊天"), count: directChats.count) {
                        ForEach(directChats) { chat in
                            xhsChatCard(chat, isGroup: false)
                        }
                    }
                }

                if !groups.isEmpty {
                    xhsResultSection(Tr("群聊"), count: groups.count) {
                        ForEach(groups) { chat in
                            xhsChatCard(chat, isGroup: true)
                        }
                    }
                }

                if !matchedOfficialAccounts.isEmpty {
                    xhsResultSection(
                        Tr("公众号"),
                        count: matchedOfficialAccounts.count
                    ) {
                        VStack(spacing: 0) {
                            ForEach(Array(matchedOfficialAccounts.enumerated()),
                                    id: \.element.id) { index, account in
                                xhsOfficialAccountRow(account)
                                if index < matchedOfficialAccounts.count - 1 {
                                    SearchResultDivider()
                                }
                            }
                        }
                    }
                }

                if !contacts.isEmpty {
                    xhsResultSection(Tr("联系人"), count: contacts.count) {
                        ForEach(contacts) { user in
                            xhsPersonCard(user)
                        }
                    }
                }

                if !remotePeople.isEmpty {
                    xhsResultSection(Tr("更多联系人"), count: remotePeople.count) {
                        ForEach(remotePeople) { person in
                            xhsRemotePersonCard(person)
                        }
                    }
                }

                if !remoteGroups.isEmpty {
                    xhsResultSection(Tr("更多群聊"), count: remoteGroups.count) {
                        ForEach(remoteGroups) { group in
                            xhsRemoteGroupCard(group)
                        }
                    }
                }

                if !remoteMessages.isEmpty {
                    xhsResultSection(Tr("聊天记录"), count: remoteMessages.count) {
                        VStack(spacing: 0) {
                            ForEach(remoteMessages) { hit in
                                xhsMessageCard(hit)
                            }
                        }
                    }
                }

                if !allMomentHits.isEmpty {
                    xhsResultSection(Tr("生活圈"), count: allMomentHits.count) {
                        ForEach(allMomentHits) { post in
                            xhsMomentCard(post)
                        }
                    }
                }

                if !remoteVideos.isEmpty {
                    xhsResultSection(Tr("视频号"), count: remoteVideos.count) {
                        ForEach(remoteVideos) { video in
                            xhsVideoCard(video)
                        }
                    }
                }

                if !matchedTools.isEmpty {
                    xhsResultSection(Tr("官方工具"), count: matchedTools.count) {
                        VStack(spacing: 0) {
                            ForEach(matchedTools) { tool in
                                xhsToolRow(tool)
                            }
                        }
                    }
                }

                if !searchingRemote && !hasResults && !remoteFailed {
                    VStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 28, weight: .light))
                            .foregroundStyle(C.subLabel)
                        Text(Tr("没有找到结果"))
                            .font(pfStyled(size: 16, weight: .semibold))
                            .foregroundStyle(C.label)
                        Text(Tr("换一个关键词试试"))
                            .font(pfStyled(size: 13))
                            .foregroundStyle(C.subLabel)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 70)
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 34)
        }
        .scrollDismissesKeyboard(.interactively)
    }


    private func xhsSectionTitle(_ title: String) -> some View {
        Text(title)
            .font(pfStyled(size: 13, weight: .semibold))
            .foregroundStyle(C.subLabel)
    }

    private func xhsTermChip(_ term: String, symbol: String) -> some View {
        Button {
            remember(term)
            q = term
        } label: {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(C.subLabel)
                Text(Tr(term))
                    .font(pfStyled(size: 13.5, weight: .regular))
                    .foregroundStyle(C.label)
            }
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(xhsCard, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func xhsToolCard(_ tool: OfficialTool) -> some View {
        Button {
            remember(key)
            switch tool.id {
            case "ai": showAI = true
            case "browser": showBrowser = true
            default: showDrop = true
            }
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                Image(systemName: tool.symbol)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(xhsRed)
                    .frame(width: 40, height: 40)
                    .background(xhsRed.opacity(0.10),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Text(tool.title)
                    .font(pfStyled(size: 15, weight: .semibold))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
                Text(Tr(tool.subtitle))
                    .font(pfStyled(size: 12, weight: .regular))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 124, alignment: .topLeading)
            .background(xhsCard, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func xhsOfficialAccountRow(
        _ account: OfficialAccountState
    ) -> some View {
        Button {
            openOfficialSearchResult(account)
        } label: {
            HStack(spacing: SearchResultMetrics.avatarGap) {
                Avatar(
                    path: account.avatar,
                    size: SearchResultMetrics.avatarSide,
                    radius: SearchResultMetrics.avatarSide / 2,
                    circle: true,
                    fallbackIcon: "megaphone.fill"
                )
                .overlay {
                    Circle().stroke(C.hairline.opacity(0.72),
                                    lineWidth: 0.6)
                }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(account.title)
                            .font(systemTextFont(17, .medium,
                                                 relativeTo: .headline))
                            .foregroundStyle(C.label)
                            .lineLimit(1)
                        OfficialMark()
                    }
                    Text(account.subtitle.isEmpty
                         ? officialKindLabel(account.kind)
                         : account.subtitle)
                        .font(systemTextFont(13, .regular,
                                             relativeTo: .footnote))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if !account.lifecycle.conversationVisible {
                    Text(Tr("已隐藏"))
                        .font(systemTextFont(11.5, .medium,
                                             relativeTo: .caption1))
                        .foregroundStyle(C.subLabel)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.62))
            }
            .padding(.horizontal, SearchResultMetrics.rowHorizontalPadding)
            .frame(minHeight: SearchResultMetrics.rowMinHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func officialKindLabel(_ kind: OfficialAccountKind) -> String {
        switch kind {
        case .systemTeam: return Tr("团队")
        case .announcements: return Tr("公告")
        case .pay: return Tr("支付")
        case .weather: return Tr("天气")
        case .service: return Tr("服务号")
        case .subscription: return Tr("订阅号")
        case .digest: return Tr("订阅号消息")
        case .bot: return Tr("官方助手")
        }
    }

    private func configuredOfficialTitle(_ key: String,
                                        _ fallback: String) -> String {
        let custom = UIConfig.text(key, "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? Tr(fallback) : custom
    }

    private func openOfficialSearchResult(
        _ account: OfficialAccountState
    ) {
        remember(key)
        guard let destination = officialAccounts.open(account) else {
            return
        }
        switch destination {
        case .chat(let chatId):
            if let chat = app.chats.first(where: { $0.id == chatId }) {
                if let onOpenChat {
                    onOpenChat(chat)
                    dismiss()
                } else {
                    officialChat = chat
                }
            } else {
                Task {
                    await app.loadChats()
                    if let chat = app.chats.first(where: {
                        $0.id == chatId
                    }) {
                        if let onOpenChat {
                            onOpenChat(chat)
                            dismiss()
                        } else {
                            officialChat = chat
                        }
                    }
                }
            }
        case .announcements:
            showOfficialNotice = true
        case .pay:
            showOfficialPay = true
        case .weather:
            showOfficialWeather = true
        case .officialAccount(let id):
            officialAccountId = id
            showOfficialAccount = true
        case .officialList:
            showOfficialDirectory = true
        }
    }

    private var xhsScopeRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 22) {
                ForEach(scopes, id: \.0) { item in
                    let selected = effectiveScope == item.0
                    Button {
                        scope = item.0
                    } label: {
                        VStack(spacing: 5) {
                            Text(Tr(item.1))
                                .font(pfStyled(
                                    size: 14.5,
                                    weight: selected ? .semibold : .regular
                                ))
                                .foregroundStyle(selected ? xhsRed : C.label)
                            Capsule(style: .continuous)
                                .fill(selected ? xhsRed : Color.clear)
                                .frame(width: 18, height: 2.5)
                        }
                        .frame(height: 38, alignment: .bottom)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(MenuPressStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 1)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(C.hairline.opacity(0.55))
                .frame(height: 0.5)
        }
    }

    private func xhsResultSection<Content: View>(
        _ title: String,
        count: Int,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        SearchResultSectionCard(title: title,
                                count: count,
                                content: content)
    }

    private func xhsToolRow(_ tool: OfficialTool) -> some View {
        Button {
            remember(key)
            switch tool.id {
            case "ai": showAI = true
            case "browser": showBrowser = true
            default: showDrop = true
            }
        } label: {
            HStack(spacing: SearchResultMetrics.avatarGap) {
                Image(systemName: tool.symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(xhsRed)
                    .frame(width: SearchResultMetrics.avatarSide,
                           height: SearchResultMetrics.avatarSide)
                    .background(xhsRed.opacity(0.10),
                                in: RoundedRectangle(cornerRadius: 12,
                                                     style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(tool.title)
                        .font(systemTextFont(
                            17,
                            .regular,
                            relativeTo: .body
                        ))
                        .foregroundStyle(C.label)
                    Text(Tr(tool.subtitle))
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(C.subLabel)
            }
            .padding(.horizontal, SearchResultMetrics.rowHorizontalPadding)
            .frame(minHeight: SearchResultMetrics.rowMinHeight)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { SearchResultDivider() }
        }
        .buttonStyle(.plain)
    }

    private func xhsChatCard(_ chat: Chat, isGroup: Bool) -> some View {
        Button {
            remember(key)
            onOpenChat?(chat)
            dismiss()
        } label: {
            HStack(spacing: SearchResultMetrics.avatarGap) {
                Avatar(path: chatAvatar(chat),
                       size: SearchResultMetrics.avatarSide,
                       radius: isGroup ? 13 : SearchResultMetrics.avatarSide / 2,
                       group: isGroup)

                VStack(alignment: .leading, spacing: 3) {
                    Text(chatTitle(chat))
                        .font(systemTextFont(
                            17,
                            .regular,
                            relativeTo: .body
                        ))
                        .foregroundStyle(C.label)
                        .lineLimit(1)

                    Text(chat.lastMessage?.preview?.isEmpty == false
                         ? chat.lastMessage?.preview ?? ""
                         : Tr("打开会话"))
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.70))
            }
            .padding(.horizontal, SearchResultMetrics.rowHorizontalPadding)
            .frame(minHeight: SearchResultMetrics.rowMinHeight)
            .overlay(alignment: .bottom) { SearchResultDivider() }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func xhsPersonCard(_ user: User) -> some View {
        let displayName = (user.remark ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let title = displayName.isEmpty ? user.name : displayName
        let tagLine = (user.tags ?? [])
            .prefix(2)
            .joined(separator: " · ")
        let sourceLine = (user.source ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let detail = contactsOnly
            ? (tagLine.isEmpty ? sourceLine : tagLine)
            : (user.username?.isEmpty == false
                ? "@\(user.username ?? "")"
                : Tr("联系人"))
        return Button {
            remember(key)
            openUser(user)
        } label: {
            HStack(spacing: SearchResultMetrics.avatarGap) {
                Avatar(path: user.avatarPath,
                       size: SearchResultMetrics.avatarSide,
                       radius: SearchResultMetrics.avatarSide / 2,
                       circle: true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .nicknameStyle(.contact)
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Text(detail.isEmpty ? Tr("联系人") : detail)
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if contactsOnly {
                    Text(contactRecentChatLabel(contactRecentDates[user.id]))
                        .font(systemTextFont(
                            13,
                            .regular,
                            relativeTo: .footnote
                        ))
                        .foregroundStyle(C.subLabel.opacity(0.74))
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.70))
            }
            .padding(.horizontal, SearchResultMetrics.rowHorizontalPadding)
            .frame(minHeight: SearchResultMetrics.rowMinHeight)
            .overlay(alignment: .bottom) { SearchResultDivider() }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func contactRecentChatLabel(_ date: Date?) -> String {
        guard let date else { return Tr("未聊天") }
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return TimeFmt.messageClock(date)
        }
        if calendar.isDate(date, equalTo: Date(), toGranularity: .year) {
            return TimeFmt.monthDay(date)
        }
        return TimeFmt.yearMonthDay(date)
    }

    private func xhsRemotePersonCard(_ person: SearchAllData.Person) -> some View {
        Button {
            remember(key)
            pickedUser = User(id: person.id)
        } label: {
            HStack(spacing: SearchResultMetrics.avatarGap) {
                Avatar(path: person.avatar ?? "",
                       size: SearchResultMetrics.avatarSide,
                       radius: SearchResultMetrics.avatarSide / 2,
                       circle: true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(person.name ?? Tr("联系人"))
                        .font(systemTextFont(
                            17,
                            .regular,
                            relativeTo: .body
                        ))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Text(person.username?.isEmpty == false ? "@\(person.username ?? "")" : Tr("联系人"))
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.70))
            }
            .padding(.horizontal, SearchResultMetrics.rowHorizontalPadding)
            .frame(minHeight: SearchResultMetrics.rowMinHeight)
            .overlay(alignment: .bottom) { SearchResultDivider() }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func xhsRemoteGroupCard(_ group: SearchAllData.Group) -> some View {
        Button {
            remember(key)
            openChat(id: group.id, isGroup: true)
        } label: {
            HStack(spacing: SearchResultMetrics.avatarGap) {
                Avatar(path: group.avatar ?? "",
                       size: SearchResultMetrics.avatarSide,
                       radius: 13,
                       group: true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(group.name ?? Tr("群聊"))
                        .font(systemTextFont(
                            17,
                            .regular,
                            relativeTo: .body
                        ))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Text("\(group.members ?? 0) " + Tr("人"))
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.subLabel)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.70))
            }
            .padding(.horizontal, SearchResultMetrics.rowHorizontalPadding)
            .frame(minHeight: SearchResultMetrics.rowMinHeight)
            .overlay(alignment: .bottom) { SearchResultDivider() }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func xhsMessageCard(_ hit: SearchAllData.ChatHit) -> some View {
        let localChat = app.chats.first(where: { $0.id == hit.chatId })
        let title = hit.chatTitle?.isEmpty == false
            ? hit.chatTitle ?? ""
            : (localChat.map(chatTitle) ?? Tr("聊天"))
        let avatar = localChat.map(chatAvatar) ?? ""

        return Button {
            remember(key)
            openChat(id: hit.chatId,
                     peerId: hit.peerId,
                     isGroup: hit.isGroup == true)
        } label: {
            HStack(alignment: .top, spacing: SearchResultMetrics.avatarGap) {
                Avatar(path: avatar,
                       size: SearchResultMetrics.avatarSide,
                       radius: hit.isGroup == true ? 13 : SearchResultMetrics.avatarSide / 2,
                       group: hit.isGroup == true)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(title)
                            .font(systemTextFont(
                                17,
                                .semibold,
                                relativeTo: .headline
                            ))
                            .foregroundStyle(C.label)
                            .lineLimit(1)
                        Spacer()
                        Text(compactSearchTime(hit.at))
                            .font(systemTextFont(
                                13,
                                .regular,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(C.subLabel)
                    }
                    Text(hit.text ?? "")
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(3)
                }
            }
            .padding(.horizontal, SearchResultMetrics.rowHorizontalPadding)
            .padding(.vertical, 10)
            .frame(minHeight: SearchResultMetrics.rowMinHeight)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { SearchResultDivider() }
        }
        .buttonStyle(.plain)
    }

    private func xhsMomentCard(_ post: SearchAllData.Post) -> some View {
        Button {
            remember(key)
            showMoments = true
        } label: {
            HStack(spacing: SearchResultMetrics.avatarGap) {
                Group {
                    if let image = post.images?.first, !image.isEmpty {
                        RemoteImage(path: image, mode: .fill, maxSide: 420)
                    } else {
                        LinearGradient(colors: [xhsRed.opacity(0.72), Color(hex: 0x7D2F3B)],
                                       startPoint: .topLeading,
                                       endPoint: .bottomTrailing)
                            .overlay {
                                Image(systemName: "photo.on.rectangle.angled")
                                    .font(.system(size: 18, weight: .light))
                                    .foregroundStyle(.white.opacity(0.78))
                            }
                    }
                }
                .frame(width: 58, height: 58)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(post.content ?? Tr("朋友圈"))
                        .font(systemTextFont(
                            17,
                            .regular,
                            relativeTo: .body
                        ))
                        .foregroundStyle(C.label)
                        .lineLimit(2)
                    Text(post.author ?? "")
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.66))
            }
            .padding(.horizontal, SearchResultMetrics.rowHorizontalPadding)
            .padding(.vertical, 8)
            .frame(minHeight: SearchResultMetrics.rowMinHeight)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { SearchResultDivider() }
        }
        .buttonStyle(.plain)
    }

    private func xhsVideoCard(_ video: SearchAllData.Video) -> some View {
        Button {
            remember(key)
            showChannels = true
        } label: {
            HStack(spacing: SearchResultMetrics.avatarGap) {
                Group {
                    if let cover = video.cover, !cover.isEmpty {
                        RemoteImage(path: cover, mode: .fill, maxSide: 420)
                    } else {
                        Color.black
                    }
                }
                .frame(width: 82, height: 54)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay {
                    Circle()
                        .fill(Color.black.opacity(0.42))
                        .frame(width: 24, height: 24)
                        .overlay {
                            Image(systemName: "play.fill")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .offset(x: 1)
                        }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(video.title ?? Tr("视频号"))
                        .font(systemTextFont(
                            17,
                            .regular,
                            relativeTo: .body
                        ))
                        .foregroundStyle(C.label)
                        .lineLimit(2)
                    Text(video.author ?? "")
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.66))
            }
            .padding(.horizontal, SearchResultMetrics.rowHorizontalPadding)
            .padding(.vertical, 8)
            .frame(minHeight: SearchResultMetrics.rowMinHeight)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { SearchResultDivider() }
        }
        .buttonStyle(.plain)
    }

    private var nativeSearchBody: some View {
        NavigationStack {
            List {
                if key.isEmpty {
                    if !history.isEmpty {
                        Section {
                            ForEach(history, id: \.self) { term in
                                Button {
                                    selectTerm(term)
                                } label: {
                                    Label(term, systemImage: "clock.arrow.circlepath")
                                        .font(.body)
                                        .foregroundStyle(C.label)
                                }
                            }
                        } header: {
                            HStack {
                                Text(Tr("最近搜索"))
                                Spacer()
                                Button(Tr("清除")) {
                                    SearchHistory.clear()
                                    history = []
                                }
                                .font(.caption)
                            }
                        }
                    }

                    if !hot.isEmpty {
                        Section(Tr("热门搜索")) {
                            ForEach(hot, id: \.self) { term in
                                Button {
                                    selectTerm(term)
                                } label: {
                                    Label(Tr(term), systemImage: "magnifyingglass")
                                        .font(.body)
                                        .foregroundStyle(C.label)
                                }
                            }
                        }
                    }

                    Section(Tr("快捷功能")) {
                        ForEach(officialTools) { tool in
                            nativeToolRow(tool)
                        }
                    }
                } else {
                    Section {
                        Picker(Tr("搜索范围"), selection: $scope) {
                            ForEach(scopes, id: \.0) { item in
                                Text(Tr(item.1)).tag(item.0)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    if searchingRemote {
                        Section {
                            HStack(spacing: 10) {
                                ProgressView()
                                Text(Tr("正在搜索全部聊天记录"))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    if !matchedTools.isEmpty {
                        Section(Tr("官方工具")) {
                            ForEach(matchedTools) { tool in
                                nativeToolRow(tool)
                            }
                        }
                    }

                    if !matchedOfficialAccounts.isEmpty {
                        Section(Tr("公众号")) {
                            ForEach(matchedOfficialAccounts) { account in
                                nativeOfficialAccountRow(account)
                            }
                        }
                    }

                    if !directChats.isEmpty {
                        Section(Tr("会话")) {
                            ForEach(directChats) { chat in
                                nativeChatRow(chat, isGroup: false)
                            }
                        }
                    }

                    if !groups.isEmpty {
                        Section(Tr("群聊")) {
                            ForEach(groups) { chat in
                                nativeChatRow(chat, isGroup: true)
                            }
                        }
                    }

                    if !contacts.isEmpty {
                        Section(Tr("联系人")) {
                            ForEach(contacts) { user in
                                nativeContactRow(user)
                            }
                        }
                    }

                    if !remoteMessages.isEmpty {
                        Section(Tr("消息命中")) {
                            ForEach(remoteMessages) { hit in
                                nativeMessageRow(hit)
                            }
                        }
                    }

                    if !remotePeople.isEmpty {
                        Section(Tr("更多联系人")) {
                            ForEach(remotePeople) { person in
                                nativeRemotePersonRow(person)
                            }
                        }
                    }

                    if !remoteGroups.isEmpty {
                        Section(Tr("更多群聊")) {
                            ForEach(remoteGroups) { group in
                                nativeRemoteGroupRow(group)
                            }
                        }
                    }

                    if !remoteMoments.isEmpty {
                        Section(Tr("朋友圈")) {
                            ForEach(remoteMoments) { post in
                                nativeMomentRow(post)
                            }
                        }
                    }

                    if !remoteVideos.isEmpty {
                        Section(Tr("视频号")) {
                            ForEach(remoteVideos) { video in
                                nativeVideoRow(video)
                            }
                        }
                    }

                    if !searchingRemote && !hasResults {
                        Section {
                            Text(Tr("没有找到结果"))
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(Tr("搜索"))
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $q,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: Tr("搜索人、消息与官方工具")
            )
            .compatibleSearchFocused($focused)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Tr("取消")) { dismiss() }
                }
            }
            .overlay(alignment: .bottom) {
                GeometryReader { g in
                    if voiceBall, kbHeight > 1, !inputMethodChanging {
                        VoiceOrb(level: dictation.listening ? 0.55 : 0.16,
                                 diameter: 92,
                                 listening: dictation.listening,
                                 metalShader: false)
                            .position(x: g.size.width / 2,
                                      y: max(70, g.size.height - kbHeight - 62))
                            .transition(.opacity.combined(with: .scale(scale: 0.86)))
                            .onTapGesture {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                dictation.toggle { value in q = value }
                            }
                    }
                }
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .allowsHitTesting(voiceBall && kbHeight > 1)
                .animation(.easeOut(duration: 0.22), value: kbHeight)
            }
            .onAppear {
                focused = true
                history = SearchHistory.all
            }
            .onChange(of: q) { _ in scheduleRemoteSearch() }
            .onChange(of: scope) { _ in scheduleRemoteSearch() }
            .task { await loadHot() }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notice in
                guard let frame = notice.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
                let height = max(0, UIScreen.main.bounds.height - frame.minY)
                if abs(height - kbHeight) > 0.5 {
                    if voiceBall { beginInputMethodTransition() }
                    withAnimation(.easeOut(duration: 0.22)) { kbHeight = height }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                if kbHeight != 0 {
                    dictation.stop()
                    withAnimation(.easeOut(duration: 0.22)) { kbHeight = 0 }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UITextInputMode.currentInputModeDidChangeNotification)) { _ in
                beginInputMethodTransition()
            }
            .onDisappear {
                searchTask?.cancel()
                dictation.stop()
            }
            .sheet(item: $pickedUser) { user in
                NavigationView {
                    ContactCardView(
                        user: user,
                        onOpenChat: { chat in
                            pickedUser = nil
                            onOpenChat?(chat)
                            dismiss()
                        },
                        onOpenMoments: { _ in
                            pickedUser = nil
                            showMoments = true
                        }
                    )
                    .environmentObject(app)
                }
            }
            .fullScreenCover(isPresented: $showMoments) {
                MomentsView().environmentObject(app)
            }
            .fullScreenCover(isPresented: $showChannels) {
                ChannelsView().environmentObject(app)
            }
            .fullScreenCover(isPresented: $showAI) {
                PluginsView().environmentObject(app)
            }
            .fullScreenCover(isPresented: $showBrowser) {
                SafariSheet(url: searchBrowserURL)
            }
            .fullScreenCover(isPresented: $showDrop) {
                FaceToFaceFileSheet(rows: [],
                                    avatar: app.me?.avatarPath ?? "",
                                    name: app.me?.name ?? "")
                    .environmentObject(app)
            }
            .navigationDestination(isPresented: $showOfficialAccount) {
                OfficialAccountPage(accountId: officialAccountId)
                    .environmentObject(app)
            }
            .navigationDestination(isPresented: $showOfficialNotice) {
                OfficialNoticeCenterView().environmentObject(app)
            }
            .navigationDestination(isPresented: $showOfficialDirectory) {
                OfficialAccountsView().environmentObject(app)
            }
            .navigationDestination(isPresented: $showOfficialPay) {
                PayOfficialView(
                    name: configuredOfficialTitle(
                        "payOfficialRowName", "星言支付"
                    ),
                    subtitle: configuredOfficialTitle(
                        "payOfficialRowSubtitle",
                        "收付款、账单与支付安全"
                    ),
                    avatar: UIConfig.text("payOfficialRowAvatar", "")
                )
                .environmentObject(app)
            }
            .navigationDestination(isPresented: $showOfficialWeather) {
                WeatherOfficialView(
                    name: configuredOfficialTitle(
                        "weatherRowName", "星言天气"
                    ),
                    subtitle: configuredOfficialTitle(
                        "weatherRowSubtitle",
                        "今日天气、温度与出行提醒"
                    ),
                    avatar: UIConfig.text("weatherRowAvatar", "")
                )
            }
            .fullScreenCover(item: $officialChat) { chat in
                NavigationStack {
                    DeferredChatView(chat: chat)
                        .environmentObject(app)
                }
            }
        }
    }

    private func selectTerm(_ term: String) {
        remember(term)
        q = term
    }

    private func nativeToolRow(_ tool: OfficialTool) -> some View {
        Button {
            remember(key)
            switch tool.id {
            case "ai": showAI = true
            case "browser": showBrowser = true
            default: showDrop = true
            }
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tool.title).font(.body).foregroundStyle(C.label)
                    Text(tool.subtitle).font(.caption).foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: tool.symbol).foregroundStyle(OrbitTheme.jade)
            }
        }
    }

    private func nativeOfficialAccountRow(
        _ account: OfficialAccountState
    ) -> some View {
        Button {
            openOfficialSearchResult(account)
        } label: {
            HStack(spacing: 12) {
                Avatar(
                    path: account.avatar,
                    size: 40,
                    radius: 20,
                    circle: true,
                    fallbackIcon: "megaphone.fill"
                )
                .overlay {
                    Circle().stroke(C.hairline.opacity(0.72),
                                    lineWidth: 0.6)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(account.title)
                        .font(.body)
                        .foregroundStyle(C.label)
                    Text(account.subtitle.isEmpty
                         ? officialKindLabel(account.kind)
                         : account.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func nativeChatRow(_ chat: Chat, isGroup: Bool) -> some View {
        Button {
            remember(key)
            onOpenChat?(chat)
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Avatar(path: chatAvatar(chat), size: 40, radius: 10)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(chatTitle(chat)).font(.body).foregroundStyle(C.label).lineLimit(1)
                    }
                    if let preview = chat.lastMessage?.preview, !preview.isEmpty {
                        Text(preview).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func nativeContactRow(_ user: User) -> some View {
        Button {
            remember(key)
            openUser(user)
        } label: {
            HStack(spacing: 12) {
                Avatar(path: user.avatarPath, size: 40, radius: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(user.name).nicknameStyle(.contact).foregroundStyle(C.label)
                    if let username = user.username, !username.isEmpty {
                        Text("@" + username)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func nativeMessageRow(_ hit: SearchAllData.ChatHit) -> some View {
        let localChat = app.chats.first(where: { $0.id == hit.chatId })
        let title = {
            if let value = hit.chatTitle, !value.isEmpty { return value }
            if let chat = localChat { return chatTitle(chat) }
            return Tr("聊天")
        }()
        let avatar = localChat.map { chatAvatar($0) } ?? ""
        return Button {
            remember(key)
            openChat(id: hit.chatId,
                     peerId: hit.peerId,
                     isGroup: hit.isGroup == true)
        } label: {
            HStack(spacing: 12) {
                Avatar(path: avatar, size: 40, radius: (hit.isGroup ?? false) ? 12 : 10)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.body)
                            .foregroundStyle(C.label)
                            .lineLimit(1)
                        if hit.isGroup == true {
                            Text(Tr("群"))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Text(compactSearchTime(hit.at))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    Text(hit.text ?? "")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
    }

    private func nativeRemotePersonRow(_ person: SearchAllData.Person) -> some View {
        Button {
            remember(key)
            pickedUser = User(id: person.id)
        } label: {
            HStack(spacing: 12) {
                Avatar(path: person.avatar ?? "", size: 40, radius: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(person.name ?? Tr("联系人"))
                        .font(.body)
                        .foregroundStyle(C.label)
                    if let username = person.username, !username.isEmpty {
                        Text("@" + username)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func nativeRemoteGroupRow(_ group: SearchAllData.Group) -> some View {
        Button {
            remember(key)
            openChat(id: group.id, isGroup: true)
        } label: {
            HStack(spacing: 12) {
                Avatar(path: group.avatar ?? "", size: 40, radius: 12)
                VStack(alignment: .leading, spacing: 2) {
                    Text(group.name ?? Tr("群聊"))
                        .font(.body)
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Text("\((group.members ?? 0)) " + Tr("人"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func nativeMomentRow(_ post: SearchAllData.Post) -> some View {
        Button {
            remember(key)
            showMoments = true
        } label: {
            HStack(spacing: 12) {
                Avatar(path: post.images?.first ?? "", size: 40, radius: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(post.author ?? Tr("朋友圈"))
                        .font(.body)
                        .foregroundStyle(C.label)
                    Text(post.content ?? "")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func nativeVideoRow(_ video: SearchAllData.Video) -> some View {
        Button {
            remember(key)
            showChannels = true
        } label: {
            HStack(spacing: 12) {
                Avatar(path: video.cover ?? "", size: 40, radius: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(video.title ?? Tr("视频号"))
                        .font(.body)
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Text(video.author ?? "")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func compactSearchTime(_ value: String?) -> String {
        guard let value, value.count >= 10 else { return "" }
        if value.count >= 16 {
            let day = value.prefix(10)
            let clock = value.dropFirst(11).prefix(5)
            return "\(day) \(clock)"
        }
        return String(value.prefix(10))
    }

    private func openChat(id: String,
                          peerId: String? = nil,
                          isGroup: Bool = false) {
        recordSearchHit(scope: isGroup ? "groups" : "messages", targetId: id)
        if let chat = app.chats.first(where: { $0.id == id }) {
            finishOpenChat(chat)
            return
        }
        Task { @MainActor in
            await app.loadChats()
            if let chat = app.chats.first(where: { $0.id == id }) {
                finishOpenChat(chat)
                return
            }
            if !isGroup,
               let peerId,
               !peerId.isEmpty,
               let chat = try? await API.shared.directChat(userId: peerId) {
                await app.prepareChatForExplicitOpen(chat)
                finishOpenChat(chat)
                return
            }
            if let result = try? await API.shared.messages(chatId: id, limit: 1),
               let chat = result.chat {
                await app.prepareChatForExplicitOpen(chat)
                finishOpenChat(chat)
                return
            }
            app.show(Tr("这个会话暂时打不开，请刷新后重试"))
        }
    }

    private func finishOpenChat(_ chat: Chat) {
        if let onOpenChat {
            onOpenChat(chat)
        } else {
            app.openChatViaList(chat)
        }
        dismiss()
    }

    private func openUser(_ user: User) {
        recordSearchHit(scope: "people", targetId: user.id)
        if let onOpenUser {
            onOpenUser(user)
            dismiss()
        } else {
            focused = false
            pickedUser = user
        }
    }

    private func recordSearchHit(scope: String, targetId: String) {
        let query = key
        guard !query.isEmpty, !targetId.isEmpty else { return }
        let event: [String: Any] = [
            "eventId": UUID().uuidString,
            "type": "click",
            "scope": scope,
            "targetId": targetId,
            "query": query,
            "at": ISO8601DateFormatter().string(from: Date())
        ]
        Task { await API.shared.searchEvents([event]) }
    }

    private func scheduleRemoteSearch() {
        searchTask?.cancel()
        let value = key
        if contactsOnly {
            remote = nil
            searchingRemote = false
            remoteFailed = false
            return
        }
        guard !value.isEmpty else {
            remote = nil
            searchingRemote = false
            remoteFailed = false
            return
        }
        let selectedScope = effectiveScope
        remote = nil
        remoteFailed = false
        searchingRemote = true
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 260_000_000)
            if Task.isCancelled { return }
            do {
                let result = try await API.shared.searchAll(value, scope: selectedScope)
                if Task.isCancelled { return }
                await MainActor.run {
                    remote = result
                    remoteFailed = false
                    searchingRemote = false
                }
            } catch {
                if Task.isCancelled { return }
                await MainActor.run {
                    remote = nil
                    remoteFailed = true
                    searchingRemote = false
                }
            }
        }
    }

    private func rebuildLocalSearchIndex() {
        localIndexTask?.cancel()
        localIndexToken.cancel()
        let token = SearchWorkToken()
        localIndexToken = token
        localIndexTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 30_000_000)
            if Task.isCancelled || token.isCancelled { return }
            let chatSnapshot = app.chats
            let contactSnapshot = app.contacts
            let momentSnapshot = app.moments
            let meSnapshot = app.me
            let directory = contactsOnly
                ? []
                : officialAccounts.directory(for: app.chats)
            let fallbackTitle = Tr("聊天")
            let officialLabels = [
                "公众号",
                "官方号",
                Tr("公众号"),
                Tr("官方号")
            ]
            let built = await Task.detached(priority: .userInitiated) {
                SearchLocalIndex.build(
                    chats: chatSnapshot,
                    contacts: contactSnapshot,
                    moments: momentSnapshot,
                    me: meSnapshot,
                    directory: directory,
                    fallbackChatTitle: fallbackTitle,
                    officialLabels: officialLabels,
                    isCancelled: { token.isCancelled }
                )
            }.value
            if Task.isCancelled || token.isCancelled { return }
            localIndex = built
            scheduleLocalSearch()
        }
    }

    private func scheduleLocalSearch() {
        localSearchTask?.cancel()
        localSearchToken.cancel()
        localSearchTask = nil
        guard !key.isEmpty else {
            localSearchResults = SearchLocalResults()
            return
        }
        guard let index = localIndex else {
            return
        }
        let query = key
        let selectedScope = effectiveScope
        let onlyContacts = contactsOnly
        let tag = selectedContactTag
        let source = selectedContactSource
        let added = contactAddedWindow
        let recent = contactRecentWindow
        let token = SearchWorkToken()
        localSearchToken = token
        localSearchTask = Task {
            try? await Task.sleep(nanoseconds: 45_000_000)
            if Task.isCancelled || token.isCancelled { return }
            let next = await Task.detached(priority: .userInitiated) {
                index.results(
                    query: query,
                    scope: selectedScope,
                    contactsOnly: onlyContacts,
                    selectedTag: tag,
                    selectedSource: source,
                    addedWindow: added,
                    recentWindow: recent,
                    isCancelled: { token.isCancelled }
                )
            }.value
            if Task.isCancelled || token.isCancelled { return }
            await MainActor.run {
                guard !token.isCancelled,
                      query == key,
                      selectedScope == effectiveScope else { return }
                localSearchResults = next
            }
        }
    }

    private func scheduleInitialFocus() {
        focusTask?.cancel()
        focusTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 90_000_000)
            guard !Task.isCancelled else { return }
            if !focused {
                focused = true
            }
        }
    }

    private var legacyBody: some View {
        ZStack(alignment: .bottom) {
        VStack(spacing: 0) {
            searchHeader
            searchField

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    if key.isEmpty {
                        scopeRow
                        if !history.isEmpty { historyBlock }
                        if !hot.isEmpty { suggestBlock }
                        idleHint
                    } else {
                        scopeRow
                        if !matchedTools.isEmpty { toolBlock }
                        if !directChats.isEmpty { sectionBlock(Tr("聊天记录"), directChats, isGroup: false) }
                        if !groups.isEmpty { sectionBlock(Tr("群聊"), groups, isGroup: true) }
                        if !contacts.isEmpty { contactBlock }
                        if directChats.isEmpty && groups.isEmpty && contacts.isEmpty
                            && matchedTools.isEmpty {
                            emptyResult
                        }
                    }
                    Color.clear.frame(height: 24)
                }
            }
            .background(Color.clear)
        }
        .background(OrbitTheme.canvas.ignoresSafeArea())
        .background(alignment: .top) {
            searchAura
                .ignoresSafeArea(edges: .top)
        }

        GeometryReader { g in
            if voiceBall, kbHeight > 1, !inputMethodChanging {
                VoiceOrb(level: dictation.listening ? 0.55 : 0.16,
                         diameter: 92,
                         listening: dictation.listening,
                         metalShader: false)
                    .position(x: g.size.width / 2,
                              y: max(70, g.size.height - kbHeight - 62))
                    .transition(.opacity.combined(with: .scale(scale: 0.86)))
                    .onTapGesture {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()

                        dictation.toggle { t in q = t }
                    }
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .allowsHitTesting(voiceBall && kbHeight > 1)
        .animation(.easeOut(duration: 0.22), value: kbHeight)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            focused = true
            history = SearchHistory.all
        }

        .task { await loadHot() }

        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { n in
            guard let f = n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            let h = max(0, UIScreen.main.bounds.height - f.minY)
            if abs(h - kbHeight) > 0.5 {
                if voiceBall { beginInputMethodTransition() }
                withAnimation(.easeOut(duration: 0.22)) { kbHeight = h }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            if kbHeight != 0 {
                dictation.stop()
                withAnimation(.easeOut(duration: 0.22)) { kbHeight = 0 }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UITextInputMode.currentInputModeDidChangeNotification)) { _ in
            beginInputMethodTransition()
        }
        .onDisappear { dictation.stop() }
        .fullScreenCover(isPresented: $showAI) {
            PluginsView().environmentObject(app)
        }
        .fullScreenCover(isPresented: $showBrowser) {
            SafariSheet(url: searchBrowserURL)
        }
        .fullScreenCover(isPresented: $showDrop) {
            FaceToFaceFileSheet(rows: [],
                                avatar: app.me?.avatarPath ?? "",
                                name: app.me?.name ?? "")
                .environmentObject(app)
        }
    }

    private var searchHeader: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(OrbitTheme.ink)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(OrbitTheme.field))
                    .overlay(Circle().stroke(OrbitTheme.divider, lineWidth: 0.7))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(Tr("星轨搜索"))
                    .font(pfStyled(size: 20, weight: .semibold))
                    .foregroundStyle(OrbitTheme.ink)
                Text(Tr("人脉、消息与官方工具，一次找到"))
                    .font(pfStyled(size: 11.5, weight: .medium))
                    .foregroundStyle(OrbitTheme.secondary)
            }
            Spacer(minLength: 8)
            if !key.isEmpty {
                Text("\(resultCount)")
                    .font(pfStyled(size: 11, weight: .bold))
                    .foregroundStyle(OrbitTheme.jade)
                    .padding(.horizontal, 9)
                    .frame(height: 24)
                    .background(Capsule().fill(OrbitTheme.jadeSoft))
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, 10)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(OrbitTheme.jade)
            TextField(Tr("搜索人、消息与官方工具"), text: $q)
                .font(.system(size: 15))
                .foregroundStyle(OrbitTheme.ink)
                .focused($focused)
                .submitLabel(.search)
                .onSubmit { remember(key) }
            if !key.isEmpty {
                Button { q = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(OrbitTheme.tertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background {
            GlassBackground(shape: RoundedRectangle(cornerRadius: 16, style: .continuous),
                            opacity: 0.78,
                            edgeAlpha: 0.42,
                            shadow: true,
                            seed: 0.31,
                            native: true,
                            tint: OrbitTheme.jadeSoft.opacity(0.34))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(OrbitTheme.jade.opacity(focused ? 0.58 : 0.24), lineWidth: 1)
        }
        .padding(.horizontal, 12)
        .animation(.easeOut(duration: 0.18), value: focused)
    }

    private var searchAura: some View {
        ZStack(alignment: .topTrailing) {
            LinearGradient(colors: [OrbitTheme.jade.opacity(0.15), Color.clear],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 190)
            Circle()
                .stroke(OrbitTheme.jade.opacity(0.12), lineWidth: 0.8)
                .frame(width: 250, height: 250)
                .offset(x: 108, y: -142)
            Circle()
                .stroke(OrbitTheme.gold.opacity(0.10), lineWidth: 0.7)
                .frame(width: 168, height: 168)
                .offset(x: 148, y: -112)
            Circle()
                .fill(OrbitTheme.gold)
                .frame(width: 4, height: 4)
                .offset(x: -98, y: 94)
        }
        .allowsHitTesting(false)
    }

    private var resultCount: Int {
        matchedTools.count
            + matchedOfficialAccounts.count
            + directChats.count
            + groups.count
            + contacts.count
            + remoteMessages.count
            + remotePeople.count
            + remoteGroups.count
            + allMomentHits.count
            + remoteVideos.count
    }

    private var idleHint: some View {
        StarOrbitCard {
            VStack(spacing: 10) {
                StarOrbitIconBadge(symbol: "sparkles", accent: OrbitTheme.jade, size: 48)
                Text(Tr("从一个关键词进入你的星轨"))
                    .font(pfStyled(size: 16, weight: .semibold))
                    .foregroundStyle(OrbitTheme.ink)
                Text(Tr("可以搜会话、联系人、群聊，也能直达小星 AI、浏览器和文件快传。"))
                    .font(pfStyled(size: 12.5))
                    .foregroundStyle(OrbitTheme.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.vertical, 26)
        }
        .padding(.horizontal, 12)
        .padding(.top, 16)
    }

    private var emptyResult: some View {
        StarOrbitCard {
            VStack(spacing: 9) {
                StarOrbitIconBadge(symbol: "moon.stars", accent: OrbitTheme.gold, size: 48)
                Text(Tr("这条星轨上暂时没有结果"))
                    .font(pfStyled(size: 16, weight: .semibold))
                    .foregroundStyle(OrbitTheme.ink)
                Text("「\(key)」")
                    .font(pfStyled(size: 12.5))
                    .foregroundStyle(OrbitTheme.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
        }
        .padding(.horizontal, 12)
        .padding(.top, 16)
    }

    private var toolBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            OrbitSectionLabel(text: Tr("官方工具"), count: matchedTools.count)
                .padding(.horizontal, 16)
            StarOrbitCard {
                VStack(spacing: 0) {
                    ForEach(Array(matchedTools.enumerated()), id: \.element.id) { index, tool in
                        Button {
                            remember(key)
                            switch tool.id {
                            case "ai": showAI = true
                            case "browser": showBrowser = true
                            default: showDrop = true
                            }
                        } label: {
                            HStack(spacing: 12) {
                                StarOrbitIconBadge(symbol: tool.symbol,
                                                   accent: OrbitTheme.jade,
                                                   size: 40)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(tool.title)
                                        .font(pfStyled(size: 16, weight: .semibold))
                                        .foregroundStyle(OrbitTheme.ink)
                                    Text(tool.subtitle)
                                        .font(pfStyled(size: 12.5))
                                        .foregroundStyle(OrbitTheme.secondary)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(OrbitTheme.tertiary)
                            }
                            .padding(.horizontal, 14).frame(height: 66)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if index < matchedTools.count - 1 {
                            Rectangle().fill(OrbitTheme.divider)
                                .frame(height: 0.7).padding(.leading, 66)
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
        }
        .padding(.top, 12)
    }

    private func beginInputMethodTransition() {
        guard voiceBall else { return }
        // 文字/表情/手写键盘都会重建键盘视图，先卸载 Metal 球再恢复。
        dictation.stop()
        inputMethodChanging = true
        inputMethodChangeToken += 1
        let token = inputMethodChangeToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            if token == inputMethodChangeToken { inputMethodChanging = false }
        }
    }

    private var scopeRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(scopes, id: \.0) { s in
                    let on = (scope == s.0)
                    Button { scope = s.0 } label: {
                        HStack(spacing: 6) {
                            Image(systemName: s.2).font(.system(size: 12, weight: .medium))
                            Text(Tr(s.1)).font(pfStyled(size: 12.5, weight: .medium))
                        }
                        .foregroundStyle(on ? AnyShapeStyle(Color.white)
                                            : AnyShapeStyle(OrbitTheme.secondary))
                        .padding(.horizontal, 13).frame(height: 33)
                        .background {
                            Capsule().fill(on
                                ? AnyShapeStyle(LinearGradient(
                                    colors: [OrbitTheme.jadeDeep, OrbitTheme.jade],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing))
                                : AnyShapeStyle(OrbitTheme.field))
                        }
                        .overlay {
                            Capsule().stroke(on ? Color.clear : OrbitTheme.divider,
                                             lineWidth: 0.7)
                        }
                        .shadow(color: on ? OrbitTheme.jade.opacity(0.18) : .clear,
                                radius: 7, y: 3)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
    }

    private var historyBlock: some View {
        let visibleHistory = historyExpanded
            ? history
            : Array(history.prefix(8))
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                OrbitSectionLabel(text: Tr("最近搜索"))
                Spacer(minLength: 0)
                if history.count > 8 {
                    Button {
                        withAnimation(.easeOut(duration: 0.20)) {
                            historyExpanded.toggle()
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Text(historyExpanded ? Tr("收起") : Tr("展开"))
                            Image(systemName: historyExpanded
                                  ? "chevron.up" : "chevron.down")
                                .font(.system(size: 9, weight: .bold))
                        }
                        .font(pfStyled(size: 11.5, weight: .medium))
                        .foregroundStyle(OrbitTheme.secondary)
                        .padding(.horizontal, 8)
                        .frame(height: 26)
                        .background(
                            OrbitTheme.field,
                            in: Capsule(style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(
                        historyExpanded ? Tr("收起最近搜索")
                                        : Tr("展开最近搜索")
                    )
                }
                Button {
                    SearchHistory.clear()
                    withAnimation(.easeOut(duration: 0.18)) {
                        history = []
                        historyExpanded = false
                    }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(OrbitTheme.tertiary)
                        .frame(width: 26, height: 26)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            StarOrbitCard {
                ChipFlow(spacing: 9, lineSpacing: 9) {
                    ForEach(visibleHistory, id: \.self) { r in
                        chip(r, icon: "clock.arrow.circlepath") {
                            remember(r)
                            q = r
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
            }
            .padding(.horizontal, 12)
        }
        .padding(.top, 12)
    }

    private var suggestBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            OrbitSectionLabel(text: Tr("猜你想搜"), count: hot.count)
                .padding(.horizontal, 16)
            StarOrbitCard {
                ChipFlow(spacing: 9, lineSpacing: 9) {
                    ForEach(hot, id: \.self) { w in
                        chip(w) {
                            remember(w)
                            q = w
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
            }
            .padding(.horizontal, 12)
        }
        .padding(.top, 12)
    }

    private func chip(_ text: String, icon: String? = nil, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack(spacing: 5) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(OrbitTheme.tertiary)
                }
                Text(Tr(text))
                    .font(pfStyled(size: 13.5, weight: .medium))
                    .foregroundStyle(OrbitTheme.ink)
                    .lineLimit(1)
            }
            .padding(.horizontal, 13)
            .frame(height: 34)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(OrbitTheme.fieldRaised))
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(OrbitTheme.divider, lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }

    private func sectionBlock(_ title: String, _ list: [Chat], isGroup: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            OrbitSectionLabel(text: title, count: list.count)
                .padding(.horizontal, 16)
            StarOrbitCard {
                VStack(spacing: 0) {
                    ForEach(Array(list.enumerated()), id: \.element.id) { index, c in
                        Button {
                            remember(key)
                            onOpenChat?(c)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Avatar(path: chatAvatar(c), size: 42, radius: isGroup ? 12 : 11)
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(chatTitle(c))
                                            .font(pfStyled(size: 15.5, weight: .semibold))
                                            .foregroundStyle(OrbitTheme.ink)
                                            .lineLimit(1)
                                        if isAssistantChat(c) {
                                            Text(Tr("助手"))
                                                .font(pfStyled(size: 9.5, weight: .semibold))
                                                .foregroundStyle(OrbitTheme.jade)
                                                .padding(.horizontal, 6)
                                                .frame(height: 17)
                                                .background(Capsule().fill(OrbitTheme.jadeSoft))
                                        }
                                    }
                                    if let p = c.lastMessage?.preview, !p.isEmpty {
                                        Text(p)
                                            .font(pfStyled(size: 12.5))
                                            .foregroundStyle(OrbitTheme.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(OrbitTheme.tertiary)
                            }
                            .padding(.horizontal, 14).frame(height: 64)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if index < list.count - 1 {
                            Rectangle().fill(OrbitTheme.divider)
                                .frame(height: 0.7).padding(.leading, 68)
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
        }
        .padding(.top, 12)
    }

    private var contactBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            OrbitSectionLabel(text: Tr("联系人"), count: contacts.count)
                .padding(.horizontal, 16)
            StarOrbitCard {
                VStack(spacing: 0) {
                    ForEach(Array(contacts.enumerated()), id: \.element.id) { index, u in
                        Button {
                            remember(key)
                            onOpenUser?(u)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Avatar(path: u.avatarPath, size: 42, radius: 12)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(u.name)
                                        .nicknameStyle(.identity)
                                        .foregroundStyle(OrbitTheme.ink)
                                    if let username = u.username, !username.isEmpty {
                                        Text("@" + username)
                                            .font(pfStyled(size: 12))
                                            .foregroundStyle(OrbitTheme.secondary)
                                    }
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(OrbitTheme.tertiary)
                            }
                            .padding(.horizontal, 14).frame(height: 64)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if index < contacts.count - 1 {
                            Rectangle().fill(OrbitTheme.divider)
                                .frame(height: 0.7).padding(.leading, 68)
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
        }
        .padding(.top, 12)
    }

    private func remember(_ text: String) {
        SearchHistory.add(text)
        history = SearchHistory.all
    }

    private func loadHot() async {
        if let words = try? await API.shared.searchHot(), !words.isEmpty {
            SearchSuggest.remote = words
            hot = SearchSuggest.shown
        }
    }
}

private struct CompatibleSearchFocused: ViewModifier {
    let focused: FocusState<Bool>.Binding

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.searchFocused(focused)
        } else {
            content
        }
    }
}

private extension View {
    func compatibleSearchFocused(_ focused: FocusState<Bool>.Binding) -> some View {
        modifier(CompatibleSearchFocused(focused: focused))
    }
}

struct ChipFlow: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, lineH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > 0, x + sz.width > maxW { x = 0; y += lineH + lineSpacing; lineH = 0 }
            x += sz.width + spacing
            lineH = max(lineH, sz.height)
        }
        return CGSize(width: maxW, height: y + lineH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, lineH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x > bounds.minX, x + sz.width > bounds.maxX {
                x = bounds.minX; y += lineH + lineSpacing; lineH = 0
            }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing
            lineH = max(lineH, sz.height)
        }
    }
}
