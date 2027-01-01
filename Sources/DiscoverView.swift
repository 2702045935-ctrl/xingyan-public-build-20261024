import SwiftUI
import UniformTypeIdentifiers
import CoreLocation
import MapKit
import AVFoundation
import CryptoKit
import XingyanMusicFeature
import XingyanVideoFeature

private struct WorldGroupCard<Content: View>: View {
    let content: Content
    @Environment(\.colorScheme) private var scheme

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
    }

    var body: some View {
        content
            .background {
                shape.fill(C.cardBg)
            }
            .clipShape(shape)
            .overlay {
                shape.stroke(
                    scheme == .dark ? C.hairline : Color.black.opacity(0.045),
                    lineWidth: 0.6
                )
            }
            .shadow(color: Color.black.opacity(scheme == .dark ? 0.12 : 0.035),
                    radius: 10, y: 3)
    }
}

private struct WorldSectionHeading: View {
    let title: String

    var body: some View {
        Text(title)
            .font(systemTextFont(13, .semibold, relativeTo: .subheadline))
            .foregroundStyle(OrbitTheme.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct WorldEntryGroup: Identifiable {
    let id: String
    let title: String
    let items: [DiscoverItem]
}

private struct WorldStarfield: View {
    private struct Star {
        let x: Double
        let y: Double
        let radius: Double
        let phase: Double
        let speed: Double
        let baseAlpha: Double
    }

    private let stars: [Star] = (0..<92).map { i in
        let x = Double((i * 47 + 13) % 101) / 101.0
        let y = Double((i * 73 + 29) % 103) / 103.0
        let depth = Double((i * 31 + 7) % 17) / 16.0
        return Star(
            x: x,
            y: y,
            radius: 0.45 + depth * 1.35,
            phase: Double((i * 19) % 31) / 4.4,
            speed: 0.28 + depth * 0.42,
            baseAlpha: 0.22 + depth * 0.54
        )
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15.0)) { timeline in
            Canvas(opaque: false, rendersAsynchronously: true) { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                for star in stars {
                    let twinkle = 0.5 + 0.5 * sin(time * star.speed + star.phase)
                    let alpha = min(0.92, star.baseAlpha * (0.58 + twinkle * 0.58))
                    let radius = star.radius * (0.90 + twinkle * 0.16)
                    let center = CGPoint(x: star.x * size.width,
                                         y: star.y * size.height)
                    let rect = CGRect(x: center.x - radius,
                                      y: center.y - radius,
                                      width: radius * 2,
                                      height: radius * 2)

                    if star.radius > 1.25 {
                        let glowRect = rect.insetBy(dx: -radius * 5.5,
                                                    dy: -radius * 5.5)
                        context.fill(
                            Path(ellipseIn: glowRect),
                            with: .radialGradient(
                                Gradient(colors: [
                                    Color.white.opacity(alpha * 0.18),
                                    Color.clear
                                ]),
                                center: center,
                                startRadius: 0,
                                endRadius: radius * 6.5
                            )
                        )
                    }

                    context.fill(Path(ellipseIn: rect),
                                 with: .color(Color.white.opacity(alpha)))

                    if star.radius > 1.45 && alpha > 0.48 {
                        var sparkle = Path()
                        sparkle.move(to: CGPoint(x: center.x - radius * 3.2, y: center.y))
                        sparkle.addLine(to: CGPoint(x: center.x + radius * 3.2, y: center.y))
                        sparkle.move(to: CGPoint(x: center.x, y: center.y - radius * 3.2))
                        sparkle.addLine(to: CGPoint(x: center.x, y: center.y + radius * 3.2))
                        context.stroke(sparkle,
                                       with: .color(Color.white.opacity(alpha * 0.20)),
                                       lineWidth: 0.45)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct WorldTopIconPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Circle()
                    .fill(Color.primary.opacity(configuration.isPressed ? 0.06 : 0))
            }
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.92 : 1))
            .animation(reduceMotion ? nil : .easeOut(duration: 0.10),
                       value: configuration.isPressed)
    }
}

private enum WorldVisual {
    static let iconSize: CGFloat = 52
    static let iconRadius: CGFloat = 14

    static let social = [
        Color(hex: 0x28B987),
        Color(hex: 0x0E7D62)
    ]
    static let utility = [
        Color(hex: 0x4A9EFF),
        Color(hex: 0x176BD3)
    ]
    static let commerce = [
        Color(hex: 0xE89032),
        Color(hex: 0xB84C16)
    ]
    static let local = [
        Color(hex: 0x25B8B1),
        Color(hex: 0x0D7C82)
    ]
    static let entertainment = [
        Color(hex: 0x7C72F2),
        Color(hex: 0x4E47C8)
    ]
    static let neutral = [
        Color(hex: 0x8A919C),
        Color(hex: 0x59616D)
    ]

    static var topIconInk: Color { Color.dyn(0x3A3A3C, 0xC7C7CC) }
    static var scanInk: Color { social[1] }
    static var chevronInk: Color { Color.dyn(0xA2A2A7, 0x6E6E73) }
    static let originalIconActions: Set<String> = [
        "music", "games", "channels", "look", "miniapps",
        "news", "live", "nearby", "shake", "bottle"
    ]

    static func keepsOriginalIcon(_ action: String?) -> Bool {
        originalIconActions.contains((action ?? "").lowercased())
    }

    static func colors(for color: String?,
                       action: String?,
                       label: String = "") -> [Color] {
        if let raw = color?.trimmingCharacters(in: .whitespacesAndNewlines),
           !raw.isEmpty {
            let custom = Color(hexString: raw, fallback: 0x4A90D9)
            return [custom, custom.opacity(0.82)]
        }
        let key = (action ?? "").lowercased()
        let title = label.lowercased()
        if ["shop", "mall", "order", "payment"].contains(where: {
            key == $0 || title.contains($0)
        }) {
            return commerce
        }
        if ["nearby", "map", "shake", "bottle", "live", "local"].contains(where: {
            key == $0 || title.contains($0)
        }) {
            return local
        }
        if ["games", "game", "music", "channels", "video", "works"].contains(where: {
            key == $0 || title.contains($0)
        }) {
            return entertainment
        }
        if ["moments", "favorites", "look", "cards", "friend", "social"].contains(where: {
            key == $0 || title.contains($0)
        }) {
            return social
        }
        if ["settings", "general", "privacy"].contains(where: {
            key == $0 || title.contains($0)
        }) {
            return neutral
        }
        return utility
    }
}

private struct XingyanMallMark: View {
    var size: CGFloat = 52

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xEF3541), Color(hex: 0xB40F1A)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: Color(hex: 0xD51624).opacity(0.30),
                        radius: size * 0.16, y: size * 0.08)

            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
                .stroke(Color.white.opacity(0.16), lineWidth: 0.8)

            Ellipse()
                .stroke(Color.white.opacity(0.50), lineWidth: 0.9)
                .frame(width: size * 0.72, height: size * 0.27)
                .rotationEffect(.degrees(-18))

            Image(systemName: "bag.fill")
                .font(.system(size: size * 0.49, weight: .semibold))
                .foregroundStyle(.white)
                .offset(y: size * 0.015)

            Image(systemName: "sparkle")
                .font(.system(size: size * 0.19, weight: .bold))
                .foregroundStyle(Color.white.opacity(0.96))
                .offset(x: size * 0.28, y: -size * 0.26)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private struct WorldPresentedRoute: Identifiable {
    let key: String
    var id: String { key }
}

struct DiscoverView: View {

    @Environment(\.colorScheme) private var scheme
    @ObservedObject private var lang = LangStore.shared
    @ObservedObject private var musicLibrary = MusicLibrary.shared
    @ObservedObject private var musicPlayer = MusicPlayer.shared
    @EnvironmentObject var app: AppState
    @State private var path = NavigationPath()

    @State private var items: [DiscoverItem] = []
    @State private var loaded = false
    @State private var worldArtwork: [String: String] = [:]

    @State private var showScan = false
    @State private var presentedWorldRoute: WorldPresentedRoute?
    @State private var navScrolled: CGFloat = 0
    private var latestThumb: String {
        for m in app.moments {
            if let img = m.images?.first, !img.isEmpty { return img }
            if let c = m.videoCover, !c.isEmpty { return c }
        }
        return ""
    }

    private var latestMoment: Moment? {
        app.moments.first
    }

    private var latestMomentAuthor: String {
        if let name = latestMoment?.author?.name, !name.isEmpty { return name }
        if latestMoment?.mine == true, let name = app.me?.name, !name.isEmpty { return name }
        return Tr("生活圈")
    }

    private var latestMomentAvatar: String {
        if let avatar = latestMoment?.author?.avatarPath, !avatar.isEmpty { return avatar }
        if latestMoment?.mine == true { return app.me?.avatarPath ?? "" }
        return ""
    }

    private var latestMomentText: String {
        let text = (latestMoment?.content ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty { return String(text.prefix(58)) }
        if latestMoment?.video != nil { return Tr("分享了一段新视频") }
        if latestThumb.isEmpty { return Tr("记录此刻，也看看朋友们的日常") }
        return Tr("分享了一张新照片")
    }

    private var latestMomentMedia: [String] {
        var out: [String] = []
        for moment in app.moments {
            if let image = moment.images?.first, !image.isEmpty, !out.contains(image) {
                out.append(image)
            } else if let cover = moment.videoCover, !cover.isEmpty, !out.contains(cover) {
                out.append(cover)
            }
            if out.count == 3 { break }
        }
        return out
    }

    private var momentCountText: String {
        let count = app.moments.count
        if Lang.isRussian {
            return "\(count) новых публикаций"
        }
        if Lang.isEnglish {
            return "\(count) new \(count == 1 ? "post" : "posts")"
        }
        return "\(count) 条新动态"
    }

    private var heroStatusText: String {
        guard !app.moments.isEmpty else {
            return Tr("记录此刻，也看看朋友们的日常")
        }
        if Lang.isRussian {
            return "\(momentCountText) · Сейчас"
        }
        if Lang.isEnglish {
            return "\(momentCountText) · Happening now"
        }
        return "\(momentCountText) · 此刻正在发生"
    }

    private var discoverTopHeader: some View {
        ZStack {
            Text(Tr("世界"))
                .font(systemTextFont(17, .semibold, relativeTo: .headline))
                .foregroundStyle(OrbitTheme.ink)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity)

            HStack(spacing: 2) {
                Spacer(minLength: 0)

                Button {
                    path.append("search")
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(WorldVisual.topIconInk)
                        .frame(width: 42, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(WorldTopIconPressStyle())
                .accessibilityLabel(Tr("搜索"))

                Button {
                    showScan = true
                } label: {
                    Image(systemName: "qrcode.viewfinder")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(WorldVisual.scanInk)
                        .frame(width: 42, height: 42)
                        .contentShape(Rectangle())
                }
                .buttonStyle(WorldTopIconPressStyle())
                .accessibilityLabel(Tr("扫一扫"))
            }
        }
        .padding(.horizontal, 8)
        .frame(height: discoverHeaderHeight)
    }

    private var discoverHeaderHeight: CGFloat {
        let preferred = 17 * fontScale * CareMode.scale
        let titleHeight = UIFontMetrics(forTextStyle: .headline)
            .scaledValue(for: preferred)
        return max(L.navH, ceil(titleHeight + 12))
    }

    private var worldCanvas: Color {
        AppCanvas.isDark(appearance: app.appearance, scheme: scheme)
            ? Color(hex: 0x101012)
            : C.luminousCanvas
    }

    private var worldPageBackground: some View {
        worldCanvas
    }

    private var worldSectionFill: Color {
        C.cardBg
    }

    private var worldRowFill: Color {
        C.cardBg
    }

    private var worldHairline: Color {
        C.hairline
    }

    private func worldSectionHeader(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(systemTextFont(12.5, .semibold, relativeTo: .footnote))
                .foregroundStyle(OrbitTheme.secondary)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .frame(height: 26)
        .accessibilityAddTraits(.isHeader)
    }

    private func worldUpdatesRow(_ item: DiscoverItem) -> some View {
        Button {
            open(item)
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: WorldVisual.social,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2
                        )
                        .frame(width: 58, height: 58)

                    if !latestThumb.isEmpty {
                        RemoteImage(path: latestThumb, mode: .fill, maxSide: 180)
                            .frame(width: 50, height: 50)
                            .clipShape(Circle())
                    } else {
                        Avatar(path: latestMomentAvatar,
                               size: 50, circle: true)
                    }
                }
                .frame(width: 60, height: 60)

                VStack(alignment: .leading, spacing: scheme == .dark ? 4 : 5) {
                    Text(Tr(item.label))
                        .font(pfStyled(size: scheme == .dark ? 16.5 : 17,
                                       weight: .medium))
                        .foregroundStyle(OrbitTheme.ink)
                        .lineLimit(1)
                    Text(heroStatusText)
                        .font(pfStyled(size: scheme == .dark ? 13 : 13.5,
                                       weight: .regular))
                        .foregroundStyle(OrbitTheme.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                if !app.moments.isEmpty {
                    Text(UnreadBadgeText.value(app.moments.count))
                        .font(pfStyled(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .padding(.horizontal, app.moments.count > 9 ? 5.5 : 0)
                        .frame(
                            minWidth: ChatBadgeMetrics.minSide,
                            minHeight: ChatBadgeMetrics.minSide
                        )
                        .background(Capsule().fill(ChatNotificationVisual.color))
                }
            }
            .padding(.horizontal, 16)
            .frame(height: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
        .accessibilityElement(children: .combine)
    }

    private func worldFlatRow(_ item: DiscoverItem) -> some View {
        let colors = WorldVisual.colors(
            for: item.color,
            action: item.action,
            label: item.label
        )
        let keepsOriginalIcon = WorldVisual.keepsOriginalIcon(item.action)
        let artwork = worldArtworkPath(item)

        return Button {
            open(item)
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    if keepsOriginalIcon {
                        RoundedRectangle(cornerRadius: WorldVisual.iconRadius,
                                         style: .continuous)
                            .fill(colors[0])
                    } else {
                        RoundedRectangle(cornerRadius: WorldVisual.iconRadius,
                                         style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: colors,
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )

                        RoundedRectangle(cornerRadius: WorldVisual.iconRadius,
                                         style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.18), .clear],
                                    startPoint: .top,
                                    endPoint: .center
                                )
                            )
                    }

                    if !artwork.isEmpty {
                        RemoteImage(path: artwork, mode: .fill, maxSide: 180)
                            .frame(width: WorldVisual.iconSize,
                                   height: WorldVisual.iconSize)
                            .clipShape(RoundedRectangle(cornerRadius: WorldVisual.iconRadius,
                                                       style: .continuous))
                    } else {
                        Image(systemName: RowIcon.sf(action: item.action,
                                                     label: item.label))
                            .font(.system(size: keepsOriginalIcon ? 21 : 20,
                                          weight: .semibold))
                            .foregroundStyle(.white)
                            .shadow(color: keepsOriginalIcon
                                    ? .clear
                                    : Color.black.opacity(0.16),
                                    radius: keepsOriginalIcon ? 0 : 0.8,
                                    y: keepsOriginalIcon ? 0 : 0.6)
                    }

                    if !keepsOriginalIcon {
                        RoundedRectangle(cornerRadius: WorldVisual.iconRadius,
                                         style: .continuous)
                            .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.7)
                    }
                }
                .frame(width: WorldVisual.iconSize,
                       height: WorldVisual.iconSize)
                .shadow(color: keepsOriginalIcon
                        ? .clear
                        : colors[1].opacity(0.18),
                        radius: keepsOriginalIcon ? 0 : 4.5,
                        y: keepsOriginalIcon ? 0 : 2)

                VStack(alignment: .leading, spacing: scheme == .dark ? 3 : 4) {
                    Text(Tr(item.label))
                        .font(pfStyled(size: 16.5,
                                       weight: .medium))
                        .foregroundStyle(OrbitTheme.ink)
                        .lineLimit(1)
                    Text(worldSubtitle(item))
                        .font(pfStyled(size: scheme == .dark ? 13.5 : 13,
                                       weight: .regular))
                        .foregroundStyle(OrbitTheme.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(WorldVisual.chevronInk)
            }
            .padding(.horizontal, 16)
            .frame(height: 64)
            .background(worldRowFill)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(worldHairline)
                .frame(height: 0.5)
                .padding(.leading, 80)
        }
        .accessibilityElement(children: .combine)
    }

    private func worldEntryIcon(_ item: DiscoverItem) -> some View {
        let colors = WorldVisual.colors(
            for: item.color,
            action: item.action,
            label: item.label
        )
        let keepsOriginalIcon = WorldVisual.keepsOriginalIcon(item.action)
        let artwork = worldArtworkPath(item)

        return ZStack {
            if keepsOriginalIcon {
                RoundedRectangle(cornerRadius: WorldVisual.iconRadius,
                                 style: .continuous)
                    .fill(colors[0])
            } else {
                RoundedRectangle(cornerRadius: WorldVisual.iconRadius,
                                 style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: colors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                RoundedRectangle(cornerRadius: WorldVisual.iconRadius,
                                 style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.18), .clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
            }

            if !artwork.isEmpty {
                RemoteImage(path: artwork, mode: .fill, maxSide: 180)
                    .frame(width: WorldVisual.iconSize,
                           height: WorldVisual.iconSize)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: WorldVisual.iconRadius,
                            style: .continuous
                        )
                    )
            } else {
                Image(systemName: RowIcon.sf(action: item.action,
                                             label: item.label))
                    .font(.system(size: keepsOriginalIcon ? 21 : 20,
                                  weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(color: keepsOriginalIcon
                            ? .clear
                            : Color.black.opacity(0.16),
                            radius: keepsOriginalIcon ? 0 : 0.8,
                            y: keepsOriginalIcon ? 0 : 0.6)
            }

            if !keepsOriginalIcon {
                RoundedRectangle(cornerRadius: WorldVisual.iconRadius,
                                 style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.7)
            }
        }
        .frame(width: WorldVisual.iconSize,
               height: WorldVisual.iconSize)
        .shadow(color: keepsOriginalIcon
                ? .clear
                : colors[1].opacity(0.18),
                radius: keepsOriginalIcon ? 0 : 4.5,
                y: keepsOriginalIcon ? 0 : 2)
    }

    private func worldEntryTile(_ item: DiscoverItem) -> some View {
        Button {
            open(item)
        } label: {
            VStack(spacing: 7) {
                worldEntryIcon(item)

                Text(Tr(item.label))
                    .font(systemTextFont(12, .medium, relativeTo: .caption1))
                    .foregroundStyle(OrbitTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 78, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.95))
        .accessibilityLabel(
            Tr(item.label) + "，" + worldSubtitle(item)
        )
    }

    private func worldEntryGroupSection(_ group: WorldEntryGroup) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            WorldSectionHeading(title: group.title)

            LazyVGrid(columns: worldColumns, spacing: 16) {
                ForEach(group.items) { item in
                    worldEntryTile(item)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }

    private func worldEntryGroupsCard(_ groups: [WorldEntryGroup]) -> some View {
        WorldGroupCard {
            VStack(spacing: 0) {
                ForEach(groups.indices, id: \.self) { index in
                    worldEntryGroupSection(groups[index])

                    if index < groups.count - 1 {
                        Rectangle()
                            .fill(worldHairline)
                            .frame(height: 0.5)
                            .padding(.horizontal, 16)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
    }

    private func worldShopRow(_ item: DiscoverItem) -> some View {
        Button {
            open(item)
        } label: {
            HStack(spacing: 12) {
                XingyanMallMark(size: 52)

                VStack(alignment: .leading, spacing: 4) {
                    Text(Tr("星选商城"))
                        .font(pfStyled(size: 16.5, weight: .medium))
                        .foregroundStyle(OrbitTheme.ink)
                    Text(Tr("今日精选 · 每日上新"))
                        .font(pfStyled(size: 13, weight: .regular))
                        .foregroundStyle(OrbitTheme.secondary)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(WorldVisual.chevronInk)
            }
            .padding(.horizontal, 16)
            .frame(height: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
        .accessibilityElement(children: .combine)
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack(alignment: .top) {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        Color.clear.frame(height: discoverHeaderHeight)

                        if let hero = worldHeroItem {
                            worldSectionHeader(Tr("动态"))
                            WorldGroupCard {
                                worldUpdatesRow(hero)
                            }
                            .padding(.horizontal, 16)
                            Color.clear.frame(height: 12)
                        }

                        if worldShopItem != nil || !worldEntryGroups.isEmpty {
                            worldSectionHeader(Tr("探索"))

                            if let shop = worldShopItem {
                                WorldGroupCard {
                                    worldShopRow(shop)
                                }
                                .padding(.horizontal, 16)
                                Color.clear.frame(height: 10)
                            }

                            if !worldEntryGroups.isEmpty {
                                worldEntryGroupsCard(worldEntryGroups)
                            }
                        }

                        Color.clear
                            .frame(height: max(24, L.safeBottom + L.tabH + 12))
                    }
                    .background {
                        NativeTopScrollObserver { y in
                            let next: CGFloat = y > 8 ? 1 : 0
                            if navScrolled != next { navScrolled = next }
                        } onScrollViewReady: { scroll in
                            NativeTopScrollRegistry.shared.discover = scroll
                        }
                    }
                }

                .background(Color.clear)

                discoverTopHeader
                    .measure("discover.nav")
                    .background {
                        ZStack {
                            NativeTopGlassMask(active: navScrolled > 0,
                                               base: worldCanvas)
                            if #available(iOS 26.0, *) {
                                NativeScrollEdgeElementBridge(
                                    scrollView: { NativeTopScrollRegistry.shared.discover }
                                )
                            }
                        }
                        .ignoresSafeArea(edges: .top)
                    }
                    .contentShape(Rectangle())
                    .zIndex(10)
            }
            .background(worldPageBackground.ignoresSafeArea(edges: .bottom))

            .background(worldPageBackground.ignoresSafeArea(edges: .top))
            .toolbar(.hidden, for: .navigationBar)
            .overlay {
                if app.offline && path.isEmpty {
                    worldOfflineView
                        .transition(.opacity)
                }
            }
            .systemAnimation(.easeInOut(duration: 0.2), value: app.offline)
            .navigationDestination(for: String.self) { key in
                if key == "moments" {
                    MomentsView()
                } else if key == "nearby" {
                    NearbyPageView()
        } else if key == "shake" {

            BottlePageView()
        } else if key == "bottle" {

            BottlePageView()
                } else if key == "live" {
                    LiveListView()
                } else if key == "games" {
                    GamesPageView()
                } else if key == "channels" {
                    ChannelsView()
                } else if key == "look" {
                    LookView()
                } else if key == "search" {
                    SearchAllView()
                } else if key == "news" {
                    NewsView()
                } else if key == "music" {

                    ListenView(onLeave: {
                        DispatchQueue.main.async {
                            path = NavigationPath()
                        }
                    })
                } else if key == "miniapps" {

                    MiniAppsView()
                } else if key == "shop" || key == "mall" {
                    MallAuthGate { MallNativeView(app: app) }
                        .environmentObject(app)
                } else if key.hasPrefix("soon:") {
                    ComingSoonView(title: String(key.dropFirst(5)))
                } else {
                    ComingSoonView(title: key)
                }
            }
        }

        .onReceive(Realtime.shared.$event) { ev in
            guard ev.tick > 0 else { return }
            if ev.type == "moment" {
                if ev.action == "like", ev.userId == app.me?.id { return }
                Task { await app.loadMoments() }
            } else if ev.user != nil {
                Task { await app.loadMoments() }
            }
            if ev.type == "ui" { Task { await loadItems() } }
        }

        .onReceive(NotificationCenter.default.publisher(for: .chrisUIPrefsChanged)) { _ in
            Task { await loadItems() }
        }
        .onChange(of: app.offline) { off in
            if !off { Task { await loadItems() } }
        }
        .task {
            if !loaded { await loadItems() }
            if worldArtwork.isEmpty { await loadWorldArtwork() }
        }
        .fullScreenCover(isPresented: $showScan) {
            ScannerView { text in handleScanned(text, app: app) }
        }
        .fullScreenCover(item: $presentedWorldRoute) { route in
            if route.key == "music" {
                ListenView(onLeave: {
                    presentedWorldRoute = nil
                })
                .environmentObject(app)
            } else {
                NavigationStack {
                    worldDestination(route.key)
                        .environmentObject(app)
                }
            }
        }
    }

    private var worldOfflineView: some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(OrbitTheme.secondary)
                .frame(width: 72, height: 72)
                .background(Color.primary.opacity(0.045), in: Circle())

            VStack(spacing: 6) {
                Text(Tr("世界暂时离线"))
                    .font(pfStyled(size: 20, weight: .semibold))
                    .foregroundStyle(OrbitTheme.ink)
                Text(Tr("连接恢复后会自动刷新，旧页面不会继续显示。"))
                    .font(pfStyled(size: 13))
                    .foregroundStyle(OrbitTheme.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                Task { await app.checkReachability() }
            } label: {
                Text(Tr("重新加载"))
                    .font(pfStyled(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22)
                    .frame(height: 42)
                    .background(WorldVisual.social[1], in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 34)
        .background(worldCanvas.ignoresSafeArea())
    }

    private var grouped: [[DiscoverItem]] {

        let source = effectiveItems
        let visible = MomentsPref.isOn ? source : source.filter { $0.action != "moments" }
        var out: [[DiscoverItem]] = []
        var last: Int? = nil
        for it in visible {
            let g = it.group ?? 1
            if last == nil || g != last! { out.append([]); last = g }
            out[out.count - 1].append(it)
        }
        return out
    }

    private var effectiveItems: [DiscoverItem] {
        var list = items
        let mall = DiscoverItem(id: "d11", label: "商城", icon: "i.shop",
                                svg: I.wallet, color: "#E02A0F", action: "shop",
                                group: 6, enabled: true)
        if let index = list.firstIndex(where: { $0.action == "shop" || $0.action == "mall" }) {
            list[index] = mall
        } else {
            list.append(mall)
        }
        if !list.contains(where: { $0.action == "miniapps" }) {
            list.insert(
                DiscoverItem(id: "d12", label: "小程序", icon: "i.miniapps",
                             svg: "", color: "#239B68", action: "miniapps",
                             group: 1, enabled: true),
                at: 0
            )
        }
        return list
    }

    private var visibleWorldItems: [DiscoverItem] {
        grouped.flatMap { $0 }.filter { $0.action != "map" }
    }

    private var worldShopItem: DiscoverItem? {
        visibleWorldItems.first { $0.action == "shop" || $0.action == "mall" }
    }

    private var worldHeroItem: DiscoverItem? {
        visibleWorldItems.first { $0.action == "moments" }
    }

    private var worldGridItems: [DiscoverItem] {
        visibleWorldItems.filter {
            $0.action != "shop" && $0.action != "mall" && $0.action != "moments"
        }
    }

    private var worldColumns: [GridItem] {
        [
            GridItem(.flexible(), spacing: 8),
            GridItem(.flexible(), spacing: 8),
            GridItem(.flexible(), spacing: 8),
            GridItem(.flexible(), spacing: 8)
        ]
    }

    private var worldEntryGroups: [WorldEntryGroup] {
        let rules: [(id: String, title: String, actions: Set<String>)] = [
            ("content", Tr("内容与现场"),
             ["channels", "live", "news", "music", "games"]),
            ("discover", Tr("发现"),
             ["nearby", "bottle", "shake", "look", "search"]),
            ("tools", Tr("工具与效率"),
             ["scan", "miniapps"])
        ]
        var used: Set<String> = []
        var groups: [WorldEntryGroup] = []
        for rule in rules {
            let entries = worldGridItems.filter {
                rule.actions.contains($0.action ?? "")
            }
            if !entries.isEmpty {
                used.formUnion(entries.map(\.id))
                groups.append(WorldEntryGroup(id: rule.id,
                                              title: rule.title,
                                              items: entries))
            }
        }
        let remaining = worldGridItems.filter { !used.contains($0.id) }
        if !remaining.isEmpty {
            groups.append(WorldEntryGroup(id: "more",
                                          title: Tr("更多"),
                                          items: remaining))
        }
        return groups
    }

    private func worldSubtitle(_ item: DiscoverItem) -> String {
        switch item.action ?? "" {
        case "moments": return Tr("好友动态与日常分享")
        case "channels": return Tr("短视频与创作者内容")
        case "live": return Tr("正在直播与热门房间")
        case "scan": return Tr("扫描二维码与条形码")
        case "map": return Tr("星轨地图与导航")
        case "bottle", "shake": return Tr("随机遇见有趣的人")
        case "look": return Tr("发现值得阅读的内容")
        case "search": return Tr("搜人、消息与世界内容")
        case "nearby": return Tr("附近的人与同城动态")
        case "news": return Tr("热点资讯与实时榜单")
        case "games": return Tr("小游戏与好友排行榜")
        case "music": return Tr("听歌、歌单与音乐分享")
        case "miniapps": return Tr("常用工具与轻量服务")
        default: return Tr("打开这个功能入口")
        }
    }

    private func worldArtworkPath(_ item: DiscoverItem) -> String {
        switch item.action ?? "" {
        case "music":
            let recent = musicLibrary.recents.first?.cover ?? ""
            if !recent.isEmpty { return recent }
            return musicPlayer.current?.cover ?? worldArtwork["music"] ?? ""
        case "channels":
            return latestThumb.isEmpty ? (worldArtwork["channels"] ?? "") : latestThumb
        default:
            return worldArtwork[item.action ?? ""] ?? ""
        }
    }

    private func loadWorldArtwork() async {
        async let appRequest = API.shared.miniApps()
        async let musicRequest = API.shared.musicTracks()
        async let newsRequest = API.shared.news(
            source: "qq",
            limit: 1,
            offset: 0
        )
        let apps = await appRequest
        let tracks = await musicRequest
        let feed = try? await newsRequest
        var artwork: [String: String] = [:]
        if let cover = apps.first(where: {
            !$0.isGame && !($0.cover ?? "").isEmpty
        })?.cover {
            artwork["miniapps"] = cover
        }
        if let cover = apps.first(where: {
            $0.isGame && !($0.cover ?? "").isEmpty
        })?.cover {
            artwork["games"] = cover
        }
        if let cover = tracks.first(where: { !($0.cover ?? "").isEmpty })?.cover {
            artwork["music"] = cover
        }
        if let cover = feed?.items.first(where: {
            !$0.cover.isEmpty
        })?.cover {
            artwork["news"] = cover
        }
        worldArtwork = artwork
    }

    private func worldFeatureCard(_ item: DiscoverItem) -> some View {
        Button {
            open(item)
        } label: {
            ZStack(alignment: .bottomLeading) {
                if latestThumb.isEmpty {
                    LinearGradient(
                        colors: [Color(hex: 0x10271F), Color(hex: 0x275F4E), Color(hex: 0x0F1B17)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                } else {
                    RemoteImage(path: latestThumb, mode: .fill, maxSide: 900)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipped()
                }

                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.05), location: 0),
                        .init(color: .black.opacity(0.18), location: 0.38),
                        .init(color: .black.opacity(0.88), location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                Circle()
                    .stroke(Color.white.opacity(0.10), lineWidth: 0.8)
                    .frame(width: 230, height: 230)
                    .offset(x: 220, y: -104)
                Circle()
                    .stroke(Color.white.opacity(0.06), lineWidth: 0.8)
                    .frame(width: 150, height: 150)
                    .offset(x: 272, y: 52)

                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 8) {
                        HStack(spacing: 7) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 12, weight: .semibold))
                            Text(Tr(item.label))
                                .font(pfStyled(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(.white.opacity(0.94))
                        .padding(.horizontal, 11)
                        .frame(height: 30)
                        .background(C.floatingSurface, in: Capsule())

                        if app.showDot("momentsRow", auto: !latestThumb.isEmpty) {
                            Circle()
                                .fill(Color(hex: 0xFF5A52))
                                .frame(width: 7, height: 7)
                        }

                        Spacer(minLength: 6)

                        Text(momentCountText)
                            .font(pfStyled(size: 10.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.86))
                            .padding(.horizontal, 10)
                            .frame(height: 27)
                            .background(Color.black.opacity(0.22), in: Capsule())
                    }

                    Spacer(minLength: 24)

                    HStack(alignment: .bottom, spacing: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(Tr("生活圈"))
                                .font(pfStyled(size: 25, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.25), radius: 7, y: 3)

                            HStack(spacing: 8) {
                                Avatar(path: latestMomentAvatar,
                                       size: 26, radius: 13, circle: true)
                                    .overlay(Circle().stroke(Color.white.opacity(0.72),
                                                             lineWidth: 1))
                                Text(latestMomentAuthor)
                                    .font(pfStyled(size: 11.5, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.84))
                                    .lineLimit(1)
                            }

                            Text(latestMomentText)
                                .font(pfStyled(size: 12.5, weight: .regular))
                                .foregroundStyle(.white.opacity(0.72))
                                .lineLimit(2)
                                .lineSpacing(2)
                        }

                        Spacer(minLength: 4)

                        if latestMomentMedia.count > 1 {
                            HStack(spacing: -12) {
                                ForEach(Array(latestMomentMedia.dropFirst().enumerated()),
                                        id: \.offset) { index, media in
                                    RemoteImage(path: media, mode: .fill, maxSide: 260)
                                        .frame(width: 62, height: 76)
                                        .clipShape(RoundedRectangle(cornerRadius: 12,
                                                                    style: .continuous))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .stroke(Color.white.opacity(0.28), lineWidth: 0.8)
                                        }
                                        .rotationEffect(.degrees(index == 0 ? -4 : 4))
                                        .shadow(color: .black.opacity(0.20), radius: 8, y: 4)
                                }
                            }
                            .padding(.trailing, 4)
                        }
                    }

                    HStack(spacing: 7) {
                        Text(Tr("打开生活圈"))
                            .font(pfStyled(size: 11.5, weight: .semibold))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10.5, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 31)
                    .background(OrbitTheme.jade.opacity(0.92), in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 0.7))
                    .padding(.top, 14)
                }
                    .padding(18)
            }
            .frame(height: 232)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Color.white.opacity(0.13), lineWidth: 0.8)
            }
            .shadow(color: Color(hex: 0x14231D).opacity(0.20), radius: 18, y: 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
        .accessibilityElement(children: .combine)
    }

    private func worldEntryCard(_ item: DiscoverItem) -> some View {
        let accent = Color(hexString: item.color ?? "#4A90D9", fallback: 0x4A90D9)
        let artwork = worldArtworkPath(item)
        return Button {
            open(item)
        } label: {
            ZStack(alignment: .bottomLeading) {
                if artwork.isEmpty {
                    LinearGradient(
                        colors: [
                            accent.opacity(0.96),
                            accent.opacity(0.78),
                            Color(hex: 0x17201C)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                } else {
                    RemoteImage(path: artwork, mode: .fill, maxSide: 720)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .clipped()
                }

                LinearGradient(
                    colors: [
                        Color.black.opacity(artwork.isEmpty ? 0.02 : 0.05),
                        Color.black.opacity(artwork.isEmpty ? 0.08 : 0.25),
                        Color.black.opacity(artwork.isEmpty ? 0.42 : 0.68)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.white.opacity(artwork.isEmpty ? 0.18 : 0.20))
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Color.white.opacity(0.20), lineWidth: 0.7)
                            Image(systemName: RowIcon.sf(action: item.action, label: item.label))
                                .font(.system(size: 18.5, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .frame(width: 42, height: 42)

                        Spacer(minLength: 6)

                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 27, height: 27)
                            .background(Circle().fill(Color.white.opacity(0.16)))
                            .overlay(Circle().stroke(Color.white.opacity(0.16), lineWidth: 0.7))
                    }

                    Spacer(minLength: 28)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(Tr(item.label))
                            .font(pfStyled(size: 16.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(worldSubtitle(item))
                            .font(pfStyled(size: 11.5, weight: .regular))
                            .foregroundStyle(.white.opacity(0.74))
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                    .padding(14)
            }
            .frame(maxWidth: .infinity, minHeight: 148, maxHeight: 148)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.12), lineWidth: 0.7)
            }
            .shadow(color: accent.opacity(0.10), radius: 10, y: 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
        .accessibilityElement(children: .combine)
    }

    private func worldShopCard(_ item: DiscoverItem) -> some View {
        Button {
            open(item)
        } label: {
            ZStack(alignment: .leading) {
                LinearGradient(
                    colors: [Color(hex: 0xA51612), Color(hex: 0xD72A20)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(Color.white.opacity(0.055))
                    .frame(width: 156, height: 156)
                    .offset(x: 230, y: -54)
                Circle()
                    .stroke(Color.white.opacity(0.12), lineWidth: 0.8)
                    .frame(width: 104, height: 104)
                    .offset(x: 264, y: 44)

                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(Color.white.opacity(0.14))
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(Color.white.opacity(0.13), lineWidth: 0.7)
                        Image(systemName: "bag.fill")
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .frame(width: 48, height: 48)

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 7) {
                            Text(Tr("星选商城"))
                                .font(pfStyled(size: 18, weight: .semibold))
                                .foregroundStyle(.white)
                            Text(Tr("今日精选"))
                                .font(pfStyled(size: 9.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.88))
                                .padding(.horizontal, 7)
                                .frame(height: 20)
                                .background(Capsule().fill(Color.white.opacity(0.13)))
                        }
                        Text(Tr("自营与第三方好物 · 每日上新"))
                            .font(pfStyled(size: 11.5))
                            .foregroundStyle(.white.opacity(0.72))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Color.white.opacity(0.13)))
                        .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 0.7))
                }
                    .padding(.horizontal, 16)
            }
            .frame(height: 96)
            .clipShape(
                RoundedRectangle(
                    cornerRadius: XDesign.Radius.sheet,
                    style: .continuous
                )
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
        .accessibilityElement(children: .combine)
    }

    private func loadItems() async {
        if items.isEmpty {
            items = DiscoverItem.builtin
            loaded = true
        }
        if let cached = FeatureManifestStore.cachedItems(),
           !cached.isEmpty {
            items = cached
            loaded = true
        }
        if let data = try? await API.shared.signedFeatureManifest(),
           let list = try? FeatureManifestStore.verifyAndCache(data),
           !list.isEmpty {
            items = list
            loaded = true
        } else if let list = try? await API.shared.discover(),
                  !list.isEmpty {
            items = list
            loaded = true
        } else if items.isEmpty {
            items = DiscoverItem.builtin
            loaded = true
        }
    }

    private func open(_ item: DiscoverItem) {
        let action = item.action ?? "soon"
        let label = item.label.trimmingCharacters(in: .whitespacesAndNewlines)
        if ["listen", "听一听", "听音乐", "音乐"].contains(action)
            || label == "听一听" || label == "听音乐" {
            presentedWorldRoute = WorldPresentedRoute(key: "music")
            return
        }
        switch action {
        case "scan":
            showScan = true
        case "mall":
            presentedWorldRoute = WorldPresentedRoute(key: "shop")
        case "soon":
            presentedWorldRoute = WorldPresentedRoute(key: "soon:" + item.label)
        default:
            presentedWorldRoute = WorldPresentedRoute(key: action)
        }
    }

    @ViewBuilder
    private func worldDestination(_ key: String) -> some View {
        switch key {
        case "moments": MomentsView()
        case "map": ComingSoonView(title: Tr("星轨地图"))
        case "nearby": NearbyPageView()
        case "shake", "bottle": BottlePageView()
        case "live": LiveListView()
        case "games": GamesPageView()
        case "channels": ChannelsView()
        case "look": LookView()
        case "search": SearchAllView()
        case "news": NewsView(modal: true)
        case "music":
            ListenView(onLeave: {
                presentedWorldRoute = nil
            })
        case "miniapps": MiniAppsView(modal: true)
        case "shop": MallAuthGate { MallNativeView(app: app) }
        default: ComingSoonView(title: String(key.dropFirst(5)))
        }
    }

    private var gap: some View {
        Rectangle().fill(C.pageBg).frame(height: L.groupGap)
    }

    private var rowLine: some View {
        Rectangle()
            .fill(OrbitTheme.divider)
            .frame(height: 0.5)
            .padding(.leading, L.menuLineInset)
    }
}

private struct SystemComposerPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.58 : 1)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.08),
                value: configuration.isPressed
            )
    }
}

extension DiscoverItem {
    static var builtin: [DiscoverItem] {
        [
            DiscoverItem(id: "d01", label: "生活圈", icon: "i.moments", svg: I.moments,
                         color: "#4A90D9", action: "moments", group: 1, enabled: true),
            DiscoverItem(id: "d12", label: "小程序", icon: "i.miniapps", svg: "",
                         color: "#239B68", action: "miniapps", group: 1, enabled: true),
            DiscoverItem(id: "d02", label: "视频号", icon: "i.channels", svg: I.channels,
                         color: "#F2943B", action: "channels", group: 2, enabled: true),
            DiscoverItem(id: "d03", label: "直播", icon: "i.live", svg: I.live,
                         color: "#F4525B", action: "live", group: 2, enabled: true),
            DiscoverItem(id: "d04", label: "扫一扫", icon: "i.scan", svg: I.scan,
                         color: "#3D83E7", action: "scan", group: 3, enabled: true),

            DiscoverItem(id: "d05", label: "漂流瓶", icon: "i.shake", svg: I.shake,
                         color: "#2E7BD6", action: "bottle", group: 3, enabled: true),
            DiscoverItem(id: "d06", label: "看一看", icon: "i.look", svg: I.look,
                         color: "#7275E9", action: "look", group: 4, enabled: true),
            DiscoverItem(id: "d07", label: "搜一搜", icon: "i.searchRow", svg: I.searchRow,
                         color: "#59C47E", action: "search", group: 4, enabled: true),
            DiscoverItem(id: "d08", label: "附近", icon: "i.nearby", svg: I.nearby,
                         color: "#3D83E7", action: "nearby", group: 5, enabled: true),
            DiscoverItem(id: "d09", label: "星联世界", icon: "i.searchBig", svg: "",
                         color: "#2C7BE5", action: "news", group: 6, enabled: true),
            DiscoverItem(id: "d10", label: "游戏", icon: "i.game", svg: I.game,
                         color: "#9A6AE8", action: "games", group: 7, enabled: true),
            DiscoverItem(id: "d11", label: "商城", icon: "i.shop", svg: I.wallet,
                         color: "#E02A0F", action: "shop", group: 6, enabled: true)
        ]
    }

    static var builtinMe: [DiscoverItem] {
        [
            DiscoverItem(id: "m01", label: "服务", icon: "i.wallet", svg: I.wallet,
                         color: "#59C47E", action: "service", group: 1, enabled: true),
            DiscoverItem(id: "m02", label: "收藏", icon: "i.star", svg: I.star,
                         color: "#4489EA", action: "favorites", group: 2, enabled: true),

            DiscoverItem(id: "m07", label: "小店与卡包", icon: "i.wallet", svg: I.wallet,
                         color: "#E08A22", action: "shop", group: 2, enabled: true),
            DiscoverItem(id: "m03", label: "生活圈", icon: "i.album", svg: I.album,
                         color: "#7275E9", action: "moments", group: 2, enabled: true),
            DiscoverItem(id: "m04", label: "作品", icon: "i.works", svg: I.works,
                         color: "#3D83E7", action: "works", group: 2, enabled: true),
            DiscoverItem(id: "m05", label: "表情", icon: "i.sticker", svg: I.sticker,
                         color: "#F5C144", action: "stickers", group: 3, enabled: true),
            DiscoverItem(id: "m06", label: "设置", icon: "i.gear", svg: I.gear,
                         color: "#3D83E7", action: "settings", group: 4, enabled: true)
        ]
    }
}

struct ComingSoonView: View {
    let title: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 12) {
            Text(title).font(pf(17)).foregroundColor(C.label)
            Text(Tr("这一页排在下一批")).font(pf(14)).foregroundColor(C.subLabel)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(C.pageBg)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left").font(pf(18, .medium))
                }
            }
            ToolbarItem(placement: .principal) {
                Text(title).font(pf(UIConfig.num("navTitle", 17))).foregroundColor(C.label)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .swipeBack { dismiss() }
        .hidesTabBar()
    }
}

private final class MomentCoverPullBox {
    var value: CGFloat = 0
}

private final class MomentDragClock {
    var lastDragAt = Date(timeIntervalSince1970: 0)
}

private enum MomentCoverSheet: Identifiable {
    case source
    case photo
    case camera
    case video
    case videoCamera
    case crop(UIImage)

    var id: String {
        switch self {
        case .source: return "source"
        case .photo: return "photo"
        case .camera: return "camera"
        case .video: return "video"
        case .videoCamera: return "video-camera"
        case .crop: return "crop"
        }
    }
}

/// The cover video can land on either direct media origin, so AVPlayer cannot
/// rely on a single URL or on AVFoundation accepting the app's pinned TLS
/// session. Resolve and cache the file through the same authenticated download
/// path used by chat media, then play the verified local copy.
private actor MomentCoverVideoCache {
    static let shared = MomentCoverVideoCache()

    private var inFlight: [String: Task<URL?, Never>] = [:]

    func localFile(for rawPath: String) async -> URL? {
        let path = rawPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !path.isEmpty else { return nil }
        let clean = path.split(separator: "?", maxSplits: 1)
            .first.map(String.init) ?? path
        if let local = LocalStore.localURL(clean), Self.playable(local) {
            return local
        }
        if let cached = Self.cachedFile(for: path) {
            return cached
        }
        if let task = inFlight[path] {
            return await task.value
        }
        let task = Task<URL?, Never> {
            await Self.download(path)
        }
        inFlight[path] = task
        let result = await task.value
        inFlight[path] = nil
        return result
    }

    private nonisolated static func playable(_ url: URL) -> Bool {
        guard FileManager.default.fileExists(atPath: url.path),
              let values = try? url.resourceValues(forKeys: [.fileSizeKey]),
              (values.fileSize ?? 0) > 0 else {
            return false
        }
        return true
    }

    private nonisolated static func cachedFile(for path: String) -> URL? {
        guard let destination = cacheURL(for: path),
              playable(destination) else {
            return nil
        }
        return destination
    }

    private nonisolated static func cacheURL(for path: String) -> URL? {
        let clean = path.split(separator: "?", maxSplits: 1)
            .first.map(String.init) ?? path
        let ext = (clean as NSString).pathExtension.lowercased()
        let safeExt = ["mp4", "mov", "m4v", "webm"].contains(ext)
            ? ext : "mp4"
        let digest = SHA256.hash(data: Data(clean.utf8))
            .prefix(12)
            .map { String(format: "%02x", $0) }
            .joined()
        return LocalStore.localURL("moment-cover-\(digest).\(safeExt)")
    }

    private nonisolated static func candidateURLs(for path: String) -> [URL] {
        var out: [URL] = []
        func add(_ url: URL?) {
            guard let url, !out.contains(url) else { return }
            out.append(url)
        }
        add(API.shared.assetURL(path))
        let clean = path.split(separator: "?", maxSplits: 1)
            .first.map(String.init) ?? path
        guard let range = clean.range(of: "/uploads/") else {
            return out
        }
        let relative = String(clean[range.lowerBound...])
        let query = path.split(separator: "?", maxSplits: 1)
            .dropFirst()
            .first
            .map(String.init)
        func add(base: String, prefix: String = "") {
            guard var components = URLComponents(string: base) else {
                return
            }
            components.path = prefix + relative
            components.query = query
            components.fragment = nil
            add(components.url)
        }
        add(base: API.publicIngressBase, prefix: API.publicIngressPath)
        for base in API.directUploadBases + API.legacyMediaReadBases {
            add(base: base)
        }
        return out
    }

    private nonisolated static func download(_ path: String) async -> URL? {
        guard let destination = cacheURL(for: path) else { return nil }
        let fm = FileManager.default
        let directory = destination.deletingLastPathComponent()
        let temporary = directory.appendingPathComponent(
            ".moment-cover-\(UUID().uuidString).download"
        )
        do {
            try fm.createDirectory(at: directory,
                                   withIntermediateDirectories: true)
        } catch {
            return nil
        }
        defer { try? fm.removeItem(at: temporary) }
        for candidate in candidateURLs(for: path) {
            if Task.isCancelled { return nil }
            try? fm.removeItem(at: temporary)
            do {
                try await API.shared.downloadAssetToDisk(
                    candidate,
                    destination: temporary
                )
                guard playable(temporary) else { continue }
                if fm.fileExists(atPath: destination.path) {
                    try fm.removeItem(at: destination)
                }
                try fm.moveItem(at: temporary, to: destination)
                return destination
            } catch {
                continue
            }
        }
        return nil
    }
}

private struct MomentCoverVideoView: View {
    let localURL: URL?
    let remotePath: String?
    let identity: String
    let active: Bool
    let playsAudio: Bool
    let poster: String
    let posterImage: UIImage?
    @State private var resolvedURL: URL?
    @State private var videoReady = false
    @State private var generatedPoster: UIImage?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: 0x11243A),
                    Color(hex: 0x173B5F),
                    Color(hex: 0x0C1724)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if let resolvedURL {
                MomentCoverPlayerLayerView(
                    url: resolvedURL,
                    active: active,
                    playsAudio: playsAudio
                ) { ready in
                    guard videoReady != ready else { return }
                    withAnimation(.easeOut(duration: ready ? 0.16 : 0.08)) {
                        videoReady = ready
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            coverPoster
                .opacity(videoReady ? 0 : 1)
                .allowsHitTesting(false)
        }
        .task(id: identity) {
            await resolvePlayback()
        }
        .onReceive(NotificationCenter.default.publisher(
            for: UIApplication.didReceiveMemoryWarningNotification
        )) { _ in
            generatedPoster = nil
        }
    }

    @ViewBuilder
    private var coverPoster: some View {
        if let still = posterImage ?? generatedPoster {
            Image(uiImage: still)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFill()
        } else if !poster.isEmpty {
            RemoteImage(
                path: poster,
                icon: "photo",
                mode: .fill,
                maxSide: 2560
            )
        }
    }

    private func resolvePlayback() async {
        let resolved: URL?
        if let localURL, Self.playable(localURL) {
            resolved = localURL
        } else if let remotePath, !remotePath.isEmpty {
            resolved = await MomentCoverVideoCache.shared.localFile(
                for: remotePath
            )
        } else {
            resolved = nil
        }
        guard !Task.isCancelled else { return }
        guard let resolved else {
            resolvedURL = nil
            videoReady = false
            return
        }
        resolvedURL = resolved
        videoReady = false

        guard posterImage == nil, generatedPoster == nil else { return }
        let prepared = AVURLAsset(url: resolved)
        let generator = AVAssetImageGenerator(asset: prepared)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 1440, height: 2200)
        generator.requestedTimeToleranceBefore = .positiveInfinity
        generator.requestedTimeToleranceAfter = .positiveInfinity
        guard !Task.isCancelled,
              let frame = try? await generator.image(
                  at: CMTime(seconds: 0.05, preferredTimescale: 600)
              ).image,
              !Task.isCancelled else { return }
        generatedPoster = UIImage(cgImage: frame)
    }

    private static func playable(_ url: URL) -> Bool {
        guard url.isFileURL,
              FileManager.default.fileExists(atPath: url.path),
              let values = try? url.resourceValues(forKeys: [.fileSizeKey]),
              (values.fileSize ?? 0) > 0 else {
            return false
        }
        return true
    }
}

private final class MomentCoverPlayerHost: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }

    var playerLayer: AVPlayerLayer {
        layer as! AVPlayerLayer
    }
}

private struct MomentCoverPlayerLayerView: UIViewRepresentable {
    let url: URL
    let active: Bool
    let playsAudio: Bool
    let onReady: (Bool) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onReady: onReady)
    }

    func makeUIView(context: Context) -> MomentCoverPlayerHost {
        let view = MomentCoverPlayerHost()
        view.backgroundColor = .clear
        view.playerLayer.backgroundColor = UIColor.clear.cgColor
        view.playerLayer.videoGravity = .resizeAspectFill
        context.coordinator.prepare(
            url: url,
            in: view,
            active: active,
            playsAudio: playsAudio
        )
        return view
    }

    func updateUIView(_ view: MomentCoverPlayerHost,
                      context: Context) {
        context.coordinator.onReady = onReady
        context.coordinator.prepare(
            url: url,
            in: view,
            active: active,
            playsAudio: playsAudio
        )
    }

    static func dismantleUIView(_ view: MomentCoverPlayerHost,
                                coordinator: Coordinator) {
        coordinator.stop()
        view.playerLayer.player = nil
    }

    final class Coordinator {
        var onReady: (Bool) -> Void
        private weak var host: MomentCoverPlayerHost?
        private var player: AVPlayer?
        private var currentURL: URL?
        private var active = false
        private var endObserver: NSObjectProtocol?
        private var layerObservation: NSKeyValueObservation?
        private var itemObservation: NSKeyValueObservation?
        private var reportedReady = false

        init(onReady: @escaping (Bool) -> Void) {
            self.onReady = onReady
        }

        func prepare(url: URL,
                     in host: MomentCoverPlayerHost,
                     active: Bool,
                     playsAudio: Bool) {
            self.host = host
            if currentURL != url || player == nil {
                install(url: url, in: host)
            }
            self.active = active
            player?.isMuted = !playsAudio
            if active {
                player?.playImmediately(atRate: 1)
            } else {
                player?.pause()
            }
            refresh()
        }

        private func install(url: URL, in host: MomentCoverPlayerHost) {
            stop()
            let player = AVPlayer(url: url)
            player.isMuted = true
            player.automaticallyWaitsToMinimizeStalling = false
            player.actionAtItemEnd = .pause
            player.allowsExternalPlayback = false
            self.player = player
            currentURL = url
            host.playerLayer.player = player

            layerObservation = host.playerLayer.observe(
                \.isReadyForDisplay,
                options: [.initial, .new]
            ) { [weak self] _, _ in
                DispatchQueue.main.async { self?.refresh() }
            }
            itemObservation = player.currentItem?.observe(
                \.status,
                options: [.initial, .new]
            ) { [weak self, weak player] item, _ in
                DispatchQueue.main.async {
                    guard let self, let player else { return }
                    if item.status == .readyToPlay, self.active {
                        player.playImmediately(atRate: 1)
                    }
                    self.refresh()
                }
            }
            endObserver = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: player.currentItem,
                queue: .main
            ) { [weak self, weak player] _ in
                guard let self, let player, self.active else { return }
                player.seek(to: .zero)
                player.playImmediately(atRate: 1)
            }
            refresh()
        }

        func stop() {
            layerObservation?.invalidate()
            layerObservation = nil
            itemObservation?.invalidate()
            itemObservation = nil
            if let endObserver {
                NotificationCenter.default.removeObserver(endObserver)
            }
            endObserver = nil
            player?.pause()
            player?.replaceCurrentItem(with: nil)
            player = nil
            currentURL = nil
            host?.playerLayer.player = nil
            report(false)
        }

        private func refresh() {
            guard let player,
                  let layer = host?.playerLayer else {
                report(false)
                return
            }
            if player.currentItem?.status == .failed {
                report(false)
                return
            }
            report(
                layer.isReadyForDisplay
                    && player.currentItem?.status == .readyToPlay
            )
        }

        private func report(_ ready: Bool) {
            guard ready != reportedReady else { return }
            reportedReady = ready
            onReady(ready)
        }
    }
}

private struct MomentTimeMark: Identifiable, Equatable {
    let id: String
    let momentID: String?
    let month: String
    let day: String
    let weekday: String
    let hasContent: Bool
    let isMonthStart: Bool
}

private final class MomentTimeMarkCache {
    private var signature = ""
    private var value: [MomentTimeMark] = []

    func marks(signature next: String,
               build: () -> [MomentTimeMark]) -> [MomentTimeMark] {
        guard signature != next else { return value }
        value = build()
        signature = next
        return value
    }
}

private struct MomentPersonalStats {
    var photos: [String] = []
    var photoCount = 0
    var likeCount = 0
    var subtitle = ""
}

private final class MomentPersonalStatsCache {
    private var signature = ""
    private var value = MomentPersonalStats()

    func stats(signature next: String,
               build: () -> MomentPersonalStats) -> MomentPersonalStats {
        guard signature != next else { return value }
        value = build()
        signature = next
        return value
    }
}

private final class MomentTimeCompassControl: UIControl {
    static let height: CGFloat = 46
    private static let markSpacing: CGFloat = 76
    private static let selectedDateFont = UIFont.monospacedDigitSystemFont(
        ofSize: 13,
        weight: .semibold
    )

    var onSelect: ((MomentTimeMark) -> Void)?
    var onOpenCalendar: (() -> Void)?

    private var marks: [MomentTimeMark] = []
    private var markIndices: [String: Int] = [:]
    private var displayIndex: CGFloat = 0
    private var dragStartIndex: CGFloat = 0
    private var dragStartPoint: CGPoint = .zero
    private var dragDistance: CGFloat = 0
    private var lastHapticIndex = -1
    private var dark = false
    private var marksIdentity = ""

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        clipsToBounds = true
        isAccessibilityElement = true
        accessibilityTraits = .adjustable
        setContentHuggingPriority(.required, for: .vertical)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: UIView.noIntrinsicMetric, height: Self.height)
    }

    func update(marks: [MomentTimeMark],
                selectedKey: String?,
                dark: Bool) {
        let nextIdentity = [
            String(marks.count),
            marks.first?.id ?? "",
            marks.last?.id ?? ""
        ].joined(separator: "|")
        let marksChanged = nextIdentity != marksIdentity
        self.marks = marks
        self.dark = dark
        if marksChanged {
            marksIdentity = nextIdentity
            markIndices = Dictionary(
                uniqueKeysWithValues: marks.enumerated().map { ($0.element.id, $0.offset) }
            )
        }
        let target = selectedKey.flatMap { key in
            markIndices[key]
        } ?? (marks.isEmpty ? nil : 0)
        if !isTracking {
            displayIndex = CGFloat(target ?? 0)
        } else if marksChanged {
            displayIndex = min(
                CGFloat(max(0, marks.count - 1)),
                max(0, displayIndex)
            )
        }
        updateAccessibility()
        setNeedsDisplay()
    }

    override func beginTracking(_ touch: UITouch,
                                with event: UIEvent?) -> Bool {
        guard !marks.isEmpty else { return false }
        dragStartIndex = displayIndex
        dragStartPoint = touch.location(in: self)
        dragDistance = 0
        lastHapticIndex = Int(displayIndex.rounded())
        return true
    }

    override func continueTracking(_ touch: UITouch,
                                   with event: UIEvent?) -> Bool {
        guard !marks.isEmpty else { return false }
        let point = touch.location(in: self)
        dragDistance = abs(point.x - dragStartPoint.x)
        let delta = (point.x - dragStartPoint.x) / Self.markSpacing
        let next = min(
            CGFloat(max(0, marks.count - 1)),
            max(0, displayIndex - delta)
        )
        displayIndex = next
        let rounded = Int(next.rounded())
        if rounded != lastHapticIndex {
            lastHapticIndex = rounded
            UISelectionFeedbackGenerator().selectionChanged()
        }
        updateAccessibility()
        setNeedsDisplay()
        return true
    }

    override func endTracking(_ touch: UITouch?,
                              with event: UIEvent?) {
        if let touch, dragDistance < 6, !marks.isEmpty {
            let point = touch.location(in: self)
            if abs(point.x - bounds.midX) < 28 {
                onOpenCalendar?()
                return
            }
            let tapped = displayIndex
                + (point.x - bounds.midX) / Self.markSpacing
            displayIndex = min(
                CGFloat(max(0, marks.count - 1)),
                max(0, tapped.rounded())
            )
        }
        commitSelection()
    }

    override func accessibilityActivate() -> Bool {
        guard onOpenCalendar != nil else { return false }
        onOpenCalendar?()
        return true
    }

    override func cancelTracking(with event: UIEvent?) {
        commitSelection()
    }

    override func draw(_ rect: CGRect) {
        guard !marks.isEmpty,
              let context = UIGraphicsGetCurrentContext() else { return }
        let centerX = bounds.midX
        let baseY = bounds.height - 8
        let ink = dark
            ? UIColor.white.withAlphaComponent(0.72)
            : UIColor(hex: 0x6B6862)
        let selectedInk = dark
            ? UIColor.white.withAlphaComponent(0.96)
            : UIColor(hex: 0x22211F)
        let accent = UIColor.systemBlue
        func rgba(_ color: UIColor) -> (CGFloat, CGFloat, CGFloat, CGFloat) {
            var r: CGFloat = 0
            var g: CGFloat = 0
            var b: CGFloat = 0
            var a: CGFloat = 0
            color.getRed(&r, green: &g, blue: &b, alpha: &a)
            return (r, g, b, a)
        }
        let inkRGBA = rgba(ink)
        let accentRGBA = rgba(accent)
        let first = max(0, Int(floor(displayIndex)) - 6)
        let last = min(marks.count - 1, Int(ceil(displayIndex)) + 6)
        guard first <= last else { return }

        context.setLineCap(.round)
        context.setStrokeColor(ink.withAlphaComponent(dark ? 0.11 : 0.10).cgColor)
        context.setLineWidth(0.5)
        context.move(to: CGPoint(x: 0, y: baseY))
        context.addLine(to: CGPoint(x: bounds.maxX, y: baseY))
        context.strokePath()

        for index in first...last {
            let mark = marks[index]
            let distance = abs(CGFloat(index) - displayIndex)
            let x = centerX + (CGFloat(index) - displayIndex)
                * Self.markSpacing
            let focus = min(1, max(0, 1 - distance))
            let baseAlpha = max(0.075, 0.30 - distance * 0.042)
            let alpha = min(1, baseAlpha + focus * 0.70)
            let tickHeight: CGFloat = (
                mark.isMonthStart ? 5.4 : 2.8
            ) + focus * (mark.isMonthStart ? 4.0 : 6.6)
            let tick = UIColor(
                red: inkRGBA.0 + (accentRGBA.0 - inkRGBA.0) * focus,
                green: inkRGBA.1 + (accentRGBA.1 - inkRGBA.1) * focus,
                blue: inkRGBA.2 + (accentRGBA.2 - inkRGBA.2) * focus,
                alpha: alpha
            )

            context.setStrokeColor(tick.cgColor)
            context.setLineWidth(0.65 + focus * 0.95)
            context.move(to: CGPoint(x: x, y: baseY))
            context.addLine(to: CGPoint(
                x: x,
                y: baseY - tickHeight
            ))
            context.strokePath()
        }

        let mark = marks[min(
            marks.count - 1,
            max(0, Int(displayIndex.rounded()))
        )]
        let text = (mark.month + mark.day) as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: Self.selectedDateFont,
            .foregroundColor: selectedInk
        ]
        let textSize = text.size(withAttributes: attributes)
        let pillWidth = max(66, textSize.width + 24)
        let pill = CGRect(
            x: centerX - pillWidth / 2,
            y: 1,
            width: pillWidth,
            height: 28
        )
        let path = UIBezierPath(
            roundedRect: pill,
            cornerRadius: pill.height / 2
        )
        context.setFillColor(
            accent.withAlphaComponent(dark ? 0.20 : 0.12).cgColor
        )
        context.addPath(path.cgPath)
        context.fillPath()
        context.setStrokeColor(accent.withAlphaComponent(dark ? 0.42 : 0.30).cgColor)
        context.setLineWidth(0.75)
        context.addPath(path.cgPath)
        context.strokePath()
        text.draw(
            at: CGPoint(
                x: centerX - textSize.width / 2,
                y: pill.midY - textSize.height / 2
            ),
            withAttributes: attributes
        )
    }

    override func accessibilityIncrement() {
        moveAccessibilitySelection(by: 1)
    }

    override func accessibilityDecrement() {
        moveAccessibilitySelection(by: -1)
    }

    private func commitSelection() {
        guard !marks.isEmpty else { return }
        let index = min(
            marks.count - 1,
            max(0, Int(displayIndex.rounded()))
        )
        displayIndex = CGFloat(index)
        updateAccessibility()
        setNeedsDisplay()
        UISelectionFeedbackGenerator().selectionChanged()
        onSelect?(marks[index])
    }

    private func moveAccessibilitySelection(by delta: Int) {
        guard !marks.isEmpty else { return }
        let index = min(
            marks.count - 1,
            max(0, Int(displayIndex.rounded()) + delta)
        )
        displayIndex = CGFloat(index)
        updateAccessibility()
        setNeedsDisplay()
        UISelectionFeedbackGenerator().selectionChanged()
        onSelect?(marks[index])
    }

    private func updateAccessibility() {
        guard marks.indices.contains(Int(displayIndex.rounded())) else {
            accessibilityValue = nil
            return
        }
        let mark = marks[Int(displayIndex.rounded())]
        accessibilityLabel = Tr("生活圈时间罗盘")
        accessibilityValue = "\(mark.month)\(mark.day) \(mark.weekday)"
    }
}

private struct MomentTimeCompass: UIViewRepresentable {
    static let height = MomentTimeCompassControl.height

    let marks: [MomentTimeMark]
    let selectedKey: String?
    let dark: Bool
    let onSelect: (MomentTimeMark) -> Void
    let onOpenCalendar: () -> Void

    func makeUIView(context: Context) -> MomentTimeCompassControl {
        let control = MomentTimeCompassControl()
        control.onSelect = onSelect
        control.onOpenCalendar = onOpenCalendar
        return control
    }

    func updateUIView(_ control: MomentTimeCompassControl,
                      context: Context) {
        control.onSelect = onSelect
        control.onOpenCalendar = onOpenCalendar
        control.update(
            marks: marks,
            selectedKey: selectedKey,
            dark: dark
        )
    }
}

private struct MomentDateJumpSheet: View {
    @Environment(\.dismiss) private var dismiss

    let range: ClosedRange<Date>
    let onJump: (Date) -> Void

    @State private var date: Date

    private let accent = Color(hex: 0xFFD60A)

    init(initialDate: Date,
         range: ClosedRange<Date>,
         onJump: @escaping (Date) -> Void) {
        self.range = range
        self.onJump = onJump
        _date = State(
            initialValue: min(range.upperBound, max(range.lowerBound, initialDate))
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(Tr("取消")) { dismiss() }
                    .font(pf(15))
                    .foregroundStyle(C.subLabel)
                    .frame(minWidth: 54, minHeight: 44, alignment: .leading)

                Spacer()

                Text(Tr("选择日期"))
                    .font(pf(16, .semibold))
                    .foregroundStyle(C.label)

                Spacer()

                Button(Tr("完成")) {
                    let value = date
                    dismiss()
                    onJump(value)
                }
                .font(pf(15, .semibold))
                .foregroundStyle(accent)
                .frame(minWidth: 54, minHeight: 44, alignment: .trailing)
            }
            .padding(.horizontal, 18)

            DatePicker(
                "",
                selection: $date,
                in: range,
                displayedComponents: .date
            )
            .datePickerStyle(.wheel)
            .labelsHidden()
            .tint(accent)
            .environment(\.locale, Locale(identifier: "zh_CN"))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 10)
            .padding(.bottom, 10)
        }
        .background(C.pageBg.ignoresSafeArea())
    }
}

private struct MomentNoticeEyes: View {
    let state: MomentNoticePresentationState
    let tint: Color
    var showsBadge = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
    @Environment(\.colorScheme) private var scheme
    @State private var reactionScale: CGFloat = 1
    @State private var reactionTask: Task<Void, Never>?

    private var animates: Bool {
        !reduceMotion && surfaceMotionActive
    }

    private var eyeOpacity: Double {
        switch state {
        case .unread:
            return 1
        case .seen:
            return 0.76
        case .empty:
            return 0.58
        }
    }

    private struct EyeMotion {
        let blink: CGFloat
        let lookX: CGFloat
        let lookY: CGFloat
        let glow: CGFloat
        let breathe: CGFloat

        static let rest = EyeMotion(
            blink: 0,
            lookX: 0,
            lookY: 0,
            glow: 0.86,
            breathe: 1
        )
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            TimelineView(
                .animation(
                    minimumInterval: 1.0 / 24.0,
                    paused: !animates
                )
            ) { context in
                let motion = eyeMotion(
                    at: animates ? context.date : nil
                )
                HStack(spacing: 3.5) {
                    eye(
                        blink: motion.blink,
                        lookX: motion.lookX,
                        lookY: motion.lookY,
                        glow: motion.glow,
                        isLeft: true
                    )
                    eye(
                        blink: motion.blink,
                        lookX: motion.lookX,
                        lookY: motion.lookY,
                        glow: motion.glow,
                        isLeft: false
                    )
                }
                .scaleEffect(
                    x: reactionScale * motion.breathe,
                    y: reactionScale * motion.breathe,
                    anchor: .center
                )
            }
            .frame(width: 28, height: 20)
            .opacity(eyeOpacity)

            if showsBadge, state.isUnread {
                let count = state.unreadCount
                Text(count > 99 ? "99+" : "\(count)")
                    .font(.system(size: count > 9 ? 8.5 : 9.5,
                                  weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .padding(.horizontal, count > 9 ? 4 : 0)
                    .frame(minWidth: 14, minHeight: 14)
                    .background(
                        Capsule().fill(tint)
                    )
                    .overlay {
                        Capsule()
                            .stroke(
                                Color.white.opacity(0.86),
                                lineWidth: 1.1
                            )
                    }
                    .offset(x: 6, y: -3)
            }
        }
        .frame(width: 34, height: 34)
        .accessibilityHidden(true)
        .onChange(of: state.unreadCount) { count in
            guard count > 0 else { return }
            playArrivalBounce()
        }
        .onDisappear {
            reactionTask?.cancel()
            reactionTask = nil
        }
    }

    private func eye(
        blink: CGFloat,
        lookX: CGFloat,
        lookY: CGFloat,
        glow: CGFloat,
        isLeft: Bool
    ) -> some View {
        let energy = state.isUnread
            ? tint
            : Color(hex: schemeIsDark ? 0x9DDCFF : 0x4E87E8)
        return ZStack {
            RoundedRectangle(cornerRadius: 5.0, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0x151923),
                            Color(hex: 0x030407),
                            Color(hex: 0x090B12)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.98 * glow),
                            Color(hex: 0xCFF6FF)
                                .opacity(0.92 * glow),
                            energy.opacity(0.68 * glow),
                            energy.opacity(0.10),
                            .clear
                        ],
                        center: UnitPoint(
                            x: 0.50 + lookX * 0.11,
                            y: 0.48 + lookY * 0.10
                        ),
                        startRadius: 0.2,
                        endRadius: 7.4
                    )
                )
                .frame(width: 7.8, height: 10.2)

            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.98),
                            Color(hex: 0xD9FAFF).opacity(0.90),
                            energy.opacity(0.30),
                            .clear
                        ],
                        center: .center,
                        startRadius: 0.2,
                        endRadius: 4.8
                    )
                )
                .frame(width: 5.0, height: 6.8)
                .offset(x: lookX * 1.75, y: lookY * 1.45)

            Ellipse()
                .fill(Color.white.opacity(0.96))
                .frame(width: 1.55, height: 2.35)
                .rotationEffect(.degrees(-12))
                .offset(
                    x: lookX * 1.25 - 1.42,
                    y: lookY * 0.72 - 2.15
                )
        }
        .frame(width: 9.8, height: 12.6)
        .overlay {
            RoundedRectangle(cornerRadius: 5.0, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.42),
                            energy.opacity(0.34),
                            Color.white.opacity(0.10)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.62
                )
        }
        .rotationEffect(.degrees(isLeft ? -1.8 : 1.4))
        .scaleEffect(
            x: max(0.82, 1 - blink * 0.18),
            y: max(0.16, 1 - blink * 0.90)
        )
        .shadow(
            color: energy.opacity(
                state.isUnread ? 0.46 : 0.24
            ),
            radius: state.isUnread ? 3.0 : 1.8,
            y: 0.8
        )
    }

    private func eyeMotion(
        at date: Date?
    ) -> EyeMotion {
        guard let date else { return .rest }
        let time = date.timeIntervalSinceReferenceDate
        let gazePeriod = 4.6
        let gazeIndex = Int(floor(time / gazePeriod))
        let gazePhase = time - Double(gazeIndex) * gazePeriod
        let targetsX: [CGFloat] = [
            0, 0.82, 0.18, -0.78, -0.16, 0.56, 0
        ]
        let targetsY: [CGFloat] = [
            0, -0.18, 0.16, -0.12, -0.24, 0.10, 0
        ]
        let currentX = targetsX[
            ((gazeIndex % targetsX.count) + targetsX.count)
                % targetsX.count
        ]
        let previousX = targetsX[
            (((gazeIndex - 1) % targetsX.count)
                + targetsX.count) % targetsX.count
        ]
        let currentY = targetsY[
            ((gazeIndex % targetsY.count) + targetsY.count)
                % targetsY.count
        ]
        let previousY = targetsY[
            (((gazeIndex - 1) % targetsY.count)
                + targetsY.count) % targetsY.count
        ]
        let gazeT = min(1, gazePhase / 0.56)
        let gazeEase = gazeT * gazeT * (3 - 2 * gazeT)

        let blinkPeriod = 4.3
        let blinkIndex = Int(floor(time / blinkPeriod))
        let blinkPhase = time - Double(blinkIndex) * blinkPeriod
        var blink = pulse(
            blinkPhase,
            start: 0.02,
            duration: 0.17
        )
        if blinkIndex % 3 == 0 {
            blink = max(
                blink,
                pulse(blinkPhase, start: 0.27, duration: 0.14)
            )
        }

        let breathPeriod = state.isUnread ? 2.7 : 3.9
        let breathe = 1 + CGFloat(
            sin(time * 2 * Double.pi / breathPeriod)
        ) * (state.isUnread ? 0.024 : 0.011)
        let glowBase: CGFloat
        switch state {
        case .unread:
            glowBase = 1
        case .seen:
            glowBase = 0.84
        case .empty:
            glowBase = 0.68
        }
        let glow = glowBase * (
            0.94 + CGFloat(
                sin(time * 2 * Double.pi / 2.35)
            ) * 0.06
        )
        return EyeMotion(
            blink: blink,
            lookX: previousX + (currentX - previousX) * gazeEase,
            lookY: previousY + (currentY - previousY) * gazeEase,
            glow: glow,
            breathe: breathe
        )
    }

    private func pulse(
        _ time: Double,
        start: Double,
        duration: Double
    ) -> CGFloat {
        let local = (time - start) / duration
        guard local > 0, local < 1 else { return 0 }
        return CGFloat(sin(Double.pi * local))
    }

    private var schemeIsDark: Bool {
        scheme == .dark
    }

    private func playArrivalBounce() {
        guard animates else { return }
        reactionTask?.cancel()
        withAnimation(
            .interactiveSpring(
                response: 0.18,
                dampingFraction: 0.78,
                blendDuration: 0.02
            )
        ) {
            reactionScale = 0.84
        }
        reactionTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 115_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(
                .spring(
                    response: 0.44,
                    dampingFraction: 0.54,
                    blendDuration: 0.04
                )
            ) {
                reactionScale = 1
            }
        }
    }
}

private struct MomentNoticePeekCard: View {
    let items: [MomentNotice]
    let loading: Bool
    let dark: Bool
    let accent: Color
    let state: MomentNoticePresentationState
    let onOpen: (MomentNotice) -> Void
    let onSeeAll: () -> Void

    private var eyeActive: Bool { state.isUnread }

    private var surface: Color {
        dark ? Color(hex: 0x1B1B1D).opacity(0.76)
             : Color.white.opacity(0.82)
    }

    private var border: Color {
        dark ? Color.white.opacity(0.10)
             : Color.black.opacity(0.06)
    }

    private var divider: Color {
        dark ? Color.white.opacity(0.075)
             : Color.black.opacity(0.055)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                MomentNoticeEyes(
                    state: state,
                    tint: eyeActive ? accent : C.subLabel,
                    showsBadge: false
                )
                .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr("最近互动"))
                        .font(pfStyled(size: 16.5, weight: .semibold))
                        .foregroundStyle(C.label)
                    Text(
                        state.isUnread
                            ? "\(state.unreadCount) \(Tr("条未读"))"
                            : Tr("先看最近一条赞和评论")
                    )
                        .font(pfStyled(size: 11.5, weight: .regular))
                        .foregroundStyle(C.subLabel.opacity(0.84))
                }

                Spacer(minLength: 8)

                if loading {
                    ProgressView()
                        .controlSize(.small)
                        .tint(accent)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 13)
            .padding(.bottom, 10)

            Rectangle()
                .fill(divider)
                .frame(height: 0.5)

            if loading && items.isEmpty {
                HStack(spacing: 9) {
                    ProgressView()
                        .controlSize(.small)
                        .tint(accent)
                    Text(Tr("正在取最新互动…"))
                        .font(pfStyled(size: 13.5, weight: .regular))
                        .foregroundStyle(C.subLabel)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .frame(height: 72)
            } else if items.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "eye.slash")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(C.subLabel.opacity(0.72))
                    Text(Tr("暂时没有新的赞或评论"))
                        .font(pfStyled(size: 13.5, weight: .regular))
                        .foregroundStyle(C.subLabel)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .frame(height: 72)
            } else {
                ForEach(Array(items.prefix(2).enumerated()),
                        id: \.element.id) { index, notice in
                    if index > 0 {
                        Rectangle()
                            .fill(divider)
                            .frame(height: 0.5)
                            .padding(.leading, 58)
                    }
                    noticeRow(notice)
                }
            }

            Rectangle()
                .fill(divider)
                .frame(height: 0.5)

            Button(action: onSeeAll) {
                HStack(spacing: 6) {
                    Text(Tr("查看全部互动"))
                        .font(pfStyled(size: 13.5, weight: .medium))
                        .foregroundStyle(accent)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(accent.opacity(0.82))
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .frame(height: 41)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .frame(width: min(306, max(272, L.width - 28)))
        .background {
            ZStack {
                NativeMediaGlassMaterial(
                    clear: true,
                    tint: accent.opacity(dark ? 0.08 : 0.045)
                )
                surface
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .strokeBorder(border, lineWidth: 0.7)
        }
        .shadow(
            color: Color.black.opacity(dark ? 0.34 : 0.14),
            radius: dark ? 18 : 14,
            x: 0,
            y: 8
        )
    }

    private func noticeRow(_ notice: MomentNotice) -> some View {
        Button { onOpen(notice) } label: {
            HStack(alignment: .center, spacing: 10) {
                Avatar(
                    path: notice.avatar ?? "",
                    size: 34,
                    radius: 17,
                    circle: true
                )

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        Text(notice.name ?? "")
                            .font(pfStyled(size: 13.5, weight: .medium))
                            .foregroundStyle(C.label)
                            .lineLimit(1)
                        Text(compactAction(notice))
                            .font(pfStyled(size: 12.5, weight: .regular))
                            .foregroundStyle(notice.kind == "like"
                                             ? Color(hex: 0xFF5A73)
                                             : accent)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(TimeFmt.ago(notice.at))
                            .font(pfStyled(size: 10.5, weight: .regular))
                            .foregroundStyle(C.time.opacity(0.76))
                            .lineLimit(1)
                            .fixedSize()
                    }

                    if let detail = noticeDetail(notice) {
                        Text(detail)
                            .font(pfStyled(size: 12.5, weight: .regular))
                            .foregroundStyle(C.subLabel.opacity(0.92))
                            .lineLimit(1)
                            .multilineTextAlignment(.leading)
                    }
                }

                if let thumb = notice.thumb, !thumb.isEmpty {
                    RemoteImage(path: thumb, mode: .fill, maxSide: 180)
                        .frame(width: 34, height: 34)
                        .clipShape(
                            RoundedRectangle(cornerRadius: 7,
                                             style: .continuous)
                        )
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func compactAction(_ notice: MomentNotice) -> String {
        switch notice.kind ?? "" {
        case "like": return Tr("赞了")
        case "reply": return Tr("回复了")
        default: return Tr("评论了")
        }
    }

    private func noticeDetail(_ notice: MomentNotice) -> String? {
        if let text = notice.text?.trimmingCharacters(in: .whitespacesAndNewlines),
           !text.isEmpty {
            return text
        }
        if let preview = notice.preview?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !preview.isEmpty {
            return preview
        }
        return notice.kind == "like" ? Tr("喜欢了你的这条生活圈") : nil
    }
}

private func stableMomentLikes(
    _ likes: [MomentLike],
    isFriend: (String) -> Bool
) -> [MomentLike] {
    var seen = Set<String>()
    var friends: [MomentLike] = []
    var others: [MomentLike] = []
    for like in likes {
        let key = like.userId?.isEmpty == false
            ? like.userId!
            : (like.nickname ?? UUID().uuidString)
        guard seen.insert(key).inserted else { continue }
        if isFriend(like.userId ?? "") {
            friends.append(like)
        } else {
            others.append(like)
        }
    }
    return friends + others
}

enum NearbyIslandPalette {
    static func oceanTop(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x0A2B4D) : Color(hex: 0x2B93C4)
    }
    static func oceanMid(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x06203F) : Color(hex: 0x176F9F)
    }
    static func oceanBottom(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x03142B) : Color(hex: 0x0B527E)
    }
    static func skyTop(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x09243F) : Color(hex: 0xA9DDF5)
    }
    static func skyMid(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x0B3152) : Color(hex: 0x72C4E8)
    }
    static func horizon(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x0D4770) : Color(hex: 0x4BAED7)
    }
    static func seaTop(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x0A365F) : Color(hex: 0x2C94C8)
    }
    static func seaBottom(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x041B36) : Color(hex: 0x0F5F93)
    }
    static func sun(_ dark: Bool) -> Color {
        dark ? Color(hex: 0xEAF6FF) : Color(hex: 0xFFF2BF)
    }
    static func island(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x143F3C) : Color(hex: 0x3D8A70)
    }
    static func islandDeep(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x0A282A) : Color(hex: 0x1F5B4D)
    }
    static func islandHaze(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x16425F) : Color(hex: 0x527F95)
    }
    static func sand(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x30433A) : Color(hex: 0xF2DFB5)
    }
    static func sandLight(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x3C5045) : Color(hex: 0xFFF0CD)
    }
    static func foam(_ dark: Bool) -> Color {
        dark ? Color(hex: 0xC9F4F5) : Color(hex: 0xFFFFFF)
    }
    static func gold(_ dark: Bool) -> Color {
        dark ? Color(hex: 0xFFE0A0) : Color(hex: 0xFFD36C)
    }
    static func coral(_ dark: Bool) -> Color {
        dark ? Color(hex: 0xFF9C93) : Color(hex: 0xD66C5B)
    }
    static func bannerTop(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x0A345B) : Color(hex: 0x1B78A8)
    }
    static func bannerBottom(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x061F3A) : Color(hex: 0x0E5A88)
    }
    static func cardTop(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x0A355E) : Color(hex: 0x226F9D)
    }
    static func cardBottom(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x041B36) : Color(hex: 0x0C4C77)
    }
    static func feedSurface(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x061F3A) : Color(hex: 0x0F5A88)
    }
    static func socialSurface(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x0B375E) : Color(hex: 0x237FAE)
    }
    static func divider(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x245B82) : Color(hex: 0x7AC6EA)
    }
    static func primaryInk(_ dark: Bool) -> Color {
        dark ? Color(hex: 0xF4FAFF) : Color(hex: 0xFFFFFF)
    }
    static func secondaryInk(_ dark: Bool) -> Color {
        dark ? Color(hex: 0xACCDE4) : Color(hex: 0xD4ECFA)
    }
    static func commentTop(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x082747) : Color(hex: 0x0E5F8F)
    }
    static func commentBottom(_ dark: Bool) -> Color {
        dark ? Color(hex: 0x04182F) : Color(hex: 0x08456F)
    }
    static func commentGlass(_ dark: Bool) -> Color {
        dark
            ? Color(hex: 0x0B3B61).opacity(0.86)
            : Color(hex: 0x0F5682).opacity(0.68)
    }
    static func radiusGlass(_ dark: Bool) -> Color {
        dark
            ? Color(hex: 0x0C385E).opacity(0.86)
            : Color(hex: 0x0B4E79).opacity(0.82)
    }
}

private struct NearbyIslandScene: View {
    let dark: Bool

    var body: some View {
        Canvas { context, size in
            let w = max(1, size.width)
            let h = max(1, size.height)
            let horizon = h * 0.54
            let sunColor = NearbyIslandPalette.sun(dark)
            let foam = NearbyIslandPalette.foam(dark)

            let skyRect = CGRect(x: 0, y: 0, width: w, height: horizon + 2)
            context.fill(
                Path(skyRect),
                with: .linearGradient(
                    Gradient(colors: [
                        NearbyIslandPalette.skyTop(dark),
                        NearbyIslandPalette.skyMid(dark),
                        NearbyIslandPalette.horizon(dark)
                    ]),
                    startPoint: CGPoint(x: w * 0.12, y: 0),
                    endPoint: CGPoint(x: w * 0.86, y: horizon)
                )
            )

            let sun = CGPoint(x: w * 0.79, y: h * 0.34)
            let sunRadius = max(9, min(w * 0.075, h * 0.115))
            let glowRadius = sunRadius * 3.2
            context.fill(
                Path(ellipseIn: CGRect(
                    x: sun.x - glowRadius,
                    y: sun.y - glowRadius,
                    width: glowRadius * 2,
                    height: glowRadius * 2
                )),
                with: .radialGradient(
                    Gradient(colors: [
                        sunColor.opacity(dark ? 0.62 : 0.72),
                        sunColor.opacity(0.16),
                        .clear
                    ]),
                    center: sun,
                    startRadius: sunRadius * 0.2,
                    endRadius: glowRadius
                )
            )
            context.fill(
                Path(ellipseIn: CGRect(
                    x: sun.x - sunRadius,
                    y: sun.y - sunRadius,
                    width: sunRadius * 2,
                    height: sunRadius * 2
                )),
                with: .color(sunColor.opacity(0.96))
            )

            let seaRect = CGRect(x: 0, y: horizon, width: w, height: h - horizon)
            context.fill(
                Path(seaRect),
                with: .linearGradient(
                    Gradient(colors: [
                        NearbyIslandPalette.seaTop(dark),
                        NearbyIslandPalette.oceanMid(dark),
                        NearbyIslandPalette.seaBottom(dark)
                    ]),
                    startPoint: CGPoint(x: w * 0.18, y: horizon),
                    endPoint: CGPoint(x: w * 0.82, y: h)
                )
            )
            let hazeRect = CGRect(
                x: 0,
                y: max(0, horizon - h * 0.065),
                width: w,
                height: max(18, h * 0.13)
            )
            context.fill(
                Path(hazeRect),
                with: .linearGradient(
                    Gradient(colors: [
                        Color.clear,
                        foam.opacity(dark ? 0.08 : 0.20),
                        Color.clear
                    ]),
                    startPoint: CGPoint(x: w * 0.5, y: hazeRect.minY),
                    endPoint: CGPoint(x: w * 0.5, y: hazeRect.maxY)
                )
            )

            let cloudColor = Color.white.opacity(dark ? 0.055 : 0.22)
            for spec in [
                (x: w * 0.16, y: h * 0.14, rx: w * 0.16, ry: max(4, h * 0.035)),
                (x: w * 0.38, y: h * 0.09, rx: w * 0.21, ry: max(5, h * 0.040)),
                (x: w * 0.68, y: h * 0.17, rx: w * 0.19, ry: max(4, h * 0.032))
            ] {
                let rect = CGRect(
                    x: spec.x - spec.rx,
                    y: spec.y - spec.ry,
                    width: spec.rx * 2,
                    height: spec.ry * 2
                )
                context.fill(
                    Path(ellipseIn: rect),
                    with: .radialGradient(
                        Gradient(colors: [
                            cloudColor,
                            cloudColor.opacity(0.55),
                            .clear
                        ]),
                        center: CGPoint(x: spec.x, y: spec.y),
                        startRadius: 0,
                        endRadius: max(spec.rx, spec.ry)
                    )
                )
            }

            let reflection = CGRect(
                x: sun.x - sunRadius * 1.05,
                y: horizon + 1,
                width: sunRadius * 2.1,
                height: h * 0.34
            )
            context.fill(
                Path(reflection),
                with: .linearGradient(
                    Gradient(colors: [
                        sunColor.opacity(dark ? 0.28 : 0.26),
                        sunColor.opacity(0.09),
                        .clear
                    ]),
                    startPoint: CGPoint(x: sun.x, y: reflection.minY),
                    endPoint: CGPoint(x: sun.x, y: reflection.maxY)
                )
            )

            var farLeft = Path()
            farLeft.move(to: CGPoint(x: 0, y: horizon + 2))
            farLeft.addCurve(
                to: CGPoint(x: w * 0.19, y: horizon - h * 0.075),
                control1: CGPoint(x: w * 0.05, y: horizon - h * 0.02),
                control2: CGPoint(x: w * 0.11, y: horizon - h * 0.09)
            )
            farLeft.addCurve(
                to: CGPoint(x: w * 0.40, y: horizon + 2),
                control1: CGPoint(x: w * 0.25, y: horizon - h * 0.09),
                control2: CGPoint(x: w * 0.33, y: horizon - h * 0.02)
            )
            farLeft.closeSubpath()
            context.fill(
                farLeft,
                with: .linearGradient(
                    Gradient(colors: [
                        NearbyIslandPalette.islandHaze(dark),
                        NearbyIslandPalette.island(dark)
                    ]),
                    startPoint: CGPoint(x: w * 0.18, y: horizon - h * 0.08),
                    endPoint: CGPoint(x: w * 0.2, y: horizon + 2)
                )
            )

            var farRight = Path()
            farRight.move(to: CGPoint(x: w * 0.58, y: horizon + 2))
            farRight.addCurve(
                to: CGPoint(x: w * 0.76, y: horizon - h * 0.055),
                control1: CGPoint(x: w * 0.64, y: horizon - h * 0.025),
                control2: CGPoint(x: w * 0.70, y: horizon - h * 0.07)
            )
            farRight.addCurve(
                to: CGPoint(x: w + 2, y: horizon - h * 0.02),
                control1: CGPoint(x: w * 0.86, y: horizon - h * 0.075),
                control2: CGPoint(x: w * 0.94, y: horizon - h * 0.03)
            )
            farRight.addLine(to: CGPoint(x: w + 2, y: horizon + 2))
            farRight.closeSubpath()
            context.fill(
                farRight,
                with: .linearGradient(
                    Gradient(colors: [
                        NearbyIslandPalette.islandHaze(dark)
                            .opacity(0.92),
                        NearbyIslandPalette.islandHaze(dark)
                    ]),
                    startPoint: CGPoint(x: w * 0.78, y: horizon - h * 0.07),
                    endPoint: CGPoint(x: w * 0.78, y: horizon + 2)
                )
            )

            let lighthouseHeight = min(48, max(8, h * 0.17))
            let lighthouseWidth = lighthouseHeight * 0.34
            let lighthouseBase = CGPoint(x: w * 0.23, y: horizon - h * 0.032)
            let lampY = lighthouseBase.y - lighthouseHeight
            let lampGlow = lighthouseHeight * 0.58
            let gold = NearbyIslandPalette.gold(dark)
            context.fill(
                Path(ellipseIn: CGRect(
                    x: lighthouseBase.x - lampGlow,
                    y: lampY - lampGlow,
                    width: lampGlow * 2,
                    height: lampGlow * 2
                )),
                with: .radialGradient(
                    Gradient(colors: [
                        gold.opacity(0.72),
                        gold.opacity(0.18),
                        .clear
                    ]),
                    center: CGPoint(x: lighthouseBase.x, y: lampY),
                    startRadius: 0,
                    endRadius: lampGlow
                )
            )
            var tower = Path()
            tower.move(to: CGPoint(
                x: lighthouseBase.x - lighthouseWidth * 0.28,
                y: lampY + lighthouseHeight * 0.16
            ))
            tower.addLine(to: CGPoint(
                x: lighthouseBase.x + lighthouseWidth * 0.28,
                y: lampY + lighthouseHeight * 0.16
            ))
            tower.addLine(to: CGPoint(
                x: lighthouseBase.x + lighthouseWidth * 0.50,
                y: lighthouseBase.y
            ))
            tower.addLine(to: CGPoint(
                x: lighthouseBase.x - lighthouseWidth * 0.50,
                y: lighthouseBase.y
            ))
            tower.closeSubpath()
            context.fill(
                tower,
                with: .color(Color(hex: dark ? 0xAFC8CF : 0xFFF7E6))
            )
            context.fill(
                Path(CGRect(
                    x: lighthouseBase.x - lighthouseWidth * 0.36,
                    y: lampY + lighthouseHeight * 0.42,
                    width: lighthouseWidth * 0.72,
                    height: max(1.4, lighthouseHeight * 0.10)
                )),
                with: .color(NearbyIslandPalette.coral(dark).opacity(0.86))
            )
            context.fill(
                Path(CGRect(
                    x: lighthouseBase.x - lighthouseWidth * 0.22,
                    y: lampY,
                    width: lighthouseWidth * 0.44,
                    height: lighthouseHeight * 0.20
                )),
                with: .color(gold.opacity(0.98))
            )
            var roof = Path()
            roof.move(to: CGPoint(
                x: lighthouseBase.x - lighthouseWidth * 0.28,
                y: lampY + 1
            ))
            roof.addLine(to: CGPoint(
                x: lighthouseBase.x + lighthouseWidth * 0.28,
                y: lampY + 1
            ))
            roof.addLine(to: CGPoint(
                x: lighthouseBase.x,
                y: lampY - lighthouseHeight * 0.22
            ))
            roof.closeSubpath()
            context.fill(
                roof,
                with: .color(NearbyIslandPalette.coral(dark).opacity(0.88))
            )

            let boatX = w * 0.49
            let boatY = horizon + h * 0.055
            let sailHeight = min(28, max(6, h * 0.09))
            var sail = Path()
            sail.move(to: CGPoint(x: boatX, y: boatY - sailHeight))
            sail.addLine(to: CGPoint(
                x: boatX + sailHeight * 0.46,
                y: boatY - sailHeight * 0.06
            ))
            sail.addLine(to: CGPoint(x: boatX, y: boatY - sailHeight * 0.06))
            sail.closeSubpath()
            context.fill(sail, with: .color(Color.white.opacity(0.88)))
            var hull = Path()
            hull.move(to: CGPoint(x: boatX - sailHeight * 0.34, y: boatY))
            hull.addLine(to: CGPoint(x: boatX + sailHeight * 0.56, y: boatY))
            hull.addLine(to: CGPoint(
                x: boatX + sailHeight * 0.34,
                y: boatY + sailHeight * 0.20
            ))
            hull.addLine(to: CGPoint(
                x: boatX - sailHeight * 0.20,
                y: boatY + sailHeight * 0.20
            ))
            hull.closeSubpath()
            context.fill(
                hull,
                with: .color(NearbyIslandPalette.coral(dark).opacity(0.92))
            )
            var wake = Path()
            wake.move(to: CGPoint(
                x: boatX - sailHeight * 0.46,
                y: boatY + sailHeight * 0.24
            ))
            wake.addCurve(
                to: CGPoint(
                    x: boatX - sailHeight * 1.45,
                    y: boatY + sailHeight * 0.30
                ),
                control1: CGPoint(
                    x: boatX - sailHeight * 0.82,
                    y: boatY + sailHeight * 0.18
                ),
                control2: CGPoint(
                    x: boatX - sailHeight * 1.12,
                    y: boatY + sailHeight * 0.27
                )
            )
            context.stroke(
                wake,
                with: .linearGradient(
                    Gradient(colors: [
                        foam.opacity(0.46),
                        foam.opacity(0.02)
                    ]),
                    startPoint: CGPoint(
                        x: boatX - sailHeight * 0.46,
                        y: boatY + sailHeight * 0.24
                    ),
                    endPoint: CGPoint(
                        x: boatX - sailHeight * 1.45,
                        y: boatY + sailHeight * 0.30
                    )
                ),
                style: StrokeStyle(
                    lineWidth: max(0.8, h * 0.004),
                    lineCap: .round
                )
            )

            var shore = Path()
            shore.move(to: CGPoint(x: w * 0.56, y: h + 2))
            shore.addCurve(
                to: CGPoint(x: w * 0.76, y: h * 0.78),
                control1: CGPoint(x: w * 0.61, y: h * 0.92),
                control2: CGPoint(x: w * 0.67, y: h * 0.82)
            )
            shore.addCurve(
                to: CGPoint(x: w + 2, y: h * 0.70),
                control1: CGPoint(x: w * 0.86, y: h * 0.76),
                control2: CGPoint(x: w * 0.95, y: h * 0.76)
            )
            shore.addLine(to: CGPoint(x: w + 2, y: h + 2))
            shore.closeSubpath()
            context.fill(
                shore,
                with: .linearGradient(
                    Gradient(colors: [
                        NearbyIslandPalette.sandLight(dark),
                        NearbyIslandPalette.sand(dark)
                    ]),
                    startPoint: CGPoint(x: w * 0.82, y: h * 0.70),
                    endPoint: CGPoint(x: w * 0.82, y: h)
                )
            )
            var shoreline = Path()
            shoreline.move(to: CGPoint(x: w * 0.57, y: h))
            shoreline.addCurve(
                to: CGPoint(x: w * 0.76, y: h * 0.78),
                control1: CGPoint(x: w * 0.62, y: h * 0.92),
                control2: CGPoint(x: w * 0.67, y: h * 0.82)
            )
            shoreline.addCurve(
                to: CGPoint(x: w, y: h * 0.70),
                control1: CGPoint(x: w * 0.86, y: h * 0.76),
                control2: CGPoint(x: w * 0.94, y: h * 0.76)
            )
            context.stroke(
                shoreline,
                with: .color(foam.opacity(0.16)),
                style: StrokeStyle(
                    lineWidth: max(2.2, h * 0.016),
                    lineCap: .round
                )
            )
            context.stroke(
                shoreline,
                with: .color(foam.opacity(0.44)),
                style: StrokeStyle(lineWidth: max(0.8, h * 0.004), lineCap: .round)
            )

            let palmBase = CGPoint(x: w * 0.83, y: h * 0.80)
            let trunkHeight = min(76, max(12, h * 0.23))
            let crown = CGPoint(x: palmBase.x + trunkHeight * 0.12,
                                y: palmBase.y - trunkHeight)
            var trunk = Path()
            trunk.move(to: palmBase)
            trunk.addQuadCurve(
                to: crown,
                control: CGPoint(
                    x: palmBase.x - trunkHeight * 0.12,
                    y: palmBase.y - trunkHeight * 0.48
                )
            )
            context.stroke(
                trunk,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(hex: dark ? 0x4A6A55 : 0x806342),
                        Color(hex: dark ? 0x274739 : 0x553D26)
                    ]),
                    startPoint: palmBase,
                    endPoint: crown
                ),
                style: StrokeStyle(
                    lineWidth: max(2.2, min(5, h * 0.014)),
                    lineCap: .round
                )
            )
            let leafColor = Color(hex: dark ? 0x3B8A67 : 0x2F7B58)
            let leafLight = Color(hex: dark ? 0x55A27D : 0x47956F)
            let leafOffsets: [(CGFloat, CGFloat)] = [
                (-trunkHeight * 0.56, -trunkHeight * 0.10),
                (trunkHeight * 0.56, -trunkHeight * 0.12),
                (-trunkHeight * 0.38, trunkHeight * 0.10),
                (trunkHeight * 0.42, trunkHeight * 0.08),
                (0, -trunkHeight * 0.28),
                (-trunkHeight * 0.48, trunkHeight * 0.02),
                (trunkHeight * 0.50, trunkHeight * 0.01)
            ]
            for offset in leafOffsets {
                let end = CGPoint(x: crown.x + offset.0, y: crown.y + offset.1)
                var leaf = Path()
                leaf.move(to: crown)
                leaf.addQuadCurve(
                    to: end,
                    control: CGPoint(
                        x: (crown.x + end.x) * 0.5,
                        y: min(crown.y, end.y) - trunkHeight * 0.10
                    )
                )
                leaf.addQuadCurve(
                    to: crown,
                    control: CGPoint(
                        x: (crown.x + end.x) * 0.5,
                        y: min(crown.y, end.y) - trunkHeight * 0.02
                    )
                )
                leaf.closeSubpath()
                context.fill(
                    leaf,
                    with: .linearGradient(
                        Gradient(colors: [
                            leafLight.opacity(0.96),
                            leafColor.opacity(0.90)
                        ]),
                        startPoint: crown,
                        endPoint: end
                    )
                )
            }

            for index in 0..<7 {
                let t = CGFloat(index)
                let width = max(5, sunRadius * 3.9 - t * 3.8)
                let rect = CGRect(
                    x: sun.x - width * 0.5,
                    y: horizon + h * 0.055 + t * max(6, h * 0.028),
                    width: width,
                    height: max(1.2, h * 0.006)
                )
                context.fill(
                    Path(rect),
                    with: .color(sunColor.opacity(max(0.05, 0.32 - t * 0.036)))
                )
            }

            for index in 0..<4 {
                let y = horizon + h * (0.11 + CGFloat(index) * 0.09)
                var wave = Path()
                wave.move(to: CGPoint(x: 0, y: y))
                wave.addCurve(
                    to: CGPoint(x: w * 0.54, y: y),
                    control1: CGPoint(x: w * 0.16, y: y - h * 0.025),
                    control2: CGPoint(x: w * 0.36, y: y + h * 0.030)
                )
                wave.addCurve(
                    to: CGPoint(x: w, y: y - h * 0.006),
                    control1: CGPoint(x: w * 0.70, y: y - h * 0.028),
                    control2: CGPoint(x: w * 0.86, y: y + h * 0.018)
                )
                context.stroke(
                    wave,
                    with: .color(foam.opacity(max(0.05, 0.19 - CGFloat(index) * 0.03))),
                    style: StrokeStyle(
                        lineWidth: max(0.7, h * 0.004),
                        lineCap: .round
                    )
                )
            }
        }
    }
}

struct NearbyIslandWavePattern: View {
    var opacity: Double = 0.14

    var body: some View {
        Canvas { context, size in
            let w = max(1, size.width)
            let h = max(1, size.height)
            for index in 0..<3 {
                let y = h * (0.34 + CGFloat(index) * 0.24)
                var wave = Path()
                wave.move(to: CGPoint(x: -w * 0.08, y: y))
                wave.addCurve(
                    to: CGPoint(x: w * 0.54, y: y),
                    control1: CGPoint(x: w * 0.14, y: y - h * 0.18),
                    control2: CGPoint(x: w * 0.34, y: y + h * 0.20)
                )
                wave.addCurve(
                    to: CGPoint(x: w * 1.08, y: y - h * 0.03),
                    control1: CGPoint(x: w * 0.70, y: y - h * 0.18),
                    control2: CGPoint(x: w * 0.88, y: y + h * 0.14)
                )
                context.stroke(
                    wave,
                    with: .color(Color.white.opacity(opacity)),
                    style: StrokeStyle(lineWidth: 1, lineCap: .round)
                )
            }
        }
        .allowsHitTesting(false)
    }
}

private struct NearbyIslandBackdrop: View {
    let dark: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [
                        NearbyIslandPalette.oceanTop(dark),
                        NearbyIslandPalette.oceanMid(dark),
                        NearbyIslandPalette.oceanBottom(dark)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                RadialGradient(
                    colors: [
                        Color.white.opacity(dark ? 0.065 : 0.16),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.82, y: 0.16),
                    startRadius: 0,
                    endRadius: max(180, geo.size.width * 0.72)
                )
                LinearGradient(
                    colors: [
                        Color.clear,
                        NearbyIslandPalette.foam(dark)
                            .opacity(dark ? 0.05 : 0.13),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: max(130, geo.size.height * 0.18))
                .position(
                    x: geo.size.width * 0.5,
                    y: geo.size.height * 0.40
                )
                NearbyIslandWavePattern(opacity: dark ? 0.08 : 0.14)
            }
        }
    }
}

private struct NearbyBeachFlightOverlay: View {
    let dark: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let width = max(1, geo.size.width)
            let height = max(1, geo.size.height)
            let start = CGPoint(x: -width * 0.08, y: height * 0.76)
            let control = CGPoint(x: width * 0.40, y: height * 0.12)
            let end = CGPoint(x: width * 1.12, y: height * 0.26)
            let position = curvePoint(
                start,
                control,
                end,
                progress: progress
            )
            let tangent = curveTangent(
                start,
                control,
                end,
                progress: progress
            )
            let tangentLength = max(
                0.001,
                sqrt(tangent.x * tangent.x + tangent.y * tangent.y)
            )
            let normal = CGPoint(
                x: -tangent.y / tangentLength,
                y: tangent.x / tangentLength
            )
            let angle = atan2(tangent.y, tangent.x)
            let scale = 1 - progress * 0.30
            let trailOpacity = min(1, progress / 0.14)
                * min(1, max(0, (1 - progress) / 0.18))
            let planeOpacity = progress > 0.86
                ? max(0, (1 - progress) / 0.14)
                : 1
            let subControl = CGPoint(
                x: start.x + (control.x - start.x) * progress,
                y: start.y + (control.y - start.y) * progress
            )

            ZStack {
                Canvas { context, _ in
                    guard progress > 0.005 else { return }
                    var trail = Path()
                    trail.move(to: start)
                    trail.addQuadCurve(
                        to: position,
                        control: subControl
                    )
                    context.stroke(
                        trail,
                        with: .color(
                            Color.white.opacity(0.10 * trailOpacity)
                        ),
                        style: StrokeStyle(
                            lineWidth: 11 * scale,
                            lineCap: .round
                        )
                    )
                    for sign in [-1.0, 1.0] {
                        let offset = CGFloat(sign) * 3.1 * scale
                        let shifted = trail.applying(
                            CGAffineTransform(
                                translationX: normal.x * offset,
                                y: normal.y * offset
                            )
                        )
                        context.stroke(
                            shifted,
                            with: .linearGradient(
                                Gradient(colors: [
                                    Color.clear,
                                    Color.white.opacity(
                                        0.10 * trailOpacity
                                    ),
                                    Color.white.opacity(
                                        0.72 * trailOpacity
                                    )
                                ]),
                                startPoint: start,
                                endPoint: position
                            ),
                            style: StrokeStyle(
                                lineWidth: max(1.35, 2.25 * scale),
                                lineCap: .round
                            )
                        )
                    }
                }
                .frame(width: width, height: height)

                Image(systemName: "airplane")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 54, height: 54)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(hex: 0xFFFFFF),
                                Color(hex: 0xE6F5FF),
                                Color(hex: 0x9DBFD9)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(
                        color: Color.black.opacity(dark ? 0.38 : 0.26),
                        radius: 10,
                        x: 0,
                        y: 6
                    )
                    .shadow(
                        color: Color.white.opacity(0.18),
                        radius: 11
                    )
                    .rotationEffect(.radians(angle))
                    .scaleEffect(scale)
                    .opacity(planeOpacity)
                    .position(position)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            progress = 0
            guard !reduceMotion else {
                progress = 1
                return
            }
            withAnimation(
                .timingCurve(
                    0.18,
                    0.72,
                    0.30,
                    1.0,
                    duration: 1.42
                )
            ) {
                progress = 1
            }
        }
    }

    private func curvePoint(
        _ start: CGPoint,
        _ control: CGPoint,
        _ end: CGPoint,
        progress: CGFloat
    ) -> CGPoint {
        let t = min(1, max(0, progress))
        let inv = 1 - t
        return CGPoint(
            x: inv * inv * start.x
                + 2 * inv * t * control.x
                + t * t * end.x,
            y: inv * inv * start.y
                + 2 * inv * t * control.y
                + t * t * end.y
        )
    }

    private func curveTangent(
        _ start: CGPoint,
        _ control: CGPoint,
        _ end: CGPoint,
        progress: CGFloat
    ) -> CGPoint {
        let t = min(1, max(0, progress))
        return CGPoint(
            x: 2 * (1 - t) * (control.x - start.x)
                + 2 * t * (end.x - control.x),
            y: 2 * (1 - t) * (control.y - start.y)
                + 2 * t * (end.y - control.y)
        )
    }
}

private struct NearbyIslandRadiusPill: View {
    let radiusKm: Double
    let dark: Bool
    var compact = false
    var showsChevron = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "scope")
                .font(.system(size: compact ? 9.2 : 10.2, weight: .bold))
                .foregroundStyle(NearbyIslandPalette.gold(dark))
            Text("\(Int(radiusKm)) km")
                .font(
                    pf(compact ? 10.8 : 12, .semibold)
                        .monospacedDigit()
                )
            if showsChevron {
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .bold))
                    .opacity(0.82)
            }
        }
        .foregroundStyle(Color.white.opacity(0.96))
        .padding(.horizontal, compact ? 9 : 11)
        .frame(height: compact ? 30 : 34)
        .background {
            ZStack {
                LinearGradient(
                    colors: [
                        NearbyIslandPalette.radiusGlass(dark),
                        NearbyIslandPalette.seaTop(dark).opacity(0.90)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                NearbyIslandWavePattern(
                    opacity: dark ? 0.07 : 0.12
                )
            }
            .clipShape(Capsule(style: .continuous))
        }
        .overlay {
            Capsule(style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(dark ? 0.34 : 0.50),
                            NearbyIslandPalette.gold(dark).opacity(0.26),
                            Color.white.opacity(0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.65
                )
        }
        .shadow(
            color: Color.black.opacity(dark ? 0.32 : 0.20),
            radius: 10,
            y: 4
        )
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .combine)
    }
}

private struct NearbyIslandHeader: View {
    let dark: Bool
    let height: CGFloat
    let compact: Bool
    let radiusKm: Double
    let onSelectRadius: (Double) -> Void

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            NearbyIslandScene(dark: dark)

            if !compact {
                LinearGradient(
                    colors: [
                        .clear,
                        Color.black.opacity(dark ? 0.42 : 0.24)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 138)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .allowsHitTesting(false)

                HStack(alignment: .bottom, spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(Tr("附近海边"))
                            .font(pf(26, .bold))
                            .foregroundStyle(.white)
                            .shadow(
                                color: Color.black.opacity(0.28),
                                radius: 8,
                                y: 3
                            )
                        HStack(spacing: 6) {
                            Image(systemName: "wave.3.right")
                                .font(.system(size: 11, weight: .semibold))
                            Text(Tr("真实定位 · 同一片海，离你更近的动态"))
                                .font(pf(12.2, .medium))
                        }
                        .foregroundStyle(.white.opacity(0.84))
                    }

                    Spacer(minLength: 8)

                    Menu {
                        ForEach([3.0, 8.0, 15.0, 25.0], id: \.self) { radius in
                            Button {
                                onSelectRadius(radius)
                            } label: {
                                if radius == radiusKm {
                                    Label(
                                        "\(Int(radius)) km",
                                        systemImage: "checkmark"
                                    )
                                } else {
                                    Text("\(Int(radius)) km")
                                }
                            }
                        }
                    } label: {
                        NearbyIslandRadiusPill(
                            radiusKm: radiusKm,
                            dark: dark,
                            showsChevron: true
                        )
                    }
                    .accessibilityLabel(Tr("附近范围"))
                }
                .padding(.horizontal, max(18, L.safeLeft + 16))
                .padding(.bottom, 24)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: max(1, height))
        .clipped()
    }
}

private struct NearbyIslandMedallion: View {
    let dark: Bool
    let symbol: String
    let tint: Color
    let loading: Bool
    var size: CGFloat = 88

    private var glyphSide: CGFloat {
        max(22, size * 0.48)
    }

    private var iconSize: CGFloat {
        max(11, size * 0.24)
    }

    var body: some View {
        ZStack {
            Canvas { context, size in
                let w = max(1, size.width)
                let h = max(1, size.height)
                let rect = CGRect(origin: .zero, size: size)
                context.fill(
                    Path(ellipseIn: rect),
                    with: .linearGradient(
                        Gradient(colors: [
                            NearbyIslandPalette.skyTop(dark),
                            NearbyIslandPalette.horizon(dark),
                            NearbyIslandPalette.seaBottom(dark)
                        ]),
                        startPoint: CGPoint(x: w * 0.15, y: 0),
                        endPoint: CGPoint(x: w * 0.9, y: h)
                    )
                )
                let sun = NearbyIslandPalette.sun(dark)
                context.fill(
                    Path(ellipseIn: CGRect(
                        x: w * 0.67,
                        y: h * 0.17,
                        width: w * 0.18,
                        height: w * 0.18
                    )),
                    with: .color(sun.opacity(0.90))
                )
                var island = Path()
                island.move(to: CGPoint(x: 0, y: h * 0.78))
                island.addCurve(
                    to: CGPoint(x: w * 0.48, y: h * 0.57),
                    control1: CGPoint(x: w * 0.18, y: h * 0.70),
                    control2: CGPoint(x: w * 0.34, y: h * 0.61)
                )
                island.addCurve(
                    to: CGPoint(x: w, y: h * 0.74),
                    control1: CGPoint(x: w * 0.65, y: h * 0.58),
                    control2: CGPoint(x: w * 0.83, y: h * 0.67)
                )
                island.addLine(to: CGPoint(x: w, y: h))
                island.addLine(to: CGPoint(x: 0, y: h))
                island.closeSubpath()
                context.fill(
                    island,
                    with: .linearGradient(
                        Gradient(colors: [
                            NearbyIslandPalette.island(dark),
                            NearbyIslandPalette.islandDeep(dark)
                        ]),
                        startPoint: CGPoint(x: w * 0.5, y: h * 0.55),
                        endPoint: CGPoint(x: w * 0.5, y: h)
                    )
                )
                for index in 0..<2 {
                    let y = h * (0.78 + CGFloat(index) * 0.12)
                    var wave = Path()
                    wave.move(to: CGPoint(x: 0, y: y))
                    wave.addCurve(
                        to: CGPoint(x: w, y: y - h * 0.03),
                        control1: CGPoint(x: w * 0.35, y: y + h * 0.08),
                        control2: CGPoint(x: w * 0.65, y: y - h * 0.08)
                    )
                    context.stroke(
                        wave,
                        with: .color(Color.white.opacity(0.34 - CGFloat(index) * 0.10)),
                        style: StrokeStyle(lineWidth: 1, lineCap: .round)
                    )
                }
            }
            .clipShape(Circle())

            Circle()
                .stroke(Color.white.opacity(0.34), lineWidth: 0.8)

            if loading {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(size < 60 ? 0.68 : 1.06)
            } else {
                Image(systemName: symbol)
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: glyphSide, height: glyphSide)
                    .background(
                        Circle().fill(Color.black.opacity(0.24))
                    )
                    .overlay {
                        Circle()
                            .stroke(Color.white.opacity(0.28), lineWidth: 0.6)
                    }
            }
        }
        .frame(width: size, height: size)
        .shadow(
            color: Color.black.opacity(0.24),
            radius: size < 60 ? 6 : 12,
            y: size < 60 ? 3 : 6
        )
    }
}

struct MomentsView: View {
    private enum FeedScope: String {
        case friends
        case nearby
    }

    private enum NearbyFeedState: Equatable {
        case idle
        case locating
        case loading
        case ready
        case empty
        case denied
        case failed
    }

    private static let momentPageSize = 70
    private static let stressMomentWindow = StressTestConfiguration.momentStressInitialCount
    private static let stressMomentPageSize = 20
    private static let monthDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter
    }()
    private static let yearMonthDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日"
        return formatter
    }()
    private static let timeCompassKeyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    private static let momentTimeQueryFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    @ObservedObject private var lang = LangStore.shared
    @ObservedObject private var cityStore = DDCity.shared
    @StateObject private var festival = FestivalCenter.shared
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.deviceNavigationTab) private var deviceNavigationTab

    var target: User? = nil

    var mineOnly: Bool = false
    @State private var landscapeRequesterID = UUID().uuidString
    @State private var landscapeMomentSplitRatio =
        MomentsView.storedLandscapeMomentSplitRatio()

    private var feedUserId: String? { mineOnly ? app.me?.id : target?.id }

    private var festivalOccasion: FestivalOccasion? {
        festival.current
    }

    private var scheme: ColorScheme {
        systemScheme
    }

    private var isPublicMomentFeed: Bool {
        target == nil && !mineOnly
    }

    private var isNearbyIslandFeed: Bool {
        isPublicMomentFeed && feedScope == .nearby
    }

    private var usesLandscapeRailBack: Bool {
        deviceNavigationTab != nil
            && DeviceAdaptiveCapabilities.isLandscapeRailReturnAvailable
    }

    private var landscapeBackSignature: String {
        viewerIndex == nil ? "feed" : "viewer"
    }

    private var momentCurrentCity: String {
        MomentCityIdentity.resolvedCurrentCity(
            selectedCity: cityStore.name,
            nearbyCity: isNearbyIslandFeed ? nearbyCurrentCity : "",
            user: app.me
        )
    }

    @StateObject private var nearbyLocator = NearbyLocator()
    @State private var feedScope: FeedScope = .friends
    @State private var nearbyCurrentCity = ""
    @State private var nearbyFeedState: NearbyFeedState = .idle
    @State private var nearbyRadiusKm: Double = 8
    @State private var nearbyFlightActive = false
    @State private var nearbyFlightID = UUID()
    @State private var nearbyFlightTask: Task<Void, Never>?
    @State private var momentFeedbackQueue: [[String: Any]] = []
    @State private var momentFeedbackTask: Task<Void, Never>?
    @State private var seenNearbyMomentIds: Set<String> = []

    private var coverEditable: Bool { target == nil || mineOnly }

    @State private var sentinelGone = false

    @State private var solid = false
    @State private var momentsScrollActive = false
    @State private var visibleMomentDayKey: String?
    @State private var momentScrollRequest: MomentFeedScrollRequest?
    @State private var momentTimeJumpTask: Task<Void, Never>?
    @State private var momentTimeOldestAt: String?
    @State private var momentTimeNewestAt: String?
    @State private var showMomentCalendar = false
    @State private var momentCalendarDate = Date()
    @State private var momentTimeMarkCache = MomentTimeMarkCache()
    @State private var moments: [Moment] = []
    @State private var stressLoadedMoments: [Moment] = []
    @State private var momentFeedRevision = 0
    @State private var personalStatsRevision = 0
    @State private var personalStatsCache = MomentPersonalStatsCache()
    @State private var locallyPostedMoments: [String: Moment] = [:]
    @State private var confirmedMomentReplacements: [String: String] = [:]
    @State private var stressLoadedCount = min(MomentStressFixture.count,
                                               Self.stressMomentWindow)
    @State private var prefetchedMoments: [Moment] = []
    @State private var prefetchedHasMore = false
    @State private var prefetchingMoments = false
    @State private var locallyDeletedMomentIds: Set<String> = []
    @State private var momentPrefetchTask: Task<Void, Never>?

    @State private var confirmDiscard = false
    @State private var showPhoto = false
    @State private var showCamera = false

    @State private var showVideoShoot = false
    @State private var coverSheet: MomentCoverSheet?

    @State private var coverLocked = false
    @State private var coverLockPull: CGFloat = 0
    @State private var coverOverride = ""
    @State private var coverPreview: UIImage?
    @State private var coverVideoURL: URL?
    @State private var coverVideoOverride = ""
    @State private var coverVideoProgress = 0.0
    @State private var coverMutationGeneration = 0
    @State private var momentCoverPlaybackRevision = 0

    @State private var coverPullBox = MomentCoverPullBox()
    @State private var composerPick = false

    @State private var composerVideoPick = false
    @State private var pickMediaMenu = false

    @State private var showMomentAlbum = false
    @State private var pickedVideo: URL?
    @State private var videoCover: UIImage?
    @State private var videoSeconds = 0
    @State private var videoWH: (w: Int, h: Int)?
    @State private var videoProgress = 0.0
    @State private var publishProgress = 0.0
    @State private var publishStatus = ""
    @State private var posting = false
    @State private var draft = ""
    @State private var picked: [UIImage] = []
    @State private var uploading = false
    @State private var publishError = ""
    @State private var publishRequestId = UUID().uuidString
    @State private var commentsSheet: Moment?
    @State private var likesSnapshot: [MomentLike] = []
    @State private var showLikes = false

    @State private var actionMoment: Moment?
    @State private var editingVisibilityMoment: Moment?

    @State private var viewerPaths: [String] = []
    @State private var viewerIndex: Int?
    @State private var viewerMoment: Moment?
    @State private var avatarViewerPath: String?

    @State private var momentVideo: URL?

    @State private var cardUser: User?
    @State private var liveTarget: User?

    @State private var hasMoreMoments = false

    @State private var feedRange = "all"

    @State private var visibility = "public"
    @State private var showVisibility = false
    @State private var showPick = false
    @State private var pickMode = "partial"
    @State private var visibleTo: Set<String> = []
    @State private var hiddenFrom: Set<String> = []

    @State private var draftLocation = ""
    @State private var remindIds: Set<String> = []
    @State private var showLocation = false
    @StateObject private var composerNearbyLocator = NearbyLocator()
    @State private var nearbyVisible = false
    @State private var nearbyLocating = false
    @State private var nearbyPublishLat: Double?
    @State private var nearbyPublishLng: Double?
    @State private var nearbyLocationTask: Task<Void, Never>?
    @State private var aiWriting = false
    @State private var aiWriterHint = ""
    @State private var aiPreviousDraft: String?

    @State private var dragIndex: Int?

    @State private var tapLockUntil = Date(timeIntervalSince1970: 0)
    @State private var lastRouteOpenAt = Date.distantPast
    @State private var loadingMore = false
    @State private var momentTotal = 0
    @State private var momentInitialLoadFinished = false

    @State private var pullY: CGFloat = 0
    @State private var pulling = false

    @State private var dragClock = MomentDragClock()
    @State private var scrollGateActive = false
    @State private var expandedGroups: Set<String> = []

    @State private var foldRowsCache: [FoldRow] = []

    @State private var groupPage: MomentGroup?
    @State private var showGroupPage = false

    @State private var showNoticeList = false
    @State private var showMomentNoticePeek = false
    @State private var momentNoticePeekLoading = false
    @State private var momentNoticePeekTask: Task<Void, Never>?
    @State private var momentNoticePeekGeneration = UUID()
    @AppStorage("momentNoticesClearedAt") private var momentNoticesClearedAt = 0.0

    private var owner: User? {
        if let target {
            return liveTarget ?? app.contact(for: target.id) ?? target
        }
        return app.me
    }
    private var cover: String {
        if coverEditable, !coverOverride.isEmpty { return coverOverride }
        return owner?.momentCover ?? ""
    }

    private var coverOverrideKey: String {
        "chris.momentCover.override." + (app.me?.id ?? "")
    }

    private var coverVideoOverrideKey: String {
        "chris.momentCoverVideo.override." + (app.me?.id ?? "")
    }

    private var coverVideo: String {
        // Only an image chosen in this editing session holds the cover back.
        // A stale cover override must never hide a playable server video.
        if coverPreview != nil {
            return ""
        }
        if coverEditable,
           !coverVideoOverride.isEmpty,
           FileManager.default.fileExists(atPath: coverVideoOverride) {
            return coverVideoOverride
        }
        return owner?.momentCoverVideo ?? ""
    }

    private var coverVideoLocalURL: URL? {
        if let coverVideoURL,
           Self.playableCoverVideo(coverVideoURL) {
            return coverVideoURL
        }
        let value = coverVideo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty,
              !value.hasPrefix("http://"),
              !value.hasPrefix("https://") else {
            return nil
        }
        let local = URL(fileURLWithPath: value)
        return Self.playableCoverVideo(local) ? local : nil
    }

    private var coverVideoRemotePath: String? {
        guard coverVideoLocalURL == nil else { return nil }
        let value = coverVideo.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private var coverVideoIdentity: String {
        if let local = coverVideoLocalURL {
            return "file:" + local.path
        }
        if let remote = coverVideoRemotePath {
            return "remote:" + remote
        }
        return ""
    }

    private static func playableCoverVideo(_ url: URL) -> Bool {
        guard url.isFileURL,
              FileManager.default.fileExists(atPath: url.path),
              let values = try? url.resourceValues(forKeys: [.fileSizeKey]),
              (values.fileSize ?? 0) > 0 else {
            return false
        }
        return true
    }

    private var signature: String? {
        let s = (owner?.bio ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return s.isEmpty ? nil : s
    }

    var body: some View {
        momentsPresented
            .environment(\.colorScheme, scheme)
    }

    private var momentsIsDark: Bool {
        AppCanvas.isDark(appearance: app.appearance, scheme: scheme)
    }

    private var momentsBackground: Color {
        if !isNearbyIslandFeed, let occasion = festivalOccasion {
            return occasion.theme.canvas(dark: momentsIsDark)
        }
        return C.momentsBg
    }

    private var festivalMomentFeedSurface: UIColor? {
        guard let occasion = festivalOccasion else { return nil }
        return UIColor(occasion.theme.rowSurface(dark: momentsIsDark))
    }

    private var festivalMomentSocialSurface: UIColor? {
        guard let occasion = festivalOccasion else { return nil }
        return UIColor(occasion.theme.cardSurface(dark: momentsIsDark))
    }

    private var festivalMomentDivider: UIColor? {
        guard let occasion = festivalOccasion else { return nil }
        return UIColor(
            occasion.theme.conversationDivider(dark: momentsIsDark)
        )
    }

    private var momentsCanvas: some View {
        GeometryReader { proxy in
        ZStack(alignment: .top) {

            if isNearbyIslandFeed {
                NearbyIslandBackdrop(dark: momentsIsDark)
                    .ignoresSafeArea()
            } else if let occasion = festivalOccasion {
                ZStack {
                    momentsBackground
                    FestivalAtmosphereBackdrop(
                        theme: occasion.theme,
                        mode: .conversation,
                        dark: momentsIsDark
                    )
                    .opacity(
                        occasion.kind == .winter
                            ? (momentsIsDark ? 0.38 : 0.30)
                            : (momentsIsDark ? 0.68 : 0.74)
                    )
                }
                .ignoresSafeArea()
            } else {
                momentsBackground.ignoresSafeArea()
            }

            if proxy.size.width > proxy.size.height {
                landscapeMomentsTimeline
            } else {
                momentsTimeline
            }

            if nearbyFlightActive, isNearbyIslandFeed {
                NearbyBeachFlightOverlay(dark: momentsIsDark)
                    .id(nearbyFlightID)
                    .allowsHitTesting(false)
                    .transition(.opacity)
                    .zIndex(20)
            }

            if festivalOccasion?.kind == .winter {
                FestivalSnowOverlay(
                    dark: momentsIsDark,
                    count: 14
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .zIndex(12)
            }

            navBar(
                landscape: proxy.size.width > proxy.size.height
            )

            if isPublicMomentFeed,
               feedScope == .nearby,
               moments.isEmpty,
               nearbyFeedState != .ready {
                nearbyFeedStateView
                    .padding(.top, L.navH + 76)
                    .padding(.horizontal, 18)
                    .frame(maxWidth: .infinity, maxHeight: .infinity,
                           alignment: .top)
                    .zIndex(24)
            }

            if pullY > 0 || pulling {
                pullRefreshIndicator
            }

            if let i = viewerIndex,
               let moment = viewerMoment,
               !viewerPaths.isEmpty {
                momentViewerOverlay(moment: moment, startIndex: i)
            }

            if let path = avatarViewerPath, !path.isEmpty {
                PhotoPager(
                    paths: [path],
                    startIndex: 0,
                    showActions: false
                ) {
                    avatarViewerPath = nil
                }
                .zIndex(45)
            }

            if showMomentNoticePeek {
                ZStack(alignment: .topTrailing) {
                    Color.black
                        .opacity(momentsIsDark ? 0.18 : 0.045)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture { closeMomentNoticePeek() }

                    MomentNoticePeekCard(
                        items: momentNoticePeekItems,
                        loading: momentNoticePeekLoading,
                        dark: momentsIsDark,
                        accent: momentsNoticeAccent,
                        state: momentNoticeState,
                        onOpen: { notice in
                            openMomentNoticeFromPeek(notice)
                        },
                        onSeeAll: { showAllMomentNotices() }
                    )
                    .padding(.top, L.navH + 5)
                    .padding(.trailing, 10)
                    .transition(
                        .scale(scale: 0.95, anchor: .topTrailing)
                            .combined(with: .opacity)
                    )
                }
                .zIndex(70)
            }

        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .deviceLandscapeBackDock(
            tab: deviceNavigationTab,
            enabled: usesLandscapeRailBack,
            signature: landscapeBackSignature,
            action: {
                if viewerIndex != nil {
                    closeMomentReader()
                } else {
                    dismiss()
                }
            }
        )
        .swipeBack(viewerMoment == nil) { dismiss() }
        .hidesTabBar()

        .navigationDestination(isPresented: $showGroupPage) {
            if let g = groupPage {
                MomentGroupPage(title: g.title, moments: g.moments, onDeleted: {
                    Task {
                        await reload()
                        await app.loadMoments()
                    }
                }, onLikeChanged: { id, desired in
                    applyMomentLikeLocally(id: id, desired: desired)
                }, readerEnabled: mineOnly)
            }
        }

        .navigationDestination(isPresented: $showNoticeList) {
            MomentNoticesView(onOpen: { n in openNotice(n) })
                .environmentObject(app)
        }
        .modifier(TapAvatarCard(cardUser: $cardUser))
        .hidesTabBar()

        .sheet(isPresented: Binding(get: { momentVideo != nil },
                                    set: { if !$0 { momentVideo = nil } })) {
            if let u = momentVideo { VideoPlayerSheet(url: u) }
        }
        .sheet(isPresented: $showMomentCalendar) {
            MomentDateJumpSheet(
                initialDate: momentCalendarDate,
                range: momentCalendarRange
            ) { date in
                jumpToMomentDate(date)
            }
            .presentationDetents([.height(330)])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $commentsSheet) { moment in
            MomentCommentsSheet(
                moment: moment,
                islandStyle: isNearbyIslandFeed
            ) {
                if feedScope == .nearby {
                    recordMomentFeedback("comment", moment: moment)
                }
                Task { await reload() }
            }
            .environmentObject(app)
            .presentationDetents([.fraction(0.72), .large])
            .presentationDragIndicator(.hidden)
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .chrisOpenMomentComposer
            )
        ) { _ in
            if !posting, HomeShortcutCenter.shared.consumeMomentComposer() {
                openComposer()
            }
        }
        .modifier(MomentLikesPresenter(likes: likesSnapshot,
                                       isPresented: $showLikes,
                                       islandStyle: isNearbyIslandFeed))
        }
    }

    private var momentsLifecycle: some View {
        momentsCanvas
        .onAppear {
            PushCenter.setMomentsLandscape(
                landscapeRequesterID,
                enabled: true
            )
            sentinelGone = false
            solid = false
            momentsScrollActive = false
            if !posting, HomeShortcutCenter.shared.consumeMomentComposer() {
                openComposer()
            }
            coverOverride = UserDefaults.standard.string(forKey: coverOverrideKey) ?? ""
            if !coverOverride.isEmpty, !coverOverride.hasPrefix("local-"),
               coverOverride != (owner?.momentCover ?? "") {
                clearCoverOverride()
            }
            let video = UserDefaults.standard.string(
                forKey: coverVideoOverrideKey
            ) ?? ""
            coverVideoOverride = video
            if !video.isEmpty, FileManager.default.fileExists(atPath: video) {
                coverVideoURL = URL(fileURLWithPath: video)
            }
        }
        .onDisappear {
            momentCoverPlaybackRevision &+= 1
            nearbyLocator.stop()
            cancelNearbyBeachFlight()
            flushMomentFeedback()
            PushCenter.setMomentsLandscape(
                landscapeRequesterID,
                enabled: false
            )
            momentPrefetchTask?.cancel()
            momentTimeJumpTask?.cancel()
            momentNoticePeekTask?.cancel()
            momentNoticePeekTask = nil
            showMomentNoticePeek = false
            momentNoticePeekLoading = false
            momentsScrollActive = false
            guard scrollGateActive else { return }
            scrollGateActive = false
            ScrollGate.shared.setScrolling(false)
        }
        .onChange(of: owner?.momentCover) { remote in
            guard coverEditable, !coverOverride.isEmpty,
                  !coverOverride.hasPrefix("local-") else { return }
            if coverOverride != (remote ?? "") {
                clearCoverOverride()
            }
        }
        .onChange(of: owner?.momentCoverVideo) { remote in
            guard coverEditable, coverVideoURL == nil,
                  !coverVideoOverride.isEmpty,
                  !FileManager.default.fileExists(atPath: coverVideoOverride)
            else { return }
            if coverVideoOverride != (remote ?? "") {
                clearCoverVideoOverride()
            }
        }
        .onChange(of: feedScope) { scope in
            guard isPublicMomentFeed else { return }
            nearbyLocator.stop()
            seenNearbyMomentIds.removeAll()
            if scope == .friends {
                nearbyFeedState = .idle
            }
            Task { await reload() }
        }
        .task {

            seedTargetMomentsIfNeeded()
            if moments.isEmpty, target == nil, !mineOnly {
                let cached = LocalStore.cachedMoments(userId: app.me?.id ?? "")
                if !cached.isEmpty {
                    let page = Array(cached.prefix(Self.momentPageSize))
                    setMomentsWithoutAnimation(page)
                }
            }
            if let target,
               let current = try? await API.shared.user(id: target.id) {
                liveTarget = current
            }
            if coverEditable,
               let remote = app.me?.momentCoverVideo,
               !remote.isEmpty,
               !FileManager.default.fileExists(atPath: remote),
               let fresh = try? await API.shared.me() {
                await MainActor.run {
                    app.applyMyProfileUser(fresh)
                }
            }
            await reload()
            momentInitialLoadFinished = true
        }

        .onReceive(Realtime.shared.$event) { event in
            guard event.tick > 0 else { return }
            if event.type == "profile", let user = event.user,
               user.id == target?.id {
                liveTarget = user
            }

            let t = event.type.lowercased()
            guard t.contains("moment") || t.contains("like") || t.contains("comment") else { return }
            if event.type == "moment",
               event.action == "like",
               event.userId == app.me?.id {
                return
            }
            if event.type == "moment", event.action == "delete", !event.momentId.isEmpty {
                forgetMomentLocally(event.momentId)
            }
            Task { await pollNewMoments() }
        }
        .task {
            if liveTarget == nil { liveTarget = target }

            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 8_000_000_000)
                if Task.isCancelled { break }
                await pollNewMoments()
            }
        }
    }

    private var momentsPresented: some View {
        momentsLifecycle
        .sheet(item: $coverSheet) { sheet in
            momentCoverSheetView(sheet)
        }

        .sheet(isPresented: $showVideoShoot, onDismiss: { showVideoShoot = false }) {
            CameraVideoPicker { url in
                Task {
                    await prepareVideo(url)
                    try? await Task.sleep(nanoseconds: 450_000_000)
                    posting = true
                }
            }
        }
        .fullScreenCover(isPresented: $posting) { publishSheet }

        .confirmationDialog(Tr("这条动态"), isPresented: Binding(
            get: { actionMoment != nil },
            set: { if !$0 { actionMoment = nil } }
        ), titleVisibility: .visible) {
            if let m = actionMoment {
                if m.likedByMe == true {
                    Button(Tr("取消赞")) {
                        like(m, desired: false, completion: { _ in })
                    }
                } else {
                    Button(Tr("赞")) {
                        like(m, desired: true, completion: { _ in })
                    }
                }
                Button(Tr("评论")) {
                    commentsSheet = m
                }
                if mineOnly {
                    Button(Tr("可见范围")) {
                        editingVisibilityMoment = m
                        actionMoment = nil
                    }
                    Button(m.pinned == true ? Tr("取消置顶") : Tr("置顶")) {
                        togglePin(m)
                    }
                    Button(Tr("删除"), role: .destructive) {
                        actionMoment = nil
                        remove(m)
                    }
                }
                if isPublicMomentFeed && feedScope == .nearby {
                    Button(Tr("不感兴趣"), role: .destructive) {
                        recordMomentFeedback(
                            "not_interested",
                            moment: m
                        )
                        setMomentsWithoutAnimation(
                            moments.filter { $0.id != m.id }
                        )
                        momentTotal = max(0, momentTotal - 1)
                        actionMoment = nil
                    }
                }
            }
            Button(Tr("取消"), role: .cancel) { actionMoment = nil }
        }
        .sheet(item: $editingVisibilityMoment) { moment in
            MomentVisibilitySheet(moment: moment) {
                Task { await reload() }
            }
            .environmentObject(app)
        }
    }

    @ViewBuilder
    private var pullRefreshIndicator: some View {
        let ready = pullY > 60
        let progress = min(1, max(0, pullY / 72))

        HStack(spacing: 10) {
            ZStack {
                Capsule(style: .continuous)
                    .fill(C.label.opacity(0.10))
                    .frame(width: 34, height: 2)

                HStack(spacing: 4.5) {
                    ForEach(0..<5, id: \.self) { index in
                        Capsule(style: .continuous)
                            .fill(C.label.opacity(index == 2 ? 0.26 : 0.13))
                            .frame(
                                width: 1,
                                height: index == 2 ? 11 : 6
                            )
                    }
                }

                if pulling {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(C.label.opacity(0.72))
                } else {
                    Circle()
                        .fill(ready ? C.green : C.label.opacity(0.66))
                        .frame(width: 7, height: 7)
                        .shadow(
                            color: (ready ? C.green : Color.clear).opacity(0.28),
                            radius: 3
                        )
                        .offset(x: -14 + 28 * progress)
                }
            }
            .frame(width: 38, height: 28)

            VStack(alignment: .leading, spacing: 1) {
                Text(pulling
                     ? Tr("正在回到现在")
                     : (ready ? Tr("松开，回到现在") : Tr("下拉回到现在")))
                    .font(pf(12, .semibold))
                    .foregroundColor(C.label.opacity(0.88))
                Text(pulling
                     ? Tr("同步最新的生活圈")
                     : (ready ? Tr("更新时间轴") : Tr("看看刚刚发生的事")))
                    .font(pf(9.5, .medium))
                    .foregroundColor(C.subLabel.opacity(0.82))
            }
        }
        .padding(.leading, 9)
        .padding(.trailing, 13)
        .frame(height: 44)
        .background(
            C.controlSurface,
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(C.hairline, lineWidth: 0.6)
        )
        .shadow(color: Color.black.opacity(0.10), radius: 10, y: 4)
        .scaleEffect(0.92 + progress * 0.08, anchor: .top)
        .offset(y: min(96, pullY * 0.78) + L.safeTop + 6)
        .systemAnimation(.easeOut(duration: 0.14), value: pullY)
        .systemAnimation(.easeOut(duration: 0.18), value: pulling)
        .allowsHitTesting(false)
        .zIndex(30)
    }

    @ViewBuilder
    private func momentViewerOverlay(moment: Moment,
                                     startIndex: Int) -> some View {
        if mineOnly && (
            moment.mine == true
                || moment.authorId == app.me?.id
                || moment.author?.id == app.me?.id
        ) {
            MomentPhotoReader(
                moment: moment,
                startIndex: startIndex,
                onOpenComments: { commentsSheet = moment },
                onOpenLikes: { likes in
                    likesSnapshot = likes
                    showLikes = true
                },
                onToggleLike: { desired in
                    let live = moments.first(where: { $0.id == moment.id })
                        ?? moment
                    like(live, desired: desired, completion: { _ in })
                },
                onClose: closeMomentReader
            )
            .zIndex(40)
        } else {
            PhotoPager(
                paths: viewerPaths,
                startIndex: startIndex,
                showActions: true,
                onClose: closeMomentReader
            )
            .zIndex(40)
        }
    }

    @ViewBuilder
    private func momentCoverSheetView(_ sheet: MomentCoverSheet) -> some View {
        switch sheet {
        case .source:
            BottomChoiceSheet(
                title: Tr("更换相册封面"),
                headerSymbol: "photo.on.rectangle.angled",
                items: [
                    BottomChoiceItem(
                        id: "photo",
                        title: Tr("从手机相册选择"),
                        detail: Tr("选一张照片作为生活圈封面"),
                        symbol: "photo.on.rectangle",
                        tint: C.green
                    ),
                    BottomChoiceItem(
                        id: "video",
                        title: Tr("从相册选视频"),
                        detail: Tr("原视频本机直接播放，后台上传"),
                        symbol: "play.rectangle.fill",
                        tint: Color(hex: 0x4DAAFF)
                    ),
                    BottomChoiceItem(
                        id: "camera",
                        title: Tr("拍一张"),
                        detail: Tr("打开相机拍摄封面"),
                        symbol: "camera.fill",
                        tint: C.link
                    ),
                    BottomChoiceItem(
                        id: "videoCamera",
                        title: Tr("拍视频封面"),
                        detail: Tr("原视频本机直出"),
                        symbol: "video.fill",
                        tint: Color(hex: 0x5ED2E8)
                    )
                ],
                showsIcons: false
            ) { selected in
                switch selected {
                case "photo": queueCoverSheet(.photo)
                case "video": queueCoverSheet(.video)
                case "videoCamera": queueCoverSheet(.videoCamera)
                default: queueCoverSheet(.camera)
                }
            }
            .presentationDetents([
                .height(BottomChoiceSheet.preferredHeight(itemCount: 4))
            ])
            .presentationDragIndicator(.hidden)

        case .photo:
            PhotoPicker { image in
                queueCoverSheet(.crop(image))
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)

        case .camera:
            CameraPicker { image in
                queueCoverSheet(.crop(image))
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)

        case .video:
            MomentPicker(limit: 1) { result in
                if case .video(let url) = result {
                    selectCoverVideo(url)
                }
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)

        case .videoCamera:
            CameraVideoPicker { url in
                selectCoverVideo(url)
            }

        case .crop(let img):
            CoverAdjustSheet(
                image: img,
                frameSize: CGSize(width: L.width, height: L.coverH)
            ) { out in
                changeCover(out)
                coverSheet = nil
            }
            .presentationDetents([.fraction(0.78), .large])
            .presentationDragIndicator(.visible)
        }
    }

    private static let landscapeMomentSplitRatioKey =
        "chris.moments.landscapeSplitRatio.v1"

    private static func storedLandscapeMomentSplitRatio() -> CGFloat {
        let defaults = UserDefaults.standard
        guard defaults.object(
            forKey: landscapeMomentSplitRatioKey
        ) != nil else { return 0.5 }
        return clampedLandscapeMomentSplitRatio(
            CGFloat(defaults.double(
                forKey: landscapeMomentSplitRatioKey
            ))
        )
    }

    private static func clampedLandscapeMomentSplitRatio(
        _ value: CGFloat
    ) -> CGFloat {
        min(0.62, max(0.38, value))
    }

    private func setLandscapeMomentSplitRatio(
        _ value: CGFloat,
        persist: Bool
    ) {
        let next = Self.clampedLandscapeMomentSplitRatio(value)
        if abs(next - landscapeMomentSplitRatio) > 0.0005 {
            landscapeMomentSplitRatio = next
        }
        if persist {
            UserDefaults.standard.set(
                Double(next),
                forKey: Self.landscapeMomentSplitRatioKey
            )
        }
    }

    private var momentsTimeline: some View {
        momentNativeFeed(landscape: false)
        .padding(.leading, L.safeLeft)
        .padding(.trailing, L.safeRight)
        .background(
            (isNearbyIslandFeed ? Color.clear : momentsBackground)
                .ignoresSafeArea(edges: .horizontal)
        )
        .ignoresSafeArea(edges: .top)
        .task(id: pullY > 0 || pulling) {
            await monitorMomentPull()
        }
    }

    private var landscapeMomentsTimeline: some View {
        GeometryReader { proxy in
            let available = max(1, proxy.size.width)
            let railWidth = available
                * landscapeMomentSplitRatio
            let feedWidth = max(1, available - railWidth)
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) {
                    landscapeMomentProfileRail(width: railWidth)
                        .frame(
                            width: railWidth,
                            height: proxy.size.height,
                            alignment: .top
                        )

                    momentNativeFeed(landscape: true)
                        .frame(
                            width: feedWidth,
                            height: proxy.size.height,
                            alignment: .topLeading
                        )
                        .background(
                            (isNearbyIslandFeed
                             ? Color.clear
                             : momentsBackground)
                                .ignoresSafeArea(
                                    edges: .horizontal
                                )
                        )
                        .ignoresSafeArea(edges: .top)
                }
                .frame(
                    width: available,
                    height: proxy.size.height,
                    alignment: .topLeading
                )
                .clipped()

                momentsLandscapeDivider(
                    at: railWidth,
                    width: available,
                    height: proxy.size.height
                )
            }
            .coordinateSpace(
                name: "moments-landscape-split"
            )
        }
        .background(momentsBackground.ignoresSafeArea())
        .ignoresSafeArea(edges: .trailing)
    }

    private func momentsLandscapeDivider(
        at x: CGFloat,
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        ZStack {
            Rectangle()
                .fill(
                    Color(uiColor: .separator)
                        .opacity(0.48)
                )
                .frame(width: 0.5)
                .allowsHitTesting(false)

            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .frame(width: 10, height: 44)
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(
                            Color.white.opacity(
                                scheme == .dark ? 0.16 : 0.62
                            ),
                            lineWidth: 0.55
                        )
                }
                .shadow(
                    color: Color.black.opacity(
                        scheme == .dark ? 0.24 : 0.10
                    ),
                    radius: 7,
                    y: 3
                )
                .allowsHitTesting(false)

            Color.clear
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(
                        minimumDistance: 1,
                        coordinateSpace: .named(
                            "moments-landscape-split"
                        )
                    )
                    .onChanged { value in
                        guard width > 1 else { return }
                        setLandscapeMomentSplitRatio(
                            value.location.x / width,
                            persist: false
                        )
                    }
                    .onEnded { value in
                        guard width > 1 else { return }
                        setLandscapeMomentSplitRatio(
                            value.location.x / width,
                            persist: true
                        )
                    }
                )
        }
        .frame(width: 28, height: max(1, height))
        .position(x: x, y: height / 2)
        .ignoresSafeArea(edges: .bottom)
        .zIndex(30)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Tr("调整生活圈横屏左右分栏"))
        .accessibilityValue(
            "\(Int((landscapeMomentSplitRatio * 100).rounded()))%"
        )
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                setLandscapeMomentSplitRatio(
                    landscapeMomentSplitRatio + 0.04,
                    persist: true
                )
            case .decrement:
                setLandscapeMomentSplitRatio(
                    landscapeMomentSplitRatio - 0.04,
                    persist: true
                )
            @unknown default:
                break
            }
        }
    }

    private func momentNativeFeed(
        landscape: Bool
    ) -> some View {
        let landscapeTopInset = L.navH + 10
        let portraitHeaderHeight = L.coverH
            + personalAlbumHeaderHeight
        let portraitCollapseOffset = L.coverH
            + personalAlbumHeaderHeight
            - 52
        let feedHeaderHeight = landscape
            ? landscapeTopInset
            : portraitHeaderHeight
        let collapseOffset = landscape
            ? MomentTimeCompass.height + 6
            : portraitCollapseOffset
        return NativeMomentFeed(
            moments: displayedMoments,
            revision: momentFeedRevision,
            dark: momentsIsDark,
            feedSurface: festivalMomentFeedSurface,
            socialSurface: festivalMomentSocialSurface,
            feedDivider: festivalMomentDivider,
            mineOnly: mineOnly,
            dayKey: "\(Lang.code)-\(scheme)-\(festivalOccasion?.id ?? "standard")-\(app.contacts.count)-\(isNearbyIslandFeed ? "island" : "standard")-\(momentCurrentCity)",
            headerHeight: feedHeaderHeight
                + (landscape ? 0 : (coverLocked ? coverLockPull : 0)),
            collapseOffset: collapseOffset,
            onScrollActive: handleMomentScrollActive,
            onCollapseChange: handleMomentCollapse,
            onPullChange: handleMomentPullChange,
            onPullEnd: handleMomentPullEnd,
            onApproachingEnd: {
                Task { await loadMoreMoments() }
            },
            actions: nativeMomentActions,
            stressText: momentStressStatus,
            footerText: momentFooterText,
            footerWaiting: loadingMore,
            virtualMomentCount: MomentStressFixture.isActive
                ? MomentStressFixture.count
                : nil,
            virtualMomentAt: MomentStressFixture.isActive
                ? { index in
                    if mineOnly {
                        return MomentStressFixture.personalMoment(
                            at: index,
                            owner: app.me
                        )
                    }
                    return MomentStressFixture.moment(at: index)
                }
                : nil,
            dayLabel: { moment in
                momentDayLabel(moment.createdAt)
            },
            onVisibleMomentChange: { moment in
                if feedScope == .nearby {
                    recordMomentFeedback("impression", moment: moment)
                }
                guard let key = momentDayKey(moment.createdAt) else { return }
                if visibleMomentDayKey != key {
                    visibleMomentDayKey = key
                }
            },
            scrollRequest: momentScrollRequest,
            emptyStateText: (
                coverEditable
                    && !isNearbyIslandFeed
                    && momentInitialLoadFinished
                    && !pulling
            ) ? Tr("新的一天从第一条动态开始") : nil,
            header: { extra in
                if isNearbyIslandFeed {
                    NearbyIslandHeader(
                        dark: momentsIsDark,
                        height: feedHeaderHeight + extra,
                        compact: landscape,
                        radiusKm: nearbyRadiusKm,
                        onSelectRadius: { radius in
                            guard radius != nearbyRadiusKm else { return }
                            nearbyRadiusKm = radius
                            Task { await reload() }
                        }
                    )
                } else if landscape {
                    Color.clear
                        .frame(height: landscapeTopInset + extra)
                } else {
                    VStack(spacing: 0) {
                        coverView(coverLocked ? coverLockPull : extra)
                        if mineOnly {
                            personalAlbumShelf
                        }
                    }
                }
            }
        )
    }

    private func landscapeMomentProfileRail(
        width: CGFloat
    ) -> some View {
        let coverHeight = min(
            224,
            max(
                142,
                L.height
                    - L.safeTop
                    - L.safeBottom
                    - L.navH
                    - 126
            )
        )
        let cardWidth = max(
            1,
            width - 24
        )
        return ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 10) {
                ZStack(alignment: .bottomLeading) {
                    landscapeMomentCoverVisual(
                        width: cardWidth,
                        height: coverHeight
                    )

                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.02),
                            Color.black.opacity(0.72)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    HStack(spacing: 10) {
                        Avatar(
                            path: owner?.avatarPath ?? "",
                            size: 44,
                            radius: 9
                        )
                        .overlay {
                            RoundedRectangle(
                                cornerRadius: 9,
                                style: .continuous
                            )
                            .stroke(
                                Color.white.opacity(0.58),
                                lineWidth: 0.8
                            )
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(owner?.name ?? Tr("星言用户"))
                                .font(pf(16, .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            if let sign = signature {
                                Text(sign)
                                    .font(pf(11.5, .regular))
                                    .foregroundStyle(.white.opacity(0.82))
                                    .lineLimit(2)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                }
                .frame(width: cardWidth, height: coverHeight)
                .clipShape(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(0.20), lineWidth: 0.7)
                }
                .shadow(color: Color.black.opacity(0.12), radius: 12, y: 5)

                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(
                            "\(displayedMoments.count) " + Tr("条动态")
                                + " · \(personalLikeCount) " + Tr("获赞")
                        )
                            .font(pf(12.5, .semibold))
                            .foregroundStyle(C.label)
                        Text("\(personalAlbumPhotoCount) " + Tr("张照片"))
                            .font(pf(11, .regular))
                            .foregroundStyle(C.subLabel)
                    }

                    Spacer(minLength: 4)

                    if coverEditable {
                        Button {
                            coverSheet = .source
                        } label: {
                            Text(Tr("换封面"))
                                .font(pf(11.5, .semibold))
                                .foregroundStyle(C.label)
                                .padding(.horizontal, 10)
                                .frame(height: 30)
                                .background(
                                    C.controlSurface,
                                    in: Capsule(style: .continuous)
                                )
                                .overlay {
                                    Capsule(style: .continuous)
                                        .stroke(C.hairline, lineWidth: 0.6)
                                }
                        }
                        .buttonStyle(XDesignPressStyle(scale: 0.96))
                    }
                }
                .padding(.horizontal, 4)

                if mineOnly {
                    landscapeAlbumStrip(width: width)
                }

            }
            .padding(.horizontal, 12)
            .padding(.top, L.safeTop + L.navH + 7)
            .padding(.bottom, max(10, L.safeBottom))
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(C.momentsBg)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(C.hairline.opacity(0.72))
                .frame(width: 0.5)
        }
    }

    @ViewBuilder
    private func landscapeMomentCoverVisual(
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        let localCover = coverVideoLocalURL
        let remoteCover = coverVideoRemotePath
        if localCover != nil || remoteCover != nil {
            MomentCoverVideoView(
                localURL: localCover,
                remotePath: remoteCover,
                identity: coverVideoIdentity,
                active: scenePhase == .active,
                playsAudio: coverLocked,
                poster: cover,
                posterImage: coverPreview
            )
            .frame(width: width, height: height)
            .clipped()
            .id(
                "landscape-cover-video-\(coverVideoIdentity)-"
                    + "\(momentCoverPlaybackRevision)"
            )
        } else if let coverPreview {
            Image(uiImage: coverPreview)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()
        } else if !cover.isEmpty {
            RemoteImage(
                path: cover,
                icon: "photo",
                mode: .fill,
                maxSide: 1800
            )
            .frame(width: width, height: height)
            .clipped()
        } else if UIImage(named: "moments-cover") != nil {
            Image("moments-cover")
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()
        } else {
            LinearGradient(
                colors: [
                    Color(hex: 0x0D3B66),
                    Color(hex: 0x1D6FB8),
                    Color(hex: 0x0099FF)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(width: width, height: height)
        }
    }

    private func landscapeAlbumStrip(
        width: CGFloat
    ) -> some View {
        let gap: CGFloat = 5
        let side = min(
            54,
            max(
                1,
                (
                    width
                        - 24
                        - gap * 3
                ) / 4
            )
        )
        return HStack(spacing: gap) {
            ForEach(0..<4, id: \.self) { index in
                Group {
                    if personalAlbumPhotos.indices.contains(index) {
                        RemoteImage(
                            path: personalAlbumPhotos[index],
                            icon: "photo",
                            mode: .fill,
                            maxSide: 360
                        )
                    } else {
                        Color.dyn(0xF2F2F7, 0x202020)
                            .overlay {
                                Image(systemName: "photo")
                                    .font(
                                        .system(
                                            size: 11,
                                            weight: .regular
                                        )
                                    )
                                    .foregroundStyle(
                                        C.subLabel.opacity(0.34)
                                    )
                            }
                    }
                }
                .frame(width: side, height: side)
                .clipped()
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 8,
                        style: .continuous
                    )
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHidden(true)
    }

    private func handleMomentScrollActive(_ active: Bool) {
        guard momentsScrollActive != active else { return }
        withSystemAnimation(.easeOut(duration: active ? 0.12 : 0.20)) {
            momentsScrollActive = active
        }
        if active {
            guard !scrollGateActive else { return }
            scrollGateActive = true
            ScrollGate.shared.setScrolling(true)
        } else {
            tapLockUntil = Date().addingTimeInterval(0.35)
            guard scrollGateActive else { return }
            scrollGateActive = false
            ScrollGate.shared.setScrolling(false)
        }
    }

    private func handleMomentCollapse(_ collapsed: Bool) {
        if solid != collapsed { solid = collapsed }
        if sentinelGone != collapsed { sentinelGone = collapsed }
    }

    private func handleMomentPullChange(_ pull: CGFloat) {
        guard !sentinelGone, !pulling else { return }
        let next = min(140, max(0, pull))
        guard abs(next - pullY) >= 2 else { return }
        dragClock.lastDragAt = Date()
        pullY = next
    }

    private func handleMomentPullEnd(_ pull: CGFloat) {
        dragClock.lastDragAt = Date()
        if pull > 60 && !pulling {
            startPullRefresh()
        } else if !pulling {
            pullY = 0
        }
    }

    private func momentDayLabel(_ raw: String?) -> String {
        mineOnly ? fullDateLabel(raw) : dayLabel(raw)
    }

    private func monitorMomentPull() async {
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 300_000_000)
            if Task.isCancelled { return }
            if pulling {
                if Date().timeIntervalSince(dragClock.lastDragAt) > 10 {
                    CrashCatcher.note("朋友圈", "下拉刷新超过 10 秒没回来，先收球")
                }
                pulling = false
                pullY = 0
                continue
            }
            if pullY > 0 && Date().timeIntervalSince(dragClock.lastDragAt) > 0.4 {
                pullY = 0
                return
            }
            if pullY <= 0 { return }
        }
    }

    private func seedTargetMomentsIfNeeded() {
        guard moments.isEmpty, let userId = feedUserId, !userId.isEmpty else {
            return
        }
        let cached = LocalStore.cachedMoments(userId: userId)
        let available = app.moments.filter {
            $0.authorId == userId || $0.author?.id == userId
        }
        var seen = Set<String>()
        let initial = (available + cached).filter {
            seen.insert($0.id).inserted
        }
        guard !initial.isEmpty else { return }
        let page = Array(initial.prefix(Self.momentPageSize))
        setMomentsWithoutAnimation(page)
        momentTotal = max(momentTotal, initial.count)
        hasMoreMoments = initial.count > page.count
    }

    private func queueCoverSheet(_ next: MomentCoverSheet) {
        coverSheet = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
            coverSheet = next
        }
    }

    private func toggleCoverLock() {
        guard coverEditable else { return }
        withSystemAnimation(.easeOut(duration: 0.3)) {
            if coverLocked {
                coverLocked = false
                coverLockPull = 0
            } else {
                coverLockPull = min(420, max(240, coverPullBox.value))
                coverLocked = true
            }
        }
    }

    private var personalAlbumShelf: some View {
        let photos = personalAlbumPhotos
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr("我的生活圈"))
                        .font(pf(22, .bold))
                        .foregroundStyle(C.label)
                    Text(personalShelfSubtitle)
                        .font(pf(11.5, .medium))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Button {
                    openComposer()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "plus")
                            .font(.system(size: 11, weight: .bold))
                        Text(Tr("发布"))
                            .font(pf(12.5, .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [C.green, C.green.opacity(0.80)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                    .overlay {
                        Capsule(style: .continuous)
                            .stroke(
                                Color.white.opacity(0.32),
                                lineWidth: 0.6
                            )
                    }
                    .shadow(
                        color: C.green.opacity(0.18),
                        radius: 7,
                        y: 3
                    )
                }
                .buttonStyle(XDesignPressStyle(scale: 0.95))
                .accessibilityLabel(Tr("发布动态"))
            }

            HStack(spacing: 8) {
                personalStatPill(
                    symbol: "rectangle.stack.fill",
                    value: "\(personalMomentCount)",
                    title: Tr("动态")
                )
                personalStatPill(
                    symbol: "photo.on.rectangle.angled",
                    value: "\(personalAlbumPhotoCount)",
                    title: Tr("照片")
                )
                personalStatPill(
                    symbol: "heart.fill",
                    value: "\(personalLikeCount)",
                    title: Tr("获赞")
                )
            }

            GeometryReader { geo in
                let gap: CGFloat = 6
                let available = max(1, geo.size.width - gap * 3)
                let featured = floor(available * 0.36)
                let side = floor((available - featured) / 3)
                HStack(spacing: gap) {
                    personalPhotoTile(
                        photos,
                        index: 0,
                        radius: 12
                    )
                    .frame(width: featured, height: 84)
                    .overlay(alignment: .bottomLeading) {
                        if !photos.isEmpty {
                            HStack(spacing: 4) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 8.5, weight: .bold))
                                Text(Tr("精选"))
                                    .font(pf(9.5, .semibold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 7)
                            .frame(height: 20)
                            .background(
                                Color.black.opacity(0.36),
                                in: Capsule(style: .continuous)
                            )
                            .padding(6)
                        }
                    }

                    ForEach(1..<4, id: \.self) { index in
                        personalPhotoTile(
                            photos,
                            index: index,
                            radius: 9
                        )
                        .frame(width: side, height: 84)
                    }
                }
            }
            .frame(height: 84)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 14)
        // The cover, personal shelf and feed are one continuous page surface.
        // Do not add a second card background or hairline here: stacked edges
        // read like offset sheets of paper in both appearances.
        .background(C.momentsBg)
    }

    private func personalStatPill(
        symbol: String,
        value: String,
        title: String
    ) -> some View {
        HStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(C.green)
                .frame(width: 26, height: 26)
                .background(
                    C.green.opacity(0.11),
                    in: RoundedRectangle(
                        cornerRadius: 8,
                        style: .continuous
                    )
                )
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(pf(14, .semibold))
                    .foregroundStyle(C.label)
                    .monospacedDigit()
                    .lineLimit(1)
                Text(title)
                    .font(pf(9.5, .medium))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .frame(height: 40)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(
                    C.cardBg.opacity(scheme == .dark ? 0.58 : 0.76)
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(C.hairline.opacity(0.56), lineWidth: 0.55)
        }
    }

    @ViewBuilder
    private func personalPhotoTile(
        _ photos: [String],
        index: Int,
        radius: CGFloat
    ) -> some View {
        Group {
            if photos.indices.contains(index) {
                RemoteImage(
                    path: photos[index],
                    icon: "photo",
                    mode: .fill,
                    maxSide: 480
                )
            } else {
                Color.dyn(0xF2F2F7, 0x202020)
                    .overlay {
                        Image(systemName: "photo")
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(C.subLabel.opacity(0.34))
                    }
            }
        }
        .clipped()
        .clipShape(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .stroke(
                    Color.white.opacity(scheme == .dark ? 0.08 : 0.34),
                    lineWidth: 0.55
                )
        }
        .overlay {
            LinearGradient(
                colors: [
                    Color.white.opacity(scheme == .dark ? 0.07 : 0.16),
                    Color.clear,
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .clipShape(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
            )
            .allowsHitTesting(false)
        }
    }

    private func coverView(_ extra: CGFloat) -> some View {
        let visualHeight = L.coverH + extra
        let localCover = coverVideoLocalURL
        let remoteCover = coverVideoRemotePath
        return ZStack(alignment: .top) {
            if localCover != nil || remoteCover != nil {
                MomentCoverVideoView(
                    localURL: localCover,
                    remotePath: remoteCover,
                    identity: coverVideoIdentity,
                    active: scenePhase == .active && !solid,
                    playsAudio: coverLocked,
                    poster: cover,
                    posterImage: coverPreview
                )
                .frame(width: max(1, L.width), height: visualHeight)
                .clipped()
                .id(
                    "cover-video-\(coverVideoIdentity)-"
                        + "\(momentCoverPlaybackRevision)"
                )
            } else if let coverPreview {
                Image(uiImage: coverPreview)
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                    .scaledToFill()
                    .frame(width: max(1, L.width),
                           height: visualHeight)
                    .clipped()
            } else if cover.isEmpty {

                if UIImage(named: "moments-cover") != nil {

                    Image("moments-cover")
                        .resizable()
                        .interpolation(.high)
                        .antialiased(true)
                        .scaledToFill()
                        .frame(width: L.width, height: visualHeight)
                        .clipped()
                } else {
                    LinearGradient(colors: [Color(hex: 0x0D3B66), Color(hex: 0x1D6FB8), Color(hex: 0x0099FF)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                        .frame(width: L.width, height: visualHeight)
                }
            } else {
                RemoteImage(path: cover, icon: "photo", mode: .fill, maxSide: 2560)
                    .frame(width: max(1, L.width),
                           height: visualHeight)
                    .clipped()
                    .id(cover)
            }

            if cover.isEmpty && coverEditable {
                ZStack(alignment: .bottom) {
                    LinearGradient(
                        colors: [
                            Color.clear,
                            Color.black.opacity(0.34)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .allowsHitTesting(false)

                    VStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.88))
                            .shadow(
                                color: Color.black.opacity(0.22),
                                radius: 4,
                                y: 2
                            )

                        Text(Tr("把这一刻留作封面"))
                            .font(pf(19, .semibold))
                            .foregroundColor(.white)
                            .shadow(
                                color: Color.black.opacity(0.24),
                                radius: 5,
                                y: 2
                            )

                        Text(Tr("一张照片，让朋友更认识你"))
                            .font(pf(12.5))
                            .foregroundColor(.white.opacity(0.82))
                            .multilineTextAlignment(.center)
                            .shadow(
                                color: Color.black.opacity(0.20),
                                radius: 4,
                                y: 1
                            )

                        Button {
                            coverSheet = .source
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(
                                        size: 14,
                                        weight: .semibold
                                    ))
                                Text(Tr("选择封面"))
                                    .font(pf(14.5, .semibold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .frame(height: 40)
                            .background(
                                .ultraThinMaterial,
                                in: Capsule(style: .continuous)
                            )
                            .overlay {
                                Capsule(style: .continuous)
                                    .stroke(
                                        Color.white.opacity(0.28),
                                        lineWidth: 0.6
                                    )
                            }
                            .shadow(
                                color: Color.black.opacity(0.16),
                                radius: 8,
                                y: 4
                            )
                        }
                        .buttonStyle(.plain)
                        .contentShape(Capsule(style: .continuous))
                        .highPriorityGesture(
                            TapGesture().onEnded { coverSheet = .source }
                        )
                    }
                    .padding(.horizontal, 20)
                    .padding(
                        .bottom,
                        max(22, min(52, visualHeight * 0.18))
                    )
                }
                .frame(
                    width: max(1, L.width),
                    height: visualHeight
                )
                .zIndex(4)
            }

            Group {
                if scheme == .dark {
                    HarmonyDarkMask(strength: 0.94)
                        .mask(
                            LinearGradient(
                                colors: [Color.black, Color.black.opacity(0.70), Color.clear],
                                startPoint: .top, endPoint: .bottom)
                        )
                } else {
                    LinearGradient(colors: [Color.black.opacity(max(0, UIConfig.num("momentTopMask", 0.20))),
                                            Color.black.opacity(0)],
                                   startPoint: .top, endPoint: .bottom)
                }
            }
                .frame(height: max(L.safeTop + 56, UIConfig.num("momentTopMaskH", 150)))
                .frame(maxHeight: .infinity, alignment: .top)
                .allowsHitTesting(false)

            Group {
                if scheme == .dark {
                    HarmonyDarkMask(strength: 0.96)
                        .mask(
                            LinearGradient(
                                colors: [Color.clear, Color.black.opacity(0.78), Color.black],
                                startPoint: .top, endPoint: .bottom)
                        )
                } else {
                    LinearGradient(colors: [Color.black.opacity(0), Color.black.opacity(0.22),
                                            Color.black.opacity(0.36)],
                                   startPoint: .top, endPoint: .bottom)
                }
            }
                .frame(height: L.coverH * 0.62)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .allowsHitTesting(false)

            if coverEditable {
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { toggleCoverLock() }
                    .zIndex(2)
            }

            if coverEditable && !cover.isEmpty {
                HStack {
                    Button {
                        coverSheet = .source
                    } label: {
                        Text(Tr("换封面"))
                            .font(pf(12.5, .medium))
                            .foregroundColor(.white)
                            .frame(width: 88, height: 32)
                            .background(Capsule()
                                .fill(Color.black.opacity(0.62)))
                            .overlay(
                                Capsule().stroke(
                                    Color.white.opacity(0.24),
                                    lineWidth: 0.7
                                )
                            )
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 0)
                }
                .padding(.leading, 12)
                .padding(.bottom, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .zIndex(4)
            }

            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .trailing, spacing: 3) {
                    if mineOnly {
                        Text(Tr("个人生活圈"))
                            .font(pf(9.5, .bold))
                            .tracking(1.1)
                            .foregroundColor(.white.opacity(0.76))
                            .shadow(
                                color: Color.black.opacity(0.42),
                                radius: 2,
                                y: 1
                            )
                    }
                    Text(owner?.name ?? "")
                        .font(pf(17, .semibold))
                        .foregroundColor(.white)
                        .shadow(color: Color.black.opacity(0.55), radius: 4, x: 0, y: 1)
                        .lineLimit(1)
                    if mineOnly,
                       let username = app.me?.username,
                       !username.isEmpty {
                        Text("@" + username)
                            .font(pf(10.5, .medium))
                            .foregroundColor(.white.opacity(0.78))
                            .shadow(
                                color: Color.black.opacity(0.45),
                                radius: 2,
                                y: 1
                            )
                            .lineLimit(1)
                    }
                }
                .padding(.bottom, 24)

                VStack(spacing: 4) {
                    Avatar(
                        path: owner?.avatarPath ?? "",
                        size: L.coverAvatar,
                        radius: 8
                    )
                    .shadow(color: Color.black.opacity(0.28), radius: 5, x: 0, y: 2)

                    if let sign = signature {
                        Text(sign)
                            .font(pf(12.5))
                            .foregroundColor(C.label)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .frame(width: L.coverAvatar + 56, alignment: .center)
                            .background(RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.dyn(0xFFFFFF, 0x000000).opacity(0.62)))
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            .padding(.trailing, 16)
            .offset(y: 21)
            .allowsHitTesting(false)
        }
        .frame(height: L.coverH + extra)
        .zIndex(1)

        .contentShape(Rectangle())
    }

    private func dayLabel(_ s: String?) -> String {
        guard let d = TimeFmt.date(s) else { return "" }
        let cal = Calendar.current
        if cal.isDateInToday(d) { return Tr("今天") }
        if cal.isDateInYesterday(d) { return Tr("昨天") }
        let days = cal.dateComponents([.day],
                                      from: cal.startOfDay(for: d),
                                      to: cal.startOfDay(for: Date())).day ?? 99
        if days == 2 { return Tr("前天") }
        return cal.isDate(d, equalTo: Date(), toGranularity: .year)
            ? Self.monthDayFormatter.string(from: d)
            : Self.yearMonthDayFormatter.string(from: d)
    }

    private func fullDateLabel(_ s: String?) -> String {
        guard let d = TimeFmt.date(s) else { return "" }
        return Self.yearMonthDayFormatter.string(from: d)
    }

    private struct FoldRow: Identifiable {
        var id: String { first.id }
        var first: Moment
        var rest: [Moment]
    }

    private var foldRows: [FoldRow] { foldRowsCache }

    private func rebuildFoldRows(_ source: [Moment]) {
        let timeline = source.filter { $0.pinned != true }
        let win = UIConfig.num("momentFoldWindow", 10) * 60_000
        guard win > 0 else {
            foldRowsCache = timeline.map { FoldRow(first: $0, rest: []) }
            return
        }
        var out: [FoldRow] = []
        var i = 0
        while i < timeline.count {
            let head = timeline[i]
            var rest: [Moment] = []
            let headAt = TimeFmt.date(head.createdAt) ?? Date.distantPast
            var j = i + 1
            while j < timeline.count {
                let nxt = timeline[j]

                guard let aid = head.authorId, !aid.isEmpty, nxt.authorId == aid else { break }
                let nextAt = TimeFmt.date(nxt.createdAt) ?? Date.distantPast

                if abs(headAt.timeIntervalSince(nextAt)) > win / 1000 { break }
                rest.append(nxt)
                j += 1
            }
            out.append(FoldRow(first: head, rest: rest))
            i = j
        }
        foldRowsCache = out
    }

    private func packedRow(_ row: FoldRow) -> some View {
        Button {

            groupPage = MomentGroup(id: row.first.id,
                                    title: row.first.author?.name ?? Tr("朋友圈"),
                                    moments: row.rest)
            showGroupPage = true
        } label: {
            HStack(spacing: 6) {
                Text(Tr("余下") + " \(row.rest.count) " + Tr("条"))
                    .font(pf(14))
                    .foregroundColor(Color(hex: 0x576B95))
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Color(hex: 0x576B95))
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .frame(height: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var displayedMoments: [Moment] {
        MomentStressFixture.isActive ? [] : moments
    }

    private var personalAlbumHeaderHeight: CGFloat {
        mineOnly ? 214 : 0
    }

    private var personalMomentCount: Int {
        MomentStressFixture.isActive
            ? MomentStressFixture.count
            : displayedMoments.count
    }

    private var personalAlbumStats: MomentPersonalStats {
        guard mineOnly else { return MomentPersonalStats() }
        let source = displayedMoments
        let signature = [
            String(momentFeedRevision),
            String(personalStatsRevision),
            String(source.count),
            source.first?.id ?? "",
            source.last?.id ?? ""
        ].joined(separator: "|")
        return personalStatsCache.stats(signature: signature) {
            var photos: [String] = []
            var photoCount = 0
            var likeCount = 0
            for moment in source {
                if photos.count < 4 {
                    photos.append(contentsOf: (moment.images ?? [])
                        .prefix(4 - photos.count))
                    if let cover = moment.videoCover,
                       !cover.isEmpty,
                       photos.count < 4 {
                        photos.append(cover)
                    }
                }
                photoCount += (moment.images?.count ?? 0)
                    + ((moment.videoCover?.isEmpty == false) ? 1 : 0)
                likeCount += moment.likes?.count ?? 0
            }
            let subtitle: String
            if let first = source.first {
                let date = fullDateLabel(first.createdAt)
                subtitle = date.isEmpty
                    ? Tr("把日常收进你的星轨")
                    : Tr("最近更新") + " · " + date
            } else {
                subtitle = Tr("把日常收进你的星轨")
            }
            return MomentPersonalStats(
                photos: Array(photos.prefix(4)),
                photoCount: photoCount,
                likeCount: likeCount,
                subtitle: subtitle
            )
        }
    }

    private var personalAlbumPhotos: [String] {
        personalAlbumStats.photos
    }

    private var personalAlbumPhotoCount: Int {
        personalAlbumStats.photoCount
    }

    private var personalLikeCount: Int {
        personalAlbumStats.likeCount
    }

    private var personalShelfSubtitle: String {
        personalAlbumStats.subtitle
    }

    private var momentTimeMarks: [MomentTimeMark] {
        let signature = [
            String(momentFeedRevision),
            momentTimeOldestAt ?? "",
            momentTimeNewestAt ?? "",
            Lang.code,
            String(displayedMoments.count)
        ].joined(separator: "|")
        return momentTimeMarkCache.marks(signature: signature) {
            momentTimeMarksUncached()
        }
    }

    private func momentTimeMarksUncached() -> [MomentTimeMark] {
        struct ContentDay {
            let date: Date
            let key: String
            let momentID: String
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        var seen = Set<String>()
        var contentDays: [ContentDay] = []
        contentDays.reserveCapacity(min(displayedMoments.count, 512))
        for moment in displayedMoments {
            guard let date = TimeFmt.date(moment.createdAt) else { continue }
            let day = calendar.startOfDay(for: date)
            let key = Self.timeCompassKeyFormatter.string(from: day)
            guard seen.insert(key).inserted else { continue }
            contentDays.append(ContentDay(
                date: day,
                key: key,
                momentID: moment.id
            ))
        }
        contentDays.sort { $0.date > $1.date }
        let newestBoundary = TimeFmt.date(momentTimeNewestAt)
            .map(calendar.startOfDay(for:))
        let oldestBoundary = TimeFmt.date(momentTimeOldestAt)
            .map(calendar.startOfDay(for:))
        guard let newestDay = newestBoundary ?? contentDays.first?.date,
              let oldestDay = oldestBoundary ?? contentDays.last?.date,
              newestDay >= oldestDay else {
            return []
        }
        let contentByKey = Dictionary(
            uniqueKeysWithValues: contentDays.map { ($0.key, $0) }
        )

        var result: [MomentTimeMark] = []
        result.reserveCapacity(
            max(1, calendar.dateComponents(
                [.day],
                from: oldestDay,
                to: newestDay
            ).day ?? contentDays.count)
        )
        func appendMark(_ date: Date,
                        momentID: String?,
                        hasContent: Bool) {
            let key = Self.timeCompassKeyFormatter.string(from: date)
            result.append(
                MomentTimeMark(
                    id: key,
                    momentID: momentID,
                    month: TimeFmt.monthAbbreviated(date),
                    day: TimeFmt.dayNumber(date),
                    weekday: TimeFmt.weekdayAbbreviated(date),
                    hasContent: hasContent,
                    isMonthStart: calendar.component(.day, from: date) == 1
                )
            )
        }

        var cursor: Date? = newestDay
        while let day = cursor, day >= oldestDay {
            let key = Self.timeCompassKeyFormatter.string(from: day)
            let content = contentByKey[key]
            appendMark(
                day,
                momentID: content?.momentID,
                hasContent: content != nil
            )
            cursor = calendar.date(
                byAdding: .day,
                value: -1,
                to: day
            )
        }
        return result
    }

    private func updateMomentTimeBounds(oldestAt: String?,
                                        newestAt: String?) {
        if let oldestAt, TimeFmt.date(oldestAt) != nil {
            momentTimeOldestAt = oldestAt
        }
        if let newestAt, TimeFmt.date(newestAt) != nil {
            momentTimeNewestAt = newestAt
        }
    }

    private func momentDayKey(_ raw: String?) -> String? {
        guard let date = TimeFmt.date(raw) else { return nil }
        return Self.timeCompassKeyFormatter.string(from: date)
    }

    private var momentCalendarRange: ClosedRange<Date> {
        let calendar = Calendar(identifier: .gregorian)
        let newest = momentTimeMarks.first
            .flatMap { Self.timeCompassKeyFormatter.date(from: $0.id) }
            ?? TimeFmt.date(momentTimeNewestAt)
            ?? Date()
        let oldest = momentTimeMarks.last
            .flatMap { Self.timeCompassKeyFormatter.date(from: $0.id) }
            ?? TimeFmt.date(momentTimeOldestAt)
            ?? newest
        let lower = calendar.startOfDay(for: min(oldest, newest))
        let upper = calendar.startOfDay(for: max(oldest, newest))
        return lower...upper
    }

    private func openMomentCalendar() {
        let key = visibleMomentDayKey ?? momentTimeMarks.first?.id
        momentCalendarDate = key
            .flatMap { Self.timeCompassKeyFormatter.date(from: $0) }
            ?? momentCalendarRange.upperBound
        showMomentCalendar = true
    }

    private func jumpToMomentDate(_ date: Date) {
        let calendar = Calendar(identifier: .gregorian)
        let target = calendar.startOfDay(for: date)
        let candidates = momentTimeMarks.contains(where: { $0.hasContent })
            ? momentTimeMarks.filter { $0.hasContent }
            : momentTimeMarks
        guard let mark = candidates.min(by: { lhs, rhs in
            let left = Self.timeCompassKeyFormatter.date(from: lhs.id)
                ?? .distantPast
            let right = Self.timeCompassKeyFormatter.date(from: rhs.id)
                ?? .distantPast
            return abs(left.timeIntervalSince(target))
                < abs(right.timeIntervalSince(target))
        }) else { return }
        visibleMomentDayKey = mark.id
        selectMomentTime(mark)
    }

    private func selectMomentTime(_ mark: MomentTimeMark) {
        SystemHaptics.selection()
        visibleMomentDayKey = mark.id
        if let momentID = mark.momentID,
           moments.contains(where: { $0.id == momentID }) {
            momentScrollRequest = MomentFeedScrollRequest(
                token: UUID(),
                momentID: momentID
            )
            return
        }
        momentTimeJumpTask?.cancel()
        momentTimeJumpTask = Task { @MainActor in
            await loadMomentTime(mark.id)
        }
    }

    private func loadMomentTime(_ dayKey: String) async {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        guard let day = Self.timeCompassKeyFormatter.date(from: dayKey),
              let nextDay = calendar.date(byAdding: .day, value: 1, to: day)
        else { return }
        let endOfDay = nextDay.addingTimeInterval(-0.001)
        let at = Self.momentTimeQueryFormatter.string(from: endOfDay)
        guard let feed = try? await API.shared.momentsFeed(
            limit: Self.momentPageSize,
            at: at,
            userId: feedUserId
        ), !Task.isCancelled else { return }
        updateMomentTimeBounds(oldestAt: feed.oldestAt,
                               newestAt: feed.newestAt)
        let page = feed.moments.filter {
            !locallyDeletedMomentIds.contains($0.id)
        }
        guard !page.isEmpty else {
            hasMoreMoments = false
            return
        }
        momentPrefetchTask?.cancel()
        prefetchedMoments.removeAll(keepingCapacity: true)
        prefetchedHasMore = false
        loadingMore = false
        momentTotal = feed.total
        hasMoreMoments = feed.hasMore
        setMomentsWithoutAnimation(page)
        momentScrollRequest = MomentFeedScrollRequest(
            token: UUID(),
            momentID: page[0].id
        )
        scheduleMomentPrefetch()
    }

    private var nativeMomentActions: NativeMomentActions {
        NativeMomentActions(
            openComments: { moment in
                guard !isPendingLocalMoment(moment) else {
                    showMomentPublishing()
                    return
                }
                commentsSheet = canonicalMoment(moment)
            },
            openImage: { moment, index in
                guard !isPendingLocalMoment(moment) else {
                    showMomentPublishing()
                    return
                }
                let confirmed = canonicalMoment(moment)
                recordMomentFeedback("open", moment: confirmed)
                let paths = confirmed.images ?? []
                guard paths.indices.contains(index) else { return }
                viewerPaths = paths
                viewerIndex = index
                viewerMoment = confirmed
            },
            openVideo: { url in
                momentVideo = url
                if let moment = moments.first(where: {
                    MomentVideoResolver.url(for: $0.video ?? "") == url
                }) {
                    recordMomentFeedback("open", moment: moment)
                }
            },
            openAvatar: { cardUser = $0 },
            openLikes: { likes in
                likesSnapshot = likes
                showLikes = true
            },
            avatarPathFor: { app.contact(for: $0)?.avatarPath ?? "" },
            currentUser: { app.me },
            isFriend: { app.contact(for: $0) != nil },
            like: { moment, desired, completion in
                guard !isPendingLocalMoment(moment) else {
                    showMomentPublishing()
                    completion(Tr("正在发布，完成后即可操作"))
                    return
                }
                like(
                    canonicalMoment(moment),
                    desired: desired,
                    completion: completion
                )
            },
            more: { moment in
                guard !isPendingLocalMoment(moment) else {
                    showMomentPublishing()
                    return
                }
                actionMoment = canonicalMoment(moment)
            },
            allowsMore: !isPublicMomentFeed || feedScope == .nearby,
            nearbyLikeEffects: feedScope == .nearby && isPublicMomentFeed,
            islandTheme: isNearbyIslandFeed,
            currentCity: { momentCurrentCity },
            openAvatarImage: { path in
                avatarViewerPath = path
            }
        )
    }

    private func isPendingLocalMoment(_ moment: Moment) -> Bool {
        confirmedMomentReplacements[moment.id] == nil
            && moment.id.hasPrefix("local-moment-")
    }

    private func canonicalMoment(_ moment: Moment) -> Moment {
        guard let confirmedID = confirmedMomentReplacements[moment.id],
              let confirmed = moments.first(where: { $0.id == confirmedID })
                ?? locallyPostedMoments[confirmedID]
                ?? app.moments.first(where: { $0.id == confirmedID })
        else { return moment }
        return confirmed
    }

    private func showMomentPublishing() {
        app.show(Tr("正在发布，完成后即可操作"))
    }

    private var momentsPublishButton: some View {
        Button {
            openComposer()
        } label: {
            ZStack {
                NativeMediaGlassSurface(
                    shape: AnyShape(Circle()),
                    interactive: true,
                    showsEdge: true,
                    clear: true,
                    tint: solid
                        ? nil
                        : (momentsIsDark
                           ? Color.black.opacity(0.18)
                           : Color.white.opacity(0.12)),
                    liquid: true
                )
                Image(systemName: "camera.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(solid ? C.label : Color.white)
                    .shadow(
                        color: solid ? .clear : Color.black.opacity(0.38),
                        radius: 1.5,
                        x: 0,
                        y: 0.7
                    )
            }
            .frame(width: 38, height: 38)
            .overlay {
                Circle()
                    .stroke(
                        Color.white.opacity(
                            solid
                                ? (momentsIsDark ? 0.08 : 0)
                                : 0.24
                        ),
                        lineWidth: 0.6
                    )
            }
            .shadow(
                color: Color.black.opacity(
                    solid
                        ? (momentsIsDark ? 0.18 : 0.06)
                        : 0.18
                ),
                radius: solid ? 8 : 10,
                x: 0,
                y: solid ? 4 : 5
            )
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.94))
        .highPriorityGesture(
            LongPressGesture(minimumDuration: 0.45, maximumDistance: 26)
                .onEnded { _ in
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showVideoShoot = true
                }
        )
        .accessibilityLabel(Tr("发动态"))
    }

    private var momentStressStatus: String? {
        guard MomentStressFixture.isActive else { return nil }
        return "虚拟滚动 · \(MomentStressFixture.count)"
    }

    private var momentFooterText: String? {
        var rows: [String] = []
        if hasMoreMoments {
            rows.append(Tr("正在加载…"))
        } else if momentTotal > 0 {
            rows.append(Tr("没有更多了"))
        }
        if !mineOnly,
           !(feedUserId ?? "").isEmpty,
           (feedUserId ?? "") != (app.me?.id ?? ""),
           feedRange == "3d" || feedRange == "6m" {
            rows.append(feedRange == "3d"
                        ? Tr("朋友仅展示最近三天的朋友圈")
                        : Tr("朋友仅展示最近半年的朋友圈"))
        }
        return rows.isEmpty ? nil : rows.joined(separator: "\n")
    }

    private func momentsNavigationControls(
        landscape: Bool
    ) -> some View {
        ZStack {
            if isPublicMomentFeed {
                momentScopePicker
            } else {
                Text(Tr("生活圈"))
                    .font(pf(17, .medium))
                    .foregroundStyle(C.label.opacity(0.96))
                    .opacity(solid ? 1 : 0)
                    .allowsHitTesting(false)
            }

            HStack(spacing: 0) {

                if !(landscape && usesLandscapeRailBack) {
                    Button { dismiss() } label: {
                        FlexIcon(custom: IconOverrides.custom("nav.back"),
                                 size: 20, color: solid ? C.label : .white,
                                 symbol: "chevron.left", weight: .medium)
                            .frame(width: 40, height: 40)
                            .background {
                                NativeMediaGlassSurface(
                                    shape: AnyShape(Circle()),
                                    interactive: true,
                                    showsEdge: true,
                                    clear: true,
                                    tint: solid
                                        ? nil
                                        : Color.black.opacity(0.18),
                                    veilStrength: 0.16
                                )
                            }
                            .contentShape(Circle())
                    }
                    .buttonStyle(XDesignPressStyle(scale: 0.94))
                    .frame(width: 44, height: 44)
                }

                Spacer(minLength: 0)

                Button { toggleMomentNoticePeek() } label: {
                    MomentNoticeEyes(
                        state: momentNoticeState,
                        tint: momentNoticeAlertActive
                            ? momentsNoticeAccent
                            : (solid ? C.label : .white)
                    )
                    .frame(width: 38, height: 38)
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(Circle()),
                            interactive: true,
                            showsEdge: true,
                            clear: true,
                            tint: solid
                                ? nil
                                : Color.black.opacity(0.18),
                            veilStrength: 0.16
                        )
                    }
                    .contentShape(Circle())
                }
                .buttonStyle(XDesignPressStyle(scale: 0.94))
                .accessibilityLabel(Tr("生活圈互动"))
                .accessibilityValue(
                    momentNoticeAlertActive
                        ? "\(momentNoticeState.unreadCount) \(Tr("条未读"))"
                        : ""
                )
                .animation(
                    .easeOut(duration: 0.18),
                    value: momentNoticeAlertActive
                )

                momentsPublishButton
                    .padding(.trailing, 6)
                .contentShape(Rectangle())
            }
        }
        .frame(height: L.navH)
    }

    private var momentScopePicker: some View {
        HStack(spacing: 2) {
            ForEach([FeedScope.friends, .nearby], id: \.rawValue) { scope in
                let selected = feedScope == scope
                Button {
                    switchMomentScope(scope)
                } label: {
                    HStack(spacing: 4) {
                        if scope == .nearby {
                            Image(systemName: "location.fill")
                                .font(.system(size: 9.5, weight: .bold))
                        }
                        Text(scope == .friends ? Tr("朋友") : Tr("附近海边"))
                            .font(pf(12.5, .semibold))
                    }
                    .foregroundStyle(
                        selected
                            ? (solid ? C.label : Color.white)
                            : (solid
                                ? C.subLabel
                                : Color.white.opacity(0.66))
                    )
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background {
                        if selected {
                            NativeMediaGlassSurface(
                                shape: AnyShape(
                                    Capsule(style: .continuous)
                                ),
                                interactive: true,
                                showsEdge: true,
                                clear: true,
                                tint: Color(uiColor: .systemBlue)
                                    .opacity(
                                        scheme == .dark ? 0.20 : 0.12
                                    ),
                                veilStrength: 0.18
                            )
                        }
                    }
                    .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(XDesignPressStyle(scale: 0.95))
                .accessibilityLabel(
                    Text(scope == .friends ? Tr("朋友动态") : Tr("附近海边动态"))
                )
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(2)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    Capsule(style: .continuous)
                ),
                interactive: false,
                showsEdge: true,
                clear: true,
                tint: solid
                    ? nil
                    : Color.black.opacity(0.16),
                veilStrength: 0.18
            )
        }
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(
                    Color.white.opacity(
                        solid
                            ? (scheme == .dark ? 0.08 : 0.44)
                            : 0.18
                    ),
                    lineWidth: 0.55
                )
        }
        .shadow(
            color: Color.black.opacity(solid ? 0.04 : 0.18),
            radius: solid ? 3 : 7,
            y: 2
        )
    }

    private var nearbyFeedBanner: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.14))
                    .frame(width: 32, height: 32)
                switch nearbyFeedState {
                case .locating, .loading:
                    ProgressView()
                        .controlSize(.mini)
                        .tint(.white)
                case .ready:
                    Image(systemName: "location.fill")
                        .foregroundStyle(NearbyIslandPalette.gold(momentsIsDark))
                case .denied:
                    Image(systemName: "location.slash.fill")
                        .foregroundStyle(NearbyIslandPalette.gold(momentsIsDark))
                case .empty:
                    Image(systemName: "scope")
                        .foregroundStyle(Color.white.opacity(0.84))
                case .failed:
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(NearbyIslandPalette.coral(momentsIsDark))
                case .idle:
                    Image(systemName: "location")
                        .foregroundStyle(Color.white.opacity(0.78))
                }
            }
            .font(.system(size: 13, weight: .semibold))
            .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 1) {
                Text(Tr("真实定位 · 附近海边"))
                    .font(pf(11.3, .semibold))
                    .foregroundStyle(Color.white.opacity(0.94))
                    .lineLimit(1)
                Text(nearbyBannerText)
                    .font(pf(10.4, .medium))
                    .foregroundStyle(Color.white.opacity(0.72))
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            nearbyBannerAction
        }
        .padding(.leading, 10)
        .padding(.trailing, 8)
        .frame(height: 48)
        .background {
            ZStack {
                LinearGradient(
                    colors: [
                        NearbyIslandPalette.bannerTop(momentsIsDark),
                        NearbyIslandPalette.bannerBottom(momentsIsDark)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                NearbyIslandWavePattern(opacity: 0.12)
                LinearGradient(
                    colors: [
                        Color.white.opacity(momentsIsDark ? 0.10 : 0.18),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .center
                )
            }
            .clipShape(
                RoundedRectangle(cornerRadius: 19, style: .continuous)
            )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.40),
                            NearbyIslandPalette.gold(momentsIsDark).opacity(0.24),
                            Color.white.opacity(0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.7
                )
        }
        .shadow(
            color: Color.black.opacity(momentsIsDark ? 0.30 : 0.20),
            radius: 16,
            y: 7
        )
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    @ViewBuilder
    private var nearbyBannerAction: some View {
        switch nearbyFeedState {
        case .ready:
            Menu {
                ForEach([3.0, 8.0, 15.0, 25.0], id: \.self) { radius in
                    Button {
                        nearbyRadiusKm = radius
                        Task { await reload() }
                    } label: {
                        if radius == nearbyRadiusKm {
                            Label(
                                "\(Int(radius)) km",
                                systemImage: "checkmark"
                            )
                        } else {
                            Text("\(Int(radius)) km")
                        }
                    }
                }
            } label: {
                NearbyIslandRadiusPill(
                    radiusKm: nearbyRadiusKm,
                    dark: momentsIsDark,
                    compact: true,
                    showsChevron: true
                )
            }
            .accessibilityLabel(Tr("附近范围"))
        case .empty:
            Button {
                nearbyRadiusKm = min(30, nearbyRadiusKm * 2)
                Task { await reload() }
            } label: {
                Text(Tr("扩大范围"))
                    .font(pf(10.5, .semibold))
                    .foregroundStyle(Color(hex: 0xDDFBFF))
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(
                        Color.white.opacity(0.15),
                        in: Capsule(style: .continuous)
                    )
                    .overlay {
                        Capsule(style: .continuous)
                            .stroke(Color.white.opacity(0.24), lineWidth: 0.55)
                    }
            }
            .buttonStyle(.plain)
        case .denied:
            Button {
                if let url = URL(
                    string: UIApplication.openSettingsURLString
                ) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Text(Tr("去设置"))
                    .font(pf(10.5, .semibold))
                    .foregroundStyle(NearbyIslandPalette.gold(momentsIsDark))
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(
                        Color.white.opacity(0.14),
                        in: Capsule(style: .continuous)
                    )
                    .overlay {
                        Capsule(style: .continuous)
                            .stroke(Color.white.opacity(0.22), lineWidth: 0.55)
                    }
            }
            .buttonStyle(.plain)
        case .failed:
            Button {
                Task { await reload() }
            } label: {
                Text(Tr("重试"))
                    .font(pf(10.5, .semibold))
                    .foregroundStyle(Color(hex: 0xFFD3CE))
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(
                        Color.white.opacity(0.14),
                        in: Capsule(style: .continuous)
                    )
                    .overlay {
                        Capsule(style: .continuous)
                            .stroke(Color.white.opacity(0.22), lineWidth: 0.55)
                    }
            }
            .buttonStyle(.plain)
        default:
            EmptyView()
        }
    }

    private var nearbyBannerText: String {
        switch nearbyFeedState {
        case .idle, .locating:
            return Tr("正在获取真实位置")
        case .loading:
            return Tr("正在按距离与兴趣精排")
        case .ready:
            return Tr("距离 / 兴趣 / 互动 / 新鲜度")
        case .empty:
            return Tr("\(Int(nearbyRadiusKm)) km 内暂无公开动态")
        case .denied:
            return Tr("未开启定位权限")
        case .failed:
            return Tr("定位失败，请重试")
        }
    }

    private var nearbyFeedStateView: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                nearbyStateLead
                Spacer(minLength: 4)
                nearbyStateAction
            }
            VStack(spacing: 10) {
                nearbyStateLead
                nearbyStateAction
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: 360)
        .background {
            ZStack {
                LinearGradient(
                    colors: [
                        NearbyIslandPalette.cardTop(momentsIsDark),
                        NearbyIslandPalette.cardBottom(momentsIsDark)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                NearbyIslandWavePattern(opacity: 0.10)
                LinearGradient(
                    colors: [
                        Color.white.opacity(momentsIsDark ? 0.10 : 0.18),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .center
                )
            }
            .clipShape(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.42),
                            NearbyIslandPalette.gold(momentsIsDark)
                                .opacity(0.22),
                            Color.white.opacity(0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.65
                )
        }
        .shadow(
            color: Color.black.opacity(momentsIsDark ? 0.30 : 0.18),
            radius: 15,
            y: 7
        )
    }

    private var nearbyStateLead: some View {
        HStack(spacing: 11) {
            NearbyIslandMedallion(
                dark: momentsIsDark,
                symbol: nearbyStateSymbol,
                tint: nearbyStateTint,
                loading: nearbyFeedState == .locating
                    || nearbyFeedState == .loading,
                size: 50
            )
            VStack(alignment: .leading, spacing: 2) {
                Text(nearbyStateTitle)
                    .font(pf(15, .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(nearbyStateDetail)
                    .font(pf(11.5, .medium))
                    .foregroundStyle(Color.white.opacity(0.74))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .layoutPriority(1)
    }

    @ViewBuilder
    private var nearbyStateAction: some View {
        if nearbyFeedState == .denied {
            nearbyIslandActionButton(Tr("去设置")) {
                if let url = URL(
                    string: UIApplication.openSettingsURLString
                ) {
                    UIApplication.shared.open(url)
                }
            }
        } else if nearbyFeedState == .failed {
            nearbyIslandActionButton(Tr("重试")) {
                Task { await reload() }
            }
        } else if nearbyFeedState == .empty {
            nearbyIslandActionButton(Tr("扩大")) {
                nearbyRadiusKm = min(30, nearbyRadiusKm * 2)
                Task { await reload() }
            }
        }
    }

    private func nearbyIslandActionButton(
        _ title: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Text(title)
                    .font(pf(12.5, .semibold))
                Image(systemName: "arrow.right")
                    .font(.system(size: 11, weight: .bold))
            }
            .foregroundStyle(Color(hex: 0x073746))
            .padding(.horizontal, 13)
            .frame(height: 36)
            .background(
                LinearGradient(
                    colors: [
                        Color(hex: 0xFFF4D4),
                        Color(hex: 0xD5F5EF)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: Capsule(style: .continuous)
            )
            .overlay {
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.72), lineWidth: 0.7)
            }
            .shadow(color: Color.black.opacity(0.16), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
    }

    private var nearbyStateSymbol: String {
        switch nearbyFeedState {
        case .locating, .loading:
            return "location.fill"
        case .denied:
            return "location.slash.fill"
        case .failed:
            return "exclamationmark.triangle.fill"
        case .empty:
            return "scope"
        case .ready:
            return "location.north.fill"
        case .idle:
            return "location"
        }
    }

    private var nearbyStateTint: Color {
        switch nearbyFeedState {
        case .denied, .ready:
            return NearbyIslandPalette.gold(momentsIsDark)
        case .failed:
            return NearbyIslandPalette.coral(momentsIsDark)
        default:
            return Color.white.opacity(0.92)
        }
    }

    private var nearbyStateTitle: String {
        switch nearbyFeedState {
        case .locating, .loading:
            return Tr("正在寻找附近海边")
        case .denied:
            return Tr("需要定位权限")
        case .failed:
            return Tr("暂时无法定位")
        case .empty:
            return Tr("附近海边还没有公开动态")
        default:
            return Tr("附近海边")
        }
    }

    private var nearbyStateDetail: String {
        switch nearbyFeedState {
        case .locating, .loading:
            return Tr("获取位置后按距离、兴趣、共同好友和互动质量排序")
        case .denied:
            return Tr("只有获得当前定位，才会展示真实范围内的生活圈")
        case .failed:
            return Tr("请确认系统定位服务和网络正常后重试")
        case .empty:
            return Tr("只展示开启附近海边且公开的生活圈，不会用随机内容冒充真实动态。")
        default:
            return ""
        }
    }

    private func navBar(landscape: Bool) -> some View {
        VStack(spacing: 0) {
            momentsNavigationControls(landscape: landscape)
                .padding(.leading, L.safeLeft)
                .padding(.trailing, L.safeRight)

            MomentTimeCompass(
                marks: momentTimeMarks,
                selectedKey: visibleMomentDayKey ?? momentTimeMarks.first?.id,
                dark: momentsIsDark,
                onSelect: selectMomentTime,
                onOpenCalendar: openMomentCalendar
            )
            .padding(
                .leading,
                L.safeLeft
            )
            .padding(.trailing, L.safeRight)
            .frame(height: solid ? MomentTimeCompass.height : 0)
            .clipped()
            .opacity(solid && !momentTimeMarks.isEmpty ? 1 : 0)
            .allowsHitTesting(solid && !momentTimeMarks.isEmpty)
        }
        .frame(maxWidth: .infinity)
        .background {
            if !landscape {
                ScrollActiveGlassMask(
                    base: momentsBackground,
                    active: solid
                )
                .opacity(
                    solid ? 1 : 0
                )
                .ignoresSafeArea(edges: .top)
            }
        }
        .animation(.easeOut(duration: 0.18), value: solid)
        .opacity(
            landscape && momentsScrollActive
                ? 0
                : 1
        )
        .zIndex(25)
        .allowsHitTesting(
            !(landscape && momentsScrollActive)
        )
        .animation(
            reduceMotion
                ? nil
                : .easeOut(duration: 0.18),
            value: momentsScrollActive
        )
    }

    private func openPhoto(_ path: String, in moment: Moment) {
        guard Date() >= tapLockUntil else { return }
        let paths = moment.images ?? []
        guard let index = paths.firstIndex(of: path) else { return }
        viewerPaths = paths
        viewerIndex = index
        viewerMoment = moment
    }

    private func openNotice(_ n: MomentNotice) {
        let mid = n.momentId ?? ""
        guard !mid.isEmpty else { return }
        if let hit = moments.first(where: { $0.id == mid }) { openMoment(hit); return }
        Task {
            await pollNewMoments()
            if let hit = moments.first(where: { $0.id == mid }) {
                openMoment(hit)
            } else if let fetched = await API.shared.moment(id: mid) {
                openMoment(fetched)
            } else {
                app.show(Tr("那条动态在更下面的记录里，往下翻就能看到"))
            }
        }
    }

    private func toggleMomentNoticePeek() {
        SystemHaptics.selection()
        if showMomentNoticePeek {
            closeMomentNoticePeek()
            return
        }
        withAnimation(.easeOut(duration: 0.18)) {
            showMomentNoticePeek = true
        }
        loadMomentNoticePeek()
    }

    private func closeMomentNoticePeek() {
        momentNoticePeekTask?.cancel()
        momentNoticePeekTask = nil
        momentNoticePeekLoading = false
        withAnimation(.easeOut(duration: 0.14)) {
            showMomentNoticePeek = false
        }
    }

    private var momentNoticePeekItems: [MomentNotice] {
        MomentNotice.recentPeekItems(
            MomentNotice.visible(
                app.momentNotices,
                clearedAt: momentNoticesClearedAt
            )
        )
    }

    private func loadMomentNoticePeek() {
        momentNoticePeekTask?.cancel()
        let generation = UUID()
        momentNoticePeekGeneration = generation
        momentNoticePeekLoading = true
        momentNoticePeekTask = Task { @MainActor in
            _ = await app.refreshMomentNotices()
            guard !Task.isCancelled,
                  generation == momentNoticePeekGeneration,
                  showMomentNoticePeek else { return }
            momentNoticePeekLoading = false
            momentNoticePeekTask = nil
        }
    }

    private func openMomentNoticeFromPeek(_ notice: MomentNotice) {
        closeMomentNoticePeek()
        guard notice.deleted != true else {
            app.show(Tr("这条动态已经删除了"))
            return
        }
        acknowledgeMomentNotices(app)
        openNotice(notice)
    }

    private func showAllMomentNotices() {
        closeMomentNoticePeek()
        acknowledgeMomentNotices(app)
        showNoticeList = true
    }

    private var momentsNoticeAccent: Color {
        Color.dyn(0x7050C7, 0xB99CFF)
    }

    private var momentNoticeState: MomentNoticePresentationState {
        momentNoticePresentationState(
            app,
            clearedAt: momentNoticesClearedAt
        )
    }

    private var momentNoticeAlertActive: Bool {
        momentNoticeState.isUnread
    }

    private func closeMomentReader() {
        viewerIndex = nil
        viewerMoment = nil
        tapLockUntil = Date().addingTimeInterval(0.6)
    }

    private func openMoment(_ m: Moment) {
        recordMomentFeedback("open", moment: m)
        if let paths = m.images, !paths.isEmpty {
            viewerPaths = paths
            viewerIndex = 0
            viewerMoment = m
            return
        }
        if let v = m.video, !v.isEmpty {
            if let url = MomentVideoResolver.url(for: v) {
                momentVideo = url
                return
            }
        }
        app.show(m.content ?? "")
    }

    private var publishSheet: some View {
        VStack(spacing: 0) {
            publishSheetHeader

            if !publishError.isEmpty {
                publishErrorBanner
                    .frame(maxWidth: 620)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {

                    if uploading {
                        publishProgressCard
                    }

                    composerWritingCard

                    composerMediaSection

                    composerSettingsGroup
                }
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 34)
            }
            .scrollDismissesKeyboard(.interactively)
        }

        .background(composerCanvas.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .interactiveDismissDisabled(uploading)
        .swipeBack {
            nearbyLocationTask?.cancel()
            composerNearbyLocator.stop()
            posting = false
        }
        .onDisappear {
            nearbyLocationTask?.cancel()
            composerNearbyLocator.stop()
        }
        .hidesTabBar()

            .sheet(isPresented: $showMomentAlbum, onDismiss: { showMomentAlbum = false }) {
                MomentPicker(limit: max(1, 9 - picked.count)) { r in
                    switch r {
                    case .images(let imgs):
                        let room = 9 - picked.count
                        if imgs.count > room { app.show("最多 9 张图，还能再加 \(room) 张") }
                        picked.append(contentsOf: imgs.prefix(max(0, room)))
                    case .video(let url):
                        Task { await prepareVideo(url) }
                    }
                }
            }
            .sheet(isPresented: $showPick) { friendPickSheet }
            .sheet(isPresented: $showLocation) {
                PlacePickerSheet(text: $draftLocation)
            }

            .sheet(isPresented: $showCamera) {
                CameraPicker(onPick: { image in
                    picked = [image]
                }, onVideo: { url in
                    Task { await prepareVideo(url) }
                })
            }

            .alert(Tr("不保留这次编辑？"), isPresented: $confirmDiscard) {
                Button(Tr("继续编辑"), role: .cancel) { }
                Button(Tr("不保留"), role: .destructive) { resetComposer() }
            }
    }

    private var publishSheetHeader: some View {
        ZStack {
            HStack(spacing: 12) {
                Button {
                    closeComposer()
                } label: {
                    Text(Tr("取消"))
                        .font(pfStyled(size: 16.5, weight: .regular))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                        .frame(minWidth: 56, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(SystemComposerPressStyle())

                Spacer(minLength: 8)

                Button {
                    publish()
                } label: {
                    HStack(spacing: 5) {
                        if uploading {
                            ProgressView()
                                .controlSize(.mini)
                                .tint(Color.black.opacity(0.72))
                        }
                        Text(uploading ? Tr("发动态中…") : Tr("发动态"))
                    }
                    .font(pfStyled(size: 15.5, weight: .semibold))
                    .lineLimit(1)
                    .foregroundStyle(
                        canPublish || uploading
                            ? Color.black.opacity(0.88)
                            : C.subLabel.opacity(0.62)
                    )
                    .padding(.horizontal, 14)
                    .frame(minWidth: 76, minHeight: 34)
                    .background(
                        canPublish
                            ? Color(hex: 0xFFD60A)
                            : (uploading
                                ? Color(hex: 0xFFD60A).opacity(0.58)
                                : Color.clear),
                        in: Capsule(style: .continuous)
                    )
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(SystemComposerPressStyle())
                .disabled(!canPublish)
            }

            Text(Tr("生活圈"))
                .font(pfStyled(size: 15.5, weight: .semibold))
                .foregroundStyle(C.label.opacity(0.86))
                .lineLimit(1)
                .allowsHitTesting(false)
        }
        .padding(.horizontal, 16)
        .frame(height: max(44, L.navH))
        .background {
            ZStack {
                NativeGlassHeaderMaterial(forcedDark: scheme == .dark)
                composerSurface
                    .opacity(scheme == .dark ? 0.76 : 0.84)
            }
            .ignoresSafeArea(edges: .top)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(composerRule.opacity(0.72))
                .frame(height: 0.5)
        }
    }

    private var publishErrorBanner: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(C.red)
                .frame(width: 30, height: 30)
                .background(C.red.opacity(0.10), in: Circle())
            Text(publishError)
                .font(pf(13.5))
                .foregroundColor(C.label)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 5)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            Color.dyn(0xFFF5F5, 0x241719),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(C.red.opacity(0.12), lineWidth: 0.5)
        }
    }

    private var publishProgressCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "arrow.up.circle.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color(hex: 0xFFD60A))
                .frame(width: 30, height: 30)
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Text(publishStatus.isEmpty ? Tr("正在发布动态…") : publishStatus)
                        .font(pf(12.5, .medium))
                        .foregroundColor(C.label)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Text("\(Int(min(1, max(0, publishProgress)) * 100))%")
                        .font(pf(12, .semibold))
                        .foregroundColor(C.subLabel)
                        .monospacedDigit()
                }
                ProgressView(value: publishProgress)
                    .progressViewStyle(.linear)
                    .tint(Color(hex: 0xFFD60A))
            }
        }
        .padding(14)
        .background(
            composerSurface,
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(composerRule.opacity(0.55), lineWidth: 0.5)
        }
    }

    private var composerWritingCard: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                if draft.isEmpty {
                    Text(Tr("这一刻的想法…"))
                        .font(pf(17))
                        .foregroundColor(C.subLabel.opacity(0.86))
                        .padding(.top, 15)
                        .padding(.leading, 18)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $draft)
                    .font(pf(17))
                    .lineSpacing(4)
                    .frame(minHeight: 104)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
            }

            if !draftMomentTags.isEmpty {
                HairLine(inset: 16)
                momentTagPreview
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(
                        Color.primary.opacity(scheme == .dark ? 0.028 : 0.018)
                    )
                    .transition(.opacity)
            }

            HairLine(inset: 16)
            composerAssistBar
        }
        .background(
            composerSurface,
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(composerRule.opacity(0.55), lineWidth: 0.5)
        }
    }

    private var composerAssistBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Color(hex: 0x07C160))
                .frame(width: 26, height: 26)
                .background(
                    Color(hex: 0x07C160).opacity(scheme == .dark ? 0.16 : 0.09),
                    in: Circle()
                )
            if !aiWriterHint.isEmpty {
                Text(aiWriterHint)
                    .font(pf(11.5))
                    .foregroundColor(C.subLabel)
                    .lineLimit(1)
                if aiPreviousDraft != nil {
                    Button {
                        guard let previous = aiPreviousDraft else { return }
                        draft = previous
                        aiPreviousDraft = nil
                        aiWriterHint = ""
                    } label: {
                        Text(Tr("撤销"))
                            .font(pf(11.5, .medium))
                            .foregroundColor(Color(hex: 0x07C160))
                            .padding(.horizontal, 7)
                            .frame(height: 24)
                            .background(
                                Color(hex: 0x07C160).opacity(
                                    scheme == .dark ? 0.15 : 0.08
                                ),
                                in: Capsule(style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer(minLength: 0)
            Button {
                writeMomentDraft()
            } label: {
                HStack(spacing: 5) {
                    if aiWriting {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(Color(hex: 0x07C160))
                    } else {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11.5, weight: .semibold))
                    }
                    Text(aiWriting
                         ? Tr("正在帮你想…")
                         : draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? Tr("AI 帮写")
                            : Tr("AI 润色"))
                        .font(pf(12.5, .medium))
                }
                .foregroundColor(Color(hex: 0x07C160))
                .padding(.horizontal, 11)
                .frame(height: 32)
                .background {
                    Capsule(style: .continuous)
                        .fill(
                            Color(hex: 0x07C160).opacity(
                                scheme == .dark ? 0.16 : 0.09
                            )
                        )
                }
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(
                            Color(hex: 0x07C160).opacity(0.13),
                            lineWidth: 0.55
                        )
                }
                .contentShape(Capsule(style: .continuous))
            }
            .buttonStyle(SystemComposerPressStyle())
            .disabled(aiWriting || uploading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private var composerMediaSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(C.subLabel)
                    .frame(width: 18, height: 24)
                Text(Tr("图片"))
                    .font(pf(13.5, .semibold))
                    .foregroundStyle(C.label)
                Text("·")
                    .font(pf(13.5, .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.48))
                Text(Tr("视频"))
                    .font(pf(13.5, .semibold))
                    .foregroundStyle(C.label)
                Spacer(minLength: 8)
                Text("\(picked.count + (pickedVideo == nil ? 0 : 1))/9")
                    .font(pf(11.5, .medium))
                    .foregroundStyle(C.subLabel)
                    .monospacedDigit()
            }

            composerGrid
        }
        .padding(12)
        .background(
            composerSurface,
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(composerRule.opacity(0.55), lineWidth: 0.5)
        }
    }

    private var composerSettingsGroup: some View {
        VStack(spacing: 0) {
            composerRow(
                icon: "location",
                title: Tr("所在位置"),
                value: draftLocation.isEmpty ? Tr("不显示位置") : draftLocation
            ) {
                showLocation = true
            }
            HairLine(inset: 52)
            nearbyComposerRow
            HairLine(inset: 52)
            composerRow(
                icon: visibilitySymbol,
                title: Tr("谁可以看"),
                value: visibilityName
            ) {
                withAnimation(.easeOut(duration: 0.18)) {
                    showVisibility.toggle()
                }
            }
            if showVisibility {
                visibilityInlineOptions
                    .transition(.opacity.combined(
                        with: .move(edge: .top)
                    ))
            }
            HairLine(inset: 52)
            composerRow(
                icon: "at",
                title: Tr("提醒谁看"),
                value: remindIds.isEmpty ? "" : "\(remindIds.count) 个人"
            ) {
                pickMode = "at"
                showPick = true
            }
        }
        .background(
            composerSurface,
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(composerRule.opacity(0.55), lineWidth: 0.5)
        }
    }

    private var canPublish: Bool {
        !uploading
            && !nearbyLocating
            && (!nearbyVisible
                || (nearbyPublishLat != nil && nearbyPublishLng != nil))
            && (!draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || !picked.isEmpty || pickedVideo != nil)
    }

    private var draftMomentTags: [String] {
        MomentTagPolicy.labels(in: draft)
    }

    private var momentTagPreview: some View {
        let tags = Array(draftMomentTags.prefix(8))
        return VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Text(Tr("话题预览"))
                    .font(pfStyled(size: 11.5, weight: .semibold))
                    .foregroundStyle(C.subLabel)
                Text(Tr("发布后显示为星墨色"))
                    .font(pfStyled(size: 10.5, weight: .regular))
                    .foregroundStyle(C.time.opacity(0.84))
                Spacer(minLength: 0)
                Text("\(draftMomentTags.count)")
                    .font(pfStyled(size: 10.5, weight: .medium))
                    .foregroundStyle(C.time.opacity(0.64))
                    .monospacedDigit()
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(tags, id: \.self) { tag in
                        let color = MomentTagStyle.color(for: tag)
                        Text(tag)
                            .font(pfStyled(size: 12.5, weight: .medium))
                            .foregroundStyle(color)
                            .padding(.horizontal, 9)
                            .frame(height: 26)
                            .background(
                                color.opacity(scheme == .dark ? 0.14 : 0.07),
                                in: Capsule(style: .continuous)
                            )
                            .overlay {
                                Capsule(style: .continuous)
                                    .strokeBorder(
                                        color.opacity(scheme == .dark ? 0.24 : 0.13),
                                        lineWidth: 0.6
                                    )
                            }
                    }
                    if draftMomentTags.count > tags.count {
                        Text("+\(draftMomentTags.count - tags.count)")
                            .font(pfStyled(size: 11.5, weight: .medium))
                            .foregroundStyle(C.subLabel)
                            .frame(height: 26)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            Tr("识别到话题") + " \(draftMomentTags.count)"
        )
    }

    private var composerCanvas: Color {
        Color.dyn(0xF4F4F7, 0x09090B)
    }

    private var composerSurface: Color {
        Color.dyn(0xFFFFFF, 0x111111)
    }

    private var composerRule: Color {
        Color.dyn(0xE2E2E7, 0x2A2A2A)
    }

    private var composerGrid: some View {
        let gap: CGFloat = 6
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: gap), count: 3),
                         alignment: .leading, spacing: gap) {

            if pickedVideo != nil {
                ZStack(alignment: .topTrailing) {
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            ZStack {
                                if let c = videoCover {
                                    Image(uiImage: c)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    C.searchBg
                                }
                                Color.black.opacity(
                                    videoProgress > 0.01 ? 0.42 : 0.20
                                )
                                VStack(spacing: 6) {
                                    if videoProgress > 0.01 {
                                        ZStack {
                                            Circle()
                                                .stroke(
                                                    Color.white.opacity(0.30),
                                                    lineWidth: 3.5
                                                )
                                                .frame(width: 46, height: 46)
                                            Circle()
                                                .trim(
                                                    from: 0,
                                                    to: max(
                                                        0.04,
                                                        min(1, videoProgress)
                                                    )
                                                )
                                                .stroke(
                                                    Color.white,
                                                    style: StrokeStyle(
                                                        lineWidth: 3.5,
                                                        lineCap: .round
                                                    )
                                                )
                                                .rotationEffect(.degrees(-90))
                                                .frame(width: 46, height: 46)
                                            Text(
                                                "\(Int(min(1, videoProgress) * 100))%"
                                            )
                                            .font(
                                                pfStyled(
                                                    size: 12,
                                                    weight: .semibold
                                                )
                                            )
                                            .foregroundColor(.white)
                                            .monospacedDigit()
                                        }
                                    } else {
                                        Image(systemName: "play.circle.fill")
                                            .font(.system(size: 30))
                                            .foregroundColor(.white.opacity(0.95))
                                    }
                                }
                                if videoSeconds > 0, videoProgress <= 0.01 {
                                    VStack {
                                        Spacer()
                                        HStack {
                                            Text(
                                                String(
                                                    format: "%02d:%02d",
                                                    videoSeconds / 60,
                                                    videoSeconds % 60
                                                )
                                            )
                                            .font(
                                                pfStyled(
                                                    size: 10.5,
                                                    weight: .semibold
                                                )
                                            )
                                            .foregroundColor(.white)
                                            .monospacedDigit()
                                            .padding(.horizontal, 6)
                                            .frame(height: 20)
                                            .background(
                                                Color.black.opacity(0.38),
                                                in: Capsule(style: .continuous)
                                            )
                                            Spacer()
                                        }
                                        .padding(7)
                                    }
                                }
                            }
                        }
                        .clipped()
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 10,
                                style: .continuous
                            )
                        )
                        .overlay {
                            RoundedRectangle(
                                cornerRadius: 10,
                                style: .continuous
                            )
                            .strokeBorder(
                                Color.white.opacity(
                                    scheme == .dark ? 0.08 : 0.26
                                ),
                                lineWidth: 0.5
                            )
                        }
                    if !uploading {
                        Button {
                            pickedVideo = nil
                            videoCover = nil
                            videoSeconds = 0
                            videoWH = nil
                            videoProgress = 0
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 22, height: 22)
                                .background(
                                    Color.black.opacity(0.56),
                                    in: Circle()
                                )
                                .frame(width: 32, height: 32)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .padding(2)
                        .accessibilityLabel(Tr("删除"))
                    }
                }
            }
            ForEach(picked.indices, id: \.self) { i in
                ZStack(alignment: .topTrailing) {
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            Image(uiImage: picked[i])
                                .resizable()
                                .scaledToFill()
                        }
                        .clipped()
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 10,
                                style: .continuous
                            )
                        )
                        .overlay {
                            RoundedRectangle(
                                cornerRadius: 10,
                                style: .continuous
                            )
                            .strokeBorder(
                                Color.white.opacity(
                                    scheme == .dark ? 0.08 : 0.26
                                ),
                                lineWidth: 0.5
                            )
                        }
                        .contentShape(Rectangle())
                        .onDrag {
                            dragIndex = i
                            return NSItemProvider(object: String(i) as NSString)
                        }
                        .onDrop(of: [UTType.text],
                                delegate: MomentGridDrop(index: i, items: $picked, dragIndex: $dragIndex))
                    Button {
                        picked.remove(at: i)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 22, height: 22)
                            .background(
                                Color.black.opacity(0.56),
                                in: Circle()
                            )
                            .frame(width: 32, height: 32)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(2)
                    .accessibilityLabel(Tr("删除"))
                }
            }
            if picked.count < 9 && pickedVideo == nil {
                Color.clear
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        ZStack {
                            RoundedRectangle(
                                cornerRadius: 10,
                                style: .continuous
                            )
                            .fill(C.searchBg)
                            RoundedRectangle(
                                cornerRadius: 10,
                                style: .continuous
                            )
                            .strokeBorder(
                                C.subLabel.opacity(
                                    scheme == .dark ? 0.16 : 0.13
                                ),
                                lineWidth: 0.5
                            )
                            VStack(spacing: 7) {
                                Image(systemName: "plus")
                                    .font(
                                        .system(
                                            size: 19,
                                            weight: .regular
                                        )
                                    )
                                    .foregroundColor(C.subLabel)
                                Text(Tr("添加"))
                                    .font(pf(11, .medium))
                                    .foregroundStyle(C.subLabel)
                            }
                        }
                    }
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 10,
                            style: .continuous
                        )
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        UISelectionFeedbackGenerator().selectionChanged()
                        showMomentAlbum = true
                    }
                    .onLongPressGesture(
                        minimumDuration: 0.45,
                        maximumDistance: 26
                    ) {
                        UIImpactFeedbackGenerator(style: .light)
                            .impactOccurred()
                        showCamera = true
                    }
                    .accessibilityLabel(Tr("添加"))
            }
        }
    }

    private var nearbyComposerRow: some View {
        Toggle(isOn: Binding(
            get: { nearbyVisible },
            set: { setNearbyVisibility($0) }
        )) {
            HStack(spacing: 10) {
                composerRowBadge(
                    icon: nearbyVisible ? "location.fill" : "location"
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr("附近"))
                        .font(pf(16))
                        .foregroundColor(C.label)
                    Text(
                        nearbyLocating
                            ? Tr("正在确认当前位置…")
                            : nearbyVisible
                                ? Tr("已开启，附近的人会在附近海边看到")
                                : Tr("开启后，附近的人才能在附近海边看到")
                    )
                    .font(pf(11.5))
                    .foregroundColor(C.subLabel)
                    .lineLimit(2)
                }
                Spacer(minLength: 8)
            }
        }
        .toggleStyle(SwitchToggleStyle(tint: C.green))
        .disabled(nearbyLocating || uploading)
        .padding(.horizontal, 14)
        .frame(minHeight: 62)
        .accessibilityLabel(Tr("附近"))
        .accessibilityValue(nearbyVisible ? Tr("已开启") : Tr("未开启"))
    }

    private func composerRowBadge(icon: String) -> some View {
        Image(systemName: icon)
            .font(.system(size: 14.5, weight: .regular))
            .foregroundStyle(C.label.opacity(0.86))
            .frame(width: 28, height: 28)
            .background(
                Color.primary.opacity(scheme == .dark ? 0.055 : 0.045),
                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
    }

    private func composerRow(icon: String,
                             title: String,
                             value: String,
                             tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack(spacing: 10) {
                composerRowBadge(icon: icon)
                Text(title).font(pf(16)).foregroundColor(C.label)
                Spacer(minLength: 8)
                if !value.isEmpty {
                    Text(value)
                        .font(pf(14.5))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
                Chevron(size: 9, line: 1.6)
            }
            .padding(.horizontal, 14)
            .frame(height: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var visibilityInlineOptions: some View {
        VStack(spacing: 0) {
            visibilityOption(
                "public",
                title: Tr("公开"),
                subtitle: Tr("所有好友可见")
            )
            visibilityOption(
                "private",
                title: Tr("私密"),
                subtitle: Tr("仅自己可见")
            )
            visibilityOption(
                "partial",
                title: Tr("部分可见"),
                subtitle: Tr("选择可以看这条动态的人")
            )
            visibilityOption(
                "exclude",
                title: Tr("不给谁看"),
                subtitle: Tr("选择看不到这条动态的人")
            )
        }
        .background(Color.dyn(0xF7F7FA, 0x181818))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(composerRule)
                .frame(height: 0.5)
        }
    }

    private func visibilityOption(_ key: String,
                                  title: String,
                                  subtitle: String) -> some View {
        Button {
            visibility = key
            if key != "public", nearbyVisible {
                setNearbyVisibility(false)
            }
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(.easeOut(duration: 0.16)) {
                showVisibility = false
            }
            if key == "partial" || key == "exclude" {
                pickMode = key
                showPick = true
            }
        } label: {
            HStack(spacing: 11) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(pf(15.5, .medium))
                        .foregroundColor(C.label)
                    Text(subtitle)
                        .font(pf(12))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 10)
                Image(systemName: visibility == key
                      ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(
                        visibility == key
                            ? Color(hex: 0xFFD60A)
                            : C.subLabel.opacity(0.34)
                    )
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func writeMomentDraft() {
        guard !aiWriting, !uploading else { return }
        let current = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let imageCount = picked.count
        let hasVideo = pickedVideo != nil
        let location = draftLocation
        aiWriting = true
        aiWriterHint = ""
        aiPreviousDraft = nil
        Task {
            do {
                let generated = try await API.shared.writeMoment(
                    draft: current,
                    imageCount: imageCount,
                    hasVideo: hasVideo,
                    location: location
                )
                let clean = generated.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !clean.isEmpty else { throw APIError.message("AI 这次没写出来，再试一下") }
                await MainActor.run {
                    aiPreviousDraft = draft
                    draft = clean
                    aiWriterHint = current.isEmpty ? Tr("已起稿，可直接修改") : Tr("已润色，可直接修改")
                    aiWriting = false
                }
            } catch {
                let message = (error as? APIError)?.errorDescription ?? "AI 帮写暂时不可用"
                await MainActor.run {
                    aiWriting = false
                    if current.isEmpty {
                        aiPreviousDraft = draft
                        draft = localMomentDraft(
                            imageCount: imageCount,
                            hasVideo: hasVideo,
                            location: location
                        )
                        aiWriterHint = Tr("已生成可编辑草稿")
                        app.show(Tr("AI 暂时不可用，已放入草稿"))
                    } else {
                        aiWriterHint = ""
                        app.show(message)
                    }
                }
            }
        }
    }

    private func localMomentDraft(imageCount: Int,
                                  hasVideo: Bool,
                                  location: String) -> String {
        if hasVideo {
            return Tr("有些瞬间不用多说，镜头已经替我把这一刻留住了。")
        }
        if !location.isEmpty {
            return Tr("在") + location + Tr("，把今天这一刻轻轻记下来。")
        }
        if imageCount > 0 {
            return Tr("把今天的光影收进相册，也收进心里。")
        }
        return Tr("把这一刻留下来，等以后再慢慢想起。")
    }

    private var visibilityName: String {
        switch visibility {
        case "private": return Tr("仅自己")
        case "partial": return Tr("部分可见")
        case "exclude": return Tr("不给谁看")
        default: return Tr("公开")
        }
    }

    private var visibilitySymbol: String {
        switch visibility {
        case "private", "exclude":
            return "eye.slash"
        default:
            return "eye"
        }
    }

    private func setNearbyVisibility(_ enabled: Bool) {
        nearbyLocationTask?.cancel()
        nearbyLocationTask = nil
        composerNearbyLocator.stop()
        guard enabled else {
            nearbyVisible = false
            nearbyLocating = false
            nearbyPublishLat = nil
            nearbyPublishLng = nil
            return
        }
        if visibility != "public" {
            visibility = "public"
            app.show(Tr("附近动态会按公开范围展示"))
        }
        nearbyVisible = true
        nearbyLocating = true
        nearbyPublishLat = nil
        nearbyPublishLng = nil
        composerNearbyLocator.start()
        nearbyLocationTask = Task { @MainActor in
            for _ in 0..<36 {
                if Task.isCancelled || !nearbyVisible { return }
                if let lat = composerNearbyLocator.lat,
                   let lng = composerNearbyLocator.lng {
                    nearbyPublishLat = lat
                    nearbyPublishLng = lng
                    nearbyLocating = false
                    composerNearbyLocator.stop()
                    return
                }
                if composerNearbyLocator.denied { break }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            guard !Task.isCancelled, nearbyVisible else { return }
            let denied = composerNearbyLocator.denied
            nearbyVisible = false
            nearbyLocating = false
            nearbyPublishLat = nil
            nearbyPublishLng = nil
            composerNearbyLocator.stop()
            app.show(
                denied
                    ? Tr("未开启定位权限，未发布到附近")
                    : Tr("暂时没有拿到位置，未开启附近")
            )
        }
    }

    private var friendPickSheet: some View {
        NavigationStack {
            List {
                ForEach(app.contacts) { u in
                    Button {
                        if pickMode == "at" {
                            if remindIds.contains(u.id) { remindIds.remove(u.id) } else { remindIds.insert(u.id) }
                        } else if pickMode == "partial" {
                            if visibleTo.contains(u.id) { visibleTo.remove(u.id) } else { visibleTo.insert(u.id) }
                        } else {
                            if hiddenFrom.contains(u.id) { hiddenFrom.remove(u.id) } else { hiddenFrom.insert(u.id) }
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Avatar(path: u.avatarPath, size: 38, radius: 6)
                            Text(u.name).font(pf(16)).foregroundColor(C.label)
                            Spacer()
                            let on = pickMode == "at" ? remindIds.contains(u.id)
                                : (pickMode == "partial" ? visibleTo.contains(u.id) : hiddenFrom.contains(u.id))
                            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(on ? C.green : C.subLabel)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle(pickMode == "at" ? "提醒谁看"
                             : (pickMode == "partial" ? "选择可见的好友" : "选择不看的好友"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button(Tr("好了")) { showPick = false } } }
        }
    }

    private func startPullRefresh() {
        pulling = true
        Task { @MainActor in
            let finished = await withPullTimeout(seconds: 6) {
                if self.coverEditable,
                   let fresh = try? await API.shared.me() {
                    self.app.me = fresh
                }
                await self.reload()
            }
            if !finished {
                CrashCatcher.note("朋友圈", "下拉刷新的网络请求超 6 秒，先结束刷新状态")
            }
            pullY = 0
            pulling = false
            momentCoverPlaybackRevision &+= 1
        }
    }

    private func withPullTimeout(seconds: Double,
                                 _ work: @escaping @MainActor () async -> Void) async -> Bool {
        await withTaskGroup(of: Bool.self) { group in
            group.addTask { await work(); return true }
            group.addTask {
                try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                return false
            }
            let first = await group.next() ?? false
            group.cancelAll()
            return first
        }
    }

    private func switchMomentScope(_ scope: FeedScope) {
        UISelectionFeedbackGenerator().selectionChanged()
        guard feedScope != scope else {
            if scope == .nearby {
                Task { await reload() }
            }
            return
        }
        let entersNearbyBeach = feedScope == .friends && scope == .nearby
        withAnimation(.easeOut(duration: 0.18)) {
            feedScope = scope
        }
        if entersNearbyBeach {
            playNearbyBeachFlight()
        } else if scope == .friends {
            cancelNearbyBeachFlight()
        }
    }

    private func playNearbyBeachFlight() {
        cancelNearbyBeachFlight()
        guard !reduceMotion else { return }
        nearbyFlightID = UUID()
        withAnimation(.easeOut(duration: 0.12)) {
            nearbyFlightActive = true
        }
        nearbyFlightTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_720_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.22)) {
                nearbyFlightActive = false
            }
            nearbyFlightTask = nil
        }
    }

    private func cancelNearbyBeachFlight() {
        nearbyFlightTask?.cancel()
        nearbyFlightTask = nil
        if nearbyFlightActive {
            nearbyFlightActive = false
        }
    }

    private func reloadNearbyMoments() async {
        let keepsVisibleFeed = nearbyFeedState != .idle
            && nearbyFeedState != .locating
            && !moments.isEmpty
        nearbyFeedState = keepsVisibleFeed ? .loading : .locating
        if !keepsVisibleFeed {
            setMomentsWithoutAnimation([])
            momentTotal = 0
        }
        hasMoreMoments = false
        momentPrefetchTask?.cancel()
        prefetchedMoments.removeAll(keepingCapacity: true)
        prefetchedHasMore = false

        let cachedLat = nearbyLocator.lat
        let cachedLng = nearbyLocator.lng
        nearbyLocator.start()
        let lat: Double
        let lng: Double
        if let cachedLat, let cachedLng {
            lat = cachedLat
            lng = cachedLng
        } else {
            for _ in 0..<60 {
                if Task.isCancelled { return }
                if nearbyLocator.denied {
                    nearbyFeedState = .denied
                    momentFeedRevision &+= 1
                    return
                }
                if nearbyLocator.lat != nil, nearbyLocator.lng != nil {
                    break
                }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }

            guard let freshLat = nearbyLocator.lat,
                  let freshLng = nearbyLocator.lng else {
                nearbyFeedState = nearbyLocator.denied
                    ? .denied
                    : .failed
                momentFeedRevision &+= 1
                return
            }
            lat = freshLat
            lng = freshLng
        }

        nearbyFeedState = .loading
        resolveNearbyCity(lat: lat, lng: lng)
        do {
            let feed = try await API.shared.momentsFeed(
                limit: 70,
                mode: "nearby",
                lat: lat,
                lng: lng,
                radiusKm: nearbyRadiusKm
            )
            let page = feed.moments.filter {
                !locallyDeletedMomentIds.contains($0.id)
            }
            updateMomentTimeBounds(
                oldestAt: feed.oldestAt,
                newestAt: feed.newestAt
            )
            setMomentsWithoutAnimation(page)
            momentTotal = feed.total
            hasMoreMoments = false
            nearbyFeedState = page.isEmpty ? .empty : .ready
            momentFeedRevision &+= 1
            seenNearbyMomentIds.removeAll(keepingCapacity: true)
        } catch {
            if !keepsVisibleFeed {
                setMomentsWithoutAnimation([])
                momentTotal = 0
            }
            hasMoreMoments = false
            nearbyFeedState = nearbyLocator.denied ? .denied : .failed
            momentFeedRevision &+= 1
        }
    }

    private func resolveNearbyCity(lat: Double, lng: Double) {
        guard nearbyCurrentCity.isEmpty else { return }
        Task { @MainActor in
            guard let item = await API.shared.cityHere(lat: lat, lon: lng),
                  !Task.isCancelled else { return }
            if nearbyCurrentCity != item.name {
                nearbyCurrentCity = item.name
            }
        }
    }

    private func recordMomentFeedback(_ type: String, moment: Moment) {
        guard isPublicMomentFeed,
              feedScope == .nearby,
              !moment.id.isEmpty else { return }
        if type == "impression" {
            guard seenNearbyMomentIds.insert(moment.id).inserted else {
                return
            }
        }
        let media: String
        if moment.video?.isEmpty == false {
            media = "video"
        } else if moment.images?.isEmpty == false {
            media = "image"
        } else {
            media = "text"
        }
        momentFeedbackQueue.append([
            "type": type,
            "itemId": moment.id,
            "authorId": moment.authorId ?? "",
            "place": moment.location ?? "",
            "media": media,
            "at": Int(Date().timeIntervalSince1970 * 1000)
        ])
        if momentFeedbackQueue.count >= 80 {
            flushMomentFeedback()
            return
        }
        guard momentFeedbackTask == nil else { return }
        momentFeedbackTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 720_000_000)
            guard !Task.isCancelled else { return }
            let batch = momentFeedbackQueue
            momentFeedbackQueue.removeAll(keepingCapacity: true)
            momentFeedbackTask = nil
            await API.shared.momentNearbyEvents(batch)
        }
    }

    private func flushMomentFeedback() {
        momentFeedbackTask?.cancel()
        momentFeedbackTask = nil
        let batch = momentFeedbackQueue
        momentFeedbackQueue.removeAll(keepingCapacity: true)
        guard !batch.isEmpty else { return }
        Task { await API.shared.momentNearbyEvents(batch) }
    }

    private func reload() async {
        momentPrefetchTask?.cancel()
        prefetchedMoments.removeAll(keepingCapacity: true)
        prefetchedHasMore = false
        if MomentStressFixture.isActive {
            stressLoadedMoments.removeAll(keepingCapacity: false)
            stressLoadedCount = MomentStressFixture.count
            momentTotal = MomentStressFixture.count
            hasMoreMoments = false
            momentFeedRevision &+= 1
            return
        }

        if isPublicMomentFeed && feedScope == .nearby {
            await reloadNearbyMoments()
            return
        }

        if let feed = try? await API.shared.momentsFeed(
            limit: Self.momentPageSize,
            userId: feedUserId
        ) {
            updateMomentTimeBounds(oldestAt: feed.oldestAt,
                                   newestAt: feed.newestAt)
            let mergedPage = applyNewestMomentPage(feed.moments)
            momentTotal = feed.total
            feedRange = feed.range
            app.applyMomentNoticeUnread(feed.noticeUnread)
            hasMoreMoments = mergedPage.count < feed.total || feed.hasMore

            let cacheUserId = feedUserId ?? app.me?.id ?? ""
            if !cacheUserId.isEmpty {
                LocalStore.saveMoments(mergedPage, userId: cacheUserId)
            }
        } else {

            let cached = LocalStore.cachedMoments(userId: app.me?.id ?? "")
            let fallback = cached.isEmpty ? app.moments : cached
            setMomentsWithoutAnimation(Array(fallback.prefix(Self.momentPageSize)))
            hasMoreMoments = fallback.count > Self.momentPageSize
        }

        if target == nil {
            await API.shared.markMomentsSeen()
            app.momentsUnread = 0
        }
        scheduleMomentPrefetch()
    }

    private func loadMoreMoments() async {
        if MomentStressFixture.isActive
            || (isPublicMomentFeed && feedScope == .nearby) {
            hasMoreMoments = false
            loadingMore = false
            return
        }
        if let momentPrefetchTask {
            await momentPrefetchTask.value
        }
        if !prefetchedMoments.isEmpty {
            loadingMore = true
            let known = Set(moments.map(\.id))
            let page = prefetchedMoments.filter { !known.contains($0.id) }
            let more = prefetchedHasMore
            prefetchedMoments.removeAll(keepingCapacity: true)
            prefetchedHasMore = false
            loadingMore = false
            appendMomentPage(page, hasMore: more)
            return
        }
        guard hasMoreMoments, !loadingMore, let last = moments.last else { return }
        loadingMore = true
        if let feed = try? await API.shared.momentsFeed(limit: Self.momentPageSize, before: last.createdAt, beforeId: last.id,
                                                        userId: feedUserId) {
            let known = Set(moments.map { $0.id })
            appendMomentPage(
                feed.moments.filter {
                    !known.contains($0.id) && !locallyDeletedMomentIds.contains($0.id)
                },
                hasMore: feed.hasMore && !feed.moments.isEmpty
            )
        } else {
            hasMoreMoments = false
        }
        loadingMore = false
        scheduleMomentPrefetch()
    }

    private func appendMomentPage(_ page: [Moment], hasMore: Bool) {
        guard !page.isEmpty else {
            hasMoreMoments = hasMore
            return
        }
        let known = Set(moments.map(\.id))
        setMomentsWithoutAnimation(moments + page.filter { !known.contains($0.id) })
        hasMoreMoments = hasMore
        scheduleMomentPrefetch()
    }

    private func pollNewMoments() async {
        guard !MomentStressFixture.isActive else { return }
        guard !(isPublicMomentFeed && feedScope == .nearby) else {
            return
        }
        guard let feed = try? await API.shared.momentsFeed(
            limit: Self.momentPageSize,
            userId: feedUserId
        ) else { return }
        let mergedPage = applyNewestMomentPage(feed.moments)
        momentTotal = feed.total
        hasMoreMoments = mergedPage.count < feed.total || feed.hasMore
        if target == nil && !mineOnly {
            app.moments = mergedPage
            LocalStore.saveMoments(mergedPage, userId: app.me?.id ?? "")
        }
        scheduleMomentPrefetch()
    }

    private func scheduleMomentPrefetch() {
        guard !MomentStressFixture.isActive,
              !(isPublicMomentFeed && feedScope == .nearby),
              hasMoreMoments,
              prefetchedMoments.isEmpty,
              !prefetchingMoments,
              let last = moments.last else { return }
        momentPrefetchTask?.cancel()
        momentPrefetchTask = Task { @MainActor in
            await prefetchNextMomentsPage()
        }
    }

    private func prefetchNextMomentsPage() async {
        guard !MomentStressFixture.isActive,
              !(isPublicMomentFeed && feedScope == .nearby),
              hasMoreMoments,
              !prefetchingMoments,
              prefetchedMoments.isEmpty,
              let last = moments.last else { return }
        prefetchingMoments = true
        defer { prefetchingMoments = false }
        guard let feed = try? await API.shared.momentsFeed(
            limit: Self.momentPageSize,
            before: last.createdAt,
            beforeId: last.id,
            userId: feedUserId
        ) else { return }
        guard moments.last?.id == last.id else { return }
        let known = Set(moments.map(\.id))
        prefetchedMoments = feed.moments.filter {
            !known.contains($0.id) && !locallyDeletedMomentIds.contains($0.id)
        }
        prefetchedHasMore = feed.hasMore && !prefetchedMoments.isEmpty
    }

    @discardableResult
    private func applyNewestMomentPage(_ page: [Moment]) -> [Moment] {
        var cleanPage = page.filter { !locallyDeletedMomentIds.contains($0.id) }
        let pageIds = Set(cleanPage.map(\.id))
        locallyPostedMoments = locallyPostedMoments.filter { !pageIds.contains($0.key) }
        let pendingLocal = locallyPostedMoments.values.sorted {
            ($0.createdAt ?? "") > ($1.createdAt ?? "")
        }
        if !pendingLocal.isEmpty {
            cleanPage = pendingLocal + cleanPage.filter {
                !locallyPostedMoments.keys.contains($0.id)
            }
        }
        var merged = cleanPage
        if moments.count > Self.momentPageSize {
            let pageIds = Set(cleanPage.map(\.id))
            let older = moments.dropFirst(Self.momentPageSize).filter {
                !pageIds.contains($0.id) && !locallyDeletedMomentIds.contains($0.id)
            }
            merged.append(contentsOf: older)
        }
        if merged != moments {
            setMomentsWithoutAnimation(merged)
        }
        return merged
    }

    private func insertLocallyPostedMoment(_ moment: Moment) {
        locallyDeletedMomentIds.remove(moment.id)
        locallyPostedMoments[moment.id] = moment
        var next = moments.filter { $0.id != moment.id }
        next.insert(moment, at: 0)
        if next.count > Self.momentPageSize {
            next = Array(next.prefix(Self.momentPageSize))
        }
        setMomentsWithoutAnimation(next)
        momentTotal = max(momentTotal + 1, next.count)
        hasMoreMoments = hasMoreMoments || momentTotal > next.count
        if target == nil && !mineOnly {
            LocalStore.saveMoments(next, userId: app.me?.id ?? "")
        }
        var global = app.moments
        if let index = global.firstIndex(where: { $0.id == moment.id }) {
            global[index] = moment
        } else {
            global.insert(moment, at: 0)
        }
        app.moments = global
    }

    private func removeLocallyPostedMoment(_ id: String) {
        locallyPostedMoments.removeValue(forKey: id)
        var next = moments.filter { $0.id != id }
        if next.count != moments.count {
            setMomentsWithoutAnimation(next)
            momentTotal = max(0, momentTotal - 1)
        }
        app.moments.removeAll { $0.id == id }
    }

    private func optimisticMoment(id: String,
                                  content: String,
                                  images: [UIImage],
                                  video: URL?,
                                  cover: UIImage?,
                                  videoSeconds: Int,
                                  videoSize: (w: Int, h: Int)?,
                                  location: String,
                                  nearbyVisible: Bool = false) -> Moment {
        var imageKeys: [String] = []
        var imageSizes: [String: [Int]] = [:]
        for (index, image) in images.enumerated() {
            let key = "local-moment-\(id)-\(index)"
            ImageStore.shared.put(key, image)
            ImageSizeCache.put(key, ImageBubble.thumb(image.size))
            imageKeys.append(key)
            imageSizes[key] = [
                Int(image.size.width.rounded()),
                Int(image.size.height.rounded())
            ]
        }

        var coverKey: String?
        if let cover {
            coverKey = stageLocalImagePreview(
                cover,
                prefix: "local-moment-\(id)-cover",
                maxSide: 1440
            )
        }
        return Moment(
            id: id,
            authorId: app.me?.id,
            author: app.me,
            content: content,
            images: imageKeys.isEmpty ? nil : imageKeys,
            imageSizes: imageSizes.isEmpty ? nil : imageSizes,
            video: video?.path,
            videoCover: coverKey,
            videoSeconds: videoSeconds,
            videoW: videoSize?.w,
            videoH: videoSize?.h,
            location: location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? nil : location,
            pinned: false,
            nearbyVisible: nearbyVisible,
            createdAt: TimeFmt.isoFrac.string(from: Date()),
            likes: [],
            likedByMe: false,
            comments: [],
            mine: true
        )
    }

    private func restorePublishDraft(requestId: String,
                                     content: String,
                                     images: [UIImage],
                                     video: URL?,
                                     cover: UIImage?,
                                     seconds: Int,
                                     size: (w: Int, h: Int)?,
                                     visibility: String,
                                     visibleTo: [String],
                                     hiddenFrom: [String],
                                     location: String,
                                     remindIds: [String],
                                     nearbyVisible: Bool = false,
                                     nearbyLat: Double? = nil,
                                     nearbyLng: Double? = nil) {
        draft = content
        picked = images
        pickedVideo = video
        videoCover = cover
        videoSeconds = seconds
        videoWH = size
        self.visibility = visibility
        self.visibleTo = Set(visibleTo)
        self.hiddenFrom = Set(hiddenFrom)
        draftLocation = location
        self.remindIds = Set(remindIds)
        self.nearbyVisible = nearbyVisible
        self.nearbyPublishLat = nearbyLat
        self.nearbyPublishLng = nearbyLng
        self.nearbyLocating = false
        publishRequestId = requestId
        uploading = false
        posting = true
    }

    private func setMomentsWithoutAnimation(_ next: [Moment]) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            moments = next
            momentFeedRevision &+= 1
        }
    }

    private func setStressLoadedMoments(_ next: [Moment]) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            stressLoadedMoments = next
            momentFeedRevision &+= 1
        }
    }

    private func publish() {
        guard !uploading else { return }
        let requestId = publishRequestId
        let postingDraft = draft
        let postingImages = picked
        let postingVideo = pickedVideo
        let postingCover = videoCover
        let postingVideoSeconds = videoSeconds
        let postingVideoWH = videoWH
        let postingVisibility = visibility
        let postingVisibleTo = Array(visibleTo)
        let postingHiddenFrom = Array(hiddenFrom)
        let postingLocation = draftLocation
        let postingRemindIds = Array(remindIds)
        let postingNearbyVisible = nearbyVisible
        let postingNearbyLat = nearbyPublishLat
        let postingNearbyLng = nearbyPublishLng
        let optimisticID = "local-moment-\(requestId)"
        let optimistic = optimisticMoment(
            id: optimisticID,
            content: postingDraft,
            images: postingImages,
            video: postingVideo,
            cover: postingCover,
            videoSeconds: postingVideoSeconds,
            videoSize: postingVideoWH.map { (w: $0.w, h: $0.h) },
            location: postingLocation,
            nearbyVisible: postingNearbyVisible
        )
        insertLocallyPostedMoment(optimistic)
        let localVideoPath = optimistic.video ?? ""
        let localVideoCover = optimistic.videoCover ?? ""
        uploading = true
        publishError = ""
        publishProgress = 0.02
        publishStatus = postingVideo == nil
            ? Tr("正在准备图片…")
            : Tr("正在准备视频…")
        resetComposer()
        Task {

            if let v = postingVideo {
                do {
                    DispatchQueue.main.async { videoProgress = 0.02 }
                    var file = v
                    var from = 0.0
                    if await MediaTool.needsCompress(v) {
                        if let small = await MediaTool.compress(v, onProgress: { p in
                            DispatchQueue.main.async {
                                videoProgress = min(0.45, p * 0.45)
                                publishProgress = videoProgress
                                publishStatus = Tr("正在压缩视频…")
                            }
                        }) { file = small; from = 0.45 }
                    }
                    guard let up = await MediaTool.upload(file, onProgress: { p in
                        DispatchQueue.main.async {
                            videoProgress = from + p * (1 - from)
                            publishProgress = videoProgress * 0.92
                            publishStatus = Tr("正在上传视频…")
                        }
                    }, skipServerTranscode: true) else {
                        throw APIError.message("视频上传失败")
                    }
                    await LocalStore.keepOriginalAsync(up, from: file)

                    var cp = ""
                    let coverImg: UIImage?
                    if let c = postingCover { coverImg = c } else { coverImg = await MediaTool.firstFrame(file) }
                    if let c = coverImg {
                        cp = (try? await API.shared.uploadCover(image: c)) ?? ""
                        if !cp.isEmpty {
                            NativeMomentImageStore.shared.persist(
                                path: cp,
                                image: c
                            )
                        }
                    }
                    await MainActor.run {
                        publishProgress = 0.96
                        publishStatus = Tr("正在发布…")
                    }
                    let wh = postingVideoWH
                    let created = try await API.shared.postMoment(
                        content: postingDraft, images: [],
                        video: up, videoCover: cp,
                        videoSeconds: postingVideoSeconds,
                        videoW: wh?.w ?? 0, videoH: wh?.h ?? 0,
                        visibility: postingVisibility,
                        visibleTo: postingVisibleTo,
                        hiddenFrom: postingHiddenFrom,
                        location: postingLocation,
                        nearbyVisible: postingNearbyVisible,
                        nearbyLat: postingNearbyLat,
                        nearbyLng: postingNearbyLng,
                        requestId: requestId
                    )
                    guard let created else {
                        throw APIError.message("服务器没有确认这条生活圈")
                    }
                    await MainActor.run {
                        confirmedMomentReplacements[optimisticID] = created.id
                        removeLocallyPostedMoment(optimisticID)
                        var confirmed = created
                        if !localVideoPath.isEmpty,
                           FileManager.default.fileExists(atPath: localVideoPath) {
                            confirmed.video = localVideoPath
                        }
                        if !localVideoCover.isEmpty {
                            confirmed.videoCover = localVideoCover
                        }
                        confirmed.videoSeconds = postingVideoSeconds
                        confirmed.videoW = postingVideoWH?.w ?? confirmed.videoW
                        confirmed.videoH = postingVideoWH?.h ?? confirmed.videoH
                        insertLocallyPostedMoment(confirmed)
                    }
                    await remindFriends(ids: postingRemindIds,
                                        content: postingDraft)
                    app.show(Tr("已发布"))
                } catch {
                    let message = (error as? APIError)?.errorDescription ?? "视频发布失败"
                    await MainActor.run {
                        removeLocallyPostedMoment(optimisticID)
                        restorePublishDraft(
                            requestId: requestId,
                            content: postingDraft,
                            images: postingImages,
                            video: postingVideo,
                            cover: postingCover,
                            seconds: postingVideoSeconds,
                            size: postingVideoWH,
                            visibility: postingVisibility,
                            visibleTo: postingVisibleTo,
                            hiddenFrom: postingHiddenFrom,
                            location: postingLocation,
                            remindIds: postingRemindIds,
                            nearbyVisible: postingNearbyVisible,
                            nearbyLat: postingNearbyLat,
                            nearbyLng: postingNearbyLng
                        )
                        publishError = message
                    }
                    app.show(message)
                    return
                }
                await reload()
                await app.loadMoments()
                return
            }
            var urls: [String] = []
            var sizes: [String: [Int]] = [:]

            var mResults: [(idx: Int, url: String, w: Int, h: Int, data: Data)] = []
            let total = max(1, postingImages.count)
            var completed = 0
            var uploadError: String?
            await withTaskGroup(of: (Int, String, Int, Int, Data, String?).self) { group in
                var nextIdx = 0
                func addUpload(_ i: Int) {
                    let img = postingImages[i]
                    let w = Int(img.size.width.rounded()), h = Int(img.size.height.rounded())
                    group.addTask {
                        do {
                            let up = try await API.shared.uploadImageForSend(
                                img, original: false, maxSide: 1080, quality: 0.70
                            )
                            return (i, up.url, w, h, up.data, nil)
                        } catch {
                            return (
                                i,
                                "",
                                w,
                                h,
                                Data(),
                                (error as? APIError)?.errorDescription
                                    ?? "图片上传失败"
                            )
                        }
                    }
                }
                while nextIdx < min(6, postingImages.count) { addUpload(nextIdx); nextIdx += 1 }
                for await r in group {
                    if let failure = r.5 {
                        if uploadError == nil { uploadError = failure }
                    } else if !r.1.isEmpty {
                        mResults.append((idx: r.0, url: r.1, w: r.2, h: r.3, data: r.4))
                    } else {
                        if uploadError == nil { uploadError = "图片上传不完整，请重试" }
                    }
                    completed += 1
                    let progress = 0.05 + Double(completed) / Double(total) * 0.72
                    await MainActor.run {
                        publishProgress = min(0.78, progress)
                        publishStatus = Tr("正在上传图片") + " \(min(completed, postingImages.count))/\(postingImages.count)"
                    }
                    if nextIdx < postingImages.count { addUpload(nextIdx); nextIdx += 1 }
                }
            }
            if let uploadError {
                await MainActor.run {
                    removeLocallyPostedMoment(optimisticID)
                    restorePublishDraft(
                        requestId: requestId,
                        content: postingDraft,
                        images: postingImages,
                        video: nil,
                        cover: nil,
                        seconds: 0,
                        size: nil,
                        visibility: postingVisibility,
                        visibleTo: postingVisibleTo,
                        hiddenFrom: postingHiddenFrom,
                        location: postingLocation,
                        remindIds: postingRemindIds,
                        nearbyVisible: postingNearbyVisible,
                        nearbyLat: postingNearbyLat,
                        nearbyLng: postingNearbyLng
                    )
                    publishError = uploadError
                }
                app.show(uploadError)
                return
            }
            for r in mResults.sorted(by: { $0.idx < $1.idx }) {
                urls.append(r.url)

                sizes[r.url] = [r.w, r.h]
                let img = postingImages[r.idx]
                NativeMomentImageStore.shared.prime(path: r.url, image: img)
                ImageSizeCache.put(r.url, ImageBubble.thumb(img.size))
                if !r.data.isEmpty {
                    let bytes = r.data
                    Task.detached(priority: .utility) {
                        NativeMomentImageStore.shared.persist(
                            path: r.url,
                            data: bytes
                        )
                        LocalStore.keep(r.url, data: bytes)
                    }
                }
            }
            do {
                await MainActor.run {
                    publishProgress = 0.84
                    publishStatus = Tr("正在发布…")
                }
                let created = try await API.shared.postMoment(
                    content: postingDraft, images: urls,
                    imageSizes: sizes,
                    visibility: postingVisibility,
                    visibleTo: postingVisibleTo,
                    hiddenFrom: postingHiddenFrom,
                    location: postingLocation,
                    nearbyVisible: postingNearbyVisible,
                    nearbyLat: postingNearbyLat,
                    nearbyLng: postingNearbyLng,
                    requestId: requestId
                )
                guard let created else {
                    throw APIError.message("服务器没有确认这条生活圈")
                }
                await MainActor.run {
                    confirmedMomentReplacements[optimisticID] = created.id
                    removeLocallyPostedMoment(optimisticID)
                    insertLocallyPostedMoment(created)
                }
                await remindFriends(ids: postingRemindIds,
                                    content: postingDraft)
                await MainActor.run {
                    publishProgress = 1
                    publishStatus = Tr("已发布")
                }
                app.show(Tr("已发布"))
            } catch {
                let message = (error as? APIError)?.errorDescription ?? "发布失败"
                await MainActor.run {
                    removeLocallyPostedMoment(optimisticID)
                    restorePublishDraft(
                        requestId: requestId,
                        content: postingDraft,
                        images: postingImages,
                        video: postingVideo,
                        cover: postingCover,
                        seconds: postingVideoSeconds,
                        size: postingVideoWH,
                        visibility: postingVisibility,
                        visibleTo: postingVisibleTo,
                        hiddenFrom: postingHiddenFrom,
                        location: postingLocation,
                        remindIds: postingRemindIds,
                        nearbyVisible: postingNearbyVisible,
                        nearbyLat: postingNearbyLat,
                        nearbyLng: postingNearbyLng
                    )
                    publishError = message
                }
                app.show(message)
                return
            }
            await reload()
            await app.loadMoments()
        }
    }

    private func remindFriends(ids: [String]? = nil,
                               content: String? = nil) async {
        let recipients = ids ?? Array(remindIds)
        guard !recipients.isEmpty else { return }
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = content ?? text
        let tip = "我在朋友圈提到了你" + (body.isEmpty ? "" : "：" + String(body.prefix(30)))
        for fid in recipients {
            if let chat = try? await API.shared.openDirect(userId: fid) {
                _ = try? await API.shared.send(chatId: chat.id, text: tip)
            }
        }
        await app.loadChats()
    }

    private func resetComposer() {
        draft = ""
        picked = []
        pickedVideo = nil
        videoCover = nil
        videoSeconds = 0
        videoWH = nil
        videoProgress = 0
        publishProgress = 0
        publishStatus = ""
        visibility = "public"
        visibleTo = []
        hiddenFrom = []
        draftLocation = ""
        remindIds = []
        nearbyLocationTask?.cancel()
        nearbyLocationTask = nil
        composerNearbyLocator.stop()
        nearbyVisible = false
        nearbyLocating = false
        nearbyPublishLat = nil
        nearbyPublishLng = nil
        uploading = false
        publishError = ""
        publishRequestId = UUID().uuidString
        posting = false
        tapLockUntil = Date().addingTimeInterval(0.6)
    }

    private func openComposer() {
        resetComposer()
        posting = true
    }

    private func closeComposer() {
        let hasStuff = !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !picked.isEmpty || pickedVideo != nil
        if hasStuff { confirmDiscard = true } else { resetComposer() }
    }

    private func prepareVideo(_ url: URL) async {
        let localURL = await stageLocalMomentVideo(url)
        let cover = await MediaTool.firstFrame(localURL)
        let secs = await MediaTool.seconds(localURL)
        let wh = await MediaTool.aspect(localURL)
        await MainActor.run {
            pickedVideo = localURL
            videoCover = cover
            videoSeconds = secs
            videoWH = wh
            videoProgress = 0
            picked = []
        }
    }

    private func stageLocalMomentVideo(_ source: URL) async -> URL {
        guard source.isFileURL else { return source }
        return await Task.detached(priority: .userInitiated) {
            let ext = source.pathExtension.isEmpty
                ? "mov" : source.pathExtension.lowercased()
            return LocalStore.stageOutboxFile(
                from: source,
                kind: "video",
                name: "local-moment-\(UUID().uuidString).\(ext)"
            ) ?? source
        }.value
    }

    private func changeCover(_ image: UIImage) {
        coverMutationGeneration += 1
        let generation = coverMutationGeneration
        coverVideoURL = nil
        coverVideoOverride = ""
        clearCoverVideoOverride()
        uploading = false
        if var me = app.me {
            me.momentCoverVideo = ""
            app.me = me
        }
        // Publish the in-memory pixels before any disk or network work so the
        // cover changes in the same touch frame.
        coverPreview = image
        let localPath = stageLocalImagePreview(image, prefix: "local-cover")
        setCoverOverride(localPath)
        if var me = app.me {
            me.momentCover = localPath
            app.me = me
        }
        Task {
            uploading = true
            let url: String
            do {
                url = try await API.shared.uploadCover(image: image)
            } catch {
                if generation == coverMutationGeneration {
                    uploading = false
                    app.show((error as? APIError)?.errorDescription
                             ?? Tr("封面上传失败，请检查网络后重试"))
                }
                return
            }
            guard generation == coverMutationGeneration else { return }
            await cacheUploadedImage(
                image,
                path: url,
                maxSide: 1600
            )
            guard generation == coverMutationGeneration else { return }

            setCoverOverride(url)
            if var me = app.me {
                me.momentCover = url
                app.me = me
            }
            do {
                guard generation == coverMutationGeneration else { return }
                if let updated = await persistCoverFields([
                    "momentCover": url,
                    "momentCoverVideo": ""
                ]) {
                    guard generation == coverMutationGeneration else { return }
                    app.applyMyProfileUser(updated)
                    clearCoverOverride()
                } else {
                    guard generation == coverMutationGeneration else { return }
                    app.applyMyProfileFields(["momentCover": url])
                }
            } catch {
                guard generation == coverMutationGeneration else { return }
                setCoverOverride(url)
                app.applyMyProfileFields(["momentCover": url])
                app.show(Tr("封面已上传，资料同步稍后重试"))
            }
            if generation == coverMutationGeneration { uploading = false }
        }
    }

    private func selectCoverVideo(_ url: URL) {
        coverMutationGeneration += 1
        let generation = coverMutationGeneration
        uploading = false
        coverSheet = nil
        coverPreview = nil
        clearCoverOverride()
        coverVideoURL = url
        coverVideoOverride = url.path
        setCoverVideoOverride(url.path)
        coverVideoProgress = 0.01
        if var me = app.me {
            me.momentCoverVideo = url.path
            app.me = me
        }
        Task {
            let staged = await stageCoverVideo(url)
            if generation == coverMutationGeneration,
               let staged {
                coverVideoURL = staged
                coverVideoOverride = staged.path
                setCoverVideoOverride(staged.path)
                momentCoverPlaybackRevision &+= 1
                if var me = app.me {
                    me.momentCoverVideo = staged.path
                    app.me = me
                }
            }
            var uploadURL = staged ?? url
            var uploadStart = 0.01
            var compressedURL: URL?
            if await MediaTool.needsCompress(uploadURL),
               let compressed = await MediaTool.compress(uploadURL, onProgress: { value in
                   DispatchQueue.main.async {
                       coverVideoProgress = max(0.01, min(0.34, value * 0.34))
                   }
               }) {
                uploadURL = compressed
                compressedURL = compressed
                uploadStart = 0.34
            }
            let remote = await MediaTool.upload(
                uploadURL,
                onProgress: { value in
                    DispatchQueue.main.async {
                        coverVideoProgress = max(
                            uploadStart,
                            min(0.99, uploadStart + value * (0.99 - uploadStart))
                        )
                    }
                },
                skipServerTranscode: true
            )
            if let compressedURL {
                try? FileManager.default.removeItem(at: compressedURL)
            }
            guard generation == coverMutationGeneration else { return }
            guard let remote, !remote.isEmpty else {
                coverVideoProgress = 0
                app.show(Tr("视频封面上传失败，本机仍可播放"))
                return
            }
            coverVideoOverride = remote
            if var me = app.me {
                me.momentCoverVideo = remote
                app.me = me
            }
            guard generation == coverMutationGeneration else { return }
            if let updated = await persistCoverFields([
                "momentCoverVideo": remote
            ]) {
                guard generation == coverMutationGeneration else { return }
                app.applyMyProfileUser(updated)
                if coverVideoOverride == remote {
                    clearCoverVideoOverride()
                }
            } else {
                guard generation == coverMutationGeneration else { return }
                app.applyMyProfileFields(["momentCoverVideo": remote])
                app.show(Tr("视频封面已上传，资料同步稍后重试"))
            }
            coverVideoProgress = 0

            guard generation == coverMutationGeneration else { return }
            if let frame = await MediaTool.firstFrame(staged ?? url),
               generation == coverMutationGeneration,
               let cover = try? await API.shared.uploadCover(image: frame) {
                guard generation == coverMutationGeneration else { return }
                await cacheUploadedImage(
                    frame,
                    path: cover,
                    maxSide: 1600
                )
                guard generation == coverMutationGeneration else { return }
                _ = try? await API.shared.updateMeChecked(["momentCover": cover])
                guard generation == coverMutationGeneration else { return }
                app.applyMyProfileFields(["momentCover": cover])
            }
        }
    }

    private func setCoverVideoOverride(_ path: String) {
        coverVideoOverride = path
        if !path.isEmpty,
           FileManager.default.fileExists(atPath: path) {
            UserDefaults.standard.set(path, forKey: coverVideoOverrideKey)
        } else {
            UserDefaults.standard.removeObject(forKey: coverVideoOverrideKey)
        }
    }

    private func persistCoverFields(_ fields: [String: Any]) async -> User? {
        if let user = try? await API.shared.updateMeChecked(fields) {
            return user
        }
        try? await Task.sleep(nanoseconds: 350_000_000)
        return try? await API.shared.updateMeChecked(fields)
    }

    private func clearCoverVideoOverride() {
        coverVideoOverride = ""
        UserDefaults.standard.removeObject(forKey: coverVideoOverrideKey)
    }

    private func stageCoverVideo(_ source: URL) async -> URL? {
        guard source.isFileURL else { return nil }
        return await Task.detached(priority: .userInitiated) {
            let ext = source.pathExtension.isEmpty
                ? "mov" : source.pathExtension.lowercased()
            let name = "moment-cover-local-"
                + UUID().uuidString.lowercased()
                + "." + ext
            guard let destination = LocalStore.localURL(name) else {
                return nil
            }
            let fm = FileManager.default
            let directory = destination.deletingLastPathComponent()
            let partial = directory.appendingPathComponent(
                ".staging-\(UUID().uuidString)-\(name)"
            )
            let accessing = source.startAccessingSecurityScopedResource()
            defer {
                if accessing {
                    source.stopAccessingSecurityScopedResource()
                }
                try? fm.removeItem(at: partial)
            }
            do {
                try fm.createDirectory(
                    at: directory,
                    withIntermediateDirectories: true
                )
                try fm.copyItem(at: source, to: partial)
                if fm.fileExists(atPath: destination.path) {
                    try fm.removeItem(at: destination)
                }
                try fm.moveItem(at: partial, to: destination)
                return destination
            } catch {
                guard let data = try? Data(
                    contentsOf: source,
                    options: .mappedIfSafe
                ), !data.isEmpty,
                      (try? data.write(
                          to: destination,
                          options: .atomic
                      )) != nil else {
                    return nil
                }
                return destination
            }
        }.value
    }

    private func setCoverOverride(_ path: String) {
        coverOverride = path
        UserDefaults.standard.set(path, forKey: coverOverrideKey)
    }

    private func clearCoverOverride() {
        coverOverride = ""
        UserDefaults.standard.removeObject(forKey: coverOverrideKey)
    }

    private func like(
        _ moment: Moment,
        desired: Bool,
        completion: @escaping @MainActor (String?) -> Void
    ) {
        guard !isPendingLocalMoment(moment) else {
            showMomentPublishing()
            completion(Tr("正在发布，完成后即可操作"))
            return
        }
        applyMomentLikeLocally(id: moment.id, desired: desired)
        Task { @MainActor in
            if let err = await API.shared.likeMoment(id: moment.id) {
                applyMomentLikeLocally(id: moment.id, desired: !desired)
                app.show(err)
                completion(err)
            } else {
                recordMomentFeedback(
                    desired ? "like" : "unlike",
                    moment: moment
                )
                completion(nil)
            }
        }
    }

    private func momentApplyingLike(_ moment: Moment,
                                    desired: Bool) -> Moment {
        var next = moment
        let myId = app.me?.id ?? ""
        var likes = stableMomentLikes(next.likes ?? []) {
            app.contact(for: $0) != nil
        }
        if desired {
            if !myId.isEmpty,
               !likes.contains(where: { $0.userId == myId }) {
                likes.insert(
                    MomentLike(
                        userId: myId,
                        nickname: app.me?.name ?? Tr("我"),
                        at: nil
                    ),
                    at: 0
                )
            }
        } else if !myId.isEmpty {
            likes.removeAll { $0.userId == myId }
        }
        next.likes = likes
        next.likedByMe = desired
        return next
    }

    private func applyMomentLikeLocally(id: String, desired: Bool) {
        guard !id.isEmpty else { return }
        var updated: Moment?
        if let index = moments.firstIndex(where: { $0.id == id }) {
            let next = momentApplyingLike(moments[index], desired: desired)
            moments[index] = next
            updated = next
        }
        if let index = prefetchedMoments.firstIndex(where: { $0.id == id }) {
            prefetchedMoments[index] = momentApplyingLike(
                prefetchedMoments[index],
                desired: desired
            )
        }
        if let pending = locallyPostedMoments[id] {
            locallyPostedMoments[id] = momentApplyingLike(
                pending,
                desired: desired
            )
        }
        if let index = app.moments.firstIndex(where: { $0.id == id }) {
            app.moments[index] = momentApplyingLike(
                app.moments[index],
                desired: desired
            )
        }
        if let viewerMoment, viewerMoment.id == id {
            self.viewerMoment = updated
                ?? momentApplyingLike(viewerMoment, desired: desired)
        }
        if let commentsSheet, commentsSheet.id == id {
            self.commentsSheet = updated
                ?? momentApplyingLike(commentsSheet, desired: desired)
        }
        if mineOnly {
            personalStatsRevision &+= 1
        }
    }

    private func togglePin(_ moment: Moment) {
        let next = !(moment.pinned == true)
        Task {
            await API.shared.pinMoment(id: moment.id, pinned: next)
            await reload()
            app.show(next ? Tr("已置顶，会固定显示在最上面") : Tr("已取消置顶"))
        }
    }

    private func deleteComment(_ momentId: String, _ commentId: String) {
        Task {
            if let err = await API.shared.deleteMomentComment(momentId: momentId, commentId: commentId) {
                app.show(err)
            }
            await reload()
        }
    }

    private func remove(_ moment: Moment) {
        let id = moment.id
        guard !id.isEmpty else { return }
        forgetMomentLocally(id)
        Task {
            if let err = await API.shared.deleteMoment(id: id) {
                locallyDeletedMomentIds.remove(id)
                await reload()
                app.show(err)
            } else {
                await app.loadMoments()
            }
        }
    }

    private func forgetMomentLocally(_ id: String) {
        guard !id.isEmpty else { return }
        locallyDeletedMomentIds.insert(id)
        momentPrefetchTask?.cancel()
        prefetchedMoments.removeAll { $0.id == id }
        let next = moments.filter { $0.id != id }
        setMomentsWithoutAnimation(next)
        momentTotal = max(0, momentTotal - 1)
        app.moments.removeAll { $0.id == id }
        if target == nil && !mineOnly {
            LocalStore.saveMoments(next, userId: app.me?.id ?? "")
        }
    }
}

struct MomentGroup: Identifiable {
    var id: String
    var title: String
    var moments: [Moment]
}

private struct MomentVisibilitySheet: View {
    let moment: Moment
    let onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var app: AppState
    @State private var mode = "public"
    @State private var selected: Set<String> = []
    @State private var busy = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    choice("public", Tr("公开"), Tr("所有好友可见"),
                           "globe.asia.australia.fill")
                    choice("private", Tr("私密"), Tr("仅自己可见"),
                           "lock.fill")
                    choice("partial", Tr("部分可见"), Tr("只给选中的好友看"),
                           "person.2.fill")
                    choice("exclude", Tr("不给谁看"), Tr("选中的好友看不到"),
                           "person.crop.circle.badge.xmark")
                } header: {
                    Text(Tr("谁可以看这条动态"))
                }

                if mode == "partial" || mode == "exclude" {
                    Section {
                        ForEach(app.contacts) { contact in
                            Button {
                                if selected.contains(contact.id) {
                                    selected.remove(contact.id)
                                } else {
                                    selected.insert(contact.id)
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    Avatar(
                                        path: contact.avatarPath,
                                        size: 32,
                                        radius: 7,
                                        fallbackName: contact.name
                                    )
                                    Text(contact.name)
                                        .foregroundStyle(C.label)
                                    Spacer(minLength: 0)
                                    Image(systemName: selected.contains(contact.id)
                                          ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(selected.contains(contact.id)
                                                         ? C.green : C.subLabel)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    } header: {
                        Text(mode == "partial" ? Tr("选择可见好友") : Tr("选择不可见好友"))
                    }
                }
            }
            .navigationTitle(Tr("可见范围"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Tr("取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(busy ? Tr("保存中…") : Tr("保存")) {
                        Task { await save() }
                    }
                    .disabled(busy)
                }
            }
            .onAppear {
                mode = moment.visibility ?? "public"
                if mode == "partial" {
                    selected = Set(moment.visibleTo ?? [])
                } else if mode == "exclude" {
                    selected = Set(moment.hiddenFrom ?? [])
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func choice(_ value: String, _ title: String,
                        _ detail: String, _ symbol: String) -> some View {
        Button {
            mode = value
            if value == "public" || value == "private" {
                selected = []
            } else if value == "partial" {
                selected = Set(moment.visibleTo ?? [])
            } else {
                selected = Set(moment.hiddenFrom ?? [])
            }
        } label: {
            HStack(spacing: 11) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(mode == value ? C.green : C.subLabel)
                    .frame(width: 28, height: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(C.label)
                    Text(detail)
                        .font(pf(11.5))
                        .foregroundStyle(C.subLabel)
                }
                Spacer(minLength: 0)
                if mode == value {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(C.green)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func save() async {
        busy = true
        let visible = mode == "partial" ? Array(selected) : []
        let hidden = mode == "exclude" ? Array(selected) : []
        if let error = await API.shared.updateMomentVisibility(
            id: moment.id,
            visibility: mode,
            visibleTo: visible,
            hiddenFrom: hidden
        ) {
            app.show(error)
        } else {
            onSaved()
            dismiss()
        }
        busy = false
    }
}

struct MomentGroupPage: View {
    let title: String
    var onDeleted: (() -> Void)? = nil
    var onLikeChanged: ((String, Bool) -> Void)? = nil
    var readerEnabled = false
    @EnvironmentObject private var app: AppState
    @ObservedObject private var cityStore = DDCity.shared
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss
    @State private var viewerPaths: [String] = []
    @State private var viewerIndex: Int?
    @State private var viewerMoment: Moment?
    @State private var avatarViewerPath: String?
    @State private var moments: [Moment]
    @State private var commentsMoment: Moment?
    @State private var likesSnapshot: [MomentLike] = []
    @State private var showLikes = false
    @State private var videoURL: URL?
    @State private var cardUser: User?
    @State private var actionMoment: Moment?

    private var momentCurrentCity: String {
        MomentCityIdentity.resolvedCurrentCity(
            selectedCity: cityStore.name,
            user: app.me
        )
    }

    init(title: String,
         moments: [Moment],
         onDeleted: (() -> Void)? = nil,
         onLikeChanged: ((String, Bool) -> Void)? = nil,
         readerEnabled: Bool = false) {
        self.title = title
        self.onDeleted = onDeleted
        self.onLikeChanged = onLikeChanged
        self.readerEnabled = readerEnabled
        _moments = State(initialValue: moments)
    }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                NavBar(title: title, back: { dismiss() })
                NativeMomentFeed(
                    moments: moments,
                    revision: moments.count,
                    dark: scheme == .dark,
                    mineOnly: false,
                    dayKey: "\(Lang.code)-\(scheme)-group-\(title)-\(momentCurrentCity)",
                    headerHeight: 0,
                    collapseOffset: 0,
                    onScrollActive: { _ in },
                    onCollapseChange: { _ in },
                    onPullChange: { _ in },
                    onPullEnd: { _ in },
                    onApproachingEnd: {},
                    actions: nativeMomentActions,
                    stressText: nil,
                    footerText: nil,
                    footerWaiting: false,
                    dayLabel: { fullDateLabel($0.createdAt) },
                    header: { _ in EmptyView() }
                )
                .background(C.pageBg)
            }

            if let i = viewerIndex,
               let moment = viewerMoment,
               !viewerPaths.isEmpty {
                if readerEnabled && (
                    moment.mine == true
                        || moment.authorId == app.me?.id
                        || moment.author?.id == app.me?.id
                ) {
                    MomentPhotoReader(
                        moment: moment,
                        startIndex: i,
                        onOpenComments: { commentsMoment = moment },
                        onOpenLikes: {
                            likesSnapshot = $0
                            showLikes = true
                        },
                        onToggleLike: { desired in
                            Task { @MainActor in
                                if let error = await API.shared.likeMoment(id: moment.id) {
                                    app.show(error)
                                } else {
                                    applyMomentLikeLocally(
                                        id: moment.id,
                                        desired: desired
                                    )
                                }
                            }
                        },
                        onClose: {
                            viewerIndex = nil
                            viewerMoment = nil
                        }
                    )
                    .zIndex(40)
                } else {
                    PhotoPager(
                        paths: viewerPaths,
                        startIndex: i,
                        showActions: true
                    ) {
                        viewerIndex = nil
                        viewerMoment = nil
                    }
                    .zIndex(40)
                }
            }

            if let path = avatarViewerPath, !path.isEmpty {
                PhotoPager(
                    paths: [path],
                    startIndex: 0,
                    showActions: false
                ) {
                    avatarViewerPath = nil
                }
                .zIndex(45)
            }
        }
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack(viewerMoment == nil) { dismiss() }
        .hidesTabBar()
        .sheet(item: $commentsMoment) { moment in
            MomentCommentsSheet(moment: moment) {
                onDeleted?()
            }
            .environmentObject(app)
        }
        .sheet(isPresented: $showLikes) {
            MomentLikesSheet(likes: likesSnapshot)
                .environmentObject(app)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.hidden)
        }
        .fullScreenCover(isPresented: Binding(
            get: { videoURL != nil },
            set: { if !$0 { videoURL = nil } }
        )) {
            if let videoURL {
                VideoPlayerSheet(url: videoURL)
                    .environmentObject(app)
            }
        }
        .confirmationDialog(
            Tr("朋友圈操作"),
            isPresented: Binding(
                get: { actionMoment != nil },
                set: { if !$0 { actionMoment = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(Tr("删除"), role: .destructive) {
                guard let moment = actionMoment else { return }
                actionMoment = nil
                Task {
                    if let error = await API.shared.deleteMoment(id: moment.id) {
                        app.show(error)
                    } else {
                        onDeleted?()
                    }
                }
            }
            Button(Tr("取消"), role: .cancel) { actionMoment = nil }
        }
        .modifier(TapAvatarCard(cardUser: $cardUser))
    }

    private var nativeMomentActions: NativeMomentActions {
        NativeMomentActions(
            openComments: { commentsMoment = $0 },
            openImage: { moment, index in
                viewerPaths = moment.images ?? []
                viewerIndex = min(max(0, index), max(0, viewerPaths.count - 1))
                viewerMoment = moment
            },
            openVideo: { videoURL = $0 },
            openAvatar: { cardUser = $0 },
            openLikes: {
                likesSnapshot = $0
                showLikes = true
            },
            avatarPathFor: { id in
                app.contact(for: id)?.avatarPath ?? ""
            },
            currentUser: { app.me },
            isFriend: { id in
                app.contact(for: id) != nil
            },
            like: { moment, desired, completion in
                applyMomentLikeLocally(
                    id: moment.id,
                    desired: desired
                )
                Task { @MainActor in
                    if let error = await API.shared.likeMoment(id: moment.id) {
                        applyMomentLikeLocally(
                            id: moment.id,
                            desired: !desired
                        )
                        app.show(error)
                        completion(error)
                    } else {
                        completion(nil)
                    }
                }
            },
            more: { actionMoment = $0 },
            currentCity: { momentCurrentCity },
            openAvatarImage: { path in
                avatarViewerPath = path
            }
        )
    }

    private func momentApplyingLike(_ moment: Moment,
                                    desired: Bool) -> Moment {
        var next = moment
        let myId = app.me?.id ?? ""
        var likes = stableMomentLikes(next.likes ?? []) {
            app.contact(for: $0) != nil
        }
        if desired {
            if !myId.isEmpty,
               !likes.contains(where: { $0.userId == myId }) {
                likes.insert(
                    MomentLike(
                        userId: myId,
                        nickname: app.me?.name ?? Tr("我"),
                        at: nil
                    ),
                    at: 0
                )
            }
        } else if !myId.isEmpty {
            likes.removeAll { $0.userId == myId }
        }
        next.likes = likes
        next.likedByMe = desired
        return next
    }

    private func applyMomentLikeLocally(id: String, desired: Bool) {
        guard !id.isEmpty else { return }
        var updated: Moment?
        if let index = moments.firstIndex(where: { $0.id == id }) {
            let next = momentApplyingLike(moments[index], desired: desired)
            moments[index] = next
            updated = next
        }
        if let viewerMoment, viewerMoment.id == id {
            self.viewerMoment = updated
                ?? momentApplyingLike(viewerMoment, desired: desired)
        }
        if let commentsMoment, commentsMoment.id == id {
            self.commentsMoment = updated
                ?? momentApplyingLike(commentsMoment, desired: desired)
        }
        onLikeChanged?(id, desired)
    }

    private func fullDateLabel(_ s: String?) -> String {
        guard let d = TimeFmt.date(s) else { return "" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月d日"
        return formatter.string(from: d)
    }

}

struct CoverAdjustSheet: View {
    let image: UIImage
    let frameSize: CGSize
    var onDone: (UIImage) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var offset: CGSize = .zero
    @State private var baseOffset: CGSize = .zero
    @State private var scale: CGFloat = 1
    @State private var baseScale: CGFloat = 1

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("拖动调整"), back: { dismiss() }) {
                Button {
                    render()
                } label: {
                    Text(Tr("完成"))
                        .font(pf(17, .semibold))
                        .foregroundColor(C.green)
                        .frame(height: L.navH)
                        .padding(.trailing, 16)
                }
                .buttonStyle(.plain)
            }

            ZStack {
                Color.black
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: frameSize.width, height: frameSize.height)
                    .scaleEffect(scale)
                    .offset(offset)
            }
            .frame(width: frameSize.width, height: frameSize.height)
            .clipped()
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { v in
                        offset = CGSize(width: baseOffset.width + v.translation.width,
                                        height: baseOffset.height + v.translation.height)
                    }
                    .onEnded { _ in baseOffset = offset }
            )
            .simultaneousGesture(
                MagnificationGesture()
                    .onChanged { m in scale = max(1, min(3, baseScale * m)) }
                    .onEnded { _ in baseScale = scale }
            )

            Text(Tr("拖动挪位置，双指缩放，点「完成」保存"))
                .font(pf(12.5))
                .foregroundColor(C.subLabel)
                .padding(.top, 14)
            Spacer()
        }
        .background(C.pageBg.ignoresSafeArea(edges: .bottom))
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
    }

    @MainActor
    private func render() {

        let targetW: CGFloat = 2048
        let targetH = (targetW * frameSize.height / max(1, frameSize.width)).rounded()
        let k = targetW / max(1, frameSize.width)
        let view = Image(uiImage: image)
            .resizable()
            .scaledToFill()
            .frame(width: targetW, height: targetH)
            .scaleEffect(scale)
            .offset(x: offset.width * k, y: offset.height * k)
            .frame(width: targetW, height: targetH)
            .clipped()
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        if let out = renderer.uiImage { onDone(out) }
        dismiss()
    }
}

struct MomentGridDrop: DropDelegate {
    let index: Int
    @Binding var items: [UIImage]
    @Binding var dragIndex: Int?

    func dropEntered(info: DropInfo) {
        guard let from = dragIndex, from != index,
              items.indices.contains(from), items.indices.contains(index) else { return }
        withSystemAnimation(.easeInOut(duration: 0.16)) {
            items.move(fromOffsets: IndexSet(integer: from), toOffset: index > from ? index + 1 : index)
        }
        dragIndex = index
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        dragIndex = nil
        return true
    }
}

final class OneShotLocation: NSObject, CLLocationManagerDelegate {
    static let shared = OneShotLocation()
    private let mgr = CLLocationManager()
    private var cont: CheckedContinuation<CLLocation?, Never>?
    private var timeout: Task<Void, Never>?

    func current() async -> CLLocation? {

        if let l = mgr.location, abs(l.timestamp.timeIntervalSinceNow) < 60 { return l }
        if cont != nil { return mgr.location }
        return await withCheckedContinuation { c in
            cont = c
            mgr.delegate = self
            mgr.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
            let st = mgr.authorizationStatus
            if st == .notDetermined {

                mgr.requestWhenInUseAuthorization()
            } else if st == .denied || st == .restricted {
                finish(mgr.location)
            } else {
                mgr.requestLocation()
            }

            timeout?.cancel()
            timeout = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 8_000_000_000)
                if Task.isCancelled { return }
                self?.finish(self?.mgr.location)
            }
        }
    }

    private func finish(_ loc: CLLocation?) {
        timeout?.cancel()
        timeout = nil
        cont?.resume(returning: loc)
        cont = nil
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let st = manager.authorizationStatus
        if st == .notDetermined { return }
        if st == .denied || st == .restricted {
            finish(manager.location)
            return
        }
        if cont != nil { manager.requestLocation() }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        finish(locations.last)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(manager.location)
    }
}

struct PlacePickerSheet: View {
    @Binding var text: String
    @Environment(\.dismiss) private var dismiss

    @State private var currentPlace: PlaceChoice?
    @State private var places: [PlaceChoice] = []
    @State private var nearbyPlaces: [PlaceChoice] = []
    @State private var searchText = ""
    @State private var origin: CLLocation?
    @State private var locating = true
    @State private var searching = false
    @State private var locationDenied = false
    @State private var loadError = ""
    @State private var searchTask: Task<Void, Never>?

    private struct PlaceChoice: Identifiable, Equatable {
        let name: String
        let address: String
        let latitude: Double
        let longitude: Double
        let distance: CLLocationDistance?

        var id: String {
            String(format: "%@|%@|%.6f|%.6f", name, address, latitude, longitude)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("所在位置"), back: { dismiss() })

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(C.subLabel)
                TextField(Tr("搜索地点"), text: $searchText)
                    .font(pf(15.5))
                    .foregroundColor(C.label)
                    .submitLabel(.search)
                    .onSubmit { searchNow() }
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15))
                            .foregroundColor(C.subLabel.opacity(0.72))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 40)
            .background {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(C.searchBg)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 10)

            TrueMapEarthOrb()
                .frame(width: 94, height: 94)
                .padding(.vertical, 8)

            ScrollView {
                VStack(spacing: 0) {
                    if locating {
                        HStack(spacing: 9) {
                            ProgressView()
                                .controlSize(.small)
                            Text(Tr("正在获取当前位置和附近地点…"))
                                .font(pf(14))
                                .foregroundColor(C.subLabel)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 50)
                    } else if locationDenied {
                        HStack(spacing: 9) {
                            Image(systemName: "location.slash.fill")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(C.subLabel)
                            Text(Tr("定位未开启，可搜索地点"))
                                .font(pf(13.5))
                                .foregroundColor(C.subLabel)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 46)
                    }

                    if let currentPlace {
                        placeSectionTitle(Tr("当前定位"))
                        placeButton(currentPlace, leadingIcon: "location.fill")
                    }

                    Button {
                        text = ""
                        dismiss()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "location.slash")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(C.subLabel)
                                .frame(width: 22)
                            Text(Tr("不显示位置"))
                                .font(pf(16))
                                .foregroundColor(C.label)
                            Spacer()
                            if text.isEmpty {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(C.green)
                            }
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 52)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    placeSectionTitle(searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                      ? Tr("附近地点")
                                      : Tr("搜索结果"))

                    if searching && places.isEmpty {
                        HStack(spacing: 9) {
                            ProgressView()
                                .controlSize(.small)
                            Text(Tr("正在搜索…"))
                                .font(pf(14))
                                .foregroundColor(C.subLabel)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 52)
                    } else if places.isEmpty, !locating {
                        VStack(spacing: 5) {
                            Image(systemName: "mappin.slash")
                                .font(.system(size: 20, weight: .light))
                                .foregroundColor(C.subLabel.opacity(0.72))
                            Text(searchText.isEmpty ? Tr("附近暂时没有可选地点") : Tr("没找到这个地点"))
                                .font(pf(14))
                                .foregroundColor(C.subLabel)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 28)
                    } else {
                        ForEach(places) { place in
                            HairLine(inset: 16)
                            placeButton(place)
                        }
                    }

                    if !loadError.isEmpty {
                        Text(loadError)
                            .font(pf(12))
                            .foregroundColor(C.subLabel)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                    }
                }
                .background(C.cardBg)
                .padding(.top, 12)
            }
            Spacer()
        }
        .background(C.pageBg.ignoresSafeArea(edges: .bottom))
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .task { await loadPlaces() }
        .onChange(of: searchText) { value in
            searchTask?.cancel()
            let query = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if query.isEmpty {
                searching = false
                loadError = ""
                places = nearbyPlaces
                return
            }
            searchTask = Task {
                try? await Task.sleep(nanoseconds: 350_000_000)
                if Task.isCancelled { return }
                await runSearch(query)
            }
        }
        .onDisappear { searchTask?.cancel() }
    }

    private func placeSectionTitle(_ title: String) -> some View {
        Text(title)
            .font(pf(12.5, .medium))
            .foregroundColor(C.subLabel)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 7)
    }

    private func placeButton(_ place: PlaceChoice,
                             leadingIcon: String = "mappin.and.ellipse") -> some View {
        Button {
            text = place.name
            dismiss()
        } label: {
            HStack(alignment: .center, spacing: 10) {
                Image(systemName: leadingIcon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(leadingIcon == "location.fill"
                                     ? Color(hex: 0x07C160)
                                     : C.subLabel)
                    .frame(width: 22)
                VStack(alignment: .leading, spacing: 3) {
                    Text(place.name)
                        .font(pf(16))
                        .foregroundColor(C.label)
                        .lineLimit(1)
                    if !place.address.isEmpty, place.address != place.name {
                        Text(place.address)
                            .font(pf(12.5))
                            .foregroundColor(C.subLabel)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                if let distance = place.distance {
                    Text(distanceText(distance))
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                        .monospacedDigit()
                }
                if text == place.name {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(C.green)
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func loadPlaces() async {
        locating = true
        loadError = ""
        guard let location = await OneShotLocation.shared.current() else {
            locationDenied = true
            await loadFallbackNearby()
            locating = false
            return
        }
        origin = location
        currentPlace = await reverseChoice(location)
        nearbyPlaces = await searchPlaces("", around: location)
        places = nearbyPlaces
        locating = false
    }

    private func loadFallbackNearby() async {
        nearbyPlaces = await systemSearchPlaces("附近地点")
        places = nearbyPlaces
    }

    private func searchNow() {
        searchTask?.cancel()
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            places = nearbyPlaces
            return
        }
        Task { await runSearch(query) }
    }

    private func runSearch(_ query: String) async {
        guard query == searchText.trimmingCharacters(in: .whitespacesAndNewlines) else { return }
        searching = true
        loadError = ""
        let rows: [PlaceChoice]
        if let origin {
            rows = await searchPlaces(query, around: origin)
        } else {
            rows = await systemSearchPlaces(query)
        }
        guard query == searchText.trimmingCharacters(in: .whitespacesAndNewlines) else { return }
        places = rows
        searching = false
    }

    private func searchPlaces(_ query: String,
                              around location: CLLocation) async -> [PlaceChoice] {
        if let rows = try? await API.shared.geoSearch(q: query,
                                                      lat: location.coordinate.latitude,
                                                      lng: location.coordinate.longitude),
           !rows.isEmpty {
            let mapped = rows.compactMap { place -> PlaceChoice? in
                guard let name = place.name, !name.isEmpty,
                      let lat = place.lat, let lng = place.lng else { return nil }
                return PlaceChoice(
                    name: name,
                    address: place.addr ?? "",
                    latitude: lat,
                    longitude: lng,
                    distance: location.distance(from: CLLocation(latitude: lat, longitude: lng))
                )
            }
            if !mapped.isEmpty { return uniqueChoices(mapped) }
        }

        return await systemSearchPlaces(query.isEmpty ? "附近地点" : query,
                                        around: location)
    }

    private func systemSearchPlaces(_ query: String,
                                    around location: CLLocation? = nil) async -> [PlaceChoice] {
        let row: [PlaceChoice] = await withCheckedContinuation {
            (continuation: CheckedContinuation<[PlaceChoice], Never>) in
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = query
            if let location {
                request.region = MKCoordinateRegion(
                    center: location.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
                )
            }
            MKLocalSearch(request: request).start { response, _ in
                let rows: [PlaceChoice] = (response?.mapItems ?? []).compactMap { item in
                    let coordinate = item.placemark.coordinate
                    guard CLLocationCoordinate2DIsValid(coordinate) else { return nil }
                    let name = item.name ?? item.placemark.name ?? Tr("位置")
                    let address = [
                        item.placemark.locality,
                        item.placemark.subLocality,
                        item.placemark.thoroughfare,
                        item.placemark.subThoroughfare
                    ].compactMap { $0 }.joined(separator: " ")
                    let distance = location?.distance(
                        from: CLLocation(latitude: coordinate.latitude,
                                         longitude: coordinate.longitude)
                    )
                    return PlaceChoice(
                        name: name,
                        address: address,
                        latitude: coordinate.latitude,
                        longitude: coordinate.longitude,
                        distance: distance
                    )
                }
                continuation.resume(returning: rows)
            }
        }
        return uniqueChoices(row)
    }

    private func reverseChoice(_ location: CLLocation) async -> PlaceChoice? {
        guard let marks = try? await CLGeocoder().reverseGeocodeLocation(location),
              let mark = marks.first else { return nil }
        let name = mark.name ?? mark.locality ?? Tr("我的位置")
        let address = [
            mark.locality,
            mark.subLocality,
            mark.thoroughfare,
            mark.subThoroughfare
        ].compactMap { $0 }.joined(separator: " ")
        return PlaceChoice(
            name: name,
            address: address,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            distance: 0
        )
    }

    private func uniqueChoices(_ rows: [PlaceChoice]) -> [PlaceChoice] {
        var seen = Set<String>()
        var result: [PlaceChoice] = []
        for row in rows {
            let key = "\(row.name)|\(row.address)"
            guard seen.insert(key).inserted else { continue }
            result.append(row)
        }
        return result.sorted {
            ($0.distance ?? .greatestFiniteMagnitude) < ($1.distance ?? .greatestFiniteMagnitude)
        }
    }

    private func distanceText(_ meters: CLLocationDistance) -> String {
        if meters < 100 { return Tr("就在附近") }
        if meters < 1000 { return "\(Int(meters.rounded())) m" }
        return String(format: "%.1f km", meters / 1000)
    }
}

struct PickedGrid: View {
    let images: [UIImage]
    var onTap: (Int) -> Void

    private let gap: CGFloat = 6
    private let radius: CGFloat = 4

    var body: some View {
        if images.count == 1 {
            let img = images[0]
            let a = min(max(img.size.width / max(1, img.size.height), 0.75), 2.0)
            let limit = a >= 1 ? (L.width - 32) : (L.width - 32) * 0.62
            let w = min(limit, img.size.width)
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .frame(width: w, height: min(w / a, 300))
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                .contentShape(Rectangle())
                .onTapGesture { onTap(0) }
        } else {
            let cols = (images.count == 2 || images.count == 4) ? 2 : 3
            let maxW = L.width - 32
            let cell = (maxW - gap * CGFloat(cols - 1)) / CGFloat(cols)
            let rows = stride(from: 0, to: images.count, by: cols).map { start in
                Array(start..<min(start + cols, images.count))
            }
            VStack(alignment: .leading, spacing: gap) {
                ForEach(rows.indices, id: \.self) { r in
                    HStack(spacing: gap) {
                        ForEach(rows[r], id: \.self) { i in
                            Image(uiImage: images[i])
                                .resizable()
                                .scaledToFill()
                                .frame(width: cell, height: cell)
                                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                                .contentShape(Rectangle())
                                .onTapGesture { onTap(i) }
                        }
                        if rows[r].count < cols { Spacer(minLength: 0) }
                    }
                }
            }
        }
    }
}
