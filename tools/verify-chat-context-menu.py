#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
TOAST = (ROOT / "Sources" / "AppToastView.swift").read_text(encoding="utf-8")
PREVIEW = (ROOT / "Sources" / "NativeChatMenuPreview.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat context menu verification failed: " + message)


require(
    "UISwipeActionsConfiguration" not in LIST
    and "trailingSwipeActionsConfigurationForRowAt" not in LIST
    and "leadingSwipeActionsConfigurationForRowAt" not in LIST
    and "UIContextualAction" not in LIST
    and "NativeChatSwipeGlyph" not in LIST
    and "nativeChatSwipeText" not in LIST
    and "willSelectRowAt" not in LIST
    and "panGestureRecognizer" not in LIST,
    "conversation rows must remove every left-swipe action and horizontal "
    "selection patch",
)
require(
    "contextMenuConfigurationForRowAt indexPath: IndexPath" in LIST
    and "UIContextMenuConfiguration(" in LIST
    and "identifier: configuration.chatId as NSString" in LIST
    and "previewProvider: { [weak self, weak tableView] in" in LIST
    and "NativeChatMenuPreviewController(" in LIST
    and "compactLandscape" in LIST
    and "max(268, tableView.bounds.width - 20)" in LIST
    and "max(296, tableView.bounds.width - 24)" in LIST
    and "cardWidth = min(\n                    390," in LIST
    and "cardWidth * 1.22" in LIST
    and "min(min(470, availableHeight), idealHeight)" in LIST
    and "final class NativeChatMenuPreviewController: UIViewController" in PREVIEW
    and "preferredContentSize = cardSize" in PREVIEW
    and "UIBlurEffect(style: .systemThickMaterial)" in PREVIEW
    and "static let cardCornerRadius: CGFloat = 30" in PREVIEW
    and "frost.layer.cornerRadius = NativeChatMenuPreviewMetrics" in PREVIEW
    and "NativeChatAvatarView()" in PREVIEW
    and "private let conversationCanvas = UIView()" in PREVIEW
    and "window.isUserInteractionEnabled = false" in PREVIEW
    and "private let composer = UIView()" not in PREVIEW
    and "buildComposer()" not in PREVIEW
    and "configureHeaderControl" not in PREVIEW
    and 'symbol: "chevron.left"' not in PREVIEW
    and 'symbol: "video"' not in PREVIEW
    and 'systemName: "plus"' not in PREVIEW
    and 'systemName: "waveform"' not in PREVIEW
    and "private let bubbleTail = UIView()" in PREVIEW
    and "unreadDot.backgroundColor = ChatNotificationVisual.ui" in PREVIEW
    and "model.lastMessageIsMine" in PREVIEW
    and "let bubbleX = model.lastMessageIsMine" in PREVIEW
    and "previewLabel.numberOfLines = NativeChatMenuPreviewMetrics" in PREVIEW
    and "private func chatContextMenu(" in LIST
    and "return UIMenu(" in LIST
    and "options: .displayInline" in LIST
    and "attributes: .destructive" in LIST,
    "long press must use the native UIKit context-menu lift with a large, "
    "rounded Messages-style conversation preview containing only the avatar, "
    "name, time and message snapshot; every back, video, composer, plus and "
    "microphone control stays outside the non-interactive preview while "
    "UIKit owns the grouped context menu",
)
require(
    'configuration.isPinned ? "取消置顶" : "置顶"' in LIST
    and "configuration.onPin(!configuration.isPinned)" in LIST
    and '"标为未读"' in LIST
    and "configuration.onRead()" in LIST
    and "configuration.onUnread()" in LIST
    and "configuration.onHide()" in LIST
    and "configuration.onDelete()" in LIST
    and "presentNativeChatDeleteConfirmation(" in LIST
    and "systemName: \"trash\"" in LIST
    and "attributes: .destructive" in LIST,
    "the native context menu must keep pin, unread, hide and destructive "
    "delete wired to the existing conversation state machine",
)
require(
    "private enum NativeChatRemovalEffect: Equatable" in LIST
    and "private func animateContextRemoval(" in LIST
    and "cell.snapshotView(afterScreenUpdates: false)" in LIST
    and "UIVisualEffectView(" in LIST
    and "CAGradientLayer()" in LIST
    and 'forKey: "xingyan.chat-removal.sheen"' in LIST
    and "let contour = CAShapeLayer()" in LIST
    and 'forKey: "xingyan.chat-removal.contour"' in LIST
    and "UIAccessibility.isReduceMotionEnabled" in LIST
    and "effect: .hide" in LIST
    and "effect: .delete" in LIST
    and "private enum NativeChatParticleAssets" in LIST
    and "CAEmitterLayer()" in LIST
    and "CAEmitterCell()" in LIST
    and 'emitter.name = "xingyan.chat-removal.particles"' in LIST
    and "effect: NativeChatRemovalEffect" in LIST
    and "attachRemovalParticles(\n                to: tableView,\n                frame: cell.frame,\n                effect: effect\n            )" in LIST
    and "let deleting = effect == .delete" in LIST
    and "dust.birthRate = deleting ? 1_520 : 920" in LIST
    and "ember.birthRate = deleting ? 480 : 300" in LIST
    and "emitter.birthRate = 0" in LIST
    and "emitter?.removeFromSuperlayer()" in LIST
    and "cell.contentView.alpha = 1" in LIST
    and "host?.removeFromSuperview()" in LIST,
    "context-menu hide and delete must both play row-local glass frost, "
    "contracting contour and GPU particle choreography with distinct cold-blue "
    "hide and warm-ember delete accents; the diffable list kernel stays "
    "untouched and reused cells are restored",
)
require(
    'case destructive' in TOAST
    and 'case .destructive: return Color(hex: 0xFF453A)' in TOAST
    and "private func showConversationRemovalFeedback(deleted: Bool)" in CHATS
    and 'deleted ? Tr("会话已删除") : Tr("会话已隐藏")' in CHATS
    and "tone: deleted ? .destructive : .info" in CHATS
    and "force: true" in CHATS
    and "let through = app.chatVisibilityThrough(chat)" in CHATS
    and "await API.shared.deleteChat(\n                chatId: chat.id,\n                through: through" in CHATS
    and "await API.shared.hideChat(\n                chatId: chat.id,\n                through: through" in CHATS
    and "app.beginChatDeletionLocally(chat)" in CHATS
    and 'app.hideChatLocally(\n                chat.id,\n                operation: "hide",\n                clearThrough: through' in CHATS
    and 'app.show(err + "；" + Tr("已在本机删除"))' in CHATS
    and "showConversationRemovalFeedback(deleted: true)\n            await app.loadChats()" in CHATS,
    "context-menu removal must keep the confirmed state machine, highlight "
    "red destructive toast and stale-replay protection",
)
require(
    "didSelectRowAt indexPath: IndexPath" in LIST
    and "openFromSelection()" in ROW
    and "cell.openFromSelection()" in LIST
    and "contentView.isUserInteractionEnabled = false" in ROW
    and "override func touchesBegan" not in ROW
    and "UIGestureRecognizer" not in ROW
    and "pressOverlay" not in ROW
    and "didHighlightRowAt" not in LIST
    and "didUnhighlightRowAt" not in LIST,
    "normal row taps must stay on native table selection while system "
    "context-menu interaction owns long press",
)
require(
    "python3 tools/verify-chat-context-menu.py" in WORKFLOW,
    "conversation context-menu regression must run in the iOS gate",
)

print("chat-context-menu: passed")
