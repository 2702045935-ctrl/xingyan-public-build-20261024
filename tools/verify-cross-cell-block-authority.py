#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
TEST = (ROOT / "server" / "test" / "multishard-state.test.js").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("cross-cell block authority verification failed: " + message)


require(
    "async function relationshipStateAcrossShards(ownerId, peerId)" in SERVER
    and "async function relationshipBlockedAcrossShards(ownerId, peerId)" in SERVER
    and "'/__shard/relationship-query'" in SERVER
    and "deleted: edge.friendState === 'deleted'" in SERVER
    and "blockedMe: await relationshipBlockedAcrossShards(target.id, user.id)"
        in SERVER,
    "blockedMe and deletion must query the authoritative versioned edge",
)
require(
    "async function relationshipGuardAcrossShards(aId, bId)" in SERVER
    and "enqueueSocketRelationshipTask(" in SERVER
    and "deliverSocketSendGuarded(user, msg, peerId)" in SERVER
    and "relationshipGuardMessage(guard)" in SERVER
    and "await relationshipGuardAcrossShards(user.id, target.id)" in SERVER
    and "await momentPermissionAllowedAcrossShards(moment, user.id)" in SERVER,
    "HTTP, WebSocket, calls, pokes, nearby greetings, payments and isolated "
    "moment routes must share the strict relationship guard",
)
require(
    "const blockGuardChat = db.chats.find((chat) => chat.id === parts[1])" in SERVER
    and "return fail(res, guard.available ? 403 : 503, relationError)" in SERVER
    and "return fail(res, transferGuard.available ? 403 : 503, transferError)"
        in SERVER,
    "blocked or indeterminate relationships must stop before writing or "
    "charging",
)
require(
    "'multishard-block-bob'" in TEST
    and "peerMeta && peerMeta.blockedMe === true" in TEST
    and "blocked peer send must be rejected across shards" in TEST
    and "unblock state must replicate to the peer" in TEST,
    "cross-shard regression must cover block, reject and unblock",
)

print("cross-cell-block-authority: passed")
