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
    and MAIN.count("onUnreadLongPress: {") == 3
    and MAIN.count("showUnreadAggregate = true") >= 1
    and ".sheet(isPresented: $showUnreadAggregate)" in MAIN
    and "UnreadAggregateSheet()" in MAIN
    and ".environmentObject(app)" in MAIN,
    "the dock long press must present the unread aggregate from the shared app state",
)
require(
    "struct UnreadAggregateSheet: View" in SHEET
    and "app.chats.filter { $0.unreadCount > 0 }" in SHEET
    and "private enum AggregateScope" in SHEET
    and "case mentions" in SHEET
    and "private func aggregateHeader(" in SHEET
    and "private func aggregateScopeSelector(" in SHEET
    and "private func notificationScroll(" in SHEET
    and "private func notificationCard(_ chat: Chat)" in SHEET
    and "private func aggregateAvatar(" in SHEET
    and "private func aggregatePreview(" in SHEET
    and "private func makeSections(" in SHEET
    and "优先通知" in SHEET
    and "今天" in SHEET
    and "昨天" in SHEET
    and "更早" in SHEET
    and "pinnedViews: [.sectionHeaders]" in SHEET
    and "LazyVStack(spacing: 8)" in SHEET
    and "NativeChatList(" not in SHEET
    and "NativeMediaGlassSurface(" in SHEET
    and "NativeUltraThinFrostedSurface(" in SHEET
    and "GroupAvatarMosaic(" in SHEET
    and "ChatNotificationVisual.gradient" in SHEET
    and "Text(Tr(\"通知中心\"))" in SHEET
    and "AppSemanticColor.highlight" in SHEET
    and "UnreadAggregateVisual.canvas" in SHEET
    and "UnreadAggregateVisual.surface" in SHEET
    and "UnreadAggregateVisual.hairlineColor" in SHEET
    and "UnreadAggregateVisual.chassis" not in SHEET
    and "tvDisplay" not in SHEET
    and "Color.dyn(0xF2F2F7, 0x151517)" in SHEET
    and "Color.dyn(0xFFFFFF, 0x1C1C1E)" in SHEET
    and "cornerRadius: 22" in SHEET
    and "checkmark.message.fill" in SHEET
    and "presentationCornerRadius(32)" in SHEET
    and ".presentationDetents([.fraction(0.82), .large])" in SHEET
    and ".presentationDragIndicator(.visible)" in SHEET
    and ".enabled(upThrough: .fraction(0.82))" in SHEET
    and "MessagePreviewCatalog.conversationPreview(" in SHEET
    and "UnreadBadgeText.value(" in SHEET
    and "chat.muted == true" in SHEET
    and "chat.pinned == true" in SHEET
    and "chat.flagged == true" in SHEET
    and "app.openChatViaList(selected)" in SHEET
    and "ChatUnreadKernel" not in SHEET
    and "markChatRead" not in SHEET
    and "await app.loadChats()" in SHEET,
    "the aggregate must be rebuilt as an iOS 27 notification center with "
    "All/Mentions scope, priority/today/yesterday/earlier sections, glass "
    "controls, grouped avatar notification cards, preview catalog reuse and "
    "blue unread badges without mutating read state",
)
for phrase in [
    "通知中心",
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
