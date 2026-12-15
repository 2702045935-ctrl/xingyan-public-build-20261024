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
    and "leadingSwipeActionsConfigurationForRowAt" in LIST
    and "Conversation rows intentionally expose no leading actions" in LIST
    and "UITableViewDelegate" in LIST,
    "chat rows must expose native trailing actions only and explicitly reject "
    "leading actions",
)
require(
    'nativeChatSwipeText("删除", "Delete", "Удалить")' in LIST
    and 'nativeChatSwipeText("不显示", "Hide", "Скрыть")' in LIST
    and '"标为未读"' in LIST
    and "presentNativeChatDeleteConfirmation(" in LIST
    and 'title: Tr("删除这个会话？")' in LIST
    and "style: .destructive" in LIST
    and "configuration.onDelete()" in LIST
    and "configuration.onHide()" in LIST
    and "configuration.onUnread()" in LIST
    and "configuration.onRead()" in LIST
    and 'nativeChatSwipeText(\n                    configuration.isManuallyUnread\n                        ? "取消未读" : "标为未读"' in LIST,
    "left swipe must always expose three native delete, hide and "
    "toggle-unread actions",
)
require(
    "deleteAction.backgroundColor = UIColor(hex: 0xFF453A)" in LIST
    and "hideAction.backgroundColor = UIColor(hex: 0xFFD60A)" in LIST
    and "unreadAction.backgroundColor = UIColor(hex: 0xB58CFF)" in LIST
    and "private enum NativeChatSwipeGlyph" in LIST
    and "ring.lineWidth = 0.8" in LIST
    and "NativeChatSwipeGlyph.image(" in LIST
    and "UIImpactFeedbackGenerator(style: .light).impactOccurred()" in LIST
    and "UISelectionFeedbackGenerator().selectionChanged()" in LIST
    and "swipe.performsFirstActionWithFullSwipe = false" in LIST
    and ".systemOrange" not in LIST,
    "the three swipe bars must use high-highlight red, yellow and purple "
    "with readable icon tints",
)
require(
    "onCancel: { complete(false) }" in LIST
    and "onConfirm: {" in LIST
    and "configuration.onDelete()\n                        complete(true)" in LIST,
    "delete must wait for the native destructive confirmation while cancel "
    "keeps the conversation and collapses the swipe",
)
require(
    "case destructive" in (
        ROOT / "Sources" / "AppToastView.swift"
    ).read_text(encoding="utf-8")
    and 'case .destructive: return Color(hex: 0xFF453A)' in (
        ROOT / "Sources" / "AppToastView.swift"
    ).read_text(encoding="utf-8")
    and "private func showConversationRemovalFeedback(deleted: Bool)" in CHATS
    and 'deleted ? Tr("会话已删除") : Tr("会话已隐藏")' in CHATS
    and "tone: deleted ? .destructive : .info" in CHATS
    and "force: true" in CHATS
    and "let through = app.chatVisibilityThrough(chat)" in CHATS
    and "await API.shared.deleteChat(\n                chatId: chat.id,\n                through: through" in CHATS
    and "await API.shared.hideChat(\n                chatId: chat.id,\n                through: through" in CHATS
    and "app.beginChatDeletionLocally(chat)" in CHATS
    and "app.hideChatLocally(\n                chat.id,\n                operation: \"hide\",\n                clearThrough: through" in CHATS
    and "app.show(err + \"；\" + Tr(\"已在本机删除\"))" in CHATS
    and "showConversationRemovalFeedback(deleted: true)\n            await app.loadChats()" in CHATS,
    "conversation removal must show a system-level red or neutral toast "
    "only after the server confirms the operation, using the original "
    "sequence cutoff so delayed retries cannot erase newer messages",
)
require(
    "SwipeChatRow" not in CHATS
    and "ChatSwipeFeedback" not in CHATS
    and "RowSwipeActionButtonStyle" not in CHATS,
    "the retired conversation swipe kernel must be removed from ChatsView",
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
    and "openGuardUntil" not in ROW,
    "normal row taps must use unmodified native table-view selection",
)
require(
    "contentView.isUserInteractionEnabled = false" in ROW
    and "override func touchesBegan" not in ROW
    and "UIGestureRecognizer" not in ROW
    and "pressOverlay" not in ROW
    and "setTouchPressed" not in ROW
    and "didHighlightRowAt" not in LIST
    and "didUnhighlightRowAt" not in LIST,
    "native swipe must own row touches without a custom press overlay",
)
require(
    "delaysContentTouches = false" not in LIST
    and "canCancelContentTouches = true" not in LIST
    and "panGestureRecognizer.delaysTouchesBegan = false" not in LIST
    and "panGestureRecognizer.maximumNumberOfTouches = 1" not in LIST
    and "isDirectionalLockEnabled" not in LIST,
    "the conversation list must keep UIKit's native touch and swipe arbitration",
)
require(
    "willSelectRowAt indexPath: IndexPath" in LIST
    and "table.allowsSelectionDuringEditing = false" in LIST
    and "cell.isEditing" in LIST
    and "movedHorizontally" in LIST
    and "flickedHorizontally" in LIST
    and "activeSwipeIndexPath" not in LIST
    and "willBeginEditingRowAt" not in LIST,
    "row selection must be rejected by the active horizontal pan itself "
    "instead of a delayed selection latch",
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
print("native-chat-swipe: passed")
