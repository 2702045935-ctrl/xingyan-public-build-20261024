#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
SHEET = (ROOT / "Sources" / "UnreadAggregateSheet.swift").read_text(
    encoding="utf-8"
)
L10N = (ROOT / "Sources" / "L10n.swift").read_text(encoding="utf-8")
RU = (ROOT / "Sources" / "L10nRussian.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("unread aggregate verification failed: " + message)


require(
    "var onUnreadLongPress: (() -> Void)? = nil" in TAB
    and "TabBarTouchLayer(" in TAB
    and "minimumPressDuration: 0.42" in TAB
    and "dockPress" in TAB
    and "onLongPressBegan" in TAB
    and "dockLongPressBegan" in TAB
    and "shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer\n"
        "    ) -> Bool {\n        true\n    }" in TAB
    and "handleDockLongPressBegan" in TAB
    and "if index == 0" in TAB
    and "SystemHaptics.light()" in TAB
    and "onUnreadLongPress?()" in TAB
    and "handleDockSlide" in TAB
    and "finishDockSlide" in TAB
    and "TabBarTouchLayer(" in (
        ROOT / "Sources" / "MainTab.swift"
    ).read_text(encoding="utf-8"),
    "the first dock item must keep long press on both the iOS 26 native tab "
    "bar and the pre-iOS 26 fallback without changing its visual hierarchy",
)
require(
    "@State private var showUnreadAggregate = false" in MAIN
    and MAIN.count("onUnreadLongPress: {") == 2
    and MAIN.count("showUnreadAggregate = true") >= 2
    and ".sheet(isPresented: $showUnreadAggregate)" in MAIN
    and "UnreadAggregateSheet()" in MAIN
    and ".environmentObject(app)" in MAIN,
    "the dock long press must present the unread aggregate from the shared app state",
)
require(
    "struct UnreadAggregateSheet: View" in SHEET
    and "app.chats.filter { $0.unreadCount > 0 }" in SHEET
    and "LazyVStack(spacing: 0)" in SHEET
    and "RoundedRectangle(\n                                cornerRadius: 20" in SHEET
    and ".presentationDetents([.fraction(0.52), .large])" in SHEET
    and ".presentationDragIndicator(.visible)" in SHEET
    and ".presentationBackgroundInteraction(\n                    .enabled(upThrough: .fraction(0.52))" in SHEET
    and "UnreadBadgeText.value(chat.unreadCount)" in SHEET
    and "Color(uiColor: .systemRed)" in SHEET
    and "frame(minWidth: 18, minHeight: 18)" in SHEET
    and "group: isGroup" in SHEET
    and "XDesignPressStyle(scale: 0.94)" in SHEET
    and ".xPressFeedback(" in SHEET
    and "app.openChatViaList(selected)" in SHEET
    and "ChatUnreadKernel" not in SHEET
    and "markChatRead" not in SHEET,
    "the aggregate must be an Apple-style read-only inset-grouped sheet that "
    "opens the selected conversation without mutating unread state",
)
for phrase in ["未读消息", "没有未读消息", "所有会话都已读完"]:
    require(
        '"' + phrase + '"' in L10N and '"' + phrase + '"' in RU,
        "unread aggregate copy must be localized: " + phrase,
    )
require(
    "python3 tools/verify-unread-aggregate.py" in WORKFLOW,
    "unread aggregate regression must run in the iOS gate",
)

print("unread-aggregate: passed")
