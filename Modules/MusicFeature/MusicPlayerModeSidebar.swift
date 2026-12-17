import SwiftUI

struct MusicListeningMode: Identifiable, Equatable {
    let id: String
    let title: String
    let symbol: String
    let tint: Color

    var baseMode: CopyMode {
        if Self.freshModes.contains(id) { return .fresh }
        if Self.familiarModes.contains(id) { return .familiar }
        return .standard
    }

    var seed: Int {
        id.utf8.reduce(2_166_136_261) { value, byte in
            (value ^ Int(byte)) &* 16_777_619
        } & 0x7fff_ffff
    }

    var freshnessBoost: Int { 8 + seed % 30 }
    var familiarityBoost: Int { 6 + (seed / 7) % 28 }
    var explorationBoost: Int { 5 + (seed / 31) % 24 }

    var categoryHints: Set<String> {
        switch id {
        case "cantonese", "chinese", "guofeng":
            return [Tr("华语"), Tr("粤语"), Tr("国风")]
        case "japanese": return [Tr("日语"), Tr("J-Pop")]
        case "kpop": return [Tr("韩语"), Tr("K-Pop")]
        case "western": return [Tr("欧美")]
        case "jazz": return [Tr("爵士"), Tr("Jazz")]
        case "piano": return [Tr("钢琴"), Tr("纯音乐")]
        case "guitar": return [Tr("吉他"), Tr("民谣")]
        case "classical": return [Tr("古典"), Tr("纯音乐")]
        case "light-music", "reading", "study", "meditation", "sleep",
             "focus", "white-noise", "yoga", "bedtime-story":
            return [Tr("纯音乐")]
        case "rnb": return [Tr("R&B"), Tr("灵魂乐")]
        case "hiphop", "rap": return [Tr("说唱"), Tr("嘻哈")]
        case "rock": return [Tr("摇滚")]
        case "folk": return [Tr("民谣")]
        case "edm", "dj", "party", "game-score", "gaming":
            return [Tr("电子"), Tr("电音")]
        default: return []
        }
    }

    private var affinityTerms: [String] {
        switch id {
        case "happy-day", "happy-time", "happy-commute":
            return ["happy", "joy", "sunshine", "smile",
                    "快乐", "开心", "阳光", "甜"]
        case "chill", "lazy-afternoon", "cafe", "weekend":
            return ["chill", "relax", "acoustic", "cafe", "weekend",
                    "放松", "慵懒", "午后", "咖啡", "周末"]
        case "night", "night-road", "late-emo", "star-voyage":
            return ["night", "moon", "midnight", "space", "star",
                    "夜", "月", "深夜", "星空", "孤独"]
        case "healing":
            return ["heal", "hope", "light", "warm",
                    "治愈", "希望", "温暖", "光"]
        case "bar":
            return ["bar", "wine", "lounge", "jazz",
                    "小酒馆", "酒", "爵士"]
        case "dj", "edm", "party":
            return ["dance", "club", "remix", "party", "edm",
                    "舞", "派对", "电音"]
        case "sleep", "bedtime-story", "white-noise":
            return ["sleep", "dream", "ambient", "noise",
                    "眠", "梦", "白噪", "安静"]
        case "shower":
            return ["pop", "fresh", "bright", "轻快", "流行"]
        case "cantonese":
            return ["粤语", "cantonese", "广东"]
        case "commute", "drive", "running":
            return ["road", "drive", "journey", "run", "traffic",
                    "通勤", "驾驶", "公路", "跑"]
        case "heartbreak":
            return ["heartbreak", "lonely", "tears", "break",
                    "失恋", "心碎", "泪", "孤独"]
        case "workout", "fitness":
            return ["workout", "power", "energy", "run", "fitness",
                    "运动", "健身", "燃", "力量"]
        case "focus", "study", "reading":
            return ["focus", "study", "read", "instrumental",
                    "专注", "学习", "阅读", "纯音乐"]
        case "rain", "rain-window":
            return ["rain", "storm", "window", "雨", "窗"]
        case "seaside":
            return ["sea", "ocean", "wave", "beach", "海", "浪"]
        case "walk":
            return ["walk", "stroll", "散步", "步行"]
        case "gaming", "game-score":
            return ["game", "battle", "level", "游戏", "战斗", "关卡"]
        case "guofeng", "chinese":
            return ["国风", "古风", "华语", "中国", "民乐"]
        case "oldies", "golden-oldies":
            return ["old", "classic", "memories", "怀旧", "老歌", "经典"]
        case "romance":
            return ["love", "romance", "heart", "爱", "浪漫", "心动"]
        case "alone":
            return ["alone", "solo", "quiet", "独处", "一个人", "安静"]
        case "morning":
            return ["morning", "sunrise", "dawn", "清晨", "日出"]
        case "sunset":
            return ["sunset", "dusk", "evening", "日落", "黄昏"]
        case "yoga", "meditation":
            return ["yoga", "meditate", "calm", "breath", "瑜伽", "冥想"]
        case "piano":
            return ["piano", "keys", "钢琴"]
        case "guitar":
            return ["guitar", "acoustic", "吉他"]
        case "jazz":
            return ["jazz", "sax", "lounge", "爵士"]
        case "rnb":
            return ["r&b", "rnb", "soul", "灵魂乐"]
        case "hiphop", "rap":
            return ["hiphop", "hip-hop", "rap", "说唱", "嘻哈"]
        case "rock":
            return ["rock", "band", "guitar", "摇滚"]
        case "folk":
            return ["folk", "acoustic", "民谣"]
        case "classical":
            return ["classical", "orchestra", "sonata", "古典", "交响"]
        case "light-music":
            return ["light", "ambient", "instrumental", "轻音乐", "纯音乐"]
        case "kpop":
            return ["k-pop", "kpop", "韩语", "韩国"]
        case "japanese":
            return ["j-pop", "japanese", "anime", "日语", "日本"]
        case "western":
            return ["pop", "english", "western", "欧美"]
        case "soundtrack":
            return ["soundtrack", "ost", "film", "cinema", "原声", "影视"]
        default:
            return []
        }
    }

    func affinity(for track: MusicTrack) -> Int {
        let text = [
            track.title,
            track.artistText,
            track.category ?? "",
            track.lyrics ?? ""
        ].joined(separator: " ").lowercased()
        var score = categoryHints.contains(track.displayCategory) ? 900 : 0
        for term in affinityTerms {
            if text.contains(term.lowercased()) { score += 150 }
        }
        return min(score, 1_800)
    }

    private static let freshModes: Set<String> = [
        "happy-day", "happy-time", "party", "dj", "edm", "workout",
        "running", "fitness", "gaming", "kpop", "happy-commute"
    ]
    private static let familiarModes: Set<String> = [
        "night", "healing", "sleep", "heartbreak", "reading",
        "meditation", "bedtime-story", "light-music", "late-emo",
        "oldies", "golden-oldies"
    ]
}

enum MusicListeningModes {
    static let all: [MusicListeningMode] = [
        mode("happy-day", "快乐一天", "sun.max.fill", 0xFFD56A),
        mode("chill", "Chill 放松", "wind", 0x78D7C0),
        mode("happy-time", "快乐时光", "party.popper.fill", 0xFF9A62),
        mode("night", "夜晚", "moon.fill", 0x9A8CFF),
        mode("healing", "治愈", "heart.fill", 0x7BE3C5),
        mode("bar", "小酒馆", "wineglass.fill", 0xE7A56D),
        mode("dj", "DJ 模式", "waveform.path.ecg", 0x67D8FF),
        mode("sleep", "助眠模式", "moon.stars.fill", 0xB5A8FF),
        mode("shower", "洗澡热听", "shower.fill", 0x79C9FF),
        mode("edm", "电音", "bolt.fill", 0x73EAFF),
        mode("cantonese", "粤语", "globe.asia.australia.fill", 0xFFB477),
        mode("commute", "通勤爱听", "tram.fill", 0x6DB8FF),
        mode("heartbreak", "失恋心碎", "heart.slash.fill", 0xFF7C8D),
        mode("drive", "驾驶模式", "car.fill", 0xFFC66D),
        mode("workout", "运动节拍", "figure.run", 0xFF8F6A),
        mode("focus", "专注工作", "scope", 0x8BC8FF),
        mode("lazy-afternoon", "慵懒午后", "sofa.fill", 0xE6C57A),
        mode("cafe", "咖啡馆", "cup.and.saucer.fill", 0xC6A47A),
        mode("rain", "下雨天", "cloud.rain.fill", 0x78C8FF),
        mode("seaside", "海边", "sailboat.fill", 0x62D7E8),
        mode("walk", "散步", "figure.walk", 0x8BD49A),
        mode("reading", "阅读", "book.fill", 0xE0C28B),
        mode("party", "派对", "sparkles", 0xFF7EAA),
        mode("gaming", "游戏", "gamecontroller.fill", 0xA28CFF),
        mode("guofeng", "国风", "scroll.fill", 0xE7B57B),
        mode("oldies", "怀旧老歌", "clock.arrow.circlepath", 0xD5B38A),
        mode("romance", "浪漫情歌", "heart.circle.fill", 0xFF8FA5),
        mode("alone", "独处", "person.fill", 0x9AB7AA),
        mode("weekend", "周末", "calendar", 0x9FE0B8),
        mode("morning", "清晨", "sunrise.fill", 0xFFD98A),
        mode("sunset", "日落", "sunset.fill", 0xFFA46F),
        mode("night-road", "夜晚公路", "road.lanes", 0x7CA8FF),
        mode("running", "跑步", "figure.run.circle.fill", 0xFF9A6A),
        mode("fitness", "健身", "dumbbell.fill", 0xFF7A73),
        mode("yoga", "瑜伽", "figure.yoga", 0x9DE0D1),
        mode("meditation", "冥想", "brain.head.profile", 0x8FC7BC),
        mode("bedtime-story", "睡前故事", "book.closed.fill", 0xA6A0E8),
        mode("white-noise", "白噪音", "speaker.wave.3.fill", 0x9BC6D9),
        mode("piano", "钢琴", "pianokeys", 0xB8BDFF),
        mode("guitar", "吉他", "guitars.fill", 0xD8AA75),
        mode("jazz", "爵士", "music.quarternote.3", 0xC69A75),
        mode("rnb", "R&B", "waveform", 0xB78BFF),
        mode("hiphop", "嘻哈", "mic.fill", 0xFFB35F),
        mode("rap", "说唱", "mic.circle.fill", 0xFF8B63),
        mode("rock", "摇滚", "guitars.fill", 0xFF7070),
        mode("folk", "民谣", "leaf.fill", 0xA6C98E),
        mode("classical", "古典", "building.columns.fill", 0xE0C98B),
        mode("light-music", "轻音乐", "headphones", 0x8ED8C7),
        mode("kpop", "K-pop", "sparkle", 0xFF83B6),
        mode("japanese", "日语", "character.book.closed.fill", 0x93D6FF),
        mode("western", "欧美", "globe.americas.fill", 0x8DA8FF),
        mode("chinese", "华语", "music.note.list", 0xFFA38F),
        mode("golden-oldies", "怀旧金曲", "star.fill", 0xE6C678),
        mode("soundtrack", "影视原声", "film.fill", 0x9CA8FF),
        mode("game-score", "游戏配乐", "gamecontroller.fill", 0x72C8FF),
        mode("study", "学习专注", "graduationcap.fill", 0x86CFA8),
        mode("late-emo", "深夜 EMO", "cloud.moon.fill", 0xA493FF),
        mode("happy-commute", "快乐通勤", "face.smiling.fill", 0xFFC95E),
        mode("rain-window", "雨天车窗", "drop.fill", 0x78B8D9),
        mode("star-voyage", "星空漫游", "sparkles", 0xB69CFF),
    ]

    static func savedID() -> String {
        UserDefaults.standard.string(forKey: "music.feature.listeningMode")
            ?? all[0].id
    }

    static func save(_ id: String) {
        UserDefaults.standard.set(id, forKey: "music.feature.listeningMode")
    }

    private static func mode(
        _ id: String,
        _ title: String,
        _ symbol: String,
        _ hex: UInt32
    ) -> MusicListeningMode {
        MusicListeningMode(
            id: id,
            title: title,
            symbol: symbol,
            tint: Color(hex: hex)
        )
    }
}

struct MusicPlayerModeSidebar: View {
    let primary: Color
    let secondary: Color
    let trackTitle: String
    let trackArtist: String
    let playing: Bool
    @Binding var selectedModeID: String
    let onSelect: (MusicListeningMode) -> Void
    let onClose: () -> Void
    @Environment(\.colorScheme) private var scheme

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: 7),
        count: 3
    )

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: scheme == .dark ? 0x111815 : 0xECEFEA),
                    Color(hex: scheme == .dark ? 0x0B100E : 0xE4E8E2),
                    Color(hex: scheme == .dark ? 0x080B09 : 0xDDE2DC)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            NativeMediaGlassSurface(
                shape: AnyShape(Rectangle()),
                interactive: false,
                showsEdge: false
            )

            RadialGradient(
                colors: [
                    primary.opacity(scheme == .dark ? 0.16 : 0.12),
                    .clear
                ],
                center: .topLeading,
                startRadius: 2,
                endRadius: 380
            )

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .center, spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Tr("听歌模式"))
                                .font(.system(size: 21, weight: .semibold))
                                .foregroundStyle(primaryInk)
                                .tracking(-0.24)
                            Text(Tr("选择此刻的声音"))
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(secondaryInk)
                        }
                        Spacer()
                        Button(action: onClose) {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(secondaryInk)
                                .frame(width: 34, height: 34)
                                .background(
                                    closeFill,
                                    in: Circle()
                                )
                                .overlay {
                                    Circle()
                                        .stroke(hairline, lineWidth: 0.7)
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Tr("关闭"))
                    }

                    HStack(spacing: 11) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            primary.opacity(0.92),
                                            secondary.opacity(0.78)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                            Image(systemName: "waveform")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.94))
                        }
                        .frame(width: 42, height: 42)
                        .overlay {
                            Circle()
                                .stroke(Color.white.opacity(0.18), lineWidth: 0.7)
                        }
                        .shadow(color: primary.opacity(0.22), radius: 12, y: 4)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(Tr("此刻适合听什么？"))
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(primaryInk)
                            Text(Tr("根据心情与场景，实时调整推荐"))
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(secondaryInk)
                        }
                        Spacer(minLength: 0)
                        Text(Tr("实时"))
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(primary.opacity(0.88))
                            .padding(.horizontal, 8)
                            .frame(height: 22)
                            .background(
                                primary.opacity(0.10),
                                in: Capsule(style: .continuous)
                            )
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 12)
                    .background(
                        LinearGradient(
                            colors: [
                                primary.opacity(scheme == .dark ? 0.14 : 0.10),
                                surfaceFill
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(hairline, lineWidth: 0.7)
                    }

                    HStack(alignment: .firstTextBaseline) {
                        Text(Tr("所有模式"))
                            .font(.system(size: 10.5, weight: .semibold))
                            .tracking(0.72)
                            .foregroundStyle(secondaryInk)
                        Spacer()
                        Text("\(MusicListeningModes.all.count)")
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(secondaryInk.opacity(0.72))
                    }
                    .padding(.top, 2)

                    LazyVGrid(columns: columns, spacing: 7) {
                        ForEach(MusicListeningModes.all) { item in
                            modeTile(item)
                        }
                    }

                    HStack(spacing: 10) {
                        Image(systemName: "moon.stars.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(primary.opacity(0.92))
                            .frame(width: 40, height: 40)
                            .background(
                                primary.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Tr("正在播放"))
                                .font(.system(size: 9.5, weight: .semibold))
                                .tracking(0.7)
                                .foregroundStyle(secondaryInk)
                            Text(trackArtist.isEmpty ? trackTitle : "\(trackTitle) · \(trackArtist)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(primaryInk)
                                .lineLimit(1)
                        }
                        Spacer()
                        Image(systemName: playing ? "waveform" : "pause.fill")
                            .foregroundStyle(primary.opacity(0.9))
                    }
                    .padding(12)
                    .background(
                        surfaceFill,
                        in: RoundedRectangle(cornerRadius: 17, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .stroke(hairline, lineWidth: 0.7)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, max(12, L.safeTop + 8))
                .padding(.bottom, max(24, L.safeBottom + 18))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(hairline)
                .frame(width: 0.7)
        }
        .shadow(color: .black.opacity(0.38), radius: 30, x: 10)
    }

    private var primaryInk: Color {
        scheme == .dark ? Color(hex: 0xF2F5F3) : Color(hex: 0x171B18)
    }

    private var secondaryInk: Color {
        scheme == .dark
            ? Color(hex: 0x98A49D)
            : Color(hex: 0x687069)
    }

    private var surfaceFill: Color {
        scheme == .dark ? Color.white.opacity(0.045) : Color.white.opacity(0.48)
    }

    private var closeFill: Color {
        scheme == .dark ? Color.white.opacity(0.06) : Color.white.opacity(0.52)
    }

    private var hairline: Color {
        scheme == .dark ? Color.white.opacity(0.09) : Color.black.opacity(0.07)
    }

    private func modeTile(_ item: MusicListeningMode) -> some View {
        let selected = item.id == selectedModeID
        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            selectedModeID = item.id
            MusicListeningModes.save(item.id)
            onSelect(item)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) {
                    Image(systemName: item.symbol)
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.97))
                        .frame(width: 30, height: 30)
                        .background(
                            item.tint.opacity(selected ? 0.36 : 0.20),
                            in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(Color.white.opacity(0.12), lineWidth: 0.6)
                        }
                    Spacer(minLength: 2)
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(item.tint)
                            .frame(width: 17, height: 17)
                            .background(
                                item.tint.opacity(0.14),
                                in: Circle()
                            )
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                Text(Tr(item.title))
                    .font(.system(size: 9.2, weight: .semibold))
                    .foregroundStyle(primaryInk.opacity(selected ? 0.96 : 0.84))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity, minHeight: 61, alignment: .leading)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                LinearGradient(
                    colors: selected
                        ? [item.tint.opacity(0.23), item.tint.opacity(0.065)]
                        : [surfaceFill, surfaceFill.opacity(0.62)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        selected
                            ? item.tint.opacity(0.46)
                            : hairline,
                        lineWidth: 0.7
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(MusicSidebarTileStyle())
        .accessibilityLabel(Tr(item.title))
        .accessibilityValue(selected ? Tr("已选择") : "")
    }
}

private struct MusicSidebarTileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.965 : 1)
            .opacity(configuration.isPressed ? 0.84 : 1)
            .animation(
                .spring(response: 0.24, dampingFraction: 0.82),
                value: configuration.isPressed
            )
    }
}
