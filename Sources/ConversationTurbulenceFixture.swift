import Foundation

/// Local-only live turbulence for the conversation-list page. It mutates
/// returned value snapshots, never `AppState.chats`, local caches or server
/// records, so the production list path remains untouched outside stress runs.
enum ConversationTurbulenceFixture {
    static let isActive = MessageTurbulenceFixture.isActive
    static let maxRows = 18
    static let cadenceNanoseconds: UInt64 = 180_000_000

    private static let payloads: [(kind: String, preview: String, sender: String)] = [
        ("text", "@我 消息乱流：昵称、时间、红点同时到达", "乱流成员 1"),
        ("text", "🌹 在附近海边拍了拍你", "乱流成员 2"),
        ("file", "[文件] 消息乱流-最终交付-final.pdf", "乱流成员 3"),
        ("audio", "[语音] 18″", "乱流成员 4"),
        ("image", "[图片]", "乱流成员 5"),
        ("text", "系统提示：消息顺序正在高频重排", "系统"),
        ("pat", "[拍了拍]", "乱流成员 6"),
        ("text", "@所有人 第 999 条乱流消息", "乱流成员 7"),
        ("redpacket", "[红包] 乱流红包", "乱流成员 8"),
        ("call", "[未接听语音通话]", "乱流成员 9")
    ]

    private static let unreadCounts = [0, 1, 17, 99, 137, 999]
    private static let activityBase = Date(timeIntervalSince1970: 1_800_000_000)

    static func mutate(_ chat: Chat, index: Int, tick: Int) -> Chat {
        guard isActive,
              index >= 0,
              index < maxRows,
              chat.stableOfficialIdentity == nil,
              (chat.bot ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { return chat }

        let phase = max(0, tick) + index
        let payload = payloads[phase % payloads.count]
        let previous = chat.lastMessage
        let rank = (index * 5 + max(0, tick) * 3) % maxRows
        let stamp = TimeFmt.isoFrac.string(
            from: activityBase.addingTimeInterval(-Double(rank) * 60)
        )
        let unread = unreadCounts[phase % unreadCounts.count]
        var next = chat
        next.unread = unread
        next.flagged = (phase % 4 == 0)
        next.muted = (phase % 5 == 1)
        next.lastMessage = LastMessage(
            id: "conversation-turbulence-\(tick)-\(index)",
            seq: previous?.seq,
            senderId: payload.sender == "系统" ? "system" : "stress-peer-\(phase % 8)",
            senderName: payload.sender,
            kind: payload.kind,
            preview: payload.preview,
            sticker: previous?.sticker,
            createdAt: stamp,
            mentionMe: payload.preview.contains("@我")
                || payload.preview.contains("@所有人")
        )
        next.updatedAt = stamp
        return next
    }
}
