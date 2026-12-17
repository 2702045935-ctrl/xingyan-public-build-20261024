import SwiftUI
import Foundation
import AVFoundation
import CoreImage
import UniformTypeIdentifiers
import UIKit
import XingyanMusicLyricsCore
import XingyanStreamingCore

public struct MusicTrack: Codable, Identifiable, Hashable {
    public var id: String
    public var title: String
    public var artist: String?
    public var cover: String?
    public var url: String

    public var lyrics: String? = nil

    public var category: String? = nil

    public var likes: [String]? = nil
    public var likeCount: Int? = nil
    public var shareCount: Int? = nil
    public var commentCount: Int? = nil
    public var at: Double?
    public var recommendScore: Double? = nil
    public var completionRate: Double? = nil
    public var skipRate: Double? = nil
    public var likeRate: Double? = nil
    public var trafficPool: String? = nil

    public init(id: String,
                title: String,
                artist: String? = nil,
                cover: String? = nil,
                url: String,
                lyrics: String? = nil,
                category: String? = nil,
                likes: [String]? = nil,
                likeCount: Int? = nil,
                shareCount: Int? = nil,
                commentCount: Int? = nil,
                at: Double? = nil,
                recommendScore: Double? = nil,
                completionRate: Double? = nil,
                skipRate: Double? = nil,
                likeRate: Double? = nil,
                trafficPool: String? = nil) {
        self.id = id
        self.title = title
        self.artist = artist
        self.cover = cover
        self.url = url
        self.lyrics = lyrics
        self.category = category
        self.likes = likes
        self.likeCount = likeCount
        self.shareCount = shareCount
        self.commentCount = commentCount
        self.at = at
        self.recommendScore = recommendScore
        self.completionRate = completionRate
        self.skipRate = skipRate
        self.likeRate = likeRate
        self.trafficPool = trafficPool
    }

    public var artistText: String {
        (artist ?? "").isEmpty ? "未知歌手" : (artist ?? "")
    }

    public var artworkSeed: String {
        [title, artistText, id].joined(separator: "|")
    }

    public var categoryText: String {
        let c = (category ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !c.isEmpty { return c }
        return (lyrics ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "纯音乐" : "人声"
    }
}

private struct MusicCommentsSheet: View {
    let track: MusicTrack?
    let onCountChange: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var comments: [MusicCommentItem] = []
    @State private var text = ""
    @State private var loading = true
    @State private var sending = false
    @State private var error = ""
    @FocusState private var focused: Bool

    private var canvas: Color {
        scheme == .dark
            ? Color(hex: 0x151517)
            : Color(uiColor: .systemGroupedBackground)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if loading && comments.isEmpty {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if comments.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 30, weight: .light))
                            .foregroundStyle(.secondary)
                        Text(Tr("还没有评论，来说第一句"))
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 0) {
                            ForEach(comments) { comment in
                                commentRow(comment)
                                if comment.id != comments.last?.id {
                                    HairLine(inset: 58)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }

                if !error.isEmpty {
                    Text(error)
                        .font(.system(size: 12))
                        .foregroundStyle(Color(hex: 0xFF5D55))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 18)
                        .padding(.bottom, 6)
                }

                composer
            }
            .background(canvas.ignoresSafeArea())
            .navigationTitle(Tr("评论"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(Tr("完成")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .task { await load() }
        .presentationDetents([.medium, .large])
    }

    private func commentRow(_ comment: MusicCommentItem) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Avatar(path: comment.avatar,
                   size: 34,
                   radius: 17)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(comment.name)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(commentTime(comment.at))
                        .font(.system(size: 10.5))
                        .foregroundStyle(C.subLabel.opacity(0.78))
                }
                Text(comment.text)
                    .font(.system(size: 14.5))
                    .foregroundStyle(C.label.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 12)
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField(Tr("说点什么…"),
                      text: $text,
                      axis: .vertical)
                .lineLimit(1...4)
                .font(.system(size: 14.5))
                .focused($focused)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    Color(uiColor: .tertiarySystemFill),
                    in: RoundedRectangle(cornerRadius: 19,
                                         style: .continuous)
                )

            Button {
                submit()
            } label: {
                Group {
                    if sending {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 15, weight: .bold))
                    }
                }
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(
                    canSend ? Color(hex: 0x0A84FF)
                        : Color.primary.opacity(0.10),
                    in: Circle()
                )
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private var canSend: Bool {
        !sending
            && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func load() async {
        guard let id = track?.id else {
            loading = false
            return
        }
        comments = await API.shared.musicComments(id)
        loading = false
        onCountChange(comments.count)
    }

    private func submit() {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canSend, !value.isEmpty, let id = track?.id else { return }
        sending = true
        error = ""
        Task {
            if let result = await API.shared.musicComment(id, text: value) {
                comments.append(result.comment)
                text = ""
                focused = false
                onCountChange(result.count)
            } else {
                error = Tr("评论没有发出去，请重试")
            }
            sending = false
        }
    }

    private func commentTime(_ stamp: Double) -> String {
        let date = Date(timeIntervalSince1970: max(0, stamp) / 1000)
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

public struct MusicCommentItem: Decodable, Identifiable, Hashable {
    public var id: String
    public var userId: String
    public var name: String
    public var avatar: String
    public var text: String
    public var at: Double
}

extension MusicTrack {
    public var displayCategory: String {
        let explicit = (category ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !explicit.isEmpty { return Tr(explicit) }
        if (lyrics ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return Tr("纯音乐")
        }
        let text = title + " " + artistText + " " + String((lyrics ?? "").prefix(240))
        if text.unicodeScalars.contains(where: {
            (0x1100...0x11FF).contains($0.value) || (0xAC00...0xD7AF).contains($0.value)
        }) {
            return Tr("韩语")
        }
        if text.unicodeScalars.contains(where: { (0x3040...0x30FF).contains($0.value) }) {
            return Tr("日语")
        }
        if text.unicodeScalars.contains(where: {
            (0x3400...0x9FFF).contains($0.value) || (0xF900...0xFAFF).contains($0.value)
        }) {
            return Tr("华语")
        }
        return Tr("欧美")
    }
}

private func recommendedMusicQueue(_ tracks: [MusicTrack],
                                   mode: CopyMode,
                                   listeningModeID: String,
                                   myId: String,
                                   recentIds: [String]) -> [MusicTrack] {
    let listeningMode = MusicListeningModes.all.first {
        $0.id == listeningModeID
    } ?? MusicListeningModes.all[0]
    /* Build a bounded radio window. The server already returns a ranked
       catalog; sorting/removing tens of thousands of rows synchronously was
       the source of mode-change stalls on stress libraries. */
    let catalog = Array(tracks.prefix(3_000))
    let liked = myId.isEmpty ? [] : catalog.filter {
        ($0.likes ?? []).contains(myId)
    }
    let recentSet = Set(recentIds)
    let recentTracks = catalog.filter { recentSet.contains($0.id) }
    let tasteTracks = liked + recentTracks
    let likedIds = Set(liked.map(\.id))

    var artistAffinity: [String: Int] = [:]
    var categoryAffinity: [String: Int] = [:]
    var recentWeight: [String: Int] = [:]
    var userTracks: [String: Set<String>] = [:]
    var neighborAffinity: [String: Int] = [:]

    for track in liked where track.artistText != "未知歌手" {
        artistAffinity[track.artistText, default: 0] += 32
    }
    for track in liked where !track.displayCategory.isEmpty {
        categoryAffinity[track.displayCategory, default: 0] += 15
    }
    for (index, id) in recentIds.prefix(80).enumerated() {
        recentWeight[id] = max(16, 128 - index * 2)
        if let track = recentTracks.first(where: { $0.id == id }) {
            if track.artistText != "未知歌手" {
                artistAffinity[track.artistText, default: 0] += max(4, 26 - index / 3)
            }
            if !track.displayCategory.isEmpty {
                categoryAffinity[track.displayCategory, default: 0] += max(2, 12 - index / 6)
            }
        }
    }

    for track in catalog {
        for userId in Set(track.likes ?? []) where !userId.isEmpty {
            userTracks[userId, default: []].insert(track.id)
        }
    }
    if !myId.isEmpty, !likedIds.isEmpty {
        for (userId, ids) in userTracks where userId != myId {
            let overlap = ids.intersection(likedIds).count
            guard overlap > 0 else { continue }
            let strength = min(90, overlap * overlap * 18)
            for id in ids.subtracting(likedIds) {
                neighborAffinity[id, default: 0] += strength
            }
        }
    }

    let profileReady = !liked.isEmpty || !recentIds.isEmpty

    func modeJitter(_ track: MusicTrack) -> Int {
        var hash = listeningMode.seed
        for byte in track.id.utf8 {
            hash = (hash ^ Int(byte)) &* 16_777_619
            hash &= 0x7fff_ffff
        }
        return hash % 901
    }

    func score(_ track: MusicTrack) -> Int {
        let likedTrack = !myId.isEmpty && (track.likes ?? []).contains(myId)
        let recent = recentWeight[track.id] ?? 0
        let artist = artistAffinity[track.artistText] ?? 0
        let category = categoryAffinity[track.displayCategory] ?? 0
        let neighbor = neighborAffinity[track.id] ?? 0
        let learned = RecommendationEventStore.shared.score(track.id)
        let poolQuality = RecommendationEventStore.shared.quality(track.id)
        let exposure = RecommendationEventStore.shared.exposureCount(track.id)
        let serverRecommendation = Int((track.recommendScore ?? 0) * 10)
        let serverCompletion = Int((track.completionRate ?? 0.5) * 180)
        let serverSkipPenalty = Int((track.skipRate ?? 0) * 130)
        let globalHeat = (track.likeCount ?? (track.likes ?? []).count) * 4
            + (track.shareCount ?? 0) * 7
        let categoryHint = listeningMode.affinity(for: track)
        let freshAffinity = listeningMode.freshnessBoost
            * (mode == .fresh ? 3 : 1)
        let familiarAffinity = listeningMode.familiarityBoost
            * (mode == .familiar ? 3 : 1)
        let exploreAffinity = listeningMode.explorationBoost
            + (mode == .fresh ? 18 : 0)
        let modalOffset = modeJitter(track)

        switch mode {
        case .standard:
            return globalHeat
                + Int(learned * 14)
                + Int(poolQuality * 220)
                + (exposure == 0 ? 70 : 0)
                + neighbor * 18
                + artist * 10
                + category * 7
                + recent * 4
                + (likedTrack ? 420 : 0)
                + serverRecommendation
                + serverCompletion
                - serverSkipPenalty
                + categoryHint
                + freshAffinity
                + familiarAffinity
                + exploreAffinity
                + modalOffset
        case .fresh:
            return globalHeat
                + Int(learned * 11)
                + Int(poolQuality * 160)
                + (exposure == 0 ? 280 : 0)
                + neighbor * 34
                + artist * 16
                + category * 10
                + (likedTrack ? -1_100 : 220)
                + (recent > 0 ? -recent * 4 : 190)
                + serverRecommendation
                + serverCompletion / 2
                - serverSkipPenalty
                + categoryHint
                + freshAffinity
                + familiarAffinity
                + exploreAffinity
                + modalOffset
        case .familiar:
            return globalHeat * 2
                + Int(learned * 22)
                + Int(poolQuality * 300)
                + (exposure < 2 ? 45 : 0)
                + neighbor * 24
                + artist * 18
                + category * 11
                + recent * 9
                + (likedTrack ? 1_800 : 0)
                + (profileReady ? 1 : 0)
                + serverRecommendation
                + serverCompletion
                - serverSkipPenalty
                + categoryHint
                + freshAffinity
                + familiarAffinity
                + exploreAffinity
                + modalOffset
        }
    }

    let ranked = catalog.enumerated()
        .map {
            let serverOrder = max(0, 520 - $0.offset * 4)
            return (
                offset: $0.offset,
                track: $0.element,
                base: score($0.element) + serverOrder
            )
        }
        .sorted { lhs, rhs in
            if lhs.base != rhs.base { return lhs.base > rhs.base }
            let la = lhs.track.at ?? 0
            let ra = rhs.track.at ?? 0
            return la == ra ? lhs.offset < rhs.offset : la > ra
        }

    var remaining = Array(ranked.prefix(480))
    var output: [MusicTrack] = []
    output.reserveCapacity(remaining.count)
    let artistPenalty = mode == .familiar ? 82 : 180
    let categoryPenalty = mode == .familiar ? 26 : 58

    while !remaining.isEmpty {
        let window = min(14, remaining.count)
        var bestIndex = 0
        var bestScore = Int.min
        for index in 0..<window {
            let candidate = remaining[index]
            let artistRepeats = output.suffix(4).filter {
                $0.artistText == candidate.track.artistText
            }.count
            let categoryRepeats = output.suffix(6).filter {
                $0.displayCategory == candidate.track.displayCategory
            }.count
            let adjusted = candidate.base
                - artistRepeats * artistPenalty
                - categoryRepeats * categoryPenalty
            if adjusted > bestScore {
                bestScore = adjusted
                bestIndex = index
            }
        }
        output.append(remaining.remove(at: bestIndex).track)
    }
    return output
}

public struct FriendNowPlaying: Decodable, Identifiable, Equatable {
    public var id: String
    public var name: String
    public var avatar: String?
    public var trackId: String
    public var title: String
    public var artist: String?
    public var cover: String?
    public var url: String
    public var at: Double?
    public var playing: Bool?
    public var position: Double?
    public var duration: Double?
    public var deviceId: String?

    public var asTrack: MusicTrack {
        MusicTrack(id: trackId.isEmpty ? id : trackId, title: title,
                   artist: artist, cover: cover, url: url, at: nil)
    }

    public var artworkSeed: String {
        [title, artist ?? "", trackId.isEmpty ? id : trackId]
            .joined(separator: "|")
    }

    public var line: String {
        let a = (artist ?? "").trimmingCharacters(in: .whitespaces)
        return "在听《" + title + "》" + (a.isEmpty ? "" : " · " + a)
    }

    public var livePosition: Double {
        let base = max(0, position ?? 0)
        guard playing == true, let stamp = at, stamp > 0 else { return base }
        let elapsed = max(0, (Date().timeIntervalSince1970 * 1000 - stamp) / 1000)
        let limit = duration ?? .greatestFiniteMagnitude
        return min(max(0, limit), base + elapsed)
    }

    public var liveProgress: Double {
        guard let duration, duration > 0 else { return 0 }
        return min(1, max(0, livePosition / duration))
    }
}

public struct NowPlayingPayload: Decodable {
    public var list: [FriendNowPlaying]?
}

struct MusicLyricLine: Identifiable, Equatable {
    var id: Int
    var time: Double
    var text: String
}

private struct KaraokeLyricText: View {
    let text: String
    let progress: CGFloat
    let font: Font
    let baseColor: Color
    let activeColor: Color

    var body: some View {
        ZStack(alignment: .leading) {
            Text(text)
                .font(font)
                .foregroundColor(baseColor)

            if progress > 0 {
                Text(text)
                    .font(font)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [activeColor.opacity(0.92), activeColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .mask(alignment: .leading) {
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: 0),
                                .init(color: .white,
                                      location: max(0, min(progress, 1) - 0.045)),
                                .init(color: .clear, location: min(progress, 1)),
                                .init(color: .clear, location: 1)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    }
            }
        }
    }
}

private final class MusicLyricsCache {
    static let shared = MusicLyricsCache()

    func lines(id: String, raw: String, duration: Double) -> [MusicLyricLine] {
        LyricCacheCore.shared.lines(id: id, raw: raw, duration: duration).map {
            MusicLyricLine(id: $0.id, time: $0.time, text: $0.text)
        }
    }
}

/// Apple Music 式窗口：只保留当前附近几行，按播放时间做连续位移。
/// 不驱动整首歌词的 ScrollViewReader，也不在每次 progress 更新时重排整列。
private struct SmoothLyricWindow: View {
    let lines: [MusicLyricLine]
    var rowHeight: CGFloat = 58
    var sidePadding: CGFloat = 20
    var activeSize: CGFloat = 20.5
    var idleSize: CGFloat = 17
    var activeColor: Color = C.green
    var textColor: Color = .white
    var textShadowColor: Color = .black.opacity(0.58)
    var active: Bool = true
    var onSeek: (Double) -> Void

    @ObservedObject private var player = MusicPlayer.shared
    @ObservedObject private var clock = MusicPlaybackClock.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
    @State private var anchorSeconds: Double = 0
    @State private var anchorDate = Date()

    var body: some View {
        GeometryReader { geo in
            TimelineView(
                .animation(
                    minimumInterval: 1.0 / 20.0,
                    paused: !player.playing
                        || !active
                        || reduceMotion
                        || !surfaceMotionActive
                )
            ) { timeline in
                let time = smoothTime(at: timeline.date)
                let index = smoothIndex(at: time)
                let progress = lineProgress(index: index, time: time)
                let first = max(0, index - 3)
                let last = min(lines.count - 1, index + 3)

                ZStack {
                    if lines.indices.contains(index) {
                        ForEach(first...last, id: \.self) { i in
                            let distance = CGFloat(Double(i) - Double(index) - progress)
                            let current = i == index
                            KaraokeLyricText(
                                text: lines[i].text,
                                progress: current ? CGFloat(progress) : 0,
                                font: pf(current ? activeSize : idleSize,
                                         current ? .semibold : .regular),
                                baseColor: textColor.opacity(current ? 0.52 : 0.70),
                                activeColor: activeColor
                            )
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .frame(width: max(40, geo.size.width - sidePadding * 2),
                                   height: rowHeight * 0.92,
                                   alignment: .leading)
                            .offset(y: distance * rowHeight)
                            .scaleEffect(current ? 1 : 0.94, anchor: .leading)
                            .opacity(max(0.16, 0.90 - Double(abs(distance)) * 0.23))
                            .shadow(color: textShadowColor, radius: 2.2, y: 1.2)
                            .contentShape(Rectangle())
                            .onTapGesture { onSeek(lines[i].time) }
                        }
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .white, location: 0.16),
                            .init(color: .white, location: 0.84),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
        }
        .clipped()
        .onAppear {
            anchorSeconds = clock.seconds
            anchorDate = Date()
        }
        .onChange(of: clock.seconds) { value in
            anchorSeconds = value
            anchorDate = Date()
        }
    }

    private func smoothTime(at date: Date) -> Double {
        guard player.playing else { return anchorSeconds }
        let elapsed = max(0, date.timeIntervalSince(anchorDate))
        let value = anchorSeconds + elapsed * Double(player.rate)
        return player.total > 0 ? min(player.total, value) : value
    }

    private func smoothIndex(at time: Double) -> Int {
        guard !lines.isEmpty else { return 0 }
        var index = 0
        for (i, line) in lines.enumerated() {
            if line.time <= time { index = i } else { break }
        }
        return index
    }

    private func lineProgress(index: Int, time: Double) -> Double {
        guard lines.indices.contains(index) else { return 0 }
        let start = lines[index].time
        let end = lines.indices.contains(index + 1)
            ? lines[index + 1].time
            : (player.total > start ? player.total : start + 4)
        return min(1, max(0, (time - start) / max(0.2, end - start)))
    }
}

private struct MusicPulseBars: View {
    let level: CGFloat
    let playing: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 0.08,
                paused: !playing || reduceMotion || !surfaceMotionActive
            )
        ) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 2.4) {
                ForEach(0..<7, id: \.self) { index in
                    let wave = CGFloat((sin(time * 4.4 + Double(index) * 1.16) + 1) / 2)
                    let energy: CGFloat = playing
                        ? (0.16 + level * 0.84) * (0.42 + wave * 0.58)
                        : 0.10
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [OrbitTheme.jade.opacity(0.50),
                                         OrbitTheme.jade],
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                        .frame(width: 2.2, height: 2.5 + energy * 13.5)
                }
            }
            .frame(width: 34, height: 18)
            .accessibilityHidden(true)
        }
    }
}

enum MusicLyrics {

    static func parse(_ raw: String, duration: Double) -> [MusicLyricLine] {
        LyricParser.parse(raw, duration: duration).map {
            MusicLyricLine(id: $0.id, time: $0.time, text: $0.text)
        }
    }

    static func current(_ lines: [MusicLyricLine], at t: Double) -> Int {
        guard !lines.isEmpty else { return -1 }
        var idx = 0
        for (i, l) in lines.enumerated() {
            if l.time <= t + 0.2 { idx = i } else { break }
        }
        return idx
    }
}

/// 首页只让两行歌词响应播放时钟，不把整张推荐页纳入 0.5 秒刷新。
private struct MusicHomeLyricPreview: View {
    let lines: [MusicLyricLine]
    let isCurrent: Bool
    @ObservedObject private var clock = MusicPlaybackClock.shared

    var body: some View {
        let index = MusicLyrics.current(
            lines,
            at: isCurrent ? clock.seconds : 0
        )
        let current = lines.indices.contains(index)
            ? lines[index].text
            : ""
        let next = lines.indices.contains(index + 1)
            ? lines[index + 1].text
            : ""
        if !current.isEmpty {
            VStack(alignment: .leading, spacing: 5) {
                Text(current)
                    .font(pfStyled(size: 16.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(next.isEmpty ? " " : next)
                    .font(pfStyled(size: 13.5, weight: .regular))
                    .foregroundStyle(.white.opacity(0.62))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 18)
        }
    }
}

struct MusicLyricsView: View {
    let track: MusicTrack?

    var onClose: () -> Void = { }
    @ObservedObject private var player = MusicPlayer.shared

    @State private var lastLyricLine = -1

    private var lines: [MusicLyricLine] {
        MusicLyricsCache.shared.lines(
            id: track?.id ?? "",
            raw: track?.lyrics ?? "",
            duration: player.total
        )
    }
    private func seekTo(_ t: Double) {
        guard player.total > 1 else { return }
        player.seek(min(max(0, t / player.total), 1))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Button { onClose() } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(C.label)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                Spacer(minLength: 0)
                VStack(spacing: 2) {
                    Text(track?.title ?? "").font(pf(15, .semibold)).foregroundColor(C.label).lineLimit(1)
                    Text(track?.artistText ?? "").font(pf(12)).foregroundColor(C.subLabel).lineLimit(1)
                }
                Spacer(minLength: 0)
                Color.clear.frame(width: 44, height: 44)
            }
            .padding(.top, 6)

            if lines.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "text.alignleft")
                        .font(.system(size: 30)).foregroundColor(C.subLabel)
                    Text(Tr("这首歌还没有歌词")).font(pf(15)).foregroundColor(C.label)
                    Text(Tr("后台「音乐（听一听）」里，每首歌后面点「歌词」就能贴上去"))
                        .font(pf(12.5)).foregroundColor(C.subLabel)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 30)
                .padding(.top, 60)
                Spacer(minLength: 0)
            } else {
                SmoothLyricWindow(
                    lines: lines,
                    rowHeight: 60,
                    sidePadding: 26,
                    activeSize: 20.5,
                    idleSize: 17,
                    activeColor: C.green,
                    textColor: C.label,
                    textShadowColor: .black.opacity(0.10)
                ) { seekTo($0) }
            }
        }
        .background(C.cardBg.ignoresSafeArea())
        .swipeBack { onClose() }
    }
}

public struct MusicCardInfo {
    public var id = ""
    public var title = ""
    public var artist = ""
    public var cover = ""
    public var url = ""

    public init?(json: String) {
        guard let d = json.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return nil }
        id = (o["id"] as? String) ?? ""
        title = (o["title"] as? String) ?? ""
        artist = (o["artist"] as? String) ?? ""
        cover = (o["cover"] as? String) ?? ""
        url = (o["url"] as? String) ?? ""
        guard !title.isEmpty, !url.isEmpty else { return nil }
    }

    public var asTrack: MusicTrack {
        MusicTrack(
            id: id,
            title: title,
            artist: artist,
            cover: cover,
            url: url,
            at: nil
        )
    }

    public var artworkSeed: String {
        [title, artist, id].joined(separator: "|")
    }
}

struct MusicPlaybackClockSnapshot: Equatable {
    var seconds: Double = 0
    var progress: Double = 0
}

/// 播放进度单独拆成轻量 ObservableObject，避免 0.5 秒一次的时钟更新让
/// 整个全屏播放页、列表和背景材质一起失效。只有真正显示进度的小视图
/// 观察它。
@MainActor
final class MusicPlaybackClock: ObservableObject {
    static let shared = MusicPlaybackClock()

    @Published private(set) var snapshot = MusicPlaybackClockSnapshot()

    var seconds: Double { snapshot.seconds }
    var progress: Double { snapshot.progress }

    func update(seconds: Double, progress: Double) {
        let next = MusicPlaybackClockSnapshot(
            seconds: max(0, seconds),
            progress: min(1, max(0, progress))
        )
        guard next != snapshot else { return }
        snapshot = next
    }
}

@MainActor
public final class MusicPlayer: NSObject, ObservableObject,
                                AVAudioPlayerDelegate, SystemMusicHost {
    public static let shared = MusicPlayer()

    @Published public private(set) var current: MusicTrack?

    @Published public var playing = false
    public private(set) var progress: Double = 0
    public private(set) var seconds: Double = 0
    @Published public private(set) var total: Double = 0
    @Published public private(set) var loadingId = ""
    @Published public private(set) var level: CGFloat = 0

    var player: AVAudioPlayer?

    var stream: AVPlayer?

    private var endObserver: NSObjectProtocol?
    var timer: Timer?
    private var cache: [String: Data] = [:]
    private let kernel = SystemMusicKernel.shared
    private var prefetchTasks: [String: Task<Void, Never>] = [:]
    private var prefetchedTracks: Set<String> = []
    private var audioLifecycleObservers: [NSObjectProtocol] = []

    private var remoteReady = false

    private var syncedSecond: Int = -1
    private var syncedTotal: Double = 0
    private let playbackClock = MusicPlaybackClock.shared

    private var listenedSeconds: Double = 0

    public var queue: [MusicTrack] = []
    private var adaptiveRecommendations = false
    private var adaptiveRefreshTask: Task<Void, Never>?

    override init() {
        super.init()
        kernel.attach(self)
        installAudioLifecycleObservers()
    }

    private func updatePlaybackPosition(seconds nextSeconds: Double? = nil,
                                        progress nextProgress: Double? = nil) {
        if let nextSeconds, nextSeconds.isFinite {
            seconds = max(0, nextSeconds)
        }
        if let nextProgress, nextProgress.isFinite {
            progress = min(1, max(0, nextProgress))
        }
        playbackClock.update(seconds: seconds, progress: progress)
    }

    public func applyLike(id: String, myId: String, liked: Bool, count: Int) {
        func patch(_ t: MusicTrack) -> MusicTrack {
            var x = t
            var list = x.likes ?? []
            if liked {
                if !list.contains(myId) { list.append(myId) }
            } else {
                list = list.filter { $0 != myId }
            }
            x.likes = list
            x.likeCount = count
            return x
        }
        if var c = current, c.id == id {
            c = patch(c)
            current = c
        }
        queue = queue.map { $0.id == id ? patch($0) : $0 }
    }
    public func setQueue(_ list: [MusicTrack], adaptive: Bool = false) {
        queue = list
        adaptiveRecommendations = adaptive
        if !adaptive {
            adaptiveRefreshTask?.cancel()
            adaptiveRefreshTask = nil
        }
        kernel.queueChanged()
    }

    public var loopOne = false

    public var playMode = 0

    private var sleepLeftSec: Double = 0

    private var sleepTickAt: Date? = nil

    private var sleepStopped = false

    public var sleepLeft: Int { max(0, Int(sleepLeftSec.rounded())) }

    public func setSleep(minutes: Int) {
        sleepLeftSec = minutes > 0 ? Double(minutes) * 60 : 0
        sleepTickAt = minutes > 0 ? Date() : nil
    }

    private func sleepElapsed() -> Bool {
        guard sleepLeftSec > 0 else { return false }
        let now = Date()
        if playing, let last = sleepTickAt {
            sleepLeftSec = max(0, sleepLeftSec - now.timeIntervalSince(last))
        }
        sleepTickAt = now
        if sleepLeftSec <= 0 { sleepLeftSec = 0; sleepTickAt = nil; return true }
        return false
    }

    @Published public private(set) var rate: Float = 1

    public func setRate(_ r: Float) {
        let v = min(max(0.5, r), 2.0)
        rate = v
        if let p = player { p.enableRate = true; p.rate = v }
        if let st = stream, playing { st.rate = v }
    }

    public func recordPlaybackOutcome() {
        guard let current else { return }
        if listenedSeconds >= 10, progress >= 0.78 {
            RecommendationEventStore.shared.record(current.id, .complete)
        } else if listenedSeconds < 10 {
            RecommendationEventStore.shared.record(current.id, .skip, weight: 2)
        }
    }

    public func next() {
        recordPlaybackOutcome()
        guard let cur = current, let i = queue.firstIndex(where: { $0.id == cur.id }) else { return }
        if playMode == 2, queue.count > 1,
           let n = queue.filter({ $0.id != cur.id }).randomElement() {
            play(n)
            return
        }
        let n = queue[(i + 1) % queue.count]
        play(n)
    }

    public func prev() {
        recordPlaybackOutcome()
        guard let cur = current, let i = queue.firstIndex(where: { $0.id == cur.id }) else { return }
        if playMode == 2, queue.count > 1,
           let n = queue.filter({ $0.id != cur.id }).randomElement() {
            play(n)
            return
        }
        let n = queue[(i - 1 + queue.count) % queue.count]
        play(n)
    }

    func ensureRemote() {
        guard !remoteReady else { return }
        remoteReady = true
        setupRemoteControls()
    }

    public func isPlaying(_ id: String) -> Bool {
        playing && current?.id == id
    }

    public func toggle(_ t: MusicTrack) {
        if current?.id == t.id {
            if playing {
                pause()
            } else {
                systemMusicResume()
            }
            return
        }
        recordPlaybackOutcome()
        play(t)
    }

    private func cacheCover(_ t: MusicTrack) {
        guard let cover = t.cover, !cover.isEmpty else { return }
        guard let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else { return }
        let dir = caches.appendingPathComponent("musiccover", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let to = dir.appendingPathComponent(t.id)
        if FileManager.default.fileExists(atPath: to.path) { return }
        guard let url = API.shared.assetURL(cover) else { return }
        Task {
            if let d = try? await API.shared.assetData(url) {
                await Task.detached(priority: .utility) {
                    try? d.write(to: to, options: .atomic)
                }.value
                await MainActor.run { self.syncNowPlaying() }
            }
        }
    }

    public func localURL(_ t: MusicTrack) -> URL? {
        guard let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
        let dir = caches.appendingPathComponent("music", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let raw = (t.url as NSString).pathExtension
        let ext = (raw.isEmpty || raw.count > 5) ? "mp3" : raw
        return dir.appendingPathComponent("\(t.id).\(ext)")
    }

    public func play(_ t: MusicTrack) {

        guard let url = API.shared.assetURL(t.url) else { return }
        current = t
        listenedSeconds = 0
        LyricCacheCore.shared.prewarm(id: t.id, raw: t.lyrics ?? "")
        ensureRemote()
        cacheCover(t)
        MusicArtworkPaletteStore.shared.prewarm(t)
        RecommendationEventStore.shared.record(t.id, .play)
        kernel.begin(t)
        prefetchNextTrack()
        refreshAdaptiveRecommendations()

        MusicLibrary.shared.markPlayed(t)

        sleepStopped = false

        player?.stop()
        player = nil
        stopStream()

        if let local = localURL(t), FileManager.default.fileExists(atPath: local.path),
           let p = try? AVAudioPlayer(contentsOf: local) {
            stopTimer()
            _ = kernel.activateSession()
            player = p
            p.delegate = self
            p.enableRate = true
            p.isMeteringEnabled = true
            p.prepareToPlay()
            p.play()
            p.rate = rate
            playing = true
            updatePlaybackPosition(seconds: 0, progress: 0)
            total = p.duration
            startTimer()
            syncNowPlaying()
            return
        }
        if let d = cache[t.id] {
            start(data: d, track: t)
            return
        }

        startStream(t, httpsURL: url)
    }

    private func startStream(_ t: MusicTrack, httpsURL: URL) {
        guard let p = StreamPlay.player(httpsURL) else {

            startDownloadFallback(t, url: httpsURL)
            return
        }
        stopTimer()
        _ = kernel.activateSession()
        stream = p
        p.automaticallyWaitsToMinimizeStalling = kernel.waitsToMinimizeStalling
        p.currentItem?.preferredForwardBufferDuration = kernel.preferredForwardBuffer
        watchEnd(p)
        playing = true
        loadingId = ""
        updatePlaybackPosition(seconds: 0, progress: 0)
        total = 0
        p.play()
        p.rate = rate
        startTimer()
        syncNowPlaying()

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            guard self.stream === p else { return }
            let advanced = CMTimeGetSeconds(p.currentTime()) > 0.15
            if !advanced, p.currentItem?.status != .readyToPlay {
                self.stopStream()
                self.startDownloadFallback(t, url: httpsURL)
            }
        }

        Task {
            var req = URLRequest(url: httpsURL)
            req.timeoutInterval = 120
            if !API.shared.token.isEmpty {
                req.setValue("Bearer \(API.shared.token)", forHTTPHeaderField: "Authorization")
            }
            guard let (tmp, resp) = try? await API.shared.session.download(for: req),
                  !((resp as? HTTPURLResponse).map { $0.statusCode >= 400 } ?? false),
                  let local = self.localURL(t) else { return }
            _ = await Task.detached(priority: .utility) {
                try? FileManager.default.removeItem(at: local)
                try? FileManager.default.moveItem(at: tmp, to: local)
            }.value
        }
    }

    private func watchEnd(_ p: AVPlayer) {
        dropEndObserver()
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime, object: p.currentItem, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.finished() }
        }
    }

    private func dropEndObserver() {
        if let o = endObserver { NotificationCenter.default.removeObserver(o); endObserver = nil }
    }

    private func stopStream() {
        stream?.pause()
        StreamPlay.cancel(stream?.currentItem)
        dropEndObserver()
        stream = nil
    }

    private func startDownloadFallback(_ t: MusicTrack, url: URL) {
        loadingId = t.id
        Task {
            do {
                let data = try await API.shared.assetData(url)
                await MainActor.run {
                    self.loadingId = ""
                    self.cache[t.id] = data
                    self.start(data: data, track: t)
                }
                if let local = self.localURL(t) {
                    _ = await Task.detached(priority: .utility) {
                        try? data.write(to: local, options: .atomic)
                    }.value
                }
            } catch {
                await MainActor.run {
                    self.loadingId = ""
                    self.current = nil
                    self.playing = false
                }
            }
        }
    }

    private func start(data: Data, track: MusicTrack) {
        stopTimer()
        _ = kernel.activateSession()
        player = try? AVAudioPlayer(data: data)
        player?.delegate = self
        player?.enableRate = true
        player?.isMeteringEnabled = true
        player?.prepareToPlay()
        player?.play()
        player?.rate = rate
        playing = true
        updatePlaybackPosition(seconds: 0, progress: 0)
        total = player?.duration ?? 0
        startTimer()
        syncNowPlaying()
    }

    public func pause() {
        pause(userInitiated: true)
    }

    private func pause(userInitiated: Bool) {
        player?.pause()
        stream?.pause()
        playing = false
        level = 0
        stopTimer()
        kernel.pause(userInitiated: userInitiated)
        syncNowPlaying()
    }

    public func stop() {
        recordPlaybackOutcome()
        adaptiveRefreshTask?.cancel()
        adaptiveRefreshTask = nil
        player?.stop()
        player = nil
        stopStream()
        playing = false
        level = 0
        current = nil
        updatePlaybackPosition(seconds: 0, progress: 0)
        total = 0
        listenedSeconds = 0
        stopTimer()
        kernel.stop()
        prefetchTasks.values.forEach { $0.cancel() }
        prefetchTasks.removeAll()
        syncNowPlaying()
    }

    public func seek(_ ratio: Double) {
        let r = min(max(0, ratio), 1)
        if let p = player, p.duration > 0 {
            let v = r * p.duration
            p.currentTime = v
            updatePlaybackPosition(seconds: v, progress: r)
            kernel.update(position: seconds, duration: total, playing: playing, force: true)
            kernel.seek()
            syncNowPlaying()
            return
        }

        if let st = stream, total > 0 {
            let v = r * total
            st.seek(to: CMTime(seconds: v, preferredTimescale: 600),
                    toleranceBefore: .zero, toleranceAfter: .zero)
            updatePlaybackPosition(seconds: v, progress: r)
            kernel.update(position: seconds, duration: total, playing: playing, force: true)
            kernel.seek()
            syncNowPlaying()
        }
    }

    func startTimer() {
        stopTimer()
        let next = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        RunLoop.main.add(next, forMode: .common)
        timer = next
    }
    func stopTimer() { timer?.invalidate(); timer = nil }
    func tick() {
        if playing {
            listenedSeconds += 0.5
        }

        if sleepElapsed() {
            sleepStopped = true
            pause()
            return
        }
        let nextSeconds: Double
        let nextProgress: Double
        if let p = player {
            let nextTotal = p.duration
            nextSeconds = p.currentTime
            nextProgress = nextTotal > 0
                ? min(1, nextSeconds / nextTotal)
                : 0
            if abs(nextTotal - total) > 0.01 { total = nextTotal }
        } else if let st = stream {

            let cur = CMTimeGetSeconds(st.currentTime())
            let dur = CMTimeGetSeconds(st.currentItem?.duration ?? .invalid)
            nextSeconds = cur.isFinite ? max(0, cur) : 0
            if dur.isFinite, dur > 0, abs(dur - total) > 0.01 {
                total = dur
            }
            nextProgress = (dur.isFinite && dur > 0)
                ? min(1, max(0, nextSeconds / dur))
                : 0
        } else {
            return
        }
        updatePlaybackPosition(
            seconds: nextSeconds,
            progress: nextProgress
        )

        let s = Int(seconds)
        let totalChanged = abs(total - syncedTotal) > 0.05
        if syncedSecond < 0
            || totalChanged
            || s - syncedSecond >= 15 {
            syncedSecond = s
            syncedTotal = total
            syncNowPlaying()
        }
        kernel.update(position: seconds, duration: total, playing: playing)
    }

    public nonisolated func audioPlayerDidFinishPlaying(
        _ player: AVAudioPlayer,
        successfully flag: Bool
    ) {
        Task { @MainActor in
            self.finished()
        }
    }

    private func finished() {
        if let current {
            RecommendationEventStore.shared.record(current.id, .complete)
        }
        refreshAdaptiveRecommendations()
        playing = false
        level = 0
        updatePlaybackPosition(seconds: 0, progress: 0)
        stopTimer()
        kernel.finish()
        syncNowPlaying()

        if sleepStopped { sleepStopped = false; return }
        if loopOne || playMode == 1, let t = current { play(t); return }
        guard let t = current else { return }
        if playMode == 2, queue.count > 1 {
            let others = queue.filter { $0.id != t.id }
            if let n = others.randomElement() { play(n) }
            return
        }
        if let i = queue.firstIndex(where: { $0.id == t.id }), i + 1 < queue.count {
            play(queue[i + 1])
        }
    }

    var systemMusicIsPlaying: Bool { playing }
    var systemMusicPosition: Double { seconds }

    func systemMusicPauseForInterruption() {
        pause(userInitiated: false)
    }

    func systemMusicResume() {
        guard let track = current else { return }
        _ = kernel.activateSession()
        sleepStopped = false
        if let player {
            player.play()
            player.rate = rate
            playing = true
            startTimer()
        } else if let stream {
            stream.play()
            stream.rate = rate
            playing = true
            startTimer()
        } else {
            play(track)
            return
        }
        kernel.resume()
        kernel.update(position: seconds, duration: total, playing: true, force: true)
        syncNowPlaying()
    }

    func systemMusicRecover(at position: Double) {
        guard let track = current else { return }
        let ratio = total > 0 ? min(1, max(0, position / total)) : 0
        play(track)
        guard ratio > 0 else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            guard self.current?.id == track.id, self.total > 0 else { return }
            self.seek(ratio)
        }
    }

    func systemMusicPrefetchNext() {
        prefetchNextTrack()
    }

    func systemMusicDucking(_ active: Bool) {
        let volume: Float = active ? 0.16 : 1
        player?.volume = volume
        stream?.volume = volume
    }

    private func prefetchNextTrack() {
        guard let next = nextTrackForPrefetch(),
              !next.url.isEmpty,
              let local = localURL(next) else { return }
        MusicArtworkPaletteStore.shared.prewarm(next)
        if FileManager.default.fileExists(atPath: local.path) {
            prefetchedTracks.insert(next.id)
            return
        }
        guard prefetchTasks[next.id] == nil,
              let remote = API.shared.assetURL(next.url) else { return }
        for id in prefetchTasks.keys.filter({ $0 != next.id }) {
            prefetchTasks[id]?.cancel()
            prefetchTasks.removeValue(forKey: id)
        }
        prefetchTasks[next.id] = Task { [weak self] in
            var request = URLRequest(url: remote)
            request.timeoutInterval = 120
            if !API.shared.token.isEmpty {
                request.setValue("Bearer \(API.shared.token)",
                                 forHTTPHeaderField: "Authorization")
            }
            guard let (temporary, response) = try? await API.shared.session.download(for: request),
                  !((response as? HTTPURLResponse).map { $0.statusCode >= 400 } ?? false),
                  let self else { return }
            let moved = await Task.detached(priority: .utility) {
                try? FileManager.default.removeItem(at: local)
                return (try? FileManager.default.moveItem(
                    at: temporary,
                    to: local
                )) != nil
            }.value
            if moved {
                self.prefetchedTracks.insert(next.id)
            }
            self.prefetchTasks.removeValue(forKey: next.id)
        }
    }

    private func installAudioLifecycleObservers() {
        let center = NotificationCenter.default
        for name in [
            UIApplication.didEnterBackgroundNotification,
            UIApplication.willEnterForegroundNotification
        ] {
            audioLifecycleObservers.append(
                center.addObserver(
                    forName: name,
                    object: nil,
                    queue: .main
                ) { [weak self] _ in
                    Task { @MainActor in
                        self?.reassertAudioContinuity()
                    }
                }
            )
        }
    }

    private func reassertAudioContinuity() {
        guard current != nil, playing else { return }
        _ = kernel.activateSession()
        if let player {
            if !player.isPlaying {
                player.play()
            }
            player.rate = rate
        } else if let stream {
            if stream.rate == 0 {
                stream.play()
            }
            stream.rate = rate
        }
        startTimer()
        syncNowPlaying()
    }

    private func refreshAdaptiveRecommendations() {
        guard adaptiveRecommendations, let current else { return }
        adaptiveRefreshTask?.cancel()
        let currentId = current.id
        let mode = CopyVoiceStore.shared.mode.rawValue
        adaptiveRefreshTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 450_000_000)
            guard !Task.isCancelled else { return }
            let fresh = await API.shared.musicRecommendations(
                mode: mode,
                limit: 120
            )
            guard !fresh.isEmpty, !Task.isCancelled, let self,
                  self.current?.id == currentId else { return }
            guard let index = self.queue.firstIndex(
                where: { $0.id == currentId }
            ) else { return }
            let prefix = Array(self.queue.prefix(index + 1))
            let seen = Set(prefix.map(\.id))
            let tail = fresh.filter { !seen.contains($0.id) }.prefix(60)
            self.queue = prefix + Array(tail)
            self.kernel.queueChanged()
        }
    }

    private func nextTrackForPrefetch() -> MusicTrack? {
        guard let current, !queue.isEmpty, !loopOne, playMode != 1 else { return nil }
        if playMode == 2, queue.count > 1 {
            return queue.first { $0.id != current.id }
        }
        guard let index = queue.firstIndex(where: { $0.id == current.id }),
              index + 1 < queue.count else { return nil }
        return queue[index + 1]
    }
}

func musicTime(_ s: Double) -> String {
    guard s.isFinite, s > 0 else { return "00:00" }
    let t = Int(s.rounded())
    return String(format: "%02d:%02d", t / 60, t % 60)
}

public struct MusicCover: View {
    public var path: String
    public var size: CGFloat
    public var radius: CGFloat
    public var seed: String

    public init(path: String,
                size: CGFloat,
                radius: CGFloat = 8,
                seed: String = "") {
        self.path = path
        self.size = size
        self.radius = radius
        self.seed = seed
    }

    private var artworkSeed: String {
        let identity = seed.trimmingCharacters(in: .whitespacesAndNewlines)
        return identity.isEmpty ? path : identity
    }

    public var body: some View {
        ZStack {
            MusicGeneratedCover(seed: artworkSeed,
                                size: size,
                                radius: radius)
            if !path.isEmpty {
                let pixelSide = min(
                    1_400,
                    max(
                        160,
                        ceil(size * UIScreen.main.scale)
                    )
                )
                RemoteImage(path: path,
                            icon: "music.note",
                            maxSide: pixelSide,
                            placeholder: .clear)
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                    .id(path)
            }
        }
        .frame(width: size, height: size)
    }
}

private struct MusicGeneratedCover: View {
    let seed: String
    let size: CGFloat
    let radius: CGFloat

    private var style: MusicCoverStyle {
        MusicCoverStyle(seed: seed)
    }

    private var monogram: String {
        for scalar in seed.unicodeScalars {
            if !CharacterSet.whitespacesAndNewlines.contains(scalar) {
                return String(scalar).uppercased()
            }
        }
        return "♪"
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [style.top, style.bottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            glow(style.highlight,
                 side: size * 0.94,
                 x: size * style.primaryX,
                 y: size * style.primaryY)
            glow(style.accent,
                 side: size * 0.72,
                 x: size * style.secondaryX,
                 y: size * style.secondaryY)

            motif
                .foregroundStyle(
                    LinearGradient(
                        colors: [style.highlight, style.accent],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Text(monogram)
                .font(.system(size: size * 0.25,
                              weight: .bold,
                              design: .serif))
                .foregroundStyle(.white.opacity(0.88))
                .shadow(color: .black.opacity(0.18),
                        radius: size * 0.02,
                        y: size * 0.01)
                .offset(x: size * style.markX,
                        y: size * style.markY)

            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(.white.opacity(0.16),
                              lineWidth: max(0.5, size * 0.008))
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: radius,
                                    style: .continuous))
    }

    private func glow(_ color: Color,
                      side: CGFloat,
                      x: CGFloat,
                      y: CGFloat) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [color.opacity(0.78), color.opacity(0)],
                    center: .center,
                    startRadius: 0,
                    endRadius: side * 0.5
                )
            )
            .frame(width: side, height: side)
            .offset(x: x, y: y)
    }

    @ViewBuilder
    private var motif: some View {
        switch style.motif {
        case 0:
            ZStack {
                Circle()
                    .stroke(.white.opacity(0.22),
                            lineWidth: max(0.5, size * 0.012))
                    .frame(width: size * 0.58, height: size * 0.58)
                Circle()
                    .fill(.white.opacity(0.16))
                    .frame(width: size * 0.16, height: size * 0.16)
            }
            .offset(x: size * 0.18, y: -size * 0.14)
        case 1:
            Capsule()
                .fill(.white.opacity(0.18))
                .frame(width: size * 0.84, height: size * 0.13)
                .rotationEffect(.degrees(-34))
                .offset(x: -size * 0.06, y: size * 0.10)
        case 2:
            VStack(spacing: size * 0.055) {
                Capsule().frame(width: size * 0.54, height: size * 0.035)
                Capsule().frame(width: size * 0.38, height: size * 0.035)
                Capsule().frame(width: size * 0.48, height: size * 0.035)
            }
            .offset(x: -size * 0.12, y: size * 0.24)
        default:
            HStack(alignment: .bottom, spacing: size * 0.055) {
                Capsule().frame(width: size * 0.06, height: size * 0.14)
                Capsule().frame(width: size * 0.06, height: size * 0.27)
                Capsule().frame(width: size * 0.06, height: size * 0.20)
                Capsule().frame(width: size * 0.06, height: size * 0.36)
            }
            .offset(x: size * 0.18, y: size * 0.16)
        }
    }
}

private struct MusicCoverStyle {
    private static let palettes: [(UInt32, UInt32, UInt32, UInt32)] = [
        (0x1C2A44, 0x0A111E, 0x5F9DFF, 0x79E5D5),
        (0x4B1E2B, 0x171016, 0xE8788A, 0xF2B96A),
        (0x263B31, 0x0B1712, 0x59C98B, 0xD7E67A),
        (0x342647, 0x120E1A, 0xA77BFF, 0xE78DCE),
        (0x47351C, 0x171008, 0xD9A34E, 0xF0D8A2),
        (0x153A40, 0x071517, 0x45C7C2, 0x91DFE4),
        (0x30333A, 0x101113, 0xB8C0CC, 0xE8EDF2),
        (0x262C58, 0x0D1024, 0x7C8EFF, 0xB7A7FF),
        (0x4A281F, 0x170D0A, 0xE48361, 0xF4C48B),
        (0x243B50, 0x0A141D, 0x66B7E8, 0xA9D8F3),
        (0x3C2344, 0x140B17, 0xD67BD8, 0x8ED7E8),
        (0x2B3A2A, 0x0C130B, 0x91C96B, 0xE2E39A)
    ]

    let top: Color
    let bottom: Color
    let accent: Color
    let highlight: Color
    let motif: Int
    let primaryX: CGFloat
    let primaryY: CGFloat
    let secondaryX: CGFloat
    let secondaryY: CGFloat
    let markX: CGFloat
    let markY: CGFloat

    init(seed: String) {
        let hash = MusicCoverHash.stable(seed)
        let palette = Self.palettes[
            Int(hash % UInt64(Self.palettes.count))
        ]
        top = Color(hex: palette.0)
        bottom = Color(hex: palette.1)
        accent = Color(hex: palette.2)
        highlight = Color(hex: palette.3)
        motif = Int((hash >> 5) % 4)
        primaryX = CGFloat(Int((hash >> 8) % 41) - 20) / 100
        primaryY = CGFloat(Int((hash >> 14) % 41) - 20) / 100
        secondaryX = CGFloat(Int((hash >> 20) % 41) - 20) / 100
        secondaryY = CGFloat(Int((hash >> 26) % 41) - 20) / 100
        markX = CGFloat(Int((hash >> 32) % 25) - 12) / 100
        markY = CGFloat(Int((hash >> 38) % 25) - 12) / 100
    }
}

private enum MusicCoverHash {
    static func stable(_ value: String) -> UInt64 {
        var hash: UInt64 = 14_695_981_039_346_656_037
        for byte in value.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1_099_511_628_211
        }
        return hash
    }
}

struct MusicPlayButton: View {
    var playing: Bool
    var loading: Bool
    var size: CGFloat = 30
    var tint: Color = .white
    var bg: Color = Color.black.opacity(0.35)

    var body: some View {
        ZStack {
            Circle().fill(bg)
            if loading {
                ProgressView().tint(tint).scaleEffect(0.7)
            } else {
                Image(systemName: playing ? "pause.fill" : "play.fill")
                    .font(.system(size: size * 0.36, weight: .bold))
                    .foregroundColor(tint)
                    .offset(x: playing ? 0 : size * 0.03)
            }
        }
        .frame(width: size, height: size)
    }
}

public struct MusicBubble: View {
    let info: MusicCardInfo
    var mine: Bool = false
    var showTail: Bool = false

    var onOpen: () -> Void
    @ObservedObject private var player = MusicPlayer.shared

    public init(info: MusicCardInfo,
                mine: Bool = false,
                showTail: Bool = false,
                onOpen: @escaping () -> Void) {
        self.info = info
        self.mine = mine
        self.showTail = showTail
        self.onOpen = onOpen
    }

    public var body: some View {
        WeChatMessageCard(mine: mine, showTail: showTail) {
            HStack(spacing: 10) {
                ZStack(alignment: .bottomTrailing) {
                    MusicCover(path: info.cover,
                               size: 56,
                               radius: 12,
                               seed: info.artworkSeed)
                    MusicPlayButton(playing: player.isPlaying(info.id),
                                    loading: player.loadingId == info.id, size: 21)
                        .offset(x: 3, y: 3)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(info.title)
                        .font(pfStyled(size: 16, weight: .semibold))
                        .foregroundColor(C.label)
                        .lineLimit(2)
                    Text(info.artist.isEmpty ? Tr("未知歌手") : info.artist)
                        .font(pfStyled(size: 12.5))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }

            Rectangle()
                .fill(Color.primary.opacity(0.065))
                .frame(height: 0.5)
                .padding(.vertical, 10)

            WeChatMessageCardFooter(symbol: "music.note", title: Tr("星言听一听"),
                                    trailing: Tr("音乐"))
        }
        .onTapGesture { onOpen() }
    }
}

public struct ListenView: View {
    @ObservedObject private var app = MusicSessionState.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase

    private var sendMode = false
    var onSend: ((MusicTrack) -> Void)? = nil
    var onLeave: (() -> Void)? = nil

    public init(sendMode: Bool = false,
                onSend: ((MusicTrack) -> Void)? = nil,
                onLeave: (() -> Void)? = nil) {
        self.sendMode = sendMode
        self.onSend = onSend
        self.onLeave = onLeave
    }

    public init(sendMode: Bool,
                onSend: @escaping (MusicTrack) -> Void) {
        self.sendMode = sendMode
        self.onSend = onSend
        self.onLeave = nil
    }

    @State private var tracks: [MusicTrack] = API.shared.cachedMusicTracks()
    @State private var loading = API.shared.cachedMusicTracks().isEmpty
    @State private var query = ""
    @State private var lastTracksRefresh = Date.distantPast
    @FocusState private var musicSearchFocused: Bool

    @State private var tab = 0

    @State private var mine: MusicMineKind? = nil

    @State private var cat = ""

    @State private var friends: [FriendNowPlaying] = []
    @State private var friendsLoaded = false

    @State private var iconPickFor = ""
    @State private var showIconPick = false
    @State private var showKTVSearch = false
    @State private var showMusicLibrary = false

    @State private var manageMode = false
    @State private var pickedTracks: Set<String> = []
    @State private var showBatchPick = false
    @State private var showFolderPick = false
    @State private var busyText = ""
    @ObservedObject private var player = MusicPlayer.shared
    @ObservedObject private var musicLibrary = MusicLibrary.shared
    @ObservedObject private var musicSheet = MusicSheet.shared
    @ObservedObject private var musicDock = MusicDockState.shared
    @ObservedObject private var copyVoice = CopyVoiceStore.shared

    private var isAdmin: Bool { app.me?.ops == true }

    private var matched: [MusicTrack] {
        let q = query.trimmingCharacters(in: .whitespaces)
        var list = tracks
        if !cat.isEmpty { list = list.filter { musicCategory($0) == cat } }
        guard !q.isEmpty else { return list }

        let tokens = q.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        return list.filter { track in
            let haystack = [
                track.title,
                track.artistText,
                musicCategory(track)
            ].joined(separator: " ")
            return tokens.allSatisfy {
                haystack.localizedCaseInsensitiveContains($0)
            }
        }
    }

    private var cats: [String] {
        let present = Set(tracks.map { musicCategory($0) })
        let preferred = [Tr("华语"), Tr("欧美"), Tr("日语"), Tr("韩语"), Tr("纯音乐"), Tr("其他")]
        var out = preferred.filter { present.contains($0) }
        out.append(contentsOf: present.subtracting(Set(out)).sorted())
        return out
    }

    private func musicCategory(_ track: MusicTrack) -> String {
        track.displayCategory
    }

    private var recommend: [MusicTrack] {
        var list = tracks
        if !query.trimmingCharacters(in: .whitespaces).isEmpty { return matched }

        list.sort { recRank($0.id) < recRank($1.id) }
        return Array(list.prefix(12))
    }

    private var homeLead: MusicTrack? {
        player.current ?? recommend.first
    }

    private var artists: [(String, String)] {
        var seen: [String: String] = [:]
        tracks.forEach { t in
            let name = (t.artist ?? "").isEmpty ? "未知歌手" : t.artist!
            if seen[name] == nil { seen[name] = t.cover ?? "" }
        }
        return seen.map { ($0.key, $0.value) }.sorted { $0.0 < $1.0 }
    }

    private func recRank(_ id: String) -> UInt64 {
        var h = UInt64(1469598103934665603)
        for b in id.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        return h
    }

    public var body: some View {
        if sendMode {
            libraryBody
        } else if showMusicLibrary {
            libraryBody
        } else {
            playerOnlyBody
        }
    }

    private var playerOnlyBody: some View {
        ZStack(alignment: .top) {
            MusicPlayingView(onExit: leaveListen,
                             onModeChange: selectCopyMode,
                             onSearch: openMusicLibrarySearch)

            if loading && tracks.isEmpty && player.current == nil {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(0.82)
                    .frame(width: 34, height: 34)
                    .background(.black.opacity(0.22), in: Circle())
                    .padding(.top, max(10, L.safeTop + 10))
                    .allowsHitTesting(false)
            }
        }
        .onAppear { bindDirectPlayerEntry() }
        .task {
            await refreshTracks(force: true)
            bindDirectPlayerEntry()
        }
    }

    private func bindDirectPlayerEntry() {
        guard !sendMode,
              player.current == nil,
              musicSheet.track == nil else { return }
        let pool = tracks.isEmpty
            ? API.shared.cachedMusicTracks()
            : tracks
        guard let first = (recommend.isEmpty ? pool : recommend).first else {
            return
        }
        var next = recommend.isEmpty ? pool : recommend
        if let index = next.firstIndex(where: { $0.id == first.id }) {
            next.swapAt(0, index)
        }
        player.setQueue(next, adaptive: true)
        musicSheet.open(first)
    }

    private var libraryBody: AnyView {
        let backdrop = AnyView(
            Group {
                if !sendMode && tab == 0 {
                    immersiveMusicBackdrop
                } else {
                    ZStack {
                        Color(uiColor: .systemGroupedBackground)
                            .ignoresSafeArea()
                        topAmbientGlow
                    }
                }
            }
        )
        let content = AnyView(musicList)
        let base = AnyView(
            ZStack(alignment: .top) {
                backdrop
                content
            }
            .background(
                (tab == 0 && !sendMode
                 ? Color.black
                 : Color(uiColor: .systemGroupedBackground))
                    .ignoresSafeArea()
            )
        )
        let chrome = AnyView(
            base
                .navigationTitle(Tr(sendMode
                                    ? "选择音乐"
                                    : (showMusicLibrary ? "音乐" : "听一听")))
                .navigationBarTitleDisplayMode(.inline)
                .navigationBarBackButtonHidden(true)
                .toolbar(.visible, for: .navigationBar)
                .toolbarBackground(.hidden, for: .navigationBar)
                .toolbarColorScheme(tab == 0 && !sendMode ? .dark : nil,
                                    for: .navigationBar)
                .toolbar { musicToolbar }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if !sendMode && player.current != nil {
                        MusicDockedPlayerBar(fadesBackgroundWhilePlaying: !isAdmin)
                            .padding(.horizontal, 10)
                            .padding(.bottom, 8)
                    }
                }
        )
        let lifecycle = AnyView(
            chrome
                .swipeBack { leaveLibrary() }
                .task {
                    await refreshTracks(force: true)
                }
                .fullScreenCover(item: $mine) { k in
                    ZStack {
                        NavigationStack {
                            MusicMinePage(kind: k).environmentObject(app)
                        }
                        .safeAreaInset(edge: .bottom, spacing: 0) {
                            if player.current != nil {
                                MusicDockedPlayerBar(
                                    fadesBackgroundWhilePlaying: !isAdmin
                                )
                                .padding(.horizontal, 10)
                                .padding(.bottom, 8)
                            }
                        }

                        if musicSheet.open {
                            MusicPlayingView(onExit: leaveMineAndListen)
                                .transition(.move(edge: .bottom))
                                .zIndex(60)
                        }
                    }
                    .animation(.easeOut(duration: 0.22), value: musicSheet.open)
                }
                .overlay {
                    if !sendMode && musicSheet.open && mine == nil {
                        MusicPlayingView(onExit: leaveListen)
                            .transition(.move(edge: .bottom))
                            .zIndex(60)
                    }
                }
                .animation(.easeOut(duration: 0.22), value: musicSheet.open)
        )
        let listeners = AnyView(
            lifecycle
                .onAppear {
                    if !sendMode { musicDock.attach() }
                }
                .onDisappear {
                    if !sendMode { musicDock.detach() }
                }
                .onChange(of: scenePhase) { phase in
                    guard phase == .active else { return }
                    Task { await refreshTracks() }
                    if tab == 2 { Task { await loadFriends() } }
                }
                .task(id: tab) {
                    guard tab == 2 else { return }
                    while !Task.isCancelled {
                        await loadFriends()
                        try? await Task.sleep(nanoseconds: 15_000_000_000)
                    }
                }
                .onReceive(NotificationCenter.default.publisher(
                    for: .chrisMusicPresenceChanged
                )) { _ in
                    guard tab == 2 else { return }
                    Task { await loadFriends() }
                }
        )
        return AnyView(
            listeners
                .sheet(isPresented: $showIconPick) {
                    PhotoPicker { img in
                        let id = iconPickFor
                        Task {
                            if let url = try? await API.shared.upload(image: img) {
                                try? await API.shared.manageSetIcon(
                                    kind: "music", id: id, cover: url
                                )
                                tracks = await API.shared.musicTracks()
                            }
                        }
                    }
                }
                .fileImporter(
                    isPresented: $showBatchPick,
                    allowedContentTypes: [UTType.item],
                    allowsMultipleSelection: true
                ) { result in
                    if case .success(let urls) = result { importFiles(urls) }
                }
                .fileImporter(
                    isPresented: $showFolderPick,
                    allowedContentTypes: [UTType.folder],
                    allowsMultipleSelection: false
                ) { result in
                    if case .success(let urls) = result, let dir = urls.first {
                        importFolder(dir)
                    }
                }
                .fullScreenCover(isPresented: $showKTVSearch) {
                    KTVSongPickerView(
                        tracks: tracks,
                        mode: copyVoice.mode,
                        myId: app.me?.id ?? "",
                        recentIds: musicLibrary.recents.map(\.id)
                    )
                }
        )
    }

    private func leaveListen() {
        MusicSheet.shared.close()
        showMusicLibrary = false
        if let onLeave {
            onLeave()
        } else {
            dismiss()
        }
    }

    private func leaveLibrary() {
        if !sendMode, showMusicLibrary {
            musicSearchFocused = false
            withAnimation(.easeOut(duration: 0.20)) {
                showMusicLibrary = false
            }
            return
        }
        leaveListen()
    }

    private func openMusicLibrarySearch() {
        guard !sendMode else { return }
        showKTVSearch = true
    }

    private func leaveMineAndListen() {
        MusicSheet.shared.close()
        mine = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
            leaveListen()
        }
    }

    @MainActor
    private func refreshTracks(force: Bool = false) async {
        if MusicStressFixture.isActive {
            tracks = MusicStressFixture.preview
            loading = false
            lastTracksRefresh = Date()
            if !sendMode { tab = 1 }
            return
        }
        if !force, Date().timeIntervalSince(lastTracksRefresh) < 15 { return }
        var fresh = await API.shared.musicTracks(mode: copyVoice.mode.rawValue)
        if fresh.isEmpty {
            await API.shared.loadEndpointList()
            fresh = await API.shared.musicTracks(mode: copyVoice.mode.rawValue)
        }
        if !fresh.isEmpty || tracks.isEmpty {
            tracks = fresh
        }
        lastTracksRefresh = Date()
        loading = false
        autoPlayCurrentModeIfNeeded()
    }

    private func autoPlayCurrentModeIfNeeded() {
        guard !sendMode, player.current == nil else { return }
        switch copyVoice.mode {
        case .standard:
            MusicPlayer.shared.playMode = 0
        case .fresh:
            MusicPlayer.shared.playMode = 2
        case .familiar:
            MusicPlayer.shared.playMode = 0
        }
        let selected = queue(for: copyVoice.mode)
        guard let first = selected.first else { return }
        MusicPlayer.shared.setQueue(selected, adaptive: true)
        MusicPlayer.shared.play(first)
        let selectedMode = copyVoice.mode
        Task {
            let refreshed = await API.shared.musicTracks(
                mode: selectedMode.rawValue
            )
            guard !refreshed.isEmpty else { return }
            tracks = refreshed
            MusicPlayer.shared.setQueue(queue(for: selectedMode))
        }
    }

    private var topAmbientGlow: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                RadialGradient(
                    colors: [OrbitTheme.jade.opacity(scheme == .dark ? 0.20 : 0.24), .clear],
                    center: .top,
                    startRadius: 8,
                    endRadius: 240
                )

                LinearGradient(
                    stops: [
                        .init(color: OrbitTheme.jade.opacity(scheme == .dark ? 0.06 : 0.05),
                              location: 0),
                        .init(color: Color.clear, location: 0.46),
                        .init(color: Color(uiColor: .systemGroupedBackground), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .frame(width: geo.size.width, height: 330)
        }
        .frame(height: 330)
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
    }

    private var immersiveMusicBackdrop: some View {
        ZStack {
            Color.black
            if let cover = homeLead?.cover, !cover.isEmpty {
                RemoteImage(path: cover, mode: .fill, maxSide: 420)
                    .blur(radius: 42, opaque: true)
                    .scaleEffect(1.12)
                    .drawingGroup()
                    .opacity(0.62)
            } else {
                RadialGradient(
                    colors: [OrbitTheme.jade.opacity(0.44), Color.black],
                    center: .topLeading,
                    startRadius: 20,
                    endRadius: 520
                )
            }
            LinearGradient(
                stops: [
                    .init(color: Color.black.opacity(0.10), location: 0),
                    .init(color: Color.black.opacity(0.42), location: 0.42),
                    .init(color: Color.black.opacity(0.78), location: 0.76),
                    .init(color: Color.black, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var musicList: some View {
        Group {
            if MusicStressFixture.isActive {
                MusicStressSongList(count: MusicStressFixture.count,
                                    trackAt: MusicStressFixture.track)
            } else if loading {
                VStack(spacing: 12) {
                    ProgressView()
                    Text(Tr("正在加载…"))
                        .font(pfStyled(size: 15))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if tracks.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "music.note.list")
                        .font(.system(size: 40, weight: .light))
                        .foregroundStyle(OrbitTheme.jade)
                    Text(Tr("曲库还没有歌（后台「音乐（听一听）」里传一首）"))
                        .font(pfStyled(size: 17))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 34)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        if !manageMode {
                            musicSearchBar
                                .padding(.horizontal, 16)
                                .padding(.top, query.isEmpty ? 6 : 10)
                                .padding(.bottom, query.isEmpty ? 8 : 12)
                        }

                        if !sendMode {
                            if tab != 0, query.isEmpty {
                                musicTabRail
                                    .padding(.top, 8)
                                    .padding(.bottom, 18)
                            }
                        }

                        if manageMode {
                            musicManagePanel
                                .padding(.horizontal, 16)
                                .padding(.bottom, 18)
                            musicSectionHeader(Tr("全部歌曲"))
                            ForEach(matched) { track in
                                premiumTrackRow(track)
                            }
                        } else if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            if matched.isEmpty {
                                musicSearchEmpty
                            } else {
                                musicSectionHeader(
                                    "\(matched.count) " + Tr("首歌曲")
                                )
                                ForEach(matched) { track in
                                    premiumTrackRow(track)
                                }
                            }
                        } else if sendMode {
                            musicSectionHeader(Tr("全部歌曲"))
                            ForEach(matched) { track in
                                premiumTrackRow(track)
                            }
                        } else if tab == 0 {
                            musicHomeContent
                        } else if tab == 1 {
                            musicCatalogContent
                        } else {
                            musicFriendsContent
                        }

                        Color.clear.frame(height: 34)
                    }
                }
                .refreshable {
                    tracks = await API.shared.musicTracks()
                    if tab == 2 { await loadFriends() }
                }
            }
        }
    }

    private var musicSearchBar: some View {
        let immersive = !sendMode && tab == 0
        let ink = immersive ? Color.white : C.label
        let secondaryInk = immersive
            ? Color.white.opacity(0.48)
            : C.subLabel
        let shape = RoundedRectangle(cornerRadius: 15, style: .continuous)

        return HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15.5, weight: .semibold))
                .foregroundStyle(secondaryInk)
                .frame(width: 21)

            TextField(
                "",
                text: $query,
                prompt: Text(Tr("搜索歌曲、歌手或分类"))
                    .foregroundColor(secondaryInk)
            )
            .focused($musicSearchFocused)
            .font(pfStyled(size: 15.5, weight: .regular))
            .foregroundStyle(ink)
            .tint(immersive ? .white : OrbitTheme.jade)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.search)
            .onSubmit {
                musicSearchFocused = false
                if let first = matched.first {
                    RecommendationEventStore.shared.record(first.id, .search)
                }
            }

            if !query.isEmpty {
                Button {
                    query = ""
                    UISelectionFeedbackGenerator().selectionChanged()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(secondaryInk)
                        .frame(width: 24, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("清空搜索"))
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 46)
        .background {
            ZStack {
                NativeMediaGlassSurface(
                    shape: AnyShape(shape),
                    interactive: true,
                    showsEdge: true
                )
                shape.fill(
                    immersive
                        ? Color.white.opacity(0.075)
                        : Color.white.opacity(scheme == .dark ? 0.045 : 0.24)
                )
            }
        }
        .overlay {
            shape.strokeBorder(
                immersive
                    ? Color.white.opacity(0.13)
                    : C.hairline.opacity(scheme == .dark ? 0.82 : 0.48),
                lineWidth: 0.7
            )
        }
        .contentShape(shape)
        .onTapGesture { musicSearchFocused = true }
        .accessibilityElement(children: .contain)
    }

    private var musicSearchEmpty: some View {
        VStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(OrbitTheme.jade.opacity(0.82))
            Text(Tr("没有找到歌曲"))
                .font(pfStyled(size: 17, weight: .semibold))
                .foregroundStyle(tab == 0 && !sendMode ? .white : C.label)
            Text(Tr("试试歌名、歌手、分类或更短的关键词"))
                .font(pfStyled(size: 13))
                .foregroundStyle(
                    tab == 0 && !sendMode
                        ? Color.white.opacity(0.48)
                        : C.subLabel
                )
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 86)
        .padding(.bottom, 40)
    }

    private var musicTabRail: some View {
        HStack(spacing: 28) {
            ForEach(Array([Tr("推荐"), Tr("音乐"), Tr("朋友")].enumerated()), id: \.offset) { index, title in
                Button {
                    withAnimation(.easeOut(duration: 0.18)) { tab = index }
                } label: {
                    VStack(spacing: 5) {
                        Text(title)
                            .font(pfStyled(size: 17, weight: tab == index ? .semibold : .regular))
                            .foregroundStyle(tab == index ? Color.primary : Color.secondary)
                        Capsule()
                            .fill(tab == index ? OrbitTheme.jade : Color.clear)
                            .frame(width: 18, height: 2.5)
                    }
                    .frame(height: 38, alignment: .bottom)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
    }

    @ViewBuilder
    private var musicHomeContent: some View {
        musicHomeContentHero
            .environment(\.colorScheme, .dark)
    }

    private var immersiveTabRail: some View {
        HStack(spacing: 3) {
            ForEach(Array([Tr("推荐"), Tr("音乐"), Tr("朋友")].enumerated()), id: \.offset) { index, title in
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
                        tab = index
                    }
                } label: {
                    Text(title)
                        .font(pfStyled(size: 13.5, weight: tab == index ? .semibold : .medium))
                        .foregroundStyle(tab == index ? Color.black : Color.white.opacity(0.82))
                        .padding(.horizontal, 14)
                        .frame(height: 30)
                        .background {
                            if tab == index {
                                Capsule(style: .continuous).fill(.white)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(C.floatingSurface, in: Capsule(style: .continuous))
        .overlay {
            Capsule(style: .continuous).stroke(.white.opacity(0.16), lineWidth: 0.6)
        }
    }

    private var discoveryArtworkSide: CGFloat {
        max(128, (L.width - 50) / 2)
    }

    private func discoveryCard(_ track: MusicTrack) -> some View {
        Button {
            choose(track)
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                ZStack(alignment: .bottomTrailing) {
                    MusicCover(path: track.cover ?? "",
                               size: discoveryArtworkSide,
                               radius: 16,
                               seed: track.artworkSeed)
                    if player.isPlaying(track.id) {
                        Image(systemName: "waveform")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(.black.opacity(0.34), in: Circle())
                            .padding(8)
                    }
                }

                Text(track.title)
                    .font(pfStyled(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(track.artistText)
                    .font(pfStyled(size: 12.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(track.displayCategory)
                    .font(pfStyled(size: 10.5, weight: .medium))
                    .foregroundStyle(OrbitTheme.jade.opacity(0.9))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var recommendationCardWidth: CGFloat {
        max(238, L.width - 72)
    }

    private func playRecommended(_ track: MusicTrack) {
        var queue = recommend
        if let index = queue.firstIndex(where: { $0.id == track.id }) {
            queue.swapAt(0, index)
        } else if queue.isEmpty {
            queue = [track]
        }
        MusicPlayer.shared.setQueue(queue, adaptive: true)
        MusicPlayer.shared.play(track)
        MusicSheet.shared.open(track)
    }

    private func recommendationHeroCard(_ track: MusicTrack) -> some View {
        let width = recommendationCardWidth
        let height = width * 0.75
        return Button {
            playRecommended(track)
        } label: {
            ZStack(alignment: .bottomLeading) {
                if (track.cover ?? "").isEmpty {
                    LinearGradient(
                        colors: [OrbitTheme.jade.opacity(0.92), Color(hex: 0x145E42)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                } else {
                    RemoteImage(path: track.cover ?? "", mode: .fill, maxSide: 1400)
                }

                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.46),
                        .init(color: .black.opacity(0.18), location: 0.68),
                        .init(color: .black.opacity(0.78), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text(track.displayCategory)
                        .font(pfStyled(size: 10.5, weight: .semibold))
                        .tracking(0.5)
                        .foregroundStyle(.white.opacity(0.68))
                        .textCase(.uppercase)
                    Text(track.title)
                        .font(pfStyled(size: 22, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    Text(track.artistText)
                        .font(pfStyled(size: 14, weight: .regular))
                        .foregroundStyle(.white.opacity(0.70))
                        .lineLimit(1)
                }
                .padding(16)
                .frame(width: width * 0.74, alignment: .leading)

                ZStack {
                    Circle().fill(C.floatingSurface)
                    Image(systemName: player.isPlaying(track.id) ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .offset(x: player.isPlaying(track.id) ? 0 : 1)
                }
                .frame(width: 44, height: 44)
                .padding(14)
                .frame(maxWidth: .infinity, maxHeight: .infinity,
                       alignment: .bottomTrailing)
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(.white.opacity(0.12), lineWidth: 0.6)
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func recentPlaybackCard(_ track: MusicTrack) -> some View {
        Button {
            playRecommended(track)
        } label: {
            HStack(spacing: 10) {
                MusicCover(path: track.cover ?? "",
                           size: 48,
                           radius: 8,
                           seed: track.artworkSeed)
                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title)
                        .font(pfStyled(size: 16, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(track.artistText)
                        .font(pfStyled(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .frame(width: 142, alignment: .leading)
            }
            .padding(.horizontal, 9)
            .frame(width: 224, height: 64)
            .background(C.controlSurface,
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var largeMusicCardSide: CGFloat {
        min(286, max(226, L.width * 0.68))
    }

    private var categoryGridSide: CGFloat {
        max(124, (L.width - 56) / 2)
    }

    private func categoryTracks(_ value: String) -> [MusicTrack] {
        value.isEmpty ? tracks : tracks.filter { musicCategory($0) == value }
    }

    private func categoryCover(_ value: String) -> String {
        categoryTracks(value).first(where: {
            !($0.cover ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        })?.cover ?? ""
    }

    private func openCategory(_ value: String) {
        cat = value
        withAnimation(.easeOut(duration: 0.18)) { tab = 1 }
        let list = categoryTracks(value)
        guard !list.isEmpty else { return }
        var shuffled = list.shuffled()
        if let first = shuffled.first {
            MusicPlayer.shared.setQueue(shuffled)
            MusicPlayer.shared.playMode = 2
            MusicPlayer.shared.play(first)
        }
    }

    private func playCategoryTrack(_ track: MusicTrack) {
        let list = categoryTracks(cat)
        var queue = list.shuffled()
        if let index = queue.firstIndex(where: { $0.id == track.id }) {
            queue.swapAt(0, index)
        } else if queue.isEmpty {
            queue = [track]
        }
        MusicPlayer.shared.setQueue(queue)
        MusicPlayer.shared.playMode = 2
        MusicPlayer.shared.play(track)
        MusicSheet.shared.open(track)
    }

    private func categoryLargeCard(_ value: String) -> some View {
        let cover = categoryCover(value)
        let count = categoryTracks(value).count
        return Button {
            openCategory(value)
        } label: {
            ZStack(alignment: .bottomLeading) {
                if cover.isEmpty {
                    LinearGradient(
                        colors: [OrbitTheme.jade.opacity(0.92),
                                 Color(hex: 0x126B48)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                } else {
                    RemoteImage(path: cover, mode: .fill, maxSide: 720)
                }

                LinearGradient(
                    colors: [.clear, .black.opacity(0.68)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(value)
                        .font(pfStyled(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    Text("\(count) " + Tr("首"))
                        .font(pfStyled(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))
                }
                .padding(13)

                if let current = player.current, musicCategory(current) == value {
                    Image(systemName: "waveform")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(.black.opacity(0.30), in: Circle())
                        .padding(10)
                        .frame(maxWidth: .infinity, maxHeight: .infinity,
                               alignment: .topTrailing)
                }
            }
            .frame(width: categoryGridSide, height: categoryGridSide)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(.white.opacity(0.13), lineWidth: 0.6)
            }
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func largeSongCard(_ track: MusicTrack) -> some View {
        let side = largeMusicCardSide
        return Button {
            playCategoryTrack(track)
        } label: {
            ZStack(alignment: .bottomLeading) {
                MusicCover(path: track.cover ?? "",
                           size: side,
                           radius: 22,
                           seed: track.artworkSeed)

                LinearGradient(
                    colors: [.clear, .black.opacity(0.10), .black.opacity(0.78)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 5) {
                    Text(track.displayCategory)
                        .font(pfStyled(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.72))
                        .textCase(.uppercase)
                    Text(track.title)
                        .font(pfStyled(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    Text(track.artistText)
                        .font(pfStyled(size: 13.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))
                        .lineLimit(1)
                }
                .padding(16)

                ZStack {
                    Circle().fill(C.floatingSurface)
                    Image(systemName: player.isPlaying(track.id) ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .offset(x: player.isPlaying(track.id) ? 0 : 1)
                }
                .frame(width: 42, height: 42)
                .padding(13)
                .frame(maxWidth: .infinity, maxHeight: .infinity,
                       alignment: .topTrailing)
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(.white.opacity(0.15), lineWidth: 0.7)
            }
            .shadow(color: .black.opacity(0.16), radius: 20, y: 10)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var musicHomeContentHero: some View {
        if let lead = homeLead {
            let heroHeight = isAdmin
                ? min(max(500, L.height * 0.58), 660)
                : min(max(610, L.height * 0.76), 780)
            let heroStops: [Gradient.Stop] = isAdmin
                ? [
                    .init(color: .black.opacity(0.08), location: 0),
                    .init(color: .clear, location: 0.30),
                    .init(color: .black.opacity(0.30), location: 0.58),
                    .init(color: .black.opacity(0.94), location: 1)
                ]
                : [
                    .init(color: .black.opacity(0.30), location: 0),
                    .init(color: .clear, location: 0.26),
                    .init(color: .black.opacity(0.12), location: 0.46),
                    .init(color: .black.opacity(0.48), location: 0.65),
                    .init(color: .black.opacity(0.96), location: 1)
                ]
            let isCurrent = player.current?.id == lead.id
            let lyrics = MusicLyrics.parse(
                lead.lyrics ?? "",
                duration: isCurrent ? player.total : 0
            )

            Button {
                MusicPlayer.shared.setQueue(isAdmin ? tracks : queue(for: copyVoice.mode))
                if !player.isPlaying(lead.id) { player.toggle(lead) }
                MusicSheet.shared.open(lead)
            } label: {
                ZStack(alignment: .bottomLeading) {
                    RemoteImage(path: lead.cover ?? "", mode: .fill, maxSide: 1600)
                        .frame(maxWidth: .infinity)
                        .frame(height: heroHeight)
                        .scaleEffect(isAdmin ? 1 : 1.035)
                        .clipped()

                    if !isAdmin {
                        HeroAtmosphere()
                            .frame(height: heroHeight)
                            .allowsHitTesting(false)
                    }

                    LinearGradient(
                        stops: heroStops,
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text(isCurrent ? Tr("正在播放")
                                           : (isAdmin ? Tr("为你推荐") : copyVoice.mode.name))
                                .font(pfStyled(size: 11.5, weight: .semibold))
                                .tracking(0.8)
                                .foregroundStyle(.white.opacity(0.86))
                                .textCase(.uppercase)
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.84))
                                .frame(width: 34, height: 34)
                                .background(.black.opacity(0.20), in: Circle())
                        }

                        Spacer(minLength: 24)

                        MusicHomeLyricPreview(
                            lines: lyrics,
                            isCurrent: isCurrent
                        )

                        HStack(alignment: .bottom, spacing: 18) {
                            VStack(alignment: .leading, spacing: 7) {
                                Text(lead.title)
                                    .font(pfStyled(size: 34, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .shadow(color: .black.opacity(0.36), radius: 18, y: 6)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.76)
                                Text(lead.artistText)
                                    .font(pfStyled(size: 15, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.72))
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 6)

                            ZStack {
                                Circle().fill(.white.opacity(0.94))
                                if player.loadingId == lead.id {
                                    ProgressView().tint(.black)
                                } else {
                                    Image(systemName: player.isPlaying(lead.id) ? "pause.fill" : "play.fill")
                                        .font(.system(size: 19, weight: .bold))
                                        .foregroundStyle(.black)
                                        .offset(x: player.isPlaying(lead.id) ? 0 : 1.5)
                                }
                            }
                            .frame(width: 58, height: 58)
                            .shadow(color: .black.opacity(0.24), radius: 16, y: 8)
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 64)
                    .padding(.bottom, 24)
                }
                .frame(height: heroHeight)
                .clipped()
            }
            .buttonStyle(.plain)
            .overlay(alignment: .top) {
                immersiveTabRail
                    .padding(.top, 12)
            }
        }

        if isAdmin {
            let editorial = recommend.filter { $0.id != homeLead?.id }
            if !editorial.isEmpty {
                musicSectionHeader(Tr("为你精选"))
                    .padding(.top, 14)
                immersiveEditorialRail(Array(editorial.prefix(16)))
            }

            musicSectionHeader(Tr("我的音乐"))
            musicLibraryCards
                .padding(.horizontal, 18)
                .padding(.bottom, 30)

            musicSectionHeader(Tr("继续播放"))
            LazyVStack(spacing: 0) {
                ForEach(Array(recommend.filter { $0.id != homeLead?.id }.prefix(6))) { track in
                    premiumTrackRow(track)
                }
            }
        }

        Button {
            withAnimation(.easeOut(duration: 0.18)) { tab = 1 }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "music.note.list")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(OrbitTheme.jade)
                    .frame(width: 30, height: 30)
                    .background(OrbitTheme.jade.opacity(0.10), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr("全部歌曲"))
                        .font(pfStyled(size: 15.5, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text("\(tracks.count) " + Tr("首"))
                        .font(pfStyled(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .frame(height: 62)
            .background(Color.primary.opacity(0.035),
                        in: RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 34)
    }

    @ViewBuilder
    private var musicHomeContentLegacy: some View {
        if let lead = homeLead {
            Button {
                if player.current?.id == lead.id {
                    player.toggle(lead)
                } else {
                    player.setQueue(tracks)
                    player.toggle(lead)
                }
                MusicSheet.shared.open(lead)
            } label: {
                ZStack(alignment: .bottomLeading) {
                    RemoteImage(path: lead.cover ?? "", mode: .fill, maxSide: 900)
                        .frame(height: 420)
                        .clipped()

                    LinearGradient(
                        stops: [
                            .init(color: .black.opacity(0.16), location: 0),
                            .init(color: .clear, location: 0.33),
                            .init(color: .black.opacity(0.34), location: 0.62),
                            .init(color: .black.opacity(0.94), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    RadialGradient(
                        colors: [Color.white.opacity(0.10), .clear],
                        center: .topTrailing,
                        startRadius: 6,
                        endRadius: 240
                    )

                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 8) {
                            Text(Tr(player.current == nil ? "今日精选" : "正在播放"))
                                .font(pfStyled(size: 12, weight: .semibold))
                                .tracking(0.8)
                                .foregroundStyle(.white.opacity(0.94))
                                .padding(.horizontal, 12)
                                .frame(height: 28)
                                .background(.black.opacity(0.22), in: Capsule())
                                .overlay(Capsule().stroke(.white.opacity(0.18), lineWidth: 0.7))

                            if !lead.displayCategory.isEmpty {
                                Text(lead.displayCategory)
                                    .font(pfStyled(size: 12, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.76))
                            }
                        }

                        Spacer(minLength: 24)

                        HStack(alignment: .bottom, spacing: 16) {
                            VStack(alignment: .leading, spacing: 7) {
                                Spacer(minLength: 0)
                                Text(lead.title)
                                    .font(pfStyled(size: 32, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.78)
                                    .shadow(color: .black.opacity(0.30), radius: 10, y: 4)
                                Text(lead.artistText)
                                    .font(pfStyled(size: 15, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.76))
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 8)

                            MusicPlayButton(
                                playing: player.isPlaying(lead.id),
                                loading: player.loadingId == lead.id,
                                size: 62,
                                tint: .white,
                                bg: OrbitTheme.jade.opacity(0.96)
                            )
                            .shadow(color: OrbitTheme.jade.opacity(0.34), radius: 18, y: 8)
                        }
                    }
                    .padding(24)
                }
                .frame(height: 420)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(Color.white.opacity(0.18), lineWidth: 0.8)
                }
                .shadow(color: .black.opacity(scheme == .dark ? 0.32 : 0.18),
                        radius: 28, y: 16)
                .padding(.horizontal, 16)
                .padding(.bottom, 26)
            }
            .buttonStyle(.plain)
        }

        musicLibraryCards
            .padding(.horizontal, 20)
            .padding(.bottom, 34)

        Button {
            withAnimation(.easeOut(duration: 0.18)) { tab = 1 }
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Tr("全部歌曲"))
                        .font(pfStyled(size: 17, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text("\(tracks.count) " + Tr("首") + " · " + Tr("查看完整曲库"))
                        .font(pfStyled(size: 12.5))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .frame(height: 66)
            .background(C.floatingSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.primary.opacity(0.06), lineWidth: 0.6)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
        .padding(.bottom, 38)
    }

    private var editorialCardWidth: CGFloat {
        min(340, max(272, L.width * 0.78))
    }

    private func immersiveEditorialRail(_ list: [MusicTrack]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 14) {
                ForEach(Array(list.enumerated()), id: \.element.id) { index, track in
                    immersiveEditorialCard(track, index: index)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 2)
        }
        .padding(.bottom, 30)
    }

    private func immersiveEditorialCard(_ track: MusicTrack, index: Int) -> some View {
        let width = editorialCardWidth
        let height = min(332, width * 0.94)
        return Button {
            playRecommended(track)
        } label: {
            ZStack(alignment: .bottomLeading) {
                if (track.cover ?? "").isEmpty {
                    LinearGradient(
                        colors: [OrbitTheme.jade.opacity(0.92), Color(hex: 0x101713)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                } else {
                    RemoteImage(path: track.cover ?? "", mode: .fill, maxSide: 1000)
                }

                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.04), location: 0),
                        .init(color: .clear, location: 0.34),
                        .init(color: .black.opacity(0.24), location: 0.64),
                        .init(color: .black.opacity(0.88), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                Text(String(format: "%02d", index + 1))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.74))
                    .padding(.horizontal, 9)
                    .frame(height: 26)
                    .background(.black.opacity(0.24), in: Capsule())
                    .overlay(Capsule().stroke(.white.opacity(0.14), lineWidth: 0.6))
                    .padding(16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity,
                           alignment: .topLeading)

                VStack(alignment: .leading, spacing: 8) {
                    Text(track.displayCategory.isEmpty ? Tr("精选") : track.displayCategory)
                        .font(pfStyled(size: 11, weight: .semibold))
                        .tracking(0.7)
                        .foregroundStyle(.white.opacity(0.64))
                        .textCase(.uppercase)

                    HStack(alignment: .bottom, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(track.title)
                                .font(pfStyled(size: 25, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                                .minimumScaleFactor(0.78)
                            Text(track.artistText)
                                .font(pfStyled(size: 14, weight: .medium))
                                .foregroundStyle(.white.opacity(0.70))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 6)
                        MusicPlayButton(
                            playing: player.isPlaying(track.id),
                            loading: player.loadingId == track.id,
                            size: 48,
                            tint: .black,
                            bg: .white.opacity(0.94)
                        )
                    }
                }
                .padding(20)
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(.white.opacity(0.16), lineWidth: 0.7)
            }
            .shadow(color: .black.opacity(0.34), radius: 24, y: 14)
            .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var musicLibraryCards: some View {
        HStack(spacing: 8) {
            ForEach(MusicMineKind.allCases) { kind in
                Button { mine = kind } label: {
                    VStack(alignment: .leading, spacing: 9) {
                        Image(systemName: kind.icon)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(OrbitTheme.jade)
                            .frame(width: 32, height: 32)
                            .background(OrbitTheme.jade.opacity(0.10), in: Circle())

                        Text(Tr(kind.title))
                            .font(pfStyled(size: 12.5, weight: .semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(libraryCount(kind))
                            .font(pfStyled(size: 10.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .frame(height: 104)
                    .background(Color.primary.opacity(0.035),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.primary.opacity(0.045), lineWidth: 0.5)
                    }
                    .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func libraryColors(_ kind: MusicMineKind) -> [Color] {
        switch kind {
        case .likes:
            return [Color(hex: 0xFF6B8B), Color(hex: 0xF43F5E)]
        case .recents:
            return [Color(hex: 0x60A5FA), Color(hex: 0x2563EB)]
        case .playlists:
            return [Color(hex: 0xB98CFF), Color(hex: 0x7A45D6)]
        }
    }

    private func libraryCount(_ kind: MusicMineKind) -> String {
        let count: Int
        switch kind {
        case .likes:
            let mine = app.me?.id ?? ""
            count = tracks.filter { ($0.likes ?? []).contains(mine) }.count
        case .recents:
            count = musicLibrary.recents.count
        case .playlists:
            count = musicLibrary.playlists.count
        }
        return "\(count) " + Tr("首")
    }

    private func musicSectionHeader(_ title: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(pfStyled(size: 20, weight: .bold))
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
    }

    private func musicMixCard(_ track: MusicTrack, rank: Int) -> some View {
        Button { choose(track) } label: {
            VStack(alignment: .leading, spacing: 9) {
                ZStack(alignment: .bottomTrailing) {
                    MusicCover(path: track.cover ?? "",
                               size: 184,
                               radius: 20,
                               seed: track.artworkSeed)
                        .shadow(color: .black.opacity(0.14), radius: 12, y: 7)

                    MusicPlayButton(
                        playing: player.isPlaying(track.id),
                        loading: player.loadingId == track.id,
                        size: 38,
                        tint: .white,
                        bg: .black.opacity(0.38)
                    )
                    .padding(9)
                }

                Text(track.title)
                    .font(pfStyled(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(track.artistText)
                    .font(pfStyled(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(width: 184, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var musicCatalogContent: some View {
        if cats.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    categoryChip(Tr("全部"), selected: cat.isEmpty) {
                        openCategory("")
                    }
                    ForEach(cats, id: \.self) { value in
                        categoryChip(value, selected: cat == value) {
                            openCategory(value)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 18)
        }

        HStack(spacing: 10) {
            Text(cat.isEmpty ? Tr("全部歌曲") : cat)
                .font(pfStyled(size: 19, weight: .bold))
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            Button {
                openCategory(cat)
            } label: {
                Label(Tr("随机播放"), systemImage: "shuffle")
                    .font(pfStyled(size: 12.5, weight: .semibold))
                    .foregroundStyle(OrbitTheme.jade)
                    .padding(.horizontal, 11)
                    .frame(height: 31)
                    .background(OrbitTheme.jade.opacity(0.10), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 14)

        if matched.isEmpty {
            Text(Tr("这个分类还没有歌曲"))
                .font(pfStyled(size: 14))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 50)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 14) {
                    ForEach(Array(matched.prefix(40))) { track in
                        largeSongCard(track)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 4)
            }
            .padding(.bottom, 28)
        }
    }

    private func categoryChip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.16)) { action() }
        } label: {
            VStack(spacing: 5) {
                Text(title)
                    .font(pfStyled(size: 14.5, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? Color.primary : Color.secondary)
                Capsule()
                    .fill(selected ? OrbitTheme.jade : Color.clear)
                    .frame(width: 14, height: 2)
            }
            .frame(height: 34)
        }
        .buttonStyle(.plain)
    }

    private func premiumTrackRow(_ track: MusicTrack, rank: Int? = nil) -> some View {
        Button {
            choose(track)
        } label: {
            HStack(spacing: 12) {
                if manageMode {
                    checkDot(track)
                        .frame(width: 24)
                } else if let rank {
                    Text(String(format: "%02d", rank))
                        .font(pfStyled(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(rank <= 3 ? OrbitTheme.jade : Color.secondary)
                        .frame(width: 26, alignment: .leading)
                }

                ZStack(alignment: .bottomTrailing) {
                    MusicCover(path: track.cover ?? "",
                               size: 56,
                               radius: 11,
                               seed: track.artworkSeed)
                    if player.isPlaying(track.id) {
                        Circle()
                            .fill(OrbitTheme.jade)
                            .frame(width: 18, height: 18)
                            .overlay {
                                Image(systemName: "waveform")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                            .offset(x: 3, y: 3)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(track.title)
                        .font(pfStyled(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(track.artistText)
                        .font(pfStyled(size: 13))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Text(track.displayCategory)
                        .font(pfStyled(size: 10.5, weight: .medium))
                        .foregroundStyle(OrbitTheme.jade.opacity(0.86))
                }

                Spacer(minLength: 8)

                if !manageMode {
                    if player.loadingId == track.id {
                        ProgressView().scaleEffect(0.72)
                    } else {
                        Image(systemName: player.isPlaying(track.id) ? "pause.fill" : "play.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(player.isPlaying(track.id) ? OrbitTheme.jade : Color.secondary)
                            .frame(width: 30, height: 30)
                    }
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            if app.me?.ops == true && !manageMode {
                Button {
                    iconPickFor = track.id
                    showIconPick = true
                } label: {
                    Label(Tr("更换封面"), systemImage: "photo.badge.plus")
                }
            }
        }
    }

    @ViewBuilder
    private var musicFriendsContent: some View {
        if friends.isEmpty {
            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(OrbitTheme.jade.opacity(0.10))
                        .frame(width: 84, height: 84)
                    Image(systemName: "person.2.wave.2.fill")
                        .font(.system(size: 32, weight: .medium))
                        .foregroundStyle(OrbitTheme.jade)
                }
                Text(Tr("朋友推荐还没有内容"))
                    .font(pfStyled(size: 17, weight: .semibold))
                Text(Tr("你在这一页放一首歌，好友的「朋友推荐」里就会看到你在听什么；\n反过来，好友在听的时候这里也会出现。"))
                    .font(pfStyled(size: 13))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 36)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 46)
        } else {
            musicSectionHeader(Tr("朋友正在听"))
            LazyVStack(spacing: 10) {
                ForEach(friends) { friend in
                    premiumFriendCard(friend)
                }
            }
            .padding(.horizontal, 16)
            Text(Tr("好友最近 2 小时在听的歌"))
                .font(pfStyled(size: 12))
                .foregroundStyle(.tertiary)
                .padding(.top, 14)
        }
    }

    private func premiumFriendCard(_ friend: FriendNowPlaying) -> some View {
        let track = friend.asTrack
        return Button {
            MusicPlayer.shared.toggle(track)
            MusicSheet.shared.open(track)
        } label: {
            HStack(spacing: 14) {
                ZStack(alignment: .bottomLeading) {
                    MusicCover(path: track.cover ?? "",
                               size: 68,
                               radius: 14,
                               seed: track.artworkSeed)
                    Avatar(path: friend.avatar ?? "", size: 28, radius: 14)
                        .overlay(Circle().stroke(Color(uiColor: .systemBackground), lineWidth: 2))
                        .offset(x: -6, y: 6)
                }
                .padding(.leading, 4)

                VStack(alignment: .leading, spacing: 5) {
                    Text(friend.name)
                        .nicknameStyle(.identity)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(track.title)
                        .font(pfStyled(size: 17, weight: .medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(track.artistText)
                        .font(pfStyled(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(friend.playing == false
                                  ? Color.secondary.opacity(0.45)
                                  : OrbitTheme.jade)
                            .frame(width: 6, height: 6)
                        Text(friend.playing == false ? Tr("已暂停") : Tr("正在听"))
                            .font(pfStyled(size: 11.5))
                            .foregroundStyle(.secondary)
                        if (friend.duration ?? 0) > 0 {
                            ProgressView(value: friend.liveProgress)
                                .progressViewStyle(.linear)
                                .tint(OrbitTheme.jade)
                                .frame(maxWidth: 92)
                        }
                    }
                }

                Spacer(minLength: 6)
                MusicPlayButton(
                    playing: player.isPlaying(track.id),
                    loading: player.loadingId == track.id,
                    size: 38,
                    tint: player.isPlaying(track.id) ? .white : OrbitTheme.jade,
                    bg: player.isPlaying(track.id)
                        ? OrbitTheme.jade : OrbitTheme.jade.opacity(0.11)
                )
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(C.floatingSurface,
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.primary.opacity(0.06), lineWidth: 0.6)
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var musicManagePanel: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                manageAction(Tr("导入文件"), icon: "doc.badge.plus") {
                    showBatchPick = true
                }
                manageAction(Tr("导入文件夹"), icon: "folder.badge.plus") {
                    showFolderPick = true
                }
            }
            Button {
                Task { await deletePicked() }
            } label: {
                HStack {
                    Image(systemName: "trash")
                    Text(Tr("删除选中") + " (\(pickedTracks.count))")
                    Spacer()
                }
                .font(pfStyled(size: 15, weight: .medium))
                .foregroundStyle(.red)
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(Color.red.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(pickedTracks.isEmpty)

            if !busyText.isEmpty {
                Text(busyText)
                    .font(pfStyled(size: 13))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(14)
        .background(C.floatingSurface,
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.primary.opacity(0.06), lineWidth: 0.6)
        }
    }

    private func manageAction(_ title: String, icon: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 9) {
                Image(systemName: icon)
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(OrbitTheme.jade)
                Text(title)
                    .font(pfStyled(size: 12, weight: .medium))
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 82)
            .background(Color(uiColor: .secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var nativeMineRow: some View {
        HStack(spacing: 0) {
            ForEach(MusicMineKind.allCases) { kind in
                Button {
                    mine = kind
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: kind.icon)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(OrbitTheme.jade)
                        Text(Tr(kind.title))
                            .font(pfStyled(size: 12))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if kind != MusicMineKind.allCases.last {
                    Divider().frame(height: 34)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func nativeTrackRow(_ track: MusicTrack) -> some View {
        Button {
            choose(track)
        } label: {
            HStack(spacing: 12) {
                if manageMode {
                    Image(systemName: pickedTracks.contains(track.id)
                          ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(pickedTracks.contains(track.id)
                                         ? OrbitTheme.jade : Color(uiColor: .secondaryLabel))
                }

                MusicCover(path: track.cover ?? "",
                           size: 54,
                           radius: 8,
                           seed: track.artworkSeed)

                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title)
                        .font(pfStyled(size: 17))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(track.artistText)
                        .font(pfStyled(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                if !manageMode {
                    MusicPlayButton(
                        playing: player.isPlaying(track.id),
                        loading: player.loadingId == track.id,
                        size: 32,
                        tint: player.isPlaying(track.id) ? .white : OrbitTheme.jade,
                        bg: player.isPlaying(track.id)
                            ? OrbitTheme.jade : OrbitTheme.jade.opacity(0.10)
                    )
                }
            }
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            if app.me?.ops == true && !manageMode {
                Button {
                    iconPickFor = track.id
                    showIconPick = true
                } label: {
                    Label(Tr("更换封面"), systemImage: "photo.badge.plus")
                }
            }
        }
    }

    private func nativeFriendRow(_ friend: FriendNowPlaying) -> some View {
        let track = friend.asTrack
        return Button {
            MusicPlayer.shared.toggle(track)
            MusicSheet.shared.open(track)
        } label: {
            HStack(spacing: 12) {
                Avatar(path: friend.avatar ?? "", size: 46, radius: 23)
                VStack(alignment: .leading, spacing: 3) {
                    Text(friend.name)
                        .nicknameStyle(.contact)
                    Text(friend.line)
                        .font(pfStyled(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                MusicPlayButton(
                    playing: player.isPlaying(track.id),
                    loading: player.loadingId == track.id,
                    size: 32,
                    tint: player.isPlaying(track.id) ? .white : OrbitTheme.jade,
                    bg: player.isPlaying(track.id)
                        ? OrbitTheme.jade : OrbitTheme.jade.opacity(0.10)
                )
            }
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func choose(_ track: MusicTrack) {
        if manageMode {
            if pickedTracks.contains(track.id) {
                pickedTracks.remove(track.id)
            } else {
                pickedTracks.insert(track.id)
            }
        } else if let onSend, sendMode {
            onSend(track)
            dismiss()
        } else {
            MusicPlayer.shared.setQueue(tracks)
            MusicPlayer.shared.toggle(track)
            MusicSheet.shared.open(track)
        }
    }

    @ToolbarContentBuilder
    private var musicToolbar: some ToolbarContent {
        ToolbarItem(placement: .navigationBarLeading) {
            HStack(spacing: 2) {
                Button {
                    leaveLibrary()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 38, height: 38)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("返回"))

                if !sendMode && !isAdmin {
                    Button {
                        showKTVSearch = true
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 16, weight: .semibold))
                            .frame(width: 36, height: 38)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("点歌台"))
                }
            }
        }

        ToolbarItem(placement: .navigationBarTrailing) {
            HStack(spacing: 10) {
                if !sendMode && !isAdmin {
                    copyModeMenu
                }

                if !sendMode && tab == 1 && cats.count > 1 {
                    Menu {
                        Button {
                            cat = ""
                        } label: {
                            if cat.isEmpty { Label(Tr("全部"), systemImage: "checkmark") }
                            else { Text(Tr("全部")) }
                        }
                        ForEach(cats, id: \.self) { value in
                            Button {
                                cat = value
                            } label: {
                                if cat == value { Label(value, systemImage: "checkmark") }
                                else { Text(value) }
                            }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                    .accessibilityLabel(Tr("筛选分类"))
                }

                if manageMode {
                    Button(Tr("完成")) {
                        manageMode = false
                        pickedTracks = []
                    }
                } else if app.me?.ops == true && !sendMode {
                    Button {
                        manageMode = true
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel(Tr("管理音乐"))
                }
            }
        }
    }

    private var copyModeMenu: some View {
        Menu {
            Section(Tr("语言模式")) {
                ForEach(CopyMode.allCases) { mode in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectCopyMode(mode)
                        }
                    } label: {
                        Label((copyVoice.mode == mode ? "✓ " : "") + mode.name,
                              systemImage: mode.symbol)
                    }
                }
            }
        } label: {
            ZStack {
                Circle()
                    .fill(C.floatingSurface)
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.16), OrbitTheme.jade.opacity(0.10)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Circle()
                    .stroke(
                        AngularGradient(
                            colors: [.white.opacity(0.50), OrbitTheme.jade.opacity(0.48),
                                     .white.opacity(0.16), .white.opacity(0.50)],
                            center: .center
                        ),
                        lineWidth: 0.8
                    )
                Image(systemName: copyVoice.mode.symbol)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(.primary)
                    .shadow(color: OrbitTheme.jade.opacity(0.28), radius: 4)
            }
            .frame(width: 34, height: 34)
            .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
            .contentShape(Circle())
        }
        .accessibilityLabel(Tr("语言模式"))
        .accessibilityValue(copyVoice.mode.name)
    }

    private func selectCopyMode(_ mode: CopyMode) {
        MusicPlayer.shared.recordPlaybackOutcome()
        copyVoice.mode = mode
        guard !sendMode, !tracks.isEmpty else { return }

        switch mode {
        case .standard:
            MusicPlayer.shared.playMode = 0
        case .fresh:
            MusicPlayer.shared.playMode = 2
        case .familiar:
            MusicPlayer.shared.playMode = 0
        }
        let selected = queue(for: mode)
        guard let first = selected.first else { return }
        MusicPlayer.shared.setQueue(selected, adaptive: true)
        MusicPlayer.shared.play(first)
    }

    private func queue(for mode: CopyMode) -> [MusicTrack] {
        recommendedMusicQueue(tracks,
                              mode: mode,
                              listeningModeID: MusicListeningModes.savedID(),
                              myId: app.me?.id ?? "",
                              recentIds: musicLibrary.recents.map(\.id))
    }

    @ViewBuilder
    private var content: some View {

        Group {
        if loading {
            HStack(spacing: 10) { ProgressView(); Text(Tr("正在加载…")).font(pf(15)).foregroundColor(C.subLabel) }
                .frame(maxWidth: .infinity).frame(height: 100)
            Spacer(minLength: 0)
        } else if tracks.isEmpty {
            VStack(spacing: 7) {
                Image(systemName: "music.note.list")
                    .font(.system(size: 30, weight: .light)).foregroundColor(C.subLabel)
                Text(Tr("曲库还没有歌（后台「音乐（听一听）」里传一首）"))
                    .font(pf(14)).foregroundColor(C.subLabel)
                    .multilineTextAlignment(.center).padding(.horizontal, 30)
            }
            .frame(maxWidth: .infinity).padding(.top, 60)
            Spacer(minLength: 0)
        } else {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    if tab == 0 {

                        HStack(spacing: 8) {
                            Text(Tr("全部歌曲")).font(pf(17, .semibold)).foregroundColor(C.label)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 8)

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                                            GridItem(.flexible(), spacing: 12)], spacing: 14) {
                            ForEach(Array(tracks.enumerated()), id: \.element.id) { i, t in
                                bigCard(t, rank: i + 1, wide: true)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 4)

                        if artists.count > 1 {
                            HStack {
                                Text(Tr("音乐人")).font(pf(17, .semibold)).foregroundColor(C.label)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 16).padding(.top, 20).padding(.bottom, 10)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 16) {
                                    ForEach(Array(artists.enumerated()), id: \.offset) { _, a in
                                        VStack(spacing: 6) {
                                            MusicCover(path: a.1,
                                                       size: 58,
                                                       radius: 29,
                                                       seed: a.0)
                                            Text(a.0).font(pf(12.5)).foregroundColor(C.label).lineLimit(1)
                                                .frame(width: 68)
                                        }
                                    }
                                }
                                .padding(.horizontal, 16)
                            }
                            .padding(.bottom, 10)
                        }
                    } else if tab == 1 {

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                                            GridItem(.flexible(), spacing: 12)], spacing: 14) {
                            ForEach(Array(matched.enumerated()), id: \.offset) { _, t in
                                bigCard(t, rank: nil, wide: true)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                    } else {

                        if !friends.isEmpty {
                            ForEach(Array(friends.enumerated()), id: \.element.id) { _, f in
                                friendRow(f)
                            }
                            Text(Tr("好友最近 2 小时在听的歌"))
                                .font(pf(12)).foregroundColor(C.subLabel.opacity(0.8))
                                .frame(maxWidth: .infinity)
                                .padding(.top, 14)
                        } else {
                            VStack(spacing: 8) {
                                Text(Tr("朋友推荐还没有内容")).font(pf(14)).foregroundColor(C.subLabel)
                                Text(Tr("你在这一页放一首歌，好友的「朋友推荐」里就会看到你在听什么；\n反过来，好友在听的时候这里也会出现。"))
                                    .font(pf(12.5)).foregroundColor(C.subLabel.opacity(0.8))
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity).padding(.top, 50)
                        }
                    }
                    Spacer().frame(height: 24)
                }
            }
            .background(C.pageBg)
        }
        }

        .task { await loadFriends() }
        .onChange(of: tab) { t in if t == 2 { Task { await loadFriends() } } }

        .sheet(isPresented: $showIconPick) {
            PhotoPicker { img in
                let id = iconPickFor
                Task {
                    if let url = try? await API.shared.upload(image: img) {
                        try? await API.shared.manageSetIcon(kind: "music", id: id, cover: url)
                        tracks = await API.shared.musicTracks()
                    }
                }
            }
        }

        .fileImporter(isPresented: $showBatchPick, allowedContentTypes: [.item],
                      allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { importFiles(urls) }
        }
        .fileImporter(isPresented: $showFolderPick, allowedContentTypes: [.folder],
                      allowsMultipleSelection: false) { result in
            if case .success(let urls) = result, let dir = urls.first { importFolder(dir) }
        }
    }

    private let audioExts: Set<String> = ["mp3", "m4a", "flac", "wav", "aac", "ogg", "oga",
                                          "opus", "ape", "wma", "aiff", "aif", "amr", "mka", "mp4"]

    private func deletePicked() async {
        let ids = Array(pickedTracks)
        guard !ids.isEmpty else { return }
        do {
            try await API.shared.manageRemoveMusic(ids: ids)
            pickedTracks = []
            busyText = Tr("已删除 ") + "\(ids.count)" + Tr(" 首")
            tracks = await API.shared.musicTracks()
        } catch {
            busyText = (error as? APIError)?.errorDescription ?? "删除失败"
        }
    }

    private func importFolder(_ dir: URL) {
        let ok = dir.startAccessingSecurityScopedResource()
        if !ok { busyText = Tr("读不到这个文件夹"); return }
        var files: [URL] = []
        if let e = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: nil) {
            for case let u as URL in e where audioExts.contains(u.pathExtension.lowercased()) {
                files.append(u)
            }
        }
        guard !files.isEmpty else {
            dir.stopAccessingSecurityScopedResource()
            busyText = Tr("这个文件夹里没找到音频文件")
            return
        }
        importFiles(files, holding: dir)
    }

    private func importFiles(_ urls: [URL], holding: URL? = nil) {
        let list = urls.filter { audioExts.contains($0.pathExtension.lowercased()) }
        guard !list.isEmpty else {
            holding?.stopAccessingSecurityScopedResource()
            busyText = Tr("没找到能导入的音频文件")
            return
        }
        Task {
            defer { holding?.stopAccessingSecurityScopedResource() }
            var done = 0
            for u in list {
                let scoped = u.startAccessingSecurityScopedResource()
                defer { if scoped { u.stopAccessingSecurityScopedResource() } }
                do {
                    let raw = try Data(contentsOf: u)
                    if raw.count > 60 * 1024 * 1024 { done += 1; continue }
                    let payload: [String: Any] = [
                        "dataUrl": "data:" + musicMimeFor(u.lastPathComponent) + ";base64," + raw.base64EncodedString(),
                        "filename": u.lastPathComponent
                    ]
                    let r = try await API.shared.rawUpload(payload)
                    try await API.shared.manageSaveMusic(id: "",
                                                         title: u.deletingPathExtension().lastPathComponent,
                                                         artist: "", cover: "", url: r.url, lyrics: "")
                } catch { }
                done += 1
                busyText = Tr("正在导入 ") + "\(done)/\(list.count)"
            }
            busyText = Tr("导入完成 ") + "\(done)/\(list.count)"
            tracks = await API.shared.musicTracks()
        }
    }

    private func musicMimeFor(_ name: String) -> String {
        switch (name as NSString).pathExtension.lowercased() {
        case "mp3": return "audio/mpeg"
        case "m4a", "m4r", "mp4", "aac": return "audio/mp4"
        case "wav": return "audio/wav"
        case "flac": return "audio/flac"
        case "ogg", "oga", "opus": return "audio/ogg"
        case "aiff", "aif": return "audio/aiff"
        default: return "application/octet-stream"
        }
    }

    private func friendRow(_ f: FriendNowPlaying) -> some View {
        let t = f.asTrack
        return Button {
            MusicPlayer.shared.toggle(t)
            MusicSheet.shared.open(t)
        } label: {
            HStack(spacing: 12) {
                Avatar(path: f.avatar ?? "", size: 52, radius: 12)
                VStack(alignment: .leading, spacing: 4) {
                    Text(f.name).font(pf(16, .medium)).foregroundColor(C.label).lineLimit(1)
                    Text(f.line)
                        .font(pf(12.5)).foregroundColor(C.subLabel).lineLimit(1)
                }
                Spacer(minLength: 6)
                playDot(playing: player.isPlaying(t.id), loading: player.loadingId == t.id)
            }
            .padding(.horizontal, 12).frame(height: 78)
            .background(cardFace)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16).padding(.vertical, 5)
    }

    private var cardFace: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(C.cardBg)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(C.hairline.opacity(scheme == .dark ? 1 : 0.65), lineWidth: 0.5)
            )
            .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.06), radius: 7, x: 0, y: 2)
    }

    private func playDot(playing: Bool, loading: Bool) -> some View {
        MusicPlayButton(playing: playing, loading: loading, size: 34,
                        tint: playing ? .white : C.green,
                        bg: playing ? C.green : C.green.opacity(0.12))
    }

    private func rankBadge(_ n: Int) -> some View {
        let c: Color = n == 1 ? Color(hex: 0xFA3B4B)
            : (n == 2 ? Color(hex: 0xFF8A00) : (n == 3 ? Color(hex: 0xF7B500) : Color.black.opacity(0.45)))
        return Text("\(n)")
            .font(pf(11, .bold))
            .foregroundColor(.white)
            .frame(width: 19, height: 19)
            .background(Circle().fill(c))
            .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 1.2))
            .offset(x: -5, y: -5)
    }

    private func checkDot(_ t: MusicTrack) -> some View {
        Image(systemName: pickedTracks.contains(t.id) ? "checkmark.circle.fill" : "circle")
            .font(.system(size: 21))
            .foregroundColor(pickedTracks.contains(t.id) ? C.green : C.subLabel)
    }

    private func iconPickDot(_ t: MusicTrack) -> some View {
        Button {
            iconPickFor = t.id
            showIconPick = true
        } label: {
            Image(systemName: "photo.badge.plus")
                .font(.system(size: 17))
                .foregroundColor(C.green)
                .frame(width: 34, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func loadFriends() async {
        if let fresh = await API.shared.friendsNowPlaying() {
            friends = fresh
            friendsLoaded = true
        }
    }

    private func row(_ t: MusicTrack, rank: Int? = nil) -> some View {
        rowBody(t, rank: rank)
    }

    private func bigCard(_ t: MusicTrack, rank: Int? = nil, wide: Bool = false) -> some View {

        let gridSide: CGFloat = max(120, (L.width - 16 * 2 - 12) / 2)
        let side: CGFloat = wide ? gridSide : 186
        return Button {
            if manageMode {
                if pickedTracks.contains(t.id) { pickedTracks.remove(t.id) }
                else { pickedTracks.insert(t.id) }
            } else if let onSend, sendMode {
                onSend(t)
                dismiss()
            } else {
                MusicPlayer.shared.setQueue(tracks)
                MusicPlayer.shared.toggle(t)
                MusicSheet.shared.open(t)
            }
        } label: {
            VStack(alignment: .leading, spacing: 7) {
                ZStack(alignment: .topLeading) {
                    MusicCover(path: t.cover ?? "",
                               size: side,
                               radius: 14,
                               seed: t.artworkSeed)
                    if let rank { rankBadge(rank) }

                    MusicPlayButton(playing: player.isPlaying(t.id), loading: player.loadingId == t.id,
                                    size: 38, tint: .white, bg: Color.black.opacity(0.42))
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                }
                Text(t.title).font(pf(15, .medium)).foregroundColor(C.label).lineLimit(1)
                Text(t.artistText).font(pf(12.5)).foregroundColor(C.subLabel).lineLimit(1)
            }
            .frame(width: side, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func rowBody(_ t: MusicTrack, rank: Int? = nil) -> some View {
        Button {
            if manageMode {
                if pickedTracks.contains(t.id) { pickedTracks.remove(t.id) }
                else { pickedTracks.insert(t.id) }
            } else if let onSend, sendMode {
                onSend(t)
                dismiss()
            } else {

                MusicPlayer.shared.setQueue(tracks)
                MusicPlayer.shared.toggle(t)
                MusicSheet.shared.open(t)
            }
        } label: {
            HStack(spacing: 12) {
                if manageMode { checkDot(t) }
                ZStack(alignment: .topLeading) {
                    MusicCover(path: t.cover ?? "",
                               size: 58,
                               radius: 12,
                               seed: t.artworkSeed)

                    if let rank, !manageMode { rankBadge(rank) }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(t.title).font(pf(16, .medium)).foregroundColor(C.label).lineLimit(1)
                    Text(t.artistText).font(pf(12.5)).foregroundColor(C.subLabel).lineLimit(1)
                }
                Spacer(minLength: 8)
                playDot(playing: player.isPlaying(t.id), loading: player.loadingId == t.id)

                if app.me?.ops == true && !manageMode { iconPickDot(t) }
            }
            .padding(.horizontal, 12).frame(height: 78)
            .background(cardFace)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16).padding(.vertical, 5)
    }

}

private struct HeroAtmosphere: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [OrbitTheme.jade.opacity(0.30), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: max(geo.size.width, geo.size.height) * 0.46
                        )
                    )
                    .frame(width: geo.size.width * 1.28,
                           height: geo.size.width * 1.28)
                    .offset(x: geo.size.width * 0.10,
                            y: -geo.size.height * 0.10)

                Ellipse()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0xFFB45B).opacity(0.16), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: geo.size.width * 0.46
                        )
                    )
                    .frame(width: geo.size.width * 0.94,
                           height: geo.size.height * 0.42)
                    .offset(x: -geo.size.width * 0.08,
                            y: geo.size.height * 0.18)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .blendMode(.screen)
            .drawingGroup(opaque: false, colorMode: .linear)
        }
    }
}

struct KTVSongPickerView: View {
    let tracks: [MusicTrack]
    let mode: CopyMode
    let myId: String
    let recentIds: [String]

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var query = ""
    @State private var category = ""
    @State private var selected: MusicTrack?
    @State private var exposedIds = Set<String>()
    @FocusState private var searchFocused: Bool
    @State private var indexedTracks: [KTVIndexedTrack] = []
    @State private var filteredTracks: [MusicTrack] = []
    @State private var categoryValues: [String] = []
    @State private var filterTask: Task<Void, Never>?

    private struct KTVIndexedTrack {
        let track: MusicTrack
        let searchText: String
        let category: String
    }

    private var results: [MusicTrack] { filteredTracks }
    private var categories: [String] { categoryValues }

    var body: some View {
        ZStack {
            ktvBackdrop

            VStack(spacing: 0) {
                header
                searchField
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                categoryRail
                    .padding(.top, 8)

                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 9) {
                        if results.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "music.note.list")
                                    .font(.system(size: 34, weight: .light))
                                Text(Tr("没有找到歌曲"))
                                    .font(pfStyled(size: 17, weight: .semibold))
                                Text(Tr("换个关键词试试"))
                                    .font(pfStyled(size: 13.5))
                                    .foregroundStyle(.secondary)
                            }
                            .foregroundStyle(.white.opacity(0.72))
                            .frame(maxWidth: .infinity)
                            .padding(.top, 90)
                        } else {
                            ForEach(results.indices, id: \.self) { index in
                                let track = results[index]
                                songRow(track, index: index + 1)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 120)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            selectionDock
        }
        .statusBarHidden(false)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            filteredTracks = tracks
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                searchFocused = true
            }
        }
        .task(id: tracks.count) {
            await rebuildSearchIndex()
        }
        .onChange(of: query) { _ in
            scheduleFilter()
        }
        .onChange(of: category) { _ in
            scheduleFilter()
        }
        .onDisappear {
            filterTask?.cancel()
        }
    }

    @MainActor
    private func rebuildSearchIndex() async {
        let source = tracks
        filteredTracks = source
        let built = await Task.detached(priority: .userInitiated) {
            var seen = Set<String>()
            var categoryRows: [String] = []
            var rows: [KTVSongPickerView.KTVIndexedTrack] = []
            rows.reserveCapacity(source.count)
            for track in source {
                let displayCategory = track.displayCategory
                if !displayCategory.isEmpty,
                   seen.insert(displayCategory).inserted {
                    categoryRows.append(displayCategory)
                }
                let searchText = [
                    track.title,
                    track.artistText,
                    displayCategory
                ].joined(separator: " ").lowercased()
                rows.append(
                    KTVIndexedTrack(
                        track: track,
                        searchText: searchText,
                        category: displayCategory
                    )
                )
            }
            return (
                rows,
                categoryRows.sorted {
                    $0.localizedStandardCompare($1)
                        == .orderedAscending
                }
            )
        }.value
        guard !Task.isCancelled else { return }
        indexedTracks = built.0
        categoryValues = built.1
        scheduleFilter(immediate: true)
    }

    private func scheduleFilter(immediate: Bool = false) {
        filterTask?.cancel()
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        let activeCategory = category
        let source = indexedTracks
        guard !source.isEmpty else {
            filteredTracks = tracks
            return
        }
        filterTask = Task { @MainActor in
            if !immediate, !key.isEmpty {
                try? await Task.sleep(nanoseconds: 110_000_000)
            }
            guard !Task.isCancelled else { return }
            let next: [MusicTrack]
            if key.isEmpty && activeCategory.isEmpty {
                next = tracks
            } else {
                next = source.lazy.compactMap { row in
                    guard activeCategory.isEmpty
                            || row.category == activeCategory else {
                        return nil
                    }
                    guard key.isEmpty
                            || row.searchText.contains(key) else {
                        return nil
                    }
                    return row.track
                }
            }
            guard !Task.isCancelled else { return }
            filteredTracks = next
        }
    }

    private var ktvBackdrop: some View {
        ZStack {
            Color(hex: 0x070B0A)
            RadialGradient(
                colors: [OrbitTheme.jade.opacity(scheme == .dark ? 0.34 : 0.26), .clear],
                center: .topLeading,
                startRadius: 16,
                endRadius: 430
            )
            RadialGradient(
                colors: [Color(hex: 0xFFB45B).opacity(0.12), .clear],
                center: .bottomTrailing,
                startRadius: 8,
                endRadius: 360
            )
            LinearGradient(
                colors: [.black.opacity(0.04), .black.opacity(0.55)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 38, height: 38)
                    .background(.white.opacity(0.10), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("关闭"))

            VStack(alignment: .leading, spacing: 2) {
                Text(Tr("点歌台"))
                    .font(pfStyled(size: 23, weight: .bold, design: .rounded))
                Text("\(mode.name) · \(tracks.count) " + Tr("首"))
                    .font(pfStyled(size: 11.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.56))
            }
            Spacer(minLength: 0)
            Image(systemName: "mic.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(OrbitTheme.jade)
                .frame(width: 38, height: 38)
                .background(OrbitTheme.jade.opacity(0.12), in: Circle())
                .overlay(Circle().stroke(OrbitTheme.jade.opacity(0.24), lineWidth: 0.7))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(0.52))
            TextField("", text: $query,
                      prompt: Text(Tr("搜索歌名、歌手或分类"))
                        .foregroundColor(.white.opacity(0.42)))
                .focused($searchFocused)
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .foregroundStyle(.white)
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.white.opacity(0.42))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 13)
        .frame(height: 46)
        .background(C.floatingSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 0.7)
        }
    }

    private var categoryRail: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                categoryChip("", Tr("全部"))
                ForEach(categories, id: \.self) { value in
                    categoryChip(value, value)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 3)
        }
    }

    private func categoryChip(_ value: String, _ title: String) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.16)) { category = value }
        } label: {
            Text(title)
                .font(pfStyled(size: 13, weight: category == value ? .semibold : .medium))
                .foregroundStyle(category == value ? Color.black : Color.white.opacity(0.72))
                .padding(.horizontal, 13)
                .frame(height: 31)
                .background(
                    category == value ? Color.white : Color.white.opacity(0.08),
                    in: Capsule(style: .continuous)
                )
        }
        .buttonStyle(.plain)
    }

    private func songRow(_ track: MusicTrack, index: Int) -> some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                selected = track
            }
            RecommendationEventStore.shared.record(track.id, .click)
            if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                RecommendationEventStore.shared.record(track.id, .search)
            }
            UISelectionFeedbackGenerator().selectionChanged()
        } label: {
            HStack(spacing: 12) {
                Text(String(format: "%02d", index))
                    .font(pfStyled(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(selected?.id == track.id ? OrbitTheme.jade : .white.opacity(0.34))
                    .frame(width: 22)

                MusicCover(path: track.cover ?? "",
                           size: 54,
                           radius: 10,
                           seed: track.artworkSeed)

                VStack(alignment: .leading, spacing: 5) {
                    Text(track.title)
                        .font(pfStyled(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        Text(track.artistText)
                            .lineLimit(1)
                        Text("·")
                        Text(track.displayCategory)
                            .lineLimit(1)
                    }
                    .font(pfStyled(size: 12))
                    .foregroundStyle(.white.opacity(0.52))
                }

                Spacer(minLength: 8)
                Image(systemName: selected?.id == track.id ? "checkmark.circle.fill" : "plus.circle.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(selected?.id == track.id ? OrbitTheme.jade : .white.opacity(0.32))
            }
            .padding(.horizontal, 12)
            .frame(height: 74)
            .background(
                selected?.id == track.id ? OrbitTheme.jade.opacity(0.10) : Color.white.opacity(0.045),
                in: RoundedRectangle(cornerRadius: 15, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .stroke(selected?.id == track.id
                            ? OrbitTheme.jade.opacity(0.42)
                            : Color.white.opacity(0.07),
                            lineWidth: 0.7)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onAppear {
            if exposedIds.insert(track.id).inserted {
                RecommendationEventStore.shared.record(track.id, .exposure)
            }
        }
    }

    private var selectionDock: some View {
        HStack(spacing: 12) {
            if let selected {
                MusicCover(path: selected.cover ?? "",
                           size: 44,
                           radius: 9,
                           seed: selected.artworkSeed)
                VStack(alignment: .leading, spacing: 3) {
                    Text(selected.title)
                        .font(pfStyled(size: 15, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(selected.artistText)
                        .font(pfStyled(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                Button {
                    startSinging(selected)
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "mic.fill")
                        Text(Tr("开始演唱"))
                    }
                    .font(pfStyled(size: 14.5, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16)
                    .frame(height: 42)
                    .background(
                        LinearGradient(
                            colors: [Color(hex: 0xDDF7B7), OrbitTheme.jade],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Capsule(style: .continuous)
                    )
                }
                .buttonStyle(.plain)
            } else {
                Image(systemName: "hand.tap.fill")
                    .foregroundStyle(OrbitTheme.jade)
                Text(Tr("先选一首歌"))
                    .font(pfStyled(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.72))
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 64)
        .background(C.floatingSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.13), lineWidth: 0.7)
        }
        .shadow(color: .black.opacity(0.22), radius: 18, y: 8)
        .padding(.horizontal, 10)
        .padding(.bottom, max(8, L.safeBottom * 0.32))
    }

    private func startSinging(_ track: MusicTrack) {
        MusicPlayer.shared.recordPlaybackOutcome()
        switch mode {
        case .standard:
            MusicPlayer.shared.playMode = 0
        case .fresh:
            MusicPlayer.shared.playMode = 2
        case .familiar:
            MusicPlayer.shared.playMode = 0
        }
        var queue = recommendedMusicQueue(
            tracks,
            mode: mode,
            listeningModeID: MusicListeningModes.savedID(),
            myId: myId,
            recentIds: recentIds
        )
        queue.removeAll { $0.id == track.id }
        queue.insert(track, at: 0)
        MusicPlayer.shared.setQueue(queue)
        MusicPlayer.shared.play(track)
        dismiss()
    }
}

@MainActor
public final class MusicSheet: ObservableObject {
    public static let shared = MusicSheet()
    @Published public var open = false
    @Published public var track: MusicTrack?
    public func open(_ t: MusicTrack) { track = t; open = true }
    public func close() { open = false }

    public func applyLike(id: String,
                          myId: String,
                          liked: Bool,
                          count: Int) {
        guard var t = track, t.id == id else { return }
        var list = t.likes ?? []
        if liked {
            if !list.contains(myId) { list.append(myId) }
        } else {
            list = list.filter { $0 != myId }
        }
        t.likes = list
        t.likeCount = count
        track = t
    }
}

private struct MusicPresenceSeal: View {
    let playing: Bool

    private let jade = Color(hex: 0x51E8AE)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive

    var body: some View {
        ZStack {
            Circle()
                .fill(jade.opacity(playing ? 0.18 : 0.08))
                .frame(width: 52, height: 52)
                .blur(radius: 12)
                .drawingGroup()

            NativeMediaGlassSurface(
                shape: AnyShape(Circle()),
                interactive: true,
                showsEdge: true
            )
                .frame(width: 42, height: 42)

            TimelineView(
                .animation(
                    minimumInterval: 1.0 / 12.0,
                    paused: !playing
                        || reduceMotion
                        || !surfaceMotionActive
                )
            ) { timeline in
                let time = timeline.date.timeIntervalSinceReferenceDate
                Circle()
                    .trim(from: 0.08, to: 0.54)
                    .stroke(jade.opacity(playing ? 0.82 : 0.28),
                            style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    .frame(width: 31, height: 31)
                    .rotationEffect(.degrees(playing ? time * 54 : 0))

                HStack(alignment: .center, spacing: 2.4) {
                    ForEach(0..<5, id: \.self) { index in
                        let wave = (sin(time * 5.4 + Double(index) * 1.18) + 1) / 2
                        let energy = playing
                            ? 0.56 * (0.32 + wave * 0.68)
                            : 0.16
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.94), jade],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 1.8, height: 5 + energy * 13)
                    }
                }
                .shadow(color: jade.opacity(0.34), radius: 4)
            }
        }
        .frame(width: 52, height: 52)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct MusicTransportOrbit: View {
    let playing: Bool
    let tint: Color
    let size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 1.0 / 12.0,
                paused: !playing || reduceMotion || !surfaceMotionActive
            )
        ) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let pulse = playing
                ? CGFloat((sin(time * 2.35) + 1) * 0.5)
                : 0

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                ZStack {
                    MusicTriangleFacet()
                        .fill(tint.opacity(playing ? 0.025 + pulse * 0.025 : 0.018))

                    MusicTriangleFacet()
                        .stroke(
                            LinearGradient(
                                colors: [
                                    tint.opacity(playing ? 0.56 : 0.28),
                                    Color.white.opacity(playing ? 0.12 : 0.06),
                                    tint.opacity(playing ? 0.20 : 0.12)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            style: StrokeStyle(lineWidth: 0.85,
                                               lineJoin: .round)
                        )

                    MusicTriangleFacet()
                        .fill(tint.opacity(playing ? 0.42 + pulse * 0.28 : 0.20))
                        .frame(width: 5, height: 5)
                        .position(x: w * 0.5, y: 4)

                    MusicTriangleFacet()
                        .fill(tint.opacity(playing ? 0.34 + pulse * 0.20 : 0.16))
                        .frame(width: 4.5, height: 4.5)
                        .position(x: 7, y: h - 6)

                    MusicTriangleFacet()
                        .fill(tint.opacity(playing ? 0.34 + (1 - pulse) * 0.20 : 0.16))
                        .frame(width: 4.5, height: 4.5)
                        .position(x: w - 7, y: h - 6)
                }
            }
            .frame(width: size + 38, height: size + 30)
            .opacity(playing ? 1 : 0.72)
            .animation(.easeOut(duration: 0.24), value: playing)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct MusicArtworkPalette {
    let key: String
    let primary: Color
    let secondary: Color
    let tertiary: Color
    let highlight: Color
    private static let samplingContext = CIContext(options: [
        .cacheIntermediates: false,
        .useSoftwareRenderer: false
    ])

    static func fallback(_ key: String) -> Self {
        let presets: [(UInt32, UInt32, UInt32, UInt32)] = [
            (0x2D6A5A, 0x1B3444, 0x9CCFBC, 0xB8FFE1),
            (0x6A4A2D, 0x2E263B, 0xE0C49C, 0xFFD6A1),
            (0x264A73, 0x172634, 0xA8D3FF, 0x8FD7FF),
            (0x6B355D, 0x2E1C36, 0xE7B6D7, 0xFF9AD5),
            (0x5C5A2D, 0x29291B, 0xE7E0A4, 0xF6EE8F),
            (0x513A69, 0x1D1930, 0xD2B8FF, 0xC2A8FF),
            (0x244C52, 0x12252B, 0x91E5E3, 0x7DFFF2),
            (0x5F2F28, 0x281815, 0xF0A18B, 0xFFB59F),
            (0x354A22, 0x172312, 0xB9DE83, 0xD8FF8A),
            (0x3D355F, 0x171427, 0xB7A8FF, 0xD3C7FF),
            (0x603A45, 0x271821, 0xE9A6B7, 0xFFB8CA),
            (0x284357, 0x111D27, 0x8ECAE6, 0x9BE7FF)
        ]
        let hash = MusicCoverHash.stable(key)
        let preset = presets[Int(hash % UInt64(presets.count))]
        return Self(
            key: key,
            primary: Color(hex: preset.0),
            secondary: Color(hex: preset.1),
            tertiary: Color(hex: preset.2),
            highlight: Color(hex: preset.3)
        )
    }

    static func extracted(_ key: String, samples: [UInt32]) -> Self {
        guard samples.count >= 3 else { return fallback(key) }
        func color(_ packed: UInt32, lift: Double) -> Color {
            let r = Double((packed >> 24) & 0xFF) / 255
            let g = Double((packed >> 16) & 0xFF) / 255
            let b = Double((packed >> 8) & 0xFF) / 255
            let gray = (r + g + b) / 3
            func tuned(_ value: Double) -> Double {
                min(1, max(0, (value - gray) * 1.16 + gray * 0.84 + lift))
            }
            return Color(red: tuned(r), green: tuned(g), blue: tuned(b))
        }
        return Self(
            key: key,
            primary: color(samples[0], lift: 0.03),
            secondary: color(samples[1], lift: 0.01),
            tertiary: color(samples[2], lift: 0.08),
            highlight: color(samples.count > 3 ? samples[3] : samples[0],
                             lift: 0.22)
        )
    }

    static func sample(_ image: UIImage) -> [UInt32] {
        guard let cgImage = image.cgImage else { return [] }
        let source = CIImage(cgImage: cgImage)
        let extent = source.extent
        let context = Self.samplingContext
        let regions = [
            extent,
            CGRect(x: extent.minX,
                   y: extent.midY,
                   width: extent.width * 0.54,
                   height: extent.height * 0.50),
            CGRect(x: extent.midX,
                   y: extent.minY,
                   width: extent.width * 0.50,
                   height: extent.height * 0.54),
            CGRect(x: extent.minX + extent.width * 0.22,
                   y: extent.minY + extent.height * 0.18,
                   width: extent.width * 0.56,
                   height: extent.height * 0.56)
        ]
        return regions.compactMap { region in
            guard let filter = CIFilter(name: "CIAreaAverage") else {
                return nil
            }
            filter.setValue(source, forKey: kCIInputImageKey)
            filter.setValue(CIVector(cgRect: region),
                            forKey: kCIInputExtentKey)
            guard let output = filter.outputImage else { return nil }
            var pixel = [UInt8](repeating: 0, count: 4)
            context.render(
                output,
                toBitmap: &pixel,
                rowBytes: 4,
                bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                format: .RGBA8,
                colorSpace: CGColorSpaceCreateDeviceRGB()
            )
            return UInt32(pixel[0]) << 24
                | UInt32(pixel[1]) << 16
                | UInt32(pixel[2]) << 8
                | UInt32(pixel[3])
        }
    }
}

@MainActor
private final class MusicArtworkPaletteStore: ObservableObject {
    static let shared = MusicArtworkPaletteStore()

    @Published private var values: [String: MusicArtworkPalette] = [:]
    private var inFlight = Set<String>()
    private var warming = Set<String>()

    func palette(for key: String) -> MusicArtworkPalette {
        guard !key.isEmpty else { return .fallback("music") }
        return values[key] ?? .fallback(key)
    }

    func analyze(key: String, image: UIImage) {
        guard !key.isEmpty,
              values[key] == nil,
              !inFlight.contains(key) else { return }
        inFlight.insert(key)
        Task { [weak self] in
            let samples = await Task.detached(priority: .userInitiated) {
                MusicArtworkPalette.sample(image)
            }.value
            guard let self else { return }
            self.inFlight.remove(key)
            guard !samples.isEmpty else { return }
            self.values[key] = .extracted(key, samples: samples)
        }
    }

    func prewarm(_ track: MusicTrack) {
        let cover = (track.cover ?? "").trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !cover.isEmpty else { return }
        let key = cover
        guard values[key] == nil,
              !inFlight.contains(key),
              !warming.contains(key) else { return }
        let cacheKey = ImageCacheKey.stablePath(cover)
        if let image = ImageStore.shared.get(cacheKey) {
            analyze(key: key, image: image)
            return
        }
        warming.insert(key)
        Task { [weak self] in
            let diskData = await Task.detached(priority: .userInitiated) {
                ImageStore.shared.diskRead(cacheKey)
            }.value
            let data: Data
            if let diskData {
                data = diskData
            } else if let remote = API.shared.assetURL(cover),
                      let remoteData = try? await API.shared.assetData(remote) {
                data = remoteData
            } else {
                self?.warming.remove(key)
                return
            }
            let decoded = await Task.detached(priority: .userInitiated) {
                RemoteImage.downsampled(data, maxSide: 160)
            }.value
            guard let self else { return }
            self.warming.remove(key)
            guard let decoded else { return }
            await Task.detached(priority: .utility) {
                ImageStore.shared.diskWrite(cacheKey, data)
            }.value
            ImageStore.shared.put(cacheKey, decoded)
            self.analyze(key: key, image: decoded)
        }
    }
}

private struct FullPlayerAmbient: View {
    let track: MusicTrack?
    @Environment(\.colorScheme) private var scheme
    @StateObject private var palettes = MusicArtworkPaletteStore.shared

    private var ambientCover: String {
        return track?.cover ?? ""
    }

    private var ambientPaletteKey: String {
        let cover = ambientCover.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if !cover.isEmpty { return cover }
        return track?.artworkSeed ?? "music"
    }

    private var palette: MusicArtworkPalette {
        palettes.palette(for: ambientPaletteKey)
    }

    private func primePalette() {
        guard !ambientCover.isEmpty,
              let image = ImageStore.shared.getBestAvailable(
                ImageCacheKey.stablePath(ambientCover)
              ) else { return }
        palettes.analyze(key: ambientPaletteKey, image: image)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [
                        palette.primary.opacity(scheme == .dark ? 0.52 : 0.34),
                        palette.secondary.opacity(scheme == .dark ? 0.32 : 0.22),
                        Color(uiColor: .systemBackground)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                if !ambientCover.isEmpty {
                    RemoteImage(
                        path: ambientCover,
                        mode: .fill,
                        maxSide: 220,
                        onLoaded: { image in
                            palettes.analyze(key: ambientPaletteKey,
                                             image: image)
                        }
                    )
                        .frame(width: max(640, geo.size.width * 1.52),
                               height: max(760, geo.size.height * 1.52))
                        .blur(radius: 46, opaque: false)
                        .saturation(scheme == .dark ? 1.52 : 1.58)
                        .brightness(0.025)
                        .mask {
                            RadialGradient(
                                colors: [
                                    .white,
                                    .white.opacity(0.88),
                                    .white.opacity(0.28),
                                    .clear
                                ],
                                center: .center,
                                startRadius: min(
                                    geo.size.width,
                                    geo.size.height
                                ) * 0.12,
                                endRadius: max(
                                    geo.size.width,
                                    geo.size.height
                                ) * 0.68
                            )
                        }
                        .drawingGroup()
                        .scaleEffect(1.22)
                        .offset(x: -geo.size.width * 0.035,
                                y: geo.size.height * 0.025)
                        .opacity(0.76)
                        .id(ambientCover)
                        .transition(.opacity)
                } else {
                    LinearGradient(
                        colors: [
                            palette.primary.opacity(0.30),
                            palette.secondary.opacity(0.18),
                            palette.tertiary.opacity(0.10)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }

                LinearGradient(
                    colors: [
                        palette.primary.opacity(scheme == .dark ? 0.13 : 0.08),
                        Color.clear,
                        palette.secondary.opacity(scheme == .dark ? 0.10 : 0.06)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .blendMode(scheme == .dark ? .screen : .softLight)

                RadialGradient(
                    colors: [
                        palette.highlight.opacity(scheme == .dark ? 0.12 : 0.16),
                        Color.clear
                    ],
                    center: .topLeading,
                    startRadius: 4,
                    endRadius: max(geo.size.width, geo.size.height) * 0.70
                )

                LinearGradient(
                    stops: [
                        .init(color: Color.black.opacity(
                            scheme == .dark ? 0.08 : 0
                        ), location: 0),
                        .init(color: Color.clear, location: 0.34),
                        .init(color: Color.black.opacity(
                            scheme == .dark ? 0.34 : 0.10
                        ), location: 0.72),
                        .init(color: Color.black.opacity(
                            scheme == .dark ? 0.66 : 0.24
                        ), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onAppear {
            primePalette()
        }
        .onChange(of: ambientCover) { _ in
            primePalette()
        }
        .onChange(of: ambientPaletteKey) { _ in
            primePalette()
        }
        .animation(.easeOut(duration: 0.24), value: ambientCover)
        .animation(.easeOut(duration: 0.28), value: palette.key)
    }
}

private struct MusicPrimaryTransportStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.035 : 0)
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.93,
                opacity: 0.94
            )
            .animation(
                configuration.isPressed
                    ? .easeOut(duration: XDesign.Motion.press)
                    : .spring(
                        response: XDesign.Motion.release,
                        dampingFraction: 0.82
                    ),
                value: configuration.isPressed
            )
    }
}

private struct MusicControlPressStyle: ButtonStyle {
    let pressedScale: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .xPressFeedback(
                configuration.isPressed,
                scale: pressedScale,
                opacity: 0.82
            )
    }
}

private struct MusicTriangleFacet: Shape {
    func path(in rect: CGRect) -> Path {
        let inset = min(rect.width, rect.height) * 0.07
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: inset))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - inset, y: rect.maxY - inset),
            control: CGPoint(x: rect.width * 0.82, y: rect.height * 0.36)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + inset, y: rect.maxY - inset),
            control: CGPoint(x: rect.midX, y: rect.height * 0.88)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.midX, y: inset),
            control: CGPoint(x: rect.width * 0.18, y: rect.height * 0.36)
        )
        path.closeSubpath()
        return path
    }
}

private struct MusicTransportGlyph: View {
    let playing: Bool
    let size: CGFloat
    let tint: Color

    var body: some View {
        ZStack {
            HStack(spacing: size * 0.13) {
                Capsule()
                    .fill(tint)
                    .frame(width: size * 0.13, height: size * 0.36)
                Capsule()
                    .fill(tint)
                    .frame(width: size * 0.13, height: size * 0.36)
            }
            .opacity(playing ? 1 : 0)
            .scaleEffect(playing ? 1 : 0.72)

            Image(systemName: "play.fill")
                .font(.system(size: size * 0.34, weight: .semibold))
                .foregroundStyle(tint)
                .offset(x: size * 0.025)
                .opacity(playing ? 0 : 1)
                .scaleEffect(playing ? 0.72 : 1)
        }
        .animation(.spring(response: 0.24, dampingFraction: 0.80),
                   value: playing)
        .accessibilityHidden(true)
    }
}

private struct MusicArtTimeline: View {
    let progress: Double
    let tint: Color
    let glow: Color
    let ink: Color
    let onPreview: (Double) -> Void
    let onCommit: (Double) -> Void

    @State private var localProgress: Double?
    @State private var scrubbing = false
    @State private var lastHapticStep = -1

    private var shownProgress: Double {
        min(max(localProgress ?? progress, 0), 1)
    }

    var body: some View {
        GeometryReader { proxy in
            let width = max(1, proxy.size.width)
            let value = shownProgress

            ZStack(alignment: .leading) {
                Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                    let count = max(28, min(72, Int(size.width / 4.2)))
                    let gap = max(1.35, size.width / CGFloat(count) * 0.34)
                    let barWidth = max(
                        1.2,
                        (size.width - gap * CGFloat(count - 1)) / CGFloat(count)
                    )
                    var waveform = Path()

                    for index in 0..<count {
                        let phase = Double(index)
                        let broad = 0.5 + 0.5 * sin(phase * 0.47 + 0.8)
                        let detail = 0.5 + 0.5 * sin(phase * 1.73 + 1.2)
                        let level = 0.18 + 0.82 * broad * (0.62 + detail * 0.38)
                        let height = max(
                            barWidth,
                            min(size.height - 3, size.height * CGFloat(level))
                        )
                        let x = CGFloat(index) * (barWidth + gap)
                        let rect = CGRect(
                            x: x,
                            y: (size.height - height) / 2,
                            width: barWidth,
                            height: height
                        )
                        waveform.addPath(
                            Path(
                                roundedRect: rect,
                                cornerRadius: barWidth / 2
                            )
                        )
                    }

                    context.fill(
                        waveform,
                        with: .color(ink.opacity(0.14))
                    )

                    context.drawLayer { layer in
                        layer.clip(
                            to: Path(
                                CGRect(
                                    x: 0,
                                    y: 0,
                                    width: size.width * value,
                                    height: size.height
                                )
                            )
                        )
                        layer.fill(
                            waveform,
                            with: .linearGradient(
                                Gradient(colors: [
                                    glow.opacity(0.92),
                                    tint,
                                    Color.white.opacity(0.94)
                                ]),
                                startPoint: CGPoint(x: 0, y: size.height / 2),
                                endPoint: CGPoint(x: size.width, y: size.height / 2)
                            )
                        )
                    }
                }
                .allowsHitTesting(false)

                if value > 0.001 {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 8, height: 8)
                        .overlay {
                            Circle()
                                .stroke(tint.opacity(0.34), lineWidth: 0.7)
                        }
                        .shadow(color: glow.opacity(0.72), radius: scrubbing ? 9 : 5)
                        .offset(x: max(0, min(width - 8, width * value - 4)))
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        let next = min(max(gesture.location.x / width, 0), 1)
                        let step = Int(next * 20)
                        if !scrubbing {
                            scrubbing = true
                            UISelectionFeedbackGenerator().selectionChanged()
                        } else if step != lastHapticStep {
                            UISelectionFeedbackGenerator().selectionChanged()
                        }
                        lastHapticStep = step
                        localProgress = next
                        onPreview(next)
                    }
                    .onEnded { gesture in
                        let next = min(max(gesture.location.x / width, 0), 1)
                        localProgress = nil
                        scrubbing = false
                        lastHapticStep = -1
                        onCommit(next)
                    }
            )
            .accessibilityElement()
            .accessibilityLabel(Tr("播放进度"))
            .accessibilityValue("\(Int(value * 100))%")
            .accessibilityAdjustableAction { direction in
                let delta = 0.05
                let next: Double
                switch direction {
                case .increment:
                    next = min(1, shownProgress + delta)
                case .decrement:
                    next = max(0, shownProgress - delta)
                @unknown default:
                    return
                }
                onPreview(next)
                onCommit(next)
            }
        }
        .frame(height: 38)
    }
}

/// 进度条与时间文本独立观察轻量播放时钟，避免全屏播放器每 0.5 秒重绘。
private struct MusicProgressControl: View {
    let compact: Bool
    let tint: Color
    let glow: Color
    let ink: Color
    let secondaryInk: Color

    @ObservedObject private var player = MusicPlayer.shared
    @ObservedObject private var clock = MusicPlaybackClock.shared
    @State private var dragging = false
    @State private var dragValue: Double = 0

    var body: some View {
        VStack(spacing: compact ? 2 : 4) {
            MusicArtTimeline(
                progress: clock.progress,
                tint: tint,
                glow: glow,
                ink: ink,
                onPreview: { value in
                    if !dragging {
                        dragValue = clock.progress
                        dragging = true
                    }
                    dragValue = value
                },
                onCommit: { value in
                    player.seek(value)
                    dragging = false
                }
            )
            .frame(height: compact ? 31 : 38)
            .padding(.horizontal, 2)

            HStack {
                Text(
                    musicTime(
                        dragging
                            ? dragValue * player.total
                            : clock.seconds
                    )
                )
                .foregroundColor(ink.opacity(0.72))
                Spacer()
                Text(musicTime(player.total))
                    .foregroundColor(secondaryInk)
            }
            .font(
                pfStyled(
                    size: compact ? 13 : 14,
                    weight: .medium,
                    design: .monospaced
                )
            )
            .padding(.horizontal, 1)
        }
        .animation(.linear(duration: 0.22), value: clock.progress)
    }
}

public struct MusicPlayingView: View {
    @ObservedObject private var app = MusicSessionState.shared
    @ObservedObject private var player = MusicPlayer.shared
    @ObservedObject private var sheet = MusicSheet.shared
    @ObservedObject private var copyVoice = CopyVoiceStore.shared
    @StateObject private var palettes = MusicArtworkPaletteStore.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    var onExit: (() -> Void)? = nil
    var onModeChange: ((CopyMode) -> Void)? = nil
    var onSearch: (() -> Void)? = nil
    @State private var songSwipeY: CGFloat = 0
    @State private var songSwipeOpacity: Double = 1

    @State private var flipped = true

    @State private var aiText = ""
    @State private var aiBusy = false

    @State private var lastLyricLine = -1

    @State private var likedNow: Bool? = nil
    @State private var likeCountNow: Int? = nil
    @State private var commentCountNow: Int? = nil
    @State private var shareCountNow: Int? = nil
    @State private var commentsOpen = false
    @State private var shareTo = false
    @State private var shareSystem = false

    @State private var showQueue = false
    @State private var sidebarOpen = false
    @State private var selectedListeningModeID = MusicListeningModes.savedID()

    @State private var loopTick = false
    @State private var isLandscape = false

    public init(onExit: (() -> Void)? = nil,
                onSearch: (() -> Void)? = nil) {
        self.onExit = onExit
        self.onSearch = onSearch
    }

    init(onExit: (() -> Void)? = nil,
         onModeChange: ((CopyMode) -> Void)?,
         onSearch: (() -> Void)? = nil) {
        self.onExit = onExit
        self.onModeChange = onModeChange
        self.onSearch = onSearch
    }

    private var t: MusicTrack? { player.current ?? sheet.track }
    private var artworkPaletteKey: String {
        let cover = (t?.cover ?? "").trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return cover.isEmpty ? (t?.artworkSeed ?? "music") : cover
    }
    private var palette: MusicArtworkPalette {
        palettes.palette(for: artworkPaletteKey)
    }
    private var lyricLines: [MusicLyricLine] {
        MusicLyricsCache.shared.lines(
            id: t?.id ?? "",
            raw: t?.lyrics ?? "",
            duration: player.total
        )
    }
    private func closeMe() {
        PushCenter.setMusicLandscape(false)
        MusicSheet.shared.close()
        if let onExit {
            onExit()
        } else {
            dismiss()
        }
    }

    private var liked: Bool {
        if let v = likedNow { return v }
        return (t?.likes ?? []).contains(app.me?.id ?? "")
    }
    private var likeCount: Int {
        if let n = likeCountNow { return n }
        return t?.likeCount ?? (t?.likes ?? []).count
    }
    private var commentCount: Int {
        if let n = commentCountNow { return n }
        return t?.commentCount ?? 0
    }
    private var shareCount: Int {
        if let n = shareCountNow { return n }
        return t?.shareCount ?? 0
    }

    private func likeIt() {
        guard let track = t else { return }
        let now = !liked
        RecommendationEventStore.shared.record(track.id, now ? .like : .unlike)
        likedNow = now
        likeCountNow = max(0, likeCount + (now ? 1 : -1))
        if now {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        Task {
            if let r = await API.shared.musicLike(track.id) {
                likedNow = r.liked
                likeCountNow = r.count

                let mine = app.me?.id ?? ""
                MusicSheet.shared.applyLike(id: track.id, myId: mine, liked: r.liked, count: r.count)
                MusicPlayer.shared.applyLike(id: track.id, myId: mine, liked: r.liked, count: r.count)
            }
        }
    }

    private func actionCount(_ value: Int) -> String {
        value > 9_999 ? "9999+" : "\(max(0, value))"
    }

    private func socialActionLabel(
        _ symbol: String,
        count: Int,
        active: Bool = false,
        tint: Color? = nil
    ) -> some View {
        let ink = tint ?? chromeInk
        return VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(chromeButtonFill)
                Circle()
                    .strokeBorder(
                        active
                            ? palette.highlight.opacity(0.62)
                            : chromeInk.opacity(0.10),
                        lineWidth: 0.7
                    )
                Image(systemName: symbol)
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(ink)
            }
            .frame(width: 38, height: 38)
            .shadow(
                color: active
                    ? palette.primary.opacity(0.28)
                    : .clear,
                radius: 8,
                y: 3
            )

            Text(actionCount(count))
                .font(.system(size: 9.5,
                              weight: .semibold,
                              design: .rounded))
                .monospacedDigit()
                .foregroundStyle(chromeSecondary)
                .lineLimit(1)
        }
        .contentShape(Rectangle())
    }

    private func socialActions(vertical: Bool = false) -> some View {
        let spacing: CGFloat = vertical ? 11 : 16
        return Group {
            if vertical {
                VStack(spacing: spacing) {
                    socialActionButtons
                }
            } else {
                HStack(spacing: spacing) {
                    socialActionButtons
                }
            }
        }
    }

    @ViewBuilder
    private var socialActionButtons: some View {
        Button {
            likeIt()
        } label: {
            socialActionLabel(
                liked ? "heart.fill" : "heart",
                count: likeCount,
                active: liked,
                tint: liked ? palette.highlight : chromeInk
            )
        }
        .buttonStyle(MusicControlPressStyle(pressedScale: 0.92))
        .accessibilityLabel(liked ? Tr("取消喜欢") : Tr("喜欢"))

        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            commentsOpen = true
        } label: {
            socialActionLabel(
                "bubble.left.fill",
                count: commentCount
            )
        }
        .buttonStyle(MusicControlPressStyle(pressedScale: 0.92))
        .accessibilityLabel(Tr("评论"))

        Menu {
            Button {
                shareTo = true
            } label: {
                Label(Tr("转发给朋友"),
                      systemImage: "arrowshape.turn.up.right")
            }
            Button {
                shareSystem = true
            } label: {
                Label(Tr("系统分享"),
                      systemImage: "square.and.arrow.up")
            }
        } label: {
            socialActionLabel(
                "arrowshape.turn.up.right.fill",
                count: shareCount
            )
        }
        .buttonStyle(MusicControlPressStyle(pressedScale: 0.92))
        .accessibilityLabel(Tr("转发"))
    }

    private func refreshLike() async {
        guard let id = t?.id else { return }
        guard let fresh = await API.shared.musicTracks().first(where: { $0.id == id }) else { return }
        let mine = app.me?.id ?? ""
        likedNow = (fresh.likes ?? []).contains(mine)
        likeCountNow = fresh.likeCount ?? (fresh.likes ?? []).count
    }

    private var shareText: String {
        let title = t?.title ?? ""
        let artist = t?.artistText ?? ""
        return artist.isEmpty ? title : title + " — " + artist
    }

    private var modeIcon: String {
        let m = MusicPlayer.shared.playMode
        return m == 1 ? "repeat.1" : (m == 2 ? "shuffle" : "repeat")
    }
    private var modeName: String {
        let m = MusicPlayer.shared.playMode
        return m == 1 ? "单曲循环" : (m == 2 ? "随机播放" : "顺序播放")
    }
    private func toggleMode() {
        MusicPlayer.shared.playMode = (MusicPlayer.shared.playMode + 1) % 3
        loopTick.toggle()
    }

    private func rateText(_ v: Double) -> String {
        let s = v == floor(v) ? String(format: "%.1f", v) : String(format: "%.2f", v)
        return s + "x"
    }

    private var sleepText: String {
        let left = player.sleepLeft
        guard left > 0 else { return Tr("定时") }
        return String(format: "%02d:%02d", left / 60, left % 60)
    }

    private var playbackMenu: some View {
        Menu {
            if let onSearch {
                Button(action: onSearch) {
                    Label(Tr("搜索音乐"), systemImage: "magnifyingglass")
                }
            }

            Button {
                likeIt()
            } label: {
                Label(
                    liked ? Tr("取消喜欢") : Tr("喜欢"),
                    systemImage: liked ? "heart.fill" : "heart"
                )
            }

            Button {
                shareTo = true
            } label: {
                Label(Tr("转发给朋友"), systemImage: "arrowshape.turn.up.right")
            }

            Button {
                shareSystem = true
            } label: {
                Label(Tr("系统分享"), systemImage: "square.and.arrow.up")
            }

            Button {
                toggleMode()
            } label: {
                Label(Tr(modeName), systemImage: modeIcon)
            }

            Menu {
                ForEach([0.75, 1.0, 1.25, 1.5, 2.0], id: \.self) { value in
                    Button {
                        MusicPlayer.shared.setRate(Float(value))
                        loopTick.toggle()
                    } label: {
                        if abs(player.rate - Float(value)) < 0.01 {
                            Label(rateText(value), systemImage: "checkmark")
                        } else {
                            Text(rateText(value))
                        }
                    }
                }
            } label: {
                Label(Lang.isEnglish
                      ? "Playback speed · \(rateText(Double(player.rate)))"
                      : "播放速度 · \(rateText(Double(player.rate)))",
                      systemImage: "gauge.with.needle")
            }

            Menu {
                ForEach([10, 20, 30, 60], id: \.self) { minutes in
                    Button("\(minutes) " + Tr("分钟")) {
                        MusicPlayer.shared.setSleep(minutes: minutes)
                        loopTick.toggle()
                    }
                }
                if player.sleepLeft > 0 {
                    Button(Tr("关闭定时"), role: .destructive) {
                        MusicPlayer.shared.setSleep(minutes: 0)
                        loopTick.toggle()
                    }
                }
            } label: {
                Label(Lang.isEnglish ? "Sleep timer · \(sleepText)"
                                     : "定时关闭 · \(sleepText)",
                      systemImage: "timer")
            }

            Button {
                showQueue = true
            } label: {
                Label(Tr("播放列表"), systemImage: "list.bullet")
            }

            Button {
                if isLandscape {
                    PushCenter.forceMusicPortrait()
                } else {
                    PushCenter.forceMusicLandscape()
                }
            } label: {
                Label(
                    isLandscape ? Tr("退出横屏") : Tr("横屏"),
                    systemImage: isLandscape
                        ? "rectangle.portrait"
                        : "rectangle.landscape.rotate"
                )
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
    }

    private func seekTo(_ sec: Double) {
        let total = player.total
        guard total > 1 else { return }
        MusicPlayer.shared.seek(min(max(0, sec / total), 1))
    }

    private var coverLyricSwitch: some View {
        Picker(Tr("显示内容"), selection: $flipped) {
            Text(Tr("封面")).tag(false)
            Text(Tr("歌词")).tag(true)
        }
        .pickerStyle(.segmented)
        .frame(width: 184)
    }

    private func lyricsViewport(active: Bool = true) -> some View {
        Group {
            if lyricLines.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "text.alignleft")
                        .font(.system(size: 24, weight: .light))
                    Text(Tr("这首歌还没有歌词"))
                        .font(pfStyled(size: 14, weight: .medium))
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                SmoothLyricWindow(
                    lines: lyricLines,
                    rowHeight: 54,
                    sidePadding: 20,
                    activeSize: 19.5,
                    idleSize: 17,
                    activeColor: .white,
                    textColor: .white,
                    active: active
                ) { seekTo($0) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var landscapeControlStrip: some View {
        transportControls(playSize: 54)
            .padding(.horizontal, max(24, L.width * 0.10))
            .frame(height: 60)
    }

    private var queueEmptyCard: some View {
        VStack(spacing: 9) {
            Image(systemName: "music.note.list")
                .font(.system(size: 27, weight: .light))
                .foregroundStyle(chromeInk.opacity(0.78))
            Text(Tr("还没有播放列表"))
                .font(pf(17, .semibold))
                .foregroundStyle(chromeInk)
            Text(Tr("去「听一听」里点一首歌，就能在这里切上一首/下一首"))
                .font(pf(13))
                .foregroundStyle(chromeSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 164)
        .padding(.horizontal, 18)
        .background(
            chromeButtonFill,
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(chromeInk.opacity(0.10), lineWidth: 0.7)
        }
    }

    private var queueCountHeader: some View {
        HStack {
            Text(String(format: Tr("%d 首"), player.queue.count))
            Spacer()
            Text(Tr(modeName))
        }
        .font(pf(11.5, .semibold))
        .foregroundStyle(chromeSecondary)
        .textCase(nil)
        .padding(.horizontal, 4)
    }

    private func queueRow(_ track: MusicTrack) -> some View {
        let active = player.current?.id == track.id
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return Button {
            MusicPlayer.shared.play(track)
        } label: {
            HStack(spacing: 12) {
                MusicCover(path: track.cover ?? "",
                           size: 46,
                           radius: 10,
                           seed: track.artworkSeed)
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(.white.opacity(0.18), lineWidth: 0.6)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(track.title)
                        .font(pf(16.5, .semibold))
                        .foregroundStyle(chromeInk)
                        .lineLimit(1)
                    Text(track.artistText)
                        .font(pf(12.5))
                        .foregroundStyle(chromeSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                if active {
                    Image(systemName: "waveform")
                        .font(.system(size: 17, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(OrbitTheme.jade)
                        .opacity(player.playing ? 1 : 0.58)
                }
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 66)
            .background(shape.fill(chromeButtonFill))
            .overlay {
                shape.strokeBorder(chromeInk.opacity(active ? 0.19 : 0.09),
                                   lineWidth: 0.7)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .listRowInsets(EdgeInsets(top: 4, leading: 16,
                                  bottom: 4, trailing: 16))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private var queueSheet: some View {
        NavigationStack {
            ZStack {
                FullPlayerAmbient(track: player.current ?? t)

                List {
                    if player.queue.isEmpty {
                        Section {
                            queueEmptyCard
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 16,
                                                  bottom: 8, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    } else {
                        Section {
                            ForEach(player.queue) { track in
                                queueRow(track)
                            }
                        } header: {
                            queueCountHeader
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
            }
            .navigationTitle(Tr("播放列表"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(scheme, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(Tr("完成")) { showQueue = false }
                        .font(pf(15, .semibold))
                        .foregroundStyle(chromeInk)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var musicCardJSON: String {
        guard let track = t else { return "" }
        var d: [String: Any] = ["id": track.id, "title": track.title, "url": track.url]
        if let v = track.artist, !v.isEmpty { d["artist"] = v }
        if let v = track.cover, !v.isEmpty { d["cover"] = v }
        guard let data = try? JSONSerialization.data(withJSONObject: d),
              let s = String(data: data, encoding: .utf8) else { return "" }
        return s
    }

    private var portraitArtworkSide: CGFloat {
        min(360, L.width - 40, L.height * 0.43)
    }

    private func artworkSize(in size: CGSize) -> CGFloat {
        if size.width > size.height {
            return min(size.height - 24, size.width * 0.46)
        }
        return portraitArtworkSide
    }

    private func artworkPanel(side: CGFloat) -> some View {
        ZStack {
            Group {
                MusicCover(path: t?.cover ?? "",
                           size: side,
                           radius: 24,
                           seed: t?.artworkSeed ?? "")
                    .overlay {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(.white.opacity(0.18), lineWidth: 0.7)
                    }
                    .shadow(color: .black.opacity(0.22), radius: 34, y: 18)
            }
            .opacity(flipped ? 0 : 1)
            .rotation3DEffect(.degrees(flipped ? -90 : 0),
                              axis: (x: 0, y: 1, z: 0),
                              perspective: 0.62)
            .allowsHitTesting(!flipped)

            backFace
                .padding(18)
                .frame(width: side, height: side)
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                        ),
                        interactive: false,
                        showsEdge: true
                    )
                }
                .opacity(flipped ? 1 : 0)
                .rotation3DEffect(.degrees(flipped ? 0 : 90),
                                  axis: (x: 0, y: 1, z: 0),
                                  perspective: 0.62)
                .allowsHitTesting(flipped)
        }
        .frame(width: side, height: side)
        .background {
            if !flipped, let cover = t?.cover, !cover.isEmpty {
                RemoteImage(path: cover, mode: .fill, maxSide: 520)
                    .frame(width: side * 0.92, height: side * 0.92)
                    .scaleEffect(1.24)
                    .blur(radius: 40, opaque: false)
                    .saturation(1.2)
                    .opacity(player.playing ? 0.25 : 0.10)
                    .allowsHitTesting(false)
                    .id(cover)
            }
        }
        .animation(.spring(response: 0.48, dampingFraction: 0.86), value: flipped)
    }

    private var artworkPanel: some View {
        artworkPanel(side: portraitArtworkSide)
    }

    private var backFace: some View {
        let raw = (t?.lyrics ?? "").isEmpty ? aiText : (t?.lyrics ?? "")
        return VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "text.alignleft").font(.system(size: 11)).foregroundColor(C.subLabel)
                Text(t?.title ?? "").font(pf(12.5, .medium)).foregroundColor(C.label).lineLimit(1)
                Spacer(minLength: 0)
                if aiBusy {
                    ProgressView().scaleEffect(0.6)
                } else {
                    Button { aiRecognize() } label: {
                        Text(aiText.isEmpty ? Tr("AI 识别歌词") : Tr("重新识别"))
                            .font(pf(11.5)).foregroundColor(C.green)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.bottom, 6)

            let lines = MusicLyricsCache.shared.lines(
                id: t?.id ?? "",
                raw: raw,
                duration: player.total
            )
            if lines.isEmpty {
                Text(Tr("暂无歌词"))
                    .font(pf(13))
                    .foregroundColor(C.subLabel)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                SmoothLyricWindow(
                    lines: lines,
                    rowHeight: 48,
                    sidePadding: 2,
                    activeSize: 16,
                    idleSize: 14,
                    activeColor: C.green,
                    textColor: C.label,
                    active: flipped
                ) { seekTo($0) }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func aiRecognize() {
        guard let track = t, !aiBusy else { return }
        aiBusy = true
        Task {
            guard await FileSpeech.authorize() else {
                aiText = Tr("需要先允许「语音识别」权限")
                aiBusy = false
                return
            }
            guard let url = MusicPlayer.shared.localURL(track) ?? API.shared.assetURL(track.url) else {
                aiText = Tr("拿不到这首歌的音频")
                aiBusy = false
                return
            }
            if !FileManager.default.fileExists(atPath: url.path), let remote = API.shared.assetURL(track.url),
               let data = try? await API.shared.assetData(remote), let local = MusicPlayer.shared.localURL(track) {
                try? data.write(to: local, options: .atomic)
            }
            let file = MusicPlayer.shared.localURL(track) ?? url
            let text = await FileSpeech.recognize(url: file, timeout: 90)
            aiText = text.isEmpty ? Tr("没识别出来（歌曲背景音太吵时识别会比较难）") : text
            if !text.isEmpty, app.me?.ops == true {
                try? await API.shared.manageSaveMusic(id: track.id, title: track.title,
                                                      artist: track.artist ?? "", cover: track.cover ?? "",
                                                      url: track.url, lyrics: text)
            }
            aiBusy = false
        }
    }

    private func chromeCircle<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(scheme == .dark ? .white : C.label)
            .frame(width: 44, height: 44)
            .background {
                ZStack {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        interactive: true,
                        showsEdge: true
                    )
                    Circle()
                        .fill(chromeButtonFill.opacity(0.72))
                }
            }
            .contentShape(Circle())
            .shadow(color: .black.opacity(scheme == .dark ? 0.24 : 0.10), radius: 5, y: 2)
    }

    private var chromeInk: Color { scheme == .dark ? .white : C.label }
    private var chromeSecondary: Color { scheme == .dark ? .white.opacity(0.62) : C.subLabel }
    private var playerChromeBase: Color { Color(uiColor: .systemBackground) }
    private var chromeButtonFill: Color {
        scheme == .dark ? .white.opacity(0.10) : .white.opacity(0.64)
    }

    private var playerModeMenu: some View {
        Menu {
            Section(Tr("推荐模式")) {
                ForEach(CopyMode.allCases) { mode in
                    Button {
                        choosePlayerMode(mode)
                    } label: {
                        Label(
                            (copyVoice.mode == mode ? "✓ " : "") + mode.name,
                            systemImage: mode.symbol
                        )
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: copyVoice.mode.symbol)
                    .font(.system(size: 9.5, weight: .semibold))
                Text(copyVoice.mode.name)
                    .font(pf(10.5, .semibold))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 7, weight: .bold))
                    .opacity(0.68)
            }
            .foregroundColor(scheme == .dark ? .white.opacity(0.92) : C.label)
            .padding(.horizontal, 8)
            .frame(height: 23)
            .background(chromeButtonFill, in: Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Tr("推荐模式"))
        .accessibilityValue(copyVoice.mode.name)
    }

    private func choosePlayerMode(_ mode: CopyMode) {
        if let onModeChange {
            onModeChange(mode)
            return
        }
        MusicPlayer.shared.recordPlaybackOutcome()
        copyVoice.mode = mode
        switch mode {
        case .standard, .familiar:
            MusicPlayer.shared.playMode = 0
        case .fresh:
            MusicPlayer.shared.playMode = 2
        }
    }

    private func chooseListeningMode(_ item: MusicListeningMode) {
        choosePlayerMode(item.baseMode)
        guard onModeChange == nil, !player.queue.isEmpty else { return }
        let catalog = player.queue
        let rebuilt = recommendedMusicQueue(
            catalog,
            mode: item.baseMode,
            listeningModeID: item.id,
            myId: app.me?.id ?? "",
            recentIds: []
        )
        MusicPlayer.shared.setQueue(rebuilt, adaptive: true)
        if let first = rebuilt.first {
            MusicPlayer.shared.play(first)
        }
    }

    private func playerTopBar() -> some View {
        let artist = (t?.artistText ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        return HStack(spacing: 10) {
            Button {
                closeMe()
            } label: {
                chromeCircle {
                    Image(systemName: "chevron.down")
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("关闭"))

            Button {
                withAnimation(.easeOut(duration: 0.28)) {
                    sidebarOpen = true
                }
            } label: {
                chromeCircle {
                    Image(systemName: "line.3.horizontal")
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("听歌模式"))

            VStack(alignment: .leading, spacing: 3) {
                Text(t?.title ?? Tr("听一听"))
                    .font(pf(14.5, .semibold))
                    .foregroundColor(chromeInk)
                    .lineLimit(1)
                    .truncationMode(.tail)

                HStack(spacing: 5) {
                    if !artist.isEmpty {
                        Text(artist)
                            .font(pf(11.5, .regular))
                            .foregroundColor(chromeSecondary)
                            .lineLimit(1)
                    }

                    playerModeMenu
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            playbackMenu
                .font(pfStyled(size: 16, weight: .semibold))
                .foregroundColor(chromeInk)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
                .shadow(color: .black.opacity(0.24), radius: 5, y: 2)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 6)
        .background {
            LinearGradient(
                colors: [
                    playerChromeBase.opacity(scheme == .dark ? 0.54 : 0.22),
                    playerChromeBase.opacity(scheme == .dark ? 0.16 : 0.05),
                    .clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)
        }
    }

    private var lyricTopBar: some View {
        HStack(spacing: 8) {
            Button {
                closeMe()
            } label: {
                chromeCircle {
                    Image(systemName: "chevron.down")
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("关闭"))

            Button {
                withAnimation(.easeOut(duration: 0.28)) {
                    sidebarOpen = true
                }
            } label: {
                chromeCircle {
                    Image(systemName: "line.3.horizontal")
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("听歌模式"))

            Spacer(minLength: 8)

            playbackMenu
                .font(pfStyled(size: 16, weight: .semibold))
                .foregroundColor(chromeInk)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
        .frame(height: 56)
        .background {
            LinearGradient(
                colors: [
                    playerChromeBase.opacity(scheme == .dark ? 0.54 : 0.22),
                    playerChromeBase.opacity(scheme == .dark ? 0.16 : 0.05),
                    .clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)
        }
    }

    private var lyricTrackHeader: some View {
        VStack(spacing: 4) {
            Text(t?.title ?? "")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(chromeInk)
                .lineLimit(1)
                .minimumScaleFactor(0.82)

            Text(t?.artistText ?? "")
                .font(.system(size: 12, weight: .regular))
                .foregroundColor(chromeSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 42)
        .padding(.top, 28)
        .padding(.bottom, 32)
    }

    private var songSwitchGesture: some Gesture {
        DragGesture(minimumDistance: 18)
            .onChanged { value in
                let horizontal = value.translation.width
                let vertical = value.translation.height
                guard abs(vertical) > abs(horizontal) * 1.18 else { return }
                songSwipeY = min(28, max(-28, vertical * 0.18))
                songSwipeOpacity = 1 - min(
                    0.18,
                    Double(abs(vertical)) / 520
                )
            }
            .onEnded { value in
                let horizontal = value.translation.width
                let vertical = value.translation.height
                let shouldSwitch = abs(vertical) > 72
                    && abs(vertical) > abs(horizontal) * 1.35
                withAnimation(.spring(response: 0.30, dampingFraction: 0.88)) {
                    songSwipeY = 0
                    songSwipeOpacity = 1
                }
                guard shouldSwitch else { return }
                UISelectionFeedbackGenerator().selectionChanged()
                if vertical < 0 {
                    MusicPlayer.shared.next()
                } else {
                    MusicPlayer.shared.prev()
                }
            }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(t?.title ?? "")
                .font(pfStyled(size: 22, weight: .semibold, design: .rounded))
                .multilineTextAlignment(.leading)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Text(t?.artistText ?? "")
                .font(pfStyled(size: 13.5, weight: .regular))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var compactTitleBlock: some View {
        VStack(spacing: 3) {
            Text(t?.title ?? "")
                .font(pfStyled(size: 20, weight: .semibold, design: .rounded))
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
            Text(t?.artistText ?? "")
                .font(pfStyled(size: 15, weight: .regular))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private func progressBlock(compact: Bool) -> some View {
        MusicProgressControl(
            compact: compact,
            tint: palette.highlight,
            glow: palette.primary,
            ink: chromeInk,
            secondaryInk: chromeSecondary
        )
    }

    private func transportControls(playSize: CGFloat) -> some View {
        HStack(spacing: max(28, playSize * 0.48)) {
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                MusicPlayer.shared.prev()
            } label: {
                Image(systemName: "backward.end.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(chromeInk.opacity(0.88))
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(MusicControlPressStyle(pressedScale: 0.90))
            .accessibilityLabel(Tr("上一首"))

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                if let t { MusicPlayer.shared.toggle(t) }
            } label: {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: scheme == .dark
                                    ? [Color.white, Color(hex: 0xF1F5F2)]
                                    : [Color(hex: 0x242725), Color(hex: 0x101211)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: playSize, height: playSize)

                    if player.loadingId == (t?.id ?? "") {
                        ProgressView()
                            .tint(scheme == .dark ? .black : .white)
                    } else {
                        Image(systemName: player.playing
                              ? "pause.fill" : "play.fill")
                            .font(.system(size: playSize * 0.33,
                                          weight: .bold))
                            .foregroundStyle(
                                scheme == .dark
                                    ? Color.black.opacity(0.84)
                                    : Color.white.opacity(0.94)
                            )
                            .offset(x: player.playing ? 0 : 1.5)
                    }
                }
            }
            .background {
                MusicTransportOrbit(
                    playing: player.playing
                        && player.loadingId != (t?.id ?? ""),
                    tint: palette.highlight,
                    size: playSize
                )
                .offset(y: -2)
                .opacity(0.76)
            }
            .buttonStyle(MusicPrimaryTransportStyle())
            .accessibilityLabel(player.playing ? Tr("暂停") : Tr("播放"))

            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                MusicPlayer.shared.next()
            } label: {
                Image(systemName: "forward.end.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(chromeInk.opacity(0.88))
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(MusicControlPressStyle(pressedScale: 0.90))
            .accessibilityLabel(Tr("下一首"))
        }
        .frame(maxWidth: .infinity)
    }

    private func controlDock(compact: Bool) -> some View {
        VStack(spacing: compact ? 7 : 9) {
            progressBlock(compact: compact)

            socialActions()
                .frame(maxWidth: .infinity)
                .padding(.top, 1)

            transportControls(playSize: compact ? 56 : 64)
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, compact ? 14 : 18)
        .padding(.vertical, compact ? 8 : 9)
    }

    private func portraitPlayer(size: CGSize) -> some View {
        let cardWidth = max(280, min(380, size.width - 40))
        let cardHeight = min(380, max(320, L.height * 0.398))
        return VStack(spacing: 0) {
            lyricTrackHeader

            portraitFlipCard(width: cardWidth, height: cardHeight)
                .frame(width: cardWidth, height: cardHeight)
                .offset(y: songSwipeY)
                .opacity(songSwipeOpacity)

            Spacer(minLength: 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .contentShape(Rectangle())
        .simultaneousGesture(songSwitchGesture)
        .accessibilityAction(named: Text(Tr("上一首"))) {
            MusicPlayer.shared.prev()
        }
        .accessibilityAction(named: Text(Tr("下一首"))) {
            MusicPlayer.shared.next()
        }
    }

    private func portraitFlipCard(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            portraitCoverFace(width: width, height: height)
                .opacity(flipped ? 0 : 1)
                .rotation3DEffect(.degrees(flipped ? -90 : 0),
                                  axis: (x: 0, y: 1, z: 0),
                                  perspective: 0.66)
                .allowsHitTesting(!flipped)

            lyricsCard(width: width, height: height)
                .opacity(flipped ? 1 : 0)
                .rotation3DEffect(.degrees(flipped ? 0 : 90),
                                  axis: (x: 0, y: 1, z: 0),
                                  perspective: 0.66)
                .allowsHitTesting(flipped)
        }
        .frame(width: width, height: height)
        .animation(.spring(response: 0.32, dampingFraction: 0.88), value: flipped)
    }

    private func portraitCoverFace(width: CGFloat, height: CGFloat) -> some View {
        let corner = max(24, min(32, width * 0.075))
        return ZStack {
            if let cover = t?.cover, !cover.isEmpty {
                RemoteImage(path: cover, mode: .fill, maxSide: 280)
                    .frame(width: width, height: height)
                    .scaleEffect(1.12)
                    .blur(radius: 26, opaque: false)
                    .saturation(scheme == .dark ? 1.32 : 1.46)
                    .id(cover)
            } else {
                LinearGradient(
                    colors: [Color(hex: 0xDDF3E6), Color(hex: 0x88B9A3), Color(hex: 0x254C3E)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }

            LinearGradient(
                colors: scheme == .dark
                    ? [Color.black.opacity(0.16), Color.black.opacity(0.42)]
                    : [Color.white.opacity(0.10), Color.black.opacity(0.30)],
                startPoint: .top,
                endPoint: .bottom
            )

            RadialGradient(
                colors: [
                    palette.primary.opacity(scheme == .dark ? 0.44 : 0.30),
                    palette.secondary.opacity(scheme == .dark ? 0.26 : 0.20),
                    palette.highlight.opacity(scheme == .dark ? 0.10 : 0.18),
                    .clear
                ],
                center: .center,
                startRadius: width * 0.10,
                endRadius: width * 0.66
            )
            .blendMode(scheme == .dark ? .screen : .softLight)
            .allowsHitTesting(false)

            MusicCover(
                path: t?.cover ?? "",
                size: min(width * 0.68, height * 0.62),
                radius: 26,
                seed: t?.artworkSeed ?? ""
            )
            .shadow(color: .black.opacity(0.30), radius: 28, y: 16)

            VStack {
                HStack {
                    Button {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
                            flipped = true
                        }
                    } label: {
                        Image(systemName: "text.alignleft")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 36, height: 36)
                            .background(.white.opacity(0.14), in: Circle())
                            .overlay(Circle().stroke(.white.opacity(0.18), lineWidth: 0.6))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("翻到歌词"))

                    Spacer()

                    MusicQCoverBadge(
                        playing: player.playing,
                        primary: palette.primary,
                        secondary: palette.secondary,
                        highlight: palette.highlight
                    ) {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        if let t { MusicPlayer.shared.toggle(t) }
                    }
                }
                Spacer()
                Text(Tr("上滑下一首 · 下滑上一首 · 左缘右滑返回"))
                    .font(pf(11.5, .medium))
                    .foregroundColor(.white.opacity(0.68))
                    .padding(.bottom, 12)
            }
            .padding(14)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.52), .white.opacity(0.08), C.green.opacity(0.20)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
        }
        .shadow(color: .black.opacity(scheme == .dark ? 0.30 : 0.20), radius: 26, y: 14)
    }

    private func lyricsCard(width: CGFloat, height: CGFloat) -> some View {
        let corner = max(24, min(32, width * 0.075))
        return ZStack(alignment: .bottomTrailing) {
            if let cover = t?.cover, !cover.isEmpty {
                RemoteImage(path: cover, mode: .fill, maxSide: 240)
                    .frame(width: width, height: height)
                    .scaleEffect(1.18)
                    .blur(radius: 28, opaque: false)
                    .saturation(scheme == .dark ? 1.24 : 1.48)
                    .brightness(scheme == .dark ? 0 : 0.035)
                    .id(cover)
            } else {
                LinearGradient(
                    colors: [
                        Color(hex: 0x496B58),
                        Color(hex: 0x1A3028),
                        Color(hex: 0x111A16)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }

            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                ),
                interactive: false,
                showsEdge: false,
                clear: true
            )

            LinearGradient(
                colors: scheme == .dark
                    ? [Color.black.opacity(0.06), Color.black.opacity(0.20)]
                    : [Color.white.opacity(0.05), Color.black.opacity(0.22)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            LinearGradient(
                stops: [
                    .init(color: Color.white.opacity(0.18), location: 0),
                    .init(color: .clear, location: 0.34),
                    .init(color: .clear, location: 0.68),
                    .init(color: palette.tertiary.opacity(0.16), location: 1)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [
                    palette.primary.opacity(scheme == .dark ? 0.24 : 0.18),
                    palette.secondary.opacity(scheme == .dark ? 0.12 : 0.10),
                    .clear
                ],
                center: .topLeading,
                startRadius: 8,
                endRadius: max(width, height) * 0.72
            )
            .blendMode(scheme == .dark ? .screen : .softLight)
            .allowsHitTesting(false)

            RadialGradient(
                colors: [
                    Color.black.opacity(scheme == .dark ? 0.11 : 0.16),
                    Color.black.opacity(scheme == .dark ? 0.06 : 0.08),
                    Color.clear
                ],
                center: .center,
                startRadius: 12,
                endRadius: max(width, height) * 0.66
            )
            .allowsHitTesting(false)

            lyricsViewport(active: flipped)
                .padding(.vertical, 8)

            MusicPresenceSeal(
                playing: player.playing
            )
            .padding(.trailing, 8)
            .padding(.bottom, 12)
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(scheme == .dark ? 0.34 : 0.68),
                            Color.white.opacity(0.10),
                            palette.highlight.opacity(0.28)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.85
                )
        }
        .overlay(alignment: .topTrailing) {
            Button {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
                    flipped = false
                }
            } label: {
                Image(systemName: "rectangle.on.rectangle")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(.white.opacity(0.88))
                    .frame(width: 34, height: 34)
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(Circle()),
                            interactive: true,
                            showsEdge: true
                        )
                    }
            }
            .buttonStyle(.plain)
            .padding(12)
            .accessibilityLabel(Tr("翻到封面"))
        }
        .shadow(color: Color.black.opacity(scheme == .dark ? 0.30 : 0.18), radius: 26, y: 14)
    }

    private func landscapePlayer(size: CGSize) -> some View {
        let side = artworkSize(in: size)
        return HStack(spacing: max(14, min(30, size.width * 0.025))) {
            artworkPanel(side: side)
                .frame(maxHeight: .infinity)
                .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .simultaneousGesture(songSwitchGesture)
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        flipped.toggle()
                    }
                }

            VStack(spacing: 8) {
                HStack(spacing: 16) {
                    compactTitleBlock
                    socialActions()
                }
                lyricsViewport(active: true)
                    .contentShape(Rectangle())
                    .simultaneousGesture(songSwitchGesture)
                progressBlock(compact: true)
                landscapeControlStrip
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.leading, max(6, size.width * 0.008))
        .padding(.trailing, max(14, size.width * 0.018))
        .padding(.top, 0)
        .padding(.bottom, max(6, L.safeBottom))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityAction(named: Text(Tr("上一首"))) {
            MusicPlayer.shared.prev()
        }
        .accessibilityAction(named: Text(Tr("下一首"))) {
            MusicPlayer.shared.next()
        }
    }

    public var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let landscape = geo.size.width > geo.size.height
                let contentSize = CGSize(
                    width: geo.size.width,
                    height: max(1, geo.size.height - 112)
                )
                let portraitStageHeight = max(
                    300,
                    contentSize.height - max(178, L.safeBottom + 154)
                )
                ZStack {
                    FullPlayerAmbient(track: t)

                    VStack(spacing: 0) {
                        if landscape {
                            playerTopBar()
                        } else {
                            lyricTopBar
                        }

                        Group {
                            if landscape {
                                landscapePlayer(size: contentSize)
                                    .transition(.opacity)
                            } else {
                                VStack(spacing: 0) {
                                    portraitPlayer(size: CGSize(
                                        width: contentSize.width,
                                        height: portraitStageHeight
                                    ))
                                    controlDock(compact: false)
                                        .padding(.horizontal, 22)
                                        .padding(.bottom, max(8, L.safeBottom))
                                }
                                .transition(.opacity)
                            }
                        }
                        .animation(.easeInOut(duration: 0.38), value: landscape)
                    }

                    if sidebarOpen {
                        Color.black.opacity(0.44)
                            .ignoresSafeArea()
                            .contentShape(Rectangle())
                            .onTapGesture { sidebarOpen = false }
                            .transition(.opacity)
                            .zIndex(30)

                        MusicPlayerModeSidebar(
                            primary: palette.primary,
                            secondary: palette.secondary,
                            trackTitle: t?.title ?? "",
                            trackArtist: t?.artistText ?? "",
                            playing: player.playing,
                            selectedModeID: $selectedListeningModeID,
                            onSelect: chooseListeningMode,
                            onClose: { sidebarOpen = false }
                        )
                        .frame(width: min(320, geo.size.width * 0.84))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .ignoresSafeArea()
                        .transition(.move(edge: .leading))
                        .zIndex(31)
                    }
                }
                .frame(width: geo.size.width,
                       height: geo.size.height)
                .onAppear { isLandscape = landscape }
                .onChange(of: landscape) { value in isLandscape = value }
                .animation(.easeOut(duration: 0.28), value: sidebarOpen)
            }
            .navigationBarBackButtonHidden(true)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $shareTo) {
                MusicForwardSheet(items: [
                    MusicForwardItem(kind: "music", content: musicCardJSON)
                ]) {
                    if let track = t {
                        RecommendationEventStore.shared.record(track.id, .share)
                        shareCountNow = max(0, shareCount + 1)
                        Task { await API.shared.musicShareCount(track.id) }
                    }
                }
            }
            .sheet(isPresented: $shareSystem) {
                ShareSheet(items: [shareText])
            }
            .sheet(isPresented: $commentsOpen) {
                MusicCommentsSheet(track: t) { count in
                    commentCountNow = count
                }
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showQueue) {
                queueSheet
            }
            .onAppear {
                PushCenter.setMusicLandscape(true)
                if let t, player.current?.id != t.id { MusicPlayer.shared.play(t) }
                Task { await refreshLike() }
            }
            .onDisappear {
                PushCenter.setMusicLandscape(false)
            }
            .tint(OrbitTheme.jade)
        }
        .swipeBack { closeMe() }
        .background(Color.clear)
        .ignoresSafeArea(.container, edges: .horizontal)
        .statusBar(hidden: !isLandscape)
        .persistentSystemOverlays(isLandscape ? .automatic : .hidden)
    }
}
