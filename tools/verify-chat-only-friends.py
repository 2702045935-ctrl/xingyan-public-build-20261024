#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "ChatOnlyFriendsView.swift").read_text(
    encoding="utf-8"
)
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat-only friends verification failed: " + message)


require(
    "struct ChatOnlyFriendsView: View" in VIEW
    and '(chat.type ?? "direct") == "direct"' in VIEW
    and "!chat.isOfficialConversation" in VIEW
    and "friends.contains(peerId)" in VIEW
    and "$0.activityDate > $1.activityDate" in VIEW,
    "the destination must list recent direct chats with real friends, newest first",
)
require(
    ".listStyle(.insetGrouped)" in VIEW
    and "ForEach(sections)" in VIEW
    and "friendRow(row)" in VIEW
    and "ChatNotificationVisual.color" in VIEW
    and "TimeFmt.list(row.chat.listTimestamp)" in VIEW
    and "onOpenChat(row.chat)" in VIEW,
    "the page must use a native grouped conversation layout with time, unread "
    "state and a working chat destination",
)
require(
    'case "chatOnly": path.append("chatOnly")' in CONTACTS
    and 'else if key == "chatOnly"' in CONTACTS
    and "ChatOnlyFriendsView { chat in" in CONTACTS
    and "private func openFunc(_ key: String)" in CONTACTS,
    "both contacts entry paths must open the dedicated recent-friend chat page",
)
require(
    "python3 tools/verify-chat-only-friends.py" in WORKFLOW,
    "chat-only friends regression must run in the iOS gate",
)

print("chat-only-friends: passed")
