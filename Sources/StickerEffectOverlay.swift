import SwiftUI
import UIKit
import QuartzCore

enum StickerFullscreenEffect: String, Equatable {
    case bomb
    case firework
    case confetti
    case hearts
    case petals
    case balloons
    case stars
    case gift
    case bubbles
    case rainbow
    case snow
    case music
    case fire
    case echo
    case spotlight
    case lasers

    var duration: TimeInterval {
        switch self {
        case .bomb: return 3.25
        case .firework: return 10.65
        case .confetti: return 2.90
        case .hearts: return 2.80
        case .petals: return 2.25
        case .balloons: return 4.60
        case .stars: return 1.85
        case .gift: return 2.35
        case .bubbles: return 2.25
        case .rainbow: return 1.95
        case .snow: return 2.55
        case .music: return 2.35
        case .fire: return 3.60
        case .echo: return 2.20
        case .spotlight: return 2.45
        case .lasers: return 2.15
        }
    }

    static func detect(
        in raw: String,
        stickerPath: Bool = false
    ) -> StickerFullscreenEffect? {
        guard !raw.isEmpty else { return nil }
        if stickerPath {
            let decoded = raw.removingPercentEncoding ?? raw
            let lower = decoded.lowercased()
            if lower.contains("bomb")
                || lower.contains("boom")
                || decoded.contains("炸弹") {
                return .bomb
            }
            if lower.contains("firework")
                || decoded.contains("烟花") {
                return .firework
            }
            if lower.contains("confetti")
                || lower.contains("celebrat")
                || decoded.contains("庆祝") {
                return .confetti
            }
            if lower.contains("petal")
                || lower.contains("rose")
                || lower.contains("flower")
                || lower.contains("花瓣")
                || decoded.contains("玫瑰") {
                return .petals
            }
            if lower.contains("balloon")
                || decoded.contains("气球") {
                return .balloons
            }
            if lower.contains("gift")
                || lower.contains("present")
                || decoded.contains("礼物") {
                return .gift
            }
            if lower.contains("bubble")
                || lower.contains("cheers")
                || decoded.contains("干杯") {
                return .bubbles
            }
            if lower.contains("rainbow")
                || decoded.contains("彩虹") {
                return .rainbow
            }
            if lower.contains("snow")
                || lower.contains("flake")
                || decoded.contains("雪花") {
                return .snow
            }
            if lower.contains("music")
                || lower.contains("note")
                || decoded.contains("音符") {
                return .music
            }
            if lower.contains("flame")
                || lower.contains("fire")
                || decoded.contains("火焰") {
                return .fire
            }
            if lower.contains("heart")
                || lower.contains("love")
                || decoded.contains("爱心") {
                return .hearts
            }
            return nil
        }

        // 全屏动效只由单条表情触发；普通句子里夹一个表情不打断聊天。
        let compact = raw
            .replacingOccurrences(of: "\u{FE0F}", with: "")
            .components(separatedBy: .whitespacesAndNewlines)
            .joined()
        if compact == "💣"
            || compact == "💥"
            || compact == "[炸弹]" {
            return .bomb
        }
        if compact == "🎆"
            || compact == "🎇"
            || compact == "🧨"
            || compact == "[烟花]" {
            return .firework
        }
        if compact == "🎉"
            || compact == "🎊"
            || compact == "🥳"
            || compact == "[庆祝]" {
            return .confetti
        }
        if compact == "🌹" || compact == "[玫瑰]" {
            return .petals
        }
        if compact == "🎈" || compact == "[气球]" {
            return .balloons
        }
        if compact == "✨"
            || compact == "🌟"
            || compact == "⭐"
            || compact == "💫"
            || compact == "🌠" {
            return .stars
        }
        if compact == "🎁" || compact == "[礼物]" {
            return .gift
        }
        if compact == "🫧"
            || compact == "🍻"
            || compact == "🥂" {
            return .bubbles
        }
        if compact == "🌈" || compact == "[彩虹]" {
            return .rainbow
        }
        if compact == "❄"
            || compact == "☃"
            || compact == "⛄"
            || compact == "[雪花]" {
            return .snow
        }
        if compact == "🎵"
            || compact == "🎶"
            || compact == "🎼"
            || compact == "[音符]" {
            return .music
        }
        if compact == "🔥" || compact == "[火焰]" {
            return .fire
        }
        if compact == "❤"
            || compact == "💖"
            || compact == "💗"
            || compact == "💓"
            || compact == "💕"
            || compact == "💞"
            || compact == "💝"
            || compact == "💋"
            || compact == "😘"
            || compact == "🥰"
            || compact == "[爱心]" {
            return .hearts
        }
        return nil
    }
}

/// Every other single emoji or sticker gets a bounded, reusable native
/// micro-reaction. This keeps the thirteen fullscreen effects special while
/// making the complete emoji panel feel alive.
struct StickerEmojiEffect: Equatable {
    enum Motion: Equatable {
        case bounce
        case pulse
        case press
        case swing
        case glide
        case drift
        case drop
        case sparkle
        case flip
        case spin
        case tremble
        case sink
        case pop
        case lunar
        case solar
        case slash
        case heartbreak
        case cold
        case lightning

        /// One shared semantic palette keeps panel previews, message
        /// reactions and full-screen motion signatures in the same system.
        var accentColor: UIColor {
            switch self {
            case .bounce: return UIColor(hex: 0xFFD66B)
            case .pulse: return UIColor(hex: 0xFF77AE)
            case .press: return UIColor(hex: 0x7CE7C4)
            case .swing: return UIColor(hex: 0x79D9FF)
            case .glide: return UIColor(hex: 0x7FC8FF)
            case .drift: return UIColor(hex: 0xFF8ABD)
            case .drop: return UIColor(hex: 0xFFB35C)
            case .sparkle: return UIColor(hex: 0x7CFFD0)
            case .flip: return UIColor(hex: 0x7AA7FF)
            case .spin: return UIColor(hex: 0xB7A4FF)
            case .tremble: return UIColor(hex: 0xFF7777)
            case .sink: return UIColor(hex: 0x99ADDE)
            case .pop: return UIColor(hex: 0xFFE16B)
            case .lunar: return UIColor(hex: 0xAFC8FF)
            case .solar: return UIColor(hex: 0xFFD15A)
            case .slash: return UIColor(hex: 0xE6F6FF)
            case .heartbreak: return UIColor(hex: 0xFF6B8A)
            case .cold: return UIColor(hex: 0x9BE7FF)
            case .lightning: return UIColor(hex: 0xBFE6FF)
            }
        }

        /// Drives shockwave amplitude, secondary particle weight and haptics.
        /// Quiet motions still get the complete choreography, just at a lower
        /// impact level than a drop, pop or slash.
        var impactStrength: CGFloat {
            switch self {
            case .bounce: return 0.58
            case .pulse: return 0.46
            case .press: return 0.86
            case .swing: return 0.38
            case .glide: return 0.30
            case .drift: return 0.22
            case .drop: return 0.76
            case .sparkle: return 0.42
            case .flip: return 0.48
            case .spin: return 0.44
            case .tremble: return 0.82
            case .sink: return 0.26
            case .pop: return 0.94
            case .lunar: return 0.30
            case .solar: return 0.52
            case .slash: return 0.90
            case .heartbreak: return 0.72
            case .cold: return 0.36
            case .lightning: return 0.96
            }
        }
    }

    let glyph: String
    let motion: Motion

    var duration: TimeInterval {
        switch motion {
        case .bounce: return 0.92
        case .pulse: return 0.98
        case .press: return 0.78
        case .swing: return 0.88
        case .glide: return 0.98
        case .drift: return 1.02
        case .drop: return 0.90
        case .sparkle: return 1.00
        case .flip: return 0.96
        case .spin: return 1.02
        case .tremble: return 0.72
        case .sink: return 1.12
        case .pop: return 0.76
        case .lunar: return 1.22
        case .solar: return 1.12
        case .slash: return 0.84
        case .heartbreak: return 1.30
        case .cold: return 1.86
        case .lightning: return 2.85
        }
    }

    private static let angryGlyphs: Set<String> = [
        "😡", "😠", "😤", "🤬", "👿", "😈", "💢"
    ]
    private static let sadGlyphs: Set<String> = [
        "😢", "😭", "🥲", "😞", "😔", "😟", "😕", "🙁", "☹",
        "😣", "😖", "😫", "😩", "🥺", "😥", "😿", "🥹", "😮‍💨",
        "🥀", "🫠"
    ]
    private static let fearGlyphs: Set<String> = [
        "😨", "😰", "😱", "😳"
    ]
    private static let surpriseGlyphs: Set<String> = [
        "😲", "😮", "😯", "😦", "😧", "🤯", "🫨"
    ]
    private static let sleepGlyphs: Set<String> = [
        "😴", "😪", "🥱", "🤤", "🛌", "💤"
    ]
    private static let sickGlyphs: Set<String> = [
        "🤢", "🤮", "🤧", "😷", "🤒", "🤕", "🤥", "😵", "🥴"
    ]
    private static let loveGlyphs: Set<String> = [
        "❤", "🧡", "💛", "💚", "💙", "💜", "🖤", "🤍", "🤎",
        "💕", "💞", "💓", "💗", "💖", "💘", "💝", "💟", "❣",
        "💌", "💋", "😍", "🥰", "😘", "😗", "😙", "😚", "🤗",
        "🫶", "💑", "💏", "😻", "🫀", "☺"
    ]
    private static let joyGlyphs: Set<String> = [
        "😀", "😃", "😄", "😁", "😆", "😅", "😂", "🤣", "😊",
        "😇", "🙂", "😉", "😋", "😛", "😝", "😜", "🤪", "🤩",
        "🥳", "🤠", "😸", "😹", "😺", "😽", "🙈"
    ]
    private static let neutralGlyphs: Set<String> = [
        "🤔", "🤨", "🧐", "🤓", "😏", "😒", "🙄", "😐", "😑",
        "😶", "😬", "🥸", "🕵", "👀"
    ]
    private static let handWaveGlyphs: Set<String> = [
        "👋", "🤚", "🖐", "✋", "🖖", "🤙", "🙅"
    ]
    private static let handPressGlyphs: Set<String> = [
        "👍", "👎", "👌", "🤌", "🤏", "👈", "👉", "👆", "👇",
        "☝", "👏", "🙌", "👐", "🤲", "🤝", "🙏", "✊", "👊",
        "🤛", "🤜", "🙇", "🫡", "🫰", "✍"
    ]
    private static let handPowerGlyphs: Set<String> = [
        "💪", "🦾", "✌", "🤞", "🤟", "🤘"
    ]
    private static let drinkGlyphs: Set<String> = [
        "🍺", "🍻", "🥂", "🍷", "🥃", "🍸", "🍹", "🍾", "🍶",
        "🧃", "🥤", "🧋", "🍼", "🥛"
    ]
    private static let coffeeGlyphs: Set<String> = ["☕", "🍵"]
    private static let birdGlyphs: Set<String> = [
        "🐔", "🐧", "🐦", "🐤", "🐣", "🐥", "🦆", "🦅", "🦉",
        "🦇", "🐝", "🐛", "🦋", "🦗", "🕷", "🦂", "🐞"
    ]
    private static let swimGlyphs: Set<String> = [
        "🐟", "🐠", "🐡", "🐬", "🐳", "🐋", "🦈", "🐊", "🐙",
        "🦑", "🦐", "🦞", "🦀", "🐢", "🐍", "🦎", "🐌"
    ]
    private static let movementGlyphs: Set<String> = [
        "🚶", "🧎", "🏃", "🏇", "🏂", "🏄", "🚣", "🏊", "🧗",
        "🚴", "⛹", "🤾", "🤺", "🛷", "⛸", "🎿", "🏋", "🤸"
    ]
    private static let danceGlyphs: Set<String> = [
        "💃", "🕺", "👯", "🧘", "🙆", "🙋", "🙍", "🙎", "🤦", "🤷",
        "💁", "🎅", "🤶"
    ]
    private static let checkGlyphs: Set<String> = ["✅", "✔", "☑"]
    private static let crossGlyphs: Set<String> = [
        "❌", "✖", "🚫", "⛔", "🛑"
    ]
    private static let alertGlyphs: Set<String> = [
        "❗", "❓", "‼", "⁉", "⚠", "💯"
    ]
    private static let bellGlyphs: Set<String> = [
        "🔔", "🔕", "📣", "📢", "🔇", "🔈", "🔉", "🔊"
    ]
    private static let speechGlyphs: Set<String> = ["💬", "💭", "🗯"]
    private static let cardGlyphs: Set<String> = ["🃏", "🎴", "🀄", "♠", "♣", "♦"]
    private static let spinGlyphs: Set<String> = [
        "🔄", "🌀", "➰", "➿", "☯", "🌪"
    ]
    private static let starGlyphs: Set<String> = [
        "✨", "🌟", "⭐", "💫", "🌠", "🌈", "🌹", "🌸", "🍀"
    ]

    static func detect(
        in raw: String,
        stickerPath: Bool = false
    ) -> StickerEmojiEffect? {
        if stickerPath {
            let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !clean.isEmpty else { return nil }
            if let motion = stickerMotion(for: clean) {
                return StickerEmojiEffect(glyph: "", motion: motion)
            }
            return StickerEmojiEffect(glyph: "", motion: .sparkle)
        }

        let compact = raw
            .replacingOccurrences(of: "\u{FE0F}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard compact.count == 1,
              let firstScalar = compact.unicodeScalars.first else { return nil }
        let hasEmoji = compact.unicodeScalars.contains { scalar in
            scalar.properties.isEmojiPresentation
                || (scalar.properties.isEmoji
                    && !(0x30...0x39).contains(scalar.value)
                    && scalar.value != 0x23
                    && scalar.value != 0x2A)
        }
        guard hasEmoji else { return nil }

        let value = firstScalar.value
        return StickerEmojiEffect(
            glyph: compact,
            motion: semanticMotion(for: compact, first: value)
        )
    }

    private static func semanticMotion(
        for glyph: String,
        first value: UInt32
    ) -> Motion {
        if value == 0x1F494 {
            return .heartbreak
        }
        if value == 0x1F976 || value == 0x1F9CA
            || value == 0x2744
            || value == 0x2603
            || value == 0x26C4
            || value == 0x1F328 {
            return .cold
        }
        if value == 0x26A1 || value == 0x26C8 || value == 0x1F329 {
            return .lightning
        }
        if (0x1F311...0x1F31D).contains(value) {
            return .lunar
        }
        if value == 0x2600
            || value == 0x263C
            || value == 0x1F31E
            || value == 0x1F506 {
            return .solar
        }
        if value == 0x1F52A
            || value == 0x1F5E1
            || value == 0x2694 {
            return .slash
        }
        if (0x1F1E6...0x1F1FF).contains(value) {
            return .flip
        }
        if loveGlyphs.contains(glyph)
            || (0x1F493...0x1F49F).contains(value)
            || value == 0x2764
            || value == 0x2665
            || value == 0x1F5A4
            || value == 0x1F9E1 {
            return .pulse
        }
        if angryGlyphs.contains(glyph) {
            return .tremble
        }
        if sadGlyphs.contains(glyph) {
            return .sink
        }
        if fearGlyphs.contains(glyph) {
            return .tremble
        }
        if surpriseGlyphs.contains(glyph) {
            return .pop
        }
        if sleepGlyphs.contains(glyph) {
            return .drift
        }
        if sickGlyphs.contains(glyph) {
            return .tremble
        }
        if glyph == "🙃" {
            return .flip
        }
        if glyph == "😎" {
            return .glide
        }
        if joyGlyphs.contains(glyph) {
            return .bounce
        }
        if neutralGlyphs.contains(glyph) {
            return .swing
        }
        if glyph == "🫡" || glyph == "🙇" {
            return .press
        }
        if glyph == "🤐" || glyph == "🤫" || glyph == "🆗" {
            return .press
        }
        if glyph == "👻" {
            return .drift
        }
        if glyph == "💀" {
            return .pop
        }
        if glyph == "💣" {
            return .tremble
        }

        if handWaveGlyphs.contains(glyph) {
            return .swing
        }
        if handPressGlyphs.contains(glyph) {
            return .press
        }
        if handPowerGlyphs.contains(glyph) {
            return .pulse
        }
        if (0x1F446...0x1F450).contains(value)
            || (0x1F90C...0x1F91F).contains(value)
            || (0x1FAF0...0x1FAF8).contains(value) {
            return .press
        }
        if value == 0x270B || value == 0x261D || value == 0x270D {
            return .swing
        }
        if (0x1F441...0x1F445).contains(value) {
            return value == 0x1F441 ? .glide : .swing
        }

        if glyph.contains("⚕") || glyph == "🫀" {
            return .pulse
        }
        if glyph.contains("✈") || glyph.contains("🚀") || glyph.contains("🚒") {
            return .glide
        }
        if glyph.contains("🔧") || glyph.contains("💻") {
            return .press
        }
        if glyph.contains("🍳") || glyph.contains("🏫")
            || glyph.contains("🎓") || glyph.contains("🌾") {
            return .swing
        }
        if movementGlyphs.contains(glyph) {
            return glyph == "🏋" ? .press : .glide
        }
        if danceGlyphs.contains(glyph) {
            return .swing
        }
        if (0x1F464...0x1F487).contains(value)
            || (0x1F930...0x1F93A).contains(value)
            || (0x1F9B5...0x1F9B9).contains(value)
            || (0x1F9CD...0x1F9DD).contains(value)
            || (0x1F9DE...0x1F9DF).contains(value) {
            return .swing
        }

        if birdGlyphs.contains(glyph)
            || (0x1F985...0x1F98B).contains(value)
            || (0x1F99A...0x1F99F).contains(value) {
            return .swing
        }
        if swimGlyphs.contains(glyph)
            || (0x1F419...0x1F433).contains(value)
            || (0x1F40A...0x1F40D).contains(value) {
            return .glide
        }
        if (0x1F400...0x1F43F).contains(value)
            || (0x1F980...0x1F9AE).contains(value)
            || (0x1FA80...0x1FA88).contains(value) {
            return .bounce
        }

        if coffeeGlyphs.contains(glyph) {
            return .drift
        }
        if drinkGlyphs.contains(glyph) {
            return .swing
        }
        if value == 0x1F336 {
            return .tremble
        }
        if (0x1F32D...0x1F37F).contains(value)
            || (0x1F950...0x1F96F).contains(value)
            || (0x1F9C0...0x1F9C9).contains(value)
            || value == 0x1F330
            || value == 0x1F33D
            || value == 0x1F345
            || (0x1F347...0x1F353).contains(value)
            || (0x1FAD0...0x1FAD6).contains(value) {
            return .drop
        }

        if value == 0x26BD || value == 0x26BE
            || value == 0x26F3
            || (0x1F3B0...0x1F3D3).contains(value)
            || (0x1F94A...0x1F94B).contains(value) {
            return .bounce
        }
        if value == 0x26AA || value == 0x26AB {
            return .pop
        }
        if value == 0x2614
            || (0x1F327...0x1F32B).contains(value)
            || value == 0x1F4A7
            || value == 0x1F30A {
            return .drop
        }
        if value == 0x2601
            || value == 0x26C5
            || (0x1F324...0x1F326).contains(value) {
            return .drift
        }
        if value == 0x1F32A || value == 0x1F32C || value == 0x1F4A8 {
            return .drift
        }
        if starGlyphs.contains(glyph) {
            return .sparkle
        }
        if value == 0x1F525 {
            return .tremble
        }

        if (0x2648...0x2653).contains(value) || value == 0x26CE {
            return .spin
        }
        if spinGlyphs.contains(glyph) {
            return .spin
        }
        if checkGlyphs.contains(glyph) {
            return .press
        }
        if crossGlyphs.contains(glyph) {
            return .tremble
        }
        if alertGlyphs.contains(glyph) {
            return .pop
        }
        if bellGlyphs.contains(glyph) {
            return .swing
        }
        if speechGlyphs.contains(glyph) {
            return .drift
        }
        if cardGlyphs.contains(glyph) {
            return .flip
        }
        if value == 0x1F381 || value == 0x1F382 || value == 0x1F9E7
            || value == 0x1F389 || value == 0x1F38A {
            return .bounce
        }
        if value == 0x1F388 {
            return .drift
        }
        if (0x1F380...0x1F39F).contains(value)
            || value == 0x1F56F
            || value == 0x1F9E8
            || value == 0x1F96E
            || value == 0x1F96F {
            return .sparkle
        }
        if value == 0x1F680 || value == 0x1F691 || value == 0x1F697
            || (0x1F680...0x1F6FF).contains(value) {
            return .glide
        }
        if (0x2190...0x21FF).contains(value)
            || (0x27F0...0x27FF).contains(value)
            || (0x2900...0x297F).contains(value) {
            return .glide
        }
        if value == 0x2795 || value == 0x2796 || value == 0x2797
            || value == 0x2705 || value == 0x2714 || value == 0x2611 {
            return .press
        }
        if value == 0x2728 || value == 0x2B50 {
            return .sparkle
        }
        if value == 0x1F4AF {
            return .pop
        }
        if value == 0x2122 || value == 0x00A9 || value == 0x00AE {
            return .press
        }
        if (0x1F4B0...0x1F4B8).contains(value) {
            return .sparkle
        }
        if (0x1F532...0x1F53B).contains(value)
            || (0x1F7E0...0x1F7EB).contains(value)
            || (0x25AA...0x25FE).contains(value) {
            return .pop
        }
        if (0x1F500...0x1F5FF).contains(value)
            || (0x2600...0x27BF).contains(value) {
            return .sparkle
        }
        return .bounce
    }

    private static func stickerMotion(for raw: String) -> Motion? {
        let decoded = (raw.removingPercentEncoding ?? raw).lowercased()
        let file = decoded.split(separator: "/").last.map(String.init) ?? decoded
        if let range = file.range(of: "emj2-") {
            let key = file[range.upperBound...]
                .replacingOccurrences(of: ".png", with: "")
            switch key {
            case "smile", "grin", "laugh", "joy", "rofl":
                return .bounce
            case "wink", "shy", "smirk", "think":
                return .swing
            case "love", "kiss", "heart":
                return .pulse
            case "cool":
                return .glide
            case "wow", "doubt":
                return .pop
            case "sweat":
                return .tremble
            case "shh":
                return .press
            case "cry", "sob":
                return .sink
            case "angry":
                return .tremble
            case "sleep":
                return .drift
            case "pray", "clap", "ok", "thumb":
                return .press
            case "money", "party", "redpacket":
                return .sparkle
            default:
                return nil
            }
        }
        for (token, motion) in [
            ("angry", Motion.tremble),
            ("cry", .sink),
            ("sob", .sink),
            ("laugh", .bounce),
            ("smile", .bounce),
            ("kiss", .pulse),
            ("heart", .pulse),
            ("clap", .press),
            ("pray", .press),
            ("ok", .press),
            ("thumb", .press),
            ("cool", .glide),
            ("sleep", .drift),
            ("wow", .pop),
            ("lightning", .lightning),
            ("thunder", .lightning),
            ("storm", .lightning),
            ("electric", .lightning)
        ] where file.contains(token) {
            return motion
        }
        return nil
    }
}

struct StickerEffectPlayback: Identifiable, Equatable {
    let id = UUID()
    let effect: StickerFullscreenEffect?
    let micro: StickerEmojiEffect?
    let origin: CGPoint?
    var text: String = ""
    var bubbleFrame: CGRect? = nil
    var playsFeedback: Bool = true

    init(effect: StickerFullscreenEffect, origin: CGPoint? = nil) {
        self.effect = effect
        self.micro = nil
        self.origin = origin
        self.bubbleFrame = nil
    }

    init(
        effect: StickerFullscreenEffect,
        origin: CGPoint?,
        bubbleFrame: CGRect?
    ) {
        self.effect = effect
        self.micro = nil
        self.origin = origin
        self.bubbleFrame = bubbleFrame
    }

    init(
        micro: StickerEmojiEffect,
        origin: CGPoint? = nil,
        bubbleFrame: CGRect? = nil
    ) {
        self.effect = nil
        self.micro = micro
        self.origin = origin
        self.bubbleFrame = bubbleFrame
    }

    var duration: TimeInterval {
        effect?.duration ?? micro?.duration ?? 0
    }
}

struct StickerEffectOverlay: View {
    let playback: StickerEffectPlayback
    let onAtmosphere: ((FireworkAtmospherePulse) -> Void)?
    let onFinished: (UUID) -> Void

    init(
        playback: StickerEffectPlayback,
        onAtmosphere: ((FireworkAtmospherePulse) -> Void)? = nil,
        onFinished: @escaping (UUID) -> Void
    ) {
        self.playback = playback
        self.onAtmosphere = onAtmosphere
        self.onFinished = onFinished
    }

    var body: some View {
        StickerEffectStageRepresentable(
            playback: playback,
            onAtmosphere: onAtmosphere,
            onFinished: onFinished
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

enum FireworkAtmospherePhase {
    case launch
    case burst
}

struct FireworkAtmospherePulse {
    let id = UUID()
    let color: UIColor
    let accent: UIColor
    let origin: CGPoint
    let intensity: CGFloat
    let depth: CGFloat
    let phase: FireworkAtmospherePhase
}

/// Environment layer for the Messages firework show. It adds color-synchronized
/// light onto the real conversation beneath it rather than drawing a separate
/// decorative card: bubbles, avatars, headers and the composer briefly pick up
/// the same explosion color while the show's Core Animation veil darkens them.
struct FireworkAtmosphereOverlay: View {
    let pulse: FireworkAtmospherePulse?
    let active: Bool
    let duration: TimeInterval

    var body: some View {
        FireworkAtmosphereStageRepresentable(
            pulse: pulse,
            active: active,
            duration: duration
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .blendMode(.plusLighter)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct FireworkAtmosphereStageRepresentable: UIViewRepresentable {
    let pulse: FireworkAtmospherePulse?
    let active: Bool
    let duration: TimeInterval

    final class Coordinator {
        var pulseID: UUID?
        var active = false
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> FireworkAtmosphereStageView {
        let view = FireworkAtmosphereStageView()
        view.setActive(active, duration: duration)
        context.coordinator.active = active
        return view
    }

    func updateUIView(
        _ view: FireworkAtmosphereStageView,
        context: Context
    ) {
        if context.coordinator.active != active {
            context.coordinator.active = active
            view.setActive(active, duration: duration)
        }
        guard active,
              let pulse,
              context.coordinator.pulseID != pulse.id else { return }
        context.coordinator.pulseID = pulse.id
        view.apply(pulse)
    }

    static func dismantleUIView(
        _ view: FireworkAtmosphereStageView,
        coordinator: Coordinator
    ) {
        view.stop()
        coordinator.active = false
        coordinator.pulseID = nil
    }
}

/// One reusable three-layer atmosphere rig. Per firework pulse it only
/// animates colors, opacity, scale and position on existing layers, keeping
/// the environment response allocation-free and off the SwiftUI layout path.
final class FireworkAtmosphereStageView: UIView {
    private let ambientWash = CAGradientLayer()
    private let burstGlow = CAGradientLayer()
    private let afterGlow = CAGradientLayer()
    private var isActive = false
    private var lastOrigin = CGPoint(x: 0.5, y: 0.34)
    private var stageScale: CGFloat = 1

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false

        ambientWash.type = .axial
        ambientWash.locations = [0, 0.28, 0.68, 1]
        ambientWash.startPoint = CGPoint(x: 0.5, y: 0.2)
        ambientWash.endPoint = CGPoint(x: 0.5, y: 1)
        ambientWash.opacity = 0

        burstGlow.type = .radial
        burstGlow.startPoint = CGPoint(x: 0.5, y: 0.5)
        burstGlow.endPoint = CGPoint(x: 1, y: 1)
        burstGlow.locations = [0, 0.10, 0.44, 1]
        burstGlow.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        burstGlow.opacity = 0

        afterGlow.type = .radial
        afterGlow.startPoint = CGPoint(x: 0.5, y: 0.5)
        afterGlow.endPoint = CGPoint(x: 1, y: 1)
        afterGlow.locations = [0, 0.22, 0.58, 1]
        afterGlow.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        afterGlow.opacity = 0

        layer.addSublayer(ambientWash)
        layer.addSublayer(burstGlow)
        layer.addSublayer(afterGlow)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        ambientWash.frame = bounds
        stageScale = min(
            1.55,
            max(0.86, min(bounds.width, bounds.height) / 390)
        )
        updateGlowFrames(origin: lastOrigin, depth: 1)
    }

    func setActive(_ active: Bool, duration: TimeInterval) {
        isActive = active
        _ = duration
        if !active { stop() }
    }

    func apply(_ pulse: FireworkAtmospherePulse) {
        guard isActive, bounds.width > 1, bounds.height > 1 else { return }
        lastOrigin = CGPoint(
            x: min(1, max(0, pulse.origin.x)),
            y: min(1, max(0, pulse.origin.y))
        )
        updateGlowFrames(origin: lastOrigin, depth: pulse.depth)

        let launch = pulse.phase == .launch
        let intensity = max(0.18, min(1, pulse.intensity))
        ambientWash.startPoint = CGPoint(
            x: lastOrigin.x,
            y: lastOrigin.y
        )
        ambientWash.endPoint = CGPoint(
            x: 1 - lastOrigin.x * 0.46,
            y: 1
        )
        ambientWash.colors = [
            pulse.color.withAlphaComponent(
                launch ? 0.20 : 0.44
            ).cgColor,
            pulse.accent.withAlphaComponent(
                launch ? 0.10 : 0.26
            ).cgColor,
            pulse.color.withAlphaComponent(0.08).cgColor,
            UIColor.clear.cgColor
        ]
        burstGlow.colors = [
            UIColor.white.withAlphaComponent(0.52).cgColor,
            pulse.color.withAlphaComponent(0.74).cgColor,
            pulse.accent.withAlphaComponent(0.34).cgColor,
            UIColor.clear.cgColor
        ]
        afterGlow.colors = [
            pulse.color.withAlphaComponent(0.30).cgColor,
            pulse.accent.withAlphaComponent(0.18).cgColor,
            pulse.color.withAlphaComponent(0.06).cgColor,
            UIColor.clear.cgColor
        ]

        ambientWash.removeAnimation(forKey: "firework.atmosphere.wash")
        let wash = CAKeyframeAnimation(keyPath: "opacity")
        if launch {
            wash.values = [0, 0.34, 0.18, 0]
            wash.keyTimes = [0, 0.24, 0.64, 1]
            wash.duration = 0.72
        } else {
            let peak = 0.56 + intensity * 0.42
            wash.values = [0, peak, peak * 0.58, peak * 0.18, 0]
            wash.keyTimes = [0, 0.07, 0.24, 0.58, 1]
            wash.duration = 1.18
        }
        wash.fillMode = .both
        wash.isRemovedOnCompletion = false
        ambientWash.add(wash, forKey: "firework.atmosphere.wash")

        burstGlow.removeAnimation(forKey: "firework.atmosphere.glow")
        let glowOpacity = CAKeyframeAnimation(keyPath: "opacity")
        glowOpacity.values = launch
            ? [0, 0.30, 0.16, 0]
            : [0, 0.98, 0.62, 0.18, 0]
        glowOpacity.keyTimes = launch
            ? [0, 0.28, 0.66, 1]
            : [0, 0.07, 0.22, 0.52, 1]
        glowOpacity.duration = launch ? 0.68 : 0.92
        glowOpacity.fillMode = .both
        glowOpacity.isRemovedOnCompletion = false
        let glowScale = CAKeyframeAnimation(keyPath: "transform.scale")
        glowScale.values = launch
            ? [0.20, 0.55, 0.82]
            : [0.16, 0.78, 1.16, 1.32]
        glowScale.keyTimes = launch
            ? [0, 0.50, 1]
            : [0, 0.24, 0.70, 1]
        glowScale.duration = glowOpacity.duration
        glowScale.fillMode = .both
        glowScale.isRemovedOnCompletion = false
        burstGlow.add(glowOpacity, forKey: "firework.atmosphere.glow.opacity")
        burstGlow.add(glowScale, forKey: "firework.atmosphere.glow.scale")

        afterGlow.removeAnimation(forKey: "firework.atmosphere.afterglow")
        let afterOpacity = CAKeyframeAnimation(keyPath: "opacity")
        afterOpacity.values = launch
            ? [0, 0.18, 0.08, 0]
            : [0, 0.64, 0.46, 0.22, 0]
        afterOpacity.keyTimes = launch
            ? [0, 0.30, 0.68, 1]
            : [0, 0.10, 0.36, 0.72, 1]
        afterOpacity.duration = launch ? 1.0 : 2.35
        afterOpacity.fillMode = .both
        afterOpacity.isRemovedOnCompletion = false
        let afterScale = CAKeyframeAnimation(keyPath: "transform.scale")
        afterScale.values = launch
            ? [0.35, 0.70, 0.92]
            : [0.38, 0.94, 1.24, 1.42]
        afterScale.keyTimes = launch
            ? [0, 0.52, 1]
            : [0, 0.30, 0.70, 1]
        afterScale.duration = afterOpacity.duration
        afterScale.fillMode = .both
        afterScale.isRemovedOnCompletion = false
        afterGlow.add(afterOpacity, forKey: "firework.atmosphere.after.opacity")
        afterGlow.add(afterScale, forKey: "firework.atmosphere.after.scale")
    }

    func stop() {
        isActive = false
        ambientWash.removeAllAnimations()
        burstGlow.removeAllAnimations()
        afterGlow.removeAllAnimations()
        ambientWash.opacity = 0
        burstGlow.opacity = 0
        afterGlow.opacity = 0
    }

    private func updateGlowFrames(origin: CGPoint, depth: CGFloat) {
        let target = CGPoint(
            x: bounds.width * origin.x,
            y: bounds.height * origin.y
        )
        let resolvedDepth = min(1.22, max(0.76, depth))
        let burstSide = 420 * stageScale * resolvedDepth
        burstGlow.bounds = CGRect(
            x: 0,
            y: 0,
            width: burstSide,
            height: burstSide
        )
        burstGlow.position = target
        let afterSide = 660 * stageScale * resolvedDepth
        afterGlow.bounds = CGRect(
            x: 0,
            y: 0,
            width: afterSide,
            height: afterSide
        )
        afterGlow.position = CGPoint(
            x: target.x,
            y: target.y - 22 * stageScale
        )
    }
}

struct StickerEffectStageRepresentable: UIViewRepresentable {
    let playback: StickerEffectPlayback
    let onAtmosphere: ((FireworkAtmospherePulse) -> Void)?
    let onFinished: (UUID) -> Void

    init(
        playback: StickerEffectPlayback,
        onAtmosphere: ((FireworkAtmospherePulse) -> Void)? = nil,
        onFinished: @escaping (UUID) -> Void
    ) {
        self.playback = playback
        self.onAtmosphere = onAtmosphere
        self.onFinished = onFinished
    }

    final class Coordinator {
        var token: UUID?
        var onFinished: ((UUID) -> Void)?
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> StickerEffectStageView {
        StickerEffectStageView()
    }

    func updateUIView(_ view: StickerEffectStageView,
                      context: Context) {
        context.coordinator.onFinished = onFinished
        guard context.coordinator.token != playback.id else { return }
        context.coordinator.token = playback.id
        let localOrigin = playback.origin.map {
            view.convert($0, from: nil)
        }
        let localBubbleFrame = playback.bubbleFrame.map {
            view.convert($0, from: nil)
        }
        view.play(
            playback: playback,
            origin: localOrigin,
            bubbleFrame: localBubbleFrame,
            token: playback.id,
            onAtmosphere: onAtmosphere
        ) { finished in
            context.coordinator.onFinished?(finished)
        }
    }

    static func dismantleUIView(
        _ view: StickerEffectStageView,
        coordinator: Coordinator
    ) {
        view.stop()
        coordinator.token = nil
    }
}

private enum StickerParticleArt {
    static let glow: CGImage = makeGlow()
    static let flame: CGImage = makeFlame()
    static let spark: CGImage = makeSpark()
    static let heart: CGImage = makeHeart()
    static let confetti: CGImage = makeConfetti()
    static let confettiRibbon: CGImage = makeConfettiRibbon()
    static let confettiDisc: CGImage = makeConfettiDisc()
    static let petal: CGImage = makePetal()
    static let balloon: CGImage = makeBalloon()
    static let star: CGImage = makeStar()
    static let bubble: CGImage = makeBubble()
    static let snowflake: CGImage = makeSnowflake()
    static let musicNote: CGImage = makeMusicNote()

    private static func makeGlow() -> CGImage {
        let side: CGFloat = 40
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { context in
            let colors = [
                UIColor.white.withAlphaComponent(0.95).cgColor,
                UIColor.white.withAlphaComponent(0.55).cgColor,
                UIColor.white.withAlphaComponent(0).cgColor
            ] as CFArray
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 0.34, 1]
            ) {
                let center = CGPoint(x: side / 2, y: side / 2)
                context.cgContext.drawRadialGradient(
                    gradient,
                    startCenter: center,
                    startRadius: 0,
                    endCenter: center,
                    endRadius: side / 2,
                    options: []
                )
            }
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeFlame() -> CGImage {
        let size = CGSize(width: 46, height: 72)
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: size,
            format: format
        ).image { context in
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 23, y: 69))
            path.addCurve(
                to: CGPoint(x: 6, y: 45),
                controlPoint1: CGPoint(x: 15, y: 65),
                controlPoint2: CGPoint(x: 7, y: 56)
            )
            path.addCurve(
                to: CGPoint(x: 18, y: 25),
                controlPoint1: CGPoint(x: 6, y: 36),
                controlPoint2: CGPoint(x: 14, y: 31)
            )
            path.addCurve(
                to: CGPoint(x: 25, y: 4),
                controlPoint1: CGPoint(x: 20, y: 17),
                controlPoint2: CGPoint(x: 24, y: 11)
            )
            path.addCurve(
                to: CGPoint(x: 39, y: 35),
                controlPoint1: CGPoint(x: 33, y: 10),
                controlPoint2: CGPoint(x: 38, y: 22)
            )
            path.addCurve(
                to: CGPoint(x: 35, y: 55),
                controlPoint1: CGPoint(x: 40, y: 44),
                controlPoint2: CGPoint(x: 39, y: 49)
            )
            path.addCurve(
                to: CGPoint(x: 23, y: 69),
                controlPoint1: CGPoint(x: 33, y: 63),
                controlPoint2: CGPoint(x: 28, y: 68)
            )
            path.close()

            context.cgContext.saveGState()
            context.cgContext.addPath(path.cgPath)
            context.cgContext.clip()
            let colors = [
                UIColor.white.withAlphaComponent(0.34).cgColor,
                UIColor.white.withAlphaComponent(0.94).cgColor,
                UIColor.white.withAlphaComponent(0.82).cgColor
            ] as CFArray
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 0.46, 1]
            ) {
                context.cgContext.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 23, y: 4),
                    end: CGPoint(x: 23, y: 69),
                    options: []
                )
            }
            context.cgContext.restoreGState()
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeSpark() -> CGImage {
        let side: CGFloat = 24
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { context in
            let colors = [
                UIColor.white.cgColor,
                UIColor.white.withAlphaComponent(0.92).cgColor,
                UIColor.white.withAlphaComponent(0.28).cgColor,
                UIColor.white.withAlphaComponent(0).cgColor
            ] as CFArray
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 0.24, 0.58, 1]
            ) {
                let center = CGPoint(x: side / 2, y: side / 2)
                context.cgContext.drawRadialGradient(
                    gradient,
                    startCenter: center,
                    startRadius: 0,
                    endCenter: center,
                    endRadius: side / 2,
                    options: []
                )
            }
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeHeart() -> CGImage {
        let side: CGFloat = 64
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { _ in
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 32, y: 56))
            path.addCurve(
                to: CGPoint(x: 6, y: 25),
                controlPoint1: CGPoint(x: 13, y: 45),
                controlPoint2: CGPoint(x: 4, y: 34)
            )
            path.addCurve(
                to: CGPoint(x: 32, y: 18),
                controlPoint1: CGPoint(x: 8, y: 7),
                controlPoint2: CGPoint(x: 25, y: 8)
            )
            path.addCurve(
                to: CGPoint(x: 58, y: 25),
                controlPoint1: CGPoint(x: 39, y: 8),
                controlPoint2: CGPoint(x: 56, y: 7)
            )
            path.addCurve(
                to: CGPoint(x: 32, y: 56),
                controlPoint1: CGPoint(x: 60, y: 34),
                controlPoint2: CGPoint(x: 51, y: 45)
            )
            path.close()
            UIColor.white.setFill()
            path.fill()
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeConfetti() -> CGImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: 20, height: 14),
            format: format
        ).image { context in
            let rect = CGRect(x: 2, y: 2, width: 16, height: 10)
            let path = UIBezierPath(
                roundedRect: rect,
                cornerRadius: 2.8
            )
            let colors = [
                UIColor.white.cgColor,
                UIColor(white: 0.84, alpha: 1).cgColor,
                UIColor(white: 0.68, alpha: 1).cgColor
            ] as CFArray
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 0.56, 1]
            ) {
                context.cgContext.saveGState()
                path.addClip()
                context.cgContext.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 3, y: 2),
                    end: CGPoint(x: 17, y: 12),
                    options: []
                )
                context.cgContext.restoreGState()
            }
            UIColor.white.withAlphaComponent(0.74).setFill()
            UIBezierPath(
                roundedRect: CGRect(x: 4.2, y: 3.2, width: 10.6, height: 2),
                cornerRadius: 1
            ).fill()
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeConfettiRibbon() -> CGImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: 32, height: 13),
            format: format
        ).image { _ in
            let ribbon = UIBezierPath()
            ribbon.move(to: CGPoint(x: 2, y: 8.6))
            ribbon.addCurve(
                to: CGPoint(x: 30, y: 4.4),
                controlPoint1: CGPoint(x: 9, y: 0.4),
                controlPoint2: CGPoint(x: 21, y: 12.6)
            )
            ribbon.lineWidth = 4.2
            ribbon.lineCapStyle = .round
            UIColor(white: 0.84, alpha: 1).setStroke()
            ribbon.stroke()
            let highlight = UIBezierPath()
            highlight.move(to: CGPoint(x: 3, y: 7.8))
            highlight.addCurve(
                to: CGPoint(x: 29, y: 4.0),
                controlPoint1: CGPoint(x: 10, y: 0.6),
                controlPoint2: CGPoint(x: 20, y: 11.6)
            )
            highlight.lineWidth = 1.45
            highlight.lineCapStyle = .round
            UIColor.white.withAlphaComponent(0.88).setStroke()
            highlight.stroke()
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeConfettiDisc() -> CGImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: 16, height: 16),
            format: format
        ).image { _ in
            UIColor(white: 0.88, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: 2, y: 2, width: 12, height: 12)).fill()
            UIColor.white.withAlphaComponent(0.82).setFill()
            UIBezierPath(ovalIn: CGRect(x: 4, y: 3.4, width: 5.5, height: 3.2)).fill()
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makePetal() -> CGImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: 44, height: 62),
            format: format
        ).image { context in
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 22, y: 58))
            path.addCurve(
                to: CGPoint(x: 5, y: 30),
                controlPoint1: CGPoint(x: 12, y: 50),
                controlPoint2: CGPoint(x: 3, y: 40)
            )
            path.addCurve(
                to: CGPoint(x: 22, y: 8),
                controlPoint1: CGPoint(x: 7, y: 16),
                controlPoint2: CGPoint(x: 16, y: 8)
            )
            path.addCurve(
                to: CGPoint(x: 39, y: 30),
                controlPoint1: CGPoint(x: 29, y: 8),
                controlPoint2: CGPoint(x: 38, y: 17)
            )
            path.addCurve(
                to: CGPoint(x: 22, y: 58),
                controlPoint1: CGPoint(x: 41, y: 41),
                controlPoint2: CGPoint(x: 32, y: 50)
            )
            path.close()
            UIColor.white.setFill()
            path.fill()
            context.cgContext.saveGState()
            path.addClip()
            let highlight = UIBezierPath(
                ovalIn: CGRect(x: 9, y: 17, width: 10, height: 22)
            )
            UIColor.white.withAlphaComponent(0.42).setFill()
            highlight.fill()
            context.cgContext.restoreGState()
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeBalloon() -> CGImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: 48, height: 64),
            format: format
        ).image { _ in
            UIColor.white.setFill()
            let body = UIBezierPath()
            body.move(to: CGPoint(x: 24, y: 49))
            body.addCurve(
                to: CGPoint(x: 7, y: 23),
                controlPoint1: CGPoint(x: 12, y: 40),
                controlPoint2: CGPoint(x: 5, y: 32)
            )
            body.addCurve(
                to: CGPoint(x: 24, y: 5),
                controlPoint1: CGPoint(x: 6, y: 11),
                controlPoint2: CGPoint(x: 14, y: 5)
            )
            body.addCurve(
                to: CGPoint(x: 41, y: 23),
                controlPoint1: CGPoint(x: 34, y: 5),
                controlPoint2: CGPoint(x: 42, y: 11)
            )
            body.addCurve(
                to: CGPoint(x: 24, y: 49),
                controlPoint1: CGPoint(x: 43, y: 32),
                controlPoint2: CGPoint(x: 36, y: 40)
            )
            body.close()
            body.fill()
            let knot = UIBezierPath()
            knot.move(to: CGPoint(x: 21, y: 48))
            knot.addLine(to: CGPoint(x: 27, y: 48))
            knot.addLine(to: CGPoint(x: 24, y: 55))
            knot.close()
            knot.fill()
            let string = UIBezierPath()
            string.move(to: CGPoint(x: 24, y: 54))
            string.addCurve(
                to: CGPoint(x: 26, y: 63),
                controlPoint1: CGPoint(x: 26, y: 57),
                controlPoint2: CGPoint(x: 22, y: 60)
            )
            UIColor.white.withAlphaComponent(0.42).setStroke()
            string.lineWidth = 0.9
            string.lineCapStyle = .round
            string.stroke()
            UIColor.white.withAlphaComponent(0.48).setFill()
            UIBezierPath(
                ovalIn: CGRect(x: 13, y: 11, width: 7, height: 14)
            ).fill()
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeStar() -> CGImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: 48, height: 48),
            format: format
        ).image { _ in
            let path = UIBezierPath()
            let center = CGPoint(x: 24, y: 24)
            let outer: CGFloat = 19
            let inner: CGFloat = 8.2
            for index in 0..<10 {
                let radius = index.isMultiple(of: 2) ? outer : inner
                let angle = -CGFloat.pi / 2
                    + CGFloat(index) * CGFloat.pi / 5
                let point = CGPoint(
                    x: center.x + cos(angle) * radius,
                    y: center.y + sin(angle) * radius
                )
                if index == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
            path.close()
            path.lineJoinStyle = .round
            path.lineWidth = 3
            UIColor.white.setFill()
            UIColor.white.setStroke()
            path.fill()
            path.stroke()
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeBubble() -> CGImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: 64, height: 64),
            format: format
        ).image { _ in
            let circle = UIBezierPath(
                ovalIn: CGRect(x: 5, y: 5, width: 54, height: 54)
            )
            UIColor.white.withAlphaComponent(0.10).setFill()
            circle.fill()
            UIColor.white.withAlphaComponent(0.88).setStroke()
            circle.lineWidth = 3
            circle.stroke()
            UIColor.white.withAlphaComponent(0.62).setFill()
            UIBezierPath(
                ovalIn: CGRect(x: 15, y: 12, width: 18, height: 10)
            ).fill()
            UIColor.white.withAlphaComponent(0.35).setFill()
            UIBezierPath(
                ovalIn: CGRect(x: 16, y: 43, width: 7, height: 7)
            ).fill()
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeSnowflake() -> CGImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: 64, height: 64),
            format: format
        ).image { context in
            let cg = context.cgContext
            cg.setStrokeColor(UIColor.white.cgColor)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)
            let center = CGPoint(x: 32, y: 32)
            for index in 0..<6 {
                let angle = CGFloat(index) * .pi / 3 - .pi / 2
                let direction = CGPoint(x: cos(angle), y: sin(angle))
                let end = CGPoint(
                    x: center.x + direction.x * 25,
                    y: center.y + direction.y * 25
                )
                cg.setLineWidth(3.2)
                cg.move(to: center)
                cg.addLine(to: end)
                cg.strokePath()
                let branchBase = CGPoint(
                    x: center.x + direction.x * 16,
                    y: center.y + direction.y * 16
                )
                for branchAngle in [-0.82, 0.82] {
                    let a = angle + CGFloat(branchAngle)
                    let branchEnd = CGPoint(
                        x: branchBase.x + cos(a) * 7,
                        y: branchBase.y + sin(a) * 7
                    )
                    cg.setLineWidth(2.1)
                    cg.move(to: branchBase)
                    cg.addLine(to: branchEnd)
                    cg.strokePath()
                }
            }
            cg.setFillColor(UIColor.white.withAlphaComponent(0.95).cgColor)
            cg.fillEllipse(in: CGRect(x: 27.5, y: 27.5, width: 9, height: 9))
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func makeMusicNote() -> CGImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: 48, height: 64),
            format: format
        ).image { context in
            UIColor.white.setFill()
            let firstHead = UIBezierPath(
                ovalIn: CGRect(x: 5, y: 46, width: 17, height: 12)
            )
            firstHead.apply(
                CGAffineTransform(translationX: 13.5, y: 52)
                    .rotated(by: -0.28)
                    .translatedBy(x: -13.5, y: -52)
            )
            firstHead.fill()
            let secondHead = UIBezierPath(
                ovalIn: CGRect(x: 29, y: 41, width: 17, height: 12)
            )
            secondHead.apply(
                CGAffineTransform(translationX: 37.5, y: 47)
                    .rotated(by: -0.28)
                    .translatedBy(x: -37.5, y: -47)
            )
            secondHead.fill()
            UIBezierPath(rect: CGRect(x: 19, y: 14, width: 3.5, height: 38)).fill()
            UIBezierPath(rect: CGRect(x: 42, y: 9, width: 3.5, height: 38)).fill()
            let beam = UIBezierPath()
            beam.move(to: CGPoint(x: 19, y: 14))
            beam.addLine(to: CGPoint(x: 45.5, y: 9))
            beam.addLine(to: CGPoint(x: 45.5, y: 19))
            beam.addLine(to: CGPoint(x: 19, y: 24))
            beam.close()
            beam.fill()
        }
        return image.cgImage ?? UIImage().cgImage!
    }
}

private enum StickerBalloonArt {
    static let images: [CGImage] = palette.map(makeBalloon)

    private static let palette: [UIColor] = [
        UIColor(hex: 0xFF6B81),
        UIColor(hex: 0x64B5FF),
        UIColor(hex: 0x63D8A2),
        UIColor(hex: 0xFFD166),
        UIColor(hex: 0xA88CFF),
        UIColor(hex: 0x55D6E8),
        UIColor(hex: 0xFF86B4),
        UIColor(hex: 0xFF9A62)
    ]

    private static let canvas = CGSize(width: 112, height: 184)

    private static func makeBalloon(_ color: UIColor) -> CGImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = 3
        format.preferredRange = .extended
        let image = UIGraphicsImageRenderer(
            size: canvas,
            format: format
        ).image { renderer in
            let context = renderer.cgContext
            let body = balloonBodyPath()

            context.saveGState()
            context.setShadow(
                offset: CGSize(width: 0, height: 5),
                blur: 10,
                color: UIColor.black.withAlphaComponent(0.20).cgColor
            )
            color.setFill()
            body.fill()
            context.restoreGState()

            context.saveGState()
            body.addClip()
            let light = mixed(color, toward: .white, amount: 0.56)
            let dark = mixed(color, toward: .black, amount: 0.30)
            let deep = mixed(color, toward: .black, amount: 0.48)
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    light.cgColor,
                    color.cgColor,
                    dark.cgColor,
                    deep.cgColor
                ] as CFArray,
                locations: [0, 0.36, 0.78, 1]
            ) {
                context.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 19, y: 14),
                    end: CGPoint(x: 96, y: 132),
                    options: []
                )
            }

            if let specular = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    UIColor.white.withAlphaComponent(0.62).cgColor,
                    UIColor.white.withAlphaComponent(0.19).cgColor,
                    UIColor.white.withAlphaComponent(0).cgColor
                ] as CFArray,
                locations: [0, 0.34, 1]
            ) {
                let center = CGPoint(x: 35, y: 38)
                context.drawRadialGradient(
                    specular,
                    startCenter: center,
                    startRadius: 0,
                    endCenter: center,
                    endRadius: 52,
                    options: []
                )
            }

            if let caustic = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    mixed(color, toward: .white, amount: 0.46)
                        .withAlphaComponent(0.38).cgColor,
                    UIColor.white.withAlphaComponent(0.06).cgColor,
                    UIColor.clear.cgColor
                ] as CFArray,
                locations: [0, 0.46, 1]
            ) {
                let center = CGPoint(x: 64, y: 108)
                context.drawRadialGradient(
                    caustic,
                    startCenter: center,
                    startRadius: 0,
                    endCenter: center,
                    endRadius: 34,
                    options: []
                )
            }

            if let edge = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    UIColor.clear.cgColor,
                    UIColor.clear.cgColor,
                    UIColor.black.withAlphaComponent(0.20).cgColor
                ] as CFArray,
                locations: [0, 0.62, 1]
            ) {
                let center = CGPoint(x: 53, y: 66)
                context.drawRadialGradient(
                    edge,
                    startCenter: center,
                    startRadius: 10,
                    endCenter: center,
                    endRadius: 86,
                    options: []
                )
            }

            context.saveGState()
            context.translateBy(x: 38, y: 49)
            context.rotate(by: -0.34)
            let gloss = UIBezierPath(
                roundedRect: CGRect(
                    x: -9,
                    y: -27,
                    width: 18,
                    height: 47
                ),
                cornerRadius: 8
            )
            UIColor.white.withAlphaComponent(0.34).setFill()
            gloss.fill()
            let glint = UIBezierPath(
                roundedRect: CGRect(
                    x: -3,
                    y: -22,
                    width: 6,
                    height: 25
                ),
                cornerRadius: 2.5
            )
            UIColor.white.withAlphaComponent(0.52).setFill()
            glint.fill()
            let pin = UIBezierPath(
                ovalIn: CGRect(x: 19, y: -18, width: 4, height: 7)
            )
            UIColor.white.withAlphaComponent(0.62).setFill()
            pin.fill()
            context.restoreGState()

            let rim = UIBezierPath(
                ovalIn: CGRect(x: 21, y: 34, width: 72, height: 86)
            )
            UIColor.white.withAlphaComponent(0.18).setStroke()
            rim.lineWidth = 1.0
            rim.stroke()

            let innerRim = UIBezierPath()
            innerRim.move(to: CGPoint(x: 21, y: 75))
            innerRim.addCurve(
                to: CGPoint(x: 42, y: 20),
                controlPoint1: CGPoint(x: 18, y: 48),
                controlPoint2: CGPoint(x: 29, y: 27)
            )
            UIColor.white.withAlphaComponent(0.26).setStroke()
            innerRim.lineWidth = 1.4
            innerRim.lineCapStyle = .round
            innerRim.stroke()
            context.restoreGState()

            deep.setStroke()
            body.lineWidth = 1.0
            body.stroke()

            let knot = UIBezierPath()
            knot.move(to: CGPoint(x: 50, y: 124))
            knot.addLine(to: CGPoint(x: 62, y: 124))
            knot.addLine(to: CGPoint(x: 57, y: 137))
            knot.close()
            dark.setFill()
            knot.fill()
            UIColor.white.withAlphaComponent(0.26).setStroke()
            knot.lineWidth = 0.8
            knot.stroke()

            let collar = UIBezierPath(
                ovalIn: CGRect(x: 51, y: 122, width: 10, height: 4)
            )
            UIColor.white.withAlphaComponent(0.14).setStroke()
            collar.lineWidth = 0.8
            collar.stroke()

            let string = UIBezierPath()
            string.move(to: CGPoint(x: 56, y: 136))
            string.addCurve(
                to: CGPoint(x: 51, y: 181),
                controlPoint1: CGPoint(x: 63, y: 149),
                controlPoint2: CGPoint(x: 45, y: 165)
            )
            UIColor.black.withAlphaComponent(0.16).setStroke()
            string.lineWidth = 2.0
            string.lineCapStyle = .round
            string.stroke()
            UIColor.white.withAlphaComponent(0.52).setStroke()
            string.lineWidth = 0.9
            string.lineCapStyle = .round
            string.stroke()

            let reflectedString = UIBezierPath()
            reflectedString.move(to: CGPoint(x: 57, y: 137))
            reflectedString.addCurve(
                to: CGPoint(x: 55, y: 181),
                controlPoint1: CGPoint(x: 66, y: 151),
                controlPoint2: CGPoint(x: 49, y: 166)
            )
            UIColor.white.withAlphaComponent(0.30).setStroke()
            reflectedString.lineWidth = 0.65
            reflectedString.lineCapStyle = .round
            reflectedString.stroke()
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func balloonBodyPath() -> UIBezierPath {
        let body = UIBezierPath()
        body.move(to: CGPoint(x: 56, y: 126))
        body.addCurve(
            to: CGPoint(x: 17, y: 82),
            controlPoint1: CGPoint(x: 35, y: 121),
            controlPoint2: CGPoint(x: 18, y: 106)
        )
        body.addCurve(
            to: CGPoint(x: 56, y: 11),
            controlPoint1: CGPoint(x: 16, y: 45),
            controlPoint2: CGPoint(x: 32, y: 11)
        )
        body.addCurve(
            to: CGPoint(x: 95, y: 82),
            controlPoint1: CGPoint(x: 80, y: 11),
            controlPoint2: CGPoint(x: 96, y: 45)
        )
        body.addCurve(
            to: CGPoint(x: 56, y: 126),
            controlPoint1: CGPoint(x: 94, y: 106),
            controlPoint2: CGPoint(x: 77, y: 121)
        )
        body.close()
        return body
    }

    private static func mixed(
        _ color: UIColor,
        toward target: UIColor,
        amount: CGFloat
    ) -> UIColor {
        var r1: CGFloat = 0
        var g1: CGFloat = 0
        var b1: CGFloat = 0
        var a1: CGFloat = 0
        var r2: CGFloat = 0
        var g2: CGFloat = 0
        var b2: CGFloat = 0
        var a2: CGFloat = 0
        color.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        target.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return UIColor(
            red: r1 + (r2 - r1) * amount,
            green: g1 + (g2 - g1) * amount,
            blue: b1 + (b2 - b1) * amount,
            alpha: a1 + (a2 - a1) * amount
        )
    }
}

private enum FireworkShellStyle: Equatable {
    case peony
    case chrysanthemum
    case willow
    case ring
    case palm
    case crossette
    case strobe
    case doubleShell
    case heart
    case saturn
}

final class StickerEffectStageView: UIView {
    private struct EmitterLayout {
        let layer: CAEmitterLayer
        let x: CGFloat
        let y: CGFloat
        let width: CGFloat
        let height: CGFloat
    }

    private var currentToken: UUID?
    private var currentEffect: StickerFullscreenEffect?
    private var currentText = ""
    private var allowsFeedback = true
    private var effectLayers: [CALayer] = []
    private var emitterLayouts: [EmitterLayout] = []
    private var scheduled: [DispatchWorkItem] = []
    private var onFinished: ((UUID) -> Void)?
    private var onAtmosphere: ((FireworkAtmospherePulse) -> Void)?

    private var fireworkStageScale: CGFloat {
        min(
            1.78,
            max(
                0.84,
                min(bounds.width, bounds.height) / 390
            )
        )
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        layer.masksToBounds = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        for layout in emitterLayouts {
            layout.layer.frame = bounds
            layout.layer.emitterPosition = CGPoint(
                x: bounds.width * layout.x,
                y: bounds.height * layout.y
            )
            layout.layer.emitterSize = CGSize(
                width: bounds.width * layout.width,
                height: max(1, bounds.height * layout.height)
            )
        }
    }

    func play(playback: StickerEffectPlayback,
              origin: CGPoint?,
              bubbleFrame: CGRect? = nil,
              token: UUID,
              onAtmosphere: ((FireworkAtmospherePulse) -> Void)? = nil,
              onFinished: @escaping (UUID) -> Void) {
        if bounds.width < 2 || bounds.height < 2 {
            currentToken = token
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
                [weak self] in
                guard let self, self.currentToken == token else { return }
                self.play(
                    playback: playback,
                    origin: origin,
                    bubbleFrame: bubbleFrame,
                    token: token,
                    onAtmosphere: onAtmosphere,
                    onFinished: onFinished
                )
            }
            return
        }
        clearVisuals()
        currentToken = token
        currentText = playback.text
        allowsFeedback = playback.playsFeedback
        self.onFinished = onFinished
        self.onAtmosphere = onAtmosphere
        if let effect = playback.effect {
            currentEffect = effect
            switch effect {
            case .bomb:
                playBomb(token: token, origin: origin)
            case .firework:
                playFirework(token: token)
            case .confetti:
                playConfetti(
                    token: token,
                    origin: origin,
                    bubbleFrame: bubbleFrame
                )
            case .hearts:
                playHearts(token: token)
            case .petals:
                playPetals(token: token)
            case .balloons:
                playBalloons(token: token)
            case .stars:
                playStars(token: token)
            case .gift:
                playGift(token: token)
            case .bubbles:
                playBubbles(token: token)
            case .rainbow:
                playRainbow(token: token)
            case .snow:
                playSnow(token: token)
            case .music:
                playMusic(token: token)
            case .fire:
                playFire(token: token)
            case .echo:
                playEcho(token: token, origin: origin)
            case .spotlight:
                playSpotlight(token: token)
            case .lasers:
                playLasers(token: token)
            }
        } else if let micro = playback.micro {
            playEmojiEffect(micro, token: token, origin: origin)
        } else {
            let callback = self.onFinished
            currentToken = nil
            self.onFinished = nil
            callback?(token)
            return
        }
        schedule(after: playback.duration, token: token) { [weak self] in
            guard let self, self.currentToken == token else { return }
            let callback = self.onFinished
            self.currentToken = nil
            self.onFinished = nil
            self.clearVisuals()
            callback?(token)
        }
    }

    func stop() {
        currentToken = nil
        clearVisuals()
    }

    private func clearVisuals() {
        scheduled.forEach { $0.cancel() }
        scheduled.removeAll()
        layer.removeAnimation(forKey: "sticker.shake.x")
        layer.removeAnimation(forKey: "sticker.shake.y")
        layer.removeAnimation(forKey: "emoji.shake.x")
        layer.removeAnimation(forKey: "emoji.shake.y")
        effectLayers.forEach { $0.removeFromSuperlayer() }
        effectLayers.removeAll()
        emitterLayouts.removeAll()
        currentEffect = nil
        currentText = ""
        onAtmosphere = nil
    }

    private func schedule(after delay: TimeInterval,
                          token: UUID,
                          _ work: @escaping () -> Void) {
        let item = DispatchWorkItem { [weak self] in
            guard let self, self.currentToken == token else { return }
            work()
        }
        scheduled.append(item)
        DispatchQueue.main.asyncAfter(
            deadline: .now() + delay,
            execute: item
        )
    }

    private enum HapticKind {
        case light
        case soft
        case medium
        case selection
        case success
    }

    private func playHaptic(_ kind: HapticKind) {
        guard allowsFeedback else { return }
        switch kind {
        case .light:
            SystemHaptics.light()
        case .soft:
            SystemHaptics.soft()
        case .medium:
            SystemHaptics.medium()
        case .selection:
            SystemHaptics.selection()
        case .success:
            SystemHaptics.success()
        }
    }

    private func addLayer(_ layer: CALayer) {
        effectLayers.append(layer)
        self.layer.addSublayer(layer)
    }

    private func addEmitter(_ emitter: CAEmitterLayer,
                            x: CGFloat,
                            y: CGFloat,
                            width: CGFloat,
                            height: CGFloat) {
        emitter.frame = bounds
        emitter.emitterPosition = CGPoint(
            x: bounds.width * x,
            y: bounds.height * y
        )
        emitter.emitterSize = CGSize(
            width: bounds.width * width,
            height: max(1, bounds.height * height)
        )
        addLayer(emitter)
        emitterLayouts.append(
            EmitterLayout(
                layer: emitter,
                x: x,
                y: y,
                width: width,
                height: height
            )
        )
    }

    private func makeEmitter() -> CAEmitterLayer {
        let emitter = CAEmitterLayer()
        emitter.frame = bounds
        emitter.renderMode = .additive
        emitter.beginTime = CACurrentMediaTime()
        emitter.birthRate = 1
        emitter.emitterShape = .line
        emitter.emitterMode = .outline
        emitter.zPosition = 10
        return emitter
    }

    private func particleCell(
        content: CGImage,
        color: UIColor,
        birthRate: Float,
        lifetime: Float,
        velocity: CGFloat,
        velocityRange: CGFloat,
        emissionLongitude: CGFloat,
        emissionRange: CGFloat,
        scale: CGFloat,
        scaleRange: CGFloat,
        scaleSpeed: CGFloat,
        alphaSpeed: Float,
        spin: CGFloat,
        spinRange: CGFloat,
        yAcceleration: CGFloat
    ) -> CAEmitterCell {
        let cell = CAEmitterCell()
        cell.contents = content
        cell.color = color.cgColor
        cell.birthRate = birthRate
        cell.lifetime = lifetime
        cell.velocity = velocity
        cell.velocityRange = velocityRange
        cell.emissionLongitude = emissionLongitude
        cell.emissionRange = emissionRange
        cell.scale = scale
        cell.scaleRange = scaleRange
        cell.scaleSpeed = scaleSpeed
        cell.alphaSpeed = alphaSpeed
        cell.spin = spin
        cell.spinRange = spinRange
        cell.yAcceleration = yAcceleration
        return cell
    }

    private func addVeil(strength: CGFloat, duration: TimeInterval) {
        let veil = CALayer()
        veil.frame = bounds
        veil.backgroundColor = UIColor.black.cgColor
        veil.opacity = 0
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, strength, strength * 0.5, 0]
        fade.keyTimes = [0, 0.10, 0.58, 1]
        fade.duration = duration
        fade.fillMode = .both
        fade.isRemovedOnCompletion = false
        veil.add(fade, forKey: "sticker.veil")
        addLayer(veil)
    }

    private func launchBombGlyph(
        from start: CGPoint,
        to center: CGPoint,
        token: UUID
    ) {
        let side: CGFloat = 80
        let bomb = CALayer()
        bomb.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        bomb.position = start
        bomb.contents = StickerEmojiArt.image(for: "💣", size: side).cgImage
        bomb.contentsGravity = .resizeAspect
        bomb.opacity = 0
        bomb.shadowColor = UIColor(hex: 0xFF8B1F).cgColor
        bomb.shadowOpacity = 0.32
        bomb.shadowRadius = 10
        bomb.shadowOffset = .zero

        let apex = CGPoint(
            x: center.x + (start.x - center.x) * 0.34,
            y: min(start.y, center.y) - 100
        )
        let move = CAKeyframeAnimation(keyPath: "position")
        move.values = [
            NSValue(cgPoint: start),
            NSValue(cgPoint: apex),
            NSValue(cgPoint: center),
            NSValue(cgPoint: center)
        ]
        move.keyTimes = [0, 0.30, 0.82, 1]
        move.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeIn),
            CAMediaTimingFunction(name: .linear)
        ]
        move.duration = 0.42
        move.fillMode = .both
        move.isRemovedOnCompletion = false

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.30, 0.86, 1.28, 1.50, 1.62]
        scale.keyTimes = [0, 0.24, 0.60, 0.86, 1]
        scale.duration = 0.42
        scale.fillMode = .both
        scale.isRemovedOnCompletion = false

        let rotate = CAKeyframeAnimation(keyPath: "transform.rotation")
        rotate.values = [-0.36, 0.05, 0.34, -0.12, 0]
        rotate.keyTimes = [0, 0.24, 0.58, 0.84, 1]
        rotate.duration = 0.42
        rotate.fillMode = .both
        rotate.isRemovedOnCompletion = false

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 1, 0.96, 0]
        fade.keyTimes = [0, 0.07, 0.74, 0.90, 1]
        fade.duration = 0.42
        fade.fillMode = .both
        fade.isRemovedOnCompletion = false

        bomb.add(move, forKey: "bomb.jump")
        bomb.add(scale, forKey: "bomb.jump.scale")
        bomb.add(rotate, forKey: "bomb.jump.rotate")
        bomb.add(fade, forKey: "bomb.jump.fade")
        addLayer(bomb)

        if allowsFeedback {
            let light = UIImpactFeedbackGenerator(style: .light)
            light.prepare()
            light.impactOccurred(intensity: 0.72)
        }
    }

    private func playBomb(token: UUID, origin: CGPoint? = nil) {
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let fallbackStart = CGPoint(
            x: bounds.midX,
            y: min(max(96, bounds.height - 118), bounds.height * 0.72)
        )
        let start = origin ?? fallbackStart
        onAtmosphere?(FireworkAtmospherePulse(
            color: UIColor(hex: 0xFF7A1F),
            accent: UIColor(hex: 0xFF2E1C),
            origin: CGPoint(
                x: start.x / max(1, bounds.width),
                y: start.y / max(1, bounds.height)
            ),
            intensity: 0.38,
            depth: 1,
            phase: .launch
        ))
        launchBombGlyph(from: start, to: center, token: token)
        schedule(after: 0.42, token: token) { [weak self] in
            guard let self else { return }
            self.explodeBomb(at: center, token: token)
        }
        let chain: [(
            delay: TimeInterval,
            x: CGFloat,
            y: CGFloat,
            scale: CGFloat
        )] = [
            (0.22, -0.21, 0.10, 0.84),
            (0.45, 0.23, 0.05, 0.94),
            (0.68, -0.11, -0.14, 1.04),
            (0.96, 0.14, 0.15, 1.20)
        ]
        for (index, blast) in chain.enumerated() {
            let point = CGPoint(
                x: center.x + bounds.width * blast.x,
                y: center.y + bounds.height * blast.y
            )
            schedule(
                after: 0.42 + blast.delay,
                token: token
            ) { [weak self] in
                self?.detonateBombChain(
                    at: point,
                    scale: blast.scale,
                    index: index,
                    token: token
                )
            }
        }
    }

    /// Secondary blasts are intentionally staged rather than four copies of
    /// the first flash: each one shifts position and size, raises the camera
    /// shake, and the final blast leaves a longer smoke/ember tail.
    private func detonateBombChain(
        at point: CGPoint,
        scale: CGFloat,
        index: Int,
        token: UUID
    ) {
        let resolved = min(1.35, max(0.72, scale))
        let hot = index == 3
        onAtmosphere?(FireworkAtmospherePulse(
            color: UIColor(hex: hot ? 0xFFE36B : 0xFF8B28),
            accent: UIColor(hex: 0xFF2E18),
            origin: CGPoint(
                x: point.x / max(1, bounds.width),
                y: point.y / max(1, bounds.height)
            ),
            intensity: min(1, 0.66 + CGFloat(index) * 0.10),
            depth: resolved,
            phase: .burst
        ))
        let flash = CAGradientLayer()
        flash.type = .radial
        flash.bounds = CGRect(
            x: 0,
            y: 0,
            width: 250 * resolved,
            height: 250 * resolved
        )
        flash.position = point
        flash.startPoint = CGPoint(x: 0.5, y: 0.5)
        flash.endPoint = CGPoint(x: 1, y: 1)
        flash.colors = [
            UIColor.white.withAlphaComponent(
                hot ? 0.98 : 0.86
            ).cgColor,
            UIColor(hex: 0xFFF1A8).withAlphaComponent(0.90).cgColor,
            UIColor(hex: 0xFF5A1F).withAlphaComponent(
                hot ? 0.86 : 0.68
            ).cgColor,
            UIColor(hex: 0xA5140A).withAlphaComponent(0.28).cgColor,
            UIColor.clear.cgColor
        ]
        flash.locations = [0, 0.12, 0.34, 0.62, 1]
        flash.opacity = 0
        let flashScale = CABasicAnimation(keyPath: "transform.scale")
        flashScale.fromValue = 0.08
        flashScale.toValue = hot ? 1.86 : 1.46
        flashScale.duration = hot ? 0.82 : 0.64
        flashScale.timingFunction = CAMediaTimingFunction(
            name: .easeOut
        )
        flashScale.fillMode = .both
        flashScale.isRemovedOnCompletion = false
        let flashFade = CAKeyframeAnimation(keyPath: "opacity")
        flashFade.values = [0, 1, 0.76, 0.28, 0]
        flashFade.keyTimes = [0, 0.05, 0.18, 0.52, 1]
        flashFade.duration = hot ? 1.08 : 0.82
        flashFade.fillMode = .both
        flashFade.isRemovedOnCompletion = false
        flash.add(flashScale, forKey: "bomb.chain.flash.scale")
        flash.add(flashFade, forKey: "bomb.chain.flash.fade")
        addLayer(flash)

        let shock = CAShapeLayer()
        shock.bounds = CGRect(x: 0, y: 0, width: 190, height: 190)
        shock.position = point
        shock.path = UIBezierPath(
            ovalIn: CGRect(x: 7, y: 7, width: 176, height: 176)
        ).cgPath
        shock.fillColor = UIColor.clear.cgColor
        shock.strokeColor = UIColor(hex: 0xFFB34D)
            .withAlphaComponent(hot ? 0.92 : 0.74).cgColor
        shock.lineWidth = (hot ? 7 : 4) * resolved
        shock.shadowColor = UIColor(hex: 0xFF4B19).cgColor
        shock.shadowOpacity = hot ? 0.92 : 0.66
        shock.shadowRadius = 14 * resolved
        shock.shadowOffset = .zero
        shock.opacity = 0
        let shockScale = CABasicAnimation(keyPath: "transform.scale")
        shockScale.fromValue = 0.16
        shockScale.toValue = hot ? 2.42 : 1.94
        shockScale.duration = hot ? 0.82 : 0.62
        shockScale.timingFunction = CAMediaTimingFunction(
            name: .easeOut
        )
        shockScale.fillMode = .both
        shockScale.isRemovedOnCompletion = false
        let shockFade = CAKeyframeAnimation(keyPath: "opacity")
        shockFade.values = [0, 0.98, 0.52, 0]
        shockFade.keyTimes = [0, 0.08, 0.38, 1]
        shockFade.duration = hot ? 0.88 : 0.66
        shockFade.fillMode = .both
        shockFade.isRemovedOnCompletion = false
        shock.add(shockScale, forKey: "bomb.chain.shock.scale")
        shock.add(shockFade, forKey: "bomb.chain.shock.fade")
        addLayer(shock)

        let emitter = makeEmitter()
        emitter.emitterShape = .point
        emitter.emitterMode = .outline
        emitter.frame = bounds
        emitter.emitterPosition = point
        emitter.emitterSize = CGSize(width: 5, height: 5)
        emitter.beginTime = CACurrentMediaTime()
        emitter.birthRate = 1
        let fire = particleCell(
            content: StickerParticleArt.flame,
            color: UIColor(hex: hot ? 0xFFDE67 : 0xFFB23D),
            birthRate: Float(170 + index * 28),
            lifetime: hot ? 0.86 : 0.68,
            velocity: 220 * resolved,
            velocityRange: 150 * resolved,
            emissionLongitude: 0,
            emissionRange: .pi * 2,
            scale: 0.64 * resolved,
            scaleRange: 0.26,
            scaleSpeed: -0.44,
            alphaSpeed: -1.32,
            spin: 2.8,
            spinRange: 6,
            yAcceleration: 290
        )
        let ember = particleCell(
            content: StickerParticleArt.spark,
            color: UIColor(hex: 0xFF6A1F),
            birthRate: Float(270 + index * 42),
            lifetime: hot ? 1.18 : 0.92,
            velocity: 310 * resolved,
            velocityRange: 190 * resolved,
            emissionLongitude: 0,
            emissionRange: .pi * 2,
            scale: 0.32 * resolved,
            scaleRange: 0.20,
            scaleSpeed: -0.30,
            alphaSpeed: -1.06,
            spin: 4.4,
            spinRange: 8,
            yAcceleration: 350
        )
        emitter.emitterCells = [fire, ember]
        addLayer(emitter)
        schedule(after: 0.12, token: token) {
            emitter.birthRate = 0
        }

        let smoke = makeEmitter()
        smoke.renderMode = .unordered
        smoke.emitterShape = .point
        smoke.emitterMode = .outline
        smoke.frame = bounds
        smoke.emitterPosition = point
        smoke.emitterSize = CGSize(width: 10, height: 10)
        smoke.emitterCells = [
            particleCell(
                content: StickerParticleArt.glow,
                color: UIColor(white: 0.12, alpha: 0.78),
                birthRate: Float(92 + index * 18),
                lifetime: hot ? 1.62 : 1.32,
                velocity: 92 * resolved,
                velocityRange: 78,
                emissionLongitude: 0,
                emissionRange: .pi * 2,
                scale: 0.82 * resolved,
                scaleRange: 0.42,
                scaleSpeed: 0.28,
                alphaSpeed: -0.46,
                spin: 0.7,
                spinRange: 2,
                yAcceleration: -44
            )
        ]
        addLayer(smoke)
        schedule(after: 0.11, token: token) {
            smoke.birthRate = 0
        }

        let amplitude = (hot ? 22 : 11 + CGFloat(index) * 2.2)
        let shakeX = CAKeyframeAnimation(keyPath: "transform.translation.x")
        shakeX.values = [
            0, -amplitude, amplitude * 0.82, -amplitude * 0.64,
            amplitude * 0.42, -amplitude * 0.22, amplitude * 0.10, 0
        ]
        shakeX.duration = hot ? 0.62 : 0.42
        shakeX.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(shakeX, forKey: "bomb.chain.shake.x.\(index)")

        let shakeY = CAKeyframeAnimation(keyPath: "transform.translation.y")
        shakeY.values = [
            0, amplitude * 0.46, -amplitude * 0.38,
            amplitude * 0.28, -amplitude * 0.18, 0
        ]
        shakeY.duration = hot ? 0.58 : 0.40
        shakeY.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(shakeY, forKey: "bomb.chain.shake.y.\(index)")

        if allowsFeedback {
            let haptic = UIImpactFeedbackGenerator(
                style: hot ? .heavy : (index.isMultiple(of: 2)
                    ? .rigid : .medium)
            )
            haptic.prepare()
            haptic.impactOccurred(
                intensity: hot ? 1 : 0.72 + CGFloat(index) * 0.08
            )
        }
    }

    private func explodeBomb(at center: CGPoint, token: UUID) {
        addVeil(strength: 0.50, duration: 1.24)
        onAtmosphere?(FireworkAtmospherePulse(
            color: UIColor(hex: 0xFFD65A),
            accent: UIColor(hex: 0xFF3218),
            origin: CGPoint(
                x: center.x / max(1, bounds.width),
                y: center.y / max(1, bounds.height)
            ),
            intensity: 1,
            depth: 1,
            phase: .burst
        ))

        let flash = CAGradientLayer()
        flash.type = .radial
        flash.frame = bounds
        flash.startPoint = CGPoint(x: 0.5, y: 0.5)
        flash.endPoint = CGPoint(x: 1, y: 1)
        flash.colors = [
            UIColor.white.cgColor,
            UIColor(hex: 0xFFF4C4).cgColor,
            UIColor(hex: 0xFFA12E).cgColor,
            UIColor(hex: 0xFF4A1C).withAlphaComponent(0.76).cgColor,
            UIColor.clear.cgColor
        ]
        flash.locations = [0, 0.14, 0.38, 0.64, 1]
        flash.opacity = 0
        let flashScale = CABasicAnimation(keyPath: "transform.scale")
        flashScale.fromValue = 0.06
        flashScale.toValue = 2.46
        flashScale.duration = 0.72
        flashScale.timingFunction = CAMediaTimingFunction(name: .easeOut)
        flashScale.fillMode = .both
        flashScale.isRemovedOnCompletion = false
        flash.add(flashScale, forKey: "bomb.flash.scale")
        let flashFade = CAKeyframeAnimation(keyPath: "opacity")
        flashFade.values = [0, 1, 0.96, 0.48, 0]
        flashFade.keyTimes = [0, 0.06, 0.17, 0.44, 1]
        flashFade.duration = 0.86
        flashFade.fillMode = .both
        flashFade.isRemovedOnCompletion = false
        flash.add(flashFade, forKey: "bomb.flash.opacity")
        addLayer(flash)

        let ring = CAShapeLayer()
        ring.bounds = CGRect(x: 0, y: 0, width: 200, height: 200)
        ring.position = center
        ring.path = UIBezierPath(
            ovalIn: CGRect(x: 10, y: 10, width: 180, height: 180)
        ).cgPath
        ring.fillColor = UIColor.clear.cgColor
        ring.strokeColor = UIColor(hex: 0xFFF1B5).withAlphaComponent(0.9).cgColor
        ring.lineWidth = 9
        ring.opacity = 0
        let ringScale = CABasicAnimation(keyPath: "transform.scale")
        ringScale.fromValue = 0.12
        ringScale.toValue = 3.12
        ringScale.duration = 0.64
        ringScale.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ringScale.fillMode = .both
        ringScale.isRemovedOnCompletion = false
        ring.add(ringScale, forKey: "bomb.ring.scale")
        let ringFade = CAKeyframeAnimation(keyPath: "opacity")
        ringFade.values = [0, 1, 0.74, 0]
        ringFade.keyTimes = [0, 0.07, 0.38, 1]
        ringFade.duration = 0.68
        ringFade.fillMode = .both
        ringFade.isRemovedOnCompletion = false
        ring.add(ringFade, forKey: "bomb.ring.opacity")
        addLayer(ring)

        let shock = CAShapeLayer()
        shock.bounds = CGRect(x: 0, y: 0, width: 160, height: 160)
        shock.position = center
        shock.path = UIBezierPath(
            ovalIn: CGRect(x: 8, y: 8, width: 144, height: 144)
        ).cgPath
        shock.fillColor = UIColor.clear.cgColor
        shock.strokeColor = UIColor(hex: 0xFF7B27).withAlphaComponent(0.88).cgColor
        shock.lineWidth = 4
        shock.opacity = 0
        shock.shadowColor = UIColor(hex: 0xFF7B27).cgColor
        shock.shadowOpacity = 0.72
        shock.shadowRadius = 12
        shock.shadowOffset = .zero
        let shockScale = CABasicAnimation(keyPath: "transform.scale")
        shockScale.fromValue = 0.22
        shockScale.toValue = 2.35
        shockScale.duration = 0.70
        shockScale.timingFunction = CAMediaTimingFunction(name: .easeOut)
        shockScale.fillMode = .both
        shockScale.isRemovedOnCompletion = false
        shock.add(shockScale, forKey: "bomb.shock.scale")
        let shockFade = CAKeyframeAnimation(keyPath: "opacity")
        shockFade.values = [0, 0.96, 0.52, 0]
        shockFade.keyTimes = [0, 0.10, 0.42, 1]
        shockFade.duration = 0.74
        shockFade.fillMode = .both
        shockFade.isRemovedOnCompletion = false
        shock.add(shockFade, forKey: "bomb.shock.opacity")
        addLayer(shock)

        let emitter = makeEmitter()
        emitter.emitterShape = .point
        emitter.emitterMode = .outline
        emitter.emitterPosition = center
        emitter.emitterSize = CGSize(width: 8, height: 8)
        let gold = particleCell(
            content: StickerParticleArt.spark,
            color: UIColor(hex: 0xFFD84D),
            birthRate: 640,
            lifetime: 0.82,
            velocity: 270,
            velocityRange: 190,
            emissionLongitude: 0,
            emissionRange: .pi * 2,
            scale: 0.52,
            scaleRange: 0.30,
            scaleSpeed: -0.62,
            alphaSpeed: -1.45,
            spin: 2.4,
            spinRange: 5,
            yAcceleration: 360
        )
        let ember = particleCell(
            content: StickerParticleArt.glow,
            color: UIColor(hex: 0xFF7A1F),
            birthRate: 480,
            lifetime: 0.72,
            velocity: 185,
            velocityRange: 150,
            emissionLongitude: 0,
            emissionRange: .pi * 2,
            scale: 0.44,
            scaleRange: 0.28,
            scaleSpeed: -0.46,
            alphaSpeed: -1.55,
            spin: 1.8,
            spinRange: 4,
            yAcceleration: 310
        )
        emitter.emitterCells = [gold, ember]
        addEmitter(
            emitter,
            x: 0.5,
            y: 0.5,
            width: 8 / max(1, bounds.width),
            height: 8 / max(1, bounds.height)
        )
        schedule(after: 0.11, token: token) {
            emitter.birthRate = 0
        }

        let smokeEmitter = makeEmitter()
        smokeEmitter.renderMode = .unordered
        smokeEmitter.emitterShape = .point
        smokeEmitter.emitterMode = .outline
        smokeEmitter.frame = bounds
        smokeEmitter.emitterPosition = center
        smokeEmitter.emitterSize = CGSize(width: 8, height: 8)
        let smoke = particleCell(
            content: StickerParticleArt.glow,
            color: UIColor(white: 0.16, alpha: 0.76),
            birthRate: 190,
            lifetime: 1.26,
            velocity: 132,
            velocityRange: 82,
            emissionLongitude: 0,
            emissionRange: .pi * 2,
            scale: 0.62,
            scaleRange: 0.34,
            scaleSpeed: 0.22,
            alphaSpeed: -0.56,
            spin: 0.8,
            spinRange: 1.8,
            yAcceleration: -58
        )
        smokeEmitter.emitterCells = [smoke]
        addLayer(smokeEmitter)
        schedule(after: 0.10, token: token) {
            smokeEmitter.birthRate = 0
        }

        let shakeX = CAKeyframeAnimation(keyPath: "transform.translation.x")
        shakeX.values = [0, -15, 12, -9, 6, -3, 2, 0]
        shakeX.duration = 0.52
        shakeX.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(shakeX, forKey: "sticker.shake.x")

        let shakeY = CAKeyframeAnimation(keyPath: "transform.translation.y")
        shakeY.values = [0, 7, -6, 4, -3, 2, -1, 0]
        shakeY.duration = 0.52
        shakeY.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(shakeY, forKey: "sticker.shake.y")

        if allowsFeedback {
            let heavy = UIImpactFeedbackGenerator(style: .heavy)
            heavy.prepare()
            heavy.impactOccurred(intensity: 1)
            schedule(after: 0.14, token: token) {
                let rigid = UIImpactFeedbackGenerator(style: .rigid)
                rigid.prepare()
                rigid.impactOccurred(intensity: 0.88)
            }
            schedule(after: 0.30, token: token) { [weak self] in
                self?.playHaptic(.medium)
            }
        }
    }

    private func playFirework(token: UUID) {
        addVeil(strength: 0.30, duration: 10.48)
        let palette: [UIColor] = [
            UIColor(hex: 0xFF4164),
            UIColor(hex: 0xFFC857),
            UIColor(hex: 0xA56BFF),
            UIColor(hex: 0x4CD7B5),
            UIColor(hex: 0x58B8FF),
            UIColor(hex: 0xFF8A4C),
            UIColor(hex: 0xDDE6F5)
        ]
        let volleys: [(
            delay: TimeInterval,
            x: CGFloat,
            y: CGFloat,
            style: FireworkShellStyle,
            color: Int,
            accent: Int
        )] = [
            (0.08, 0.16, 0.29, .chrysanthemum, 1, 5),
            (0.43, 0.82, 0.22, .peony, 6, 4),
            (0.78, 0.49, 0.15, .ring, 2, 4),
            (1.18, 0.10, 0.42, .willow, 1, 5),
            (1.60, 0.90, 0.36, .palm, 0, 1),
            (2.02, 0.34, 0.22, .doubleShell, 3, 4),
            (2.44, 0.68, 0.44, .crossette, 0, 2),
            (2.86, 0.52, 0.30, .strobe, 6, 4),
            (3.28, 0.15, 0.19, .peony, 1, 0),
            (3.70, 0.86, 0.47, .heart, 0, 5),
            (4.12, 0.46, 0.38, .saturn, 2, 6),
            (4.50, 0.73, 0.17, .chrysanthemum, 4, 1),
            (4.88, 0.27, 0.45, .willow, 1, 6),
            (5.12, 0.12, 0.30, .ring, 3, 4),
            (5.30, 0.48, 0.18, .doubleShell, 0, 1),
            (5.48, 0.89, 0.29, .palm, 2, 0),
            (5.96, 0.24, 0.22, .crossette, 4, 6),
            (6.44, 0.72, 0.47, .strobe, 1, 0),
            (6.92, 0.38, 0.17, .heart, 0, 6),
            (7.48, 0.60, 0.34, .saturn, 3, 1),
            (8.06, 0.48, 0.24, .chrysanthemum, 5, 1)
        ]
        let depths: [CGFloat] = [
            0.88, 1.10, 0.94, 0.82, 1.04, 1.14, 0.90,
            0.98, 0.86, 1.06, 0.92, 1.12, 0.96, 0.80,
            1.08, 0.90, 1.02, 0.86, 1.10, 0.94, 1.00
        ]
        for sequence in 0..<volleys.count {
            let shell = volleys[sequence]
            let color = palette[shell.color]
            let accent = palette[shell.accent]
            let depthScale = depths[sequence % depths.count]
            let destination = CGPoint(
                x: bounds.width * shell.x,
                y: bounds.height * shell.y
            )
            let flightDuration = 0.34
                + Double((1 - shell.y) * 0.08)
            let drift = (
                shell.x < 0.5
                    ? -bounds.width * 0.055
                    : bounds.width * 0.055
            )
            let start = CGPoint(
                x: max(
                    14,
                    min(
                        bounds.width - 14,
                        destination.x + drift
                    )
                ),
                y: bounds.height + 14
            )
            let control = CGPoint(
                x: destination.x + drift * 0.82,
                y: destination.y
                    + (bounds.height - destination.y) * 0.66
            )
            schedule(after: shell.delay, token: token) { [weak self] in
                guard let self else { return }
                self.onAtmosphere?(FireworkAtmospherePulse(
                    color: color,
                    accent: accent,
                    origin: CGPoint(x: shell.x, y: shell.y),
                    intensity: 0.26,
                    depth: depthScale,
                    phase: .launch
                ))
                self.launchFireworkRocket(
                    from: start,
                    control: control,
                    to: destination,
                    color: color,
                    flightDuration: flightDuration,
                    depthScale: depthScale,
                    token: token
                )
            }
            schedule(
                after: shell.delay + flightDuration,
                token: token
            ) {
                [weak self] in
                guard let self else { return }
                let burstIntensity = min(
                    1,
                    0.72 + (depthScale - 0.80) * 0.78
                )
                self.onAtmosphere?(FireworkAtmospherePulse(
                    color: color,
                    accent: accent,
                    origin: CGPoint(x: shell.x, y: shell.y),
                    intensity: burstIntensity,
                    depth: depthScale,
                    phase: .burst
                ))
                self.burstFirework(
                    at: destination,
                    normalizedX: shell.x,
                    normalizedY: shell.y,
                    color: color,
                    accent: accent,
                    style: shell.style,
                    depthScale: depthScale,
                    token: token
                )
            }
        }
        playHaptic(.light)
    }

    private func launchFireworkRocket(
        from start: CGPoint,
        control: CGPoint,
        to destination: CGPoint,
        color: UIColor,
        flightDuration: TimeInterval,
        depthScale: CGFloat,
        token: UUID
    ) {
        let depth = min(1.18, max(0.80, depthScale))
        let path = UIBezierPath()
        path.move(to: start)
        path.addQuadCurve(
            to: destination,
            controlPoint: control
        )

        let trailLayers: [(CGFloat, CGFloat, CGFloat)] = [
            (6.4, 0.22, 15),
            (3.2, 0.56, 11),
            (1.45, 0.96, 7)
        ]
        for (index, spec) in trailLayers.enumerated() {
            let trail = CAShapeLayer()
            trail.frame = bounds
            trail.path = path.cgPath
            trail.fillColor = UIColor.clear.cgColor
            trail.strokeColor = color
                .withAlphaComponent(spec.1).cgColor
            trail.lineWidth = spec.0 * depth
            trail.lineCap = .round
            trail.shadowColor = color.cgColor
            trail.shadowOpacity = index == 2 ? 0.96 : 0.52
            trail.shadowRadius = spec.2 * depth
            trail.shadowOffset = .zero

            let draw = CAKeyframeAnimation(
                keyPath: "strokeEnd"
            )
            draw.values = [0, 1, 1]
            draw.keyTimes = [0, 0.80, 1]
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0.94, 0.56, 0.16, 0]
            fade.keyTimes = [0, 0.10, 0.40, 0.76, 1]
            let group = CAAnimationGroup()
            group.animations = [draw, fade]
            group.duration = flightDuration + 0.24
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            trail.add(group, forKey: "firework.trail.\(index)")
            addLayer(trail)
        }

        let rocket = CALayer()
        rocket.contents = StickerParticleArt.spark
        rocket.contentsGravity = .resizeAspect
        rocket.bounds = CGRect(
            x: 0,
            y: 0,
            width: 20 * depth,
            height: 20 * depth
        )
        rocket.position = start
        rocket.shadowColor = color.cgColor
        rocket.shadowOpacity = 1
        rocket.shadowRadius = 12 * depth
        rocket.shadowOffset = .zero

        let flight = CAKeyframeAnimation(keyPath: "position")
        flight.path = path.cgPath
        flight.calculationMode = .paced
        flight.timingFunction = CAMediaTimingFunction(
            name: .easeOut
        )
        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.18, 0.58, 0.94, 0.24]
        scale.keyTimes = [0, 0.28, 0.78, 1]
        let opacity = CAKeyframeAnimation(keyPath: "opacity")
        opacity.values = [0, 0.96, 1, 0]
        opacity.keyTimes = [0, 0.12, 0.82, 1]
        let rocketGroup = CAAnimationGroup()
        rocketGroup.animations = [flight, scale, opacity]
        rocketGroup.duration = flightDuration
        rocketGroup.fillMode = .both
        rocketGroup.isRemovedOnCompletion = false
        rocket.add(rocketGroup, forKey: "firework.rocket")
        addLayer(rocket)

        let smoke = makeEmitter()
        smoke.emitterShape = .point
        smoke.emitterMode = .outline
        smoke.emitterPosition = start
        smoke.emitterCells = [
            particleCell(
                content: StickerParticleArt.glow,
                color: UIColor.white.withAlphaComponent(0.42),
                birthRate: 50,
                lifetime: 0.82,
                velocity: 11,
                velocityRange: 6,
                emissionLongitude: .pi / 2,
                emissionRange: 1.10,
                scale: 0.50,
                scaleRange: 0.26,
                scaleSpeed: 0.18,
                alphaSpeed: -1.0,
                spin: 0.16,
                spinRange: 0.7,
                yAcceleration: -4
            ),
            particleCell(
                content: StickerParticleArt.spark,
                color: color.withAlphaComponent(0.82),
                birthRate: 88,
                lifetime: 0.42,
                velocity: 24,
                velocityRange: 16,
                emissionLongitude: .pi / 2,
                emissionRange: 0.90,
                scale: 0.17,
                scaleRange: 0.12,
                scaleSpeed: -0.10,
                alphaSpeed: -2.1,
                spin: 2.4,
                spinRange: 5,
                yAcceleration: 48
            )
        ]
        smoke.birthRate = 1
        addLayer(smoke)
        let follow = CAKeyframeAnimation(keyPath: "emitterPosition")
        follow.path = path.cgPath
        follow.calculationMode = .paced
        follow.duration = flightDuration
        follow.timingFunction = CAMediaTimingFunction(
            name: .easeOut
        )
        follow.fillMode = .both
        follow.isRemovedOnCompletion = false
        smoke.add(follow, forKey: "firework.smoke.follow")
        schedule(after: flightDuration + 0.05, token: token) {
            smoke.birthRate = 0
        }
    }

    private func burstFirework(
        at destination: CGPoint,
        normalizedX _: CGFloat,
        normalizedY _: CGFloat,
        color: UIColor,
        accent: UIColor,
        style: FireworkShellStyle,
        depthScale: CGFloat,
        token: UUID
    ) {
        let depth = min(1.20, max(0.78, depthScale))
        let stageScale = fireworkStageScale * depth

        // A broad, slow-decaying illuminated smoke bloom gives each shell a
        // believable night-sky volume behind the crisp particle burst.
        let bloomSide = 324 * stageScale
        let bloom = CAGradientLayer()
        bloom.type = .radial
        bloom.bounds = CGRect(
            x: 0,
            y: 0,
            width: bloomSide,
            height: bloomSide
        )
        bloom.position = destination
        bloom.startPoint = CGPoint(x: 0.5, y: 0.5)
        bloom.endPoint = CGPoint(x: 1, y: 1)
        bloom.colors = [
            UIColor.white.withAlphaComponent(0.17).cgColor,
            color.withAlphaComponent(0.26).cgColor,
            accent.withAlphaComponent(0.14).cgColor,
            UIColor.clear.cgColor
        ]
        bloom.locations = [0, 0.18, 0.50, 1]
        bloom.opacity = 0
        let bloomOpacity = CAKeyframeAnimation(keyPath: "opacity")
        bloomOpacity.values = [0, 1, 0.66, 0.32, 0]
        bloomOpacity.keyTimes = [0, 0.07, 0.27, 0.62, 1]
        bloomOpacity.duration = 2.55
        let bloomScale = CAKeyframeAnimation(keyPath: "transform.scale")
        bloomScale.values = [0.30, 0.86, 1.18, 1.44]
        bloomScale.keyTimes = [0, 0.25, 0.68, 1]
        bloomScale.duration = 2.55
        let bloomDrift = CAKeyframeAnimation(keyPath: "position")
        bloomDrift.values = [
            NSValue(cgPoint: destination),
            NSValue(
                cgPoint: CGPoint(
                    x: destination.x - 7 * depth,
                    y: destination.y - 8 * depth
                )
            ),
            NSValue(
                cgPoint: CGPoint(
                    x: destination.x + 9 * depth,
                    y: destination.y - 28 * depth
                )
            )
        ]
        bloomDrift.keyTimes = [0, 0.48, 1]
        bloomDrift.duration = 2.55
        let bloomGroup = CAAnimationGroup()
        bloomGroup.animations = [
            bloomOpacity,
            bloomScale,
            bloomDrift
        ]
        bloomGroup.fillMode = .both
        bloomGroup.isRemovedOnCompletion = false
        bloom.add(bloomGroup, forKey: "firework.atmosphere.bloom")
        addLayer(bloom)

        let flashSide = 176 * stageScale
        let flash = CAGradientLayer()
        flash.type = .radial
        flash.frame = CGRect(
            x: destination.x - flashSide / 2,
            y: destination.y - flashSide / 2,
            width: flashSide,
            height: flashSide
        )
        flash.startPoint = CGPoint(x: 0.5, y: 0.5)
        flash.endPoint = CGPoint(x: 1, y: 1)
        flash.colors = [
            UIColor.white.withAlphaComponent(0.96).cgColor,
            color.withAlphaComponent(0.78).cgColor,
            accent.withAlphaComponent(0.22).cgColor,
            UIColor.clear.cgColor
        ]
        flash.locations = [0, 0.18, 0.54, 1]
        flash.opacity = 0
        let flashOpacity = CAKeyframeAnimation(keyPath: "opacity")
        flashOpacity.values = [0, 1, 0.56, 0]
        flashOpacity.keyTimes = [0, 0.10, 0.38, 1]
        let flashScale = CAKeyframeAnimation(keyPath: "transform.scale")
        flashScale.values = [0.18, 0.90, 1.22]
        flashScale.keyTimes = [0, 0.25, 1]
        let flashGroup = CAAnimationGroup()
        flashGroup.animations = [flashOpacity, flashScale]
        flashGroup.duration = 0.38
        flashGroup.fillMode = .both
        flashGroup.isRemovedOnCompletion = false
        flash.add(flashGroup, forKey: "firework.flash")
        addLayer(flash)

        if style == .ring || style == .heart || style == .saturn
            || style == .doubleShell {
            let pressure = CAShapeLayer()
            pressure.bounds = CGRect(x: 0, y: 0, width: 230, height: 230)
            pressure.position = destination
            pressure.path = UIBezierPath(
                ovalIn: CGRect(
                    x: 8,
                    y: 8,
                    width: 214,
                    height: 214
                )
            ).cgPath
            pressure.fillColor = UIColor.clear.cgColor
            pressure.strokeColor = color
                .withAlphaComponent(0.26 * depth).cgColor
            pressure.lineWidth = 1.35 * depth
            pressure.shadowColor = color.cgColor
            pressure.shadowOpacity = 0.34
            pressure.shadowRadius = 10 * depth
            pressure.shadowOffset = .zero
            pressure.opacity = 0
            let ringScale = CABasicAnimation(keyPath: "transform.scale")
            ringScale.fromValue = 0.12
            ringScale.toValue = 1.28
            ringScale.duration = 0.86
            ringScale.timingFunction = CAMediaTimingFunction(
                name: .easeOut
            )
            ringScale.fillMode = .both
            ringScale.isRemovedOnCompletion = false
            let ringFade = CAKeyframeAnimation(keyPath: "opacity")
            ringFade.values = [0, 0.82, 0.34, 0]
            ringFade.keyTimes = [0, 0.09, 0.48, 1]
            ringFade.duration = 0.88
            ringFade.fillMode = .both
            ringFade.isRemovedOnCompletion = false
            pressure.add(ringScale, forKey: "firework.pressure.scale")
            pressure.add(ringFade, forKey: "firework.pressure.fade")
            addLayer(pressure)
        }

        func sparkCell(
            _ tint: UIColor,
            birthRate: Float,
            lifetime: Float,
            velocity: CGFloat,
            velocityRange: CGFloat,
            size: CGFloat,
            sizeRange: CGFloat,
            scaleSpeed: CGFloat,
            alphaSpeed: Float,
            gravity: CGFloat,
            spin: CGFloat = 1.8
        ) -> CAEmitterCell {
            let cell = particleCell(
                content: StickerParticleArt.spark,
                color: tint,
                birthRate: birthRate,
                lifetime: lifetime,
                velocity: velocity * stageScale,
                velocityRange: velocityRange * stageScale,
                emissionLongitude: 0,
                emissionRange: .pi * 2,
                scale: size,
                scaleRange: sizeRange,
                scaleSpeed: scaleSpeed,
                alphaSpeed: alphaSpeed,
                spin: spin,
                spinRange: 4.8,
                yAcceleration: gravity * stageScale
            )
            cell.alphaRange = 0.34
            return cell
        }

        func glowCell(
            _ tint: UIColor,
            birthRate: Float,
            lifetime: Float,
            velocity: CGFloat,
            velocityRange: CGFloat,
            size: CGFloat,
            sizeRange: CGFloat,
            alphaSpeed: Float,
            gravity: CGFloat
        ) -> CAEmitterCell {
            let cell = particleCell(
                content: StickerParticleArt.glow,
                color: tint,
                birthRate: birthRate,
                lifetime: lifetime,
                velocity: velocity * stageScale,
                velocityRange: velocityRange * stageScale,
                emissionLongitude: 0,
                emissionRange: .pi * 2,
                scale: size,
                scaleRange: sizeRange,
                scaleSpeed: -0.16,
                alphaSpeed: alphaSpeed,
                spin: 0.3,
                spinRange: 1.2,
                yAcceleration: gravity * stageScale
            )
            cell.alphaRange = 0.28
            return cell
        }

        func installPoint(
            _ cells: [CAEmitterCell],
            hold: TimeInterval = 0.13
        ) {
            let emitter = makeEmitter()
            emitter.emitterShape = .point
            emitter.emitterMode = .outline
            emitter.frame = bounds
            emitter.emitterPosition = destination
            emitter.emitterSize = CGSize(width: 2, height: 2)
            emitter.beginTime = CACurrentMediaTime()
            emitter.birthRate = 1
            emitter.emitterCells = cells
            addLayer(emitter)
            schedule(after: hold, token: token) {
                emitter.birthRate = 0
            }
        }

        // A low-rate, long-lived smoke pass remains after the bright sparks
        // cool. It is intentionally light enough for 21 volleys in one show.
        installPoint([
            glowCell(
                color.withAlphaComponent(0.24 * depth),
                birthRate: 18,
                lifetime: 2.42,
                velocity: 26,
                velocityRange: 20,
                size: 1.34,
                sizeRange: 0.58,
                alphaSpeed: -0.27,
                gravity: -7
            ),
            glowCell(
                accent.withAlphaComponent(0.18 * depth),
                birthRate: 12,
                lifetime: 2.16,
                velocity: 36,
                velocityRange: 24,
                size: 1.12,
                sizeRange: 0.50,
                alphaSpeed: -0.30,
                gravity: -4
            )
        ], hold: 0.09)

        switch style {
        case .peony:
            installPoint([
                sparkCell(
                    color,
                    birthRate: 480,
                    lifetime: 1.18,
                    velocity: 274,
                    velocityRange: 152,
                    size: 0.36,
                    sizeRange: 0.22,
                    scaleSpeed: -0.20,
                    alphaSpeed: -0.92,
                    gravity: 94
                ),
                sparkCell(
                    accent,
                    birthRate: 185,
                    lifetime: 1.10,
                    velocity: 238,
                    velocityRange: 138,
                    size: 0.30,
                    sizeRange: 0.18,
                    scaleSpeed: -0.18,
                    alphaSpeed: -0.98,
                    gravity: 98
                ),
                sparkCell(
                    .white,
                    birthRate: 82,
                    lifetime: 0.58,
                    velocity: 108,
                    velocityRange: 78,
                    size: 0.24,
                    sizeRange: 0.14,
                    scaleSpeed: -0.22,
                    alphaSpeed: -1.32,
                    gravity: 68
                ),
                glowCell(
                    color.withAlphaComponent(0.54),
                    birthRate: 58,
                    lifetime: 0.74,
                    velocity: 132,
                    velocityRange: 74,
                    size: 0.58,
                    sizeRange: 0.24,
                    alphaSpeed: -1.24,
                    gravity: 42
                )
            ])

        case .chrysanthemum:
            installPoint([
                sparkCell(
                    color,
                    birthRate: 310,
                    lifetime: 1.66,
                    velocity: 226,
                    velocityRange: 116,
                    size: 0.35,
                    sizeRange: 0.18,
                    scaleSpeed: -0.25,
                    alphaSpeed: -0.64,
                    gravity: 128
                ),
                sparkCell(
                    accent,
                    birthRate: 255,
                    lifetime: 1.58,
                    velocity: 214,
                    velocityRange: 112,
                    size: 0.33,
                    sizeRange: 0.20,
                    scaleSpeed: -0.25,
                    alphaSpeed: -0.68,
                    gravity: 132
                ),
                sparkCell(
                    .white,
                    birthRate: 96,
                    lifetime: 1.20,
                    velocity: 184,
                    velocityRange: 96,
                    size: 0.24,
                    sizeRange: 0.15,
                    scaleSpeed: -0.24,
                    alphaSpeed: -0.82,
                    gravity: 118
                ),
                sparkCell(
                    accent,
                    birthRate: 140,
                    lifetime: 1.84,
                    velocity: 176,
                    velocityRange: 88,
                    size: 0.20,
                    sizeRange: 0.14,
                    scaleSpeed: -0.18,
                    alphaSpeed: -0.44,
                    gravity: 148
                )
            ], hold: 0.17)

        case .willow:
            installPoint([
                sparkCell(
                    UIColor(hex: 0xFFC857),
                    birthRate: 310,
                    lifetime: 2.08,
                    velocity: 205,
                    velocityRange: 104,
                    size: 0.32,
                    sizeRange: 0.18,
                    scaleSpeed: -0.22,
                    alphaSpeed: -0.36,
                    gravity: 158
                ),
                sparkCell(
                    UIColor(hex: 0xFFE2A4),
                    birthRate: 215,
                    lifetime: 2.00,
                    velocity: 190,
                    velocityRange: 96,
                    size: 0.29,
                    sizeRange: 0.17,
                    scaleSpeed: -0.22,
                    alphaSpeed: -0.38,
                    gravity: 162
                ),
                sparkCell(
                    color,
                    birthRate: 132,
                    lifetime: 1.84,
                    velocity: 180,
                    velocityRange: 88,
                    size: 0.26,
                    sizeRange: 0.16,
                    scaleSpeed: -0.22,
                    alphaSpeed: -0.42,
                    gravity: 156
                ),
                glowCell(
                    UIColor(hex: 0xFFD37A)
                        .withAlphaComponent(0.56),
                    birthRate: 64,
                    lifetime: 1.18,
                    velocity: 130,
                    velocityRange: 74,
                    size: 0.54,
                    sizeRange: 0.22,
                    alphaSpeed: -0.72,
                    gravity: 164
                )
            ], hold: 0.16)

        case .palm:
            installPoint([
                sparkCell(
                    color,
                    birthRate: 132,
                    lifetime: 1.56,
                    velocity: 306,
                    velocityRange: 104,
                    size: 0.58,
                    sizeRange: 0.22,
                    scaleSpeed: -0.36,
                    alphaSpeed: -0.58,
                    gravity: 118
                ),
                sparkCell(
                    accent,
                    birthRate: 98,
                    lifetime: 1.42,
                    velocity: 278,
                    velocityRange: 94,
                    size: 0.48,
                    sizeRange: 0.20,
                    scaleSpeed: -0.32,
                    alphaSpeed: -0.66,
                    gravity: 116
                )
            ], hold: 0.12)
            installPoint([
                sparkCell(
                    accent,
                    birthRate: 250,
                    lifetime: 1.28,
                    velocity: 206,
                    velocityRange: 126,
                    size: 0.24,
                    sizeRange: 0.14,
                    scaleSpeed: -0.18,
                    alphaSpeed: -0.76,
                    gravity: 126
                ),
                glowCell(
                    color.withAlphaComponent(0.58),
                    birthRate: 62,
                    lifetime: 0.88,
                    velocity: 120,
                    velocityRange: 76,
                    size: 0.60,
                    sizeRange: 0.24,
                    alphaSpeed: -1.20,
                    gravity: 52
                )
            ], hold: 0.14)

        case .crossette:
            installPoint([
                sparkCell(
                    color,
                    birthRate: 96,
                    lifetime: 0.86,
                    velocity: 228,
                    velocityRange: 82,
                    size: 0.68,
                    sizeRange: 0.18,
                    scaleSpeed: -0.48,
                    alphaSpeed: -0.78,
                    gravity: 56,
                    spin: 3.8
                ),
                sparkCell(
                    accent,
                    birthRate: 52,
                    lifetime: 0.82,
                    velocity: 218,
                    velocityRange: 76,
                    size: 0.58,
                    sizeRange: 0.16,
                    scaleSpeed: -0.44,
                    alphaSpeed: -0.84,
                    gravity: 58,
                    spin: 3.4
                )
            ], hold: 0.11)
            for index in 0..<8 {
                let angle = CGFloat(index) * .pi * 2 / 8
                let child = CGPoint(
                    x: destination.x
                        + cos(angle) * 86 * stageScale,
                    y: destination.y
                        + sin(angle) * 86 * stageScale
                )
                schedule(
                    after: 0.23,
                    token: token
                ) { [weak self] in
                    guard let self else { return }
                    let emitter = self.makeEmitter()
                    emitter.emitterShape = .point
                    emitter.emitterMode = .outline
                    emitter.frame = self.bounds
                    emitter.emitterPosition = child
                    emitter.emitterSize = CGSize(width: 2, height: 2)
                    emitter.beginTime = CACurrentMediaTime()
                    emitter.birthRate = 1
                    emitter.emitterCells = [
                        sparkCell(
                            index.isMultiple(of: 2)
                                ? accent
                                : color,
                            birthRate: 52,
                            lifetime: 0.58,
                            velocity: 86,
                            velocityRange: 46,
                            size: 0.25,
                            sizeRange: 0.14,
                            scaleSpeed: -0.30,
                            alphaSpeed: -1.15,
                            gravity: 122
                        ),
                        sparkCell(
                            .white,
                            birthRate: 18,
                            lifetime: 0.46,
                            velocity: 68,
                            velocityRange: 38,
                            size: 0.18,
                            sizeRange: 0.10,
                            scaleSpeed: -0.28,
                            alphaSpeed: -1.35,
                            gravity: 118
                        )
                    ]
                    self.addLayer(emitter)
                    self.schedule(
                        after: 0.07,
                        token: token
                    ) {
                        emitter.birthRate = 0
                    }
                }
            }

        case .strobe:
            let white = sparkCell(
                .white,
                birthRate: 210,
                lifetime: 1.68,
                velocity: 190,
                velocityRange: 136,
                size: 0.27,
                sizeRange: 0.16,
                scaleSpeed: -0.08,
                alphaSpeed: -0.40,
                gravity: 108
            )
            let ice = sparkCell(
                accent,
                birthRate: 190,
                lifetime: 1.62,
                velocity: 184,
                velocityRange: 132,
                size: 0.25,
                sizeRange: 0.15,
                scaleSpeed: -0.08,
                alphaSpeed: -0.44,
                gravity: 106
            )
            let warm = sparkCell(
                color,
                birthRate: 170,
                lifetime: 1.56,
                velocity: 178,
                velocityRange: 126,
                size: 0.24,
                sizeRange: 0.15,
                scaleSpeed: -0.06,
                alphaSpeed: -0.46,
                gravity: 104
            )
            [white, ice, warm].forEach {
                $0.alphaRange = 0.46
            }
            installPoint([white, ice, warm], hold: 0.18)

        case .doubleShell:
            installPoint([
                sparkCell(
                    color,
                    birthRate: 390,
                    lifetime: 1.02,
                    velocity: 298,
                    velocityRange: 132,
                    size: 0.34,
                    sizeRange: 0.18,
                    scaleSpeed: -0.22,
                    alphaSpeed: -0.96,
                    gravity: 92
                ),
                sparkCell(
                    .white,
                    birthRate: 92,
                    lifetime: 0.62,
                    velocity: 196,
                    velocityRange: 96,
                    size: 0.23,
                    sizeRange: 0.13,
                    scaleSpeed: -0.24,
                    alphaSpeed: -1.26,
                    gravity: 86
                )
            ], hold: 0.10)
            installPoint([
                sparkCell(
                    accent,
                    birthRate: 285,
                    lifetime: 1.58,
                    velocity: 184,
                    velocityRange: 96,
                    size: 0.35,
                    sizeRange: 0.19,
                    scaleSpeed: -0.24,
                    alphaSpeed: -0.62,
                    gravity: 118
                ),
                sparkCell(
                    color,
                    birthRate: 150,
                    lifetime: 1.46,
                    velocity: 166,
                    velocityRange: 88,
                    size: 0.28,
                    sizeRange: 0.16,
                    scaleSpeed: -0.22,
                    alphaSpeed: -0.68,
                    gravity: 122
                )
            ], hold: 0.15)

        case .ring:
            let ringRadius = min(
                132 * stageScale,
                min(bounds.width, bounds.height) * 0.34
            )
            var points: [CGPoint] = []
            for index in 0..<52 {
                let angle = CGFloat(index) * .pi * 2 / 52
                points.append(
                    CGPoint(
                        x: destination.x + cos(angle) * ringRadius,
                        y: destination.y
                            + sin(angle) * ringRadius * 0.94
                    )
                )
            }
            burstShapeFirework(
                center: destination,
                destinations: points,
                color: color,
                accent: accent,
                stageScale: stageScale
            )
            installPoint([
                sparkCell(
                    accent,
                    birthRate: 95,
                    lifetime: 0.82,
                    velocity: 92,
                    velocityRange: 68,
                    size: 0.24,
                    sizeRange: 0.14,
                    scaleSpeed: -0.28,
                    alphaSpeed: -1.18,
                    gravity: 76
                )
            ], hold: 0.10)

        case .heart:
            let heartRadius = min(
                116 * stageScale,
                min(bounds.width, bounds.height) * 0.31
            )
            var points: [CGPoint] = []
            let count = 40
            for index in 0..<count {
                let angle = CGFloat(index) * .pi * 2 / CGFloat(count)
                let sine = sin(angle)
                let x: CGFloat = 16 * sine * sine * sine
                let y: CGFloat = 13 * cos(angle)
                    - 5 * cos(angle * 2)
                    - 2 * cos(angle * 3)
                    - cos(angle * 4)
                points.append(
                    CGPoint(
                        x: destination.x
                            + x / 16 * heartRadius,
                        y: destination.y
                            - y / 17 * heartRadius * 0.94
                    )
                )
            }
            burstShapeFirework(
                center: destination,
                destinations: points,
                color: color,
                accent: accent,
                stageScale: stageScale,
                duration: 1.72
            )

        case .saturn:
            let ringRadius = min(
                138 * stageScale,
                min(bounds.width, bounds.height) * 0.35
            )
            var ring: [CGPoint] = []
            for index in 0..<54 {
                let angle = CGFloat(index) * .pi * 2 / 54
                ring.append(
                    CGPoint(
                        x: destination.x
                            + cos(angle) * ringRadius,
                        y: destination.y
                            + sin(angle) * ringRadius * 0.36
                    )
                )
            }
            burstShapeFirework(
                center: destination,
                destinations: ring,
                color: color,
                accent: accent,
                stageScale: stageScale,
                duration: 1.58
            )
            installPoint([
                sparkCell(
                    color,
                    birthRate: 260,
                    lifetime: 1.16,
                    velocity: 164,
                    velocityRange: 124,
                    size: 0.32,
                    sizeRange: 0.17,
                    scaleSpeed: -0.22,
                    alphaSpeed: -0.82,
                    gravity: 96
                ),
                sparkCell(
                    accent,
                    birthRate: 130,
                    lifetime: 1.08,
                    velocity: 144,
                    velocityRange: 108,
                    size: 0.26,
                    sizeRange: 0.15,
                    scaleSpeed: -0.20,
                    alphaSpeed: -0.90,
                    gravity: 94
                )
            ], hold: 0.12)
        }

        if style == .ring || style == .heart
            || style == .saturn {
            playHaptic(.soft)
        }
    }

    private func burstShapeFirework(
        center: CGPoint,
        destinations: [CGPoint],
        color: UIColor,
        accent: UIColor,
        stageScale: CGFloat,
        duration: TimeInterval = 1.56
    ) {
        let startTime = CACurrentMediaTime() + 0.025
        let dotSide = min(11, max(8, 9.4 * stageScale))
        for (index, destination) in destinations.enumerated() {
            let dot = CAShapeLayer()
            dot.bounds = CGRect(
                x: 0,
                y: 0,
                width: dotSide,
                height: dotSide
            )
            dot.position = center
            dot.path = UIBezierPath(
                ovalIn: dot.bounds.insetBy(dx: 0.8, dy: 0.8)
            ).cgPath
            let tint: UIColor
            if index.isMultiple(of: 7) {
                tint = .white
            } else if index.isMultiple(of: 3) {
                tint = accent
            } else {
                tint = color
            }
            dot.fillColor = tint.cgColor
            dot.shadowColor = tint.cgColor
            dot.shadowOpacity = 0.96
            dot.shadowRadius = 7.5 * min(stageScale, 1.25)
            dot.shadowOffset = .zero
            dot.opacity = 0

            let delta = CGPoint(
                x: destination.x - center.x,
                y: destination.y - center.y
            )
            let midpoint = CGPoint(
                x: center.x + delta.x * 0.42,
                y: center.y + delta.y * 0.42
            )
            let settle = CGPoint(
                x: destination.x,
                y: destination.y + 8 * stageScale
            )
            let end = CGPoint(
                x: destination.x,
                y: destination.y + 24 * stageScale
            )
            let move = CAKeyframeAnimation(keyPath: "position")
            move.values = [
                NSValue(cgPoint: center),
                NSValue(cgPoint: midpoint),
                NSValue(cgPoint: settle),
                NSValue(cgPoint: end)
            ]
            move.keyTimes = [0, 0.34, 0.76, 1]
            move.timingFunctions = [
                CAMediaTimingFunction(name: .easeOut),
                CAMediaTimingFunction(name: .easeOut),
                CAMediaTimingFunction(name: .easeIn)
            ]

            let scale = CAKeyframeAnimation(keyPath: "transform.scale")
            scale.values = [0.14, 1.18, 1.0, 0.22]
            scale.keyTimes = [0, 0.34, 0.76, 1]
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 0.94, 0]
            fade.keyTimes = [0, 0.12, 0.78, 1]
            let group = CAAnimationGroup()
            group.animations = [move, scale, fade]
            group.beginTime = startTime
                + Double(index % 5) * 0.003
            group.duration = duration
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            dot.add(group, forKey: "firework.shape.star")
            addLayer(dot)
        }
    }

    private func playEcho(token: UUID, origin: CGPoint?) {
        addVeil(strength: 0.12, duration: 2.02)
        let center = origin ?? CGPoint(
            x: bounds.midX,
            y: bounds.midY
        )
        let messageImage = makeEffectMessageBubble(
            text: currentText.trimmingCharacters(in: .whitespacesAndNewlines)
                .isEmpty
                ? "Message"
                : currentText
        )
        let sourceSize = messageImage.size
        for index in 0..<9 {
            let bubble = CALayer()
            bubble.contents = messageImage.cgImage
            bubble.contentsGravity = .resizeAspect
            bubble.bounds = CGRect(origin: .zero, size: sourceSize)
            bubble.position = CGPoint(
                x: center.x,
                y: center.y - CGFloat(index / 3) * 10
            )
            bubble.shadowColor = UIColor(hex: 0x56B6FF).cgColor
            bubble.shadowOpacity = 0.46
            bubble.shadowRadius = 12
            bubble.shadowOffset = .zero
            bubble.opacity = 0

            let angle = CGFloat(index) * 2.399 - .pi / 2
            let distance = CGFloat(
                94 + (index % 4) * 36 + (index / 3) * 14
            )
            let destination = CGPoint(
                x: center.x + cos(angle) * distance,
                y: center.y + sin(angle) * distance * 0.76 - 24
            )
            let move = CABasicAnimation(keyPath: "position")
            move.fromValue = NSValue(cgPoint: center)
            move.toValue = NSValue(cgPoint: destination)
            let scale = CABasicAnimation(keyPath: "transform.scale")
            scale.fromValue = 0.22
            scale.toValue = 0.52 + CGFloat(index % 4) * 0.075
            let rotate = CABasicAnimation(keyPath: "transform.rotation.z")
            rotate.fromValue = 0
            rotate.toValue = (index.isMultiple(of: 2) ? 1 : -1)
                * CGFloat(0.04 + Double(index % 3) * 0.018)
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0.90, 0.58, 0]
            fade.keyTimes = [0, 0.12, 0.54, 1]
            let group = CAAnimationGroup()
            group.animations = [move, scale, rotate, fade]
            group.beginTime = CACurrentMediaTime() + Double(index) * 0.048
            group.duration = 1.46
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            group.timingFunction = CAMediaTimingFunction(
                name: .easeOut
            )
            bubble.add(group, forKey: "echo.bubble.\(index)")
            addLayer(bubble)
        }
        let core = CALayer()
        core.contents = messageImage.cgImage
        core.contentsGravity = .resizeAspect
        core.bounds = CGRect(origin: .zero, size: sourceSize)
        core.position = center
        core.shadowColor = UIColor(hex: 0x42A6FF).cgColor
        core.shadowOpacity = 0.78
        core.shadowRadius = 18
        core.shadowOffset = .zero
        let coreScale = CAKeyframeAnimation(keyPath: "transform.scale")
        coreScale.values = [0.20, 1.14, 0.94, 0.99]
        coreScale.keyTimes = [0, 0.30, 0.58, 1]
        let coreFade = CAKeyframeAnimation(keyPath: "opacity")
        coreFade.values = [0, 1, 1, 0]
        coreFade.keyTimes = [0, 0.14, 0.70, 1]
        let coreGroup = CAAnimationGroup()
        coreGroup.animations = [coreScale, coreFade]
        coreGroup.duration = 1.50
        coreGroup.fillMode = .both
        coreGroup.isRemovedOnCompletion = false
        core.add(coreGroup, forKey: "echo.core")
        addLayer(core)
        playHaptic(.soft)
    }

    private func makeEffectMessageBubble(text: String) -> UIImage {
        let font = UIFont.systemFont(ofSize: 17, weight: .regular)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byWordWrapping
        paragraph.alignment = .left
        let attributed = NSAttributedString(
            string: text,
            attributes: [
                .font: font,
                .foregroundColor: UIColor(ChatTheme.mineInk),
                .paragraphStyle: paragraph
            ]
        )
        let measured = attributed.boundingRect(
            with: CGSize(width: 232, height: 180),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        )
        let size = CGSize(
            width: max(62, ceil(measured.width) + 30),
            height: max(42, ceil(measured.height) + 18)
        )
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = UIScreen.main.scale
        return UIGraphicsImageRenderer(size: size, format: format).image {
            _ in
            let box = CGRect(origin: .zero, size: size).insetBy(
                dx: 1,
                dy: 1
            )
            let path = UIBezierPath(
                roundedRect: box,
                cornerRadius: min(22, box.height / 2)
            )
            UIColor(ChatTheme.bubbleMine).setFill()
            path.fill()
            UIColor.white.withAlphaComponent(0.15).setStroke()
            path.lineWidth = 0.8
            path.stroke()
            attributed.draw(
                with: CGRect(
                    x: 14,
                    y: 9,
                    width: size.width - 28,
                    height: size.height - 18
                ),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                context: nil
            )
        }
    }

    private func playSpotlight(token: UUID) {
        let total: TimeInterval = 2.48
        let rigY = max(58, bounds.height * 0.09)
        let startTime = CACurrentMediaTime()
        addVeil(strength: 0.68, duration: total)

        let pool = CAGradientLayer()
        pool.type = .radial
        pool.frame = CGRect(
            x: bounds.midX - bounds.width * 0.42,
            y: bounds.height * 0.48,
            width: bounds.width * 0.84,
            height: bounds.height * 0.48
        )
        pool.startPoint = CGPoint(x: 0.5, y: 0.5)
        pool.endPoint = CGPoint(x: 1, y: 1)
        pool.colors = [
            UIColor(hex: 0xDDF4FF).withAlphaComponent(0.38).cgColor,
            UIColor(hex: 0x72C4FF).withAlphaComponent(0.18).cgColor,
            UIColor.clear.cgColor
        ]
        pool.locations = [0, 0.42, 1]
        pool.opacity = 0
        let poolFade = CAKeyframeAnimation(keyPath: "opacity")
        poolFade.values = spotlightFlickerValues(
            peak: 0.66,
            seed: 0.37
        )
        poolFade.keyTimes = spotlightFlickerTimes(
            count: poolFade.values?.count ?? 0
        )
        let poolScale = CAKeyframeAnimation(keyPath: "transform.scale")
        poolScale.values = [0.74, 1.08, 0.98, 1.03, 0.96, 0.72]
        poolScale.keyTimes = [0, 0.16, 0.34, 0.58, 0.82, 1]
        let poolGroup = CAAnimationGroup()
        poolGroup.animations = [poolFade, poolScale]
        poolGroup.beginTime = startTime + 0.03
        poolGroup.duration = total - 0.12
        poolGroup.fillMode = .both
        poolGroup.isRemovedOnCompletion = false
        pool.add(poolGroup, forKey: "spotlight.pool")
        addLayer(pool)

        let pulse = CAGradientLayer()
        pulse.type = .radial
        pulse.frame = bounds
        pulse.startPoint = CGPoint(x: 0.5, y: 0.34)
        pulse.endPoint = CGPoint(x: 1, y: 1)
        pulse.colors = [
            UIColor.white.withAlphaComponent(0.30).cgColor,
            UIColor(hex: 0x8BD8FF).withAlphaComponent(0.13).cgColor,
            UIColor.clear.cgColor
        ]
        pulse.locations = [0, 0.34, 1]
        pulse.opacity = 0
        let pulseFade = CAKeyframeAnimation(keyPath: "opacity")
        pulseFade.values = spotlightFlickerValues(
            peak: 0.46,
            seed: 0.13
        )
        pulseFade.keyTimes = spotlightFlickerTimes(
            count: pulseFade.values?.count ?? 0
        )
        let pulseScale = CAKeyframeAnimation(keyPath: "transform.scale")
        pulseScale.values = [0.82, 1.06, 0.98, 1.04, 1]
        pulseScale.keyTimes = [0, 0.18, 0.42, 0.76, 1]
        let pulseGroup = CAAnimationGroup()
        pulseGroup.animations = [pulseFade, pulseScale]
        pulseGroup.beginTime = startTime + 0.06
        pulseGroup.duration = total - 0.16
        pulseGroup.fillMode = .both
        pulseGroup.isRemovedOnCompletion = false
        pulse.add(pulseGroup, forKey: "spotlight.pulse")
        addLayer(pulse)

        let rig = CAGradientLayer()
        rig.frame = CGRect(
            x: bounds.width * 0.08,
            y: rigY,
            width: bounds.width * 0.84,
            height: 3
        )
        rig.colors = [
            UIColor.clear.cgColor,
            UIColor(hex: 0xC8D4E7).withAlphaComponent(0.20).cgColor,
            UIColor.white.withAlphaComponent(0.54).cgColor,
            UIColor(hex: 0xC8D4E7).withAlphaComponent(0.20).cgColor,
            UIColor.clear.cgColor
        ]
        rig.locations = [0, 0.20, 0.50, 0.80, 1]
        rig.opacity = 0
        let rigFade = CAKeyframeAnimation(keyPath: "opacity")
        rigFade.values = [0, 0.82, 0.56, 0.90, 0.62, 0.86, 0.58, 0]
        rigFade.keyTimes = [0, 0.07, 0.17, 0.32, 0.50, 0.70, 0.88, 1]
        rigFade.beginTime = startTime + 0.02
        rigFade.duration = total - 0.18
        rigFade.fillMode = .both
        rigFade.isRemovedOnCompletion = false
        rig.add(rigFade, forKey: "spotlight.rig")
        addLayer(rig)

        struct BeamSpec {
            let sourceX: CGFloat
            let targetX: CGFloat
            let spread: CGFloat
            let color: UIColor
            let delay: CFTimeInterval
            let seed: CGFloat
            let brightness: CGFloat
        }
        let specs: [BeamSpec] = [
            BeamSpec(
                sourceX: 0.18,
                targetX: 0.14,
                spread: 0.22,
                color: UIColor(hex: 0x72C8FF),
                delay: 0.00,
                seed: 0.19,
                brightness: 0.54
            ),
            BeamSpec(
                sourceX: 0.82,
                targetX: 0.86,
                spread: 0.22,
                color: UIColor(hex: 0xB8A4FF),
                delay: 0.03,
                seed: 0.47,
                brightness: 0.50
            ),
            BeamSpec(
                sourceX: 0.32,
                targetX: 0.28,
                spread: 0.18,
                color: UIColor(hex: 0x8ED5FF),
                delay: 0.06,
                seed: 0.71,
                brightness: 0.42
            ),
            BeamSpec(
                sourceX: 0.68,
                targetX: 0.72,
                spread: 0.18,
                color: UIColor(hex: 0xD6C5FF),
                delay: 0.04,
                seed: 0.58,
                brightness: 0.44
            ),
            BeamSpec(
                sourceX: 0.50,
                targetX: 0.50,
                spread: 0.25,
                color: UIColor(hex: 0xEAF8FF),
                delay: 0.01,
                seed: 0.07,
                brightness: 0.78
            )
        ]
        for (index, spec) in specs.enumerated() {
            let beginTime = startTime + spec.delay
            let duration = total - spec.delay - 0.16
            addSpotlightCone(
                sourceX: spec.sourceX,
                targetX: spec.targetX,
                spread: spec.spread,
                sourceWidth: index == 4 ? 7 : 5,
                color: spec.color,
                peakOpacity: spec.brightness,
                ripple: 0.022 + CGFloat(index % 3) * 0.008,
                seed: spec.seed,
                beginTime: beginTime,
                duration: duration,
                index: index
            )
            addSpotlightCone(
                sourceX: spec.sourceX,
                targetX: spec.targetX,
                spread: spec.spread * 0.46,
                sourceWidth: index == 4 ? 2.6 : 1.8,
                color: index == 4
                    ? UIColor.white
                    : UIColor(hex: 0xD9F3FF),
                peakOpacity: index == 4 ? 0.52 : 0.24,
                ripple: 0.018 + CGFloat(index % 2) * 0.008,
                seed: spec.seed + 0.21,
                beginTime: beginTime + 0.015,
                duration: duration,
                index: 20 + index
            )
            addSpotlightLamp(
                at: CGPoint(x: bounds.width * spec.sourceX, y: rigY),
                color: spec.color,
                seed: spec.seed,
                beginTime: beginTime,
                duration: duration,
                index: index
            )
        }

        let trimmed = currentText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if !trimmed.isEmpty {
            let image = makeEffectMessageBubble(text: trimmed)
            let message = CALayer()
            message.contents = image.cgImage
            message.contentsGravity = .resizeAspect
            message.bounds = CGRect(origin: .zero, size: image.size)
            message.position = CGPoint(
                x: bounds.midX,
                y: bounds.height * 0.59
            )
            message.shadowColor = UIColor(hex: 0xA8DEFF).cgColor
            message.shadowOpacity = 0.58
            message.shadowRadius = 24
            message.shadowOffset = .zero
            message.opacity = 0
            message.zPosition = 30

            let scale = CAKeyframeAnimation(keyPath: "transform.scale")
            scale.values = [0.70, 1.10, 1.01, 1.035, 1.0]
            scale.keyTimes = [0, 0.22, 0.48, 0.72, 1]
            let rise = CAKeyframeAnimation(keyPath: "position.y")
            rise.values = [
                bounds.height * 0.67,
                bounds.height * 0.59,
                bounds.height * 0.57,
                bounds.height * 0.585,
                bounds.height * 0.59
            ]
            rise.keyTimes = [0, 0.22, 0.46, 0.72, 1]
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 0.98, 1, 0.92, 1, 0.90, 0]
            fade.keyTimes = [0, 0.12, 0.23, 0.38, 0.52, 0.68, 0.86, 1]
            let messageGroup = CAAnimationGroup()
            messageGroup.animations = [scale, rise, fade]
            messageGroup.beginTime = startTime + 0.12
            messageGroup.duration = total - 0.30
            messageGroup.fillMode = .both
            messageGroup.isRemovedOnCompletion = false
            messageGroup.timingFunction = CAMediaTimingFunction(
                name: .easeInEaseOut
            )
            message.add(messageGroup, forKey: "spotlight.message")
            addLayer(message)
        }

        let emitter = makeEmitter()
        emitter.emitterShape = .rectangle
        emitter.emitterMode = .outline
        emitter.emitterCells = [
            particleCell(
                content: StickerParticleArt.glow,
                color: UIColor(hex: 0xD9F3FF),
                birthRate: 76,
                lifetime: 1.60,
                velocity: 29,
                velocityRange: 24,
                emissionLongitude: -.pi / 2,
                emissionRange: .pi * 1.82,
                scale: 0.16,
                scaleRange: 0.12,
                scaleSpeed: -0.05,
                alphaSpeed: -0.56,
                spin: 0.7,
                spinRange: 1.8,
                yAcceleration: -12
            ),
            particleCell(
                content: StickerParticleArt.spark,
                color: UIColor.white,
                birthRate: 34,
                lifetime: 1.12,
                velocity: 46,
                velocityRange: 30,
                emissionLongitude: -.pi / 2,
                emissionRange: .pi * 1.75,
                scale: 0.12,
                scaleRange: 0.08,
                scaleSpeed: -0.06,
                alphaSpeed: -0.72,
                spin: 1.2,
                spinRange: 2.8,
                yAcceleration: 6
            )
        ]
        addEmitter(
            emitter,
            x: 0.5,
            y: 0.58,
            width: 0.48,
            height: 0.34
        )
        schedule(after: 1.42, token: token) {
            emitter.birthRate = 0
        }

        playHaptic(.light)
        schedule(after: 0.16, token: token) { [weak self] in
            guard let self, self.allowsFeedback else { return }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(
                intensity: 0.68
            )
        }
        schedule(after: 0.52, token: token) { [weak self] in
            self?.playHaptic(.selection)
        }
    }

    private func addSpotlightCone(
        sourceX: CGFloat,
        targetX: CGFloat,
        spread: CGFloat,
        sourceWidth: CGFloat,
        color: UIColor,
        peakOpacity: CGFloat,
        ripple: CGFloat,
        seed: CGFloat,
        beginTime: CFTimeInterval,
        duration: CFTimeInterval,
        index: Int
    ) {
        let cone = CAGradientLayer()
        cone.frame = bounds
        cone.startPoint = CGPoint(x: 0.5, y: 0)
        cone.endPoint = CGPoint(x: 0.5, y: 1)
        cone.colors = [
            UIColor.white.withAlphaComponent(0.92).cgColor,
            color.withAlphaComponent(0.72).cgColor,
            color.withAlphaComponent(0.24).cgColor,
            UIColor.clear.cgColor
        ]
        cone.locations = [0, 0.24, 0.72, 1]
        cone.opacity = 0
        cone.masksToBounds = false
        cone.zPosition = 4

        let mask = CAShapeLayer()
        mask.frame = bounds
        mask.fillColor = UIColor.black.cgColor
        let path = spotlightConePath(
            sourceX: sourceX,
            sourceWidth: sourceWidth,
            targetX: targetX,
            spread: spread
        )
        mask.path = path.cgPath
        cone.mask = mask

        let sweep = CAKeyframeAnimation(keyPath: "path")
        sweep.values = [
            spotlightConePath(
                sourceX: sourceX,
                sourceWidth: sourceWidth,
                targetX: targetX - ripple,
                spread: spread
            ).cgPath,
            spotlightConePath(
                sourceX: sourceX,
                sourceWidth: sourceWidth,
                targetX: targetX + ripple * 0.8,
                spread: spread * 1.08
            ).cgPath,
            spotlightConePath(
                sourceX: sourceX,
                sourceWidth: sourceWidth,
                targetX: targetX - ripple * 0.34,
                spread: spread * 0.95
            ).cgPath,
            spotlightConePath(
                sourceX: sourceX,
                sourceWidth: sourceWidth,
                targetX: targetX + ripple * 0.18,
                spread: spread
            ).cgPath
        ]
        sweep.keyTimes = [0, 0.24, 0.62, 1]
        sweep.calculationMode = .linear
        sweep.beginTime = beginTime
        sweep.duration = duration
        sweep.fillMode = .both
        sweep.isRemovedOnCompletion = false
        mask.add(sweep, forKey: "spotlight.cone.\(index)")

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = spotlightFlickerValues(
            peak: peakOpacity,
            seed: seed
        )
        fade.keyTimes = spotlightFlickerTimes(
            count: fade.values?.count ?? 0
        )
        fade.calculationMode = .linear
        fade.beginTime = beginTime
        fade.duration = duration
        fade.fillMode = .both
        fade.isRemovedOnCompletion = false
        cone.add(fade, forKey: "spotlight.cone.fade.\(index)")
        addLayer(cone)
    }

    private func spotlightConePath(
        sourceX: CGFloat,
        sourceWidth: CGFloat,
        targetX: CGFloat,
        spread: CGFloat
    ) -> UIBezierPath {
        let rigY = max(58, bounds.height * 0.09)
        let targetY = bounds.height * 1.05
        let source = CGPoint(
            x: bounds.width * sourceX,
            y: rigY - 2
        )
        let path = UIBezierPath()
        path.move(to: CGPoint(
            x: source.x - sourceWidth / 2,
            y: source.y
        ))
        path.addLine(to: CGPoint(
            x: bounds.width * (targetX + spread),
            y: targetY
        ))
        path.addQuadCurve(
            to: CGPoint(
                x: bounds.width * (targetX - spread),
                y: targetY
            ),
            controlPoint: CGPoint(
                x: bounds.width * targetX,
                y: targetY + bounds.height * 0.045
            )
        )
        path.addLine(to: CGPoint(
            x: source.x + sourceWidth / 2,
            y: source.y
        ))
        path.close()
        return path
    }

    private func addSpotlightLamp(
        at center: CGPoint,
        color: UIColor,
        seed: CGFloat,
        beginTime: CFTimeInterval,
        duration: CFTimeInterval,
        index: Int
    ) {
        let halo = CAGradientLayer()
        halo.type = .radial
        halo.frame = CGRect(
            x: center.x - 34,
            y: center.y - 34,
            width: 68,
            height: 68
        )
        halo.startPoint = CGPoint(x: 0.5, y: 0.5)
        halo.endPoint = CGPoint(x: 1, y: 1)
        halo.colors = [
            UIColor.white.withAlphaComponent(0.96).cgColor,
            color.withAlphaComponent(0.58).cgColor,
            color.withAlphaComponent(0.12).cgColor,
            UIColor.clear.cgColor
        ]
        halo.locations = [0, 0.18, 0.52, 1]
        halo.opacity = 0
        halo.zPosition = 18
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = spotlightFlickerValues(
            peak: 0.86,
            seed: seed
        )
        fade.keyTimes = spotlightFlickerTimes(
            count: fade.values?.count ?? 0
        )
        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.74, 1.26, 0.94, 1.14, 0.88, 1.08, 0.72]
        scale.keyTimes = [0, 0.12, 0.28, 0.46, 0.64, 0.82, 1]
        let group = CAAnimationGroup()
        group.animations = [fade, scale]
        group.beginTime = beginTime
        group.duration = duration
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        halo.add(group, forKey: "spotlight.lamp.halo.\(index)")
        addLayer(halo)

        let core = CALayer()
        core.bounds = CGRect(x: 0, y: 0, width: 7, height: 7)
        core.position = center
        core.opacity = 0
        core.zPosition = 20
        let dot = CALayer()
        dot.frame = core.bounds
        dot.cornerRadius = 3.5
        dot.backgroundColor = UIColor.white.cgColor
        dot.shadowColor = color.cgColor
        dot.shadowOpacity = 0.96
        dot.shadowRadius = 7
        dot.shadowOffset = .zero
        core.addSublayer(dot)
        let coreFade = CAKeyframeAnimation(keyPath: "opacity")
        coreFade.values = spotlightFlickerValues(
            peak: 1.0,
            seed: seed + 0.17
        )
        coreFade.keyTimes = spotlightFlickerTimes(
            count: coreFade.values?.count ?? 0
        )
        coreFade.beginTime = beginTime
        coreFade.duration = duration
        coreFade.fillMode = .both
        coreFade.isRemovedOnCompletion = false
        core.add(coreFade, forKey: "spotlight.lamp.core.\(index)")
        addLayer(core)
    }

    private func spotlightFlickerValues(
        peak: CGFloat,
        seed: CGFloat
    ) -> [NSNumber] {
        let count = 19
        var values: [NSNumber] = [0]
        for index in 1..<(count - 1) {
            let progress = CGFloat(index) / CGFloat(count - 1)
            let attack = min(1, progress / 0.09)
            let release = min(1, (1 - progress) / 0.13)
            let envelope = min(attack, release)
            let wave = abs(sin(CGFloat(index) * 1.73 + seed * 7.1))
            let blackout: CGFloat = [4, 10, 14].contains(index)
                ? 0.18
                : 1
            let value = peak
                * envelope
                * blackout
                * (0.26 + wave * 0.74)
            values.append(NSNumber(value: Double(value)))
        }
        values.append(0)
        return values
    }

    private func spotlightFlickerTimes(count: Int) -> [NSNumber] {
        guard count > 1 else { return [0, 1] }
        return (0..<count).map { index in
            NSNumber(value: Double(index) / Double(count - 1))
        }
    }

    private func playLasers(token: UUID) {
        addVeil(strength: 0.42, duration: 2.18)
        let colors: [UIColor] = [
            UIColor(hex: 0x52E7FF),
            UIColor(hex: 0xFF4FC8),
            UIColor(hex: 0x8C7BFF),
            UIColor(hex: 0x6DFFB5),
            UIColor(hex: 0x55A9FF),
            UIColor(hex: 0xFF7A59)
        ]
        let startTime = CACurrentMediaTime()
        for index in 0..<14 {
            let side = index.isMultiple(of: 2)
            let startY = bounds.height * (
                0.40 + CGFloat(index % 5) * 0.115
            )
            let startX = side ? -42 : bounds.width + 42
            let lane = CGFloat(index % 4)
            let targetFraction = side
                ? 0.58 + lane * 0.09
                : 0.12 + lane * 0.08
            let targetX = bounds.width * min(
                0.94,
                max(0.06, targetFraction + CGFloat((index % 3) - 1) * 0.025)
            )
            let verticalSlot = CGFloat((index * 3) % 7)
            let targetY = bounds.height * (
                0.08 + verticalSlot * 0.12
            )
            let color = colors[index % colors.count]
            let delay = Double(index) * 0.052
            let duration = 1.78 - Double(index % 3) * 0.08
            let beginTime = startTime + 0.015 + delay

            addLaserBeam(
                from: CGPoint(x: startX, y: startY),
                to: CGPoint(x: targetX, y: targetY),
                color: color,
                width: index.isMultiple(of: 3) ? 3.1 : 2.35,
                beginTime: beginTime,
                duration: duration,
                index: index
            )

            addLaserFlare(
                at: CGPoint(
                    x: side ? 4 : bounds.width - 4,
                    y: startY
                ),
                color: color,
                radius: 62,
                beginTime: beginTime,
                duration: 0.92,
                index: index
            )
            if index.isMultiple(of: 3) {
                addLaserFlare(
                    at: CGPoint(x: targetX, y: targetY),
                    color: color,
                    radius: 38,
                    beginTime: beginTime + 0.18,
                    duration: 0.72,
                    index: 100 + index
                )
            }
        }
        schedule(after: 0.10, token: token) { [weak self] in
            self?.playHaptic(.selection)
        }
        if allowsFeedback {
            let impact = UIImpactFeedbackGenerator(style: .heavy)
            impact.prepare()
            impact.impactOccurred(intensity: 0.88)
        }
    }

    private func addLaserBeam(
        from start: CGPoint,
        to end: CGPoint,
        color: UIColor,
        width: CGFloat,
        beginTime: CFTimeInterval,
        duration: CFTimeInterval,
        index: Int
    ) {
        let path = UIBezierPath()
        path.move(to: start)
        path.addLine(to: end)
        let direction: CGFloat = end.x >= start.x ? 1 : -1

        struct BeamSpec {
            let lineWidth: CGFloat
            let alpha: CGFloat
            let stroke: UIColor
            let shadow: CGFloat
            let shadowOpacity: Float
        }
        let specs = [
            BeamSpec(
                lineWidth: width * 6.0,
                alpha: 0.13,
                stroke: color,
                shadow: 36,
                shadowOpacity: 0.82
            ),
            BeamSpec(
                lineWidth: width * 2.15,
                alpha: 0.54,
                stroke: color,
                shadow: 18,
                shadowOpacity: 0.96
            ),
            BeamSpec(
                lineWidth: max(1.15, width * 0.48),
                alpha: 0.98,
                stroke: .white,
                shadow: 4,
                shadowOpacity: 1
            )
        ]

        for (part, spec) in specs.enumerated() {
            let beam = CAShapeLayer()
            beam.frame = bounds
            beam.path = path.cgPath
            beam.fillColor = UIColor.clear.cgColor
            beam.strokeColor = spec.stroke.withAlphaComponent(spec.alpha).cgColor
            beam.lineWidth = spec.lineWidth
            beam.lineCap = .round
            beam.shadowColor = color.cgColor
            beam.shadowOpacity = spec.shadowOpacity
            beam.shadowRadius = spec.shadow
            beam.shadowOffset = .zero
            beam.opacity = 0
            beam.strokeStart = 0
            beam.strokeEnd = 0

            let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
            draw.values = [0, 1, 1, 0.94]
            draw.keyTimes = [0, 0.16, 0.76, 1]
            draw.timingFunctions = [
                CAMediaTimingFunction(name: .easeOut),
                CAMediaTimingFunction(name: .linear),
                CAMediaTimingFunction(name: .easeIn)
            ]

            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 0.86, 0]
            fade.keyTimes = [0, 0.08, 0.74, 1]

            let scan = CAKeyframeAnimation(
                keyPath: "transform.translation.y"
            )
            scan.values = [
                0,
                direction * -3.2,
                direction * 3.8,
                direction * -1.2,
                0
            ]
            scan.keyTimes = [0, 0.30, 0.56, 0.80, 1]
            scan.calculationMode = .linear

            let group = CAAnimationGroup()
            group.animations = [draw, fade, scan]
            group.beginTime = beginTime
            group.duration = duration
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            beam.add(group, forKey: "lasers.beam.\(index).\(part)")
            addLayer(beam)
        }
    }

    private func addLaserFlare(
        at center: CGPoint,
        color: UIColor,
        radius: CGFloat,
        beginTime: CFTimeInterval,
        duration: CFTimeInterval,
        index: Int
    ) {
        let flare = CAGradientLayer()
        flare.type = .radial
        flare.frame = CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )
        flare.startPoint = CGPoint(x: 0.5, y: 0.5)
        flare.endPoint = CGPoint(x: 1, y: 1)
        flare.colors = [
            UIColor.white.withAlphaComponent(0.96).cgColor,
            color.withAlphaComponent(0.82).cgColor,
            color.withAlphaComponent(0.22).cgColor,
            UIColor.clear.cgColor
        ]
        flare.locations = [0, 0.12, 0.38, 1]
        flare.opacity = 0

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.32, 1.24, 1.02, 0.76]
        scale.keyTimes = [0, 0.18, 0.56, 1]
        scale.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeIn)
        ]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 0.72, 0]
        fade.keyTimes = [0, 0.14, 0.58, 1]
        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.beginTime = beginTime
        group.duration = duration
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        flare.add(group, forKey: "lasers.flare.\(index)")
        addLayer(flare)
    }

    private func playConfetti(
        token: UUID,
        origin: CGPoint?,
        bubbleFrame: CGRect?
    ) {
        let trimmed = currentText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if bubbleFrame != nil || (!trimmed.isEmpty && origin != nil) {
            launchConfettiBubble(
                token: token,
                origin: origin,
                bubbleFrame: bubbleFrame,
                text: trimmed
            )
        } else {
            launchAmbientConfetti(token: token)
        }
    }

    private func launchConfettiBubble(
        token: UUID,
        origin: CGPoint?,
        bubbleFrame: CGRect?,
        text: String
    ) {
        addVeil(strength: 0.10, duration: 2.84)
        let fallbackWidth = min(232, max(148, bounds.width * 0.48))
        let fallbackY = max(
            L.safeTop + 70,
            bounds.height - max(142, L.safeBottom + 82)
        )
        let source = bubbleFrame ?? CGRect(
            x: bounds.width - fallbackWidth - 24,
            y: fallbackY,
            width: fallbackWidth,
            height: 54
        )
        let start = origin ?? CGPoint(
            x: source.midX,
            y: source.midY
        )
        let burstX = min(
            bounds.width * 0.70,
            max(
                bounds.width * 0.30,
                bounds.midX + (start.x - bounds.midX) * 0.34
            )
        )
        let burstY = min(
            bounds.height * 0.34,
            max(
                132,
                max(bounds.height * 0.25, L.safeTop + 86)
            )
        )
        let burst = CGPoint(x: burstX, y: burstY)
        let flight: CFTimeInterval = 0.56

        let trail = makeEmitter()
        trail.renderMode = .additive
        trail.emitterShape = .point
        trail.emitterMode = .outline
        trail.emitterPosition = start
        trail.emitterSize = .zero
        trail.zPosition = 12
        trail.emitterCells = [
            particleCell(
                content: StickerParticleArt.spark,
                color: UIColor(hex: 0xFFD66A),
                birthRate: 76,
                lifetime: 0.34,
                velocity: 26,
                velocityRange: 20,
                emissionLongitude: .pi / 2,
                emissionRange: .pi * 1.4,
                scale: 0.18,
                scaleRange: 0.12,
                scaleSpeed: -0.28,
                alphaSpeed: -2.1,
                spin: 3.2,
                spinRange: 5.6,
                yAcceleration: 80
            ),
            particleCell(
                content: StickerParticleArt.glow,
                color: UIColor(hex: 0x8EDBFF),
                birthRate: 44,
                lifetime: 0.42,
                velocity: 20,
                velocityRange: 15,
                emissionLongitude: .pi / 2,
                emissionRange: .pi * 1.2,
                scale: 0.24,
                scaleRange: 0.14,
                scaleSpeed: -0.16,
                alphaSpeed: -1.55,
                spin: 0.8,
                spinRange: 1.6,
                yAcceleration: 42
            )
        ]
        addLayer(trail)
        let trailPath = CAKeyframeAnimation(keyPath: "emitterPosition")
        let trailControl = CGPoint(
            x: start.x - (start.x - burstX) * 0.16,
            y: start.y + (burstY - start.y) * 0.45
        )
        trailPath.values = [
            NSValue(cgPoint: start),
            NSValue(cgPoint: trailControl),
            NSValue(cgPoint: burst)
        ]
        trailPath.keyTimes = [0, 0.48, 1]
        trailPath.duration = flight
        trailPath.calculationMode = .linear
        trailPath.fillMode = .both
        trailPath.isRemovedOnCompletion = false
        trail.add(trailPath, forKey: "confetti.trail")
        schedule(after: flight, token: token) {
            trail.birthRate = 0
        }

        let messageImage = makeEffectMessageBubble(
            text: text.isEmpty ? "🎉" : text
        )
        let bubble = CALayer()
        bubble.contents = messageImage.cgImage
        bubble.contentsGravity = .resizeAspect
        bubble.bounds = CGRect(origin: .zero, size: source.size)
        bubble.position = start
        bubble.opacity = 0
        bubble.zPosition = 24
        bubble.shadowColor = UIColor(hex: 0x8CD3FF).cgColor
        bubble.shadowOpacity = 0.50
        bubble.shadowRadius = 18
        bubble.shadowOffset = CGSize(width: 0, height: 7)

        let arc1 = CGPoint(
            x: start.x - (start.x - burstX) * 0.08 + 10,
            y: start.y + (burstY - start.y) * 0.34
        )
        let arc2 = CGPoint(
            x: burstX + (start.x - burstX) * 0.12 - 7,
            y: burstY - (burstY - start.y) * 0.10
        )
        let move = CAKeyframeAnimation(keyPath: "position")
        move.values = [
            NSValue(cgPoint: start),
            NSValue(cgPoint: arc1),
            NSValue(cgPoint: arc2),
            NSValue(cgPoint: burst),
            NSValue(cgPoint: CGPoint(x: burst.x, y: burst.y - 3))
        ]
        move.keyTimes = [0, 0.27, 0.68, 0.92, 1]
        move.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeIn),
            CAMediaTimingFunction(name: .linear)
        ]
        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.92, 0.85, 1.05, 1.08, 0.24]
        scale.keyTimes = [0, 0.28, 0.68, 0.91, 1]
        let rotate = CAKeyframeAnimation(keyPath: "transform.rotation")
        rotate.values = [-0.055, 0.024, -0.016, 0.006, 0]
        rotate.keyTimes = [0, 0.24, 0.58, 0.84, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 1, 0.94, 0]
        fade.keyTimes = [0, 0.08, 0.80, 0.93, 1]
        let flightGroup = CAAnimationGroup()
        flightGroup.animations = [move, scale, rotate, fade]
        flightGroup.duration = flight
        flightGroup.fillMode = .both
        flightGroup.isRemovedOnCompletion = false
        bubble.add(flightGroup, forKey: "confetti.bubble.flight")
        addLayer(bubble)

        playHaptic(.soft)
        schedule(after: flight - 0.05, token: token) { [weak self] in
            guard let self else { return }
            self.burstConfetti(
                at: burst,
                token: token,
                density: 1
            )
            guard self.allowsFeedback else { return }
            let medium = UIImpactFeedbackGenerator(style: .medium)
            medium.prepare()
            medium.impactOccurred(intensity: 0.78)
        }
    }

    private func launchAmbientConfetti(token: UUID) {
        addVeil(strength: 0.08, duration: 2.78)
        let anchors = [
            CGPoint(x: bounds.width * 0.16, y: bounds.height * 0.08),
            CGPoint(x: bounds.width * 0.50, y: bounds.height * 0.04),
            CGPoint(x: bounds.width * 0.84, y: bounds.height * 0.08)
        ]
        for (index, point) in anchors.enumerated() {
            schedule(after: Double(index) * 0.11, token: token) {
                [weak self] in
                self?.burstConfetti(
                    at: point,
                    token: token,
                    density: 0.44
                )
            }
        }
        playHaptic(.light)
    }

    private func burstConfetti(
        at center: CGPoint,
        token: UUID,
        density: CGFloat
    ) {
        let burstTime = CACurrentMediaTime()
        let flashSize = min(bounds.width * 0.38, 176)
        let flash = CAGradientLayer()
        flash.type = .radial
        flash.frame = CGRect(
            x: center.x - flashSize,
            y: center.y - flashSize,
            width: flashSize * 2,
            height: flashSize * 2
        )
        flash.startPoint = CGPoint(x: 0.5, y: 0.5)
        flash.endPoint = CGPoint(x: 1, y: 1)
        flash.colors = [
            UIColor.white.withAlphaComponent(0.96).cgColor,
            UIColor(hex: 0xFFD46A).withAlphaComponent(0.66).cgColor,
            UIColor(hex: 0x75D7FF).withAlphaComponent(0.22).cgColor,
            UIColor.clear.cgColor
        ]
        flash.locations = [0, 0.16, 0.44, 1]
        flash.opacity = 0
        flash.zPosition = 18
        let flashScale = CAKeyframeAnimation(keyPath: "transform.scale")
        flashScale.values = [0.16, 1.28, 1.04, 0.90]
        flashScale.keyTimes = [0, 0.18, 0.58, 1]
        let flashFade = CAKeyframeAnimation(keyPath: "opacity")
        flashFade.values = [0, 0.92, 0.44, 0]
        flashFade.keyTimes = [0, 0.10, 0.44, 1]
        let flashGroup = CAAnimationGroup()
        flashGroup.animations = [flashScale, flashFade]
        flashGroup.beginTime = burstTime
        flashGroup.duration = 0.42
        flashGroup.fillMode = .both
        flashGroup.isRemovedOnCompletion = false
        flash.add(flashGroup, forKey: "confetti.flash")
        addLayer(flash)

        let ring = CAShapeLayer()
        ring.bounds = CGRect(x: 0, y: 0, width: 120, height: 120)
        ring.position = center
        ring.path = UIBezierPath(
            ovalIn: CGRect(x: 8, y: 8, width: 104, height: 104)
        ).cgPath
        ring.fillColor = UIColor.clear.cgColor
        ring.strokeColor = UIColor(hex: 0xFFF1BD).withAlphaComponent(0.72).cgColor
        ring.lineWidth = 2.4
        ring.opacity = 0
        ring.zPosition = 17
        let ringScale = CABasicAnimation(keyPath: "transform.scale")
        ringScale.fromValue = 0.18
        ringScale.toValue = 1.82
        ringScale.duration = 0.40
        ringScale.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ringScale.fillMode = .both
        ringScale.isRemovedOnCompletion = false
        ring.add(ringScale, forKey: "confetti.ring.scale")
        let ringFade = CAKeyframeAnimation(keyPath: "opacity")
        ringFade.values = [0, 0.82, 0.30, 0]
        ringFade.keyTimes = [0, 0.08, 0.42, 1]
        ringFade.duration = 0.42
        ringFade.fillMode = .both
        ringFade.isRemovedOnCompletion = false
        ring.add(ringFade, forKey: "confetti.ring.fade")
        addLayer(ring)

        let colors: [UIColor] = [
            UIColor(hex: 0xFFD84D),
            UIColor(hex: 0xFF668E),
            UIColor(hex: 0x58D4FF),
            UIColor(hex: 0x69E6A1),
            UIColor(hex: 0xB58AFF),
            UIColor(hex: 0xFFA24F),
            UIColor(hex: 0xFFFFFF),
            UIColor(hex: 0xFF8BC4)
        ]
        let paper = makeEmitter()
        paper.frame = bounds
        paper.renderMode = .unordered
        paper.emitterShape = .point
        paper.emitterMode = .outline
        paper.emitterPosition = center
        paper.emitterSize = CGSize(
            width: 10 * density,
            height: 10 * density
        )
        paper.preservesDepth = true
        paper.zPosition = 15
        var paperCells: [CAEmitterCell] = []
        for (colorIndex, color) in colors.enumerated() {
            let paperCell = particleCell(
                content: StickerParticleArt.confetti,
                color: color,
                birthRate: 52 * Float(density),
                lifetime: 1.52 + Float(colorIndex % 4) * 0.12,
                velocity: 470,
                velocityRange: 210,
                emissionLongitude: -.pi / 2,
                emissionRange: .pi * 1.22,
                scale: 0.54,
                scaleRange: 0.30,
                scaleSpeed: -0.17,
                alphaSpeed: -0.24,
                spin: 6.2 + CGFloat(colorIndex) * 0.38,
                spinRange: 10.5,
                yAcceleration: 472
            )
            paperCell.xAcceleration = colorIndex.isMultiple(of: 2)
                ? -18
                : 18
            paperCells.append(paperCell)

            let streamerCell = particleCell(
                content: colorIndex.isMultiple(of: 3)
                    ? StickerParticleArt.confettiDisc
                    : StickerParticleArt.confettiRibbon,
                color: color,
                birthRate: 28 * Float(density),
                lifetime: 1.78 + Float(colorIndex % 3) * 0.10,
                velocity: 570,
                velocityRange: 190,
                emissionLongitude: -.pi / 2,
                emissionRange: .pi * 1.06,
                scale: colorIndex.isMultiple(of: 3) ? 0.44 : 0.64,
                scaleRange: 0.28,
                scaleSpeed: -0.21,
                alphaSpeed: -0.21,
                spin: 4.2 + CGFloat(colorIndex) * 0.32,
                spinRange: 7.4,
                yAcceleration: 438
            )
            streamerCell.xAcceleration = colorIndex.isMultiple(of: 2)
                ? 16
                : -16
            paperCells.append(streamerCell)
        }
        paper.emitterCells = paperCells
        addLayer(paper)
        schedule(after: 0.20, token: token) {
            paper.birthRate = 0
        }

        let shimmer = makeEmitter()
        shimmer.frame = bounds
        shimmer.renderMode = .additive
        shimmer.emitterShape = .point
        shimmer.emitterMode = .outline
        shimmer.emitterPosition = center
        shimmer.emitterSize = CGSize(width: 8, height: 8)
        shimmer.zPosition = 16
        shimmer.emitterCells = [
            particleCell(
                content: StickerParticleArt.spark,
                color: UIColor(hex: 0xFFE39A),
                birthRate: 68 * Float(density),
                lifetime: 0.78,
                velocity: 530,
                velocityRange: 230,
                emissionLongitude: -.pi / 2,
                emissionRange: .pi * 1.46,
                scale: 0.26,
                scaleRange: 0.18,
                scaleSpeed: -0.44,
                alphaSpeed: -1.42,
                spin: 3.0,
                spinRange: 6.0,
                yAcceleration: 384
            ),
            particleCell(
                content: StickerParticleArt.glow,
                color: UIColor.white,
                birthRate: 48 * Float(density),
                lifetime: 0.62,
                velocity: 440,
                velocityRange: 210,
                emissionLongitude: -.pi / 2,
                emissionRange: .pi * 1.36,
                scale: 0.18,
                scaleRange: 0.14,
                scaleSpeed: -0.34,
                alphaSpeed: -1.66,
                spin: 0.8,
                spinRange: 2.2,
                yAcceleration: 316
            )
        ]
        addLayer(shimmer)
        schedule(after: 0.14, token: token) {
            shimmer.birthRate = 0
        }

        schedule(after: 0.045, token: token) { [weak self] in
            self?.launchConfettiJet(
                from: CGPoint(
                    x: center.x - 18 * density,
                    y: center.y + 8
                ),
                longitude: -2.16,
                colors: [colors[1], colors[2], colors[6]],
                density: density * 0.34,
                token: token
            )
            self?.launchConfettiJet(
                from: CGPoint(
                    x: center.x + 18 * density,
                    y: center.y + 8
                ),
                longitude: -0.98,
                colors: [colors[0], colors[4], colors[5]],
                density: density * 0.34,
                token: token
            )
        }
    }

    private func launchConfettiJet(
        from point: CGPoint,
        longitude: CGFloat,
        colors: [UIColor],
        density: CGFloat,
        token: UUID
    ) {
        let emitter = makeEmitter()
        emitter.frame = bounds
        emitter.renderMode = .unordered
        emitter.emitterShape = .point
        emitter.emitterMode = .outline
        emitter.emitterPosition = point
        emitter.emitterSize = CGSize(width: 5, height: 5)
        emitter.zPosition = 14
        emitter.emitterCells = colors.enumerated().flatMap {
            colorIndex, color -> [CAEmitterCell] in
            let paper = particleCell(
                content: StickerParticleArt.confetti,
                color: color,
                birthRate: 44 * Float(density),
                lifetime: 1.38,
                velocity: 620,
                velocityRange: 170,
                emissionLongitude: longitude,
                emissionRange: 0.52,
                scale: 0.50,
                scaleRange: 0.24,
                scaleSpeed: -0.18,
                alphaSpeed: -0.32,
                spin: 7.0,
                spinRange: 9.0,
                yAcceleration: 520
            )
            let ribbon = particleCell(
                content: StickerParticleArt.confettiRibbon,
                color: color,
                birthRate: 20 * Float(density),
                lifetime: 1.62,
                velocity: 700,
                velocityRange: 150,
                emissionLongitude: longitude,
                emissionRange: 0.38,
                scale: 0.58,
                scaleRange: 0.20,
                scaleSpeed: -0.22,
                alphaSpeed: -0.26,
                spin: 5.2,
                spinRange: 6.8,
                yAcceleration: 468
            )
            return [paper, ribbon]
        }
        addLayer(emitter)
        schedule(after: 0.12, token: token) {
            emitter.birthRate = 0
        }
    }

    private func playHearts(token: UUID) {
        addVeil(strength: 0.075, duration: 2.72)
        let stageScale = min(
            1.72,
            max(
                0.84,
                min(bounds.width, bounds.height) / 390
            )
        )
        let heartWidth = min(
            352,
            max(
                210,
                min(
                    bounds.width * 0.68,
                    bounds.height * 0.58
                )
            )
        )
        let heartSize = CGSize(
            width: heartWidth,
            height: heartWidth * 224 / 240
        )
        let center = CGPoint(
            x: bounds.midX,
            y: bounds.height * 0.50 - 4
        )

        let risingHearts = makeEmitter()
        risingHearts.renderMode = .additive
        risingHearts.emitterShape = .line
        risingHearts.emitterMode = .outline
        risingHearts.frame = bounds
        risingHearts.emitterPosition = CGPoint(
            x: center.x,
            y: center.y + heartSize.height * 0.10
        )
        risingHearts.emitterSize = CGSize(
            width: heartSize.width * 0.84,
            height: 1
        )
        risingHearts.beginTime = CACurrentMediaTime()
        risingHearts.birthRate = 1
        risingHearts.zPosition = 1

        let moteSpecs: [(
            color: UIColor,
            birthRate: Float,
            drift: CGFloat
        )] = [
            (UIColor(hex: 0xFF476A), 10, -15),
            (UIColor(hex: 0xFF7E98), 10, 12),
            (UIColor(hex: 0xF0184D), 8, -7),
            (UIColor(hex: 0xFFB3C2), 7, 17)
        ]
        risingHearts.emitterCells = moteSpecs.map { spec in
            let cell = particleCell(
                content: IMessageHeartArt.loveMoteImage,
                color: spec.color,
                birthRate: spec.birthRate,
                lifetime: 1.72,
                velocity: 225 * stageScale,
                velocityRange: 78 * stageScale,
                emissionLongitude: -.pi / 2,
                emissionRange: 0.47,
                scale: 0.40,
                scaleRange: 0.22,
                scaleSpeed: 0.04,
                alphaSpeed: -0.32,
                spin: 0,
                spinRange: 0.16,
                yAcceleration: -26
            )
            cell.xAcceleration = spec.drift
            cell.alphaRange = 0.32
            return cell
        }
        addLayer(risingHearts)
        schedule(after: 1.0, token: token) {
            risingHearts.birthRate = 0
        }

        let container = CALayer()
        container.bounds = CGRect(origin: .zero, size: heartSize)
        container.position = CGPoint(x: center.x, y: center.y + 42)
        container.opacity = 0
        container.masksToBounds = false
        container.zPosition = 3

        let halo = CAGradientLayer()
        halo.type = .radial
        halo.frame = container.bounds.insetBy(dx: -28, dy: -28)
        halo.startPoint = CGPoint(x: 0.5, y: 0.48)
        halo.endPoint = CGPoint(x: 1, y: 1)
        halo.colors = [
            UIColor(hex: 0xFF5576).withAlphaComponent(0.34).cgColor,
            UIColor(hex: 0xFFC2CF).withAlphaComponent(0.14).cgColor,
            UIColor.clear.cgColor
        ]
        halo.locations = [0, 0.44, 1]
        container.addSublayer(halo)

        let heartLayer = CALayer()
        heartLayer.frame = container.bounds
        heartLayer.contents = IMessageHeartArt.cgImage
        heartLayer.contentsGravity = .resizeAspect
        heartLayer.contentsScale = max(3, UIScreen.main.scale)
        heartLayer.minificationFilter = .trilinear
        heartLayer.magnificationFilter = .linear
        heartLayer.shadowColor = UIColor(hex: 0x8E0028).cgColor
        heartLayer.shadowOpacity = 0.34
        heartLayer.shadowRadius = 24
        heartLayer.shadowOffset = CGSize(width: 0, height: 15)
        container.addSublayer(heartLayer)
        addLayer(container)

        let heartbeat = CAKeyframeAnimation(keyPath: "transform.scale")
        heartbeat.values = [
            0.26,
            0.94,
            1.075,
            0.985,
            1.0,
            1.068,
            0.986,
            1.018,
            1.0,
            1.032,
            1.105
        ]
        heartbeat.keyTimes = [
            0,
            0.075,
            0.155,
            0.225,
            0.295,
            0.365,
            0.430,
            0.495,
            0.560,
            0.760,
            1
        ]
        heartbeat.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeInEaseOut)
        ]

        let lift = CAKeyframeAnimation(keyPath: "position.y")
        lift.values = [
            center.y + 42,
            center.y + 4,
            center.y - 6,
            center.y - 1,
            center.y - 2,
            center.y + 1,
            center.y - 3,
            center.y - 9,
            center.y - 24
        ]
        lift.keyTimes = [
            0,
            0.10,
            0.22,
            0.34,
            0.48,
            0.58,
            0.68,
            0.86,
            1
        ]
        lift.timingFunctions = [
            CAMediaTimingFunction(name: .easeOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeInEaseOut),
            CAMediaTimingFunction(name: .easeOut)
        ]

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 1, 1, 0.94, 0]
        fade.keyTimes = [0, 0.065, 0.73, 0.86, 0.94, 1]

        let group = CAAnimationGroup()
        group.animations = [heartbeat, lift, fade]
        group.duration = 2.46
        group.beginTime = CACurrentMediaTime() + 0.02
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        container.add(group, forKey: "love.heart.beat")

        schedule(after: 0.16, token: token) {
            self.playHaptic(.medium)
        }
        schedule(after: 0.59, token: token) {
            self.playHaptic(.soft)
        }
    }

    private func playPetals(token: UUID) {
        addVeil(strength: 0.04, duration: 1.8)
        let colors: [UIColor] = [
            UIColor(hex: 0xFF5F86),
            UIColor(hex: 0xFF9CB8),
            UIColor(hex: 0xFFC5D7),
            UIColor(hex: 0xF04670),
            UIColor(hex: 0xFFD7DF)
        ]
        let emitter = makeEmitter()
        emitter.renderMode = .unordered
        emitter.emitterPosition = CGPoint(x: bounds.midX, y: -18)
        emitter.emitterSize = CGSize(width: max(1, bounds.width * 0.94), height: 1)
        emitter.emitterCells = colors.map { color in
            particleCell(
                content: StickerParticleArt.petal,
                color: color,
                birthRate: 7,
                lifetime: 2.2,
                velocity: 145,
                velocityRange: 55,
                emissionLongitude: .pi / 2,
                emissionRange: 0.52,
                scale: 0.48,
                scaleRange: 0.25,
                scaleSpeed: -0.025,
                alphaSpeed: -0.24,
                spin: 2.1,
                spinRange: 3.2,
                yAcceleration: 78
            )
        }
        addEmitter(
            emitter,
            x: 0.5,
            y: -0.02,
            width: 0.94,
            height: 0
        )
        schedule(after: 1.15, token: token) {
            emitter.birthRate = 0
        }
        playHaptic(.soft)
    }

    private func playBalloons(token: UUID) {
        let totalDuration = StickerFullscreenEffect.balloons.duration
        addVeil(strength: 0.035, duration: totalDuration)
        let images = StickerBalloonArt.images
        let widths: [CGFloat] = [60, 78, 68, 88, 56, 74, 82, 64]
        let sway: [CGFloat] = [22, 30, 26, 34, 20, 28, 32, 24]
        let slots: [CGFloat] = [
            0.10, 0.27, 0.43, 0.59, 0.75, 0.90,
            0.18, 0.35, 0.51, 0.67, 0.83, 0.05,
            0.22, 0.38, 0.55, 0.71, 0.87, 0.14,
            0.46, 0.79, 0.31, 0.63
        ]
        let flightEnd = totalDuration - 0.18

        for index in 0..<slots.count {
            let width = widths[index % widths.count]
            let height = width * 184 / 112
            let image = images[index % images.count]
            let layer = CALayer()
            layer.contents = image
            layer.contentsGravity = .resizeAspect
            layer.contentsScale = UIScreen.main.scale
            layer.minificationFilter = .trilinear
            layer.magnificationFilter = .linear
            layer.zPosition = CGFloat(width)
            layer.anchorPoint = CGPoint(x: 0.5, y: 0.38)
            layer.bounds = CGRect(
                x: 0,
                y: 0,
                width: width,
                height: height
            )

            let x = min(
                max(bounds.width * slots[index], width / 2 + 8),
                bounds.width - width / 2 - 8
            )
            let startY = bounds.height + height * 0.62 + 18
                + CGFloat(index % 4) * 12
            let endY = -height * 0.62 - 24 - CGFloat(index % 3) * 8
            let middleY = bounds.height * (
                0.35 + CGFloat(index % 5) * 0.055
            )
            layer.position = CGPoint(x: x, y: startY)
            layer.opacity = 0

            let delay = Double(index) * 0.046
                + Double(index % 3) * 0.025
            let duration = max(2.45, flightEnd - delay)
            let motion = sway[index % sway.count]

            let rise = CAKeyframeAnimation(keyPath: "position.y")
            rise.values = [
                startY,
                startY - height * 0.20,
                middleY,
                endY
            ]
            rise.keyTimes = [0, 0.10, 0.66, 1]
            rise.timingFunctions = [
                CAMediaTimingFunction(name: .easeOut),
                CAMediaTimingFunction(name: .easeInEaseOut),
                CAMediaTimingFunction(name: .easeIn)
            ]

            let drift = CAKeyframeAnimation(
                keyPath: "transform.translation.x"
            )
            drift.values = [
                0,
                -motion * 0.34,
                motion,
                -motion * 0.72,
                motion * 0.38,
                0
            ]
            drift.keyTimes = [0, 0.17, 0.38, 0.60, 0.82, 1]
            drift.calculationMode = .linear

            let tilt = CAKeyframeAnimation(
                keyPath: "transform.rotation.z"
            )
            tilt.values = [
                -0.052,
                0.044,
                -0.036,
                0.030,
                -0.022,
                0.020
            ]
            tilt.keyTimes = [0, 0.18, 0.40, 0.61, 0.81, 1]
            tilt.calculationMode = .linear
            tilt.timingFunctions = [
                CAMediaTimingFunction(name: .easeInEaseOut),
                CAMediaTimingFunction(name: .easeInEaseOut),
                CAMediaTimingFunction(name: .easeInEaseOut),
                CAMediaTimingFunction(name: .easeInEaseOut),
                CAMediaTimingFunction(name: .easeInEaseOut)
            ]

            let scale = CAKeyframeAnimation(
                keyPath: "transform.scale"
            )
            scale.values = [
                0.80,
                1.02,
                1.045,
                1.02
            ]
            scale.keyTimes = [0, 0.14, 0.62, 1]
            scale.timingFunctions = [
                CAMediaTimingFunction(name: .easeOut),
                CAMediaTimingFunction(name: .easeInEaseOut),
                CAMediaTimingFunction(name: .easeInEaseOut)
            ]

            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 1, 0.94, 0]
            fade.keyTimes = [0, 0.11, 0.76, 0.92, 1]

            let group = CAAnimationGroup()
            group.animations = [
                rise,
                drift,
                tilt,
                scale,
                fade
            ]
            group.beginTime = CACurrentMediaTime() + delay
            group.duration = duration
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            layer.add(group, forKey: "balloon.flight.\(index)")
            addLayer(layer)
        }

        schedule(after: 0.18, token: token) {
            self.playHaptic(.selection)
        }
        playHaptic(.soft)
    }

    private func playStars(token: UUID) {
        addVeil(strength: 0.10, duration: 1.55)
        let flash = CAGradientLayer()
        flash.type = .radial
        flash.frame = bounds
        flash.startPoint = CGPoint(x: 0.5, y: 0.5)
        flash.endPoint = CGPoint(x: 1.0, y: 1.0)
        flash.colors = [
            UIColor.white.cgColor,
            UIColor(hex: 0xFFE88A).cgColor,
            UIColor(hex: 0x74D9FF).cgColor,
            UIColor.clear.cgColor
        ]
        flash.locations = [0, 0.12, 0.44, 1]
        flash.opacity = 0
        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 0.12
        scale.toValue = 1.75
        scale.duration = 0.72
        scale.timingFunction = CAMediaTimingFunction(name: .easeOut)
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.94, 0.48, 0]
        fade.keyTimes = [0, 0.09, 0.38, 1]
        fade.duration = 0.74
        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = 0.74
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        flash.add(group, forKey: "stars.flash")
        addLayer(flash)

        let colors: [UIColor] = [
            UIColor(hex: 0xFFD84D),
            UIColor(hex: 0xFFF4B8),
            UIColor(hex: 0x6EE7FF),
            UIColor(hex: 0xFF8FC7),
            UIColor(hex: 0xBFA0FF)
        ]
        let emitter = makeEmitter()
        emitter.renderMode = .additive
        emitter.emitterShape = .point
        emitter.emitterMode = .outline
        emitter.emitterPosition = CGPoint(x: bounds.midX, y: bounds.midY)
        emitter.emitterSize = CGSize(width: 8, height: 8)
        emitter.emitterCells = colors.map { color in
            particleCell(
                content: StickerParticleArt.star,
                color: color,
                birthRate: 90,
                lifetime: 0.96,
                velocity: 225,
                velocityRange: 150,
                emissionLongitude: 0,
                emissionRange: .pi * 2,
                scale: 0.36,
                scaleRange: 0.20,
                scaleSpeed: -0.16,
                alphaSpeed: -1.14,
                spin: 2.4,
                spinRange: 4.2,
                yAcceleration: 70
            )
        }
        addEmitter(
            emitter,
            x: 0.5,
            y: 0.5,
            width: 0,
            height: 0
        )
        schedule(after: 0.16, token: token) {
            emitter.birthRate = 0
        }
        playHaptic(.light)
        schedule(after: 0.08, token: token) {
            self.playHaptic(.soft)
        }
    }

    private func playGift(token: UUID) {
        addVeil(strength: 0.12, duration: 1.85)
        let center = CGPoint(x: bounds.midX, y: bounds.midY - 18)
        let gift = makeGiftBoxLayer()
        gift.position = CGPoint(x: center.x, y: -92)
        gift.opacity = 0
        addLayer(gift)

        let rise = CAKeyframeAnimation(keyPath: "position.y")
        rise.values = [-92, center.y + 16, center.y - 7, center.y]
        rise.keyTimes = [0, 0.56, 0.80, 1]
        rise.duration = 0.70
        rise.timingFunction = CAMediaTimingFunction(name: .easeOut)
        rise.fillMode = .both
        rise.isRemovedOnCompletion = false
        gift.add(rise, forKey: "gift.rise")

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.72, 1.12, 0.95, 1.02, 1.0]
        scale.keyTimes = [0, 0.48, 0.68, 0.86, 1]
        scale.duration = 0.78
        scale.fillMode = .both
        scale.isRemovedOnCompletion = false
        gift.add(scale, forKey: "gift.scale")

        let tilt = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        tilt.values = [-0.10, 0.05, -0.025, 0]
        tilt.keyTimes = [0, 0.45, 0.75, 1]
        tilt.duration = 0.78
        tilt.fillMode = .both
        tilt.isRemovedOnCompletion = false
        gift.add(tilt, forKey: "gift.tilt")

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 1, 0]
        fade.keyTimes = [0, 0.12, 0.82, 1]
        fade.duration = 1.28
        fade.fillMode = .both
        fade.isRemovedOnCompletion = false
        gift.add(fade, forKey: "gift.fade")

        schedule(after: 0.64, token: token) { [weak self] in
            guard let self else { return }
            let emitter = self.makeEmitter()
            emitter.renderMode = .additive
            emitter.emitterShape = .point
            emitter.emitterMode = .outline
            let gold = self.particleCell(
                content: StickerParticleArt.star,
                color: UIColor(hex: 0xFFD84D),
                birthRate: 170,
                lifetime: 0.90,
                velocity: 225,
                velocityRange: 150,
                emissionLongitude: 0,
                emissionRange: .pi * 2,
                scale: 0.30,
                scaleRange: 0.18,
                scaleSpeed: -0.16,
                alphaSpeed: -1.1,
                spin: 2.5,
                spinRange: 4,
                yAcceleration: 120
            )
            let spark = self.particleCell(
                content: StickerParticleArt.spark,
                color: UIColor(hex: 0xFFF1B0),
                birthRate: 210,
                lifetime: 0.78,
                velocity: 190,
                velocityRange: 130,
                emissionLongitude: 0,
                emissionRange: .pi * 2,
                scale: 0.34,
                scaleRange: 0.20,
                scaleSpeed: -0.24,
                alphaSpeed: -1.25,
                spin: 2,
                spinRange: 4,
                yAcceleration: 100
            )
            let confetti = [
                UIColor(hex: 0xFF5F86),
                UIColor(hex: 0x5AC8FA),
                UIColor(hex: 0x63E6A8)
            ].map { color in
                self.particleCell(
                    content: StickerParticleArt.confetti,
                    color: color,
                    birthRate: 48,
                    lifetime: 1.35,
                    velocity: 195,
                    velocityRange: 115,
                    emissionLongitude: 0,
                    emissionRange: .pi * 2,
                    scale: 0.24,
                    scaleRange: 0.13,
                    scaleSpeed: -0.02,
                    alphaSpeed: -0.42,
                    spin: 4.2,
                    spinRange: 4.5,
                    yAcceleration: 260
                )
            }
            emitter.emitterCells = [gold, spark] + confetti
            self.addEmitter(
                emitter,
                x: 0.5,
                y: center.y / max(1, self.bounds.height),
                width: 0,
                height: 0
            )
            self.schedule(after: 0.17, token: token) {
                emitter.birthRate = 0
            }
            self.playHaptic(.success)
        }
        playHaptic(.light)
    }

    private func makeGiftBoxLayer() -> CALayer {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }

        let root = CALayer()
        root.bounds = CGRect(x: 0, y: 0, width: 124, height: 124)
        root.shadowColor = UIColor.black.cgColor
        root.shadowOpacity = 0.22
        root.shadowRadius = 16
        root.shadowOffset = CGSize(width: 0, height: 9)
        root.shadowPath = UIBezierPath(
            roundedRect: CGRect(x: 15, y: 32, width: 94, height: 80),
            cornerRadius: 18
        ).cgPath

        let body = CAGradientLayer()
        body.frame = CGRect(x: 22, y: 54, width: 80, height: 58)
        body.cornerRadius = 15
        body.cornerCurve = .continuous
        body.colors = [
            UIColor(hex: 0xFF5577).cgColor,
            UIColor(hex: 0xE51F4B).cgColor,
            UIColor(hex: 0xB91038).cgColor
        ]
        body.locations = [0, 0.58, 1]
        body.startPoint = CGPoint(x: 0.2, y: 0)
        body.endPoint = CGPoint(x: 0.8, y: 1)

        let lid = CAGradientLayer()
        lid.frame = CGRect(x: 14, y: 42, width: 96, height: 25)
        lid.cornerRadius = 10
        lid.cornerCurve = .continuous
        lid.colors = [
            UIColor(hex: 0xFF7A92).cgColor,
            UIColor(hex: 0xF42C55).cgColor
        ]
        lid.startPoint = CGPoint(x: 0.5, y: 0)
        lid.endPoint = CGPoint(x: 0.5, y: 1)

        let verticalRibbon = CALayer()
        verticalRibbon.frame = CGRect(x: 56, y: 42, width: 12, height: 70)
        verticalRibbon.backgroundColor = UIColor(hex: 0xFFD966).cgColor

        let horizontalRibbon = CALayer()
        horizontalRibbon.frame = CGRect(x: 14, y: 51, width: 96, height: 8)
        horizontalRibbon.backgroundColor = UIColor(hex: 0xFFD966).cgColor

        let leftBow = CAShapeLayer()
        leftBow.frame = CGRect(x: 34, y: 24, width: 28, height: 18)
        leftBow.path = UIBezierPath(
            ovalIn: CGRect(x: 2, y: 2, width: 24, height: 14)
        ).cgPath
        leftBow.fillColor = UIColor.clear.cgColor
        leftBow.strokeColor = UIColor(hex: 0xFFD966).cgColor
        leftBow.lineWidth = 6
        leftBow.lineCap = .round
        leftBow.transform = CATransform3DMakeRotation(-0.34, 0, 0, 1)

        let rightBow = CAShapeLayer()
        rightBow.frame = CGRect(x: 62, y: 24, width: 28, height: 18)
        rightBow.path = UIBezierPath(
            ovalIn: CGRect(x: 2, y: 2, width: 24, height: 14)
        ).cgPath
        rightBow.fillColor = UIColor.clear.cgColor
        rightBow.strokeColor = UIColor(hex: 0xFFD966).cgColor
        rightBow.lineWidth = 6
        rightBow.lineCap = .round
        rightBow.transform = CATransform3DMakeRotation(0.34, 0, 0, 1)

        let knot = CALayer()
        knot.frame = CGRect(x: 55, y: 25, width: 14, height: 14)
        knot.cornerRadius = 7
        knot.backgroundColor = UIColor(hex: 0xFFE58F).cgColor

        root.addSublayer(body)
        root.addSublayer(lid)
        root.addSublayer(verticalRibbon)
        root.addSublayer(horizontalRibbon)
        root.addSublayer(leftBow)
        root.addSublayer(rightBow)
        root.addSublayer(knot)
        return root
    }

    private func playBubbles(token: UUID) {
        addVeil(strength: 0.03, duration: 1.85)
        let colors: [UIColor] = [
            UIColor(hex: 0xD9F7FF),
            UIColor(hex: 0x78DBFF),
            UIColor(hex: 0x7DFFD0),
            UIColor(hex: 0x9EAEFF)
        ]
        let emitter = makeEmitter()
        emitter.renderMode = .additive
        emitter.emitterPosition = CGPoint(x: bounds.midX, y: bounds.height + 20)
        emitter.emitterSize = CGSize(width: max(1, bounds.width * 0.80), height: 1)
        emitter.emitterCells = colors.map { color in
            particleCell(
                content: StickerParticleArt.bubble,
                color: color,
                birthRate: 6,
                lifetime: 2.3,
                velocity: 115,
                velocityRange: 45,
                emissionLongitude: -.pi / 2,
                emissionRange: 0.52,
                scale: 0.52,
                scaleRange: 0.28,
                scaleSpeed: 0.03,
                alphaSpeed: -0.24,
                spin: 0.35,
                spinRange: 0.65,
                yAcceleration: -16
            )
        }
        addEmitter(
            emitter,
            x: 0.5,
            y: 1.04,
            width: 0.80,
            height: 0
        )
        schedule(after: 1.15, token: token) {
            emitter.birthRate = 0
        }
        playHaptic(.selection)
    }

    private func playRainbow(token: UUID) {
        addVeil(strength: 0.06, duration: 1.75)
        let radius = min(bounds.width * 0.42, bounds.height * 0.34)
        let center = CGPoint(
            x: bounds.midX,
            y: bounds.height * 0.78
        )
        let colors: [UIColor] = [
            UIColor(hex: 0xFF5B6E),
            UIColor(hex: 0xFF9F45),
            UIColor(hex: 0xFFE45C),
            UIColor(hex: 0x6DE58F),
            UIColor(hex: 0x4BD9F5),
            UIColor(hex: 0x5C8DFF),
            UIColor(hex: 0xB07AFF)
        ]
        let rainbow = CALayer()
        rainbow.frame = bounds
        rainbow.opacity = 0
        for (index, color) in colors.enumerated() {
            let arc = CAShapeLayer()
            arc.frame = bounds
            arc.path = UIBezierPath(
                arcCenter: center,
                radius: radius + CGFloat(colors.count - 1 - index) * 11,
                startAngle: .pi,
                endAngle: .pi * 2,
                clockwise: true
            ).cgPath
            arc.fillColor = UIColor.clear.cgColor
            arc.strokeColor = color.cgColor
            arc.lineWidth = 11
            arc.lineCap = .round
            arc.opacity = 0.88
            rainbow.addSublayer(arc)
        }
        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.78, 1.035, 1.0]
        scale.keyTimes = [0, 0.46, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 0.96, 0]
        fade.keyTimes = [0, 0.12, 0.72, 1]
        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = 1.72
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        rainbow.add(group, forKey: "rainbow.reveal")
        addLayer(rainbow)

        let sparkColors: [UIColor] = [
            UIColor(hex: 0xFFE88A),
            UIColor(hex: 0x7CE8FF),
            UIColor(hex: 0xFFB3D9)
        ]
        let emitter = makeEmitter()
        emitter.renderMode = .additive
        emitter.emitterPosition = CGPoint(
            x: bounds.midX,
            y: bounds.height * 0.24
        )
        emitter.emitterSize = CGSize(
            width: max(1, bounds.width * 0.84),
            height: 1
        )
        emitter.emitterCells = sparkColors.map { color in
            particleCell(
                content: StickerParticleArt.star,
                color: color,
                birthRate: 18,
                lifetime: 1.35,
                velocity: 62,
                velocityRange: 44,
                emissionLongitude: .pi / 2,
                emissionRange: 0.85,
                scale: 0.20,
                scaleRange: 0.14,
                scaleSpeed: -0.04,
                alphaSpeed: -0.68,
                spin: 1.6,
                spinRange: 3,
                yAcceleration: 18
            )
        }
        addEmitter(
            emitter,
            x: 0.5,
            y: 0.24,
            width: 0.84,
            height: 0
        )
        schedule(after: 0.72, token: token) {
            emitter.birthRate = 0
        }
        playHaptic(.soft)
    }

    private func playSnow(token: UUID) {
        addVeil(strength: 0.05, duration: 2.05)
        let colors: [UIColor] = [
            UIColor.white,
            UIColor(hex: 0xCFF7FF),
            UIColor(hex: 0x9FDFFF),
            UIColor(hex: 0xBFCBFF)
        ]
        let emitter = makeEmitter()
        emitter.renderMode = .unordered
        emitter.emitterPosition = CGPoint(x: bounds.midX, y: -18)
        emitter.emitterSize = CGSize(width: max(1, bounds.width * 0.96), height: 1)
        emitter.emitterCells = colors.map { color in
            particleCell(
                content: StickerParticleArt.snowflake,
                color: color,
                birthRate: 5,
                lifetime: 2.5,
                velocity: 82,
                velocityRange: 36,
                emissionLongitude: .pi / 2,
                emissionRange: 0.42,
                scale: 0.46,
                scaleRange: 0.25,
                scaleSpeed: -0.015,
                alphaSpeed: -0.17,
                spin: 0.72,
                spinRange: 1.45,
                yAcceleration: 32
            )
        }
        addEmitter(
            emitter,
            x: 0.5,
            y: -0.03,
            width: 0.96,
            height: 0
        )
        schedule(after: 1.75, token: token) {
            emitter.birthRate = 0
        }
        playHaptic(.soft)
    }

    private func playMusic(token: UUID) {
        addVeil(strength: 0.07, duration: 1.9)
        let colors: [UIColor] = [
            UIColor(hex: 0x71F2FF),
            UIColor(hex: 0xFF7BC8),
            UIColor(hex: 0xC59BFF),
            UIColor(hex: 0xFFD66B),
            UIColor.white
        ]
        let emitter = makeEmitter()
        emitter.renderMode = .additive
        emitter.emitterPosition = CGPoint(x: bounds.midX, y: bounds.height + 20)
        emitter.emitterSize = CGSize(width: max(1, bounds.width * 0.86), height: 1)
        emitter.emitterCells = colors.map { color in
            particleCell(
                content: StickerParticleArt.musicNote,
                color: color,
                birthRate: 5,
                lifetime: 2.25,
                velocity: 145,
                velocityRange: 52,
                emissionLongitude: -.pi / 2,
                emissionRange: 0.54,
                scale: 0.48,
                scaleRange: 0.22,
                scaleSpeed: -0.035,
                alphaSpeed: -0.24,
                spin: 0.24,
                spinRange: 0.78,
                yAcceleration: -24
            )
        }
        addEmitter(
            emitter,
            x: 0.5,
            y: 1.04,
            width: 0.86,
            height: 0
        )
        schedule(after: 1.35, token: token) {
            emitter.birthRate = 0
        }
        playHaptic(.selection)
        schedule(after: 0.24, token: token) {
            self.playHaptic(.soft)
        }
    }

    /// Full-screen organic fire wall. Each tongue is a vertical heat gradient
    /// masked by a morphing Bezier silhouette, so there are no square particle
    /// sprites and the flames visibly curl, stretch and swallow one another.
    private func addFlameTongueWall(token: UUID) {
        let specs: [(
            x: CGFloat,
            width: CGFloat,
            height: CGFloat,
            sway: CGFloat,
            delay: TimeInterval
        )] = [
            (0.03, 0.28, 0.61, 0.18, 0.00),
            (0.14, 0.32, 0.78, -0.16, 0.08),
            (0.28, 0.30, 0.92, 0.12, 0.03),
            (0.42, 0.34, 0.84, -0.10, 0.12),
            (0.57, 0.32, 0.96, 0.15, 0.05),
            (0.71, 0.31, 0.86, -0.14, 0.10),
            (0.85, 0.30, 0.78, 0.17, 0.01),
            (0.98, 0.28, 0.62, -0.18, 0.07)
        ]
        for (index, spec) in specs.enumerated() {
            let width = max(118, bounds.width * spec.width)
            let height = max(220, bounds.height * spec.height)
            let root = CAGradientLayer()
            root.frame = CGRect(
                x: bounds.width * spec.x - width / 2,
                y: bounds.height - height,
                width: width,
                height: height + 20
            )
            root.startPoint = CGPoint(x: 0.5, y: 1)
            root.endPoint = CGPoint(x: 0.5, y: 0)
            root.colors = [
                UIColor(hex: 0xFFF9DC).withAlphaComponent(0.96).cgColor,
                UIColor(hex: 0xFFD35F).withAlphaComponent(0.98).cgColor,
                UIColor(hex: 0xFF8A24).withAlphaComponent(0.94).cgColor,
                UIColor(hex: 0xFF3B18).withAlphaComponent(0.72).cgColor,
                UIColor(hex: 0x9E0F12).withAlphaComponent(0.30).cgColor,
                UIColor.clear.cgColor
            ]
            root.locations = [0, 0.18, 0.40, 0.62, 0.82, 1]
            root.opacity = 0
            root.shadowColor = UIColor(hex: 0xFF6A1F).cgColor
            root.shadowOpacity = 0.26
            root.shadowRadius = 18
            root.shadowOffset = .zero

            let mask = CAShapeLayer()
            mask.frame = root.bounds
            mask.fillColor = UIColor.white.cgColor
            let phase = CGFloat((index % 4)) * 0.11
            let paths = (0..<5).map { step -> CGPath in
                let wave = sin(
                    CGFloat(step) * .pi * 0.58 + phase
                ) * spec.sway
                let stretch = 0.80
                    + sin(
                        CGFloat(step) * .pi * 0.42
                            + phase * 0.7
                    ) * 0.13
                return flameTonguePath(
                    in: mask.bounds,
                    sway: wave,
                    stretch: stretch
                )
            }
            mask.path = paths[0]
            root.mask = mask
            addLayer(root)

            let morph = CAKeyframeAnimation(keyPath: "path")
            morph.values = paths
            morph.keyTimes = [0, 0.23, 0.48, 0.74, 1]
            morph.duration = 0.86 + Double(index % 3) * 0.08
            morph.repeatCount = Float(
                3.38 / max(0.1, morph.duration)
            )
            morph.timingFunctions = [
                CAMediaTimingFunction(name: .easeInEaseOut),
                CAMediaTimingFunction(name: .easeInEaseOut),
                CAMediaTimingFunction(name: .easeInEaseOut),
                CAMediaTimingFunction(name: .easeInEaseOut)
            ]
            mask.add(morph, forKey: "fire.tongue.morph.\(index)")

            let base = root.position
            let drift = CAKeyframeAnimation(keyPath: "position")
            drift.values = [
                NSValue(
                    cgPoint: CGPoint(
                        x: base.x - spec.sway * width * 0.18,
                        y: base.y + 18
                    )
                ),
                NSValue(
                    cgPoint: CGPoint(
                        x: base.x + spec.sway * width * 0.20,
                        y: base.y - 10
                    )
                ),
                NSValue(
                    cgPoint: CGPoint(
                        x: base.x - spec.sway * width * 0.10,
                        y: base.y - 18
                    )
                )
            ]
            drift.keyTimes = [0, 0.48, 1]
            drift.duration = 2.42 + Double(index % 2) * 0.28
            drift.repeatCount = Float(
                3.42 / max(0.1, drift.duration)
            )
            root.add(drift, forKey: "fire.tongue.drift.\(index)")

            let breathe = CAKeyframeAnimation(keyPath: "transform.scale.x")
            breathe.values = [0.84, 1.08, 0.94, 1.13, 0.90]
            breathe.keyTimes = [0, 0.22, 0.49, 0.76, 1]
            breathe.duration = 0.94 + Double(index % 2) * 0.16
            breathe.repeatCount = Float(
                3.40 / max(0.1, breathe.duration)
            )
            root.add(breathe, forKey: "fire.tongue.breath.\(index)")

            let appear = CAKeyframeAnimation(keyPath: "opacity")
            appear.beginTime = CACurrentMediaTime() + spec.delay
            appear.values = [0, 0.92, 0.86, 0.72, 0]
            appear.keyTimes = [0, 0.09, 0.36, 0.74, 1]
            appear.duration = 3.28
            appear.fillMode = .both
            appear.isRemovedOnCompletion = false
            root.add(appear, forKey: "fire.tongue.opacity.\(index)")
        }
    }

    private func flameTonguePath(
        in rect: CGRect,
        sway: CGFloat,
        stretch: CGFloat
    ) -> CGPath {
        let width = max(1, rect.width)
        let height = max(1, rect.height)
        let center = rect.midX
        let base = rect.maxY + 5
        let tip = rect.minY + height * max(0.02, 1 - stretch)
        let middle = (base + tip) / 2
        let side = width * 0.43
        let bend = sway * width
        let path = UIBezierPath()
        path.move(
            to: CGPoint(x: center - side, y: base)
        )
        path.addCurve(
            to: CGPoint(x: center + bend, y: tip),
            controlPoint1: CGPoint(
                x: center - side * 1.18 + bend * 0.22,
                y: middle + height * 0.24
            ),
            controlPoint2: CGPoint(
                x: center + bend * 0.72 + side * 0.18,
                y: middle - height * 0.18
            )
        )
        path.addCurve(
            to: CGPoint(x: center + side, y: base),
            controlPoint1: CGPoint(
                x: center + bend * 0.66 - side * 0.20,
                y: middle - height * 0.04
            ),
            controlPoint2: CGPoint(
                x: center + side * 1.14 + bend * 0.18,
                y: middle + height * 0.26
            )
        )
        path.addQuadCurve(
            to: CGPoint(x: center - side, y: base),
            controlPoint: CGPoint(
                x: center,
                y: base + height * 0.04
            )
        )
        path.close()
        return path.cgPath
    }

    private func playFire(token: UUID) {
        addVeil(strength: 0.20, duration: 3.44)
        onAtmosphere?(FireworkAtmospherePulse(
            color: UIColor(hex: 0xFF8A24),
            accent: UIColor(hex: 0xFF3218),
            origin: CGPoint(x: 0.50, y: 0.90),
            intensity: 0.86,
            depth: 1,
            phase: .burst
        ))
        schedule(after: 1.18, token: token) { [weak self] in
            guard let self else { return }
            self.onAtmosphere?(FireworkAtmospherePulse(
                color: UIColor(hex: 0xFFC24A),
                accent: UIColor(hex: 0xFF3518),
                origin: CGPoint(x: 0.34, y: 0.84),
                intensity: 0.72,
                depth: 1,
                phase: .burst
            ))
        }
        schedule(after: 2.28, token: token) { [weak self] in
            guard let self else { return }
            self.onAtmosphere?(FireworkAtmospherePulse(
                color: UIColor(hex: 0xFF6E20),
                accent: UIColor(hex: 0xD91F1F),
                origin: CGPoint(x: 0.68, y: 0.88),
                intensity: 0.62,
                depth: 1,
                phase: .burst
            ))
        }
        let heat = CAGradientLayer()
        heat.frame = bounds
        heat.startPoint = CGPoint(x: 0.5, y: 1.08)
        heat.endPoint = CGPoint(x: 0.5, y: -0.08)
        heat.colors = [
            UIColor(hex: 0xFF7A28).withAlphaComponent(0.36).cgColor,
            UIColor(hex: 0xFF3B24).withAlphaComponent(0.25).cgColor,
            UIColor(hex: 0xB71217).withAlphaComponent(0.12).cgColor
        ]
        heat.locations = [0, 0.54, 1]
        heat.opacity = 0
        let heatLocations = CAKeyframeAnimation(keyPath: "locations")
        heatLocations.values = [
            [NSNumber(value: 0.12), NSNumber(value: 0.50), NSNumber(value: 1.0)],
            [NSNumber(value: 0.22), NSNumber(value: 0.62), NSNumber(value: 1.0)],
            [NSNumber(value: 0.08), NSNumber(value: 0.44), NSNumber(value: 1.0)],
            [NSNumber(value: 0.18), NSNumber(value: 0.58), NSNumber(value: 1.0)],
            [NSNumber(value: 0.12), NSNumber(value: 0.50), NSNumber(value: 1.0)]
        ]
        heatLocations.keyTimes = [0, 0.18, 0.42, 0.68, 1]
        heatLocations.duration = 3.42
        heatLocations.fillMode = .both
        heatLocations.isRemovedOnCompletion = false
        heat.add(heatLocations, forKey: "fire.heat.locations")
        let heatFade = CAKeyframeAnimation(keyPath: "opacity")
        heatFade.values = [0, 0.96, 0.90, 0.68, 0]
        heatFade.keyTimes = [0, 0.08, 0.34, 0.76, 1]
        heatFade.duration = 3.44
        heatFade.fillMode = .both
        heatFade.isRemovedOnCompletion = false
        heat.add(heatFade, forKey: "fire.heat")
        addLayer(heat)
        addFlameTongueWall(token: token)

        let glow = CAGradientLayer()
        glow.type = .radial
        glow.frame = bounds
        glow.startPoint = CGPoint(x: 0.5, y: 0.72)
        glow.endPoint = CGPoint(x: 1.0, y: 0.72)
        glow.colors = [
            UIColor(hex: 0xFFD05A).withAlphaComponent(0.66).cgColor,
            UIColor(hex: 0xFF6329).withAlphaComponent(0.36).cgColor,
            UIColor(hex: 0xD91F1F).withAlphaComponent(0.16).cgColor,
            UIColor.clear.cgColor
        ]
        glow.locations = [0, 0.38, 0.72, 1]
        glow.opacity = 0
        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 0.60
        scale.toValue = 1.34
        scale.duration = 3.36
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.94, 0.88, 0.60, 0]
        fade.keyTimes = [0, 0.08, 0.30, 0.74, 1]
        fade.duration = 3.36
        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = 3.36
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        glow.add(group, forKey: "fire.glow")
        addLayer(glow)

        let emitter = CAEmitterLayer()
        emitter.frame = bounds
        emitter.renderMode = .additive
        emitter.emitterShape = .line
        emitter.emitterMode = .outline
        emitter.emitterPosition = CGPoint(x: bounds.midX, y: bounds.height + 20)
        emitter.emitterSize = CGSize(width: max(1, bounds.width * 1.04), height: 1)
        emitter.birthRate = 1
        let orangeFlame = particleCell(
            content: StickerParticleArt.glow,
            color: UIColor(hex: 0xFF6A1A),
            birthRate: 28,
            lifetime: 1.58,
            velocity: 242,
            velocityRange: 102,
            emissionLongitude: -.pi / 2,
            emissionRange: 0.66,
            scale: 1.48,
            scaleRange: 0.56,
            scaleSpeed: -0.36,
            alphaSpeed: -0.74,
            spin: 0.45,
            spinRange: 1.4,
            yAcceleration: -46
        )
        let goldFlame = particleCell(
            content: StickerParticleArt.glow,
            color: UIColor(hex: 0xFFD36A),
            birthRate: 20,
            lifetime: 1.28,
            velocity: 188,
            velocityRange: 84,
            emissionLongitude: -.pi / 2,
            emissionRange: 0.60,
            scale: 1.04,
            scaleRange: 0.42,
            scaleSpeed: -0.28,
            alphaSpeed: -0.86,
            spin: -0.35,
            spinRange: 1.1,
            yAcceleration: -38
        )
        let orangeGlow = particleCell(
            content: StickerParticleArt.glow,
            color: UIColor(hex: 0xFF7A28),
            birthRate: 25,
            lifetime: 1.78,
            velocity: 166,
            velocityRange: 82,
            emissionLongitude: -.pi / 2,
            emissionRange: 0.68,
            scale: 1.42,
            scaleRange: 0.50,
            scaleSpeed: -0.26,
            alphaSpeed: -0.66,
            spin: 0.8,
            spinRange: 1.8,
            yAcceleration: -52
        )
        let redGlow = particleCell(
            content: StickerParticleArt.glow,
            color: UIColor(hex: 0xFF3D35),
            birthRate: 20,
            lifetime: 1.58,
            velocity: 146,
            velocityRange: 68,
            emissionLongitude: -.pi / 2,
            emissionRange: 0.72,
            scale: 1.18,
            scaleRange: 0.44,
            scaleSpeed: -0.28,
            alphaSpeed: -0.72,
            spin: 1,
            spinRange: 2,
            yAcceleration: -44
        )
        let goldSparks = particleCell(
            content: StickerParticleArt.spark,
            color: UIColor(hex: 0xFFE36C),
            birthRate: 32,
            lifetime: 1.25,
            velocity: 210,
            velocityRange: 85,
            emissionLongitude: -.pi / 2,
            emissionRange: 0.56,
            scale: 0.26,
            scaleRange: 0.16,
            scaleSpeed: -0.10,
            alphaSpeed: -0.92,
            spin: 3,
            spinRange: 5,
            yAcceleration: -65
        )
        emitter.emitterCells = [
            orangeFlame,
            goldFlame,
            orangeGlow,
            redGlow,
            goldSparks
        ]
        addLayer(emitter)
        schedule(after: 2.55, token: token) {
            emitter.birthRate = 0
        }

        let embers = CAEmitterLayer()
        embers.frame = bounds
        embers.renderMode = .additive
        embers.emitterShape = .rectangle
        embers.emitterPosition = CGPoint(
            x: bounds.midX,
            y: bounds.height * 0.54
        )
        embers.emitterSize = CGSize(
            width: max(1, bounds.width * 1.08),
            height: max(1, bounds.height * 0.96)
        )
        embers.birthRate = 1
        embers.emitterCells = [
            particleCell(
                content: StickerParticleArt.spark,
                color: UIColor(hex: 0xFFB24A),
                birthRate: 24,
                lifetime: 1.15,
                velocity: 74,
                velocityRange: 46,
                emissionLongitude: -.pi / 2,
                emissionRange: 1.15,
                scale: 0.20,
                scaleRange: 0.14,
                scaleSpeed: -0.08,
                alphaSpeed: -0.82,
                spin: 2.8,
                spinRange: 4,
                yAcceleration: -30
            )
        ]
        addLayer(embers)
        schedule(after: 2.75, token: token) {
            embers.birthRate = 0
        }

        addSideFire(isLeft: true, token: token)
        addSideFire(isLeft: false, token: token)
        playHaptic(.light)
        schedule(after: 0.28, token: token) {
            self.playHaptic(.medium)
        }
        schedule(after: 1.35, token: token) {
            self.playHaptic(.medium)
        }
        schedule(after: 2.25, token: token) {
            self.playHaptic(.soft)
        }
    }

    private func addSideFire(isLeft: Bool, token: UUID) {
        let emitter = CAEmitterLayer()
        emitter.frame = bounds
        emitter.renderMode = .additive
        emitter.emitterShape = .line
        emitter.emitterMode = .outline
        emitter.birthRate = 1
        emitter.emitterPosition = CGPoint(
            x: isLeft ? CGFloat(-18) : bounds.width + 18,
            y: bounds.height * 0.76
        )
        emitter.emitterSize = CGSize(
            width: 1,
            height: max(1, bounds.height * 0.94)
        )
        let lean: CGFloat = isLeft ? 0.48 : -0.48
        let longitude: CGFloat = -.pi / 2 + lean
        let sideFlame = particleCell(
            content: StickerParticleArt.glow,
            color: UIColor(hex: 0xFF4A1B),
            birthRate: 24,
            lifetime: 1.62,
            velocity: 228,
            velocityRange: 96,
            emissionLongitude: longitude,
            emissionRange: 0.56,
            scale: 1.26,
            scaleRange: 0.48,
            scaleSpeed: -0.32,
            alphaSpeed: -0.72,
            spin: isLeft ? 0.5 : -0.5,
            spinRange: 1.4,
            yAcceleration: -42
        )
        let sideGold = particleCell(
            content: StickerParticleArt.glow,
            color: UIColor(hex: 0xFFE07A),
            birthRate: 14,
            lifetime: 1.20,
            velocity: 172,
            velocityRange: 78,
            emissionLongitude: longitude,
            emissionRange: 0.52,
            scale: 0.92,
            scaleRange: 0.36,
            scaleSpeed: -0.24,
            alphaSpeed: -0.86,
            spin: isLeft ? -0.35 : 0.35,
            spinRange: 1,
            yAcceleration: -34
        )
        let sideSparks = particleCell(
            content: StickerParticleArt.spark,
            color: UIColor(hex: 0xFFD98A),
            birthRate: 20,
            lifetime: 0.86,
            velocity: 235,
            velocityRange: 95,
            emissionLongitude: longitude,
            emissionRange: 0.36,
            scale: 0.18,
            scaleRange: 0.11,
            scaleSpeed: -0.08,
            alphaSpeed: -1.05,
            spin: 2.4,
            spinRange: 4,
            yAcceleration: -52
        )
        emitter.emitterCells = [sideFlame, sideGold, sideSparks]
        addLayer(emitter)
        schedule(after: 2.48, token: token) {
            emitter.birthRate = 0
        }
    }

    private func playEmojiEffect(
        _ effect: StickerEmojiEffect,
        token: UUID,
        origin: CGPoint? = nil
    ) {
        let screenCenter = CGPoint(x: bounds.midX, y: bounds.midY)
        let center = origin.map { point in
            CGPoint(
                x: screenCenter.x + (point.x - screenCenter.x) * 0.56,
                y: screenCenter.y + (point.y - screenCenter.y) * 0.48 - 6
            )
        } ?? screenCenter
        let dx = (origin?.x ?? center.x) - center.x
        let dy = (origin?.y ?? center.y) - center.y
        let accent = effect.motion.accentColor
        addEmojiAmbientBloom(
            accent: accent,
            duration: effect.duration
        )
        if effect.motion == .lightning {
            onAtmosphere?(FireworkAtmospherePulse(
                color: UIColor(hex: 0xCDEBFF),
                accent: UIColor(hex: 0x6F9DFF),
                origin: CGPoint(x: 0.44, y: 0.10),
                intensity: 0.94,
                depth: 1,
                phase: .burst
            ))
            let aftershocks: [
                (TimeInterval, CGFloat, CGFloat, CGFloat)
            ] = [
                (0.58, 0.74, 0.12, 0.68),
                (1.08, 0.22, 0.18, 0.78),
                (1.67, 0.54, 0.08, 0.96)
            ]
            for strike in aftershocks {
                schedule(after: strike.0, token: token) { [weak self] in
                    guard let self else { return }
                    self.onAtmosphere?(FireworkAtmospherePulse(
                        color: UIColor(hex: 0xD7F1FF),
                        accent: UIColor(hex: 0x7EA9FF),
                        origin: CGPoint(x: strike.1, y: strike.2),
                        intensity: strike.3,
                        depth: 1,
                        phase: .burst
                    ))
                }
            }
        } else if effect.motion == .cold {
            onAtmosphere?(FireworkAtmospherePulse(
                color: UIColor(hex: 0xD9F8FF),
                accent: UIColor(hex: 0x7DCFFF),
                origin: CGPoint(x: 0.50, y: 0.42),
                intensity: 0.58,
                depth: 1,
                phase: .burst
            ))
        }
        if effect.motion == .solar {
            addSolarHalo(
                center: center,
                accent: accent,
                duration: effect.duration
            )
        } else if effect.motion == .cold {
            addColdHalo(
                center: center,
                accent: accent,
                duration: effect.duration
            )
        }

        if !effect.glyph.isEmpty, effect.motion == .heartbreak {
            addHeartbreakGlyph(
                effect,
                center: center,
                dx: dx,
                dy: dy,
                accent: accent
            )
        } else if !effect.glyph.isEmpty {
            var side: CGFloat = 104
            var glowOpacity: Float = 0.30
            var glowRadius: CGFloat = 12
            switch effect.motion {
            case .flip:
                side = 110
            case .lunar:
                side = 108
                glowOpacity = 0.34
                glowRadius = 14
            case .solar:
                side = 112
                glowOpacity = 0.38
                glowRadius = 15
            case .slash:
                side = 102
                glowOpacity = 0.24
                glowRadius = 10
            case .heartbreak:
                side = 108
                glowOpacity = 0.30
                glowRadius = 12
            case .cold:
                side = 108
                glowOpacity = 0.34
                glowRadius = 14
            case .lightning:
                side = 112
                glowOpacity = 0.50
                glowRadius = 18
            default:
                break
            }
            let glyphLayer = CALayer()
            glyphLayer.bounds = CGRect(x: 0, y: 0, width: side, height: side)
            glyphLayer.position = center
            glyphLayer.contents = StickerEmojiArt.image(
                for: effect.glyph,
                size: side
            ).cgImage
            glyphLayer.contentsGravity = .resizeAspect
            glyphLayer.shadowColor = accent.cgColor
            glyphLayer.shadowOpacity = glowOpacity
            glyphLayer.shadowRadius = glowRadius
            glyphLayer.shadowOffset = .zero

            let motion = emojiMotionAnimation(
                effect.motion,
                duration: effect.duration,
                dx: dx,
                dy: dy,
                center: center
            )
            motion.fillMode = .both
            motion.isRemovedOnCompletion = false
            glyphLayer.add(motion, forKey: "emoji.motion")

            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 1, 0]
            fade.keyTimes = [0, 0.12, 0.74, 1]
            if effect.motion == .lightning {
                fade.values = [0, 1, 0.88, 0]
                fade.keyTimes = [0, 0.05, 0.38, 1]
            }
            fade.duration = effect.duration
            fade.fillMode = .both
            fade.isRemovedOnCompletion = false
            glyphLayer.add(fade, forKey: "emoji.fade")
            addLayer(glyphLayer)
        } else {
            let glow = CALayer()
            let side: CGFloat = 126
            glow.bounds = CGRect(x: 0, y: 0, width: side, height: side)
            glow.position = center
            glow.contents = StickerParticleArt.glow
            glow.contentsGravity = .resizeAspect
            glow.shadowColor = accent.cgColor
            glow.shadowOpacity = 0.50
            glow.shadowRadius = 16
            glow.shadowOffset = .zero
            let scale = CAKeyframeAnimation(keyPath: "transform.scale")
            scale.values = [0.32, 1.12, 0.96, 0.86]
            scale.keyTimes = [0, 0.24, 0.68, 1]
            scale.duration = effect.duration
            scale.fillMode = .both
            scale.isRemovedOnCompletion = false
            glow.add(scale, forKey: "emoji.asset.scale")
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0.88, 0.72, 0]
            fade.keyTimes = [0, 0.16, 0.68, 1]
            fade.duration = effect.duration
            fade.fillMode = .both
            fade.isRemovedOnCompletion = false
            glow.add(fade, forKey: "emoji.asset.fade")
            addLayer(glow)
        }

        addEmojiImpactCascade(
            center: center,
            accent: accent,
            motion: effect.motion,
            duration: effect.duration,
            token: token
        )
        addEmojiMotionSignature(
            center: center,
            accent: accent,
            motion: effect.motion,
            duration: effect.duration,
            dx: dx,
            dy: dy,
            token: token
        )

        let emitter = CAEmitterLayer()
        emitter.frame = bounds
        emitter.renderMode = .additive
        emitter.emitterShape = .point
        emitter.emitterPosition = center
        emitter.emitterSize = CGSize(width: 1, height: 1)
        emitter.birthRate = 1
        var particleContent = StickerParticleArt.spark
        var particleBirthRate: Float = 38
        var particleLifetime: Float = 0.64
        var particleVelocity: CGFloat = 82
        var particleVelocityRange: CGFloat = 42
        var particleLongitude: CGFloat = 0
        var particleLongitudeRange: CGFloat = .pi * 2
        var particleScale: CGFloat = 0.18
        var particleScaleRange: CGFloat = 0.10
        var particleSpin: CGFloat = 1.4
        var particleYAcceleration: CGFloat = 22
        switch effect.motion {
        case .bounce:
            particleContent = StickerParticleArt.star
            particleBirthRate = 40
            particleLifetime = 0.66
            particleVelocity = 76
            particleVelocityRange = 40
            particleScale = 0.16
            particleScaleRange = 0.09
            particleSpin = 1.1
            particleYAcceleration = 24
        case .pulse:
            particleContent = StickerParticleArt.heart
            particleBirthRate = 38
            particleLifetime = 0.70
            particleVelocity = 68
            particleVelocityRange = 34
            particleScale = 0.15
            particleScaleRange = 0.08
            particleSpin = 0.9
            particleYAcceleration = -8
        case .press:
            particleContent = StickerParticleArt.spark
            particleBirthRate = 34
            particleLifetime = 0.50
            particleVelocity = 62
            particleVelocityRange = 34
            particleScale = 0.16
            particleScaleRange = 0.08
            particleSpin = 1.8
            particleYAcceleration = 28
        case .swing:
            particleBirthRate = 38
            particleLifetime = 0.58
            particleVelocity = 88
            particleVelocityRange = 46
            particleScale = 0.17
            particleSpin = 2.6
            particleYAcceleration = 16
        case .glide:
            particleContent = StickerParticleArt.spark
            particleBirthRate = 32
            particleLifetime = 0.62
            particleVelocity = 74
            particleVelocityRange = 34
            particleLongitude = 0
            particleLongitudeRange = 1.0
            particleScale = 0.16
            particleScaleRange = 0.08
            particleSpin = 1.2
            particleYAcceleration = -4
        case .drift:
            particleContent = StickerParticleArt.heart
            particleBirthRate = 42
            particleLifetime = 0.78
            particleVelocity = 66
            particleVelocityRange = 38
            particleScale = 0.15
            particleScaleRange = 0.08
            particleSpin = 0.7
            particleYAcceleration = -12
        case .drop:
            particleContent = StickerParticleArt.bubble
            particleBirthRate = 34
            particleLifetime = 0.72
            particleVelocity = 58
            particleVelocityRange = 32
            particleScale = 0.18
            particleScaleRange = 0.10
            particleYAcceleration = -8
        case .sparkle:
            particleContent = StickerParticleArt.star
            particleBirthRate = 40
            particleLifetime = 0.68
            particleVelocity = 72
            particleVelocityRange = 38
            particleScale = 0.15
            particleScaleRange = 0.08
            particleYAcceleration = 8
        case .flip:
            particleContent = StickerParticleArt.confetti
            particleBirthRate = 42
            particleLifetime = 0.70
            particleVelocity = 92
            particleVelocityRange = 40
            particleScale = 0.17
            particleScaleRange = 0.09
            particleSpin = 2.8
            particleYAcceleration = 42
        case .spin:
            particleContent = StickerParticleArt.spark
            particleBirthRate = 40
            particleLifetime = 0.66
            particleVelocity = 88
            particleVelocityRange = 42
            particleScale = 0.17
            particleScaleRange = 0.09
            particleSpin = 3.4
            particleYAcceleration = 4
        case .tremble:
            particleContent = StickerParticleArt.spark
            particleBirthRate = 34
            particleLifetime = 0.50
            particleVelocity = 52
            particleVelocityRange = 36
            particleScale = 0.14
            particleScaleRange = 0.07
            particleSpin = 2.0
            particleYAcceleration = 8
        case .sink:
            particleContent = StickerParticleArt.bubble
            particleBirthRate = 26
            particleLifetime = 0.82
            particleVelocity = 42
            particleVelocityRange = 24
            particleScale = 0.16
            particleScaleRange = 0.09
            particleSpin = 0.8
            particleYAcceleration = 16
        case .pop:
            particleContent = StickerParticleArt.confetti
            particleBirthRate = 44
            particleLifetime = 0.56
            particleVelocity = 104
            particleVelocityRange = 42
            particleScale = 0.18
            particleScaleRange = 0.10
            particleSpin = 3.2
            particleYAcceleration = 34
        case .lunar:
            particleContent = StickerParticleArt.star
            particleBirthRate = 34
            particleLifetime = 0.78
            particleVelocity = 58
            particleVelocityRange = 30
            particleScale = 0.16
            particleScaleRange = 0.09
            particleSpin = 0.8
            particleYAcceleration = -10
        case .solar:
            particleBirthRate = 46
            particleLifetime = 0.60
            particleVelocity = 86
            particleVelocityRange = 40
            particleScale = 0.19
            particleScaleRange = 0.10
            particleSpin = 1.8
            particleYAcceleration = -26
        case .slash:
            particleBirthRate = 36
            particleLifetime = 0.48
            particleVelocity = 108
            particleVelocityRange = 42
            particleLongitude = -0.78
            particleLongitudeRange = 0.72
            particleScale = 0.17
            particleScaleRange = 0.09
            particleSpin = 2.4
            particleYAcceleration = 36
        case .heartbreak:
            particleContent = StickerParticleArt.heart
            particleBirthRate = 34
            particleLifetime = 0.66
            particleVelocity = 68
            particleVelocityRange = 34
            particleScale = 0.14
            particleScaleRange = 0.08
            particleSpin = 1.6
            particleYAcceleration = 44
        case .cold:
            particleContent = StickerParticleArt.snowflake
            particleBirthRate = 30
            particleLifetime = 0.84
            particleVelocity = 54
            particleVelocityRange = 28
            particleScale = 0.15
            particleScaleRange = 0.09
            particleSpin = 0.7
            particleYAcceleration = -10
        case .lightning:
            particleContent = StickerParticleArt.spark
            particleBirthRate = 46
            particleLifetime = 0.62
            particleVelocity = 168
            particleVelocityRange = 82
            particleScale = 0.19
            particleScaleRange = 0.12
            particleSpin = 3.4
            particleYAcceleration = 34
        }
        let primaryParticles = particleCell(
            content: particleContent,
            color: accent,
            birthRate: particleBirthRate * 5.8,
            lifetime: particleLifetime,
            velocity: particleVelocity,
            velocityRange: particleVelocityRange,
            emissionLongitude: particleLongitude,
            emissionRange: particleLongitudeRange,
            scale: particleScale,
            scaleRange: particleScaleRange,
            scaleSpeed: -0.10,
            alphaSpeed: -1.42,
            spin: particleSpin,
            spinRange: 2.2,
            yAcceleration: particleYAcceleration
        )
        let afterglowParticles = particleCell(
            content: StickerParticleArt.glow,
            color: accent.withAlphaComponent(0.84),
            birthRate: particleBirthRate * 3.4,
            lifetime: particleLifetime + 0.24,
            velocity: particleVelocity * 0.52,
            velocityRange: max(18, particleVelocityRange * 0.62),
            emissionLongitude: particleLongitude,
            emissionRange: particleLongitudeRange,
            scale: max(0.28, particleScale * 2.05),
            scaleRange: max(0.14, particleScaleRange * 1.55),
            scaleSpeed: -0.20,
            alphaSpeed: -0.92,
            spin: particleSpin * 0.42,
            spinRange: 1.8,
            yAcceleration: particleYAcceleration * 0.46
        )
        emitter.emitterCells = [primaryParticles, afterglowParticles]
        addLayer(emitter)
        schedule(after: 0.12, token: token) {
            emitter.birthRate = 0
        }
        switch effect.motion {
        case .lightning:
            if allowsFeedback {
                let strike = UIImpactFeedbackGenerator(style: .rigid)
                strike.prepare()
                strike.impactOccurred(intensity: 1)
            }
            schedule(after: 0.08, token: token) {
                self.playHaptic(.medium)
            }
            schedule(after: 0.24, token: token) {
                self.playHaptic(.soft)
            }
        case .pulse:
            playHaptic(.soft)
            schedule(after: 0.18, token: token) {
                self.playHaptic(.light)
            }
            schedule(after: 0.42, token: token) {
                self.playHaptic(.soft)
            }
        case .tremble, .press, .pop, .slash, .drop, .bounce:
            playHaptic(.soft)
            schedule(after: 0.10, token: token) {
                self.playHaptic(.medium)
            }
            schedule(after: 0.24, token: token) {
                self.playHaptic(.light)
            }
        case .sink:
            playHaptic(.soft)
        case .heartbreak:
            playHaptic(.soft)
            schedule(after: 0.22, token: token) {
                self.playHaptic(.light)
            }
        case .cold:
            playHaptic(.soft)
            schedule(after: 0.14, token: token) {
                self.playHaptic(.light)
            }
            schedule(after: 0.30, token: token) {
                self.playHaptic(.soft)
            }
        default:
            playHaptic(.soft)
            schedule(after: 0.18, token: token) {
                self.playHaptic(.light)
            }
        }
    }

    /// The same animation grammar as the bomb: a split-second squash, a
    /// radial flash, two expanding shells, additive primary particles and a
    /// soft afterglow, then a damped micro-settle. Every motion keeps its own
    /// semantic signature while sharing this impact language.
    private func addEmojiImpactCascade(
        center: CGPoint,
        accent: UIColor,
        motion: StickerEmojiEffect.Motion,
        duration: TimeInterval,
        token: UUID
    ) {
        // Only gestures whose meaning is an actual release use the bomb's
        // open burst grammar. Every other emoji keeps its own physical story
        // and receives the same timing/finish quality without exploding.
        guard motion == .pop || motion == .press else { return }
        _ = token
        let strength = max(0.25, min(1, motion.impactStrength))

        let flashSide = 210 + strength * 90
        let flash = CAGradientLayer()
        flash.type = .radial
        flash.bounds = CGRect(
            x: 0,
            y: 0,
            width: flashSide,
            height: flashSide
        )
        flash.position = center
        flash.startPoint = CGPoint(x: 0.5, y: 0.5)
        flash.endPoint = CGPoint(x: 1, y: 1)
        flash.colors = [
            UIColor.white.withAlphaComponent(0.96).cgColor,
            accent.withAlphaComponent(0.72).cgColor,
            accent.withAlphaComponent(0.20).cgColor,
            UIColor.clear.cgColor
        ]
        flash.locations = [0, 0.22, 0.58, 1]
        flash.opacity = 0
        let flashScale = CAKeyframeAnimation(keyPath: "transform.scale")
        flashScale.values = [0.08, 0.72 + strength * 0.56, 1.64]
        flashScale.keyTimes = [0, 0.42, 1]
        let flashFade = CAKeyframeAnimation(keyPath: "opacity")
        flashFade.values = [0, 0.92, 0.42, 0]
        flashFade.keyTimes = [0, 0.10, 0.44, 1]
        let flashGroup = CAAnimationGroup()
        flashGroup.animations = [flashScale, flashFade]
        flashGroup.duration = min(0.76, max(0.54, duration * 0.64))
        flashGroup.timingFunction = CAMediaTimingFunction(name: .easeOut)
        flashGroup.fillMode = .both
        flashGroup.isRemovedOnCompletion = false
        flash.add(flashGroup, forKey: "emoji.impact.flash")
        addLayer(flash)

        let ring = CAShapeLayer()
        ring.bounds = CGRect(x: 0, y: 0, width: 150, height: 150)
        ring.position = center
        ring.path = UIBezierPath(
            ovalIn: CGRect(x: 7, y: 7, width: 136, height: 136)
        ).cgPath
        ring.fillColor = UIColor.clear.cgColor
        ring.strokeColor = UIColor.white
            .withAlphaComponent(0.56 + strength * 0.36).cgColor
        ring.lineWidth = 1.8 + strength * 2.4
        ring.shadowColor = accent.cgColor
        ring.shadowOpacity = 0.82
        ring.shadowRadius = 8 + strength * 5
        ring.shadowOffset = .zero
        ring.opacity = 0
        let ringScale = CAKeyframeAnimation(keyPath: "transform.scale")
        ringScale.values = [
            0.16,
            0.86 + strength * 0.18,
            1.48 + strength * 0.34
        ]
        ringScale.keyTimes = [0, 0.42, 1]
        let ringFade = CAKeyframeAnimation(keyPath: "opacity")
        ringFade.values = [0, 1, 0.46, 0]
        ringFade.keyTimes = [0, 0.08, 0.42, 1]
        let ringGroup = CAAnimationGroup()
        ringGroup.animations = [ringScale, ringFade]
        ringGroup.duration = min(0.82, max(0.62, duration * 0.72))
        ringGroup.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ringGroup.fillMode = .both
        ringGroup.isRemovedOnCompletion = false
        ring.add(ringGroup, forKey: "emoji.impact.ring")
        addLayer(ring)

        let shock = CAShapeLayer()
        shock.bounds = CGRect(x: 0, y: 0, width: 128, height: 128)
        shock.position = center
        shock.path = UIBezierPath(
            ovalIn: CGRect(x: 6, y: 6, width: 116, height: 116)
        ).cgPath
        shock.fillColor = UIColor.clear.cgColor
        shock.strokeColor = accent.withAlphaComponent(0.72).cgColor
        shock.lineWidth = 1.2 + strength * 2.6
        shock.shadowColor = accent.cgColor
        shock.shadowOpacity = 0.70
        shock.shadowRadius = 10
        shock.shadowOffset = .zero
        shock.opacity = 0
        let shockScale = CAKeyframeAnimation(keyPath: "transform.scale")
        shockScale.values = [
            0.22,
            0.90 + strength * 0.24,
            1.72 + strength * 0.56
        ]
        shockScale.keyTimes = [0, 0.36, 1]
        let shockFade = CAKeyframeAnimation(keyPath: "opacity")
        shockFade.values = [0, 0.86, 0.34, 0]
        shockFade.keyTimes = [0, 0.12, 0.48, 1]
        let shockGroup = CAAnimationGroup()
        shockGroup.animations = [shockScale, shockFade]
        shockGroup.duration = min(0.88, max(0.66, duration * 0.78))
        shockGroup.timingFunction = CAMediaTimingFunction(name: .easeOut)
        shockGroup.fillMode = .both
        shockGroup.isRemovedOnCompletion = false
        shock.add(shockGroup, forKey: "emoji.impact.shock")
        addLayer(shock)

        if strength >= 0.34 {
            let amplitude = 1.6 + strength * 5.6
            let shakeX = CAKeyframeAnimation(keyPath: "transform.translation.x")
            shakeX.values = [
                0,
                -amplitude,
                amplitude * 0.82,
                -amplitude * 0.58,
                amplitude * 0.36,
                -amplitude * 0.17,
                0
            ]
            shakeX.keyTimes = [0, 0.16, 0.32, 0.50, 0.68, 0.84, 1]
            shakeX.duration = 0.38
            shakeX.timingFunction = CAMediaTimingFunction(name: .easeOut)
            layer.add(shakeX, forKey: "emoji.shake.x")

            let shakeY = CAKeyframeAnimation(keyPath: "transform.translation.y")
            shakeY.values = [
                0,
                amplitude * 0.42,
                -amplitude * 0.36,
                amplitude * 0.24,
                -amplitude * 0.14,
                amplitude * 0.06,
                0
            ]
            shakeY.keyTimes = [0, 0.16, 0.34, 0.52, 0.72, 0.88, 1]
            shakeY.duration = 0.38
            shakeY.timingFunction = CAMediaTimingFunction(name: .easeOut)
            layer.add(shakeY, forKey: "emoji.shake.y")
        }
    }

    private func addEmojiMotionSignature(
        center: CGPoint,
        accent: UIColor,
        motion: StickerEmojiEffect.Motion,
        duration: TimeInterval,
        dx: CGFloat,
        dy: CGFloat,
        token: UUID
    ) {
        switch motion {
        case .bounce, .swing, .drop, .tremble, .slash, .heartbreak, .lightning:
            addEmojiPhysicalRecoil(strength: motion.impactStrength)
        default:
            break
        }
        switch motion {
        case .lunar:
            addLunarOrbit(center: center, accent: accent, duration: duration)
        case .solar:
            addSolarRays(center: center, accent: accent, duration: duration)
        case .slash:
            addSkySlashTrail(
                center: center,
                accent: accent,
                duration: duration
            )
        case .cold:
            addColdCrystals(center: center, accent: accent, duration: duration)
            addSparkleGlints(
                center: center,
                accent: accent,
                duration: duration
            )
        case .lightning:
            addSkyLightning(
                center: center,
                accent: accent,
                duration: duration,
                token: token
            )
        case .glide:
            addGlideTrail(
                center: center,
                accent: accent,
                duration: duration,
                dx: dx,
                dy: dy
            )
        case .spin:
            addOrbitTrails(
                center: center,
                accent: accent,
                duration: duration
            )
        case .swing:
            addPendulumTrail(
                center: center,
                accent: accent,
                duration: duration
            )
        case .bounce, .drop:
            addGroundRipple(
                center: center,
                accent: accent,
                duration: duration,
                token: token
            )
        case .sink:
            addGroundRipple(
                center: CGPoint(x: center.x, y: center.y + 10),
                accent: accent,
                duration: duration,
                token: token
            )
        case .sparkle:
            addSparkleGlints(
                center: center,
                accent: accent,
                duration: duration
            )
        case .tremble:
            addTrembleCrackles(
                center: center,
                accent: accent,
                duration: duration
            )
        case .flip:
            addFlipHalo(
                center: center,
                accent: accent,
                duration: duration
            )
        case .press, .pop:
            addRadialRays(
                center: center,
                accent: accent,
                duration: duration,
                count: motion == .press ? 8 : 10
            )
        case .pulse:
            addPulseEcho(
                center: center,
                accent: accent,
                duration: duration,
                strong: false
            )
        case .heartbreak:
            addPulseEcho(
                center: center,
                accent: accent,
                duration: duration,
                strong: true
            )
        case .drift:
            addSparkleGlints(
                center: CGPoint(x: center.x, y: center.y - 10),
                accent: accent,
                duration: duration
            )
        }
    }

    private func addEmojiPhysicalRecoil(strength: CGFloat) {
        let amplitude = 0.7 + strength * 3.1
        let shakeX = CAKeyframeAnimation(keyPath: "transform.translation.x")
        shakeX.values = [
            0,
            -amplitude,
            amplitude * 0.76,
            -amplitude * 0.48,
            amplitude * 0.24,
            0
        ]
        shakeX.keyTimes = [0, 0.18, 0.38, 0.58, 0.78, 1]
        shakeX.duration = 0.34
        shakeX.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(shakeX, forKey: "emoji.shake.x")

        let shakeY = CAKeyframeAnimation(keyPath: "transform.translation.y")
        shakeY.values = [
            0,
            amplitude * 0.34,
            -amplitude * 0.28,
            amplitude * 0.16,
            -amplitude * 0.08,
            0
        ]
        shakeY.keyTimes = [0, 0.18, 0.40, 0.60, 0.82, 1]
        shakeY.duration = 0.34
        shakeY.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(shakeY, forKey: "emoji.shake.y")
    }

    /// Weapons and blade-like glyphs cross the whole room instead of turning
    /// in place. Three parallel strokes give the arc a bright core, a wide
    /// refractive bloom and a thin edge that resolves into an endpoint glint.
    private func addSkySlashTrail(
        center: CGPoint,
        accent: UIColor,
        duration: TimeInterval
    ) {
        let start = CGPoint(x: -24, y: bounds.height * 0.16)
        let control = CGPoint(x: bounds.width * 0.42, y: bounds.height * 0.18)
        let end = CGPoint(x: bounds.width + 24, y: bounds.height * 0.82)
        let path = UIBezierPath()
        path.move(to: start)
        path.addQuadCurve(to: end, controlPoint: control)

        let strokes: [(String, UIColor, CGFloat, CGFloat)] = [
            ("emoji.slash.bloom", accent.withAlphaComponent(0.55), 15, 0.90),
            ("emoji.slash.core", UIColor.white.withAlphaComponent(0.96), 4.8, 1),
            ("emoji.slash.edge", accent.withAlphaComponent(0.86), 1.4, 0.82)
        ]
        for (index, entry) in strokes.enumerated() {
            let layer = CAShapeLayer()
            layer.frame = bounds
            layer.path = path.cgPath
            layer.fillColor = UIColor.clear.cgColor
            layer.strokeColor = entry.1.cgColor
            layer.lineWidth = entry.2
            layer.lineCap = .round
            layer.shadowColor = accent.cgColor
            layer.shadowOpacity = index == 0 ? 0.92 : 0.58
            layer.shadowRadius = index == 0 ? 16 : 7
            layer.shadowOffset = .zero
            layer.opacity = 0

            let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
            draw.values = [0, 0.04, 0.94, 1, 1]
            draw.keyTimes = [0, 0.05, 0.46, 0.70, 1]
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0, 0.94 * entry.3, 0.58 * entry.3, 0]
            fade.keyTimes = [0, 0.05, 0.24, 0.64, 1]
            let group = CAAnimationGroup()
            group.animations = [draw, fade]
            group.duration = min(0.90, max(0.68, duration * 0.94))
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            layer.add(group, forKey: entry.0)
            addLayer(layer)
        }

        let tip = CALayer()
        tip.bounds = CGRect(x: 0, y: 0, width: 54, height: 54)
        tip.position = end
        tip.contents = StickerParticleArt.glow
        tip.contentsGravity = .resizeAspect
        tip.compositingFilter = "screenBlendMode"
        tip.opacity = 0
        let tipScale = CAKeyframeAnimation(keyPath: "transform.scale")
        tipScale.values = [0.10, 0.22, 1.14, 0.26]
        tipScale.keyTimes = [0, 0.46, 0.58, 0.88]
        let tipFade = CAKeyframeAnimation(keyPath: "opacity")
        tipFade.values = [0, 0, 0.94, 0.38, 0]
        tipFade.keyTimes = [0, 0.44, 0.56, 0.74, 1]
        let tipGroup = CAAnimationGroup()
        tipGroup.animations = [tipScale, tipFade]
        tipGroup.duration = min(0.92, max(0.72, duration))
        tipGroup.fillMode = .both
        tipGroup.isRemovedOnCompletion = false
        tip.add(tipGroup, forKey: "emoji.slash.tip")
        addLayer(tip)
    }

    private func addStormCloudCeiling(
        accent: UIColor,
        duration: TimeInterval
    ) {
        let ceiling = CAGradientLayer()
        ceiling.frame = bounds
        ceiling.startPoint = CGPoint(x: 0.5, y: 0)
        ceiling.endPoint = CGPoint(x: 0.5, y: 1)
        ceiling.colors = [
            UIColor(hex: 0x05070D).withAlphaComponent(0.86).cgColor,
            accent.withAlphaComponent(0.12).cgColor,
            UIColor(hex: 0x111A2A).withAlphaComponent(0.30).cgColor,
            UIColor.clear.cgColor
        ]
        ceiling.locations = [0, 0.16, 0.46, 1]
        ceiling.opacity = 0

        let flicker = CAKeyframeAnimation(keyPath: "opacity")
        flicker.values = [
            0, 0.98, 0.42, 0.90, 0.34, 0.78,
            0.26, 0.62, 0.18, 0.30, 0
        ]
        flicker.keyTimes = [
            0, 0.06, 0.17, 0.24, 0.38, 0.49,
            0.60, 0.69, 0.81, 0.91, 1
        ]
        flicker.duration = min(2.86, max(1.8, duration))
        flicker.fillMode = .both
        flicker.isRemovedOnCompletion = false
        ceiling.add(flicker, forKey: "emoji.lightning.storm.ceiling")
        addLayer(ceiling)

        let distance = CAGradientLayer()
        distance.type = .radial
        distance.frame = bounds.insetBy(
            dx: -bounds.width * 0.18,
            dy: -bounds.height * 0.10
        )
        distance.startPoint = CGPoint(x: 0.52, y: 0.18)
        distance.endPoint = CGPoint(x: 0.94, y: 1.0)
        distance.colors = [
            accent.withAlphaComponent(0.20).cgColor,
            UIColor(hex: 0x334968).withAlphaComponent(0.12).cgColor,
            UIColor.clear.cgColor
        ]
        distance.locations = [0, 0.34, 1]
        distance.opacity = 0
        let pulse = CAKeyframeAnimation(keyPath: "opacity")
        pulse.values = [0, 0.52, 0.16, 0.44, 0.12, 0.34, 0.08, 0]
        pulse.keyTimes = [0, 0.08, 0.20, 0.34, 0.50, 0.68, 0.82, 1]
        pulse.duration = min(2.82, max(1.8, duration))
        pulse.fillMode = .both
        pulse.isRemovedOnCompletion = false
        distance.add(pulse, forKey: "emoji.lightning.storm.distance")
        addLayer(distance)
    }

    /// A storm cell rather than one isolated bolt: dark cloud ceiling,
    /// pre-strike sky pulse, one dominant forked discharge, three differently
    /// placed aftershocks, return strokes and rolling screen tremor.
    private func addSkyLightning(
        center: CGPoint,
        accent: UIColor,
        duration: TimeInterval,
        token: UUID
    ) {
        addStormCloudCeiling(accent: accent, duration: duration)
        let mainStart = CGPoint(x: bounds.width * 0.27, y: -26)
        let mainEnd = CGPoint(
            x: min(bounds.width - 34, max(44, center.x + 86)),
            y: min(bounds.height - 16, max(center.y + 116, bounds.height * 0.78))
        )
        let jitter: [CGFloat] = [0, 38, -30, 46, -34, 31, -24, 20, 0]
        var mainPoints: [CGPoint] = []
        for index in 0...8 {
            let t = CGFloat(index) / 8
            mainPoints.append(
                CGPoint(
                    x: mainStart.x
                        + (mainEnd.x - mainStart.x) * t
                        + jitter[index],
                    y: mainStart.y + (mainEnd.y - mainStart.y) * t
                )
            )
        }

        func path(through points: [CGPoint]) -> UIBezierPath {
            let result = UIBezierPath()
            guard let first = points.first else { return result }
            result.move(to: first)
            for point in points.dropFirst() {
                result.addLine(to: point)
            }
            return result
        }

        let mainPath = path(through: mainPoints)
        let branchStart = mainPoints[4]
        let branchEnd = CGPoint(
            x: min(bounds.width - 20, branchStart.x + 118),
            y: min(bounds.height - 24, branchStart.y + 142)
        )
        let branchPath = path(through: [
            branchStart,
            CGPoint(
                x: branchStart.x + 34,
                y: branchStart.y + 18
            ),
            CGPoint(
                x: branchStart.x + 48,
                y: branchStart.y + 68
            ),
            branchEnd
        ])
        let leftBranchStart = mainPoints[3]
        let leftBranchEnd = CGPoint(
            x: max(18, leftBranchStart.x - 104),
            y: min(bounds.height - 34, leftBranchStart.y + 118)
        )
        let leftBranchPath = path(through: [
            leftBranchStart,
            CGPoint(
                x: leftBranchStart.x - 30,
                y: leftBranchStart.y + 22
            ),
            CGPoint(
                x: leftBranchStart.x - 56,
                y: leftBranchStart.y + 56
            ),
            leftBranchEnd
        ])

        let bolts: [(UIBezierPath, String, TimeInterval, CGFloat)] = [
            (mainPath, "emoji.lightning.main", 0.015, 1),
            (branchPath, "emoji.lightning.branch.right", 0.055, 0.72),
            (leftBranchPath, "emoji.lightning.branch.left", 0.085, 0.62)
        ]
        let boltDuration = min(0.92, max(0.74, duration * 0.78))
        for (path, key, delay, strength) in bolts {
            let strokes: [(String, UIColor, CGFloat, Float)] = [
                (
                    "\(key).bloom",
                    accent.withAlphaComponent(0.62 * strength),
                    16 * strength,
                    0.94
                ),
                (
                    "\(key).halo",
                    UIColor.white.withAlphaComponent(0.78 * strength),
                    7.2 * strength,
                    0.72
                ),
                (
                    "\(key).core",
                    UIColor.white.withAlphaComponent(0.98 * strength),
                    3.0 * strength,
                    0.98
                )
            ]
            for (strokeKey, color, width, shadow) in strokes {
                let layer = CAShapeLayer()
                layer.frame = bounds
                layer.path = path.cgPath
                layer.fillColor = UIColor.clear.cgColor
                layer.strokeColor = color.cgColor
                layer.lineWidth = width
                layer.lineCap = .round
                layer.lineJoin = .round
                layer.shadowColor = accent.cgColor
                layer.shadowOpacity = shadow
                layer.shadowRadius = strokeKey.hasSuffix("bloom") ? 18 : 9
                layer.shadowOffset = .zero
                layer.opacity = 0

                let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
                draw.values = [0, 0.24, 1, 1, 0.36, 1, 1, 0]
                draw.keyTimes = [0, 0.05, 0.14, 0.22, 0.28, 0.38, 0.48, 1]
                let fade = CAKeyframeAnimation(keyPath: "opacity")
                fade.values = [
                    0,
                    0.98,
                    0.92,
                    0.32,
                    0.94,
                    0.76,
                    0.34,
                    0
                ]
                fade.keyTimes = [0, 0.05, 0.14, 0.22, 0.28, 0.38, 0.50, 1]
                let group = CAAnimationGroup()
                group.animations = [draw, fade]
                group.beginTime = CACurrentMediaTime() + delay
                group.duration = boltDuration
                group.fillMode = .both
                group.isRemovedOnCompletion = false
                layer.add(group, forKey: strokeKey)
                addLayer(layer)
            }
        }

        let flash = CAGradientLayer()
        flash.type = .radial
        flash.frame = bounds
        flash.startPoint = CGPoint(x: 0.50, y: 0.12)
        flash.endPoint = CGPoint(x: 1.0, y: 1.0)
        flash.colors = [
            UIColor.white.withAlphaComponent(0.92).cgColor,
            accent.withAlphaComponent(0.48).cgColor,
            accent.withAlphaComponent(0.12).cgColor,
            UIColor.clear.cgColor
        ]
        flash.locations = [0, 0.18, 0.50, 1]
        flash.opacity = 0
        let flashFade = CAKeyframeAnimation(keyPath: "opacity")
        flashFade.values = [0, 0.90, 0.14, 0.64, 0.10, 0.36, 0]
        flashFade.keyTimes = [0, 0.04, 0.12, 0.21, 0.28, 0.39, 1]
        flashFade.duration = boltDuration
        flashFade.fillMode = .both
        flashFade.isRemovedOnCompletion = false
        flash.add(flashFade, forKey: "emoji.lightning.flash")
        addLayer(flash)

        let strike = CALayer()
        strike.bounds = CGRect(x: 0, y: 0, width: 96, height: 96)
        strike.position = mainEnd
        strike.contents = StickerParticleArt.glow
        strike.contentsGravity = .resizeAspect
        strike.compositingFilter = "screenBlendMode"
        strike.opacity = 0
        let strikeScale = CAKeyframeAnimation(keyPath: "transform.scale")
        strikeScale.values = [0.10, 0.62, 1.24, 0.46, 1.12, 0.30]
        strikeScale.keyTimes = [0, 0.12, 0.24, 0.34, 0.44, 1]
        let strikeFade = CAKeyframeAnimation(keyPath: "opacity")
        strikeFade.values = [0, 0.96, 0.72, 0.28, 0.76, 0]
        strikeFade.keyTimes = [0, 0.14, 0.26, 0.36, 0.46, 1]
        let strikeGroup = CAAnimationGroup()
        strikeGroup.animations = [strikeScale, strikeFade]
        strikeGroup.beginTime = CACurrentMediaTime() + 0.015
        strikeGroup.duration = boltDuration
        strikeGroup.fillMode = .both
        strikeGroup.isRemovedOnCompletion = false
        strike.add(strikeGroup, forKey: "emoji.lightning.strike")
        addLayer(strike)

        let aftershocks: [(
            start: CGFloat,
            end: CGFloat,
            delay: TimeInterval,
            strength: CGFloat,
            seed: Int
        )] = [
            (0.76, 0.61, 0.58, 0.62, 3),
            (0.20, 0.35, 1.08, 0.72, 5),
            (0.53, 0.47, 1.67, 0.92, 7)
        ]
        let now = CACurrentMediaTime()
        for (index, strikeSpec) in aftershocks.enumerated() {
            let start = CGPoint(
                x: bounds.width * strikeSpec.start,
                y: -28
            )
            let end = CGPoint(
                x: bounds.width * strikeSpec.end,
                y: bounds.height * (0.76 + CGFloat(index) * 0.035)
            )
            let pattern: [CGFloat] = [
                0, -34, 31, -42, 37, -28, 24, -18, 0
            ]
            var points: [CGPoint] = []
            for step in 0...8 {
                let t = CGFloat(step) / 8
                let offset = pattern[
                    (step + strikeSpec.seed) % pattern.count
                ] * (bounds.width > 520 ? 1.18 : 1)
                points.append(
                    CGPoint(
                        x: start.x
                            + (end.x - start.x) * t + offset,
                        y: start.y + (end.y - start.y) * t
                    )
                )
            }
            let main = path(through: points)
            let forkStart = points[3 + index]
            let direction: CGFloat = index.isMultiple(of: 2) ? 1 : -1
            let forkEnd = CGPoint(
                x: min(
                    bounds.width - 18,
                    max(
                        18,
                        forkStart.x + direction * (82 + CGFloat(index) * 18)
                    )
                ),
                y: min(
                    bounds.height - 22,
                    forkStart.y + 108 + CGFloat(index) * 12
                )
            )
            let fork = path(through: [
                forkStart,
                CGPoint(
                    x: forkStart.x + direction * 24,
                    y: forkStart.y + 20
                ),
                CGPoint(
                    x: forkEnd.x - direction * 18,
                    y: forkEnd.y - 28
                ),
                forkEnd
            ])

            for (boltIndex, boltPath) in [main, fork].enumerated() {
                let strength = strikeSpec.strength
                    * (boltIndex == 0 ? 1 : 0.56)
                let strokes: [(String, UIColor, CGFloat)] = [
                    (
                        "bloom",
                        accent.withAlphaComponent(0.58 * strength),
                        14 * strength
                    ),
                    (
                        "halo",
                        UIColor.white.withAlphaComponent(0.74 * strength),
                        6.2 * strength
                    ),
                    (
                        "core",
                        UIColor.white.withAlphaComponent(0.98 * strength),
                        2.4 * strength
                    )
                ]
                for (strokeIndex, stroke) in strokes.enumerated() {
                    let layer = CAShapeLayer()
                    layer.frame = bounds
                    layer.path = boltPath.cgPath
                    layer.fillColor = UIColor.clear.cgColor
                    layer.strokeColor = stroke.1.cgColor
                    layer.lineWidth = stroke.2
                    layer.lineCap = .round
                    layer.lineJoin = .round
                    layer.shadowColor = accent.cgColor
                    layer.shadowOpacity = strokeIndex == 0 ? 0.90 : 0.62
                    layer.shadowRadius = strokeIndex == 0 ? 17 : 8
                    layer.shadowOffset = .zero
                    layer.opacity = 0
                    let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
                    draw.values = [0, 0.28, 1, 1, 0.30, 1, 1, 0]
                    draw.keyTimes = [
                        0, 0.06, 0.16, 0.26,
                        0.33, 0.45, 0.56, 1
                    ]
                    let fade = CAKeyframeAnimation(keyPath: "opacity")
                    fade.values = [
                        0, 0.98, 0.90, 0.24, 0.86, 0.68, 0.28, 0
                    ]
                    fade.keyTimes = [
                        0, 0.05, 0.15, 0.26,
                        0.32, 0.46, 0.62, 1
                    ]
                    let group = CAAnimationGroup()
                    group.animations = [draw, fade]
                    group.beginTime = now + strikeSpec.delay
                        + Double(boltIndex) * 0.045
                    group.duration = 0.58
                        + Double(strength) * 0.22
                    group.fillMode = .both
                    group.isRemovedOnCompletion = false
                    layer.add(
                        group,
                        forKey: "emoji.lightning.aftershock.\(index).\(boltIndex).\(strokeIndex)"
                    )
                    addLayer(layer)
                }
            }

            let pulseLayer = CAGradientLayer()
            pulseLayer.type = .radial
            pulseLayer.frame = bounds
            pulseLayer.startPoint = CGPoint(
                x: strikeSpec.start,
                y: 0.08
            )
            pulseLayer.endPoint = CGPoint(
                x: 1.0,
                y: 0.96
            )
            pulseLayer.colors = [
                UIColor.white.withAlphaComponent(
                    0.56 * strikeSpec.strength
                ).cgColor,
                accent.withAlphaComponent(
                    0.34 * strikeSpec.strength
                ).cgColor,
                accent.withAlphaComponent(0.08).cgColor,
                UIColor.clear.cgColor
            ]
            pulseLayer.locations = [0, 0.18, 0.52, 1]
            pulseLayer.opacity = 0
            let pulseFade = CAKeyframeAnimation(keyPath: "opacity")
            pulseFade.values = [0, 0.82, 0.12, 0.58, 0.08, 0]
            pulseFade.keyTimes = [0, 0.05, 0.16, 0.29, 0.45, 1]
            pulseFade.beginTime = now + strikeSpec.delay
            pulseFade.duration = 0.68
            pulseFade.fillMode = .both
            pulseFade.isRemovedOnCompletion = false
            pulseLayer.add(
                pulseFade,
                forKey: "emoji.lightning.aftershock.flash.\(index)"
            )
            addLayer(pulseLayer)

            let amplitude = 7 + strikeSpec.strength * 13
            let quakeX = CAKeyframeAnimation(
                keyPath: "transform.translation.x"
            )
            quakeX.values = [
                0, -amplitude, amplitude * 0.78,
                -amplitude * 0.58, amplitude * 0.32,
                -amplitude * 0.16, 0
            ]
            quakeX.beginTime = now + strikeSpec.delay + 0.02
            quakeX.duration = 0.48
            quakeX.timingFunction = CAMediaTimingFunction(name: .easeOut)
            layer.add(
                quakeX,
                forKey: "emoji.lightning.aftershock.quake.\(index)"
            )

            schedule(
                after: strikeSpec.delay + 0.03,
                token: token
            ) { [weak self] in
                guard let self, self.allowsFeedback else { return }
                let style: UIImpactFeedbackGenerator.FeedbackStyle =
                    index == aftershocks.count - 1 ? .heavy : .rigid
                let generator = UIImpactFeedbackGenerator(
                    style: style
                )
                generator.prepare()
                generator.impactOccurred(
                    intensity: 0.68 + strikeSpec.strength * 0.30
                )
            }
        }
    }

    private func addGlideTrail(
        center: CGPoint,
        accent: UIColor,
        duration: TimeInterval,
        dx: CGFloat,
        dy: CGFloat
    ) {
        let start = CGPoint(
            x: center.x + dx * 0.30,
            y: center.y + dy * 0.30
        )
        let end = CGPoint(
            x: center.x - dx * 0.42 - (dx >= 0 ? 24 : -24),
            y: center.y - dy * 0.36 - 18
        )
        let perpendicular = CGPoint(
            x: -(end.y - start.y) * 0.10,
            y: (end.x - start.x) * 0.10
        )
        let control = CGPoint(
            x: (start.x + end.x) * 0.5 + perpendicular.x,
            y: (start.y + end.y) * 0.5 + perpendicular.y
        )
        let path = UIBezierPath()
        path.move(to: start)
        path.addQuadCurve(to: end, controlPoint: control)

        for index in 0..<2 {
            let layer = CAShapeLayer()
            layer.frame = bounds
            layer.path = path.cgPath
            layer.fillColor = UIColor.clear.cgColor
            layer.strokeColor = (index == 0
                ? accent.withAlphaComponent(0.52)
                : UIColor.white.withAlphaComponent(0.72)
            ).cgColor
            layer.lineWidth = index == 0 ? 6.5 : 1.8
            layer.lineCap = .round
            layer.lineDashPattern = index == 0 ? [26, 16] : [18, 20]
            layer.shadowColor = accent.cgColor
            layer.shadowOpacity = index == 0 ? 0.78 : 0.48
            layer.shadowRadius = index == 0 ? 12 : 5
            layer.shadowOffset = .zero
            layer.opacity = 0

            let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
            draw.values = [0, 0.08, 0.92, 1, 1]
            draw.keyTimes = [0, 0.08, 0.52, 0.76, 1]
            let dash = CABasicAnimation(keyPath: "lineDashPhase")
            dash.fromValue = 0
            dash.toValue = -132
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0, 0.88, 0.44, 0]
            fade.keyTimes = [0, 0.08, 0.26, 0.70, 1]
            let group = CAAnimationGroup()
            group.animations = [draw, dash, fade]
            group.duration = min(1.02, max(0.80, duration * 0.94))
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            layer.add(group, forKey: "emoji.glide.trail.\(index)")
            addLayer(layer)
        }
    }

    private func addOrbitTrails(
        center: CGPoint,
        accent: UIColor,
        duration: TimeInterval
    ) {
        let side = max(190, min(340, bounds.width * 0.82))
        for index in 0..<3 {
            let layer = CAShapeLayer()
            layer.bounds = CGRect(x: 0, y: 0, width: side, height: side)
            layer.position = center
            let radius = side * (0.34 + CGFloat(index) * 0.075)
            layer.path = UIBezierPath(
                arcCenter: CGPoint(x: side / 2, y: side / 2),
                radius: radius,
                startAngle: -1.22 + CGFloat(index) * 0.34,
                endAngle: 1.98 + CGFloat(index) * 0.34,
                clockwise: true
            ).cgPath
            layer.fillColor = UIColor.clear.cgColor
            layer.strokeColor = (index == 1
                ? UIColor.white.withAlphaComponent(0.82)
                : accent.withAlphaComponent(index == 0 ? 0.54 : 0.38)
            ).cgColor
            layer.lineWidth = index == 1 ? 1.8 : 6.2 - CGFloat(index) * 1.7
            layer.lineCap = .round
            layer.opacity = 0
            layer.shadowColor = accent.cgColor
            layer.shadowOpacity = index == 0 ? 0.54 : 0.64
            layer.shadowRadius = 10
            layer.shadowOffset = .zero

            let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
            draw.values = [0, 0.08, 0.86, 1, 1]
            draw.keyTimes = [0, 0.06, 0.52, 0.78, 1]
            let spin = CAKeyframeAnimation(keyPath: "transform.rotation.z")
            spin.values = [
                -0.24 - CGFloat(index) * 0.10,
                0.52 + CGFloat(index) * 0.16,
                0.86 + CGFloat(index) * 0.08
            ]
            spin.keyTimes = [0, 0.70, 1]
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0, 0.86, 0.52, 0]
            fade.keyTimes = [0, 0.08, 0.28, 0.72, 1]
            let group = CAAnimationGroup()
            group.animations = [draw, spin, fade]
            group.duration = min(1.28, max(0.96, duration * 0.98))
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            layer.add(group, forKey: "emoji.orbit.\(index)")
            addLayer(layer)
        }
    }

    private func addPendulumTrail(
        center: CGPoint,
        accent: UIColor,
        duration: TimeInterval
    ) {
        let side = CGSize(width: 250, height: 126)
        for index in 0..<2 {
            let layer = CAShapeLayer()
            layer.bounds = CGRect(origin: .zero, size: side)
            layer.position = CGPoint(
                x: center.x,
                y: center.y - 24 - CGFloat(index) * 8
            )
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 16, y: 104))
            path.addQuadCurve(
                to: CGPoint(x: 234, y: 104),
                controlPoint: CGPoint(x: 132, y: 4)
            )
            layer.path = path.cgPath
            layer.fillColor = UIColor.clear.cgColor
            layer.strokeColor = (index == 0
                ? accent.withAlphaComponent(0.58)
                : UIColor.white.withAlphaComponent(0.76)
            ).cgColor
            layer.lineWidth = index == 0 ? 4.2 : 1.3
            layer.lineCap = .round
            layer.lineDashPattern = index == 0 ? [16, 12] : [9, 12]
            layer.shadowColor = accent.cgColor
            layer.shadowOpacity = 0.62
            layer.shadowRadius = 8
            layer.shadowOffset = .zero
            layer.opacity = 0

            let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
            draw.values = [0, 0.10, 0.90, 1, 1]
            draw.keyTimes = [0, 0.08, 0.50, 0.76, 1]
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0, 0.86, 0.48, 0]
            fade.keyTimes = [0, 0.08, 0.28, 0.72, 1]
            let group = CAAnimationGroup()
            group.animations = [draw, fade]
            group.duration = min(1.02, max(0.78, duration * 0.94))
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            layer.add(group, forKey: "emoji.pendulum.\(index)")
            addLayer(layer)
        }
    }

    private func addGroundRipple(
        center: CGPoint,
        accent: UIColor,
        duration: TimeInterval,
        token: UUID
    ) {
        let ground = CGPoint(x: center.x, y: center.y + 62)
        addGroundRippleRing(
            at: ground,
            accent: accent,
            duration: duration,
            delay: 0,
            strength: 1
        )
        schedule(after: 0.11, token: token) { [weak self] in
            guard let self else { return }
            self.addGroundRippleRing(
                at: ground,
                accent: accent,
                duration: duration,
                delay: 0,
                strength: 0.66
            )
        }
    }

    private func addGroundRippleRing(
        at point: CGPoint,
        accent: UIColor,
        duration: TimeInterval,
        delay: TimeInterval,
        strength: CGFloat
    ) {
        let ring = CAShapeLayer()
        ring.bounds = CGRect(x: 0, y: 0, width: 190, height: 70)
        ring.position = point
        ring.path = UIBezierPath(
            ovalIn: CGRect(x: 8, y: 8, width: 174, height: 54)
        ).cgPath
        ring.fillColor = UIColor.clear.cgColor
        ring.strokeColor = accent.withAlphaComponent(0.68 * strength).cgColor
        ring.lineWidth = 1.2 + strength * 1.5
        ring.shadowColor = accent.cgColor
        ring.shadowOpacity = 0.46 * Float(strength)
        ring.shadowRadius = 8
        ring.shadowOffset = .zero
        ring.opacity = 0
        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.24, 0.88 + strength * 0.10, 1.32 + strength * 0.20]
        scale.keyTimes = [0, 0.42, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.82 * strength, 0.34 * strength, 0]
        fade.keyTimes = [0, 0.16, 0.54, 1]
        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.beginTime = CACurrentMediaTime() + delay
        group.duration = min(0.90, max(0.70, duration * 0.78))
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        ring.add(group, forKey: "emoji.ripple")
        addLayer(ring)
    }

    private func addSparkleGlints(
        center: CGPoint,
        accent: UIColor,
        duration: TimeInterval
    ) {
        let offsets: [CGPoint] = [
            CGPoint(x: -44, y: -34),
            CGPoint(x: 47, y: -24),
            CGPoint(x: -34, y: 39),
            CGPoint(x: 40, y: 35)
        ]
        for (index, offset) in offsets.enumerated() {
            let glint = CALayer()
            glint.bounds = CGRect(x: 0, y: 0, width: 32, height: 32)
            glint.position = CGPoint(
                x: center.x + offset.x,
                y: center.y + offset.y
            )
            glint.contents = StickerParticleArt.star
            glint.contentsGravity = .resizeAspect
            glint.compositingFilter = "screenBlendMode"
            glint.shadowColor = accent.cgColor
            glint.shadowOpacity = 0.86
            glint.shadowRadius = 7
            glint.shadowOffset = .zero
            glint.opacity = 0

            let scale = CAKeyframeAnimation(keyPath: "transform.scale")
            scale.values = [0.06, 0.38, 1.0, 0.40, 0.05]
            scale.keyTimes = [0, 0.18, 0.40, 0.68, 1]
            let rotate = CAKeyframeAnimation(keyPath: "transform.rotation.z")
            rotate.values = [-0.42, 0.08, 0.72]
            rotate.keyTimes = [0, 0.48, 1]
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0, 0.94, 0.68, 0]
            fade.keyTimes = [0, 0.08, 0.32, 0.64, 1]
            let group = CAAnimationGroup()
            group.animations = [scale, rotate, fade]
            group.beginTime = CACurrentMediaTime() + Double(index) * 0.055
            group.duration = min(0.86, max(0.68, duration * 0.74))
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            glint.add(group, forKey: "emoji.glint")
            addLayer(glint)
        }
    }

    private func addTrembleCrackles(
        center: CGPoint,
        accent: UIColor,
        duration: TimeInterval
    ) {
        let points: [CGPoint] = [
            CGPoint(x: -54, y: -42),
            CGPoint(x: 56, y: -30),
            CGPoint(x: 48, y: 44),
            CGPoint(x: -44, y: 46)
        ]
        for (index, offset) in points.enumerated() {
            let crackle = CAShapeLayer()
            crackle.bounds = CGRect(x: 0, y: 0, width: 54, height: 54)
            crackle.position = CGPoint(
                x: center.x + offset.x,
                y: center.y + offset.y
            )
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 6, y: 24))
            path.addLine(to: CGPoint(x: 18, y: 15))
            path.addLine(to: CGPoint(x: 25, y: 31))
            path.addLine(to: CGPoint(x: 40, y: 12))
            path.addLine(to: CGPoint(x: 49, y: 27))
            crackle.path = path.cgPath
            crackle.fillColor = UIColor.clear.cgColor
            crackle.strokeColor = (index.isMultiple(of: 2)
                ? UIColor.white.withAlphaComponent(0.94)
                : accent.withAlphaComponent(0.92)
            ).cgColor
            crackle.lineWidth = 1.8
            crackle.lineCap = .round
            crackle.lineJoin = .round
            crackle.shadowColor = accent.cgColor
            crackle.shadowOpacity = 0.88
            crackle.shadowRadius = 7
            crackle.shadowOffset = .zero
            crackle.opacity = 0

            let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
            draw.values = [0, 0.08, 0.94, 1, 0]
            draw.keyTimes = [0, 0.10, 0.36, 0.62, 1]
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0, 0.96, 0.64, 0]
            fade.keyTimes = [0, 0.08, 0.32, 0.64, 1]
            let group = CAAnimationGroup()
            group.animations = [draw, fade]
            group.beginTime = CACurrentMediaTime() + Double(index) * 0.045
            group.duration = min(0.52, max(0.40, duration * 0.48))
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            crackle.add(group, forKey: "emoji.crackle")
            addLayer(crackle)
        }
    }

    private func addFlipHalo(
        center: CGPoint,
        accent: UIColor,
        duration: TimeInterval
    ) {
        for index in 0..<2 {
            let halo = CAShapeLayer()
            halo.bounds = CGRect(x: 0, y: 0, width: 190, height: 116)
            halo.position = center
            halo.path = UIBezierPath(
                ovalIn: CGRect(x: 8, y: 8, width: 174, height: 100)
            ).cgPath
            halo.fillColor = UIColor.clear.cgColor
            halo.strokeColor = (index == 0
                ? accent.withAlphaComponent(0.62)
                : UIColor.white.withAlphaComponent(0.76)
            ).cgColor
            halo.lineWidth = index == 0 ? 3.2 : 1.2
            halo.lineDashPattern = index == 0 ? [18, 14] : [10, 14]
            halo.shadowColor = accent.cgColor
            halo.shadowOpacity = 0.64
            halo.shadowRadius = 8
            halo.shadowOffset = .zero
            halo.opacity = 0

            let scale = CAKeyframeAnimation(keyPath: "transform.scale.x")
            scale.values = [0.28, 0.72, 1.08, 0.92]
            scale.keyTimes = [0, 0.30, 0.68, 1]
            let rotate = CAKeyframeAnimation(keyPath: "transform.rotation.z")
            rotate.values = [index == 0 ? -0.22 : 0.18, 0.10, -0.04]
            rotate.keyTimes = [0, 0.56, 1]
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0, 0.88, 0.42, 0]
            fade.keyTimes = [0, 0.08, 0.28, 0.70, 1]
            let group = CAAnimationGroup()
            group.animations = [scale, rotate, fade]
            group.duration = min(1.00, max(0.76, duration * 0.90))
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            halo.add(group, forKey: "emoji.flip.halo.\(index)")
            addLayer(halo)
        }
    }

    private func addPulseEcho(
        center: CGPoint,
        accent: UIColor,
        duration: TimeInterval,
        strong: Bool
    ) {
        let alpha: CGFloat = strong ? 0.56 : 0.38
        for index in 0..<2 {
            let echo = CAShapeLayer()
            echo.bounds = CGRect(x: 0, y: 0, width: 164, height: 164)
            echo.position = center
            echo.path = UIBezierPath(
                ovalIn: CGRect(x: 8, y: 8, width: 148, height: 148)
            ).cgPath
            echo.fillColor = UIColor.clear.cgColor
            echo.strokeColor = accent
                .withAlphaComponent(alpha * (index == 0 ? 1 : 0.72)).cgColor
            echo.lineWidth = index == 0 ? (strong ? 2.8 : 2.0) : 1.2
            echo.shadowColor = accent.cgColor
            echo.shadowOpacity = strong ? 0.52 : 0.36
            echo.shadowRadius = 7
            echo.shadowOffset = .zero
            echo.opacity = 0

            let scale = CAKeyframeAnimation(keyPath: "transform.scale")
            scale.values = [0.46, 0.88, 1.10, 1.20]
            scale.keyTimes = [0, 0.28, 0.66, 1]
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0.86, 0.42, 0]
            fade.keyTimes = [0, 0.20, 0.62, 1]
            let group = CAAnimationGroup()
            group.animations = [scale, fade]
            group.beginTime = CACurrentMediaTime() + Double(index) * 0.17
            group.duration = min(0.96, max(0.72, duration * 0.76))
            group.timingFunction = CAMediaTimingFunction(name: .easeOut)
            group.fillMode = .both
            group.isRemovedOnCompletion = false
            echo.add(group, forKey: "emoji.pulse.echo.\(index)")
            addLayer(echo)
        }
    }

    private func addRadialRays(
        center: CGPoint,
        accent: UIColor,
        duration: TimeInterval,
        count: Int
    ) {
        let side: CGFloat = 170
        let rays = CAShapeLayer()
        rays.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        rays.position = center
        let middle = CGPoint(x: side / 2, y: side / 2)
        let path = UIBezierPath()
        for index in 0..<count {
            let angle = CGFloat(index) * .pi * 2 / CGFloat(count) - .pi / 2
            let inner = side * 0.19
            let outer = side * (index.isMultiple(of: 2) ? 0.46 : 0.38)
            path.move(to: CGPoint(
                x: middle.x + cos(angle) * inner,
                y: middle.y + sin(angle) * inner
            ))
            path.addLine(to: CGPoint(
                x: middle.x + cos(angle) * outer,
                y: middle.y + sin(angle) * outer
            ))
        }
        rays.path = path.cgPath
        rays.fillColor = UIColor.clear.cgColor
        rays.strokeColor = accent.withAlphaComponent(0.86).cgColor
        rays.lineWidth = 1.8
        rays.lineCap = .round
        rays.shadowColor = accent.cgColor
        rays.shadowOpacity = 0.82
        rays.shadowRadius = 7
        rays.shadowOffset = .zero
        rays.opacity = 0

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.34, 0.88, 1.26]
        scale.keyTimes = [0, 0.42, 1]
        let rotate = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        rotate.values = [-0.12, 0.06, 0.22]
        rotate.keyTimes = [0, 0.48, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.88, 0.48, 0]
        fade.keyTimes = [0, 0.16, 0.58, 1]
        let group = CAAnimationGroup()
        group.animations = [scale, rotate, fade]
        group.duration = min(0.94, max(0.70, duration * 0.78))
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        rays.add(group, forKey: "emoji.rays")
        addLayer(rays)
    }

    private func addHeartbreakGlyph(
        _ effect: StickerEmojiEffect,
        center: CGPoint,
        dx: CGFloat,
        dy: CGFloat,
        accent: UIColor
    ) {
        let side: CGFloat = 102
        let contents = StickerEmojiArt.image(
            for: effect.glyph,
            size: side
        ).cgImage
        let duration = effect.duration
        for isLeft in [true, false] {
            let half = CALayer()
            half.bounds = CGRect(x: 0, y: 0, width: side, height: side)
            half.position = center
            half.contents = contents
            half.contentsGravity = .resizeAspect
            half.shadowColor = accent.cgColor
            half.shadowOpacity = 0.24
            half.shadowRadius = 10
            half.shadowOffset = .zero

            let mask = CAShapeLayer()
            mask.frame = half.bounds
            mask.path = UIBezierPath(
                rect: CGRect(
                    x: isLeft ? CGFloat(0) : side / 2,
                    y: 0,
                    width: side / 2,
                    height: side
                )
            ).cgPath
            half.mask = mask

            let direction: CGFloat = isLeft ? -1 : 1
            let motion = CAKeyframeAnimation(keyPath: "transform")
            motion.values = [
                NSValue(caTransform3D: emojiTransform(
                    scale: 0.44,
                    x: dx,
                    y: dy,
                    rotation: -0.04 * direction,
                    pitch: -0.08 * direction,
                    flip: -0.14 * direction
                )),
                NSValue(caTransform3D: emojiTransform(
                    scale: 1.10,
                    x: dx * 0.50,
                    y: dy * 0.50 - 6,
                    rotation: 0.04 * direction,
                    pitch: 0.10 * direction,
                    flip: 0.16 * direction
                )),
                NSValue(caTransform3D: emojiTransform(
                    scale: 1.05,
                    x: dx * 0.20,
                    y: dy * 0.20 - 10,
                    rotation: -0.02 * direction,
                    pitch: -0.06 * direction,
                    flip: -0.12 * direction
                )),
                NSValue(caTransform3D: emojiTransform(
                    scale: 0.99,
                    x: direction * 18,
                    y: 10,
                    rotation: 0.18 * direction,
                    pitch: 0.18 * direction,
                    flip: 0.42 * direction
                )),
                NSValue(caTransform3D: emojiTransform(
                    scale: 0.88,
                    x: direction * 42,
                    y: 52,
                    rotation: 0.36 * direction,
                    pitch: 0.30 * direction,
                    flip: 0.72 * direction
                ))
            ]
            motion.keyTimes = [0, 0.24, 0.42, 0.64, 1]
            motion.duration = duration
            motion.timingFunctions = [
                CAMediaTimingFunction(name: .easeOut),
                CAMediaTimingFunction(name: .easeInEaseOut),
                CAMediaTimingFunction(name: .easeOut),
                CAMediaTimingFunction(name: .easeIn)
            ]
            motion.fillMode = .both
            motion.isRemovedOnCompletion = false
            half.add(motion, forKey: "heartbreak.motion")

            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 1, 0]
            fade.keyTimes = [0, 0.12, 0.76, 1]
            fade.duration = duration
            fade.fillMode = .both
            fade.isRemovedOnCompletion = false
            half.add(fade, forKey: "heartbreak.fade")
            addLayer(half)
        }

        let flash = CAShapeLayer()
        flash.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        flash.position = center
        let crack = UIBezierPath()
        crack.move(to: CGPoint(x: side * 0.52, y: side * 0.16))
        crack.addLine(to: CGPoint(x: side * 0.46, y: side * 0.34))
        crack.addLine(to: CGPoint(x: side * 0.56, y: side * 0.50))
        crack.addLine(to: CGPoint(x: side * 0.47, y: side * 0.66))
        crack.addLine(to: CGPoint(x: side * 0.52, y: side * 0.86))
        flash.path = crack.cgPath
        flash.fillColor = UIColor.clear.cgColor
        flash.strokeColor = UIColor.white.withAlphaComponent(0.94).cgColor
        flash.lineWidth = 2.0
        flash.lineCap = .round
        flash.lineJoin = .round
        flash.shadowColor = accent.cgColor
        flash.shadowOpacity = 0.95
        flash.shadowRadius = 10
        flash.shadowOffset = .zero
        flash.strokeStart = 0
        flash.strokeEnd = 0
        flash.opacity = 0

        let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
        draw.values = [0, 0, 0.92, 1, 1]
        draw.keyTimes = [0, 0.12, 0.30, 0.50, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0, 0.96, 0.82, 0]
        fade.keyTimes = [0, 0.12, 0.24, 0.56, 1]
        let group = CAAnimationGroup()
        group.animations = [draw, fade]
        group.duration = duration * 0.84
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        flash.add(group, forKey: "heartbreak.crack")
        addLayer(flash)
    }

    /// A restrained full-screen atmospheric response for every single emoji.
    /// It is one cached radial gradient layer, so the reaction reads across
    /// the whole chat without pushing the glyph into an exaggerated jump.
    private func addEmojiAmbientBloom(accent: UIColor,
                                     duration: TimeInterval) {
        let bloom = CAGradientLayer()
        bloom.type = .radial
        bloom.frame = bounds
        bloom.startPoint = CGPoint(x: 0.5, y: 0.5)
        bloom.endPoint = CGPoint(x: 1.0, y: 1.0)
        bloom.colors = [
            accent.withAlphaComponent(0.20).cgColor,
            accent.withAlphaComponent(0.07).cgColor,
            UIColor.clear.cgColor
        ]
        bloom.locations = [0, 0.42, 1]
        bloom.opacity = 0

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.24, 1.0, 1.32]
        scale.keyTimes = [0, 0.36, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.70, 0.30, 0]
        fade.keyTimes = [0, 0.16, 0.62, 1]
        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = duration * 0.96
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        bloom.add(group, forKey: "emoji.ambient.bloom")
        addLayer(bloom)
    }

    private func addColdHalo(center: CGPoint,
                             accent: UIColor,
                             duration: TimeInterval) {
        let side = min(186, max(140, bounds.width * 0.45))
        let halo = CAGradientLayer()
        halo.type = .radial
        halo.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        halo.position = center
        halo.startPoint = CGPoint(x: 0.5, y: 0.5)
        halo.endPoint = CGPoint(x: 1.0, y: 0.5)
        halo.colors = [
            UIColor.white.withAlphaComponent(0.34).cgColor,
            accent.withAlphaComponent(0.26).cgColor,
            accent.withAlphaComponent(0.08).cgColor,
            UIColor.clear.cgColor
        ]
        halo.locations = [0, 0.32, 0.68, 1]
        halo.opacity = 0

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.52, 1.06, 0.985, 1.035, 0.992, 1.018, 1.24]
        scale.keyTimes = [0, 0.24, 0.38, 0.50, 0.63, 0.76, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.78, 0.66, 0.72, 0.58, 0.64, 0.42, 0]
        fade.keyTimes = [0, 0.16, 0.29, 0.42, 0.55, 0.70, 0.84, 1]
        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = duration * 0.94
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        halo.add(group, forKey: "cold.halo")
        addLayer(halo)

        let frost = CAGradientLayer()
        frost.type = .radial
        frost.frame = bounds
        frost.startPoint = CGPoint(x: 0.5, y: 0.48)
        frost.endPoint = CGPoint(x: 1, y: 1)
        frost.colors = [
            UIColor.clear.cgColor,
            accent.withAlphaComponent(0.045).cgColor,
            accent.withAlphaComponent(0.15).cgColor,
            UIColor.white.withAlphaComponent(0.13).cgColor
        ]
        frost.locations = [0, 0.58, 0.84, 1]
        frost.opacity = 0
        let frostFade = CAKeyframeAnimation(keyPath: "opacity")
        frostFade.values = [
            0, 0.72, 0.46, 0.78, 0.40, 0.62, 0.34, 0
        ]
        frostFade.keyTimes = [0, 0.10, 0.22, 0.36, 0.51, 0.66, 0.82, 1]
        frostFade.duration = duration * 0.97
        frostFade.fillMode = .both
        frostFade.isRemovedOnCompletion = false
        frost.add(frostFade, forKey: "cold.frost.vignette")
        addLayer(frost)

        let shiver = CAKeyframeAnimation(keyPath: "transform.translation.x")
        shiver.values = [
            0, -2.2, 2.4, -3.1, 2.0, -2.6,
            2.9, -2.0, 2.3, -1.8, 1.4, -0.8, 0
        ]
        shiver.keyTimes = [
            0, 0.08, 0.16, 0.24, 0.32, 0.40,
            0.48, 0.56, 0.64, 0.72, 0.80, 0.90, 1
        ]
        shiver.duration = duration * 0.92
        shiver.fillMode = .both
        shiver.isRemovedOnCompletion = false
        layer.add(shiver, forKey: "cold.shiver.x")
    }

    private func addColdCrystals(center: CGPoint,
                                 accent: UIColor,
                                 duration: TimeInterval) {
        let side = min(184, max(146, bounds.width * 0.42))
        let crystals = CAShapeLayer()
        crystals.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        crystals.position = center
        let middle = CGPoint(x: side / 2, y: side / 2)
        let path = UIBezierPath()
        for index in 0..<6 {
            let angle = CGFloat(index) * .pi / 3 - .pi / 2
            let inner = side * 0.25
            let outer = side * 0.45
            let cosine = cos(angle)
            let sine = sin(angle)
            let tip = CGPoint(
                x: middle.x + cosine * outer,
                y: middle.y + sine * outer
            )
            path.move(to: CGPoint(
                x: middle.x + cosine * inner,
                y: middle.y + sine * inner
            ))
            path.addLine(to: tip)

            let branchBase = CGPoint(
                x: middle.x + cosine * side * 0.36,
                y: middle.y + sine * side * 0.36
            )
            for delta in [-CGFloat(0.66), CGFloat(0.66)] {
                let branchAngle = angle + delta
                path.move(to: branchBase)
                path.addLine(to: CGPoint(
                    x: branchBase.x + cos(branchAngle) * side * 0.075,
                    y: branchBase.y + sin(branchAngle) * side * 0.075
                ))
            }
        }
        crystals.path = path.cgPath
        crystals.fillColor = UIColor.clear.cgColor
        crystals.strokeColor = accent.withAlphaComponent(0.78).cgColor
        crystals.lineWidth = 1.7
        crystals.lineCap = .round
        crystals.lineJoin = .round
        crystals.opacity = 0
        crystals.shadowColor = accent.cgColor
        crystals.shadowOpacity = 0.66
        crystals.shadowRadius = 6
        crystals.shadowOffset = .zero

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.56, 1.05, 1.14]
        scale.keyTimes = [0, 0.44, 1]
        let spin = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        spin.values = [-0.12, 0.18, 0.28]
        spin.keyTimes = [0, 0.52, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.82, 0.58, 0]
        fade.keyTimes = [0, 0.18, 0.64, 1]
        let group = CAAnimationGroup()
        group.animations = [scale, spin, fade]
        group.duration = duration * 0.96
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        crystals.add(group, forKey: "cold.crystals")
        addLayer(crystals)
    }

    private func addSolarHalo(center: CGPoint,
                              accent: UIColor,
                              duration: TimeInterval) {
        let side = min(188, max(138, bounds.width * 0.46))
        let halo = CAGradientLayer()
        halo.type = .radial
        halo.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        halo.position = center
        halo.startPoint = CGPoint(x: 0.5, y: 0.5)
        halo.endPoint = CGPoint(x: 1.0, y: 0.5)
        halo.colors = [
            accent.withAlphaComponent(0.54).cgColor,
            accent.withAlphaComponent(0.18).cgColor,
            UIColor.clear.cgColor
        ]
        halo.locations = [0, 0.58, 1]
        halo.opacity = 0

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.42, 1.0, 1.26]
        scale.keyTimes = [0, 0.38, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.82, 0.44, 0]
        fade.keyTimes = [0, 0.16, 0.62, 1]
        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = duration * 0.90
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        halo.add(group, forKey: "solar.halo")
        addLayer(halo)
    }

    private func addLunarOrbit(center: CGPoint,
                               accent: UIColor,
                               duration: TimeInterval) {
        let side = min(188, max(150, bounds.width * 0.42))
        let orbit = CALayer()
        orbit.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        orbit.position = center
        orbit.transform = CATransform3DMakeScale(1.0, 0.68, 1.0)
        orbit.opacity = 0

        let orbitPath = UIBezierPath(
            ovalIn: orbit.bounds.insetBy(dx: 12, dy: 12)
        )
        let ring = CAShapeLayer()
        ring.frame = orbit.bounds
        ring.path = orbitPath.cgPath
        ring.fillColor = UIColor.clear.cgColor
        ring.strokeColor = accent.withAlphaComponent(0.46).cgColor
        ring.lineWidth = 1.5
        ring.strokeStart = 0
        ring.strokeEnd = 0
        let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
        draw.values = [0, 0.82, 1, 1]
        draw.keyTimes = [0, 0.44, 0.66, 1]
        draw.duration = duration
        draw.fillMode = .both
        draw.isRemovedOnCompletion = false
        ring.add(draw, forKey: "moon.orbit.draw")
        orbit.addSublayer(ring)

        let satellite = CALayer()
        let satelliteSide: CGFloat = 8
        satellite.bounds = CGRect(
            x: 0,
            y: 0,
            width: satelliteSide,
            height: satelliteSide
        )
        satellite.cornerRadius = satelliteSide / 2
        satellite.backgroundColor = UIColor.white.withAlphaComponent(0.96).cgColor
        satellite.shadowColor = accent.cgColor
        satellite.shadowOpacity = 0.92
        satellite.shadowRadius = 7
        satellite.shadowOffset = .zero
        satellite.position = CGPoint(
            x: orbit.bounds.midX + side / 2 - 12,
            y: orbit.bounds.midY
        )
        let travel = CAKeyframeAnimation(keyPath: "position")
        travel.path = orbitPath.cgPath
        travel.calculationMode = .paced
        travel.duration = duration * 0.90
        travel.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        travel.fillMode = .both
        travel.isRemovedOnCompletion = false
        satellite.add(travel, forKey: "moon.satellite")
        orbit.addSublayer(satellite)

        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.78, 0.62, 0]
        fade.keyTimes = [0, 0.18, 0.68, 1]
        fade.duration = duration
        fade.fillMode = .both
        fade.isRemovedOnCompletion = false
        orbit.add(fade, forKey: "moon.orbit.fade")
        addLayer(orbit)
    }

    private func addSolarRays(center: CGPoint,
                              accent: UIColor,
                              duration: TimeInterval) {
        let side = min(190, max(146, bounds.width * 0.44))
        let rays = CAShapeLayer()
        rays.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        rays.position = center
        let middle = CGPoint(x: side / 2, y: side / 2)
        let path = UIBezierPath()
        for index in 0..<12 {
            let angle = CGFloat(index) * .pi / 6 - .pi / 2
            let inner = side * 0.33
            let outer = side * (index.isMultiple(of: 2) ? 0.48 : 0.43)
            path.move(to: CGPoint(
                x: middle.x + cos(angle) * inner,
                y: middle.y + sin(angle) * inner
            ))
            path.addLine(to: CGPoint(
                x: middle.x + cos(angle) * outer,
                y: middle.y + sin(angle) * outer
            ))
        }
        rays.path = path.cgPath
        rays.fillColor = UIColor.clear.cgColor
        rays.strokeColor = accent.withAlphaComponent(0.80).cgColor
        rays.lineWidth = 2.1
        rays.lineCap = .round
        rays.opacity = 0
        rays.shadowColor = accent.cgColor
        rays.shadowOpacity = 0.64
        rays.shadowRadius = 6
        rays.shadowOffset = .zero

        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.42, 1.06, 1.20]
        scale.keyTimes = [0, 0.44, 1]
        let spin = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        spin.values = [-0.18, 0.24, 0.36]
        spin.keyTimes = [0, 0.56, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.90, 0.62, 0]
        fade.keyTimes = [0, 0.18, 0.62, 1]
        let group = CAAnimationGroup()
        group.animations = [scale, spin, fade]
        group.duration = duration * 0.88
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        rays.add(group, forKey: "solar.rays")
        addLayer(rays)
    }

    private func addSlashTrail(center: CGPoint,
                               accent: UIColor,
                               duration: TimeInterval) {
        let side: CGFloat = 164
        let trail = CAShapeLayer()
        trail.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        trail.position = center
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 25, y: 132))
        path.addQuadCurve(
            to: CGPoint(x: 138, y: 25),
            controlPoint: CGPoint(x: 72, y: 57)
        )
        trail.path = path.cgPath
        trail.fillColor = UIColor.clear.cgColor
        trail.strokeColor = accent.withAlphaComponent(0.95).cgColor
        trail.lineWidth = 2.8
        trail.lineCap = .round
        trail.shadowColor = accent.cgColor
        trail.shadowOpacity = 0.90
        trail.shadowRadius = 10
        trail.shadowOffset = .zero
        trail.strokeStart = 0
        trail.strokeEnd = 0
        trail.opacity = 0

        let draw = CAKeyframeAnimation(keyPath: "strokeEnd")
        draw.values = [0, 0.86, 1, 1]
        draw.keyTimes = [0, 0.42, 0.60, 1]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 0.96, 0.80, 0]
        fade.keyTimes = [0, 0.14, 0.54, 1]
        let group = CAAnimationGroup()
        group.animations = [draw, fade]
        group.duration = duration * 0.84
        group.fillMode = .both
        group.isRemovedOnCompletion = false
        trail.add(group, forKey: "slash.trail")
        addLayer(trail)
    }

    private func emojiMotionAnimation(
        _ motion: StickerEmojiEffect.Motion,
        duration: TimeInterval,
        dx: CGFloat,
        dy: CGFloat,
        center: CGPoint
    ) -> CAKeyframeAnimation {
        let animation = CAKeyframeAnimation(keyPath: "transform")
        switch motion {
        case .bounce:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.62, x: dx, y: dy + 6, pitch: 0.24)),
                NSValue(caTransform3D: emojiTransform(scale: 1.06, x: dx * 0.56, y: dy * 0.56 - 8, pitch: -0.18)),
                NSValue(caTransform3D: emojiTransform(scale: 0.99, x: dx * 0.18, y: dy * 0.18 - 13, pitch: 0.12, flip: 0.08)),
                NSValue(caTransform3D: emojiTransform(scale: 1.03, x: dx * 0.05, y: dy * 0.05 - 6, pitch: -0.05, flip: -0.04)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, y: 0))
            ]
            animation.keyTimes = [0, 0.22, 0.44, 0.68, 1]
        case .pulse:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.62, x: dx, y: dy + 3, pitch: -0.10)),
                NSValue(caTransform3D: emojiTransform(scale: 1.11, x: dx * 0.54, y: dy * 0.54 - 3, pitch: 0.10, flip: -0.10)),
                NSValue(caTransform3D: emojiTransform(scale: 0.97, x: dx * 0.20, y: dy * 0.20 - 1, pitch: -0.06, flip: 0.07)),
                NSValue(caTransform3D: emojiTransform(scale: 1.08, x: dx * 0.05, y: dy * 0.05 - 5, pitch: 0.05, flip: -0.04)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, y: 0))
            ]
            animation.keyTimes = [0, 0.22, 0.42, 0.66, 1]
        case .press:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.70, x: dx, y: dy - 2, pitch: 0.18)),
                NSValue(caTransform3D: emojiTransform(scale: 1.11, x: dx * 0.44, y: dy * 0.44 + 2, pitch: -0.22, flip: 0.16)),
                NSValue(caTransform3D: emojiTransform(scale: 0.95, x: dx * 0.14, y: dy * 0.14 - 2, pitch: 0.12, flip: -0.10)),
                NSValue(caTransform3D: emojiTransform(scale: 1.04, x: dx * 0.04, y: dy * 0.04 - 1, pitch: -0.05, flip: 0.04)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, y: 0))
            ]
            animation.keyTimes = [0, 0.30, 0.56, 0.78, 1]
        case .swing:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.64, x: dx, y: dy, rotation: -0.22, pitch: -0.18, flip: -0.16)),
                NSValue(caTransform3D: emojiTransform(scale: 1.06, x: dx * 0.44, y: dy * 0.44, rotation: 0.18, pitch: 0.14, flip: 0.23)),
                NSValue(caTransform3D: emojiTransform(scale: 0.99, x: dx * 0.14, y: dy * 0.14, rotation: -0.11, pitch: -0.08, flip: -0.14)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, x: dx * 0.04, y: dy * 0.04, rotation: 0.05, pitch: 0.03, flip: 0.06)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, rotation: 0))
            ]
            animation.keyTimes = [0, 0.24, 0.48, 0.74, 1]
        case .glide:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.64, x: dx, y: dy + 3, rotation: -0.12, pitch: 0.16, flip: -0.34)),
                NSValue(caTransform3D: emojiTransform(scale: 1.06, x: dx * 0.44 - 10, y: dy * 0.44 - 16, rotation: -0.06, pitch: -0.18, flip: 0.28)),
                NSValue(caTransform3D: emojiTransform(scale: 1.02, x: -dx * 0.16 - 8, y: -dy * 0.16 - 10, rotation: 0.05, pitch: 0.10, flip: -0.16)),
                NSValue(caTransform3D: emojiTransform(scale: 0.98, x: -dx * 0.28, y: -dy * 0.20, rotation: 0.03, pitch: -0.05, flip: 0.07)),
                NSValue(caTransform3D: emojiTransform(scale: 0.97, x: -dx * 0.22, y: -dy * 0.16, rotation: 0.01, pitch: 0.01, flip: 0.02))
            ]
            animation.keyTimes = [0, 0.22, 0.54, 0.82, 1]
        case .drift:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.64, x: dx, y: dy + 8, rotation: -0.08, pitch: 0.16, flip: -0.18)),
                NSValue(caTransform3D: emojiTransform(scale: 1.05, x: dx * 0.52, y: dy * 0.52 - 3, rotation: 0.06, pitch: -0.12, flip: 0.20)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, x: dx * 0.16, y: dy * 0.16 - 12, rotation: -0.03, pitch: 0.08, flip: -0.10)),
                NSValue(caTransform3D: emojiTransform(scale: 0.97, y: -18, pitch: -0.03, flip: 0.04))
            ]
            animation.keyTimes = [0, 0.26, 0.68, 1]
        case .drop:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.68, x: dx, y: dy - 5, pitch: -0.22)),
                NSValue(caTransform3D: emojiTransform(scale: 1.05, x: dx * 0.46, y: dy * 0.46 + 3, pitch: 0.20, flip: 0.12)),
                NSValue(caTransform3D: emojiTransform(scale: 0.99, x: dx * 0.12, y: dy * 0.12 - 2, pitch: -0.12, flip: -0.08)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, y: 0))
            ]
            animation.keyTimes = [0, 0.38, 0.64, 1]
        case .sparkle:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.60, x: dx, y: dy, rotation: -0.12, pitch: -0.16, flip: -0.36)),
                NSValue(caTransform3D: emojiTransform(scale: 1.08, x: dx * 0.46, y: dy * 0.46, rotation: 0.08, pitch: 0.12, flip: 0.44)),
                NSValue(caTransform3D: emojiTransform(scale: 0.98, x: dx * 0.14, y: dy * 0.14, rotation: 0.13, pitch: -0.08, flip: -0.20)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, rotation: 0))
            ]
            animation.keyTimes = [0, 0.26, 0.58, 1]
        case .flip:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.60, x: dx, y: dy, pitch: 0.14, flip: -0.20)),
                NSValue(caTransform3D: emojiTransform(scale: 1.08, x: dx * 0.42, y: dy * 0.42 - 6, pitch: -0.18, flip: 1.72)),
                NSValue(caTransform3D: emojiTransform(scale: 0.96, x: dx * 0.12, y: dy * 0.12 - 3, pitch: 0.12, flip: 3.58)),
                NSValue(caTransform3D: emojiTransform(scale: 1.02, x: dx * 0.04, y: dy * 0.04 - 1, pitch: -0.05, flip: 5.28)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, flip: .pi * 2))
            ]
            animation.keyTimes = [0, 0.24, 0.52, 0.78, 1]
        case .spin:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.58, x: dx, y: dy, rotation: -0.72, pitch: 0.20, flip: -0.22)),
                NSValue(caTransform3D: emojiTransform(scale: 1.07, x: dx * 0.44, y: dy * 0.44 - 4, rotation: 1.24, pitch: -0.16, flip: 0.24)),
                NSValue(caTransform3D: emojiTransform(scale: 0.99, x: dx * 0.12, y: dy * 0.12 - 5, rotation: 4.10, pitch: 0.14, flip: -0.16)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, x: 0, y: -3, rotation: .pi * 2, pitch: -0.04, flip: 0.05))
            ]
            animation.keyTimes = [0, 0.32, 0.76, 1]
        case .tremble:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.64, x: dx - 5, y: dy, rotation: -0.075, pitch: -0.10, flip: -0.08)),
                NSValue(caTransform3D: emojiTransform(scale: 1.07, x: dx * 0.44 + 13, y: dy * 0.44 - 3, rotation: 0.115, pitch: 0.12, flip: 0.10)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, x: dx * 0.18 - 12, y: dy * 0.18, rotation: -0.105, pitch: -0.12, flip: -0.09)),
                NSValue(caTransform3D: emojiTransform(scale: 1.03, x: 8, y: -4, rotation: 0.08, pitch: 0.09, flip: 0.07)),
                NSValue(caTransform3D: emojiTransform(scale: 0.99, x: -6, y: 3, rotation: -0.05, pitch: -0.06, flip: -0.04)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, y: 0, rotation: 0))
            ]
            animation.keyTimes = [0, 0.20, 0.42, 0.62, 0.80, 1]
        case .sink:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.64, x: dx, y: dy - 4, rotation: -0.05, pitch: -0.24)),
                NSValue(caTransform3D: emojiTransform(scale: 1.04, x: dx * 0.46, y: dy * 0.46 - 1, rotation: -0.05, pitch: 0.14, flip: -0.16)),
                NSValue(caTransform3D: emojiTransform(scale: 0.98, x: dx * 0.14, y: dy * 0.14 + 8, rotation: 0.04, pitch: 0.34, flip: -0.28)),
                NSValue(caTransform3D: emojiTransform(scale: 0.92, x: 0, y: 46, rotation: 0.07, pitch: 0.48, flip: -0.36))
            ]
            animation.keyTimes = [0, 0.28, 0.64, 1]
        case .pop:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.34, x: dx, y: dy, pitch: -0.14)),
                NSValue(caTransform3D: emojiTransform(scale: 1.18, x: dx * 0.46, y: dy * 0.46 - 8, rotation: 0.06, pitch: 0.16, flip: 0.18)),
                NSValue(caTransform3D: emojiTransform(scale: 0.93, x: dx * 0.18, y: dy * 0.18 - 4, rotation: -0.05, pitch: -0.12, flip: -0.14)),
                NSValue(caTransform3D: emojiTransform(scale: 1.07, x: dx * 0.05, y: dy * 0.05 - 6, rotation: 0.02, pitch: 0.05, flip: 0.06)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, y: -3, rotation: 0))
            ]
            animation.keyTimes = [0, 0.28, 0.52, 0.76, 1]
        case .lunar:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.62, x: dx, y: dy + 6, rotation: -0.28, pitch: -0.18, flip: -0.28)),
                NSValue(caTransform3D: emojiTransform(scale: 1.05, x: dx * 0.52, y: dy * 0.52 - 4, rotation: 0.12, pitch: 0.14, flip: 0.34)),
                NSValue(caTransform3D: emojiTransform(scale: 0.99, x: dx * 0.16, y: dy * 0.16 - 12, rotation: -0.06, pitch: -0.10, flip: -0.20)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, x: dx * 0.05, y: dy * 0.05 - 16, rotation: 0.03, pitch: 0.06, flip: 0.12)),
                NSValue(caTransform3D: emojiTransform(scale: 0.98, y: -20, rotation: 0, pitch: -0.02, flip: -0.04))
            ]
            animation.keyTimes = [0, 0.24, 0.52, 0.76, 1]
        case .solar:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.58, x: dx, y: dy, rotation: -0.30, pitch: -0.16, flip: -0.30)),
                NSValue(caTransform3D: emojiTransform(scale: 1.08, x: dx * 0.50, y: dy * 0.50 - 4, rotation: 0.10, pitch: 0.16, flip: 0.30)),
                NSValue(caTransform3D: emojiTransform(scale: 0.98, x: dx * 0.16, y: dy * 0.16 - 9, rotation: 0.20, pitch: -0.12, flip: -0.16)),
                NSValue(caTransform3D: emojiTransform(scale: 1.04, x: dx * 0.05, y: dy * 0.05 - 11, rotation: 0.10, pitch: 0.06, flip: 0.08)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, rotation: 0))
            ]
            animation.keyTimes = [0, 0.24, 0.52, 0.74, 1]
        case .slash:
            let startX = min(38 - center.x, -bounds.width * 0.38)
            let startY = min(
                bounds.height * 0.18 - center.y,
                -bounds.height * 0.24
            )
            let endX = max(
                bounds.width - 38 - center.x,
                bounds.width * 0.38
            )
            let endY = max(
                bounds.height * 0.82 - center.y,
                bounds.height * 0.24
            )
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.28, x: startX, y: startY, rotation: -1.16, pitch: -0.34, flip: -0.46)),
                NSValue(caTransform3D: emojiTransform(scale: 0.72, x: startX * 0.38, y: startY * 0.34, rotation: -0.58, pitch: 0.24, flip: 0.38)),
                NSValue(caTransform3D: emojiTransform(scale: 1.10, x: -endX * 0.08, y: -endY * 0.08, rotation: 0.20, pitch: -0.18, flip: -0.24)),
                NSValue(caTransform3D: emojiTransform(scale: 0.98, x: endX * 0.62, y: endY * 0.58, rotation: -0.05, pitch: 0.12, flip: 0.16)),
                NSValue(caTransform3D: emojiTransform(scale: 0.84, x: endX, y: endY, rotation: 0.22, pitch: -0.06, flip: -0.08))
            ]
            animation.keyTimes = [0, 0.16, 0.44, 0.74, 1]
        case .lightning:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.34, x: dx, y: dy, pitch: 0.26)),
                NSValue(caTransform3D: emojiTransform(scale: 1.04, x: dx * 0.42, y: dy * 0.42 - 8, rotation: -0.10, pitch: -0.22, flip: 0.18)),
                NSValue(caTransform3D: emojiTransform(scale: 1.18, x: -4, y: -8, rotation: 0.12, pitch: 0.20, flip: -0.24)),
                NSValue(caTransform3D: emojiTransform(scale: 0.97, x: 5, y: -3, rotation: -0.10, pitch: -0.14, flip: 0.18)),
                NSValue(caTransform3D: emojiTransform(scale: 1.05, x: -3, y: -5, rotation: 0.05, pitch: 0.08, flip: -0.10)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, rotation: 0))
            ]
            animation.keyTimes = [0, 0.18, 0.34, 0.54, 0.78, 1]
        case .heartbreak:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.62, x: dx, y: dy)),
                NSValue(caTransform3D: emojiTransform(scale: 1.06, x: dx * 0.50, y: dy * 0.50 - 4)),
                NSValue(caTransform3D: emojiTransform(scale: 1.02, x: dx * 0.20, y: dy * 0.20 - 6)),
                NSValue(caTransform3D: emojiTransform(scale: 0.98, y: 8, rotation: 0.08)),
                NSValue(caTransform3D: emojiTransform(scale: 0.90, y: 46, rotation: 0.20))
            ]
            animation.keyTimes = [0, 0.24, 0.42, 0.64, 1]
        case .cold:
            animation.values = [
                NSValue(caTransform3D: emojiTransform(scale: 0.62, x: dx, y: dy, rotation: -0.08, pitch: -0.12, flip: -0.10)),
                NSValue(caTransform3D: emojiTransform(scale: 1.05, x: dx * 0.50, y: dy * 0.50 - 3, rotation: 0.085, pitch: 0.12, flip: 0.10)),
                NSValue(caTransform3D: emojiTransform(scale: 1.02, x: -4.8, y: -1.8, rotation: -0.045, pitch: -0.06, flip: -0.04)),
                NSValue(caTransform3D: emojiTransform(scale: 0.985, x: 4.4, y: -3.2, rotation: 0.040, pitch: 0.05, flip: 0.04)),
                NSValue(caTransform3D: emojiTransform(scale: 1.018, x: -5.6, y: -1.0, rotation: -0.050, pitch: -0.05, flip: -0.045)),
                NSValue(caTransform3D: emojiTransform(scale: 0.982, x: 5.0, y: -3.8, rotation: 0.046, pitch: 0.06, flip: 0.05)),
                NSValue(caTransform3D: emojiTransform(scale: 1.012, x: -3.8, y: -1.4, rotation: -0.035, pitch: -0.04, flip: -0.03)),
                NSValue(caTransform3D: emojiTransform(scale: 0.990, x: 3.5, y: -2.8, rotation: 0.030, pitch: 0.035, flip: 0.025)),
                NSValue(caTransform3D: emojiTransform(scale: 1.0, x: -1.8, y: -5, rotation: -0.015, pitch: -0.02, flip: -0.01)),
                NSValue(caTransform3D: emojiTransform(scale: 0.985, y: -9, rotation: 0, pitch: -0.02, flip: -0.01))
            ]
            animation.keyTimes = [
                0, 0.16, 0.25, 0.34, 0.43, 0.52,
                0.61, 0.70, 0.80, 0.90, 1
            ]
        }
        animation.duration = duration
        let easing: [CAMediaTimingFunctionName] = [
            .easeOut,
            .easeInEaseOut,
            .easeInEaseOut,
            .easeOut,
            .easeInEaseOut
        ]
        let segmentCount = max(0, (animation.values?.count ?? 1) - 1)
        animation.timingFunctions = (0..<segmentCount).map { index in
            CAMediaTimingFunction(
                name: easing[min(index, easing.count - 1)]
            )
        }
        return animation
    }

    private func emojiTransform(
        scale: CGFloat,
        x: CGFloat = 0,
        y: CGFloat = 0,
        rotation: CGFloat = 0,
        pitch: CGFloat = 0,
        flip: CGFloat = 0
    ) -> CATransform3D {
        var transform = CATransform3DIdentity
        transform.m34 = -1 / 680
        transform = CATransform3DTranslate(transform, x, y, 0)
        transform = CATransform3DRotate(transform, rotation, 0, 0, 1)
        if pitch != 0 {
            transform = CATransform3DRotate(transform, pitch, 1, 0, 0)
        }
        if flip != 0 {
            transform = CATransform3DRotate(transform, flip, 0, 1, 0)
        }
        return CATransform3DScale(transform, scale, scale, 1)
    }
}

private enum StickerEmojiArt {
    static func image(for glyph: String, size: CGFloat) -> UIImage {
        XingyanEmojiArtwork.image(for: glyph, size: size)
    }
}
