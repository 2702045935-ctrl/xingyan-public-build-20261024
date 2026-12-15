#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group dismiss state verification failed: " + message)


require(
    "var dismissed: Bool?" in API,
    "the client must decode the server's authoritative dismissed flag",
)
require(
    "func removeChatLocally(_ chatId: String, operation: String? = nil)" in APP
    and "if openChat?.id == chatId" in APP
    and "if floatingChat?.id == chatId" in APP
    and ".chrisChatUnavailable" in APP
    and 'userInfo: ["clearPending": true]' in APP,
    "server removal must close every live surface and stop pending sends",
)
require(
    "chat.dismissed == true" in APP,
    "the client must treat an explicit dismissed flag as terminal",
)
require(
    "if (c.dismissed === true) return false;" in SERVER
    and "dismissed: !!chat.dismissed" in SERVER
    and SERVER.count("groupMembershipStore().removeGroup(chat.id)") >= 3,
    "the server must remove dismissed groups from lists and membership storage",
)
require(
    "private var terminatedGroupIds: Set<String> = []" in APP
    and "func terminateGroupLocally(_ chatId: String, operation: String? = nil)" in APP
    and "terminatedGroupIds.contains(chat.id)" in APP
    and "if terminatedGroupIds.contains(id)" in APP
    and "terminatedGroupIds.remove(chatId)" in APP,
    "a locally dissolved group must remain terminal until an API failure "
    "explicitly restores it",
)
require(
    "case \"message\", \"chat\":" in APP
    and "applyRemoteConversationRemoval(" in APP
    and APP.count("applyRemoteConversationRemoval(") >= 3
    and "removeChatLocally(chat.id)" in APP
    and "removeChatLocally(incomingChat.id)" in APP,
    "realtime and resync removal paths must use the same terminal reducer",
)
require(
    "private struct HiddenChatTombstone: Codable" in APP
    and "var terminal: Bool?" in APP
    and "terminal: terminatedGroupIds.contains(id)" in APP
    and "if row.terminal == true" in APP
    and "private var hiddenChatOperations: [String: String] = [:]" in APP
    and "operation: hiddenChatOperations[id]" in APP
    and "private func flushPendingChatVisibilitySync() async" in APP
    and "await flushPendingChatVisibilitySync()" in APP
    and 'operation == "dismiss"' in APP
    and 'operation == "leave"' in APP
    and 'let key = "chris.hiddenChats.v1." + userId' in APP
    and "restoreHiddenChatTombstones(userId: cached.id)" in APP
    and "persistHiddenChatTombstones()" in APP
    and "func ensureHiddenChatTombstonesLoaded()" in APP
    and "guard !nextID.isEmpty else { return false }" in APP
    and "let hasExplicitNewMessage = !nextMessageID.isEmpty" in APP
    and 'let key = "chris.relationshipEdges.v1." + userId' in APP
    and "applyRelationshipSideEffects(" in APP
    and "friendState: \"deleted\"" in APP
    and "friendState: \"accepted\"" in APP
    and "isDirectChatRemovedByRelationship" in APP
    and "ensureHiddenChatTombstonesLoaded()" in APP[
        APP.index("func loadChats() async"):
        APP.index("private func prefetchChatAvatars", APP.index("func loadChats() async"))
    ]
    and "已在本机删除" in (
        ROOT / "Sources" / "GroupInfoView.swift"
    ).read_text(encoding="utf-8")
    and "app.show(err + \"；\" + Tr(\"已在本机删除\"))" in (
        ROOT / "Sources" / "ChatsView.swift"
    ).read_text(encoding="utf-8")
    and "已在本机解散" in (
        ROOT / "Sources" / "GroupInfoView.swift"
    ).read_text(encoding="utf-8")
    and "已在本机退出" in (
        ROOT / "Sources" / "GroupInfoView.swift"
    ).read_text(encoding="utf-8")
    and "terminateGroupLocally(\n            chat.id,\n            operation: wasOwner ? \"dismiss\" : \"leave\"" in (
        ROOT / "Sources" / "GroupInfoView.swift"
    ).read_text(encoding="utf-8"),
    "deleted chats, friends and exited groups must persist account-scoped "
    "tombstones and release only for an explicit new message or re-add",
)

print("group-dismiss-state: passed")
