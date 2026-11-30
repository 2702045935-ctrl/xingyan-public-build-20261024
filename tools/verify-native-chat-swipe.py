#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("native chat swipe verification failed: " + message)


require(
    "UISwipeActionsConfiguration" in LIST
    and "trailingSwipeActionsConfigurationForRowAt" in LIST
    and "leadingSwipeActionsConfigurationForRowAt" not in LIST
    and "UITableViewDelegate" in LIST,
    "chat rows must use the native table-view trailing swipe actions",
)
require(
    'nativeChatSwipeText("删除", "Delete", "Удалить")' in LIST
    and 'nativeChatSwipeText("不显示", "Hide", "Скрыть")' in LIST
    and '"标为未读"' in LIST
    and "configuration.onDelete()" in LIST
    and "configuration.onHide()" in LIST
    and "configuration.onUnread()" in LIST,
    "left swipe must expose native delete, hide and mark-unread actions",
)
require(
    "deleteAction.backgroundColor = .systemRed" in LIST
    and "hideAction.backgroundColor = UIColor(red: 1.0, green: 0.84," in LIST
    and "blue: 0.04, alpha: 1.0)" in LIST
    and "unreadAction.backgroundColor = .systemPurple" in LIST
    and "swipe.performsFirstActionWithFullSwipe = false" in LIST
    and ".systemOrange" not in LIST,
    "hide must be bright yellow and mark-unread must be native purple",
)
require(
    'UIConfig.colorIfSet("swipeUnread") ?? Color.dyn(0xAF52DE, 0xBF5AF2)' in CHATS
    and 'UIConfig.colorIfSet("swipeHide") ?? Color(hex: 0xFFD60A)' in CHATS,
    "the SwiftUI fallback row must match native purple and bright yellow",
)
require(
    "foreground.addGestureRecognizer(pan)" not in ROW,
    "the custom cell-level horizontal swipe must be removed",
)
require(
    "contextMenuConfigurationForItemAt" not in LIST,
    "chat rows must not keep the old long-press context menu",
)
require(
    "didSelectRowAt indexPath: IndexPath" in LIST,
    "opening a conversation must use UITableView native selection",
)
require(
    "openFromSelection()" in ROW
    and "cell.openFromSelection()" in LIST
    and "openGuardUntil = now + 0.35" in ROW,
    "normal row taps must use table-view selection with a single-open guard",
)
require(
    "contentView.isUserInteractionEnabled = false" in ROW
    and "override func touchesBegan" not in ROW
    and "UIGestureRecognizer" not in ROW
    and "didHighlightRowAt" in LIST
    and "didUnhighlightRowAt" in LIST,
    "native swipe must own row touches; the cell may only render content",
)
require(
    "collection.isDirectionalLockEnabled" not in LIST,
    "directional lock must not compete with the system horizontal swipe recognizer",
)
require(
    "rowTap" not in ROW
    and "foreground.addGestureRecognizer(row)" not in ROW
    and "foreground.addGestureRecognizer(tap)" not in ROW,
    "the row must not install a custom tap recognizer over native swipe handling",
)
require(
    "handlePan" not in ROW
    and "pinActions" not in ROW
    and "leftActions" not in ROW
    and "consumeSelectionAfterSwipe" not in LIST,
    "all cell-drawn swipe actions and arbitration state must be deleted",
)
require(
    "tap.require(toFail: pan)" in CHATS
    and "shouldRecognizeSimultaneouslyWith" in CHATS,
    "SwiftUI fallback rows must arbitrate tap and pan instead of firing both",
)

print("native-chat-swipe: passed")
