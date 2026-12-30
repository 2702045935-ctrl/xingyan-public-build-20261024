#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
SWITCH = (ROOT / "Sources" / "SwitchAccountView.swift").read_text(encoding="utf-8")
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(encoding="utf-8")
SETTINGS = (ROOT / "Sources" / "AppleSettingsView.swift").read_text(
    encoding="utf-8"
)
MUSIC = (
    ROOT / "Modules" / "MusicFeature" / "MusicShare.swift"
).read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("account-switch-readiness verification failed: " + message)


start = APP.index("func quickLogin(")
end = APP.index("func contact(for id: String)", start)
block = APP[start:end]
require(
    "let cachedChats = LocalStore.cachedChatList(userId: user.id)" in block
    and "if !cachedChats.isEmpty { chats = cachedChats }" in block,
    "the target account's cached conversation list must hydrate before navigation",
)
require(
    "if switchingAccount,\n"
    "           let username,\n"
    "           !username.isEmpty,\n"
    "           let cached = AppState.cachedUser(username: username)" in block
    and "me = cached" in block
    and "contacts = Self.cachedContacts(userId: cached.id)" in block
    and block.index("me = cached") < block.index("let epoch = accountEpoch")
    and "if let session = try? await API.shared.session()" in block,
    "account switching must render cached identity before session verification",
)
require(
    "if switchingAccount {" in block
    and "Realtime.shared.start()" in block
    and "Task {" in block
    and block.index("if switchingAccount {")
    < block.index("Task {", block.index("if switchingAccount {"))
    < block.index("return true", block.index("if switchingAccount {"))
    < block.rindex("await refreshAll()"),
    "account switching must return after cached chats and refresh the home data in background",
)
require(
    "let ok = await app.quickLogin(token: saved," in SWITCH
    and "switchingAccount: true" in SWITCH
    and "if ok {\n                dismiss()" in SWITCH,
    "the account picker must dismiss as soon as the target identity is ready",
)
require(
    "private var nativeBody: some View {\n        List {" in SWITCH
    and ".listStyle(.insetGrouped)" in SWITCH
    and ".scrollContentBackground(.hidden)" in SWITCH
    and ".environment(\\.defaultMinListRowHeight, 52)" in SWITCH
    and 'accountSectionHeader(Tr("当前账号"))' in SWITCH
    and 'accountSectionHeader(Tr("其他账号"))' in SWITCH
    and 'accountSectionHeader(Tr("账号管理"))' in SWITCH
    and "private func nativeAccountRow(_ account: SavedAccount)" in SWITCH
    and "private var addAccountRow: some View" in SWITCH
    and "swipeActions(edge: .trailing" in SWITCH
    and ".contextMenu {" in SWITCH
    and ".navigationBarTitleDisplayMode(.large)" in SWITCH
    and "private var accountCanvas: Color" in SWITCH
    and "private var accountCardFill: Color" in SWITCH
    and "AppSemanticColor.surface" in SWITCH
    and "private var switchAccent: Color { AppSemanticColor.highlight }" in SWITCH
    and "private var switchingOverlay: some View" in SWITCH
    and "ProgressView()\n                        .controlSize(.regular)\n                        .tint(switchAccent)"
    in SWITCH
    and ".contextMenu {" in SWITCH
    and "Image(systemName: \"checkmark\")" in SWITCH
    and "switchAccent" in SWITCH
    and ".overlay {\n            accountWatermark" not in SWITCH
    and 'app.show(Tr("已移除")' not in SWITCH,
    "the account picker must use the native inset-grouped account list with "
    "separate current/other/manage sections and swipe-to-remove rows",
)
require(
    "static let maxCount = 5" in (ROOT / "Sources" / "Core.swift").read_text(
        encoding="utf-8"
    )
    and "已保存满 5 个身份，新增时请先移除旧账号" in SWITCH,
    "this device must retain up to five saved identities",
)
require(
    "private var accountSwitchRow: some View" in SIDEBAR
    and "showAccounts.toggle()" in SIDEBAR
    and "private var inlineAccountSwitcher: some View" in SIDEBAR
    and "private func inlineAccountRow(_ account: SavedAccount)" in SIDEBAR
    and "private func switchSidebarAccount(_ account: SavedAccount)" in SIDEBAR
    and "switchingAccount = account.username" in SIDEBAR
    and "app.quickLogin(" in SIDEBAR
    and ".fullScreenCover(isPresented: $showAccounts)" not in SIDEBAR
    and ".sheet(isPresented: $showAccounts)" not in SIDEBAR
    and "SwitchAccountView(standalonePresentation: true)" not in SIDEBAR,
    "the sidebar must switch saved accounts inline on the current screen "
    "without presenting the standalone account page",
)
require(
    "SwitchAccountView()" in SETTINGS
    and "NavigationLink {" in SETTINGS,
    "the settings entry must keep opening the full account-switch page",
)
require(
    "python3 tools/verify-account-switch-readiness.py" in WORKFLOW,
    "account switch responsiveness must run in the iOS gate",
)

transition_start = APP.index("private func beginAccountTransition()")
transition_end = APP.index("private func beginChatHydration", transition_start)
transition = APP[transition_start:transition_end]
require(
    "accountEpoch += 1\n        MusicPlayer.shared.resetForAccountChange()"
    in transition
    and "queue.removeAll()" in MUSIC
    and "adaptiveRecommendations = false" in MUSIC
    and "prefetchedTracks.removeAll()" in MUSIC
    and "public func resetForAccountChange()" in MUSIC
    and "playbackGeneration &+= 1" in MUSIC
    and "guard self.playbackGeneration == generation" in MUSIC
    and "self.current?.id == t.id" in MUSIC,
    "switching accounts must stop the global audio player immediately, clear "
    "the old playback queue and invalidate pending stream fallbacks",
)

print("account-switch-readiness: passed")
