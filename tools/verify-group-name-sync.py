#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
STATE = (ROOT / "Sources" / "GroupNameSyncState.swift").read_text(
    encoding="utf-8"
)
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
INFO = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NOTIFY = (ROOT / "Sources" / "InAppGroupNotification.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
SAVE_NAME = INFO.split("private func saveName()", 1)[1].split(
    "private func clearHistory()", 1
)[0]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group name synchronization failed: " + message)


require(
    "struct GroupNameOperation: Equatable" in STATE
    and "struct GroupNameSettlement: Equatable" in STATE
    and "final class GroupNameSyncState" in STATE
    and "private var pending: [String: GroupNameOperation]" in STATE
    and "private var overrides: [String: StoredOverride]" in STATE
    and "private var rollbackOverrides: [UUID: StoredOverride]" in STATE
    and "private static let maximumOverrideAge: TimeInterval = 120" in STATE
    and "func begin(" in STATE
    and "func settle(" in STATE
    and "func protectedName(" in STATE
    and "pending[operation.chatId]?.id == operation.id" in STATE
    and "if let previousOverride" in STATE
    and "staleNames: [String]" in STATE
    and "var acceptedByServer: Bool?" in STATE
    and "acceptedByServer: true" in STATE
    and "if override.acceptedByServer != true," in STATE,
    "group rename must use one versioned, rollback-safe local-first state machine",
)
require(
    "private let groupNameState = GroupNameSyncState()" in APP
    and "groupNameState.reset()" in APP
    and "func beginGroupNameChange(" in APP
    and "func finishGroupNameChange(" in APP
    and "private func applyingLocalGroupName(to chat: Chat) -> Chat" in APP
    and "updated[index].title = operation.desiredName" in APP
    and "updated[index].title = settlement.name" in APP
    and "@Published private(set) var chatListRefreshRevision = 0" in APP
    and "chatListRefreshRevision &+= 1" in APP
    and "return applyingLocalGroupName(to: out)" in APP
    and "applyingLocalGroupName(\n                    to: applyAnnouncementOverlay(server, local: nil)" in APP
    and "chats[index] = applyingLocalGroupName(" in APP
    and "row = previous.map {\n                applyingLocalGroupName(" in APP
    and "updateActiveGroupNotificationName(" in APP
    and "syncRenamedGroupSnapshots(" in APP
    and "live.title = name" in APP
    and "floatingChat = pip" in APP
    and "CallCenter.shared.replaceGroupTitle(" in APP
    and "persistCurrentChatList()" in APP,
    "every server chat merge and realtime delivery must pass through the protected local group name",
)
require(
    "app.beginGroupNameChange(\n            chatId: chat.id,\n            name: n\n        )" in SAVE_NAME
    and "let result = await API.shared.updateChatInfoName(" in SAVE_NAME
    and "app.finishGroupNameChange(\n"
        "                operation,\n"
        "                serverName: result.error == nil\n"
        "                    ? (result.name ?? n)\n"
        "                    : nil\n"
        "            )" in SAVE_NAME
    and 'syncState.beginOperation("name")' in SAVE_NAME
    and 'syncState.finishOperation("name", token: token)' in SAVE_NAME
    and "await app.loadChats()" not in SAVE_NAME
    and "showRename = false" in SAVE_NAME,
    "group info must commit the new name locally before awaiting the server",
)
require(
    "cachedChatRefreshRevision = app.chatListRefreshRevision" in CHATS
    and "cachedChatRefreshRevision == app.chatListRefreshRevision" in CHATS
    and "cachedChatEntriesRevision &+ app.chatListRefreshRevision" in CHATS
    and ".onChange(of: app.chatListRefreshRevision)" in CHATS
    and "refreshChatListCache(chatSnapshot())" in CHATS,
    "the conversation list must invalidate its passive cache even when the "
    "rename happened behind a full-screen group info page",
)
require(
    "chat.name" not in CHAT
    and "chat.title" not in CHAT
    and "private var liveChat: Chat" in CHAT
    and "return liveChat.name" in CHAT
    and "DirectChatInfoView(chat: liveChat" in CHAT
    and "TransferView(chat: liveChat" in CHAT
    and "AICallView(chat: liveChat)" in CHAT
    and "GroupInfoView(chat: liveChat" in CHAT
    and "ChatSearchView(chat: liveChat)" in CHAT
    and "BillDetailView(chat: liveChat" in CHAT,
    "chat detail must read every visible conversation name from the live chat row",
)
require(
    "func replacingGroupName(_ name: String)" in NOTIFY,
    "an active in-app group notification must follow the renamed group immediately",
)
require(
    "python3 tools/verify-group-name-sync.py" in WORKFLOW,
    "group rename state-machine regression must run in the iOS gate",
)

print("group-name-sync: passed")
