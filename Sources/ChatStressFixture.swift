import Foundation

/// Local-only conversation fixture used by the device stress harness.
/// It is enabled only through the launch environment and never touches server data.
enum ChatStressFixture {
    static let count = StressTestConfiguration.chatCount

    static let isActive = count > 0

    static let initialWindow = min(count, 160)
    static let pageSize = 120
    static let maxActiveWindow = 2_400
    private static let lock = NSLock()
    private static var cache: [Chat] = []

    /// The stress source is index based. Building all 100,000 value rows up
    /// front makes the launch measurement test fixture generation rather than
    /// the list itself, so callers materialize only their active window.
    static func chats(prefix: Int) -> [Chat] {
        guard isActive else { return [] }
        let upper = max(0, min(count, prefix))
        return chats(range: 0..<upper)
    }

    static func chats(range: Range<Int>) -> [Chat] {
        guard isActive, !range.isEmpty else { return [] }
        let lower = max(0, min(count, range.lowerBound))
        let upper = max(lower, min(count, range.upperBound))
        guard lower < upper else { return [] }
        lock.lock()
        defer { lock.unlock() }
        while cache.count < upper {
            cache.append(chat(at: cache.count))
        }
        return Array(cache[lower..<upper])
    }

    private static let base = Date()

    private static func chat(at index: Int) -> Chat {
        if StressTestConfiguration.chatLayoutChaos {
            return chaosChat(at: index)
        }
        let previewKinds = ["text", "image", "file", "transfer", "call", "feed", "audio"]
        let previews = [
            "这是用于验证 4000 条会话滚动稳定性的测试消息",
            "[图片]",
            "[文件] 项目资料.pdf",
            "[转账] ¥128.00",
            "[语音通话]",
            "星轨动态更新",
            "[语音]"
        ]
        let iso = ISO8601DateFormatter()

        let stamp = iso.string(from: base.addingTimeInterval(-Double(index) * 60))
        let kind = previewKinds[index % previewKinds.count]
        let preview = previews[index % previews.count]
        let last = LastMessage(
            id: "stress-message-\(index)",
            senderId: "stress-peer-\(index)",
            senderName: "星友 \(index + 1)",
            kind: kind,
            preview: preview,
            createdAt: stamp,
            mentionMe: index % 53 == 0
        )
        let isGroup = index % 3 == 0
        let memberCount = isGroup ? 9 + (index % 120) : 2
        let memberIds = (0..<min(memberCount, 8)).map {
            "stress-member-\(index)-\($0)"
        }
        return Chat(
            id: "stress-chat-\(index)",
            type: isGroup ? "group" : "direct",
            title: String(format: "压力会话 %04d", index + 1),
            avatar: StressAvatarFixture.path(900_000 + index),
            unread: index % 11 == 0 ? (index % 97) + 1 : 0,
            pinned: false,
            botRank: 9,
            memberCount: memberCount,
            memberIds: memberIds,
            onlineMemberIds: Array(memberIds.prefix(isGroup ? 4 : 1)),
            lastMessage: last,
            updatedAt: stamp,
            muted: index % 17 == 0
        )
    }

    private static func chaosChat(at index: Int) -> Chat {
        let titles = [
            "国际设计与实时通信联合评审组 · 这是一个非常非常长而且必须被稳定截断的会话名称",
            "王小明👨‍👩‍👧‍👦 & 星言家庭群",
            "🚀 全球发布会 · 2026 冬",
            "Очень длинное название группы для проверки русской типографики",
            "رسائل الفريق الدولي للتصميم والمنتج",
            "产品、设计、研发、运营、客服、审核、财务与法务联合工作台",
            "空标题",
            "今天穿什么🧥",
            "🔥 只发图片和视频的混乱群 🔥",
            "系统消息与官方公告"
        ]
        let previews = [
            "这是超长预览文本，用来验证时间、昵称、未读数字和右侧徽标同时存在时不会互相挤压或裁切。",
            "@所有人 明早十点开始全量验收，请把最后一轮结果都发到群里。",
            "[图片] 九张图 · 周末活动记录",
            "[视频] 00:58",
            "[文件] 2026-Q4-国际项目最终交付资料-v18-final-final.pdf",
            "[转账] 已收款 ¥128,888.88",
            "[语音通话] 已取消",
            "[语音] 17″",
            "https://example.com/a/very/long/path/that/should/not/push/the/time/badge",
            "😀😃😄😁😆🥹😂🤣🥲☺️😊😇🙂🙃😉😌😍🥰😘",
            "草稿：这是一段没有发送的长文本，它应该保持在预览区并正确省略。",
            "系统通知：你有一条新的安全提醒"
        ]
        let kinds = [
            "text", "image", "images", "video", "file", "transfer", "redpacket",
            "location", "audio", "call", "feed", "system", "card", "music",
            "livephoto", "miniapp"
        ]
        let moods = ["", "", "🌙", "🔥", "💤", "🎧", "💬"]
        let unreadValues = [0, 1, 8, 99, 128]
        let isGroup = index % 4 != 1
        let memberCount = isGroup ? 3 + (index % 997) : 2
        let memberIds = (0..<min(memberCount, 9)).map {
            "chaos-member-\(index)-\($0)"
        }
        let iso = ISO8601DateFormatter()
        let age: TimeInterval
        switch index % 8 {
        case 0: age = Double(index % 50) * 60
        case 1: age = 60 * 60 * 6
        case 2: age = 60 * 60 * 27
        case 3: age = 60 * 60 * 24 * 5
        case 4: age = 60 * 60 * 24 * 32
        default: age = Double(index + 1) * 1_700
        }
        let stamp = iso.string(from: base.addingTimeInterval(-age))
        let kind = kinds[index % kinds.count]
        let title = index % 43 == 0 ? "" : titles[index % titles.count]
        let isOfficial = index % 11 == 0
        let last = LastMessage(
            id: "chaos-message-\(index)",
            senderId: "chaos-peer-\(index % 23)",
            senderName: "特别长的发送者昵称 \(index + 1) 👩🏻‍💻",
            kind: kind,
            preview: previews[index % previews.count],
            createdAt: stamp,
            mentionMe: index % 17 == 0
        )
        return Chat(
            id: "chaos-chat-\(index)",
            type: isGroup ? "group" : "direct",
            title: title,
            avatar: index % 5 == 0 ? "" : StressAvatarFixture.path(1_900_000 + index),
            moodIcon: moods[index % moods.count].isEmpty ? nil : moods[index % moods.count],
            unread: unreadValues[index % unreadValues.count],
            pinned: index % 7 == 0,
            botRank: 9,
            oaId: isOfficial ? "chaos-oa-\(index % 6)" : nil,
            oaDigest: index % 19 == 0,
            qqLevel: index % 13 == 0 ? 64 : index % 3,
            memberCount: memberCount,
            memberIds: memberIds,
            onlineMemberIds: Array(memberIds.prefix(isGroup ? index % 5 : 1)),
            lastMessage: last,
            updatedAt: stamp,
            muted: index % 5 == 0,
            burn: index % 31 == 0,
            flagged: index % 37 == 0,
            announce: index % 23 == 0
                ? "置顶公告：这个群会同时出现图片、文件、长昵称、未读数字和状态徽标。"
                : nil,
            muteAll: index % 29 == 0,
            meMuted: index % 41 == 0
        )
    }
}
