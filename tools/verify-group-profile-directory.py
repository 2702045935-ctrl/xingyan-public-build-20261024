#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
DIRECTORY = (ROOT / "Sources" / "UserProfileDirectory.swift").read_text(
    encoding="utf-8"
)
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group-profile-directory verification failed: " + message)


require(
    "var memberIdsTruncated: Bool?" in API
    and "memberIdsTruncated: chat.type === 'group'" in SERVER,
    "chat summaries must distinguish a member preview from a complete roster",
)
require(
    "final class UserProfileDirectory" in DIRECTORY
    and "profiles: [String: User]" in DIRECTORY
    and "private init(limit: Int = 12_000)" in DIRECTORY
    and "profile.alias = nil" in DIRECTORY
    and "profiles.removeValue(forKey: id)" in DIRECTORY,
    "public profiles must be shared by userId with a bounded LRU",
)
require(
    API.count("UserProfileDirectory.shared.merge(") >= 3
    and "removeGroupAlias: true" in API,
    "member-page APIs must merge public profiles without group alias leakage",
)
require(
    "UserProfileDirectory.shared.profile(id: id)" in APP
    and "UserProfileDirectory.shared.removeAll()" in APP,
    "app profile lookup must use the shared directory and clear on account reset",
)
require(
    'get("/api/chats/\\(chatId)/members?limit=100' not in API
    and "cursor=\\(max(0, cursor))" in API
    and "limit: 100" in GROUP,
    "member directory loading must stay cursor-paged",
)
require(
    "python3 tools/verify-group-profile-directory.py" in WORKFLOW,
    "the shared profile directory regression must run in the iOS gate",
)

print("group-profile-directory: passed")
