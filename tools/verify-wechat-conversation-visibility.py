#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
REALTIME = (ROOT / "Sources" / "Realtime.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
SERVER_TEST = (ROOT / "server" / "test" / "chat-actions.test.js").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(
            "WeChat conversation visibility verification failed: " + message
        )


require(
    "struct LastMessage: Codable, Hashable" in API
    and "var seq: Int?" in API
    and "case id, seq, senderId" in API
    and "func deleteChat(chatId: String, through: Int? = nil)" in API
    and "func hideChat(chatId: String, through: Int? = nil)" in API
    and "func showChat(chatId: String) async -> Chat?" in API,
    "hide/delete must carry a stable message-sequence cutoff and expose "
    "requester-scoped explicit-show",
)

require(
    "var lastMessageSeq: Int?" in APP
    and "var clearThrough: Int?" in APP
    and "var visible: Bool?" in APP
    and "private var locallyHiddenLastMessageSeq: [String: Int] = [:]" in APP
    and "private var locallyHiddenClearThrough: [String: Int] = [:]" in APP
    and "func hideChatLocally(_ chatId: String,\n"
        "                         operation: String? = nil,\n"
        "                         clearThrough: Int? = nil)" in APP
    and "func chatVisibilityThrough(_ chat: Chat) -> Int?" in APP
    and "func beginChatDeletionLocally(_ chat: Chat) -> Int?" in APP
    and 'let isDelete = operation == "delete"' in APP
    and "locallyHiddenUnread[chatId] = 0" in APP
    and "locallyHiddenUnread[chatId] = hidden?.muted == true" in APP
    and "private func flushPendingChatVisibilitySync() async" in APP
    and "await flushPendingChatVisibilitySync()" in APP
    and "through: locallyHiddenClearThrough[chatId]" in APP
    and "through: locallyHiddenLastMessageSeq[chatId]" in APP
    and 'if pendingOperation != "delete"' in APP
    and "func applyRemoteConversationRemoval(" in APP
    and "func prepareChatForExplicitOpen(_ chat: Chat) async" in APP
    and "await API.shared.showChat(chatId: chat.id)" in APP
    and "private func hiddenChatHasNewerActivity(_ chat: Chat) -> Bool" in APP
    and "return nextSeq > previousSeq" in APP,
    "hide must preserve history/unread/drafts; delete must clear through one "
    "durable snapshot, keep the pending cutoff across a reveal, and sync "
    "same-account removals without off-by-one resurrection",
)

hide_block = CHATS[
    CHATS.index("private func hide(_ chat: Chat, clear: Bool)"):
    CHATS.index("private func remove(_ chat: Chat)")
]
remove_block = CHATS[
    CHATS.index("private func remove(_ chat: Chat)"):
    CHATS.index("private func showConversationRemovalFeedback")
]
require(
    'operation: "hide"' in hide_block
    and "app.chatVisibilityThrough(chat)" in hide_block
    and "ChatDraftStore.shared.clear(chat.id)" not in hide_block
    and "app.forgetChatHistory(chat.id)" not in hide_block
    and "await API.shared.hideChat(" in hide_block
    and "through: through" in hide_block
    and "app.beginChatDeletionLocally(chat)" in remove_block
    and "app.chatVisibilityThrough(chat)" in remove_block
    and "ChatDraftStore.shared.clear(chat.id)" in remove_block
    and "await API.shared.deleteChat(" in remove_block
    and "through: through" in remove_block
    and "guard let last = chat.lastMessage else { return 0 }" in APP,
    "WeChat swipe semantics differ: 不显示 only hides, while 删除 clears local "
    "draft/history and uses the pre-action cutoff",
)

require(
    "var cleared = false" in REALTIME
    and "var hidden: Bool? = nil" in REALTIME
    and 'ev.hidden = obj["hidden"] as? Bool' in REALTIME
    and "case \"chat.removed\":" in APP
    and "payload.cleared == true" in APP
    and "payload.hidden ?? true" in APP
    and '|| (ev.cleared && ev.hidden == false)' in APP,
    "realtime and offline event replay must distinguish hide from clear+delete",
)

require(
    "const clear = String(query.get('clear') || '') === '1';" in SERVER
    and "const throughRaw = query.has('through') ? Number(query.get('through')) : NaN;" in SERVER
    and "const hasNewerActivity = requestedThrough !== null" in SERVER
    and "&& latestSeq > requestedThrough;" in SERVER
    and "const shouldHide = !hasNewerActivity;" in SERVER
    and "chat.flaggedUnread = (chat.flaggedUnread || [])" in SERVER
    and "seq: Number(last.seq) || 0" in SERVER
    and "seq: Number(message.seq) || 0" in SERVER
    and "parts[2] === 'show' && method === 'POST'" in SERVER
    and "chat.hiddenFor = (chat.hiddenFor || []).filter((id) => id !== user.id);" in SERVER
    and "cleared: clear," in SERVER
    and "hidden: shouldHide" in SERVER,
    "the server must persist a monotonic delete cutoff, never hide a stale "
    "retry over newer activity, and reveal only the user who opens the chat",
)

require(
    "不显示后的新消息" in SERVER_TEST
    and "主动打开不能影响对方自己的隐藏状态" in SERVER_TEST
    and "删除重试遇到更新的消息时不能再次隐藏会话" in SERVER_TEST
    and "删除只清到操作当时的截止序号" in SERVER_TEST
    and "不显示延迟重试遇到新消息时必须保持可见" in SERVER_TEST,
    "server regression must cover hide, delete, delayed retry and explicit open",
)

require(
    "python3 tools/verify-wechat-conversation-visibility.py" in WORKFLOW,
    "WeChat conversation visibility regression must run in the iOS gate",
)

print("wechat-conversation-visibility: passed")
