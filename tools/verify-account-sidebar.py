#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("account sidebar verification failed: " + message)


require(
    "static let maxWidth: CGFloat = 320" in SIDEBAR
    and "static let minimumTrailingReveal: CGFloat = 48" in SIDEBAR
    and "static func panelWidth(for containerWidth: CGFloat)" in SIDEBAR
    and "containerWidth - minimumTrailingReveal" in SIDEBAR
    and "static let cornerRadius: CGFloat = 28" in SIDEBAR
    and "struct AccountSidebarShape: Shape" in SIDEBAR,
    "account sidebar must remain a 320-point overlay with visible main-page reveal",
)
require(
    "static let rowHeight: CGFloat = 54" in SIDEBAR
    and "static let avatarSize: CGFloat = 60" in SIDEBAR
    and "static let cardRadius: CGFloat = 18" in SIDEBAR
    and "private var accountList: some View" in SIDEBAR
    and "private var inlineAccountSwitcher: some View" in SIDEBAR
    and SIDEBAR.count("ScrollView(showsIndicators: false)") >= 2
    and "private func sectionTitle(_ title: String)" in SIDEBAR
    and 'sectionTitle(Tr("最近使用"))' in SIDEBAR
    and 'sectionTitle(Tr("快捷"))' in SIDEBAR
    and 'sectionTitle(Tr("管理"))' in SIDEBAR
    and 'sectionTitle(Tr("选择账号"))' in SIDEBAR
    and "private var footer: some View" in SIDEBAR,
    "account sidebar must keep the fixed identity, fixed footer and native "
    "iOS 27 grouped account and settings sections in a stable overlay scroll view",
)
require(
    "if !recentGames.isEmpty" not in SIDEBAR
    and "@State private var gameCatalog: [MiniApp]" in SIDEBAR
    and "private var recentActivityGroup: some View" in SIDEBAR
    and "private var playedGamesPanel: some View" in SIDEBAR
    and "GameRecentStore.ids.compactMap" in SIDEBAR
    and "let displayedGames = recentGames.isEmpty\n            ? Array(gameCatalog.prefix(3))\n            : Array(recentGames.prefix(3))"
    in SIDEBAR
    and "ForEach(displayedGames)" in SIDEBAR
    and "MiniAppArtwork(app: game, preferIcon: true" in SIDEBAR
    and "GameWebPage(game: game)" in SIDEBAR
    and "GamesPageView()" in SIDEBAR,
    "the game category must stay visible with recent or recommended games and "
    "launch directly from the shared catalog",
)
require(
    "if !musicLibrary.recents.isEmpty" in SIDEBAR
    and "private var listenedMusicPanel: some View" in SIDEBAR
    and "@ObservedObject private var musicLibrary = MusicLibrary.shared" in SIDEBAR
    and "Array(musicLibrary.recents.prefix(3))" in SIDEBAR
    and "private func playRecentMusic(_ recent: MusicRecent)" in SIDEBAR
    and "MusicSheet.shared.open(track)" in SIDEBAR
    and "ListenView(onLeave: { showMusic = false })" in SIDEBAR,
    "frequently listened music must appear in the sidebar and resume playback "
    "from the shared music library",
)
require(
    "if !recentMiniApps.isEmpty" in SIDEBAR
    and "private var recentMiniAppsPanel: some View" in SIDEBAR
    and "MiniAppRecentStore.ids.compactMap" in SIDEBAR
    and "MiniAppArtwork(app: mini, preferIcon: true" in SIDEBAR
    and "app.launchMiniApp(mini)" in SIDEBAR
    and "MiniAppsView(modal: true)" in SIDEBAR
    and "await refreshRecentMiniApps()" in SIDEBAR,
    "mini apps must be a separate sidebar category with recent launches and "
    "a full catalog entry",
)
require(
    "private var recentActivityGroup: some View" in SIDEBAR
    and SIDEBAR.count('.accessibilityLabel(Tr("更多"))') >= 3
    and SIDEBAR.count(".frame(minHeight: 60)") >= 3
    and SIDEBAR.count(".frame(width: 28, height: 44)") >= 3
    and "private struct AccountSidebarPreviewPressStyle" in SIDEBAR
    and "route { showGames = true }" in SIDEBAR
    and "route { showMusic = true }" in SIDEBAR
    and "route { showMiniApps = true }" in SIDEBAR,
    "each recent category must use one native grouped-list row with direct "
    "launchers and an accessible More destination",
)
require(
    "AccountSidebarOverlay(" in MAIN
    and ".onReceive(NotificationCenter.default.publisher(for: .chrisOpenAccountSidebar))" in MAIN
    and 'id: "switch-account"' in CHATS
    and "name: .chrisOpenAccountSidebar" in CHATS
    and 'accessibilityLabel(Tr("打开账户侧边栏"))' in CHATS
    and "Avatar(\n                        path: app.me?.avatarPath ?? \"\"" in CHATS
    and "showAccounts = true" not in CHATS
    and ".sheet(isPresented: $showAccounts)" not in CHATS,
    "the original avatar button and compose-menu account switch must both "
    "open the global non-full-screen account drawer",
)
require(
    "isOpen ? dragTranslation : -width - 24" in SIDEBAR
    and "horizontal < -72 || velocity < -520" in SIDEBAR
    and ".simultaneousGesture(" in SIDEBAR
    and ".allowsHitTesting(isOpen)" in SIDEBAR,
    "the drawer must support scrim dismissal and a restrained swipe-close gesture",
)
require(
    "AccountSidebarConversationRail" not in SIDEBAR
    and "AccountSidebarAvatarRail" not in SIDEBAR
    and "private var accountScrim: Color" in SIDEBAR
    and "scheme == .dark ? Color.black.opacity(0.18) : Color.clear" in SIDEBAR
    and "accountScrim\n                    .ignoresSafeArea()" in SIDEBAR,
    "the dark scrim must share the black canvas while the real conversation stays revealed",
)
require(
    "static func panelWidth(for containerWidth: CGFloat)" in SIDEBAR
    and "static func contentPush(for containerWidth: CGFloat)" in SIDEBAR
    and "showAccountSidebar" in MAIN
    and "? AccountSidebarMetrics.contentPush(for: L.width)" in MAIN,
    "opening the drawer must push the active conversation page by the sidebar width",
)
require(
    "private struct AccountSidebarFlowLight" not in SIDEBAR
    and ".repeatForever(autoreverses: true)" not in SIDEBAR
    and "NativeMediaGlassSurface(" not in SIDEBAR
    and "let liquidGlass" not in SIDEBAR
    and "NativeFrostedHeaderMaterial(chrome: false)" in SIDEBAR
    and "NativeUltraThinFrostedSurface(" in SIDEBAR
    and "NativeGlassHeaderMaterial(forcedDark: false)" not in SIDEBAR
    and "panelTint" in SIDEBAR
    and "sidebarWallpaperGhost" in SIDEBAR
    and "RemoteImage(" in SIDEBAR
    and "usesWallpaperCache: true" in SIDEBAR
    and "private var sidebarBase: Color" in SIDEBAR
    and "Color.dyn(0xF7F5F2, 0x151517)" in SIDEBAR
    and "Color.dyn(0xFFFFFC, 0x1E1F22)" in SIDEBAR
    and "Color(hex: 0x151517).opacity(0.94)" in SIDEBAR
    and "Color(hex: 0xF7F5F2).opacity(0.94)" in SIDEBAR
    and "private var cardStroke: Color" in SIDEBAR
    and "private var panelSheen: LinearGradient" in SIDEBAR
    and "private var cardSheen: LinearGradient" in SIDEBAR
    and "private var cardShadow: Color" in SIDEBAR
    and "private var panelRim: Color" in SIDEBAR
    and SIDEBAR.count(".stroke(cardStroke, lineWidth: 0.5)") >= 3
    and "(scheme == .dark ? 0.035 : 0.055)" in SIDEBAR
    and "(scheme == .dark ? 0.34 : 0.54)" in SIDEBAR
    and "(scheme == .dark ? 0.90 : 0.94)" in SIDEBAR
    and "(scheme == .dark ? 0.06 : 0.12)" in SIDEBAR
    and "sidebarWallpaperGhost\n                    .opacity"
    in SIDEBAR
    and "private var recentActivityGroup: some View" in SIDEBAR
    and "private func sectionTitle(_ title: String)" in SIDEBAR
    and "private func actionGroup<Content: View>" in SIDEBAR
    and "panelColorGlow" not in SIDEBAR
    and SIDEBAR.count("LinearGradient(") >= 3
    and "systemTextFont(" in SIDEBAR
    and "active: isOpen" in SIDEBAR
    and "level: 0" in SIDEBAR,
    "the sidebar must keep lunar #151517 and soft-white #F7F5F2 as its "
    "resolved base, with cool graphite grouped cards, restrained system "
    "frost, subtle card rims, clean separators and only a faint wallpaper layer",
)
require(
    ".frame(width: 28, height: 28)" in SIDEBAR
    and ".symbolRenderingMode(.hierarchical)" in SIDEBAR
    and "RoundedRectangle(cornerRadius: 7, style: .continuous)" not in SIDEBAR
    and "SupportView()" in SIDEBAR
    and "FeedbackView()" not in SIDEBAR,
    "sidebar actions must use system icon tiles and one unified help center",
)
require(
    "struct AccountSidebarPressStyle: ButtonStyle" in SIDEBAR
    and "configuration.isPressed" in SIDEBAR
    and "Color.primary.opacity(" in SIDEBAR
    and "struct AccountSidebarShape: Shape" in SIDEBAR,
    "sidebar material and press states must use the shared restrained surface system",
)
require(
    "private enum AccountSidebarActionTone" in SIDEBAR
    and "private func sidebarActionGlyph" in SIDEBAR
    and ".symbolRenderingMode(.hierarchical)" in SIDEBAR
    and "private var profileAvatar: some View" in SIDEBAR
    and "NativeGlassControlMaterial(" in SIDEBAR
    and "NativeUltraThinFrostedSurface(" in SIDEBAR
    and ".interactiveSpring(" in SIDEBAR
    and ".scaleEffect(" in SIDEBAR
    and "private var panelRim: Color" in SIDEBAR
    and "cardSheen" in SIDEBAR
    and "cardShadow" in SIDEBAR
    and "statusTint" in SIDEBAR
    and "current ? .isSelected : .isButton" in SIDEBAR,
    "the iOS 27 sidebar must layer liquid-glass controls, tinted glyph "
    "tiles, a glass avatar halo, selected-account state and native spring "
    "press feedback instead of flat placeholder surfaces",
)
require(
    "python3 tools/verify-account-sidebar.py" in WORKFLOW,
    "the account sidebar regression must run in the iOS gate",
)

print("account-sidebar: passed")
