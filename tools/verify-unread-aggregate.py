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
    and "private func installButtonPressRecognizers()" in TAB
    and "chris.dock.button.press" in TAB
    and "private func emitLongPressBegan(" in TAB
    and "lastPressBeganIndex == index" in TAB
    and "private func handleButtonDockPress(" in TAB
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
    and "LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders])" in SHEET
    and "private var aggregateNavigationBar: some View" in SHEET
    and "private func aggregateSectionHeader(" in SHEET
    and "UnreadAggregateVisual.canvas" in SHEET
    and "UnreadAggregateVisual.rowBackground" in SHEET
    and "static var rowBackground: Color { C.chatRowBg }" in SHEET
    and "RoundedRectangle(" not in SHEET
    and ".presentationDetents([.fraction(0.52), .large])" in SHEET
    and ".presentationDragIndicator(.visible)" in SHEET
    and ".presentationBackgroundInteraction(\n                    .enabled(upThrough: .fraction(0.52))" in SHEET
    and "UnreadBadgeText.value(chat.unreadCount)" in SHEET
    and "Capsule().fill(C.red)" in SHEET
    and "frame(minWidth: 18, minHeight: 18)" in SHEET
    and "private func aggregateAvatar(" in SHEET
    and "GroupAvatarMosaic(" in SHEET
    and "chat.memberIds ?? []" in SHEET
    and 'raw.contains("/uploads/group-")' in SHEET
    and "app.contact(for: $0)?.avatarPath" in SHEET
    and "group: isGroup" in SHEET
    and "Avatar(\n                    path: chat.avatar ?? \"\"" not in SHEET
    and "UnreadAggregateRowButtonStyle" in SHEET
    and "configuration.isPressed" in SHEET
    and "private func aggregatePreview(" in SHEET
    and "C.red" in SHEET
    and "app.openChatViaList(selected)" in SHEET
    and "ChatUnreadKernel" not in SHEET
    and "markChatRead" not in SHEET
    and "await app.loadChats()" in SHEET,
    "the aggregate must be a WeChat-style edge-to-edge unread list with a "
    "plain navigation bar, pinned section summary and native row hierarchy, "
    "without an inset floating card or read-state mutation",
)
for phrase in ["未读消息", "未读会话", "没有未读消息", "所有会话都已读完"]:
    require(
        '"' + phrase + '"' in L10N and '"' + phrase + '"' in RU,
        "unread aggregate copy must be localized: " + phrase,
    )
require(
    "python3 tools/verify-unread-aggregate.py" in WORKFLOW,
    "unread aggregate regression must run in the iOS gate",
)

print("unread-aggregate: passed")
