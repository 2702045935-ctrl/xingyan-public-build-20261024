#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("message send handoff verification failed: " + message)


start = CHAT.index(
    "if let message = try await sendPendingMessageWithRetry(p)"
)
end = CHAT.index("} catch {", start)
block = CHAT[start:end]
remove = block.index("outbox.removeAll { $0.id == p.id }")
append = block.index("appendVisibleMessage(message)")
require(remove < append, "local send placeholder must be removed before confirmed bubble insertion")
require("SystemHaptics.soft()" in CHAT, "send action must keep native tactile feedback")
require(
    "transaction.disablesAnimations = true" in CHAT
    and "withTransaction(transaction) {\n            outbox.append(pending)" in CHAT
    and "prepareForOutgoingTailAppend(\n            following: nativePendingItemID(pending.id)\n        )" in CHAT
    and "app.previewOutgoingMessage(" in CHAT
    and "pendingTailID = id" in NATIVE
    and "if let tail = self.pendingTailID," in NATIVE
    and "self.order.contains(where: {" in NATIVE
    and "String(describing: $0) == tail" in NATIVE
    and "if Date() < followOwnSendUntil { return }" in CHAT
    and "pinToBottomImmediately(force: true)\n        pinToBottomSoon(force: true)" not in CHAT
    and "ChatScrollHandle.shared.allowAutomaticPinning()\n                nativeMessageController.scrollToBottom(animated: false)"
    in CHAT,
    "the pending bubble must settle after its native tail row has been laid out",
)
require(
    "func prepareForOutgoingTailAppend(following id: String)" in NATIVE
    and "outgoingTailHandler?(id)" in NATIVE
    and "outgoingTail: { [weak self] id in" in NATIVE
    and "self?.prepareOutgoingTail(id)" in NATIVE
    and "collection.isDecelerating" in NATIVE
    and "collection.setContentOffset(collection.contentOffset," in NATIVE
    and "animated: false)" in NATIVE,
    "outgoing sends must stop inertia through a send-only hook without changing scroll policy",
)
require(
    "UIHostingConfiguration" not in NATIVE
    and "UIHostingController" not in NATIVE
    and "clipsToBounds = true" in BUBBLE
    and "contentView.clipsToBounds = true" in BUBBLE
    and "case .text:\n            let quoteHeight = Self.quoteHeight(\n                model," in BUBBLE
    and "case .media:\n            imageView.frame = bubbleView.bounds" in BUBBLE
    and "nativeCell: @escaping (UICollectionView, IndexPath, Item) -> UICollectionViewCell?"
    in NATIVE,
    "pending and confirmed messages must share one native clipped row geometry",
)
require(
    "let prependDetector: (([Item], [Item]) -> Bool)?" in NATIVE
    and "let isPrepend = !isAppend && {" in NATIVE
    and "return detector(order.compactMap { lookup[$0] }, unique)" in NATIVE
    and "premeasure(" not in NATIVE
    and "prependDetector: { oldItems, nextItems in" in CHAT
    and "return nextItems.prefix(while: { $0.id != firstKept.id }).contains" in CHAT,
    "pending and confirmed bubbles must use append layout instead of the history prepend path",
)
require(
    "var commit = Transaction(animation: nil)" in CHAT
    and "withTransaction(commit)" in block,
    "confirmed bubbles must replace the pending row in one non-animated transaction",
)
require(
    "private func nativePendingItemID(_ clientId: String) -> String" in CHAT
    and "private func nativeMessageItemID(_ message: Message) -> String" in CHAT
    and "private func localOutgoingClientId(for message: Message) -> String?" in CHAT
    and "if let clientId = localOutgoingClientId(for: message)" in CHAT
    and "return message.id" in CHAT
    and "messages.compactMap { localOutgoingClientId(for: $0) }" in CHAT
    and "NativeGroupItem(id: nativeMessageItemID(message)" in CHAT
    and "NativeGroupItem(id: nativePendingItemID(pending.id)" in CHAT
    and "let layoutRevision: String" in CHAT
    and "nativeMessageLayoutRevision(" in CHAT
    and '"gap:\\(gapAfter(message))|runStart:' in CHAT
    and "following: nativePendingItemID(pending.id)" in CHAT,
    "only confirmed messages authored by this account may inherit the pending "
    "clientId row identity; other senders always keep their server message id",
)
require(
    "private func sendPendingMessageWithRetry(" in CHAT
    and "for attempt in 0..<3 {" in CHAT
    and "clientId: pending.id" in CHAT
    and "Task.sleep(\n                nanoseconds: UInt64(260_000_000 * (attempt + 1))"
    in CHAT
    and "if let lastError { throw lastError }" in CHAT,
    "transient send failures must retry the same idempotent client ID before "
    "showing a failure",
)
require(
    'ChatTheme.preset.rawValue' in CHAT
    and "case .outbox(let pending):" in CHAT
    and "themePreset: ChatTheme.preset" in CHAT
    and "lhs.themePreset == rhs.themePreset" in CHAT,
    "visible native message rows must invalidate when the chat theme changes",
)
require(
    "private var quoteAccentInk: Color" in CHAT
    and "private var quoteSecondaryInk: Color" in CHAT
    and "private var quoteSurface: Color" in CHAT
    and ".foregroundColor(quoteAccentInk)" in CHAT
    and ".foregroundColor(quoteSecondaryInk)" in CHAT
    and ".fill(quoteSurface)" in CHAT
    and "Color.dyn(0xE7EAE8, 0x303532).opacity(0.94)" in CHAT
    and "Color.dyn(0x238565, 0x47CEA5)" in CHAT
    and "Color.dyn(0x626A66, 0xB9C0BC)" in CHAT
    and "quoteSenderLabel.textColor = ChatTheme.usesClearGlass" in BUBBLE
    and "model.mine\n                        ? UIColor(ChatTheme.mineInk)\n"
        "                        : UIColor(ChatTheme.link)" in BUBBLE
    and "quoteTextLabel.textColor = ChatTheme.usesClearGlass" in BUBBLE
    and "model.mine\n                        ? UIColor(ChatTheme.secondaryOnMine)\n"
        "                        : UIColor(ChatTheme.secondary)" in BUBBLE,
    "light quote cards must keep readable sender and summary contrast",
)
require(
    "private func nativeOutboxModel(_ pending: PendingMsg)" in CHAT
    and "model.title = normalizedChatParagraphs(" in CHAT
    and "model.image = pendingMediaPreviews[pending.id]?.first" in CHAT
    and "NativeChatBubbleCell.size(for: model, width: width)" in CHAT
    and "Task {" not in CHAT[
        CHAT.index("private func nativeOutboxModel"):
        CHAT.index("private func nativePayload", CHAT.index("private func nativeOutboxModel"))
    ],
    "pending rows must build synchronously from the local outbox without network waits",
)
require(
    "return outbox.isEmpty\n                ? ChatFeedMetrics.terminalGap\n                : ChatFeedMetrics.runGap"
    in CHAT
    and '"gap:\\(gapAfter(message))"' in CHAT
    and '"gap:\\(pendingGapAfter(pending))"' in CHAT
    and "animated: shouldAnimateAutomaticBottomScroll" in CHAT
    and "Date() >= max(followOwnSendUntil, initialOpenQuietUntil)" in CHAT
    and "animated: Date() < followOwnSendUntil" not in CHAT,
    "outgoing confirmation must preserve the row gap and pin without animation",
)
require(
    "let tailRecalc = Set(nextOrder.suffix(2))" in NATIVE
    and "for item in unique where tailRecalc.contains(item.id)" in NATIVE
    and "nextSignatures[item.id] = parent.signature(item)" in NATIVE,
    "tail appends must remeasure the previous row when its following gap changes",
)

flush_start = CHAT.index("private func flushOutbox")
flush_end = CHAT.index("private func tapRedPacket", flush_start)
flush_block = CHAT[flush_start:flush_end]
require(
    "while !Task.isCancelled" in flush_block
    and "!$0.sending" in flush_block
    and "!attempted.contains($0.id)" in flush_block
    and "FileTransferCenter.shared.shouldHold($0.id)" in flush_block,
    "rapid sends must drain newly appended outbox items without another trigger",
)

print("message-send-handoff: passed")
