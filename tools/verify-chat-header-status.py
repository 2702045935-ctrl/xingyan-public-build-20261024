#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
ORBIT = (ROOT / "Sources" / "ChatConnectionOrbit.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat header status verification failed: " + message)


for state in (
    "case connecting",
    "case collecting",
    "case refreshing",
    "case updating",
    "case offline",
    "case live",
    "case updated",
):
    require(state in CHATS, "missing header state: " + state)

header_start = CHATS.index("private var chatTopHeader: some View")
header_end = CHATS.index("private var nativeUnreadTotalBadge", header_start)
HEADER = CHATS[header_start:header_end]

require(
    "displayedChatHeaderTitle" in HEADER
    and 'Text(displayedChatHeaderTitle)' in HEADER
    and "systemTextFont(" in HEADER
    and "34," in HEADER
    and "relativeTo: .largeTitle" in HEADER
    and ".bold" in HEADER
    and "if chatHeaderShowsStatusTitle" in HEADER
    and ".padding(.trailing, 152)" in HEADER
    and "chatHeaderStatus" in HEADER
    and "ChatConnectionOrbit(" not in HEADER
    and "Image(systemName: \"magnifyingglass\")" in HEADER
    and "showSearch = true" in HEADER
    and "打开账户侧边栏" in HEADER
    and "name: .chrisOpenAccountSidebar" in HEADER
    and "Avatar(" in HEADER
    and "path: app.me?.avatarPath ?? \"\"" in HEADER
    and "ProgressView()" not in HEADER,
    "the conversation page must keep its original large leading title with "
    "connection, collection, refresh, sync and offline feedback directly "
    "inside the top header",
)
status_start = CHATS.index("private var chatHeaderStatus: some View")
status_end = CHATS.index("private var chatHeaderShowsStatusTitle", status_start)
STATUS = CHATS[status_start:status_end]
require(
    "Text(chatHeaderState.title)" in STATUS
    and "systemTextFont(" in STATUS
    and "34," in STATUS
    and "relativeTo: .largeTitle" in STATUS
    and ".frame(maxWidth: .infinity, alignment: .leading)" in STATUS
    and "ChatConnectionOrbit(" in STATUS
    and "state: chatHeaderState.indicatorState" in STATUS
    and "duration: chatHeaderState.orbitDuration" in STATUS
    and ".frame(width: 26, height: 26)" in STATUS
    and "case .live, .updated:" in CHATS
    and "return headerFlashState != nil" in CHATS,
    "all connection states must occupy the exact same large-title slot "
    "instead of a second line or external status view",
)
require(
    "final class ChatConnectionOrbitView: UIView" in ORBIT
    and "ChatConnectionOrbit(" in CHATS
    and "duration: chatHeaderState.orbitDuration" in CHATS
    and ".id(chatHeaderState)" in CHATS
    and ".transition(\n                            .asymmetric(" in CHATS
    and ".interactiveSpring(" in CHATS
    and "enum ChatConnectionIndicatorState: Equatable" in ORBIT
    and 'case .offline: return "wifi.slash"' in ORBIT
    and 'case .live, .updated: return "checkmark"' in ORBIT
    and "private let glassView = UIVisualEffectView(effect: nil)" in ORBIT
    and "nativeSystemGlassEffect(" in ORBIT
    and "interactive: false" in ORBIT
    and "UIAccessibility.isReduceTransparencyEnabled" in ORBIT
    and "@Environment(\\.accessibilityReduceMotion)" in ORBIT
    and "animated: !reduceMotion" in ORBIT
    and 'CAKeyframeAnimation(keyPath: "strokeEnd")' in ORBIT
    and "CASpringAnimation(keyPath: \"transform.scale\")" in ORBIT
    and "orbitStrokeEnd" in ORBIT
    and "addWorkingAnimations(" in ORBIT
    and "addConfirmationAnimations(" in ORBIT
    and "addOfflineEntrance()" in ORBIT
    and "removeAllAnimations()" in ORBIT
    and "CAMediaTimingFunction(name: .linear)" in ORBIT
    and "Timer(" not in ORBIT
    and "CADisplayLink" not in ORBIT,
    "the title status must use one restrained native Core Animation orbit "
    "inside real system glass, with state-specific liquid motion, terminal "
    "confirmation bloom, offline entrance, spring crossfade and no timer",
)
require(
    "private func updateHeaderFlash(_ state: ChatHeaderState)" in CHATS
    and "case .live, .updated:" in CHATS
    and "headerFlashState = nil" in CHATS
    and ".onChange(of: chatHeaderState)" in CHATS
    and "updateHeaderFlash(chatHeaderState)" not in CHATS
    and "updateHeaderFlash(state)" in CHATS,
    "terminal connected/updated states must flash once and restore the brand title",
)
on_change_start = CHATS.index(".onChange(of: chatHeaderState)")
on_appear_start = CHATS.rfind(".onAppear", 0, on_change_start)
on_disappear_start = CHATS.index(".onDisappear", on_change_start)
on_receive_start = CHATS.index(".onReceive(Realtime.shared.$event)", on_disappear_start)
APPEARANCE = CHATS[on_appear_start:on_change_start]
DISAPPEARANCE = CHATS[on_disappear_start:on_receive_start]
require(
    "updateHeaderFlash(" not in APPEARANCE
    and "headerFlashState = nil" in DISAPPEARANCE,
    "returning from a chat must not replay the live connection flash, and "
    "leaving the page must clear any interrupted flash",
)
require(
    'Text(app.syncing ? "正在同步…" : "同步完成")' not in MAIN
    and "Capsule().fill(C.cardBg.opacity(0.96))" not in MAIN,
    "connection and sync state must not render as a second floating banner "
    "outside the chat title",
)
require(
    "python3 tools/verify-chat-header-status.py" in WORKFLOW,
    "chat header status behavior must stay in the iOS build gate",
)

print("chat-header-status: passed")
