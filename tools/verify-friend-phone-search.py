#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("friend phone search verification failed: " + message)


require(
    "(phoneQuery\n"
    "        && (myFriends.has(u.id) || userPrivacy(u).addByPhone)\n"
    "        && normalizePhone(u.phone) === phoneQ)"
    in SERVER,
    "an exact phone search must resolve existing friends even when add-by-phone is disabled",
)
require(
    "python3 tools/verify-friend-phone-search.py" in WORKFLOW,
    "friend phone-search regression must run in the iOS gate",
)

print("friend-phone-search: passed")
