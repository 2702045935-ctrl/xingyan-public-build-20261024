import SwiftUI
import UIKit

struct ChatRecordEntry: Codable, Hashable, Identifiable {
    var id: String
    var senderId: String
    var senderName: String
    var senderAvatar: String
    var kind: String
    var content: String
    var createdAt: String

    enum CodingKeys: String, CodingKey {
        case id, senderId, senderName, senderAvatar
        case kind, content, createdAt
    }

    init(id: String,
         senderId: String,
         senderName: String,
         senderAvatar: String,
         kind: String,
         content: String,
         createdAt: String) {
        self.id = id
        self.senderId = senderId
        self.senderName = senderName
        self.senderAvatar = senderAvatar
        self.kind = kind
        self.content = content
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id))
            ?? UUID().uuidString.lowercased()
        senderId = (try? c.decodeIfPresent(String.self, forKey: .senderId))
            ?? ""
        senderName = (try? c.decodeIfPresent(String.self, forKey: .senderName))
            ?? Tr("消息")
        senderAvatar = (try? c.decodeIfPresent(String.self, forKey: .senderAvatar))
            ?? ""
        kind = (try? c.decodeIfPresent(String.self, forKey: .kind))
            ?? "text"
        content = Self.decodeContent(from: c)
        createdAt = (try? c.decodeIfPresent(String.self, forKey: .createdAt))
            ?? TimeFmt.isoFrac.string(from: Date())
    }

    private static func decodeContent(
        from container: KeyedDecodingContainer<CodingKeys>
    ) -> String {
        if let text = try? container.decodeIfPresent(String.self, forKey: .content) {
            return text ?? ""
        }
        if let object = try? container.decodeIfPresent(AnyJSON.self,
                                                       forKey: .content),
           let data = try? JSONEncoder().encode(object),
           let text = String(data: data, encoding: .utf8) {
            return text
        }
        return ""
    }
}

struct ChatRecordSnapshot: Codable, Hashable, Identifiable {
    var id: String
    var version: Int
    var title: String
    var sourceName: String
    var createdAt: String
    var records: [ChatRecordEntry]

    init(id: String = UUID().uuidString.lowercased(),
         title: String,
         sourceName: String,
         createdAt: String = TimeFmt.isoFrac.string(from: Date()),
         records: [ChatRecordEntry]) {
        self.id = id
        self.version = 2
        self.title = title
        self.sourceName = sourceName
        self.createdAt = createdAt
        self.records = records
    }

    init?(json: String) {
        guard let repaired = Self.repair(json),
              let data = repaired.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(
                ChatRecordSnapshot.self,
                from: data
              ),
              !decoded.records.isEmpty else {
            return nil
        }
        self = decoded
    }

    static func compatible(kind: String,
                           content: String) -> ChatRecordSnapshot? {
        let normalizedKind = kind.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).lowercased()
        let raw = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return nil }
        guard normalizedKind == "chat_record"
                || Self.looksLikeSerializedRecord(raw) else {
            return nil
        }
        return ChatRecordSnapshot(json: raw)
    }

    private static func looksLikeSerializedRecord(_ raw: String) -> Bool {
        guard raw.hasPrefix("{") || raw.hasPrefix("\"") else { return false }
        return raw.contains("\"records\"")
            || raw.contains("\\\"records\\\"")
            || raw.contains("\"snapshot\"")
            || raw.contains("\\\"snapshot\\\"")
    }

    private enum CodingKeys: String, CodingKey {
        case id, version, title, sourceName, createdAt, records
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decodeIfPresent(String.self, forKey: .id))
            ?? UUID().uuidString.lowercased()
        version = (try? c.decodeIfPresent(Int.self, forKey: .version)) ?? 1
        title = (try? c.decodeIfPresent(String.self, forKey: .title))
            ?? Tr("聊天记录")
        sourceName = (try? c.decodeIfPresent(String.self, forKey: .sourceName))
            ?? ""
        createdAt = (try? c.decodeIfPresent(String.self, forKey: .createdAt))
            ?? TimeFmt.isoFrac.string(from: Date())
        records = (try? c.decodeIfPresent([ChatRecordEntry].self,
                                          forKey: .records)) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(version, forKey: .version)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(sourceName, forKey: .sourceName)
        try c.encode(createdAt, forKey: .createdAt)
        try c.encode(records, forKey: .records)
    }

    var jsonString: String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(self) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    var previewLines: [String] {
        records.prefix(3).map {
            "\($0.senderName): \(Self.preview(for: $0))"
        }
    }

    static func preview(for record: ChatRecordEntry) -> String {
        MessagePreviewCatalog.preview(
            kind: record.kind,
            content: record.content,
            fallback: record.content,
            limit: 42
        )
    }

    static func kindLabel(_ kind: String) -> String {
        switch kind.lowercased() {
        case "text": return Tr("文本")
        case "image", "images": return Tr("图片")
        case "handwriting": return Tr("手写")
        case "video": return Tr("视频")
        case "livephoto": return Tr("实况")
        case "audio": return Tr("语音")
        case "file": return Tr("文件")
        case "location": return Tr("位置")
        case "link": return Tr("链接")
        case "card": return Tr("名片")
        case "music": return Tr("音乐")
        case "miniapp", "mini", "app": return Tr("小程序")
        case "mall": return Tr("商品")
        case "announce": return Tr("群公告")
        case "oa": return Tr("文章")
        case "sysnotice": return Tr("通知")
        case "note": return Tr("笔记")
        case "chat_record": return Tr("聊天记录")
        case "transfer": return Tr("转账")
        case "redpacket": return Tr("红包")
        case "gift": return Tr("礼物")
        case "call", "voicecall", "videocall": return Tr("通话")
        case "system": return Tr("系统消息")
        case "pat": return Tr("拍一拍")
        case "sticker", "emoji": return Tr("表情")
        default: return kind.isEmpty ? Tr("消息") : kind
        }
    }

    private static func plainPreview(_ raw: String, limit: Int) -> String {
        let clean = raw
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return "" }
        if (clean.hasPrefix("{") || clean.hasPrefix("[")),
           let data = clean.data(using: .utf8),
           (try? JSONSerialization.jsonObject(with: data)) != nil {
            return Tr("[消息]")
        }
        return String(clean.prefix(limit))
    }

    private static func objectText(_ raw: String,
                                   keys: [String]) -> String {
        guard let data = raw.data(using: .utf8) else { return "" }
        if let decoded = try? JSONDecoder().decode(String.self, from: data),
           decoded != raw {
            return objectText(decoded, keys: keys)
        }
        guard let object = (try? JSONSerialization.jsonObject(with: data))
                as? [String: Any] else {
            return plainPreview(raw, limit: 42)
        }
        for key in keys {
            guard let value = object[key] as? String else { continue }
            let clean = value.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            if !clean.isEmpty { return String(clean.prefix(42)) }
        }
        return ""
    }

    static func normalizedRecord(kind: String, content: String) -> (String, String) {
        let k = kind.isEmpty ? "text" : kind.lowercased()
        if ["text", "image", "images", "file", "video", "livephoto",
            "audio", "location", "link", "card", "music", "miniapp",
            "note", "mall", "announce", "oa", "sysnotice", "handwriting"]
            .contains(k) {
            return (k, content)
        }
        if k == "chat_record",
           let nested = ChatRecordSnapshot(json: content) {
            return ("text", "[\(Tr("聊天记录"))] \(nested.title)")
        }
        if ["sticker", "emoji"].contains(k) {
            return ("text", Tr("[表情]"))
        }
        let entry = ChatRecordEntry(
            id: "", senderId: "", senderName: "", senderAvatar: "",
            kind: k, content: content, createdAt: ""
        )
        let readable = preview(for: entry)
        return ("text", readable.isEmpty
            ? "[" + kindLabel(k) + "]" : readable)
    }

    static func recoverTitle(_ raw: String) -> String? {
        guard let data = raw.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any],
              let title = object["title"] as? String,
              !title.isEmpty else { return nil }
        return title
    }

    private static func repair(_ raw: String) -> String? {
        guard let data = raw.data(using: .utf8) else { return nil }
        if let text = try? JSONDecoder().decode(String.self, from: data) {
            return repair(text)
        }
        guard var root = (try? JSONSerialization.jsonObject(with: data))
            as? [String: Any] else { return nil }
        if let wrapped = root["snapshot"] as? String {
            return repair(wrapped)
        }
        if root["version"] == nil { root["version"] = 1 }
        if root["id"] == nil { root["id"] = UUID().uuidString.lowercased() }
        if root["title"] == nil { root["title"] = Tr("聊天记录") }
        if root["sourceName"] == nil { root["sourceName"] = "" }
        if root["createdAt"] == nil {
            root["createdAt"] = TimeFmt.isoFrac.string(from: Date())
        }
        let rows = (root["records"] as? [[String: Any]]) ?? []
        root["records"] = rows.enumerated().map { index, source in
            var row = source
            if row["id"] == nil {
                row["id"] = "record_\(index)_\(UUID().uuidString.lowercased())"
            }
            if row["senderId"] == nil { row["senderId"] = "" }
            if row["senderName"] == nil { row["senderName"] = Tr("消息") }
            if row["senderAvatar"] == nil { row["senderAvatar"] = "" }
            if row["kind"] == nil { row["kind"] = "text" }
            if row["createdAt"] == nil {
                row["createdAt"] = TimeFmt.isoFrac.string(from: Date())
            }
            if !(row["content"] is String) {
                if let value = row["content"],
                   let encoded = try? JSONSerialization.data(
                    withJSONObject: value,
                    options: [.fragmentsAllowed]
                   ),
                   let text = String(data: encoded, encoding: .utf8) {
                    row["content"] = text
                } else {
                    row["content"] = ""
                }
            }
            return row
        }
        guard let repaired = try? JSONSerialization.data(withJSONObject: root),
              let text = String(data: repaired, encoding: .utf8) else {
            return nil
        }
        return text
    }
}

private enum AnyJSON: Codable {
    case string(String), number(Double), bool(Bool)
    case object([String: AnyJSON]), array([AnyJSON]), null

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let v = try? c.decode(String.self) { self = .string(v) }
        else if let v = try? c.decode(Bool.self) { self = .bool(v) }
        else if let v = try? c.decode(Double.self) { self = .number(v) }
        else if let v = try? c.decode([AnyJSON].self) { self = .array(v) }
        else { self = .object(try c.decode([String: AnyJSON].self)) }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .string(let v): try c.encode(v)
        case .number(let v): try c.encode(v)
        case .bool(let v): try c.encode(v)
        case .array(let v): try c.encode(v)
        case .object(let v): try c.encode(v)
        case .null: try c.encodeNil()
        }
    }
}

private struct ChatRecordTranscriptRow: Identifiable {
    let id: String
    let record: ChatRecordEntry
    let showsTime: Bool
}

private struct ChatRecordTranscriptSection: Identifiable {
    let date: String
    var rows: [ChatRecordTranscriptRow]

    var id: String { date }
}

struct ChatRecordDetailView: View {
    let snapshot: ChatRecordSnapshot
    let onClose: () -> Void

    @EnvironmentObject private var app: AppState
    @Environment(\.colorScheme) private var scheme

    private var rows: [ChatRecordTranscriptSection] {
        var sections: [ChatRecordTranscriptSection] = []
        var previous: ChatRecordEntry?
        var previousDate = ""
        for (index, record) in snapshot.records.enumerated() {
            let date = Self.dayLabel(record.createdAt)
            let showsTime: Bool
            if let previous {
                showsTime = date != previousDate
                    || TimeFmt.minutesBetween(
                        previous.createdAt,
                        record.createdAt
                    ) >= 5
            } else {
                showsTime = true
            }
            let row = ChatRecordTranscriptRow(
                id: "\(date)-\(index)-\(record.id)",
                record: record,
                showsTime: showsTime
            )
            if sections.last?.date == date {
                sections[sections.count - 1].rows.append(row)
            } else {
                sections.append(
                    ChatRecordTranscriptSection(
                        date: date,
                        rows: [row]
                    )
                )
            }
            previous = record
            previousDate = date
        }
        return sections
    }

    private var isGroupConversation: Bool {
        let myId = app.me?.id ?? ""
        let otherSenderIds = Set(
            snapshot.records.compactMap { record -> String? in
                let id = record.senderId.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                guard !id.isEmpty, id != myId else { return nil }
                return id
            }
        )
        return otherSenderIds.count > 1
            || snapshot.title.contains("群")
            || snapshot.title.localizedCaseInsensitiveContains("group")
    }

    private var heroAvatarPath: String {
        let myId = app.me?.id ?? ""
        return snapshot.records.first(where: {
            $0.senderId != myId && !$0.senderAvatar.isEmpty
        })?.senderAvatar
            ?? snapshot.records.first(where: {
                !$0.senderAvatar.isEmpty
            })?.senderAvatar
            ?? ""
    }

    private var headerTitle: String {
        let source = snapshot.sourceName.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return source.isEmpty ? snapshot.title : source
    }

    private var headerDetail: String {
        var parts: [String] = []
        if headerTitle != snapshot.title, !snapshot.title.isEmpty {
            parts.append(snapshot.title)
        }
        parts.append("\(snapshot.records.count) " + Tr("条消息"))
        return parts.joined(separator: " · ")
    }

    private func isMine(_ record: ChatRecordEntry) -> Bool {
        guard let myId = app.me?.id, !myId.isEmpty else { return false }
        return record.senderId == myId
    }

    var body: some View {
        ZStack {
            ChatDefaultWallpaper(preset: ChatTheme.preset)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                NavBar(title: Tr("聊天记录"), back: onClose)

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        header
                        ForEach(rows) { section in
                            Text(section.date)
                                .font(systemTextFont(
                                    11.5,
                                    .semibold,
                                    relativeTo: .footnote
                                ))
                                .foregroundStyle(ChatTheme.secondary)
                                .padding(.horizontal, 10)
                                .frame(height: 24)
                                .background {
                                    Capsule(style: .continuous)
                                        .fill(
                                            Color.dyn(
                                                0xF7F7F9,
                                                0x18181B
                                            )
                                            .opacity(0.86)
                                        )
                                        .overlay {
                                            Capsule(style: .continuous)
                                                .stroke(
                                                    ChatTheme.separator
                                                        .opacity(0.46),
                                                    lineWidth: 0.5
                                                )
                                        }
                                }
                                .padding(.top, 18)
                                .padding(.bottom, 12)
                                .frame(maxWidth: .infinity)

                            ForEach(section.rows) { row in
                                ChatRecordBubbleRow(
                                    record: row.record,
                                    mine: isMine(row.record),
                                    showsSenderName: isGroupConversation,
                                    showsTime: row.showsTime
                                )
                                .padding(.bottom, 4)
                            }
                        }

                        HStack(spacing: 6) {
                            Image(
                                systemName:
                                    "bubble.left.and.bubble.right.fill"
                            )
                            .font(.system(size: 11, weight: .semibold))
                            Text(Tr("聊天记录"))
                                .font(pf(11.5, .medium))
                        }
                        .foregroundStyle(ChatTheme.secondary)
                        .padding(.vertical, 24)
                    }
                    .padding(.bottom, max(24, L.safeBottom))
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack(onBack: onClose)
        .hidesTabBar()
    }

    private var header: some View {
        VStack(spacing: 7) {
            if isGroupConversation {
                Image(systemName: "rectangle.stack.fill")
                    .font(.system(size: 21, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(ChatTheme.link)
                    .frame(width: 56, height: 56)
                    .background {
                        Circle()
                            .fill(ChatTheme.bubbleOther)
                            .overlay {
                                Circle()
                                    .stroke(
                                        ChatTheme.separator.opacity(0.55),
                                        lineWidth: 0.6
                                    )
                            }
                            .shadow(
                                color: .black.opacity(
                                    scheme == .dark ? 0.22 : 0.08
                                ),
                                radius: 9,
                                y: 3
                            )
                    }
            } else {
                Avatar(
                    path: heroAvatarPath,
                    size: 56,
                    radius: 28,
                    circle: true,
                    fallbackName: headerTitle
                )
                .shadow(
                    color: .black.opacity(
                        scheme == .dark ? 0.24 : 0.10
                    ),
                    radius: 9,
                    y: 3
                )
            }

            Text(headerTitle)
                .font(pf(18, .semibold))
                .foregroundStyle(C.label)
                .multilineTextAlignment(.center)
                .lineLimit(2)
            Text(headerDetail)
                .font(pf(12, .medium))
                .foregroundStyle(ChatTheme.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 18)
        .padding(.bottom, 4)
    }

    private static func dayLabel(_ raw: String) -> String {
        guard let date = TimeFmt.date(raw) else { return Tr("更早") }
        return TimeFmt.yearMonthDay(date)
    }
}

private struct ChatRecordBubbleRow: View {
    let record: ChatRecordEntry
    let mine: Bool
    let showsSenderName: Bool
    let showsTime: Bool

    private var usesBubble: Bool {
        record.kind == "text" || record.kind == "note"
    }

    private var bubbleInk: Color {
        mine ? ChatTheme.mineInk : ChatTheme.ink
    }

    var body: some View {
        VStack(spacing: 9) {
            if showsTime, !Self.clock(record.createdAt).isEmpty {
                Text(Self.clock(record.createdAt))
                    .font(systemTextFont(
                        11.5,
                        .medium,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(ChatTheme.secondary)
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .frame(height: 24)
                    .background {
                        Capsule(style: .continuous)
                            .fill(
                                Color.dyn(0xF7F7F9, 0x18181B)
                                    .opacity(0.88)
                            )
                            .overlay {
                                Capsule(style: .continuous)
                                    .stroke(
                                        ChatTheme.separator.opacity(0.42),
                                        lineWidth: 0.5
                                    )
                            }
                    }
            }

            HStack(alignment: .top, spacing: 8) {
                if mine { Spacer(minLength: 44) }

                if !mine {
                    Avatar(
                        path: record.senderAvatar,
                        size: 36,
                        radius: 18,
                        circle: true,
                        fallbackName: record.senderName
                    )
                }

                VStack(
                    alignment: mine ? .trailing : .leading,
                    spacing: 3
                ) {
                    let senderName = record.senderName
                        .trimmingCharacters(
                            in: .whitespacesAndNewlines
                        )
                    if !mine, showsSenderName, !senderName.isEmpty {
                        Text(senderName)
                            .font(systemTextFont(
                                11.5,
                                .medium,
                                relativeTo: .caption1
                            ))
                            .foregroundStyle(ChatTheme.secondary)
                            .lineLimit(1)
                            .padding(.horizontal, 3)
                    }

                    messageBody
                }

                if mine {
                    Avatar(
                        path: record.senderAvatar,
                        size: 36,
                        radius: 18,
                        circle: true,
                        fallbackName: record.senderName
                    )
                } else {
                    Spacer(minLength: 44)
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(
            maxWidth: .infinity,
            alignment: mine ? .trailing : .leading
        )
    }

    @ViewBuilder
    private var messageBody: some View {
        if usesBubble {
            content
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .background {
                    BubbleFill(
                        mine: mine,
                        tail: false
                    )
                }
                .clipShape(
                    BubbleShape(
                        mine: mine,
                        tail: false
                    )
                )
        } else {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        switch record.kind {
        case "text":
            Text(record.content)
                .font(pf(L.chatFontSize))
                .foregroundStyle(bubbleInk)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        case "image":
            ChatRecordImage(path: record.content)
        case "images":
            let paths = Self.strings(record.content, key: "paths")
            ChatRecordAlbum(paths: paths)
        case "video", "livephoto":
            let path = Self.string(record.content, key: "cover")
                ?? Self.string(record.content, key: "url")
                ?? ""
            ZStack {
                ChatRecordImage(path: path)
                Image(systemName: record.kind == "livephoto"
                      ? "livephoto.play" : "play.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(.black.opacity(0.36), in: Circle())
            }
        case "file":
            let name = Self.string(record.content, key: "name") ?? Tr("文件")
            ChatRecordLabel(
                symbol: FileKind.look(name).symbol,
                title: name,
                detail: Tr("文件")
            )
        case "audio":
            let seconds = Self.int(record.content, key: "seconds") ?? 1
            ChatRecordLabel(
                symbol: "waveform",
                title: "\(max(1, seconds))″",
                detail: Tr("语音"),
                width: 136
            )
        case "location":
            ChatRecordLabel(
                symbol: "location.fill",
                title: Self.string(record.content, key: "name") ?? Tr("位置"),
                detail: Self.string(record.content, key: "address") ?? ""
            )
        case "link":
            ChatRecordLabel(
                symbol: "link",
                title: Self.string(
                    record.content,
                    keys: ["title", "name", "sub"]
                ) ?? Tr("链接"),
                detail: Self.string(
                    record.content,
                    keys: ["url", "sub"]
                ) ?? ""
            )
        case "card":
            if GroupInviteCardInfo(json: record.content) != nil {
                ChatRecordLabel(
                    symbol: "person.3.fill",
                    title: Self.string(
                        record.content,
                        keys: ["name", "groupName"]
                    ) ?? Tr("群聊邀请"),
                    detail: Tr("群聊邀请")
                )
            } else {
                ChatRecordLabel(
                    symbol: "person.crop.rectangle",
                    title: Self.string(
                        record.content,
                        keys: ["name", "nickname"]
                    ) ?? Tr("名片"),
                    detail: Self.string(
                        record.content,
                        keys: ["username", "userId"]
                    ) ?? ""
                )
            }
        case "music":
            ChatRecordLabel(
                symbol: "music.note",
                title: Self.string(
                    record.content,
                    keys: ["title", "name"]
                ) ?? Tr("音乐"),
                detail: Self.string(
                    record.content,
                    keys: ["artist", "desc"]
                ) ?? ""
            )
        case "miniapp", "mini", "app", "mall":
            ChatRecordLabel(
                symbol: record.kind == "mall"
                    ? "bag.fill" : "square.grid.2x2.fill",
                title: Self.string(
                    record.content,
                    keys: ["title", "name", "shop"]
                ) ?? (record.kind == "mall" ? Tr("商品") : Tr("小程序")),
                detail: Self.string(
                    record.content,
                    keys: ["desc", "shop", "price"]
                ) ?? ""
            )
        case "announce", "oa", "sysnotice":
            ChatRecordLabel(
                symbol: record.kind == "oa"
                    ? "newspaper.fill" : "megaphone.fill",
                title: Self.string(
                    record.content,
                    keys: ["title", "name"]
                ) ?? ChatRecordSnapshot.kindLabel(record.kind),
                detail: Self.string(
                    record.content,
                    keys: ["text", "content", "summary", "desc"]
                ) ?? ""
            )
        case "note":
            Text(record.content)
                .font(pf(L.chatFontSize))
                .foregroundStyle(bubbleInk)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        case "chat_record":
            let nested = ChatRecordSnapshot(json: record.content)
            ChatRecordLabel(
                symbol: "bubble.left.and.bubble.right.fill",
                title: nested?.title ?? Tr("聊天记录"),
                detail: nested.map {
                    "\($0.records.count) " + Tr("条消息")
                } ?? ChatRecordSnapshot.kindLabel(record.kind)
            )
        default:
            ChatRecordLabel(
                symbol: "text.bubble.fill",
                title: ChatRecordSnapshot.preview(for: record),
                detail: ChatRecordSnapshot.kindLabel(record.kind)
            )
        }
    }

    private static func payload(_ raw: String) -> [String: Any] {
        guard let data = raw.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data),
              let dict = object as? [String: Any] else {
            return [:]
        }
        return dict
    }

    private static func string(_ raw: String, key: String) -> String? {
        let value = payload(raw)[key] as? String
        return value?.isEmpty == false ? value : nil
    }

    private static func string(_ raw: String,
                               keys: [String]) -> String? {
        let object = payload(raw)
        for key in keys {
            guard let value = object[key] as? String else { continue }
            let clean = value.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            if !clean.isEmpty { return clean }
        }
        return nil
    }

    private static func int(_ raw: String, key: String) -> Int? {
        (payload(raw)[key] as? NSNumber)?.intValue
    }

    private static func strings(_ raw: String, key: String) -> [String] {
        (payload(raw)[key] as? [String]) ?? []
    }

    private static func clock(_ raw: String) -> String {
        guard let date = TimeFmt.date(raw) else { return "" }
        return TimeFmt.messageClock(date)
    }
}

private struct ChatRecordImage: View {
    let path: String

    var body: some View {
        if path.isEmpty {
            ChatRecordLabel(
                symbol: "photo",
                title: Tr("图片"),
                detail: ""
            )
        } else {
            RemoteImage(path: path, mode: .fill, maxSide: 420)
                .frame(width: 142, height: 108)
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 16,
                        style: .continuous
                    )
                )
                .overlay {
                    RoundedRectangle(
                        cornerRadius: 16,
                        style: .continuous
                    )
                    .stroke(
                        Color.white.opacity(0.10),
                        lineWidth: 0.5
                    )
                }
        }
    }
}

private struct ChatRecordAlbum: View {
    let paths: [String]

    var body: some View {
        let clean = Array(
            paths.filter { !$0.isEmpty }.prefix(3)
        )
        if clean.isEmpty {
            ChatRecordLabel(
                symbol: "photo",
                title: Tr("图片"),
                detail: "",
                width: 136
            )
        } else if clean.count == 1 {
            ChatRecordImage(path: clean[0])
        } else {
            let side: CGFloat = clean.count == 2 ? 102 : 68
            HStack(spacing: 4) {
                ForEach(
                    Array(clean.enumerated()),
                    id: \.offset
                ) { index, path in
                    ZStack {
                        RemoteImage(
                            path: path,
                            mode: .fill,
                            maxSide: 320
                        )
                        if index == 2, paths.count > 3 {
                            Color.black.opacity(0.40)
                            Text("+\(paths.count - 3)")
                                .font(pf(17, .semibold))
                                .foregroundStyle(.white)
                                .monospacedDigit()
                        }
                    }
                    .frame(width: side, height: side)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 12,
                            style: .continuous
                        )
                    )
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 12,
                            style: .continuous
                        )
                        .stroke(
                            Color.white.opacity(0.10),
                            lineWidth: 0.5
                        )
                    }
                }
            }
            .padding(3)
            .background(
                Color(uiColor: .secondarySystemFill),
                in: RoundedRectangle(
                    cornerRadius: 16,
                    style: .continuous
                )
            )
        }
    }
}

private struct ChatRecordLabel: View {
    let symbol: String
    let title: String
    let detail: String
    var width: CGFloat = 228

    var body: some View {
        let resolvedWidth = min(width, max(132, L.width - 122))
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(ChatTheme.link)
                .frame(width: 34, height: 34)
                .background(
                    RoundedRectangle(
                        cornerRadius: 10,
                        style: .continuous
                    )
                    .fill(ChatTheme.link.opacity(0.11))
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(pf(14, .semibold))
                    .foregroundStyle(ChatTheme.ink)
                    .lineLimit(2)
                if !detail.isEmpty {
                    Text(detail)
                        .font(pf(11, .medium))
                        .foregroundStyle(ChatTheme.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 11)
        .frame(width: resolvedWidth, height: 56)
        .background {
            RoundedRectangle(
                cornerRadius: 16,
                style: .continuous
            )
            .fill(ChatTheme.bubbleOther)
            .overlay {
                RoundedRectangle(
                    cornerRadius: 16,
                    style: .continuous
                )
                .stroke(
                    Color(uiColor: .separator).opacity(0.42),
                    lineWidth: 0.5
                )
            }
        }
    }
}
