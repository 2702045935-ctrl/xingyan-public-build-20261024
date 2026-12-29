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
CHAT_TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
PREWARM = (ROOT / "Sources" / "NativeScrollPrewarm.swift").read_text(
    encoding="utf-8"
)
NATIVE_STATIC = (ROOT / "Sources" / "NativeStaticList.swift").read_text(
    encoding="utf-8"
)
STRESS_CONTACTS = (ROOT / "Sources" / "NativeStressContactList.swift").read_text(
    encoding="utf-8"
)
MOMENT_FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(
    encoding="utf-8"
)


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
    and ".xPressFeedback(" in MAIN
    and "SystemHaptics.selection()" in MAIN,
    "navigation back must provide immediate press and selection feedback",
)
require(
    "opacity(configuration.isPressed ? 0.045 : 0)" in MAIN
    and ".xPressFeedback(" in MAIN
    and "scale: 0.993" in MAIN,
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
    "including: (\n"
    "                        focused || panel != .none\n"
    "                    ) ? .all : .none" in CHAT_DETAIL
    and "guard focused || panel != .none else { return }" in CHAT_DETAIL,
    "chat detail drag-to-dismiss must stay out of the gesture arena while "
    "no keyboard or panel is open so the native left-edge pop remains live",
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
    "if !StressChatWindow.isActive {" in CHATS
    and "guard !Task.isCancelled, !StressChatWindow.isActive else { return }"
    in CHATS,
    "local conversation stress measurements must be isolated from live polling",
)
require(
    "app.prepareChatForImmediatePresentation(chat)\n"
    "        chatRouteStack = [chat.id]\n"
    "        var singleChatRoute = NavigationPath()" in CHATS
    and CHATS.count("pushChatRoute(chat)") >= 3
    and "pushChatRoute(c)" in CHATS,
    "every chat entry must use the same immediate, idempotent route",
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
    "nativeMessageTime(message.createdAt)" in time_line
    and ".lineLimit(1)" in time_line
    and "TimeFmt.messageTimestamp(date)" in CHAT_DETAIL
    and "NativeGlassControlMaterial()" in time_line
    and "adaptiveSystemSurface.opacity(" in time_line
    and ".fill(adaptiveSystemSurface)" not in time_line,
    "chat timestamps must use native localized time and lightweight row glass",
)
require(
    "NativeTopGlassMask" not in CHATS
    and "NativeScrollEdgeElementBridge(" in CHATS
    and "NativeChatListScrollRegistry.shared.chats" in CHATS
    and "showsNativeTopEdgeEffect: true" in CHATS
    and "NativeChatsTopEdgeChrome" not in NAV_GLASS
    and "value: scrolled > 0" not in NAV_GLASS,
    "the chats top chrome must use the always-mounted native scroll edge",
)

require(
    "MallSkyBackground(" not in CHATS,
    "weather rendering must stay isolated from the conversation list",
)
require(
    "enum NativeScrollPrewarmer" in PREWARM
    and "NSMapTable<UIScrollView, State>" in PREWARM
    and "scrollView.layoutIfNeeded()" in PREWARM
    and "state.runway?()" in PREWARM
    and "scrollView.layer.displayIfNeeded()" in PREWARM
    and "CATransaction.flush()" in PREWARM
    and "setContentOffset(" not in PREWARM
    and "scrollView.contentOffset =" not in PREWARM,
    "scroll warm-up must pre-layout visible cells, prefetch the next native "
    "runway and flush layers without moving content",
)
require(
    "NativeScrollPrewarmer.schedule(" in NATIVE_CHAT_LIST
    and "warmAvatarRunway" in NATIVE_CHAT_LIST
    and "runway:" in NATIVE_CHAT_LIST
    and "NativeScrollPrewarmer.schedule(" in NATIVE_STATIC
    and "NativeScrollPrewarmer.schedule(" in STRESS_CONTACTS
    and "prewarmContactRunway" in STRESS_CONTACTS
    and "UICollectionViewDataSourcePrefetching" in STRESS_CONTACTS
    and "scheduleContactsPrewarm(snapshot)" in CONTACTS
    and "ImageStore.shared.prefetchAvatars(avatarPaths)" in CONTACTS
    and "NativeScrollPrewarmer.schedule(" in NAV_GLASS
    and "NativeScrollPrewarmer.schedule(" in MOMENT_FEED
    and "prewarmFirstDragRunway" in MOMENT_FEED,
    "chats, contacts, static lists and moments must all warm the first "
    "scroll frame before the drag starts",
)
require(
    "self.scheduleScrollPrewarm(on: collection)" in CHAT_TIMELINE
    and "NativeScrollPrewarmer.schedule(" in CHAT_TIMELINE
    and "self.prewarmVisibleRunway(collection)" in CHAT_TIMELINE
    and "fingerprint: \"chat-timeline:" in CHAT_TIMELINE
    and "requestOlder()" not in CHAT_TIMELINE[
        CHAT_TIMELINE.index("private func scheduleScrollPrewarm"):
        CHAT_TIMELINE.index("private func updateBouncePolicy")
    ],
    "chat detail must flush the initial viewport and warm nearby bubble "
    "heights without triggering history paging",
)
require(
    "private var lastRefreshProgress: CGFloat = 0" in NATIVE_CHAT_LIST
    and "if abs(refreshProgress - lastRefreshProgress) >= 0.01" in NATIVE_CHAT_LIST
    and "let paths = collection.indexPathsForVisibleItems" in CHAT_TIMELINE
    and "guard !olderInFlight, !olderAwaitingApply," in CHAT_TIMELINE
    and "!olderRunwayPending,\n                  let collection else { return }"
    in CHAT_TIMELINE,
    "list scroll callbacks must avoid redundant refresh-layer updates, "
    "visible-path reads and pending-page checks while a drag is active",
)
require(
    "bottomBlurView.layer.zPosition = 10_001" in MOMENT_FEED
    and "table.bringSubviewToFront(bottomBlurView)" not in MOMENT_FEED
    and "CATransaction.setDisableActions(true)" in MOMENT_FEED
    and "if bottomBlurMask.frame != bottomBlurView.bounds" in MOMENT_FEED,
    "moments viewport blur must stay above reused rows through z-order and "
    "disable implicit layer actions instead of reordering subviews each frame",
)
require(
    "private var holdToTalkIdleFill: Color" in SEARCH
    and "Color.dyn(0xFFFFFF, 0x000000)" in SEARCH
    and "holdToTalkIdleFill.opacity(" in SEARCH
    and "NativeMediaGlassSurface(" in SEARCH
    and "private struct SearchVoiceWaveform: View" in SEARCH
    and "let level = dictation.listening ? dictation.level : 0" in SEARCH
    and "SearchVoiceWaveform(" in SEARCH
    and "let listeningWidth = min(226, max(190, L.width * 0.55))" in SEARCH
    and "min(178, max(156, L.width * 0.44))" in SEARCH
    and "voiceCancel\n                    ? 0.965\n                    : (voiceHolding ? 1.015 : 1)" in SEARCH
    and "GroupInviteVisual.accent" in SEARCH
    and "Color(hex: 0xE5484D)" in SEARCH
    and ".interactiveSpring(" in SEARCH,
    "the search hold-to-talk capsule must stay compact at rest, expand "
    "through one native spring, render live volume bars and a level-driven "
    "half arc in native glass, and keep restrained jade/red states",
)

print("handfeel: passed")
