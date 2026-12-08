#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("add-friend identity verification failed: " + message)


start = PROFILE.index("struct FriendApplySheet: View")
end = PROFILE.index("struct FriendRemarkSheet: View", start)
sheet = PROFILE[start:end]
require(
    "if !user.id.isEmpty {\n"
    "                    result = try await API.shared.addFriend(userId: user.id, note: trimmed)"
    in sheet
    and "} else if let un = user.username, !un.isEmpty {"
    in sheet,
    "friend requests must submit the resolved user ID before any username fallback",
)
require(
    "python3 tools/verify-add-friend-stable-identity.py" in WORKFLOW,
    "stable friend-request identity regression must run in the iOS gate",
)

print("add-friend-stable-identity: passed")
