#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("pin owner routing verification failed: " + message)


require(
    "if (user && parts[0] === 'chats' && parts[1] && parts.length >= 3\n"
        "      && proxyChatHttpToOwner(req, res, parts[1])) {" in SERVER
    and "if (!ownerTarget) return fail(res, 503, '会话归属暂时不可用');\n"
        "    if (!isLocalClusterTarget(ownerTarget)) {\n"
        "      const relayed = await postShardJson(ownerTarget, '/__shard/chat-pin'"
    not in SERVER,
    "chat pin requests must reuse the same one-hop owner proxy as every "
    "other chat-scoped route instead of re-running dynamic discovery inside "
    "the pin handler and rejecting all writes while ownership refreshes",
)
require(
    "parsed.pathname === '/__shard/chat-pin'" in SERVER
    and "const ownerShard = chatRoutePlanEnforced && chatRoutePlan" in SERVER
    and "ownerShard !== localShard" in SERVER,
    "owner shard must validate and persist chat pin state",
)
require(
    "chat.pinnedFor = Array.from(set)" in SERVER
    and "saveChats()" in SERVER
    and "机器人会话永远置顶" not in SERVER
    and SERVER.count("if (body.pinned === false)") >= 1
    and SERVER.count("if (body.pinned === true)") >= 1
    and SERVER.count("forced: false") >= 2,
    "pin state must persist on the owning shard and every conversation, "
    "including bot rooms, must remain explicitly unpinnable",
)

print("pin-owner-routing: passed")
