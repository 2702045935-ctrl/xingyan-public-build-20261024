import Foundation

/// One complete WeChat-style mapping for every message kind used by list,
/// search, forwarding, records, pending outbox and reply previews.
enum MessagePreviewCatalog {
    /// Conversation-row previews keep merged history as a clean
    /// "聊天记录" label instead of exposing JSON or repeating its title/count.
    static func conversationPreview(
        kind rawKind: String,
        content: String,
        fallback: String = "",
        amount: Double? = nil,
        hasQuote: Bool = false,
        limit: Int = 40
    ) -> String {
        let kind = rawKind.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        if ["chat_record", "chatrecord", "record", "preview"].contains(kind)
            || ChatRecordSnapshot.compatible(
                kind: rawKind,
                content: content
            ) != nil
            || ChatRecordSnapshot.looksLikeSerializedRecord(content) {
            return label("聊天记录")
        }
        return preview(
            kind: rawKind,
            content: content,
            fallback: fallback,
            amount: amount,
            hasQuote: hasQuote,
            limit: limit
        )
    }

    static func preview(
        kind rawKind: String,
        content: String,
        fallback: String = "",
        amount: Double? = nil,
        hasQuote: Bool = false,
        limit: Int = 40
    ) -> String {
        let kind = rawKind.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        let resolvedKind = HandwritingMessagePayload.resolvedKind(
            kind: kind,
            content: content
        ) ?? kind
        let object = jsonObject(content)

        func joined(
            _ label: String,
            _ detail: String = "",
            cap: Int = 30,
            quote: Bool = hasQuote
        ) -> String {
            let clean = clip(oneLine(detail), cap)
            return withQuote(
                clean.isEmpty ? label : label + " " + clean,
                enabled: quote
            )
        }

        switch resolvedKind {
        case "text":
            if ChatRecordSnapshot.looksLikeSerializedRecord(content) {
                return withQuote(
                    label("[聊天记录]"),
                    enabled: hasQuote
                )
            }
            if let snapshot = ChatRecordSnapshot.compatible(
                kind: rawKind,
                content: content
            ) {
                return withQuote(
                    chatRecord(snapshot),
                    enabled: hasQuote
                )
            }
            if let object {
                if object["records"] != nil
                    || object["snapshot"] != nil {
                    return withQuote(label("[聊天记录]"), enabled: hasQuote)
                }
                if let value = firstString(
                    object,
                    keys: ["preview", "text", "content", "title", "name", "desc"]
                ) {
                    return withQuote(
                        clip(oneLine(value), limit),
                        enabled: hasQuote
                    )
                }
            }
            let clean = clip(oneLine(content), limit)
            return withQuote(
                clean.isEmpty ? label("[消息]") : clean,
                enabled: hasQuote
            )

        case "image", "images":
            return withQuote(label("[图片]"), enabled: hasQuote)
        case "handwriting":
            let mode = HandwritingMessagePayload(
                json: content
            )?.mode
            return withQuote(
                label(mode == .doodle ? "[涂鸦]" : "[手写]"),
                enabled: hasQuote
            )
        case "video":
            return withQuote(label("[视频]"), enabled: hasQuote)
        case "livephoto":
            return withQuote(label("[实况]"), enabled: hasQuote)
        case "audio", "voice":
            return withQuote(label("[语音]"), enabled: hasQuote)
        case "file":
            let raw = firstString(
                object,
                keys: ["name", "fileName", "title", "url", "path"]
            ) ?? (object == nil ? content : "")
            let cleanPath = raw.split(
                separator: "?",
                maxSplits: 1,
                omittingEmptySubsequences: false
            ).first.map(String.init) ?? raw
            let base = (cleanPath as NSString).lastPathComponent
            if isVideoFile(base) {
                return withQuote(label("[视频]"), enabled: hasQuote)
            }
            return joined(label("[文件]"), base, cap: 30)

        case "sticker":
            return withQuote(label("[动画表情]"), enabled: hasQuote)
        case "emoji":
            return withQuote(label("[表情]"), enabled: hasQuote)
        case "location":
            return withQuote(label("[位置]"), enabled: hasQuote)

        case "card":
            let invite = GroupInviteCardInfo(json: content) != nil
                || (object?["cardType"] as? String) == "group_invite"
            let name = firstString(
                object,
                keys: ["name", "nickname", "username"]
            ) ?? ""
            let cardLabel = invite
                ? label("[群邀请]")
                : label("[名片]")
            return joined(
                cardLabel,
                name,
                cap: 30
            )

        case "transfer":
            return withQuote(
                label("[转账]") + moneySuffix(
                    amount ?? money(object, keys: ["amount"])
                ),
                enabled: hasQuote
            )
        case "redpacket":
            return withQuote(
                label("[红包]") + moneySuffix(
                    amount ?? money(object, keys: ["total", "amount"])
                ),
                enabled: hasQuote
            )
        case "balance":
            return withQuote(
                label("[转账卡]") + moneySuffix(
                    amount ?? money(object, keys: ["amount"])
                ),
                enabled: hasQuote
            )
        case "gift":
            let name = firstString(
                object,
                keys: ["name", "title"]
            ) ?? ""
            let value = amount ?? money(
                object,
                keys: ["amount", "price", "value"]
            )
            var text = label("[礼物]")
            if !name.isEmpty { text += " " + clip(oneLine(name), 20) }
            text += moneySuffix(value)
            return withQuote(text, enabled: hasQuote)

        case "link":
            return joined(
                label("[链接]"),
                firstString(object, keys: ["title", "name"]) ?? ""
            )
        case "oa":
            return joined(
                label("[文章]"),
                firstString(object, keys: ["title", "name"]) ?? ""
            )
        case "music":
            return joined(
                label("[音乐]"),
                firstString(object, keys: ["title", "name"]) ?? ""
            )
        case "miniapp", "mini", "app":
            return joined(
                label("[小程序]"),
                firstString(object, keys: ["title", "name"]) ?? ""
            )
        case "mall":
            return joined(
                label("[商品]"),
                firstString(object, keys: ["title", "name", "shop"]) ?? ""
            )
        case "channels", "channel", "feed", "shortvideo":
            return withQuote(label("[视频号]"), enabled: hasQuote)

        case "chat_record", "chatrecord", "record", "preview":
            if let snapshot = ChatRecordSnapshot.compatible(
                kind: rawKind,
                content: content
            ) {
                return withQuote(chatRecord(snapshot), enabled: hasQuote)
            }
            let title = firstString(object, keys: ["title"]) ?? ""
            let count = (object?["records"] as? [Any])?.count ?? 0
            return withQuote(
                chatRecord(title: title, count: count),
                enabled: hasQuote
            )

        case "call", "voicecall":
            return withQuote(label("[语音通话]"), enabled: hasQuote)
        case "videocall":
            return withQuote(label("[视频通话]"), enabled: hasQuote)
        case "screenshare":
            return withQuote(label("[屏幕共享]"), enabled: hasQuote)

        case "dice":
            return withQuote(label("[骰子]"), enabled: hasQuote)
        case "wheel":
            return withQuote(label("[转盘]"), enabled: hasQuote)
        case "fortune":
            return withQuote(label("[运势]"), enabled: hasQuote)
        case "rps":
            return withQuote(label("[猜拳]"), enabled: hasQuote)
        case "company":
            return withQuote(label("[经营账户]"), enabled: hasQuote)

        case "note":
            let first = content.split(
                separator: "\n",
                maxSplits: 1,
                omittingEmptySubsequences: false
            ).first.map(String.init) ?? ""
            var detail = oneLine(first)
            if detail.hasPrefix("[图]") {
                detail = label("图片")
            }
            return joined(label("[笔记]"), detail, cap: 30)
        case "announce":
            return joined(
                label("[群公告]"),
                firstString(object, keys: ["title", "text"]) ?? ""
            )

        case "sysnotice":
            guard let object else {
                let clean = clip(oneLine(content), limit)
                return clean.isEmpty ? label("[通知]") : clean
            }
            let title = firstString(object, keys: ["title"]) ?? ""
            let body = firstString(object, keys: ["text", "content"]) ?? ""
            let combined = oneLine([title, body]
                .filter { !$0.isEmpty }
                .joined(separator: " "))
            return combined.isEmpty ? label("[通知]") : clip(combined, limit)

        case "system":
            if let object {
                if object["records"] != nil
                    || object["snapshot"] != nil {
                    return withQuote(label("[聊天记录]"), enabled: hasQuote)
                }
                if let value = firstString(
                    object,
                    keys: ["preview", "text", "title", "content", "desc", "label"]
                ) {
                    return withQuote(
                        clip(oneLine(value), limit),
                        enabled: hasQuote
                    )
                }
                return withQuote(label("[通知]"), enabled: hasQuote)
            }
            let raw = clip(oneLine(content), limit)
            return withQuote(
                raw.isEmpty ? label("[消息]") : raw,
                enabled: hasQuote
            )

        case "pat":
            return withQuote(label("拍了拍"), enabled: hasQuote)
        case "recall":
            return withQuote(label("[消息已撤回]"), enabled: hasQuote)
        case "quote":
            let body = clip(oneLine(content), limit)
            return withQuote(
                body.isEmpty
                    ? label("[引用]")
                    : label("[引用]") + " " + body,
                enabled: false
            )

        default:
            let cleanFallback = clip(oneLine(fallback), limit)
            let rawKindTag = "[" + kind + "]"
            if !cleanFallback.isEmpty,
               cleanFallback.lowercased() != rawKindTag {
                return withQuote(cleanFallback, enabled: hasQuote)
            }
            return withQuote(label("[消息]"), enabled: hasQuote)
        }
    }

    private static func chatRecord(_ snapshot: ChatRecordSnapshot) -> String {
        chatRecord(
            title: snapshot.title,
            count: snapshot.records.count
        )
    }

    private static func chatRecord(title: String, count: Int) -> String {
        var value = Tr("[聊天记录]")
        let cleanTitle = clip(oneLine(title), 24)
        if !cleanTitle.isEmpty {
            value += " " + cleanTitle
        }
        if count > 0 {
            value += " · " + messageCount(count)
        }
        return value
    }

    private static func messageCount(_ count: Int) -> String {
        if Lang.isEnglish {
            return "\(count) " + (count == 1 ? "message" : "messages")
        }
        if Lang.isRussian {
            return "\(count) сообщ."
        }
        if Lang.isJapanese {
            return "\(count) 件"
        }
        return "\(count)条"
    }

    private static func withQuote(
        _ value: String,
        enabled: Bool
    ) -> String {
        guard enabled, !value.isEmpty else { return value }
        let prefix = Tr("[引用]")
        if value.hasPrefix(prefix) || value.hasPrefix("[引用]") {
            return value
        }
        return prefix + " " + value
    }

    private static func label(_ value: String) -> String {
        Tr(value)
    }

    private static func jsonObject(_ content: String) -> [String: Any]? {
        let text = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.first == "{",
              let data = text.data(using: .utf8),
              let value = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any] else { return nil }
        return value
    }

    private static func firstString(
        _ object: [String: Any]?,
        keys: [String]
    ) -> String? {
        guard let object else { return nil }
        for key in keys {
            if let value = object[key] as? String {
                let clean = value.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                if !clean.isEmpty { return clean }
            }
        }
        return nil
    }

    private static func money(
        _ object: [String: Any]?,
        keys: [String]
    ) -> Double? {
        guard let object else { return nil }
        for key in keys {
            if let number = object[key] as? NSNumber {
                let value = number.doubleValue
                if value > 0 { return value }
            }
            if let text = object[key] as? String,
               let value = Double(text), value > 0 {
                return value
            }
        }
        return nil
    }

    private static func moneySuffix(_ amount: Double?) -> String {
        guard let amount, amount > 0 else { return "" }
        return " ¥" + moneyFmt(amount)
    }

    private static func isVideoFile(_ name: String) -> Bool {
        let ext = (name as NSString).pathExtension.lowercased()
        return [
            "mp4", "mov", "m4v", "avi", "mkv", "webm",
            "3gp", "flv", "wmv"
        ].contains(ext)
    }

    private static func oneLine(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func clip(_ value: String, _ limit: Int) -> String {
        guard limit > 0, value.count > limit else { return value }
        return String(value.prefix(limit))
    }
}
