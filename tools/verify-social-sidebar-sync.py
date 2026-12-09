#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(
    encoding="utf-8"
)
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("social sidebar verification failed: " + message)


require(
    "private func scheduleSocialRefresh(immediate: Bool = false)" in SIDEBAR
    and 'case "social", "moment", "statusLike", "profile":' in SIDEBAR
    and "socialRefreshTask?.cancel()" in SIDEBAR
    and "scheduleSocialRefresh(immediate: true)" in SIDEBAR,
    "the profile sidebar must refresh follow, follower and like counts on social events",
)
require(
    "action: 'followers'" in SERVER
    and "action: 'following'" in SERVER
    and "action: 'like'" in SERVER
    and "likes: likes + profileLikes + momentLikes" in SERVER,
    "the server must emit follow/like updates and aggregate all received likes",
)
require(
    "python3 tools/verify-social-sidebar-sync.py" in WORKFLOW,
    "social sidebar synchronization must stay in the iOS gate",
)

print("social-sidebar-sync: passed")
