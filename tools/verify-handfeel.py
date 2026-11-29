#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
SWIPE = (ROOT / "Sources" / "SwipeBack.swift").read_text(encoding="utf-8")
SEARCH = (ROOT / "Sources" / "SearchPage.swift").read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(encoding="utf-8")
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
NATIVE_CHAT_LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CHAT_DETAIL = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NAV_GLASS = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("handfeel verification failed: " + message)


require(
    "transaction.disablesAnimations = true" in MAIN
    and "withTransaction(transaction)" in MAIN,
    "tab selection must publish without an implicit page animation",
)
require(
    "SystemNavBackPressStyle" in MAIN
    and ".interactiveSpring(response: 0.20, dampingFraction: 0.86)" in MAIN
    and "UISelectionFeedbackGenerator().selectionChanged()" in MAIN,
    "navigation back must provide immediate press and selection feedback",
)
require(
    "opacity(configuration.isPressed ? 0.045 : 0)" in MAIN
    and ".scaleEffect(configuration.isPressed ? 0.992 : 1)" in MAIN
    and ".easeOut(duration: 0.08)" in MAIN,
    "shared menu rows must use restrained, immediate press feedback",
)
require(
    "response: 0.24, dampingFraction: 0.92" in SWIPE
    and "deadline: .now() + 0.14" in SWIPE
    and "impactOccurred(intensity: 0.65)" in SWIPE,
    "modal fallback back must settle within 140ms with one light confirmation",
)
require(
    "NativeInteractivePopEnabler()" in SWIPE
    and "nativeNavigationCanPop" in SWIPE
    and "if nativeNavigationCanPop(g.view?.window) { return false }" in SWIPE
    and "if nativeNavigationCanPop(v.window) { return false }" in SWIPE,
    "navigation-backed pages must defer edge-back to UIKit's native pop gesture",
)
require(
    "deadline: .now() + 0.22" in SEARCH
    and "deadline: .now() + 0.12" not in CONTACTS
    and CONTACTS.count("await Task.yield()") >= 2
    and "deadline: .now() + 0.12" in SIDEBAR,
    "keyboard, group creation and sidebar transitions must avoid visible waits",
)
require(
    'case "map": ComingSoonView(title: Tr("星轨地图"))' in DISCOVER
    and "StarWorldExperienceView()" not in DISCOVER
    and 'case "map": StarMapView()' not in DISCOVER,
    "the postponed 3D world must keep the legacy page retired",
)
require(
    "if table.refreshControl == nil" in NATIVE_CHAT_LIST
    and "private func revealInitialTableIfNeeded" in NATIVE_CHAT_LIST,
    "pull-to-refresh must attach only after the first native list layout",
)
require(
    "private var heightCache: [Item.ID: CGFloat]" in NATIVE_CHAT_LIST
    and "if let cached = heightCache[id] { return cached }" in NATIVE_CHAT_LIST
    and "let topState: CGFloat = y > 8 ? 1 : 0" in NATIVE_CHAT_LIST
    and "lastReportedOffsetY" not in NATIVE_CHAT_LIST
    and "lastReportedTopState = scrollView.contentOffset.y > 8 ? 1 : 0"
    in NATIVE_CHAT_LIST,
    "conversation scrolling must use cached native row heights and edge-only callbacks",
)
require(
    "if !ChatStressFixture.isActive {" in CHATS
    and "guard !Task.isCancelled, !ChatStressFixture.isActive else { return }"
    in CHATS,
    "local conversation stress measurements must be isolated from live polling",
)
require(
    CHATS.count(
        "app.prepareChatForImmediatePresentation(chat)\n"
        "                        path.append(chat)"
    ) >= 2
    and "app.prepareChatForImmediatePresentation(c)\n"
        "            await Task.yield()\n"
        "            guard !Task.isCancelled else { return }\n"
        "            path.append(c)" in CHATS,
    "created and deferred chats must enter with no fixed presentation delay",
)
require(
    "ChatThemeStore.shared.activate(chat.id)" in CHAT_DETAIL
    and "chatTheme.activate(chat.id)" not in CHAT_DETAIL,
    "chat appearance must be active before the first rendered frame",
)
time_start = CHAT_DETAIL.index("private func timeLine")
time_end = CHAT_DETAIL.index("private func recallLine", time_start)
time_line = CHAT_DETAIL[time_start:time_end]
require(
    ".fixedSize(horizontal: true, vertical: false)" in time_line
    and "NativeGlassControlMaterial()" in time_line
    and "adaptiveSystemSurface.opacity(" in time_line
    and ".fill(adaptiveSystemSurface)" not in time_line,
    "chat timestamps must use intrinsic width and the lightweight 0617 row glass",
)
require(
    "NativeTopGlassMask(active: chatTopScrolled > 0," in CHATS
    and "NativeScrollEdgeElementBridge(" not in CHATS
    and "NativeChatsTopEdgeChrome" not in NAV_GLASS
    and "value: scrolled > 0" not in NAV_GLASS,
    "the chats top chrome must keep the opaque fallback without scroll-edge deformation",
)
require(
    "lightweight: true" in CHATS
    and "if !lightweight && hasAnimatedWeather" in (
        ROOT / "Sources" / "MallFloor.swift"
    ).read_text(encoding="utf-8")
    and "animated: !lightweight" in (
        ROOT / "Sources" / "MallFloor.swift"
    ).read_text(encoding="utf-8"),
    "the conversation pull-down weather scene must stay static and lightweight",
)

print("handfeel: passed")
