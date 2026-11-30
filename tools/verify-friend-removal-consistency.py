#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
TEST = (ROOT / "server" / "test" / "multishard-state.test.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("friend-removal consistency verification failed: " + message)


require(
    "function friendIds(userId)" in SERVER
    and "friendState === 'friend'" in SERVER
    and "RelationshipStateStore" in SERVER,
    "friend lists must read the directional relationship state machine",
)
require(
    "setFriendState(" in SERVER
    and "setBlockState(" in SERVER
    and "friend_version" in (ROOT / "server" / "lib" / "relationship-state.js").read_text(
        encoding="utf-8"
    )
    and "block_version" in (ROOT / "server" / "lib" / "relationship-state.js").read_text(
        encoding="utf-8"
    ),
    "friend deletion and blocking must use independent versioned state machines",
)
require(
    "function relationshipDeletedBetween(aId, bId)" in SERVER
    and "relationshipDeletedBetween(user.id, peerId)" in SERVER,
    "message authorization must reject either direction after unilateral deletion",
)
require(
    "ok(res, { removed: true, alreadyRemoved })" in SERVER
    and "const alreadyRemoved" in SERVER,
    "friend deletion must be idempotent",
)
require(
    "parts[0] === 'relationships' && parts[1] === 'sync'" in SERVER
    and "changesAfter(user.id, since, limit)" in SERVER,
    "relationship state must expose cursor-based multi-device sync",
)
require(
    "emitRelationshipEdge(removedEdge, 'friend')" in SERVER
    and "sendTo(user.id, { type: 'friend', action: 'removed'" in SERVER
    and "sendTo(target.id, { type: 'friend', action: 'removed'" not in SERVER,
    "deletion must update the actor direction without notifying the peer",
)
require(
    "unilateral delete must retain the peer direction on another shard" in TEST
    and "deleted friend must not bypass send guard on another shard" in TEST,
    "cross-shard regression must attempt a send after deletion",
)
require(
    "node server/test/multishard-state.test.js" in WORKFLOW,
    "cross-shard friend deletion regression must run in the iOS gate",
)

print("friend-removal-consistency: passed")
