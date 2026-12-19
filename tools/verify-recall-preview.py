#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
EFFECT = (ROOT / "Sources" / "NativeChatRecallEffect.swift").read_text(
    encoding="utf-8"
)
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WEB_APP = (ROOT / "server" / "public" / "app.js").read_text(encoding="utf-8")
WEB_M = (ROOT / "server" / "public" / "m.js").read_text(encoding="utf-8")
STORE = (ROOT / "server" / "lib" / "message-reliability.js").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("recall preview verification failed: " + message)


require(
    "if recallSummary(localLast)," in APP
    and "!recallSummary(server.lastMessage)" in APP,
    "same-message server snapshots must not overwrite a local recall summary",
)
require(
    "if recallSummary(localLast), !recallSummary(serverLast)" in APP,
    "optimistic recall summaries must survive until the server catches up",
)
require(
    'Tr("你撤回了一条消息")' in APP
    and 'Tr("对方撤回了一条消息")' in APP
    and 'Tr("撤回了一条消息")' in APP,
    "recall markers must be recognized in every supported locale",
)
require(
    "messageById(chatId, messageId)" in STORE
    and "store.messageById(chat.id, messageId)" in SERVER
    and "store.syncMessages(chat.id, [msg])" in SERVER
    and "if (msg.recalled === true) return { message: msg, alreadyRecalled: true }"
    in SERVER
    and "if (hasLegacyMessageFile(chat.id))" in SERVER,
    "recall must locate hot, archived and legacy messages by id, persist "
    "through the durable overlay and stay idempotent on retries",
)
require(
    "function recallMessage(user, chatId, messageId, options)" in SERVER
    and "const adminForce = !!(options && options.adminForce);" in SERVER
    and "(!adminForce && !chat.memberIds.includes(user.id))" in SERVER
    and "String(msg.senderId || '') !== String(user.id || '')" in SERVER
    and "只能撤回自己的消息" in SERVER
    and "const recallMinutes = Number(readIm().recallMinutes)" in SERVER
    and "管理员关闭了消息撤回" in SERVER
    and "Date.now() - Date.parse(String(msg.createdAt)) > recallMinutes * 60 * 1000"
    in SERVER
    and "byAdmin: adminForce" in SERVER
    and "recallMessage(admin, chatId, parts[2], {\n      adminForce: true"
    in SERVER
    and "saveMessagesFile(chat.id, messages)" not in SERVER[
        SERVER.index("if (sub === 'messages' && parts[3] === 'recall'"):
        SERVER.index("if (sub === 'chats'", SERVER.index("if (sub === 'messages' && parts[3] === 'recall'"))
    ],
    "user recall, retries and admin force recall must share one durable "
    "single-message state transition instead of rewriting a truncated chat",
)
require(
    "const ownerTarget = chatOwnerTarget(chatId)" in SERVER
    and "postShardJson(\n        ownerTarget,\n        '/__shard/message-recall'"
    in SERVER
    and "parsed.pathname === '/__shard/message-recall'" in SERVER
    and "!isLocalClusterTarget(chatOwnerTarget(chatId))" in SERVER
    and "const result = recallMessage(actor, chatId, messageId)" in SERVER,
    "public recall must route by chatId to the message owner shard and the "
    "owner must execute the same durable recall transition",
)
require(
    "@State private var recalledMessageIds: Set<String> = []" in CHAT
    and '"chris.recalled." + chat.id' in CHAT
    and "Array(recalledMessageIds.suffix(3000))" in CHAT
    and "guard recalledMessageIds.contains(row.id) else { return row }"
    in CHAT
    and "if recalledMessageIds.contains(message.id)" in CHAT
    and "recalledMessageIds.insert(messageId)" in CHAT
    and "recalledMessageIds.removeAll()" in CHAT
    and "private func canRecall(_ message: Message) -> Bool {\n"
        "        guard !message.isRecalled,\n"
        "              !message.id.isEmpty,\n"
        "              message.senderId == myId,\n"
        "              let createdAt = TimeFmt.date(message.createdAt) else { return false }\n"
        "        let minutes = Int(UIConfig.num(\"chatRecallMinutes\", 2).rounded())\n"
        "        guard minutes > 0 else { return false }\n"
        "        return Date().timeIntervalSince(createdAt) <= Double(minutes) * 60\n"
        "    }" in CHAT
    and "if m.isRecalled {\n            var recalledActions: [MsgAction] = []"
    in CHAT
    and "let visible = picked.filter { !$0.isRecalled }" in CHAT
    and "if (msg.type === 'recall') {" in WEB_APP
    and "applyRecallState(msg.chatId, msg.messageId);" in WEB_APP
    and "function applyRecallState(chatId, messageId)" in WEB_APP
    and "applyRecallState(chatId, messageId);" in WEB_APP
    and "if (msg.type === 'recall') {" in WEB_M
    and "scheduleChatReload();" in WEB_M[
        WEB_M.index("if (msg.type === 'recall') {"):
        WEB_M.index("if (msg.type === 'message') {", WEB_M.index("if (msg.type === 'recall') {"))
    ],
    "native and web clients must make recall monotonic locally, update the "
    "active bubble and refresh every conversation summary",
)
require(
    "final class NativeChatRecallEffectView: UIView" in EFFECT
    and 'CAKeyframeAnimation(keyPath: "strokeStart")' in EFFECT
    and 'CAKeyframeAnimation(keyPath: "strokeEnd")' in EFFECT
    and "private func addRetractingStars(to target: CGPoint)" in EFFECT
    and "private func addTextParticles(toward target: CGPoint)" in EFFECT
    and "private func addRetractGlint(at point: CGPoint)" in EFFECT
    and "deadline: .now() + 0.82" in EFFECT
    and "func playRecallAnimation() -> Bool" in CELL
    and "bubbleView.snapshotView(" in CELL
    and "NativeChatRecallEffectView(" in CELL
    and "UIAccessibility.isReduceMotionEnabled" in CELL
    and "private final class RecallTransitionGate" in CHAT
    and "recallTransitionGate.active.insert(messageId)" in CHAT
    and "private func applyRecallTransition(" in CHAT
    and "playRecallAnimationIfVisible(messageId)" in CHAT
    and "try? await Task.sleep(nanoseconds: 430_000_000)" in CHAT
    and "CAEmitterLayer" not in EFFECT,
    "recall must use a one-shot native snapshot dissolve with starlight "
    "retraction, text particles, duplicate-event guarding and reduced-motion "
    "fallback",
)

print("recall-preview: passed")
