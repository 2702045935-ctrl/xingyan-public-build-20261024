#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
DELETE_EFFECT = (
    ROOT / "Sources" / "NativeChatDeleteEffect.swift"
).read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
MENU = (ROOT / "Sources" / "MessageActions.swift").read_text(encoding="utf-8")
ZH = (ROOT / "Sources" / "L10n.swift").read_text(encoding="utf-8")
RU = (ROOT / "Sources" / "L10nRussian.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat LINE drag-delete verification failed: " + message)


require(
    "UICollectionViewDragDelegate" in TIMELINE
    and "collection.dragDelegate = context.coordinator" in TIMELINE
    and "collection.dragInteractionEnabled = true" in TIMELINE
    and "itemsForBeginning session: UIDragSession" in TIMELINE
    and "UIDragItem(itemProvider: provider)" in TIMELINE
    and "dragItem.localObject = selectedIDs" in TIMELINE
    and "dragPreviewParametersForItemAt indexPath: IndexPath" in TIMELINE
    and "dragSessionIsRestrictedToDraggingApplication" in TIMELINE
    and "dragSessionAllowsMoveOperation" in TIMELINE
    and "dragSessionWillBegin session: UIDragSession" in TIMELINE
    and "dragSessionDidEnd session: UIDragSession" in TIMELINE
    and "parent.onDragStateChange?(true)" in TIMELINE
    and "parent.onDragStateChange?(false)" in TIMELINE
    and "collection.prefetchDataSource = context.coordinator" in TIMELINE
    and "prefetchRows: Int = 40" in TIMELINE,
    "message dragging must use the native collection drag delegate with "
    "app-local IDs, a cropped lift preview and the existing prefetch kernel "
    "left untouched",
)
require(
    "func dragPreviewParameters() -> UIDragPreviewParameters" in CELL
    and "parameters.backgroundColor = .clear" in CELL
    and "parameters.visiblePath = UIBezierPath(" in CELL
    and "parameters.shadowPath = parameters.visiblePath" in CELL
    and "sourceRect = sourceRect.intersection(contentView.bounds)" in CELL,
    "the system lift must preview only the message bubble or system label, "
    "not a transparent full-width row",
)

drop_target = MENU[
    MENU.index("struct NativeMessageDropTarget: UIViewRepresentable"):
    MENU.index("final class NativeMessageDropTargetView")
]
drop_view = MENU[
    MENU.index("final class NativeMessageDropTargetView"):
]
require(
    "NativeMessageDropTargetView" in MENU
    and "UIDropInteractionDelegate" in drop_view
    and "addInteraction(UIDropInteraction(delegate: self))" in drop_view
    and "nativeSystemGlassEffect(" in drop_view
    and "UIDropProposal(operation: .move)" in drop_view
    and "sessionDidUpdate session: UIDropSession" in drop_view
    and "sessionDidExit session: UIDropSession" in drop_view
    and "performDrop session: UIDropSession" in drop_view
    and "sessionDidEnd session: UIDropSession" in drop_view
    and "session.localDragSession != nil" in drop_view
    and "localObject as? [String]" in drop_view
    and "localObject as? String" in drop_view
    and "SystemHaptics.light()" in drop_view
    and "usingSpringWithDamping: 0.66" in drop_view
    and 'systemName: isTargeted ? "trash.fill" : "trash"' in drop_view
    and "UIPanGestureRecognizer" not in drop_view
    and "DragGesture(" not in drop_view,
    "the trash target must be native UIKit glass driven by UIDropInteraction "
    "with a spring highlight, trash morph and light haptic, never a pan patch",
)
require(
    "let count: Int" in drop_target
    and "let active: Bool" in drop_target
    and "let targeted: Bool" in drop_target
    and "let onDrop: ([String]) -> Void" in drop_target,
    "the native trash wrapper must bind the selected count, live target state "
    "and dropped message IDs",
)

require(
    "@State private var messageDragActive = false" in CHAT
    and "@State private var messageDropTargeted = false" in CHAT
    and "dragInteractionEnabled: selectMode" in CHAT
    and "dragSelectionItemIDs: { [self] id in" in CHAT
    and "nativeMessageItemID($0) == id || $0.id == id" in CHAT
    and "if !ids.contains(hit.id) { ids.append(hit.id) }" in CHAT
    and "onDragStateChange: { active in" in CHAT
    and "if !selected.isEmpty" in CHAT
    and "active: messageDragActive" in CHAT
    and "NativeMessageDropTarget(" in CHAT
    and ".frame(width: 96, height: 96)" in CHAT
    and "dropSelectedMessages(ids)" in CHAT
    and "private func dropSelectedMessages(_ ids: [String])" in CHAT
    and "let dropped = Set(ids).intersection(knownIDs)" in CHAT
    and "selected = dropped" in CHAT
    and "multiDelete()" in CHAT
    and "private func deleteMessages(" in CHAT
    and "deleteTransitionGate.active.insert($0).inserted" in CHAT
    and "playDeleteAnimationIfVisible(id)" in CHAT
    and "persistDeletedMessageIds(pending)" in CHAT
    and "messages.removeAll { pending.contains($0.id) }" in CHAT
    and 'case "del":\n            deleteMessages([m.id])' in CHAT
    and "func playDeleteAnimation() -> Bool" in CELL
    and "NativeChatDeleteEffectView(" in CELL
    and "contentView.snapshotView(" in CELL
    and "contentView.alpha = 0" in CELL
    and "final class NativeChatDeleteEffectView: UIView" in DELETE_EFFECT
    and "UIView.animateKeyframes(" in DELETE_EFFECT
    and "addParticleMist()" in DELETE_EFFECT
    and "self?.removeFromSuperview()" in DELETE_EFFECT
    and "messageDragActive = false" in CHAT
    and "messageDropTargeted = false" in CHAT,
    "drag-delete must exist only in chat multi-select, validate the exact "
    "selected IDs, dissolve every visible row through the window-level "
    "particle effect and then commit the existing local/server deletion",
)
require(
    "MultiSelectBar(" in CHAT
    and "onDelete: { multiDelete() }" in CHAT
    and "if selectMode" in CHAT
    and "onDragStateChange: { active in" in CHAT
    and "UIPanGestureRecognizer" not in CHAT[
        CHAT.index("NativeMessageDropTarget("):
        CHAT.index("NativeMessageDropTarget(") + 1200
    ],
    "the existing multi-select action bar and long-press menu must remain "
    "intact while the drag target appears only during an active drag session",
)
require(
    '"删除所选消息": "Delete selected messages"' in ZH
    and '"松手删除": "Release to delete"' in ZH
    and '"删除所选消息": "Удалить выбранные сообщения"' in RU
    and '"松手删除": "Отпустите, чтобы удалить"' in RU,
    "the new drag target accessibility strings must cover Chinese, English "
    "and Russian",
)
require(
    "python3 tools/verify-chat-line-drag-delete.py" in WORKFLOW,
    "the LINE drag-delete regression must be part of the iOS build gate",
)
require(
    "UISwipeGestureRecognizer(" in CELL
    and "private func handleSwipeReply()" in CELL
    and "gesture.numberOfTapsRequired = 2" in CELL
    and "private func handleDoubleTap()" in CELL
    and "func updateReaction(_ reaction: String)" in CELL
    and "private let reactionBack = UIView()" in CELL
    and "private let reactionLobeOuter = CAShapeLayer()" in CELL
    and "private let reactionLobeInner = CAShapeLayer()" in CELL
    and "private let reactionBurst = CAShapeLayer()" in CELL
    and "private var reactionAnimationGeneration = 0" in CELL
    and "reactionPill" in CELL
    and "reactionBack.frame = .zero" in CELL
    and "reactionBack.isHidden = true" in CELL
    and "let pillSize = CGSize(width: 32, height: 32)" in CELL
    and "reactionPill.layer.cornerRadius = 16" in CELL
    and "reactionLabel.font = .systemFont(ofSize: 19.5)" in CELL
    and "reactionLobeOuter.path = UIBezierPath(" in CELL
    and "reactionLobeInner.path = UIBezierPath(" in CELL
    and "let leadingPadding: CGFloat = model.mine" in CELL
    and "let trailingPadding: CGFloat = model.mine" in CELL
    and "contentView.bounds.width\n                    - groupWidth\n                    - trailingPadding" in CELL
    and "let burstOpacity = CAKeyframeAnimation(keyPath: \"opacity\")" in CELL
    and "let burstScale = CAKeyframeAnimation(keyPath: \"transform.scale\")" in CELL
    and "let bubbleBounce = CAKeyframeAnimation(" in CELL
    and '"xingyan.reaction.bubble-bounce"' in CELL
    and "let collapse = CGAffineTransform(" in CELL
    and "reactionAnimationGeneration &+= 1" in CELL
    and "guard generation == self.reactionAnimationGeneration" in CELL
    and "func applyReactionAppearance(dark: Bool)" in CELL
    and "@State private var messageReactions: [String: String] = [:]" in CHAT
    and "private func toggleReaction(_ message: Message)" in CHAT
    and "private func setReaction(" in CHAT
    and "SystemHaptics.light()" not in CHAT[
        CHAT.index("private func setReaction("):
        CHAT.index("private func visibleMessageCell(")
    ]
    and "private static let imessageReactionChoices" in CHAT
    and "private func iMessageReactionBar(" in CHAT
    and '"👍",' in CHAT
    and '"‼️",' in CHAT
    and '"🔥",' in CHAT
    and '"🎉",' in CHAT
    and '"👏",' in CHAT
    and '"🙏",' in CHAT
    and '"💯",' in CHAT
    and "ScrollView(.horizontal, showsIndicators: false)" in CHAT[
        CHAT.index("private func iMessageReactionBar("):
        CHAT.index("private var deletedMessageKey")
    ]
    and "width: min(360, max(270, L.width - 36))" in CHAT
    and '"chris.reactions." + chat.id' in CHAT
    and 'case "react":\n            toggleReaction(m)' in CHAT
    and "onSwipeReply: { [self] id in" in CHAT
    and "onDoubleTap: { [self] id in" in CHAT
    and "func updateReaction(id: String, reaction: String)" in TIMELINE
    and "reflectReaction(id: id, reaction: reaction)" in TIMELINE,
    "LINE parity interactions must include native right-swipe quote reply, "
    "double-tap heart reaction, a two-lobe iMessage tapback bubble with "
    "generation-safe spring attach, burst, bubble compression and collapse "
    "animations, an expandable eighteen-choice picker and persisted reaction "
    "state without touching the message history kernel",
)

print("chat-line-drag-delete: passed")
