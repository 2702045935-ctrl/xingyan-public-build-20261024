import SwiftUI
import XingyanVideoFeature

private enum MeVisual {
    static let blue = [Color(hex: 0x4A9EFF), Color(hex: 0x176BD3)]
    static let green = [Color(hex: 0x28B987), Color(hex: 0x0E7D62)]
    static let amber = [Color(hex: 0xE89032), Color(hex: 0xB84C16)]
    static let violet = [Color(hex: 0x7C72F2), Color(hex: 0x4E47C8)]
    static let teal = [Color(hex: 0x25B8B1), Color(hex: 0x0D7C82)]
    static let graphite = [Color(hex: 0x8A919C), Color(hex: 0x59616D)]

    static func colors(for action: String?) -> [Color] {
        switch (action ?? "").lowercased() {
        case "ai": return violet
        case "service": return blue
        case "pay", "paycode", "bills": return blue
        case "moments": return green
        case "works", "channels": return violet
        case "cards": return teal
        case "favorites": return amber
        case "shop", "mall": return amber
        case "settings": return graphite
        default: return blue
        }
    }
}

private enum MeGroupMetrics {
    static let rowHeight: CGFloat = 56
    static let cornerRadius: CGFloat = 12
    static let dividerInset: CGFloat = 56
    static let horizontalPadding: CGFloat = 16
}

private struct NotesBookGlyph: View {
    let size: CGFloat

    var body: some View {
        let scale = size / 29
        ZStack {
            // Page block and its visible fore-edge.
            RoundedRectangle(cornerRadius: 4 * scale, style: .continuous)
                .fill(Color(hex: 0xF3EBDD))
                .frame(width: 21 * scale, height: 24 * scale)
                .offset(x: 3.3 * scale, y: 1.2 * scale)
                .shadow(color: .black.opacity(0.10),
                        radius: 0.7 * scale, y: 0.5 * scale)

            VStack(spacing: 1.4 * scale) {
                Spacer(minLength: 0)
                ForEach(0..<3, id: \.self) { _ in
                    Rectangle()
                        .fill(Color(hex: 0xD6CCB8).opacity(0.82))
                        .frame(width: 19 * scale, height: 0.45 * scale)
                }
                Spacer(minLength: 0)
            }
            .frame(width: 19 * scale, height: 22 * scale)
            .offset(x: 4.1 * scale, y: 1.8 * scale)

            // Cloth-bound cover.
            RoundedRectangle(cornerRadius: 5 * scale, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0x42D08B),
                            Color(hex: 0x15966A),
                            Color(hex: 0x0B684B)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 21.5 * scale, height: 26 * scale)
                .offset(x: -1.6 * scale)
                .overlay {
                    RoundedRectangle(
                        cornerRadius: 5 * scale,
                        style: .continuous
                    )
                    .stroke(Color.white.opacity(0.28),
                            lineWidth: 0.45 * scale)
                    .frame(width: 21.5 * scale, height: 26 * scale)
                    .offset(x: -1.6 * scale)
                }

            RoundedRectangle(
                cornerRadius: 2 * scale,
                style: .continuous
            )
            .fill(
                LinearGradient(
                    colors: [
                        Color(hex: 0x0A5F45),
                        Color(hex: 0x074A37)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(width: 3.1 * scale, height: 23.5 * scale)
            .offset(x: -9.8 * scale)
            .overlay {
                VStack(spacing: 5 * scale) {
                    Capsule()
                        .fill(Color(hex: 0xDDBB68).opacity(0.72))
                        .frame(width: 2.3 * scale, height: 0.55 * scale)
                    Capsule()
                        .fill(Color(hex: 0xDDBB68).opacity(0.56))
                        .frame(width: 2.3 * scale, height: 0.55 * scale)
                }
                .offset(x: -9.8 * scale)
            }

            // Blind-stamped inset frame and title rules.
            RoundedRectangle(
                cornerRadius: 3.2 * scale,
                style: .continuous
            )
            .stroke(Color.white.opacity(0.16),
                    lineWidth: 0.4 * scale)
            .frame(width: 14.5 * scale, height: 18 * scale)
            .offset(x: -0.8 * scale, y: 0.4 * scale)

            VStack(spacing: 1.75 * scale) {
                Capsule()
                    .fill(Color.white.opacity(0.88))
                    .frame(width: 8.5 * scale, height: 0.65 * scale)
                Capsule()
                    .fill(Color.white.opacity(0.66))
                    .frame(width: 7 * scale, height: 0.55 * scale)
                Capsule()
                    .fill(Color.white.opacity(0.52))
                    .frame(width: 8 * scale, height: 0.55 * scale)
            }
            .offset(x: 0.1 * scale, y: 2.2 * scale)

            RoundedRectangle(cornerRadius: 1 * scale, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0xFFE08A),
                            Color(hex: 0xE8A91E)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 2.1 * scale, height: 8.4 * scale)
                .offset(x: 5.8 * scale, y: -8.3 * scale)
                .shadow(color: .black.opacity(0.14),
                        radius: 0.5 * scale, y: 0.6 * scale)
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(-2))
        .shadow(color: .black.opacity(0.20), radius: 1.7, y: 1)
        .accessibilityHidden(true)
    }
}

private enum MeLineGlyph {
    static func symbol(action: String?, label: String) -> String {
        switch (action ?? "").lowercased() {
        case "ai": return "sparkles"
        case "moments": return "camera.fill"
        case "works", "channels": return "play.rectangle.fill"
        case "cards": return "creditcard.fill"
        case "shop": return "bag.fill"
        case "service": return "headphones"
        case "settings": return "gearshape.fill"
        case "stickers": return "face.smiling.fill"
        case "favorites": return "book.closed.fill"
        default: return RowIcon.sf(action: action, label: label)
        }
    }
}

private struct MeLineIcon: View {
    let symbol: String
    let colors: [Color]

    @Environment(\.colorScheme) private var scheme

    private var tileColor: Color {
        scheme == .dark
            ? (colors.first ?? Color(hex: 0x8E8E93))
            : (colors.last ?? Color(hex: 0x8E8E93))
    }

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 13.5, weight: .semibold))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(.white)
            .frame(width: 28, height: 28)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(tileColor)
            )
            .accessibilityHidden(true)
    }
}

struct MeView: View {
    @ObservedObject private var lang = LangStore.shared
    @StateObject private var festival = FestivalCenter.shared
    @State private var showMyQR = false
    @EnvironmentObject var app: AppState
    @State private var path = NavigationPath()

    @State private var items: [DiscoverItem] = DiscoverItem.builtinMe
    @State private var loaded = false
    @ObservedObject private var growth = GrowthStore.shared

    @ObservedObject private var member = MemberStore.shared

    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var festivalGreeting: FestivalOccasion?

    private var festivalOccasion: FestivalOccasion? {
        guard let current = festival.current else {
            return nil
        }
        return current
    }

    private var scheme: ColorScheme {
        systemScheme
    }

    private var meCanvas: Color {
        if let occasion = festivalOccasion {
            return occasion.theme.canvas(dark: scheme == .dark)
        }
        return scheme == .dark
            ? Color(hex: 0x101012)
            : Color(hex: 0xF2F2F7)
    }

    @ViewBuilder
    private var meCardBackground: some View {
        if let occasion = festivalOccasion {
            ZStack {
                occasion.theme.cardSurface(dark: scheme == .dark)
                LinearGradient(
                    colors: [
                        occasion.theme.accent(dark: scheme == .dark)
                            .opacity(scheme == .dark ? 0.10 : 0.055),
                        Color.clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        } else {
            C.meCardBg
        }
    }

    @State private var teenOn = false
    @State private var showTeenCard = false

    private var memberActive: Bool { (app.me?.memberTier ?? "").isEmpty == false }
    private var gold: Color { Color(hexString: (app.me?.memberColor?.isEmpty == false) ? app.me!.memberColor! : "#E0B44A") }
    private var gold2: Color { Color(hexString: (app.me?.memberColor2?.isEmpty == false) ? app.me!.memberColor2! : "#B8862A") }

    private var friendCount: Int { app.contacts.count }

    private var daysText: String {
        let v = growth.totalDays
        let r = (v * 10).rounded() / 10
        return abs(r - r.rounded()) < 0.001 ? String(Int(r)) : String(format: "%.1f", r)
    }

    private var nativeMeListContent: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                currentMeRows
            }
            .padding(.horizontal, 16)
            .padding(.top, L.safeTop + 12)
            .padding(.bottom, L.tabH + L.safeBottom + 28)
        }
        .background {
            ZStack(alignment: .top) {
                meCanvas
                if let occasion = festivalOccasion {
                    FestivalAtmosphereBackdrop(
                        theme: occasion.theme,
                        mode: .me,
                        dark: scheme == .dark
                    )
                    .frame(height: 380)
                    .mask {
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: 0),
                                .init(color: .white.opacity(0.78), location: 0.46),
                                .init(color: .white.opacity(0.16), location: 0.82),
                                .init(color: .clear, location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .opacity(
                        occasion.kind == .winter
                            ? (scheme == .dark ? 0.42 : 0.54)
                            : (scheme == .dark ? 0.56 : 0.66)
                    )
                    .allowsHitTesting(false)
                }
            }
            .ignoresSafeArea()
        }
        .ignoresSafeArea(edges: [.top, .bottom])
        .refreshable {
            if let user = try? await API.shared.me() {
                app.applyMyProfileUser(user)
            }
            await app.loadContacts()
            await MemberStore.shared.refresh()
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    @ViewBuilder
    private var nativeMeList: some View {
        nativeMeListContent
    }

    @ViewBuilder
    private var currentMeRows: some View {
        mePageHeader
        if let occasion = festivalOccasion,
           occasion.kind != .winter {
            FestivalBlessingCard(occasion: occasion)
        }
        meProfileCard
        if !quickMeItems.isEmpty {
            meQuickActionsCard
        }
        ForEach(grouped.indices, id: \.self) { gi in
            meGroupCard(grouped[gi])
        }

        if app.me?.ops == true {
            meManageCard
        }
    }

    private var mePageHeader: some View {
        HStack(alignment: .center, spacing: 8) {
            Text(Tr("我的"))
                .font(systemTextFont(34, .bold, relativeTo: .largeTitle))
                .tracking(-0.4)
                .foregroundStyle(C.label)
                .lineLimit(1)
            Spacer(minLength: 0)
            meHeaderGlassButton(
                symbol: "qrcode",
                label: Tr("我的二维码")
            ) {
                showMyQR = true
            }
            meHeaderGlassButton(
                symbol: "gearshape",
                label: Tr("设置")
            ) {
                path.append("settings")
            }
        }
        .frame(height: 44)
    }

    private func meHeaderGlassButton(
        symbol: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(C.label)
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(XDesignPressStyle())
        .background {
            NativeUltraThinFrostedSurface(
                shape: AnyShape(Circle()),
                showsEdge: true
            )
        }
        .clipShape(Circle())
        .accessibilityLabel(label)
    }

    private var meProfileCard: some View {
        let bio = (app.me?.bio ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let username = app.me?.username ?? "-"
        let name = app.me?.name ?? Tr("星言用户")
        let accent = festivalOccasion?.theme.accent(
            dark: scheme == .dark
        ) ?? C.link
        return Button {
            path.append("profile")
        } label: {
            HStack(alignment: .center, spacing: 16) {
                Avatar(
                    path: app.me?.avatarPath ?? "",
                    size: 68,
                    radius: 34,
                    circle: true,
                    level: growth.shownLevel
                )
                .overlay {
                    Circle()
                        .stroke(
                            C.hairline.opacity(scheme == .dark ? 0.58 : 0.44),
                            lineWidth: 0.75
                        )
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        if teenOn {
                            UmbrellaIcon(
                                color: Color(hex: 0x3E9BF0),
                                size: 14
                            )
                        }
                        Text(name)
                            .font(systemTextFont(
                                21,
                                .semibold,
                                relativeTo: .title2
                            ))
                            .tracking(-0.02)
                            .foregroundStyle(C.label)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                            .layoutPriority(1)
                        if memberActive {
                            MemberBadge(
                                tier: app.me?.memberTier,
                                short: app.me?.memberShort,
                                color: app.me?.memberColor,
                                color2: app.me?.memberColor2,
                                height: 13
                            )
                            .fixedSize()
                        }
                    }
                    Text("XINGYAN ID · " + username)
                        .font(systemTextFont(
                            12.5,
                            .medium,
                            relativeTo: .footnote
                        ))
                        .tracking(0.08)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                        .frame(height: 24)
                        .background(
                            C.controlSurface.opacity(
                                scheme == .dark ? 0.74 : 0.92
                            ),
                            in: Capsule(style: .continuous)
                        )
                        .copyOnLongPress(username) { app.show($0) }
                    HStack(spacing: 7) {
                        if growthShow {
                            QQLevelBadge(
                                level: growth.shownLevel,
                                size: 13,
                                maxIcons: 2
                            )
                            .fixedSize()
                        }
                        Text(bio.isEmpty ? Tr("点击编辑个人资料") : bio)
                            .font(systemTextFont(
                                13,
                                .regular,
                                relativeTo: .footnote
                            ))
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 6)
                Text(Tr("编辑"))
                    .font(systemTextFont(
                        12.5,
                        .semibold,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(C.link)
                    .padding(.horizontal, 11)
                    .frame(height: 32)
                    .background(
                        C.link.opacity(scheme == .dark ? 0.18 : 0.10),
                        in: Capsule(style: .continuous)
                    )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(meCardBackground)
            .overlay(alignment: .topTrailing) {
                Circle()
                    .fill(
                        accent.opacity(
                            scheme == .dark ? 0.13 : 0.08
                        )
                    )
                    .frame(width: 150, height: 150)
                    .blur(radius: 34)
                    .offset(x: 44, y: -56)
                    .allowsHitTesting(false)
            }
            .overlay {
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
                .stroke(
                    C.hairline.opacity(scheme == .dark ? 0.34 : 0.40),
                    lineWidth: 0.5
                )
                .allowsHitTesting(false)
            }
            .clipShape(
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
            )
            .contentShape(
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
            )
        }
        .buttonStyle(XDesignPressStyle(scale: 0.985))
        .accessibilityLabel(name)
        .accessibilityHint(Tr("编辑个人资料"))
    }

    private let quickMeActionKeys = [
        "ai", "pay", "service", "cards"
    ]

    private var quickMeItems: [DiscoverItem] {
        var seen = Set<String>()
        return effectiveItems.filter { item in
            let action = (item.action ?? "").lowercased()
            if action == "service",
               UIConfig.num("serviceShow", 1) <= 0 {
                return false
            }
            return quickMeActionKeys.contains(action)
                && seen.insert(action).inserted
        }
    }

    private var meQuickActionsCard: some View {
        let items = quickMeItems
        let count = max(1, min(4, items.count))
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 8),
            count: count
        )
        return VStack(alignment: .leading, spacing: 8) {
            meSectionHeader(Tr("快捷入口"))
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(items) { item in
                    meQuickActionTile(item)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
            .background(meCardBackground)
            .overlay {
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
                .stroke(
                    C.hairline.opacity(scheme == .dark ? 0.34 : 0.40),
                    lineWidth: 0.5
                )
                .allowsHitTesting(false)
            }
            .clipShape(
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
            )
        }
    }

    private func meQuickActionTile(
        _ item: DiscoverItem
    ) -> some View {
        let colors = MeVisual.colors(for: item.action)
        let tint = colors.last ?? C.link
        let symbol = MeLineGlyph.symbol(
            action: item.action,
            label: item.label
        )
        return NavigationLink(value: routeKey(for: item)) {
            VStack(spacing: 7) {
                MeLineIcon(
                    symbol: symbol,
                    colors: colors
                )
                .padding(8)
                .background(
                    tint.opacity(scheme == .dark ? 0.20 : 0.10),
                    in: RoundedRectangle(
                        cornerRadius: 13,
                        style: .continuous
                    )
                )
                Text(meEntryLabel(item))
                    .font(systemTextFont(
                        11.5,
                        .medium,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 82)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.97))
        .accessibilityLabel(meEntryLabel(item))
    }

    private var meChevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
    }

    private func meGroupCard(_ items: [DiscoverItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            meSectionHeader(meSectionTitle(items))
            VStack(spacing: 0) {
                ForEach(
                    Array(items.enumerated()),
                    id: \.element.id
                ) { index, item in
                    meGroupRow(item)
                    if index < items.count - 1 {
                        HairLine(inset: MeGroupMetrics.dividerInset)
                    }
                }
            }
            .background(meCardBackground)
            .overlay {
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
                .stroke(
                    C.hairline.opacity(scheme == .dark ? 0.34 : 0.40),
                    lineWidth: 0.5
                )
                .allowsHitTesting(false)
            }
            .clipShape(
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
            )
        }
    }

    private func meGroupRow(_ item: DiscoverItem) -> some View {
        NavigationLink(value: routeKey(for: item)) {
            HStack(spacing: 12) {
                nativeMeItemRow(item)
                Spacer(minLength: 0)
                meChevron
            }
            .padding(.horizontal, MeGroupMetrics.horizontalPadding)
            .frame(height: MeGroupMetrics.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var meManageCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            meSectionHeader(Tr("管理"))
            VStack(spacing: 0) {
                meManageRow(
                    value: "manage",
                    title: Tr("用户管理"),
                    symbol: "person.2.badge.gearshape.fill",
                    colors: MeVisual.violet
                )
                HairLine(inset: MeGroupMetrics.dividerInset)
                meManageRow(
                    value: "faces",
                    title: Tr("人脸比对"),
                    symbol: "face.smiling",
                    colors: MeVisual.green
                )
            }
            .background(meCardBackground)
            .overlay {
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
                .stroke(
                    C.hairline.opacity(scheme == .dark ? 0.34 : 0.40),
                    lineWidth: 0.5
                )
                .allowsHitTesting(false)
            }
            .clipShape(
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
            )
        }
    }

    private func meManageRow(
        value: String,
        title: String,
        symbol: String,
        colors: [Color]
    ) -> some View {
        NavigationLink(value: value) {
            HStack(spacing: 12) {
                nativeSettingsIconRow(
                    title,
                    symbol: symbol,
                    colors: colors
                )
                Spacer(minLength: 0)
                meChevron
            }
            .padding(.horizontal, MeGroupMetrics.horizontalPadding)
            .frame(height: MeGroupMetrics.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func meSectionHeader(_ title: String) -> some View {
        Text(title)
            .font(systemTextFont(13, .medium, relativeTo: .footnote))
            .tracking(0.24)
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
    }

    private func meSectionTitle(_ items: [DiscoverItem]) -> String {
        switch meGroup(for: items.first ?? cardsItem(group: 5)) {
        case 1: return Tr("服务")
        case 2: return Tr("内容与动态")
        case 3: return Tr("社交与互动")
        case 4: return Tr("设置")
        default: return Tr("更多")
        }
    }

    private func nativeMeItemRow(_ item: DiscoverItem) -> some View {
        let symbol = MeLineGlyph.symbol(
            action: item.action,
            label: item.label
        )
        return nativeSettingsIconRow(
            meEntryLabel(item),
            symbol: symbol,
            colors: MeVisual.colors(for: item.action)
        )
    }

    private func meEntryLabel(_ item: DiscoverItem) -> String {
        if item.action == "favorites" { return Tr("备忘录") }
        return Tr(item.label)
    }

    private func nativeSettingsIconRow(
        _ title: String,
        symbol: String,
        colors: [Color]
    ) -> some View {
        HStack(spacing: 12) {
            MeLineIcon(symbol: symbol, colors: colors)
            Text(title)
                .font(systemTextFont(17, .regular, relativeTo: .body))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
    }

    private func routeKey(for item: DiscoverItem) -> String {
        let action = item.action ?? "soon"
        switch action {
        case "ai", "cards", "shop", "service", "pay", "favorites", "moments", "works",
             "stickers", "settings", "channels", "plugins":
            return action
        default:
            return "soon:" + item.label
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            nativeMeList

            .sheet(isPresented: $showMyQR) { MyQRView() }

            .sheet(isPresented: $showTeenCard) {
                TeenModeView().environmentObject(app)
            }
            .navigationDestination(for: String.self) { key in
                if key == "ai" {
                    XiaoxingAssistantHostView()
                        .environmentObject(app)
                } else if key == "settings" {
                    AppleSettingsView()
                } else if key == "moments" {

                    MomentsView(mineOnly: true)
                } else if key == "profile" {
                    ProfileEditView()
                } else if key == "member" {
                    MemberCenterView()
                } else if key == "service" {
                    ServiceView()
                } else if key == "pay" {
                    PayOfficialView(
                        name: payOfficialName,
                        subtitle: payOfficialSubtitle,
                        avatar: payOfficialAvatar
                    )
                    .environmentObject(app)
                } else if key == "favorites" {
                    FavoritesView()
                } else if key == "stickers" {
                    StickerView()
                } else if key == "works" {
                    WorksView()
                } else if key == "channels" {

                    ChannelsView()
                } else if key == "manage" {

                    UserManageView()
                } else if key == "faces" {

                    FaceReviewView()
                } else if key == "paypwd" {
                    PayPasswordView()
                } else if key == "gesture" {
                    GestureSetupView()
                } else if key == "voicelock" {
                    VoiceLockSetupView()
                } else if key == "level" {
                    MyLevelView()
                } else if key == "score" {
                    SecurityScoreView()
                } else if key == "switch" {
                    SwitchAccountView()
                } else if key == "realname" {
                    RealNameView()
                } else if key == "account" {
                    AccountSecurityView()
                } else if key == "pair" {
                    PairApproveView()
                } else if key == "devices" {

                    LoginDevicesView()
                } else if key == "devices.faq" {
                    DevicesFaqView()
                } else if key == "teen" {
                    TeenModeView()
                } else if key == "care" {
                    CareModeView()
                } else if key == "notify" {
                    NotifyView()
                } else if key == "privacy" {
                    PrivacyView()
                } else if key == "general" {
                    GeneralView()
                } else if key == "language" {
                    LanguageView()
                } else if key == "storage" {
                    StorageView()
                } else if key == "feedback" {
                    FeedbackView()
                } else if key == "about" {
                    AboutView()
                } else if key == "cards" {

                    CardsView()
                } else if key == "shop" {

                    MallAuthGate { MallNativeView(app: app) }
                } else if key == "eyes" {

                    EyesSettingsView()
                } else if key == "plugins" {

                    PluginsView()
                } else if key == "health" {

                    HealthCheckView()
                } else if key == "selfperm" {

                    SelfPermView()
                } else if key == "more" {

                    MoreSettingsView()
                } else if key == "setchat" {

                    ChatSettingsView()
                } else if key == "setcall" {

                    CallSettingsView()
                } else if key == "chatbg" {
                    ChatBackgroundSheet()
                } else if key == "changepwd" {
                    ChangePasswordSheet()
                } else if key == "g.theme" {
                    AppearanceView()
                } else if key == "g.font" {
                    FontSettingsView()
                } else if key == "g.lang" {
                    LanguageView()
                } else if key == "g.chatbg" {
                    ChatBackgroundSheet()
                } else if key == "g.storage" {
                    StorageView()
                } else if key == "g.history" {
                    ChatHistoryView()
                } else if key == "g.voice" {
                    VoiceChangerView()
                } else if key == "storage.manage" {
                    ChatHistoryView()
                } else if key == "feedback.history" {
                    FeedbackHistoryView()
                } else {
                    ComingSoonView(title: String(key.dropFirst(5)))
                }
            }
        }

        .overlay {
            if festivalOccasion?.kind == .winter {
                VStack(spacing: 0) {
                    Color.clear.frame(
                        height: L.safeTop + 44
                    )
                    FestivalSnowOverlay(
                        dark: scheme == .dark,
                        count: 14
                    )
                }
            }
        }
        .overlay {
            if let greeting = festivalGreeting {
                FestivalGreetingOverlay(
                    occasion: greeting,
                    onClose: {
                        withAnimation(
                            reduceMotion
                                ? nil
                                : .easeOut(duration: 0.22)
                        ) {
                            festivalGreeting = nil
                        }
                    }
                )
            }
        }
        .animation(
            reduceMotion
                ? nil
                : .spring(response: 0.42, dampingFraction: 0.88),
            value: festivalGreeting
        )
        .onReceive(Realtime.shared.$event) { ev in
            guard ev.tick > 0 else { return }
            if ev.user != nil || ev.type == "profile" {
                Task {
                    if let user = try? await API.shared.me() {
                        app.applyMyProfileUser(user)
                    }
                }
            }
            if ev.type == "ui" { Task { await loadItems() } }
        }
        .task {
            if !loaded { await loadItems() }

            if let fresh = try? await API.shared.me(), fresh.ops != app.me?.ops {
                app.me = fresh
            }
            await MemberStore.shared.refresh()

            if let t = try? await API.shared.teen() { teenOn = t.enabled == true }
        }
        .task(
            id: "\(app.me?.id ?? "guest")|\(festival.current?.id ?? "none")"
        ) {
            festival.restorePreview(
                accountID: app.me?.id ?? "",
                allowed: app.me?.ops == true
            )
            festival.refresh()
            festivalGreeting = {
                guard let current = festival.current else {
                    return nil
                }
                return festival.claimGreeting(
                    accountID: app.me?.id ?? "guest"
                )
            }()
        }
        .environment(\.colorScheme, scheme)
    }

    /// iPad 式横屏：左侧固定个人资料，右侧把原生分组均衡排成两列。
    private func landscapeMeList(
        in proxy: GeometryProxy
    ) -> some View {
        return ScrollView(.vertical, showsIndicators: false) {
            HStack(alignment: .top, spacing: 18) {
                landscapeProfileColumn
                    .frame(maxWidth: .infinity, alignment: .top)

                landscapeGroupsArea
                    .frame(maxWidth: .infinity, alignment: .top)
            }
            .padding(.leading, max(18, L.safeLeft + 18))
            .padding(.trailing, max(18, L.safeRight + 18))
            .padding(.top, 10)
            .padding(.bottom, L.tabH + L.safeBottom + 20)
        }
        .background {
            ZStack(alignment: .top) {
                meCanvas
                if let occasion = festivalOccasion {
                    FestivalAtmosphereBackdrop(
                        theme: occasion.theme,
                        mode: .me,
                        dark: scheme == .dark
                    )
                    .frame(height: 330)
                    .mask {
                        LinearGradient(
                            colors: [
                                .white,
                                .white.opacity(0.24),
                                .clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .opacity(
                        occasion.kind == .winter
                            ? (scheme == .dark ? 0.34 : 0.28)
                            : (scheme == .dark ? 0.52 : 0.62)
                    )
                    .allowsHitTesting(false)
                }
            }
            .ignoresSafeArea()
        }
        .navigationTitle(Tr("我的"))
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            if let user = try? await API.shared.me() {
                app.applyMyProfileUser(user)
            }
            await app.loadContacts()
            await MemberStore.shared.refresh()
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                meHeaderGlassButton(
                    symbol: "qrcode",
                    label: Tr("我的二维码")
                ) {
                    showMyQR = true
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                meHeaderGlassButton(
                    symbol: "gearshape",
                    label: Tr("设置")
                ) {
                    path.append("settings")
                }
            }
        }
    }

    private var landscapeProfileColumn: some View {
        VStack(spacing: 12) {
            if let occasion = festivalOccasion,
               occasion.kind != .winter {
                FestivalBlessingCard(occasion: occasion)
            }
            meProfileCard
            if !quickMeItems.isEmpty {
                meQuickActionsCard
            }
        }
    }

    private var landscapeMeGroupColumns: [[Int]] {
        var columns: [[Int]] = [[], []]
        var loads = [0, 0]
        for index in grouped.indices {
            let target = loads[0] <= loads[1] ? 0 : 1
            columns[target].append(index)
            loads[target] += max(1, grouped[index].count)
        }
        return columns
    }

    private var landscapeGroupsArea: some View {
        let columns = landscapeMeGroupColumns
        return HStack(alignment: .top, spacing: 16) {
            ForEach(columns.indices, id: \.self) { column in
                VStack(alignment: .leading, spacing: 18) {
                    ForEach(columns[column], id: \.self) { groupIndex in
                        landscapeSectionCard(grouped[groupIndex])
                    }
                    if column == columns.count - 1,
                       app.me?.ops == true {
                        landscapeManageCard
                    }
                }
                .frame(maxWidth: .infinity, alignment: .top)
            }
        }
    }

    private func landscapeSectionCard(
        _ items: [DiscoverItem]
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            meSectionHeader(meSectionTitle(items))

            VStack(spacing: 0) {
                ForEach(
                    Array(items.enumerated()),
                    id: \.element.id
                ) { index, item in
                    NavigationLink(value: routeKey(for: item)) {
                        HStack(spacing: 12) {
                            nativeMeItemRow(item)
                            Spacer(minLength: 0)
                            meChevron
                        }
                            .padding(
                                .horizontal,
                                MeGroupMetrics.horizontalPadding
                            )
                            .frame(height: MeGroupMetrics.rowHeight)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if index < items.count - 1 {
                        HairLine(inset: MeGroupMetrics.dividerInset)
                    }
                }
            }
            .background(meCardBackground)
            .overlay {
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
                .stroke(
                    C.hairline.opacity(scheme == .dark ? 0.34 : 0.40),
                    lineWidth: 0.5
                )
                .allowsHitTesting(false)
            }
            .clipShape(
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
            )
        }
    }

    private var landscapeManageCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            meSectionHeader(Tr("管理"))

            VStack(spacing: 0) {
                NavigationLink(value: "manage") {
                    HStack(spacing: 12) {
                        nativeSettingsIconRow(
                            Tr("用户管理"),
                            symbol: "person.2.badge.gearshape.fill",
                            colors: MeVisual.violet
                        )
                        Spacer(minLength: 0)
                        meChevron
                    }
                    .padding(.horizontal, MeGroupMetrics.horizontalPadding)
                    .frame(height: MeGroupMetrics.rowHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                HairLine(inset: MeGroupMetrics.dividerInset)
                NavigationLink(value: "faces") {
                    HStack(spacing: 12) {
                        nativeSettingsIconRow(
                            Tr("人脸比对"),
                            symbol: "face.smiling",
                            colors: MeVisual.green
                        )
                        Spacer(minLength: 0)
                        meChevron
                    }
                    .padding(.horizontal, MeGroupMetrics.horizontalPadding)
                    .frame(height: MeGroupMetrics.rowHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .background(meCardBackground)
            .overlay {
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
                .stroke(
                    C.hairline.opacity(scheme == .dark ? 0.34 : 0.40),
                    lineWidth: 0.5
                )
                .allowsHitTesting(false)
            }
            .clipShape(
                RoundedRectangle(
                    cornerRadius: MeGroupMetrics.cornerRadius,
                    style: .continuous
                )
            )
        }
    }

    private var grouped: [[DiscoverItem]] {
        var out: [[DiscoverItem]] = []
        var last: Int? = nil

        let serviceOff = UIConfig.num("serviceShow", 1) <= 0
        let quickSet = Set(quickMeActionKeys)
        for it in effectiveItems {
            if serviceOff, it.action == "service" { continue }
            if quickSet.contains((it.action ?? "").lowercased()) {
                continue
            }
            let g = meGroup(for: it)
            if last == nil || g != last! { out.append([]); last = g }
            out[out.count - 1].append(it)
        }
        return out
    }

    private var effectiveItems: [DiscoverItem] {
        let hasCards = items.contains { $0.action == "cards" }
        let hasPay = items.contains { $0.action == "pay" }
        let hasAI = items.contains { $0.action == "ai" }
        var out: [DiscoverItem] = []
        var insertedCards = false
        var insertedPay = false
        if !hasAI {
            out.append(aiItem(group: 1))
        }

        for item in items {
            if item.action == "stickers" { continue }
            if !hasPay && !insertedPay && meGroup(for: item) >= 1 {
                out.append(payItem(group: 1))
                insertedPay = true
            }
            if item.action == "shop" || item.action == "mall" {
                if !hasCards && !insertedCards {
                    out.append(cardsItem(group: 2))
                    insertedCards = true
                }
                continue
            }
            out.append(item)
        }
        if !hasPay && !insertedPay {
            out.append(payItem(group: 1))
        }
        if !hasCards && !insertedCards {
            out.append(cardsItem(group: 2))
        }
        let priority: [String: Int] = [
            "ai": 0,
            "service": 0,
            "pay": 1,
            "favorites": 10,
            "moments": 11,
            "works": 12,
            "cards": 13,
            "settings": 90
        ]
        return out.enumerated().sorted { lhs, rhs in
            let lp = priority[lhs.element.action ?? ""] ?? 50
            let rp = priority[rhs.element.action ?? ""] ?? 50
            if lp != rp { return lp < rp }
            return lhs.offset < rhs.offset
        }.map(\.element)
    }

    private func meGroup(for item: DiscoverItem) -> Int {
        switch item.action ?? "" {
        case "ai", "service", "pay": return 1
        case "favorites", "moments", "works", "cards": return 2
        case "settings": return 4
        default: return item.group ?? 5
        }
    }

    private func cardsItem(group: Int?) -> DiscoverItem {
        DiscoverItem(id: "m-cards", label: "卡包", icon: "i.wallet", svg: I.wallet,
                     color: "#59C47E", action: "cards", group: group ?? 2, enabled: true)
    }

    private func aiItem(group: Int?) -> DiscoverItem {
        DiscoverItem(
            id: "m-ai",
            label: "小星助手",
            icon: "i.ai",
            svg: "",
            color: "#6A5CF5",
            action: "ai",
            group: group ?? 1,
            enabled: true
        )
    }

    private func payItem(group: Int?) -> DiscoverItem {
        DiscoverItem(id: "m-pay", label: "星言支付", icon: "i.pay",
                     svg: I.wallet, color: "#4A9EFF",
                     action: "pay", group: group ?? 1, enabled: true)
    }

    private var payOfficialName: String {
        let custom = UIConfig.text("payOfficialRowName", "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? Tr("星言支付") : custom
    }

    private var payOfficialSubtitle: String {
        let custom = UIConfig.text("payOfficialRowSubtitle", "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? Tr("收付款、账单与支付安全") : custom
    }

    private var payOfficialAvatar: String {
        UIConfig.text("payOfficialRowAvatar", "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func loadItems() async {
        if items.isEmpty {
            items = DiscoverItem.builtinMe
            loaded = true
        }
        if let list = try? await API.shared.mePage(), !list.isEmpty {
            items = list
            loaded = true
        } else if items.isEmpty {
            items = DiscoverItem.builtinMe
        }
    }

    private func open(_ item: DiscoverItem) {
        switch item.action ?? "soon" {
        case "ai": path.append("ai")
        case "cards": path.append("cards")
        case "shop": path.append("shop")
        case "service": path.append("service")
        case "pay": path.append("pay")
        case "favorites": path.append("favorites")
        case "moments": path.append("moments")
        case "works": path.append("works")
        case "stickers": path.append("stickers")
        case "settings": path.append("settings")

        case "channels": path.append("channels")

        case "plugins": path.append("plugins")
        default: path.append("soon:" + item.label)
        }
    }

    private var gap: some View {
        Rectangle().fill(OrbitTheme.canvas).frame(height: 10)
    }

    private var meGap: some View {
        Color.clear.frame(height: 10)
    }

    private var rowLine: some View {
        Rectangle()
            .fill(OrbitTheme.divider)
            .frame(height: 0.5)
            .padding(.leading, L.menuLineInset)
    }

    private var growthShow: Bool { UIConfig.num("growthShow", 1) > 0 }

    private var moodOn: Bool {
        !((app.me?.moodText ?? "").isEmpty && (app.me?.moodIcon ?? "").isEmpty)
            && !MoodColor.clean(app.me?.moodColor).isEmpty
    }
    private var moodC1: String { MoodColor.clean(app.me?.moodColor) }
    private var moodC2: String {
        let c2 = MoodColor.clean(app.me?.moodColor2)
        if !c2.isEmpty { return c2 }
        let s = MoodColor.shift(moodC1, to: true)
        return s.isEmpty ? moodC1 : s
    }

    private var topInk: Color {
        if moodOn { return MoodColor.isDark(moodC1) ? .white : C.label }
        return .white
    }

    private var topInk2: Color {
        if moodOn { return MoodColor.isDark(moodC1) ? Color.white.opacity(0.82) : C.label.opacity(0.55) }

        return Color.white.opacity(0.82)
    }

    private var stripC1: String {

        if !moodOn { return scheme == .dark ? "#9BB4D3" : "#C9DEF4" }
        return moodC1
    }
    private var stripC2: String {
        if !moodOn { return scheme == .dark ? "#687C94" : "#9BB4D3" }
        return moodC2.isEmpty ? moodC1 : moodC2
    }

    private var profileTopBg: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(hexString: stripC1, fallback: 0xE8F1FB),
                                    Color(hexString: stripC2, fallback: 0xC9DEF4)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)

            if !moodOn && scheme == .dark {
                LinearGradient(colors: [Color.black.opacity(0.10), Color.clear],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: L.safeTop + 44)
            }
            if !moodOn && scheme == .light {

                RadialGradient(colors: [Color.white.opacity(0.55), Color.clear],
                               center: UnitPoint(x: 0.84, y: 0.08),
                               startRadius: 4, endRadius: 220)
            }
        }
        .ignoresSafeArea(edges: .top)
    }

    private var coverH: CGFloat { L.safeTop + UIConfig.num("meCoverH", 76) }

    private var cardTopY: CGFloat { coverH - UIConfig.num("meCardOverlap", 39) }
    private var topAvatar: CGFloat { L.v(58, 15.6, 66) }

    @ViewBuilder private var meCover: some View {
        if moodOn {

            profileTopBg
                .frame(maxWidth: .infinity)
        } else {

            ZStack(alignment: .top) {
                if scheme == .dark {
                    Color(hex: 0x131315)
                    LinearGradient(colors: [Color.white.opacity(0.05), Color.clear],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: L.safeTop + 64)
                } else {
                    Color(hex: 0xFFFFFF)
                    Rectangle().fill(C.floatingSurface)
                    LinearGradient(colors: [Color.white.opacity(0.60), Color.clear],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: L.safeTop + 64)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var profileTop: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: cardTopY)
            legacyGlassProfileCard
                .padding(.horizontal, UIConfig.num("meGlassInset", 12))
            Color.clear.frame(height: 12)
        }
        .background(alignment: .top) {

            if moodOn {
                meCover
            } else {
                meCover.frame(height: coverH)
            }
        }
    }

    private var meLayout: Int { Int(UIConfig.num("meLayout", 0)) }

    @ViewBuilder private var meTop: some View {
        if meLayout == 1 { wechatProfileTop } else { profileTop }
    }

    private var wechatProfileTop: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: cardTopY)
            wechatProfileRow
                .padding(.horizontal, UIConfig.num("meGlassInset", 12))
            Color.clear.frame(height: 12)
        }
        .background(alignment: .top) {

            if moodOn { profileTopBg } else { Color.clear }
        }
    }

    private var wechatProfileRow: some View {
        HStack(spacing: 14) {
            Button { path.append("profile") } label: {
                HStack(spacing: 14) {
                    Avatar(path: app.me?.avatarPath ?? "", size: topAvatar,
                           radius: 6, level: growth.shownLevel)
                        .frame(width: topAvatar, height: topAvatar)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            if teenOn {
                                Button { showTeenCard = true } label: {
                                    UmbrellaIcon(color: Color(hex: 0x3E9BF0), size: 15)
                                }
                                .buttonStyle(.plain)
                            }
                            Text(app.me?.name ?? "")
                                .nicknameStyle(.profile)
                                .foregroundColor(C.label)
                                .lineLimit(1)
                            if growthShow {
                                QQLevelBadge(level: growth.shownLevel, size: 14, maxIcons: 3)
                                    .fixedSize()
                            }
                            MemberBadge(tier: app.me?.memberTier,
                                        short: app.me?.memberShort,
                                        color: app.me?.memberColor,
                                        color2: app.me?.memberColor2,
                                        height: 13)
                                .fixedSize()
                        }
                        Text(Tr("星言号") + "：" + (app.me?.username ?? "-"))
                            .font(pf(13.5))
                            .foregroundColor(C.subLabel)
                            .lineLimit(1)

                            .copyOnLongPress(app.me?.username ?? "") { app.show($0) }
                        if moodOn {
                            Text((app.me?.moodIcon ?? "") + " " + (app.me?.moodText ?? ""))
                                .font(pf(12.5))
                                .foregroundColor(C.subLabel)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 8)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button { showMyQR = true } label: {
                SVGIcon(markup: I.qr, size: 20, color: C.label)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

        }
        .padding(.horizontal, 16)
        .frame(height: 96)
        .frame(maxWidth: .infinity)
        .background(C.meCardBg)
        .clipShape(
            RoundedRectangle(
                cornerRadius: XDesign.Radius.card,
                style: .continuous
            )
        )
    }

    private var legacyGlassProfileCard: some View {
        VStack(spacing: 0) {

            HStack(spacing: 6) {

                if teenOn {
                    Button { showTeenCard = true } label: {
                        UmbrellaIcon(color: Color(hex: 0x3E9BF0), size: 16)
                    }
                    .buttonStyle(.plain)
                }
                Text(app.me?.name ?? "")
                    .nicknameStyle(.identity)
                    .foregroundColor(C.label)
                    .lineLimit(1)
                if growthShow {
                    QQLevelBadge(level: growth.shownLevel,
                                 size: L.v(15, 4.2, 17), maxIcons: 3)
                        .fixedSize()
                }
                MemberBadge(tier: app.me?.memberTier,
                            short: app.me?.memberShort,
                            color: app.me?.memberColor,
                            color2: app.me?.memberColor2,
                            height: L.v(12.5, 3.5, 14))
                    .fixedSize()
            }
            .padding(.top, topAvatar / 2 + 8)
            .padding(.horizontal, 46)

            Text(Tr("星言号") + "：" + (app.me?.username ?? "-"))
                .font(pf(13))
                .foregroundColor(C.subLabel)
                .padding(.top, 5)
                .copyOnLongPress(app.me?.username ?? "") { app.show($0) }

            HStack(spacing: 0) {
                statCell("\(friendCount)", Tr("朋友"), tap: false)

                if growthShow {
                    statLine
                    statCell("Lv." + String(growth.shownLevel), Tr("等级"), tap: true)
                    statLine
                    statCell(daysText, Tr("活跃天"), tap: true)
                }
            }
            .padding(.top, 14)
            .padding(.horizontal, 10)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Spacer(minLength: 0)
                    memberPill
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .frame(minWidth: max(1, L.width))
            }
            .padding(.top, 14)

            Color.clear.frame(height: 16)
        }
        .frame(maxWidth: .infinity)
        .background {
            ZStack {
                GlassBackground(shape: RoundedRectangle(
                    cornerRadius: XDesign.Radius.sheet,
                    style: .continuous
                ),
                                opacity: UIConfig.num("meGlassAlpha", 0.62),
                                edgeAlpha: UIConfig.num("meGlassEdge", 0.55),
                                shadow: true,
                                seed: 0.42,
                                native: true)
                RoundedRectangle(
                    cornerRadius: XDesign.Radius.sheet,
                    style: .continuous
                )
                    .fill(
                        festivalOccasion?.theme
                            .accent(dark: scheme == .dark)
                            .opacity(scheme == .dark ? 0.14 : 0.075)
                            ?? C.meCardBg.opacity(0.42)
                    )
            }
        }
        .clipShape(
            RoundedRectangle(
                cornerRadius: XDesign.Radius.sheet,
                style: .continuous
            )
        )

        .overlay(alignment: .top) {
            Button { path.append("profile") } label: {
                Avatar(path: app.me?.avatarPath ?? "", size: topAvatar,
                       circle: true, level: growth.shownLevel)
                    .frame(width: topAvatar, height: topAvatar)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .offset(y: -topAvatar / 2)
        }

        .overlay(alignment: .topTrailing) {
            Button { showMyQR = true } label: {
                SVGIcon(markup: I.qr, size: L.v(19, 5.4, 21), color: C.label)
                    .frame(width: 40, height: 40)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, 6)
            .padding(.top, topAvatar / 2 + 2)
        }
    }

    @ViewBuilder
    private func statCell(_ value: String, _ label: String, tap: Bool) -> some View {
        let body = VStack(spacing: 2) {
            Text(value)
                .font(pf(16, .semibold))
                .foregroundColor(C.label)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label)
                .font(pf(11))
                .foregroundColor(C.subLabel)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())

        if tap {
            Button { path.append("level") } label: { body }.buttonStyle(.plain)
        } else {
            body
        }
    }

    @ViewBuilder
    private var statLine: some View {
        if scheme != .dark {
            Rectangle().fill(C.hairline).frame(width: 0.5, height: 26)
        }
    }

    private var memberPill: some View {
        Button { path.append("member") } label: {
            HStack(spacing: 5) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(memberActive ? .white : Color(hex: 0x8A5B12))
                Text(memberActive
                     ? ((app.me?.memberShort ?? "VIP") + Tr(" · 剩余 ") + "\(MemberStore.shared.me?.daysLeft ?? 0)" + Tr(" 天"))
                     : Tr("开通会员"))
                    .font(pf(11.5, .medium))
                    .foregroundColor(memberActive ? .white : Color(hex: 0x8A5B12))
                    .lineLimit(1)
            }
            .padding(.horizontal, 11)
            .frame(height: 28)
            .background(
                Capsule().fill(LinearGradient(
                    colors: memberActive ? [gold, gold2]
                                         : [Color(hex: 0xFCE9BC), Color(hex: 0xF0C978)],
                    startPoint: .leading, endPoint: .trailing))
            )
            .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 0.7))
        }
        .buttonStyle(.plain)
    }

    private var levelRow: some View {
        Button { path.append("level") } label: {
            HStack(spacing: 6) {
                QQLevelBadge(level: growth.level, size: L.v(15, 4.2, 17), maxIcons: 3)
                    .fixedSize()
                Text("Lv." + String(growth.shownLevel))
                    .font(pf(L.v(13.5, 3.6, 14.5), .semibold))
                    .foregroundColor(C.label)
                Text(Tr("活跃 ") + daysText + Tr(" 天"))
                    .font(pf(L.v(12.5, 3.4, 13.5)))
                    .foregroundColor(C.subLabel)
            }
            .padding(.horizontal, L.v(10, 3.2, 13))
            .frame(height: L.v(26, 7.5, 30))
            .background { CardGlassBox(radius: 999) }
            .overlay(Capsule().stroke(C.hairline, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
    }

    private var manageChip: some View {
        chip {
            Text("🛠")
            Text(Tr("管理"))
        } action: {
            path.append("manage")
        }
    }

    private var facesChip: some View {
        chip {
            Text("🙂")
            Text(Tr("人脸比对"))
        } action: {
            path.append("faces")
        }
    }

    private func chip<Content: View>(@ViewBuilder content: () -> Content, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: L.v(2, 1, 4)) { content() }
                .font(pf(L.v(12.5, 3.4, 13.5)))
                .foregroundColor(Color.dyn(0x17191C, 0xF2F2F7))
                .padding(.horizontal, L.v(10, 3.2, 13))
                .frame(height: L.v(28, 8, 32))
                .overlay(
                    Capsule().stroke(Color.dyn(0xE2E2E7, 0x333335), lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
    }

    private var promoRow: some View {
        Button {
            app.show(Tr("推荐位排在下一批"))
        } label: {
            HStack(spacing: L.v(10, 3.2, 13)) {
                SVGIcon(markup: I.coke, size: L.v(38, 11, 46), color: .white)
                    .frame(width: L.v(26, 7.6, 32), height: L.v(38, 11, 46))
                VStack(alignment: .leading, spacing: L.v(3, 1.2, 5)) {
                    Text(Tr("热卖 5000+"))
                        .font(pf(L.v(10.5, 2.9, 11.5)))
                        .foregroundColor(Color.dyn(0xE0393B, 0xFF8A8D))
                        .padding(.horizontal, L.v(5, 1.6, 7))
                        .background(RoundedRectangle(cornerRadius: 4).fill(Color.dyn(0xFFECEB, 0x4A1F20)))
                    Text(Tr("添加第1个作品"))
                        .font(pf(L.v(14, 3.9, 15.5)))
                        .foregroundColor(C.label)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.leading, L.v(16, 5, 19))
            .padding(.trailing, L.v(14, 4, 16))
            .frame(height: L.menuH)
            .background(Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
    }
}

struct SettingsView: View {
    @ObservedObject private var lang = LangStore.shared
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var busy = false
    @State private var showBg = false
    @State private var showBgPick = false
    @State private var showTheme = false

    @State private var hasPay = false
    @State private var showFeedback = false
    @State private var showTeen = false
    @State private var showCare = false
    @State private var showAbout = false
    @State private var showPairApprove = false
    @State private var showSwitchAccount = false

    @State private var realNameText = ""

    private var accountSubtitle: String {
        let p = (app.me?.phone ?? "").trimmingCharacters(in: .whitespaces)
        if !p.isEmpty { return maskPhone(p) }
        return app.me?.username ?? ""
    }
    @State private var showRealName = false
    @State private var showMyQR = false
    @State private var showPrivacy = false
    @State private var showNotify = false
    @State private var showGeneral = false
    @State private var showStorage = false

    @State private var storageText = ""
    @State private var showProfileEdit = false

    @State private var showDiag = false
    @State private var momentsOn = MomentsPref.isOn
    @State private var careOn = CareMode.on

    @State private var query = ""
    @State private var searchActive = false
    @FocusState private var searchFocus: Bool

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("设置"), back: { dismiss() })
            ZStack(alignment: .top) {
                ScrollView {
                    VStack(spacing: 0) {

                    settingsGroupHeader(Tr("账号"))
                    GroupCard {
                        settingLink(Tr("个人资料"), "", key: "profile")
                        HairLine(inset: 16)
                        settingLink(Tr("账号安全"), accountSubtitle, key: "account")
                        HairLine(inset: 16)
                        settingLink(Tr("个人信息与权限"), "", key: "selfperm")
                    }

                    settingsGroupHeader(Tr("通用"))
                    GroupCard {
                        settingLink(Tr("通知"), "", key: "notify")
                        HairLine(inset: 16)

                        settingLink(Tr("界面与显示"), "", key: "general")
                        HairLine(inset: 16)

                        HStack(spacing: 12) {
                            Text(Tr("朋友圈")).font(pf(16)).foregroundColor(C.label)
                            Spacer(minLength: 0)
                            Toggle("", isOn: Binding(
                                get: { momentsOn },
                                set: { v in
                                    momentsOn = v
                                    MomentsPref.set(v)
                                    app.show(v ? Tr("朋友圈已开启：去「发现」里就能看到")
                                               : Tr("朋友圈已关闭"))
                                }))
                                .labelsHidden()
                                .tint(C.green)
                        }
                        .padding(.horizontal, 16).frame(height: 52)
                        HairLine(inset: 16)

                        settingLink(Tr("朋友权限"), "", key: "privacy")
                        HairLine(inset: 16)

                        settingLink(Tr("存储空间"), storageText, key: "storage")
                        HairLine(inset: 16)

                        settingLink(Tr("更多"), "", key: "more")
                    }

                    settingsGroupHeader(Tr("功能"))
                    GroupCard {
                        settingLink(Tr("聊天"), "", key: "setchat")
                        HairLine(inset: 16)
                        settingLink(Tr("音视频通话"), "", key: "setcall")
                        HairLine(inset: 16)
                        settingLink(Tr("聊天记录管理"), "", key: "g.history")
                    }

                    settingsGroupHeader(Tr("帮助与关于"))

                    GroupCard {
                        settingLink(Tr("帮助与反馈"), "", key: "feedback")
                        HairLine(inset: 16)

                        Button { showDiag = true } label: {
                            HStack(spacing: 12) {
                                Text(Tr("诊断工具")).font(pf(17)).foregroundColor(C.label)
                                Spacer(minLength: 0)
                                Chevron(size: 9, line: 1.6).padding(.trailing, 3)
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 56)
                            .background(C.meCardBg)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        HairLine(inset: 16)

                        settingLink(Tr("关于我们 · 版本更新"), AppInfo.displayVersion + " · " + AppInfo.build, key: "about")
                    }

                    NavigationLink(value: "switch") {
                        HStack {
                            Text(Tr("切换账号"))
                                .font(pf(17))
                                .foregroundColor(C.label)
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(C.subLabel)
                        }
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(C.meCardBg)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 8)

                    Button {
                        busy = true
                        Task {
                            await app.logout()
                            busy = false
                        }
                    } label: {
                        Text(busy ? Tr("退出中…") : Tr("退出登录"))
                            .font(pf(17))
                            .foregroundColor(C.red)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(C.meCardBg)
                    }
                    .disabled(busy)
                    .padding(.top, 8)

                        Spacer().frame(height: 30)
                    }
                }
                .background(C.pageBg)
                .safeAreaInset(edge: .top, spacing: 0) {
                    Color.clear.frame(height: 52)
                }

                settingsSearchBar
                    .padding(.horizontal, 14)
                    .padding(.top, 8)

                if !trimmedQuery.isEmpty {
                    searchResultList
                        .background(C.pageBg)
                        .padding(.top, 54)
                }
            }
        }
        .background(C.pageBg.ignoresSafeArea(edges: .bottom))
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()

        .confirmationDialog(Tr("外观"), isPresented: $showTheme, titleVisibility: .visible) {
            Button(Tr("跟随系统")) { app.setAppearance("auto") }
            Button(Tr("羊脂白")) { app.setAppearance("light") }
            Button(Tr("石墨黑")) { app.setAppearance("dark") }
            Button(Tr("取消"), role: .cancel) { }
        }
        .sheet(isPresented: $showBgPick) {
            PhotoPicker { image in changeBg(image) }
        }
        .sheet(isPresented: $showDiag) {
            DiagView().environmentObject(app)
        }

        .task {
            hasPay = await API.shared.hasPayPassword()

            let rn = await API.shared.realNameStatus()
            realNameText = rn.verified ? Tr("已实名") : Tr("未实名")

            let used = await Task.detached(priority: .utility) {
                LocalStore.text(LocalStore.totalUsage())
            }.value
            storageText = used
        }
        .onAppear {
            momentsOn = MomentsPref.isOn
            careOn = CareMode.on
        }
        .onReceive(NotificationCenter.default.publisher(for: .chrisUIPrefsChanged)) { _ in
            momentsOn = MomentsPref.isOn
            careOn = CareMode.on
        }
    }

    private func changeBg(_ image: UIImage) {
        busy = true
        Task {
            if let url = try? await API.shared.uploadOriginal(image: image) {
                do {
                    try await API.shared.updateMeChecked(["chatBackground": url])
                    app.applyMyProfileFields(["chatBackground": url])
                } catch {
                    busy = false
                    app.show(Tr("聊天背景设置失败"))
                    return
                }
            }
            busy = false
        }
    }

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespaces) }

    private struct SettingSearchItem: Identifiable {
        let id = UUID()
        let title: String
        let sub: String
        let keywords: String
        var key: String? = nil
        var run: (() -> Void)? = nil
    }

    private var searchItems: [SettingSearchItem] {
        let items: [SettingSearchItem] = [
            SettingSearchItem(title: Tr("个人资料"), sub: "",
                              keywords: "个人资料 头像 昵称 名字 个人信息 资料", key: "profile"),
            SettingSearchItem(title: Tr("账号安全"), sub: accountSubtitle,
                              keywords: "账号 安全 账号与安全 手机号 手机 实名 认证 支付密码 支付 密码 安全锁 手势 声音锁 登录设备 设备 安全分 个人信息 资料",
                              key: "account"),
            SettingSearchItem(title: Tr("个人信息与权限"), sub: "",
                              keywords: "个人信息 权限 系统权限 授权 相册 相机 麦克风 位置", key: "selfperm"),
            SettingSearchItem(title: Tr("实名认证"), sub: realNameText,
                              keywords: "实名 认证 身份证 实名制", key: "realname"),
            SettingSearchItem(title: Tr("支付密码"), sub: hasPay ? Tr("已设置") : Tr("未设置"),
                              keywords: "支付密码 密码 设置密码 改密码 重置", key: "paypwd"),
            SettingSearchItem(title: Tr("安全锁（手势密码）"), sub: "",
                              keywords: "安全锁 手势密码 手势 锁", key: "gesture"),
            SettingSearchItem(title: Tr("声音锁"), sub: "",
                              keywords: "声音锁 声纹 声音", key: "voicelock"),
            SettingSearchItem(title: Tr("我的等级"), sub: "",
                              keywords: "等级 活跃天 成长 升级 图标", key: "level"),
            SettingSearchItem(title: Tr("安全分"), sub: "",
                              keywords: "安全分 评分 安全", key: "score"),
            SettingSearchItem(title: Tr("登录设备管理"), sub: "",
                              keywords: "登录设备 设备 手机 电脑 退出设备", key: "devices"),
            SettingSearchItem(title: Tr("未成年人模式"), sub: "",
                              keywords: "未成年人 青少年 防沉迷 伞 模式", key: "teen"),
            SettingSearchItem(title: Tr("关怀模式"), sub: careOn ? Tr("已开启") : Tr("未开启"),
                              keywords: "关怀 大字 字号 老年人 模式", key: "care"),
            SettingSearchItem(title: Tr("通知"), sub: "",
                              keywords: "新消息 通知 提醒 铃声 震动 免打扰", key: "notify"),
            SettingSearchItem(title: Tr("朋友权限"), sub: "",
                              keywords: "朋友权限 隐私 加我 好友 验证 朋友圈 通讯录", key: "privacy"),
            SettingSearchItem(title: Tr("界面与显示"), sub: "",
                              keywords: "界面与显示 通用 外观 深色 浅色 主题 界面语言 中文 英文", key: "general"),
            SettingSearchItem(title: Tr("更多"), sub: "",
                              keywords: "更多 未成年人 关怀 等级 安全分 登录设备 诊断", key: "more"),
            SettingSearchItem(title: Tr("聊天"), sub: "",
                              keywords: "聊天 聊天背景 语音变声 聊天记录 存储", key: "setchat"),
            SettingSearchItem(title: Tr("音视频通话"), sub: "",
                              keywords: "音视频通话 视频 语音 通话 来电", key: "setcall"),
            SettingSearchItem(title: Tr("聊天背景"), sub: "",
                              keywords: "聊天背景 背景 壁纸 图片", key: "chatbg"),
            SettingSearchItem(title: Tr("外观"), sub: "",
                              keywords: "外观 石墨黑 羊脂白 跟随系统 主题",
                              run: { showTheme = true }),
            SettingSearchItem(title: Tr("冬日主题"), sub: "",
                              keywords: "冬日 冬季 飘雪 下雪 节日主题 雪",
                              run: { showTheme = true }),
            SettingSearchItem(title: Tr("字体与字号"), sub: "",
                              keywords: "字体 字号 字型 大小 字体样式 font size", key: "g.font"),
            SettingSearchItem(title: Tr("界面语言"), sub: Lang.name,
                              keywords: "界面语言 语言 中文 英文 俄语 language", key: "language"),
            SettingSearchItem(title: Tr("帮助与反馈"), sub: "",
                              keywords: "帮助 反馈 意见 客服 投诉", key: "feedback"),
            SettingSearchItem(title: Tr("关于我们 · 版本更新"), sub: AppInfo.displayVersion + " · " + AppInfo.build,
                              keywords: "关于 版本 更新 检查更新 当前版本", key: "about"),
            SettingSearchItem(title: Tr("诊断工具"), sub: "",
                              keywords: "诊断 上报 日志 崩溃 机型 内存 缓存 网络", run: { showDiag = true }),
            SettingSearchItem(title: Tr("切换账号"), sub: "",
                              keywords: "切换账号 换号 登录 账号", key: "switch"),
            SettingSearchItem(title: Tr("退出登录"), sub: "",
                              keywords: "退出登录 退出 注销 登出", run: {
                                  busy = true
                                  Task {
                                      await app.logout()
                                      busy = false
                                  }
                              })
        ]

        return UIConfig.num("growthShow", 1) > 0 ? items : items.filter { $0.key != "level" }
    }

    private var matches: [SettingSearchItem] {
        let q = trimmedQuery.lowercased()
        guard !q.isEmpty else { return [] }
        return searchItems.filter {
            $0.title.lowercased().contains(q) || $0.keywords.lowercased().contains(q)
        }
    }

    private var settingsSearchBar: some View {
        HStack(spacing: 9) {

            ZStack {
                if !searchActive && query.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundColor(C.searchIcon)
                        Text(Tr("搜索"))
                            .font(pf(15))
                            .foregroundColor(C.searchIcon)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { searchFocus = true }
                }
                HStack(spacing: 8) {
                    if searchActive || !query.isEmpty {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundColor(C.searchIcon)
                    }
                    TextField("", text: $query)
                        .font(pf(15))
                        .focused($searchFocus)
                        .submitLabel(.search)
                    if !query.isEmpty {
                        Button { query = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 15))
                                .foregroundColor(C.searchIcon2)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .background {
                ZStack {
                    if scheme == .dark,
                       let themed = UIConfig.colorIfSet("searchBg") {
                        Capsule(style: .continuous)
                            .fill(themed)
                    }
                    GlassBackground(shape: Capsule(style: .continuous),
                                    opacity: 0.88,
                                    edgeAlpha: 0.55,
                                    shadow: false,
                                    seed: 0.28,
                                    native: true)
                }
            }

            if searchActive {
                Button {
                    query = ""
                    searchFocus = false
                } label: {
                    Text(Tr("取消")).font(pf(15)).foregroundColor(C.label)
                }
                .buttonStyle(.plain)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(.clear)
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.20 : 0.08),
            radius: 9,
            y: 3
        )
        .systemAnimation(.easeOut(duration: 0.16), value: searchActive)
        .onChange(of: searchFocus) { f in searchActive = f }
    }

    private var searchResultList: some View {
        ScrollView {
            VStack(spacing: 0) {
                if matches.isEmpty {
                    Text(Tr("没有找到") + "「\(trimmedQuery)」")
                        .font(pf(14))
                        .foregroundColor(C.subLabel)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 44)
                } else {
                    GroupCard {
                        ForEach(Array(matches.enumerated()), id: \.element.id) { idx, item in
                            searchResultRow(item)
                            if idx < matches.count - 1 { HairLine(inset: 16) }
                        }
                    }
                    .padding(.top, 4)
                }
                Spacer().frame(height: 30)
            }
        }
        .background(C.pageBg)
    }

    @ViewBuilder
    private func searchResultRow(_ item: SettingSearchItem) -> some View {
        if let key = item.key {
            NavigationLink(value: key) { searchRowLabel(item) }
                .buttonStyle(MenuPressStyle())
        } else {
            Button {
                searchFocus = false
                item.run?()
            } label: {
                searchRowLabel(item)
            }
            .buttonStyle(MenuPressStyle())
        }
    }

    private func searchRowLabel(_ item: SettingSearchItem) -> some View {
        HStack(spacing: 12) {
            Text(item.title).font(pf(17)).foregroundColor(C.label)
            Spacer(minLength: 0)
            if !item.sub.isEmpty {
                Text(item.sub).font(pf(15)).foregroundColor(C.subLabel).lineLimit(1)
            }
            Chevron(size: 9, line: 1.6).padding(.trailing, 3)
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .background(C.meCardBg)
        .contentShape(Rectangle())
    }

    private func settingRow(_ title: String, _ value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(title).font(pf(17)).foregroundColor(C.label)
                Spacer(minLength: 0)
                if !value.isEmpty {
                    Text(value).font(pf(15)).foregroundColor(C.subLabel)
                }
                Chevron(size: 9, line: 1.6).padding(.trailing, 3)
            }
            .padding(.horizontal, 16)
            .frame(height: 56)
            .background(C.meCardBg)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
    }

    private func settingsGroupHeader(_ text: String) -> some View {
        Text(text)
            .font(pf(13.5))
            .foregroundColor(Color.dyn(0x767676, 0x8F8F8F))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 18)
            .padding(.bottom, 7)
    }

    private func settingLink(_ title: String, _ value: String, key: String) -> some View {
        NavigationLink(value: key) {
            HStack(spacing: 12) {
                Text(title).font(pf(17)).foregroundColor(C.label)
                Spacer(minLength: 0)
                if !value.isEmpty {
                    Text(value).font(pf(15)).foregroundColor(C.subLabel)
                }
                Chevron(size: 9, line: 1.6).padding(.trailing, 3)
            }
            .padding(.horizontal, 16)
            .frame(height: 56)
            .background(C.meCardBg)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
    }
}
