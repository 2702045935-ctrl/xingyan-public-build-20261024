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

private struct MusicSidebarSection: Identifiable {
    let id: String
    let title: String
    let modeIDs: [String]
}

struct MusicPlayerModeSidebar: View {
    let primary: Color
    let secondary: Color
    let highlight: Color
    let trackCover: String
    let trackTitle: String
    let trackArtist: String
    let playing: Bool
    @Binding var selectedModeID: String
    let onSelect: (MusicListeningMode) -> Void
    let onClose: () -> Void

    @Environment(\.colorScheme) private var scheme

    private static let catalog = Dictionary(
        uniqueKeysWithValues: MusicListeningModes.all.map { ($0.id, $0) }
    )

    private static let featuredIDs = [
        "night", "focus", "drive", "seaside", "workout"
    ]

    private static let sectionSpecs: [MusicSidebarSection] = [
        MusicSidebarSection(
            id: "mood",
            title: "心情",
            modeIDs: [
                "happy-day", "happy-time", "chill", "healing",
                "heartbreak", "romance", "alone", "weekend",
                "party", "oldies", "golden-oldies", "late-emo",
                "happy-commute"
            ]
        ),
        MusicSidebarSection(
            id: "scene",
            title: "场景",
            modeIDs: [
                "bar", "commute", "drive", "workout", "focus",
                "lazy-afternoon", "cafe", "rain", "seaside", "walk",
                "reading", "gaming", "morning", "sunset",
                "night-road", "running", "fitness", "yoga",
                "meditation", "bedtime-story", "shower", "study",
                "rain-window", "star-voyage"
            ]
        ),
        MusicSidebarSection(
            id: "genre",
            title: "曲风",
            modeIDs: [
                "cantonese", "dj", "edm", "guofeng", "piano",
                "guitar", "jazz", "rnb", "hiphop", "rap",
                "rock", "folk", "classical", "light-music",
                "kpop", "japanese", "western", "chinese",
                "soundtrack", "game-score"
            ]
        ),
        MusicSidebarSection(
            id: "quiet",
            title: "静谧",
            modeIDs: ["night", "sleep", "white-noise"]
        )
    ]

    private var featuredModes: [MusicListeningMode] {
        Self.featuredIDs.compactMap { Self.catalog[$0] }
    }

    var body: some View {
        ZStack {
            panelBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 22) {
                        nowPlayingCard
                            .padding(.horizontal, 18)

                        featuredSection

                        ForEach(Self.sectionSpecs) { section in
                            groupedSection(section)
                        }
                    }
                    .padding(.top, 4)
                    .padding(.bottom, max(24, L.safeBottom + 18))
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(hairline)
                .frame(width: 0.7)
        }
        .shadow(
            color: .black.opacity(scheme == .dark ? 0.30 : 0.14),
            radius: 18,
            x: 4
        )
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Tr("听歌模式"))
                    .font(.system(size: 30, weight: .bold))
                    .tracking(-0.45)
                    .foregroundStyle(primaryInk)

                HStack(spacing: 5) {
                    Text(Tr("选择此刻的声音"))
                    Text("·")
                    Text("\(MusicListeningModes.all.count)")
                        .monospacedDigit()
                    Text(Tr("种模式"))
                }
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(secondaryInk)
            }

            Spacer(minLength: 8)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(secondaryInk)
                    .frame(width: 36, height: 36)
                    .background(closeFill, in: Circle())
                    .overlay {
                        Circle()
                            .strokeBorder(hairline, lineWidth: 0.6)
                    }
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("关闭"))
        }
        .padding(.horizontal, 20)
        .padding(.top, max(14, L.safeTop + 12))
        .padding(.bottom, 14)
    }

    private var nowPlayingCard: some View {
        HStack(spacing: 12) {
            MusicCover(
                path: trackCover,
                size: 48,
                radius: 12,
                seed: trackTitle.isEmpty ? trackArtist : trackTitle
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.6)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(playing ? Tr("正在播放") : Tr("已暂停"))
                    .font(.system(size: 10.5, weight: .semibold))
                    .tracking(0.42)
                    .foregroundStyle(secondaryInk)
                    .textCase(.uppercase)
                Text(trackTitle.isEmpty ? Tr("尚未选择歌曲") : trackTitle)
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(primaryInk)
                    .lineLimit(1)
                if !trackArtist.isEmpty {
                    Text(trackArtist)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(secondaryInk)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 6)

            MusicPresenceSeal(
                playing: playing,
                primary: primary,
                secondary: secondary,
                highlight: highlight,
                cover: trackCover,
                seed: trackTitle.isEmpty ? trackArtist : trackTitle,
                size: 42
            )
        }
        .padding(12)
        .background(
            surfaceFill,
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(hairline, lineWidth: 0.6)
        }
    }

    private var featuredSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(Tr("精选"))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(featuredModes) { item in
                        featuredCard(item)
                    }
                }
                .padding(.horizontal, 18)
            }
        }
    }

    private func groupedSection(_ section: MusicSidebarSection) -> some View {
        let modes = section.modeIDs.compactMap { Self.catalog[$0] }
        return VStack(alignment: .leading, spacing: 10) {
            sectionHeader(Tr(section.title), detail: "\(modes.count)")

            VStack(spacing: 0) {
                ForEach(modes) { item in
                    modeRow(item)
                    if item.id != modes.last?.id {
                        Rectangle()
                            .fill(hairline)
                            .frame(height: 0.5)
                            .padding(.leading, 55)
                    }
                }
            }
            .background(
                surfaceFill,
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(hairline, lineWidth: 0.6)
            }
            .padding(.horizontal, 18)
        }
    }

    private func sectionHeader(
        _ title: String,
        detail: String? = nil
    ) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 19, weight: .bold))
                .tracking(-0.22)
                .foregroundStyle(primaryInk)
            Spacer(minLength: 8)
            if let detail {
                Text(detail)
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(secondaryInk)
            }
        }
        .padding(.horizontal, 18)
    }

    private func featuredCard(_ item: MusicListeningMode) -> some View {
        let selected = item.id == selectedModeID
        return Button {
            selectMode(item)
        } label: {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(
                    colors: [
                        item.tint.opacity(scheme == .dark ? 0.36 : 0.28),
                        item.tint.opacity(scheme == .dark ? 0.12 : 0.08),
                        surfaceFill
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(item.tint.opacity(scheme == .dark ? 0.15 : 0.11))
                    .frame(width: 92, height: 92)
                    .offset(x: 46, y: -44)

                Image(systemName: item.symbol)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(primaryInk.opacity(0.90))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(13)

                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr(featuredTag(item.id)))
                        .font(.system(size: 10.5, weight: .semibold))
                        .tracking(0.28)
                        .foregroundStyle(secondaryInk)
                        .lineLimit(1)
                    Text(Tr(item.title))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(primaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }
                .padding(12)

                if selected {
                    selectedBadge
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(9)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .frame(width: 138, height: 112)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(
                        selected ? item.tint.opacity(0.78) : hairline,
                        lineWidth: selected ? 1.4 : 0.6
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(MusicSidebarPressStyle(pressedScale: 0.97))
        .accessibilityLabel(Tr(item.title))
        .accessibilityValue(selected ? Tr("已选择") : "")
    }

    private func modeRow(_ item: MusicListeningMode) -> some View {
        let selected = item.id == selectedModeID
        return Button {
            selectMode(item)
        } label: {
            HStack(spacing: 11) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(item.tint.opacity(scheme == .dark ? 0.20 : 0.14))
                    Image(systemName: item.symbol)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(item.tint)
                }
                .frame(width: 32, height: 32)
                .overlay {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(item.tint.opacity(selected ? 0.42 : 0.10), lineWidth: 0.6)
                }

                Text(Tr(item.title))
                    .font(.system(size: 16, weight: selected ? .semibold : .regular))
                    .foregroundStyle(primaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Spacer(minLength: 8)

                if selected {
                    selectedBadge
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 48)
            .background {
                if selected {
                    item.tint.opacity(scheme == .dark ? 0.10 : 0.065)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(MusicSidebarPressStyle(pressedScale: 0.994))
        .accessibilityLabel(Tr(item.title))
        .accessibilityValue(selected ? Tr("已选择") : "")
    }

    private var selectedBadge: some View {
        Image(systemName: "checkmark")
            .font(.system(size: 9.5, weight: .bold))
            .foregroundStyle(primaryInk)
            .frame(width: 22, height: 22)
            .background(
                scheme == .dark
                    ? Color.white.opacity(0.14)
                    : Color.white.opacity(0.82),
                in: Circle()
            )
            .overlay {
                Circle()
                    .strokeBorder(hairline, lineWidth: 0.6)
            }
    }

    private func featuredTag(_ id: String) -> String {
        switch id {
        case "night": return "夜晚精选"
        case "focus": return "专注精选"
        case "drive": return "驾驶精选"
        case "seaside": return "海边精选"
        case "workout": return "运动精选"
        default: return "编辑精选"
        }
    }

    private func selectMode(_ item: MusicListeningMode) {
        UISelectionFeedbackGenerator().selectionChanged()
        withAnimation(.easeOut(duration: 0.18)) {
            selectedModeID = item.id
        }
        MusicListeningModes.save(item.id)
        onSelect(item)
    }

    private var panelBackground: Color {
        Color(hex: scheme == .dark ? 0x151517 : 0xF7F5F2)
    }

    private var surfaceFill: Color {
        Color(hex: scheme == .dark ? 0x1D1D20 : 0xFFFFFF)
    }

    private var primaryInk: Color {
        Color(hex: scheme == .dark ? 0xF5F5F7 : 0x111113)
    }

    private var secondaryInk: Color {
        Color(hex: scheme == .dark ? 0x98989F : 0x6C6C70)
    }

    private var closeFill: Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.055)
    }

    private var hairline: Color {
        scheme == .dark ? Color.white.opacity(0.085) : Color.black.opacity(0.065)
    }
}

private struct MusicSidebarPressStyle: ButtonStyle {
    let pressedScale: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1)
            .opacity(configuration.isPressed ? 0.72 : 1)
            .animation(
                .spring(response: 0.22, dampingFraction: 0.86),
                value: configuration.isPressed
            )
    }
}
