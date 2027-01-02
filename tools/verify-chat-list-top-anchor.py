#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat list top-anchor verification failed: " + message)


require(
    "let keepsTopAnchor = previousOffset.y <= minimumYBeforeApply + 2" in NATIVE
    and "target.y += offsetAdjustment" in NATIVE
    and "private func restoreViewport(" in NATIVE
    and "if keepsTopAnchor {\n                target.y = minimumY" in NATIVE
    and "let visibleAnchor = visibleOrderAnchor(" in NATIVE
    and "targetOrder: nextOrder" in NATIVE
    and "table.layoutIfNeeded()\n                    restoreViewport(" in NATIVE
    and "let indexPath = dataSource.indexPath(for: visibleAnchor.id)" in NATIVE
    and "abs(table.contentOffset.y - target.y) > 0.25" in NATIVE
    and "target.y = keepsTopAnchor ? minimumY : previousOffset.y" in NATIVE,
    "diffable updates and pure appends must preserve a top anchor when already at top",
)
require(
    "table.setContentOffset(previousOffset, animated: false)" in NATIVE
    and "private func refreshAfterForeground()" in NATIVE
    and "self.flushPendingItems()" in NATIVE
    and "self.reconfigureVisibleRowsInPlace()" in NATIVE,
    "metric reloads must restore the previous viewport while foreground "
    "refreshes visible rows in place without moving the list",
)
require(
    "table.showsVerticalScrollIndicator = false" in NATIVE
    and "controller.tableView.showsVerticalScrollIndicator = false" in NATIVE
    and "table.indicatorStyle = dark ? .white : .black" in NATIVE
    and "final class NativeChatScrollIndicatorView: UIView, UIGestureRecognizerDelegate" in NATIVE
    and "CAGradientLayer()" in NATIVE
    and "gradientLayer.locations = [0, 1]" in NATIVE
    and "func setDark(_ dark: Bool, surface: UIColor? = nil)" in NATIVE
    and "private func applyAppearance()" in NATIVE
    and "gradientLayer.frame = thumbFrame" in NATIVE
    and "darkSurface ?? UIColor(hex: 0x151517)" in NATIVE
    and "darkSurface: UIColor(festivalChatsRowFill)" in CHATS
    and "guard chatsIsDark else { return chatsRowFill }" in CHATS
    and "festivalOccasion?.theme.rowSurface(dark: true)" in CHATS
    and "UIColor.black.withAlphaComponent(0.28)" in NATIVE
    and "gradientLayer.borderWidth = 0" in NATIVE
    and "layer.shadowOpacity = 0" in NATIVE
    and "indicator.reveal()" in NATIVE
    and "scrollIndicator?.fadeOut()" in NATIVE
    and "isUserInteractionEnabled = true" in NATIVE
    and "UILongPressGestureRecognizer(" in NATIVE
    and "private func setExpanded(_ value: Bool)" in NATIVE
    and "private var thumbFrame: CGRect" in NATIVE
    and "fadeOut(after: 0.72)" in NATIVE,
    "both conversation lists must keep the thin custom scroll indicator, "
    "match the dark canvas colour, and widen while long-pressed",
)
require(
    '.id(\n                    "\\(app.me?.id ?? "")-\\(chatFilter)-'
    '\\(festivalOccasion?.id ?? "standard")"\n                )' in CHATS,
    "chat lists must reset scroll identity when the account or festival "
    "surface changes",
)
require(
    "let snapshot = hasInitializedChatCache ? cachedSnapshot : chatSnapshot()" in CHATS
    and "let rawEntries = hasInitializedChatCache" in CHATS
    and "nativeChatEntries(snapshot)" in CHATS
    and "let visibleEntries =\n"
        "                landscape\n"
        "                && landscapeSplitActive\n"
        "                && !StressChatWindow.isActive\n"
        "                ? rawEntries.filter { $0.id != \"search\" }\n"
        "                : rawEntries" in CHATS
    and "items: visibleEntries" in CHATS,
    "the portrait search anchor and rows must exist in the first rendered "
    "list frame, while only the landscape split hides the embedded anchor "
    "in favour of its floating iMessage search field",
)
require(
    "python3 tools/verify-chat-list-top-anchor.py" in WORKFLOW,
    "chat-list auto-bottom regression must run in the iOS gate",
)

print("chat-list-top-anchor: passed")
