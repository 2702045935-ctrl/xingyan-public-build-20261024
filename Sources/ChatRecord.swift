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
        switch record.kind.lowercased() {
        case "text":
            return plainPreview(record.content, limit: 42)
        case "link":
            let title = objectText(
                record.content,
                keys: ["title", "name", "sub", "url"]
            )
            return title.isEmpty ? Tr("[链接]") : Tr("[链接] ") + title
        case "image", "images":
            return Tr("[图片]")
        case "video":
            return Tr("[视频]")
        case "livephoto":
            return Tr("[实况]")
        case "audio":
            return Tr("[语音]")
        case "file":
            return Tr("[文件]")
        case "location":
            return Tr("[位置]")
        case "card":
            let name = objectText(
                record.content,
                keys: ["name", "nickname", "username"]
            )
            if GroupInviteCardInfo(json: record.content) != nil {
                return name.isEmpty ? Tr("[群邀请]") : Tr("[群邀请] ") + name
            }
            return name.isEmpty ? Tr("[名片]") : Tr("[名片] ") + name
        case "music":
            let title = objectText(
                record.content,
                keys: ["title", "name", "artist"]
            )
            return title.isEmpty ? Tr("[音乐]") : Tr("[音乐] ") + title
        case "miniapp", "mini", "app":
            let title = objectText(
                record.content,
                keys: ["title", "name", "desc"]
            )
            return title.isEmpty ? Tr("[小程序]") : Tr("[小程序] ") + title
        case "mall":
            let title = objectText(
                record.content,
                keys: ["title", "name", "shop"]
            )
            return title.isEmpty ? Tr("[商品]") : Tr("[商品] ") + title
        case "announce":
            let title = objectText(
                record.content,
                keys: ["title", "text"]
            )
            return title.isEmpty ? Tr("[群公告]") : Tr("[群公告] ") + title
        case "oa":
            let title = objectText(
                record.content,
                keys: ["title", "name", "text"]
            )
            return title.isEmpty ? Tr("[文章]") : Tr("[文章] ") + title
        case "sysnotice":
            let title = objectText(
                record.content,
                keys: ["title", "text"]
            )
            return title.isEmpty ? Tr("通知") : title
        case "note":
            let first = record.content
                .split(separator: "\n", omittingEmptySubsequences: false)
                .first.map(String.init) ?? ""
            let clean = first.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            return clean.isEmpty ? Tr("[笔记]")
                : Tr("[笔记] ") + String(clean.prefix(30))
        case "chat_record":
            if let nested = ChatRecordSnapshot(json: record.content) {
                return Tr("[聊天记录] ") + nested.title
            }
            return Tr("[聊天记录]")
        default:
            return "[" + kindLabel(record.kind) + "]"
        }
    }

    static func kindLabel(_ kind: String) -> String {
        switch kind.lowercased() {
        case "text": return Tr("文本")
        case "image", "images": return Tr("图片")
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
            "note", "mall", "announce", "oa", "sysnotice"]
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

struct ChatRecordDetailView: View {
    let snapshot: ChatRecordSnapshot
    let onClose: () -> Void

    private var rows: [(date: String, records: [ChatRecordEntry])] {
        var order: [String] = []
        var groups: [String: [ChatRecordEntry]] = [:]
        for record in snapshot.records {
            let date = Self.dayLabel(record.createdAt)
            if groups[date] == nil {
                groups[date] = []
                order.append(date)
            }
            groups[date]?.append(record)
        }
        return order.map { ($0, groups[$0] ?? []) }
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("聊天记录"), back: onClose)

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    header
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, group in
                        Text(group.date)
                            .font(systemTextFont(
                                11.5,
                                .medium,
                                relativeTo: .caption1
                            ))
                            .foregroundStyle(C.subLabel)
                            .padding(.top, 16)
                            .padding(.bottom, 8)

                        ForEach(group.records) { record in
                            ChatRecordDetailRow(record: record)
                            HairLine(inset: 58)
                                .padding(.leading, 52)
                        }
                    }

                    HStack(spacing: 6) {
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .font(.system(size: 11, weight: .semibold))
                        Text(Tr("聊天记录"))
                            .font(pf(11.5, .medium))
                    }
                    .foregroundStyle(C.subLabel)
                    .padding(.vertical, 24)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, max(24, L.safeBottom))
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack(onBack: onClose)
        .hidesTabBar()
    }

    private var header: some View {
        VStack(spacing: 7) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(OrbitTheme.jade)
                .frame(width: 48, height: 48)
                .background(
                    Circle().fill(OrbitTheme.jade.opacity(0.11))
                )
            Text(snapshot.title)
                .font(pf(18, .semibold))
                .foregroundStyle(C.label)
                .multilineTextAlignment(.center)
            Text(
                snapshot.sourceName
                    + " · "
                    + "\(snapshot.records.count)"
                    + Tr(" 条消息")
            )
            .font(pf(12))
            .foregroundStyle(C.subLabel)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
        .padding(.bottom, 10)
    }

    private static func dayLabel(_ raw: String) -> String {
        guard let date = TimeFmt.date(raw) else { return Tr("更早") }
        return TimeFmt.yearMonthDay(date)
    }
}

private struct ChatRecordDetailRow: View {
    let record: ChatRecordEntry

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Avatar(
                path: record.senderAvatar,
                size: 34,
                radius: 17,
                circle: true
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(record.senderName)
                        .font(systemTextFont(
                            11.5,
                            .medium,
                            relativeTo: .caption1
                        ))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                    Text(Self.clock(record.createdAt))
                        .font(pf(10))
                        .foregroundStyle(C.time.opacity(0.72))
                        .monospacedDigit()
                }

                content
            }
            Spacer(minLength: 4)
        }
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private var content: some View {
        switch record.kind {
        case "text":
            Text(record.content)
                .font(pf(L.chatFontSize))
                .foregroundStyle(C.label)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        case "image":
            ChatRecordImage(path: record.content)
        case "images":
            let paths = Self.strings(record.content, key: "paths")
            HStack(spacing: 5) {
                ForEach(Array(paths.prefix(3).enumerated()), id: \.offset) { _, path in
                    ChatRecordImage(path: path)
                }
            }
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
                detail: Tr("语音")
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
                .foregroundStyle(C.label)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        case "chat_record":
            let nested = ChatRecordSnapshot(json: record.content)
            ChatRecordLabel(
                symbol: "bubble.left.and.bubble.right.fill",
                title: nested?.title ?? Tr("聊天记录"),
                detail: nested.map {
                    "\($0.records.count)" + Tr("条消息")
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
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
        }
    }
}

private struct ChatRecordLabel: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(OrbitTheme.jade)
                .frame(width: 34, height: 34)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(OrbitTheme.jade.opacity(0.10))
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(pf(14, .medium))
                    .foregroundStyle(C.label)
                    .lineLimit(2)
                if !detail.isEmpty {
                    Text(detail)
                        .font(pf(11))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 11)
        .frame(height: 56)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(C.cardBg)
        )
    }
}
