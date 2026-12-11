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
    "Task { await app.loadChats() }\n"
    "                    dismiss()" in sheet
    and "Task { await app.loadChats() }\n"
    "                    dismiss()\n"
    "                } else {" in sheet,
    "a committed friend request must dismiss immediately and refresh chats in the background",
)
require(
    "private var addFriendHero: some View" in PROFILE
    and "private var recentSearchSection: some View" in PROFILE
    and "friend.recentSearches" in PROFILE
    and "private func addFriendActionTile(" in PROFILE
    and "GridItem(.flexible(), spacing: 10)" in PROFILE
    and 'Tr("发现朋友")' in PROFILE,
    "the add-friend page must use the platform search hero, recent searches and "
    "a two-level quick-action grid",
)
require(
    "python3 tools/verify-add-friend-stable-identity.py" in WORKFLOW,
    "stable friend-request identity regression must run in the iOS gate",
)

print("add-friend-stable-identity: passed")
