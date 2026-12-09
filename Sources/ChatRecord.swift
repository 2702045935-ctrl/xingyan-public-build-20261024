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
}

struct ChatRecordSnapshot: Codable, Hashable, Identifiable {
    var id: String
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
        self.title = title
        self.sourceName = sourceName
        self.createdAt = createdAt
        self.records = records
    }

    init?(json: String) {
        guard let data = json.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(
                ChatRecordSnapshot.self,
                from: data
              ),
              !decoded.records.isEmpty else {
            return nil
        }
        self = decoded
    }

    var jsonString: String? {
        guard let data = try? JSONEncoder().encode(self) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    var previewLines: [String] {
        records.prefix(3).map {
            "\($0.senderName): \(Self.preview(for: $0))"
        }
    }

    static func preview(for record: ChatRecordEntry) -> String {
        switch record.kind {
        case "text", "link":
            let text = record.content
                .replacingOccurrences(of: "\n", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return String(text.prefix(42))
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
        case "music":
            return Tr("[音乐]")
        case "miniapp":
            return Tr("[小程序]")
        default:
            return "[" + record.kind + "]"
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
        return date.formatted(.dateTime.year().month().day())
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
                title: Self.string(record.content, key: "title") ?? Tr("链接"),
                detail: Self.string(record.content, key: "url") ?? ""
            )
        default:
            ChatRecordLabel(
                symbol: "text.bubble.fill",
                title: ChatRecordSnapshot.preview(for: record),
                detail: record.kind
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

    private static func int(_ raw: String, key: String) -> Int? {
        (payload(raw)[key] as? NSNumber)?.intValue
    }

    private static func strings(_ raw: String, key: String) -> [String] {
        (payload(raw)[key] as? [String]) ?? []
    }

    private static func clock(_ raw: String) -> String {
        guard let date = TimeFmt.date(raw) else { return "" }
        return date.formatted(.dateTime.hour().minute())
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
