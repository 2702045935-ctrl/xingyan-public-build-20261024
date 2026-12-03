import Foundation

/// Local-only live message storm for the first message-stress chat. The
/// fixture deliberately replays rows out of order and injects duplicate
/// client ids while every visual card and unread badge is present.
enum MessageTurbulenceFixture {
    static let isActive = StressTestConfiguration.messageTurbulence
    static let burstCount = 24
    static let burstSize = 60
    static let replayEvery = 7
    static let initialUnread = 137

    private static let image =
        "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Y9Zl1sAAAAASUVORK5CYII="
    private static let epoch = Date(timeIntervalSince1970: 1_795_622_400)
    private static let formatter = ISO8601DateFormatter()

    static func chatID() -> String {
        MessageStressFixture.chatID(0)
    }

    static func burst(index: Int, myId: String) -> [Message] {
        guard isActive else { return [] }
        let burst = max(0, index)
        let me = myId.isEmpty ? "stress-self" : myId
        var rows: [Message] = []
        rows.reserveCapacity(burstSize + 1)

        for logical in 0..<burstSize {
            let ordinal = burst * burstSize + logical
            rows.append(message(ordinal: ordinal, myId: me))
        }

        let ordered = (0..<burstSize).map {
            ($0 * 17 + burst * 13) % burstSize
        }.map { rows[$0] }

        guard burst > 0, ordered.count > replayEvery else {
            return ordered
        }
        // Replay an already-rendered row after its original position. The UI
        // must replace it in place, not append a duplicate bubble.
        let previous = message(
            ordinal: (burst - 1) * burstSize + (burst % burstSize),
            myId: me
        )
        var replay = ordered
        replay.insert(previous, at: min(replayEvery, replay.count))
        return replay
    }

    private static func message(ordinal: Int, myId: String) -> Message {
        let mine = ordinal % 11 == 0
        let sender = mine ? myId : "stress-peer-\(ordinal % 8)"
        let createdAt = formatter.string(
            from: epoch.addingTimeInterval(Double(ordinal) * 0.18)
        )
        let kindCycle = ordinal % 21
        var kind = "text"
        var content = "消息乱流 #\(ordinal)"
        var mentions: [String]? = nil
        var mentionAll: Bool? = nil
        var recalled: Bool? = nil
        var quote: QuoteRef? = nil
        var call: CallMeta? = nil

        switch kindCycle {
        case 1:
            content = "@我 消息乱流里也要保证昵称、时间、红点和气泡不互相挤压。第 \(ordinal) 条。"
            mentions = [myId]
        case 2:
            kind = "image"
            content = image
        case 3:
            content = "这是一条很长的乱流消息。图片、文件、位置、转账、红包和系统通知会在同一时间涌入；滚动锚点不能跳动，旧消息不能重复，新消息也不能被旧分片覆盖。第 \(ordinal) 条。"
        case 4:
            kind = "images"
            content = "{\"paths\":[\"\(image)\",\"\(image)\",\"\(image)\",\"\(image)\"]}"
        case 5:
            kind = "video"
            content = "{\"seconds\":\(9 + ordinal % 30),\"w\":720,\"h\":1280,\"cover\":\"\(image)\",\"url\":\"/uploads/turbulence-video-\(ordinal).mp4\"}"
        case 6:
            kind = "audio"
            content = "{\"url\":\"/uploads/turbulence-audio-\(ordinal).m4a\",\"seconds\":\(5 + ordinal % 52),\"bytes\":\(32_000 + ordinal % 100_000)}"
        case 7:
            kind = "file"
            content = "{\"name\":\"消息乱流-最终交付-\(ordinal)-final.pdf\",\"size\":\(380_000 + ordinal % 1_800_000),\"url\":\"/uploads/turbulence-file-\(ordinal).pdf\"}"
        case 8:
            kind = "location"
            content = "{\"lat\":30.22537,\"lng\":120.22706,\"name\":\"乱流位置 \(ordinal)\",\"addr\":\"杭州市滨江区滨盛路\"}"
        case 9:
            kind = "transfer"
            let status = ["pending", "received", "refunded", "failed"][ordinal % 4]
            content = "{\"id\":\"turbulence-transfer-\(ordinal)\",\"amount\":\(Double(ordinal % 300) + 0.88),\"note\":\"状态重放\",\"status\":\"\(status)\",\"method\":\"balance\",\"fromId\":\"\(sender)\",\"toId\":\"\(myId)\"}"
        case 10:
            kind = "redpacket"
            let done = ordinal % 3 == 0
            content = "{\"id\":\"turbulence-rp-\(ordinal)\",\"total\":\(ordinal % 200 + 1),\"count\":\(ordinal % 6 + 1),\"claimedCount\":\(done ? 2 : 0),\"claimedIds\":\(done ? "[\"\(myId)\"]" : "[]"),\"type\":\"lucky\",\"note\":\"乱流红包\",\"status\":\"\(done ? "done" : "pending")\",\"expired\":false,\"coverColor\":\"#8E1412\",\"fromId\":\"\(sender)\",\"fromName\":\"乱流成员\"}"
        case 11:
            kind = "call"
            content = ordinal % 2 == 0 ? "通话已取消" : "未接听语音通话"
            call = CallMeta(
                media: ordinal % 3 == 0 ? "video" : "voice",
                state: ordinal % 2 == 0 ? "cancelled" : "missed",
                secs: 0,
                from: sender,
                to: myId
            )
        case 12:
            kind = "system"
            content = ordinal % 2 == 0
                ? "系统提示：乱流消息已重新排序"
                : "你被邀请加入了消息乱流压力夹"
        case 13:
            content = "这是引用消息 #\(ordinal)"
            quote = QuoteRef(
                id: "turbulence-message-\(max(0, ordinal - 1))",
                who: "乱流成员",
                text: "被引用的乱流消息",
                kind: "text",
                thumb: nil
            )
        case 14:
            kind = "pat"
            content = "{\"from\":\"\(sender)\",\"to\":\"\(myId)\",\"fn\":\"乱流成员\",\"tn\":\"我\",\"tt\":\"拍了拍你\"}"
        case 15:
            kind = "gift"
            content = "{\"id\":\"turbulence-gift-\(ordinal)\",\"name\":\"星光花束\",\"icon\":\"💐\",\"price\":\(ordinal % 20 + 1)}"
        case 16:
            kind = "card"
            content = "{\"username\":\"storm\(ordinal % 20)\",\"name\":\"乱流名片 \(ordinal)\",\"userId\":\"\(sender)\",\"avatar\":\"\(image)\"}"
        case 17:
            kind = "music"
            content = "{\"title\":\"乱流里的歌 \(ordinal)\",\"url\":\"/uploads/turbulence-music-\(ordinal).mp3\"}"
        case 18:
            kind = "miniapp"
            content = "{\"name\":\"乱流小游戏\",\"icon\":\"🎮\",\"action\":\"立即玩\",\"url\":\"/games/05-doudizhu/index.html\",\"id\":\"storm-game\",\"desc\":\"消息乱流中启动\",\"cover\":\"\(image)\",\"kind\":\"game\"}"
        case 19:
            kind = "announce"
            content = "📢 消息乱流公告：红点、引用、系统消息和卡片会同时出现。"
        case 20:
            kind = "mall"
            content = "{\"id\":\"turbulence-mall-\(ordinal)\",\"shop\":\"乱流商店\",\"em\":\"⚡️\",\"price\":\(ordinal % 80 + 9),\"orig\":99,\"img\":\"\(image)\",\"title\":\"乱流商品 \(ordinal)\"}"
        default:
            if ordinal % 5 == 0 {
                content = "@所有人 第 \(ordinal) 条乱流消息"
                mentionAll = true
                mentions = [myId]
            } else if ordinal % 9 == 0 {
                content = "这条乱流消息会被撤回"
                recalled = true
            }
        }

        return Message(
            id: "turbulence-message-\(ordinal)",
            clientId: "turbulence-client-\(ordinal)",
            chatId: MessageStressFixture.chatID(0),
            seq: MessageStressFixture.count + ordinal + 1,
            senderId: kind == "system" ? "system" : sender,
            kind: kind,
            content: content,
            createdAt: createdAt,
            recalled: recalled,
            quote: quote,
            burn: false,
            burnAt: nil,
            senderName: kind == "system"
                ? "系统"
                : (mine ? "我" : "乱流成员 \(ordinal % 8 + 1)"),
            senderAvatar: kind == "system" ? nil : StressAvatarFixture.path(ordinal),
            call: call,
            mentions: mentions,
            mentionAll: mentionAll,
            imgW: nil,
            imgH: nil
        )
    }
}
