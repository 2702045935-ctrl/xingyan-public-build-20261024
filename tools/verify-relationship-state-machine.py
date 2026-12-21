#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
STORE = (ROOT / "server" / "lib" / "relationship-state.js").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
REALTIME = (ROOT / "Sources" / "Realtime.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("relationship state verification failed: " + message)


require(
    "friend_state TEXT NOT NULL" in STORE
    and "friend_version INTEGER NOT NULL" in STORE
    and "block_state TEXT NOT NULL" in STORE
    and "block_version INTEGER NOT NULL" in STORE
    and "relationship_operations" in STORE
    and "relationship_outbox" in STORE,
    "friend and block require independent versioned durable state machines",
)
require(
    "CREATE TABLE IF NOT EXISTS relationship_requests" in STORE
    and "state = 'pending'" in STORE
    and "state = 'accepted'" in STORE
    and "createFriendRequest(" in STORE
    and "respondFriendRequest(" in STORE,
    "New Friends must use a durable request state machine",
)
require(
    "function relationshipDeletedBetween(aId, bId)" in SERVER
    and "listFriendPeers(userId)" in SERVER
    and "sendTo(target.id, { type: 'friend', action: 'removed'" not in SERVER
    and "setBlockState(" in SERVER,
    "unilateral delete and independent blocking must govern server authorization",
)
require(
    "parts[0] === 'relationships' && parts[1] === 'sync'" in SERVER
    and "changesAfter(user.id, since, limit)" in SERVER,
    "relationship state must expose cursor synchronization",
)
require(
    "outboxBatch(500)" in SERVER
    and "markOutboxDelivered" in SERVER
    and "'/__shard/relationship-replicate'" in SERVER
    and "applyReplicaEdge(record.edge)" in SERVER,
    "distributed relationship state requires durable outbox replication",
)
require(
    "pushRelationMessage(c2, '你们已成为朋友，现在可以开始聊天了'" in SERVER
    and "pushRelationMessage(c0, '你们已成为朋友，现在可以开始聊天了'" in SERVER
    and "chat: c2 ? chatSummary(c2, target.id) : null" in SERVER
    and "chat: c0 ? chatSummary(c0, target.id) : null" in SERVER
    and "chat: newChat ? chatSummary(newChat, f.fromId) : null" in SERVER
    and "chat: newChat ? chatSummary(newChat, user.id) : null" in SERVER,
    "friend acceptance must emit the chat summary and relationship prompt "
    "for immediate conversation visibility",
)
require(
    "struct RelationshipEdge" in API
    and "func relationshipChanges(since:" in API
    and "friendVersion" in API
    and "blockVersion" in API,
    "the client must decode versioned relationship edges",
)
require(
    "func syncRelationshipChanges() async" in APP
    and "incoming.friendVersion > merged.friendVersion" in APP
    and "incoming.blockVersion > merged.blockVersion" in APP
    and "onChange(of: realtime.ready)" in APP,
    "the client must apply relationship changes monotonically and resync on reconnect",
)
require(
    "struct RelationshipEdge: Equatable, Codable" in API
    and "private var relationshipEdges: [String: RelationshipEdge] = [:]" in APP
    and 'let key = "chris.relationshipEdges.v1." + userId' in APP
    and "applyFriendBlocked(" in APP
    and "friendState: \"deleted\"" in APP
    and "friendState: \"accepted\"" in APP
    and "persistRelationshipEdges()" in APP,
    "relationship side effects must persist independently for delete and block",
)
require(
    "var relationshipEdge: RelationshipEdge?" in REALTIME
    and 'obj["edge"] as? [String: Any]' in REALTIME
    and '"relationship"' in REALTIME,
    "realtime delivery must carry relationship machine versions",
)
require(
    "python3 tools/verify-relationship-state-machine.py" in WORKFLOW,
    "relationship state regression must run in the iOS gate",
)

print("relationship-state-machine: passed")
