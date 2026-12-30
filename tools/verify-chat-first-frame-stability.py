#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
STORE = (ROOT / "Sources" / "LocalStore.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat first-frame stability failed: " + message)


require(
    "private var initialOpenSettling" in CHAT
    and CHAT.count("if initialOpenSettling {") >= 2,
    "first-frame settling must suppress direct and native size-change pinning",
)
require(
    "private var followsInitialTail = false" in TIMELINE
    and "self.followsInitialTail = parent.initiallyPinnedToBottom" in TIMELINE
    and "if self.followsInitialTail {" in TIMELINE
    and "self.setBottom(collection, animated: false)" in TIMELINE
    and "func scrollViewShouldScrollToTop(_ scrollView: UIScrollView) -> Bool" in TIMELINE
    and TIMELINE.count("followsInitialTail = false") >= 3,
    "an empty first render must reveal its placeholder without consuming the "
    "tail pin before real or cached messages arrive; only user navigation "
    "may release the initial tail follow latch",
)
tail_anchor = TIMELINE.index("if let tail = self.pendingTailID")
require(
    tail_anchor
        < TIMELINE.index("if self.waitsForInitialBottom {", tail_anchor)
        < TIMELINE.index("if self.followsInitialTail {", tail_anchor)
        < TIMELINE.index("if let anchor = oldAnchor", tail_anchor),
    "first-frame reveal and initial tail following must run before generic "
    "anchor restoration while preserving the one-shot outgoing-tail animation",
)
require(
    "private func settleInitialNativeScroll()" in CHAT
    and "nativeMessageController.scrollToBottom(animated: false)" in CHAT,
    "the shared native chat must settle before its first visible frame",
)
settle_start = CHAT.index("private func settleInitialNativeScroll()")
settle_end = CHAT.index("private func autoLoadOlder()", settle_start)
settle_block = CHAT[settle_start:settle_end]
require(
    "nativeMessageController.scrollToBottom" not in settle_block,
    "opening a chat must rely on the native pinned first frame instead of scrolling it again",
)
require(
    "initialOpenQuietUntil = Date().addingTimeInterval(0.55)" in CHAT
    and "private var shouldAnimateAutomaticBottomScroll" in CHAT
    and CHAT.count("animated: shouldAnimateAutomaticBottomScroll") == 2,
    "the first network reconciliation must pin without a visible bounce",
)
incoming_start = CHAT.index("if incomingMessage {")
incoming_end = CHAT.index("upsertVisibleMessage(message)", incoming_start)
require(
    "followOwnSendUntil = .distantPast" in CHAT[incoming_start:incoming_end]
    and "if let latest = messages.last,\n"
        "           latest.senderId != myId {\n"
        "            return false\n"
        "        }" in CHAT,
    "incoming messages must clear the outgoing-tail quiet window and snap to "
    "the tail immediately, while own-message arrival keeps its one-shot "
    "animation",
)
require(
    "collection.alpha = initiallyPinnedToBottom ? 0 : 1" in (ROOT / "Sources" / "NativeStaticList.swift").read_text(encoding="utf-8")
    and "completeInitialBottom" in (ROOT / "Sources" / "NativeStaticList.swift").read_text(encoding="utf-8"),
    "native chats must reveal only after the first bottom position is committed",
)
require(
    CHAT.count("initialOpenSettling = false") >= 2,
    "settling must end after restore, user interaction, or transition completion",
)
require(
    "private static func cachedTailCoversConversation" in CHAT
    and "rows.contains(where: { $0.id == expected.id })" in CHAT
    and "return cachedAt >= expectedAt" in CHAT
    and "let seed = normalizedSeed(initialMessages)" in CHAT
    and "if !rows.isEmpty {\n                messages =" in CHAT,
    "any local tail must render the chat immediately while network reconciles",
)
require(
    "if seed.isEmpty {\n            seed = normalizedSeed(" not in CHAT
    and "LocalStore.cachedChatTail(chat.id, limit: 200)" not in CHAT
    and "LocalStore.cachedMessages(" in CHAT
    and "await Task.detached(priority: .userInitiated)" in CHAT
    and "await loadOutbox()" in CHAT
    and "for pending in outbox" in CHAT
    and "merged[index] = pending" in CHAT
    and "merged.append(pending)" in CHAT,
    "view initialization must stay IO-free; supplied prefetch renders first "
    "while local history and outbox load off-main and merge live sends",
)
require(
    "static func cachedChatTail" in STORE
    and "LocalPersistence.loadChatRange(" in STORE
    and "LocalStore.cachedChatTail(chatId, limit: 200)" in APP
    and "Task.detached(priority: .userInitiated)" in APP[
        APP.index("func prepareChatForImmediatePresentation"):
        APP.index("func presentChatAfterCardDismissal")
    ]
    and "LocalStore.cachedChatTail(chat.id, limit: 200)" not in CHAT,
    "chat entry must prewarm only the bounded first-page tail off-main",
)
require(
    "app.rememberChatPageMessages(chat.id, [message])" in CHAT
    and "app.rememberChatPageMessages(chat.id, snapshot)" in CHAT
    and "ChatDetailView.outboxPersistenceQueue.sync {}" in CHAT
    and "let outboxSnapshot = outbox" in CHAT
    and "prefetched[chatId] = Array(ordered.suffix(240))" in APP,
    "confirmed messages, outbox snapshots and re-entry pages must stay "
    "consistent across a quick chat exit and return",
)
init_start = CHAT.index("init(chat: Chat,")
init_end = CHAT.index("@EnvironmentObject var app", init_start)
init_block = CHAT[init_start:init_end]
require(
    "LocalStore.cachedChatTail" not in init_block
    and "LocalPersistence.loadOutbox" not in init_block
    and "ChatThemeStore.shared.activate" not in init_block
    and "_outbox = State(initialValue: [])" in init_block,
    "chat view construction must not touch SQLite, shared theme publishers "
    "or any state that can re-enter SwiftUI rendering",
)
send_start = CHAT.index("private func send(kind: String")
send_end = CHAT.index("private func flushOutbox()", send_start)
send_block = CHAT[send_start:send_end]
require(
    CHAT.count("if Date() < followOwnSendUntil { return }") >= 2
    and "pinToBottomImmediately(force: true)" not in send_block
    and "pinToBottomSoon(force: true)" not in send_block,
    "own-message insertion must settle once without stacking repeated bottom pins",
)
require(
    "python3 tools/verify-chat-first-frame-stability.py" in WORKFLOW,
    "first-frame jump regression must run in the iOS gate",
)
outbox_start = CHAT.index("private func nativeOutboxModel")
outbox_end = CHAT.index("private func nativePayload", outbox_start)
outbox_block = CHAT[outbox_start:outbox_end]
require(
    "var message = Message(" in outbox_block
    and "kind: pending.kind" in outbox_block
    and "model = nativeBubbleModel(message)" in outbox_block
    and 'model.timeText = ""' in outbox_block,
    "pending cards and stickers must render their final native type on the first frame",
)

print("chat-first-frame-stability: passed")
