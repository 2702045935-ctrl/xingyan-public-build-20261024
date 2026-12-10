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
    "async function relationshipBlockedAcrossShards(ownerId, peerId)" in SERVER
    and "'/__shard/relationship-query'" in SERVER
    and "blockedMe: await relationshipBlockedAcrossShards(target.id, user.id)"
        in SERVER,
    "blockedMe must query the authoritative versioned edge",
)
require(
    "if (await relationshipBlockedAcrossShards(user.id, blockGuardPeer))" in SERVER
    and "if (await relationshipBlockedAcrossShards(blockGuardPeer, user.id))"
        in SERVER,
    "direct sends must guard both relationship directions",
)
require(
    "const blockGuardChat = db.chats.find((chat) => chat.id === parts[1])" in SERVER
    and "return fail(res, 403, '消息已发出，但被对方拒收了')" in SERVER,
    "the send path must stop before writing while blocked",
)
require(
    "'multishard-block-bob'" in TEST
    and "peerMeta && peerMeta.blockedMe === true" in TEST
    and "blocked peer send must be rejected across shards" in TEST
    and "unblock state must replicate to the peer" in TEST,
    "cross-shard regression must cover block, reject and unblock",
)

print("cross-cell-block-authority: passed")
