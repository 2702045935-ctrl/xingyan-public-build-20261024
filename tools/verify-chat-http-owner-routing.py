#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat HTTP owner routing verification failed: " + message)


require(
    "function proxyChatHttpToOwner(req, res, chatId)" in SERVER
    and "const target = chatOwnerTarget(chatId);" in SERVER
    and "if (!ownerPort || ownerPort === PORT) return false;" in SERVER
    and "req.pipe(upstream);" in SERVER,
    "chat-scoped HTTP requests need a streaming owner relay",
)
require(
    "const user = currentUser(req);" in SERVER
    and "if (user && parts[0] === 'chats' && parts[1] && parts.length >= 3"
    in SERVER
    and "proxyChatHttpToOwner(req, res, parts[1])" in SERVER,
    "the owner relay must run before local chat route handlers consume the body",
)
require(
    "fail(res, 503, '\u804a\u5929\u5206\u7247\u6682\u65f6\u4e0d\u53ef\u7528\uff0c\u8bf7\u91cd\u8bd5')"
    in SERVER,
    "owner relay failures must fail closed",
)

print("chat-http-owner-routing: passed")
