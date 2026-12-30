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
    and MAIN.count("onUnreadLongPress: {") == 1
    and MAIN.count("showUnreadAggregate = true") >= 1
    and ".sheet(isPresented: $showUnreadAggregate)" in MAIN
    and "UnreadAggregateSheet()" in MAIN
    and ".environmentObject(app)" in MAIN,
    "the dock long press must present the unread aggregate from the shared app state",
)
require(
    "struct UnreadAggregateSheet: View" in SHEET
    and "app.chats.filter { $0.unreadCount > 0 }" in SHEET
    and "private func aggregateContent(" in SHEET
    and "NativeChatList(" in SHEET
    and "nativeRow: { chat in" in SHEET
    and "private func aggregateRowConfiguration(" in SHEET
    and "allowsContextMenu: false" in SHEET
    and "registersScroll: false" in SHEET
    and "height: { _ in NativeChatRowMetrics.rowHeight }" in SHEET
    and "private var aggregateHeader: some View" in SHEET
    and "private func aggregateSummary(" in SHEET
    and "private func highlighted(" in SHEET
    and 'highlighted(Tr("通知中心"), base: C.label)' in SHEET
    and 'return ["通知", "未读", "有人@我", "仍需查看", "新消息"]' in SHEET
    and ".foregroundStyle(AppSemanticColor.highlight)" in SHEET
    and "UnreadAggregateVisual.canvas" in SHEET
    and "UnreadAggregateVisual.surface" in SHEET
    and "UnreadAggregateVisual.hairlineColor" in SHEET
    and "UnreadAggregateVisual.chassis" not in SHEET
    and "tvDisplay" not in SHEET
    and "Color.dyn(0xF2F2F7, 0x151517)" in SHEET
    and "Color.dyn(0xFFFFFF, 0x1C1C1E)" in SHEET
    and "RoundedRectangle(cornerRadius: 20, style: .continuous)" in SHEET
    and "RoundedRectangle(cornerRadius: 18, style: .continuous)" in SHEET
    and "tray.full.fill" in SHEET
    and "presentationCornerRadius(30)" in SHEET
    and ".presentationDetents([.fraction(0.72), .large])" in SHEET
    and ".presentationDragIndicator(.visible)" in SHEET
    and ".presentationBackgroundInteraction(\n                    .enabled(upThrough: .fraction(0.72))" in SHEET
    and "unread: chat.unreadCount" in SHEET
    and "unreadMuted: chat.muted == true" in SHEET
    and "avatarPaths: avatarPaths" in SHEET
    and "groupPreviewTotal:" in SHEET
    and "onOpen: { open(chat) }" in SHEET
    and "aggregateRow(" not in SHEET
    and "aggregateAvatar(" not in SHEET
    and "private func aggregatePreview(" in SHEET
    and "app.openChatViaList(selected)" in SHEET
    and "ChatUnreadKernel" not in SHEET
    and "markChatRead" not in SHEET
    and "await app.loadChats()" in SHEET,
    "the aggregate must use a premium native notification-center hierarchy "
    "with one summary surface and one grouped list card, reusing "
    "NativeChatList and NativeChatRowCell for unread chats only, without "
    "custom simplified rows, context menus, fake chassis or read mutation",
)
for phrase in [
    "通知中心",
    "有通知的会话",
    "只显示仍需查看的消息",
    "没有未读消息",
    "所有会话都已读完",
]:
    require(
        '"' + phrase + '"' in L10N and '"' + phrase + '"' in RU,
        "unread aggregate copy must be localized: " + phrase,
    )
require(
    "python3 tools/verify-unread-aggregate.py" in WORKFLOW,
    "unread aggregate regression must run in the iOS gate",
)

print("unread-aggregate: passed")
