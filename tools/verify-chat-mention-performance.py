#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PANEL = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat mention performance verification failed: " + message)


require(
    "private func seedMentionMembersFromLocalGroup()" in CHAT
    and "chatMembersPage(" in CHAT
    and "limit: 200" in CHAT
    and "try? await Task.sleep(nanoseconds: 140_000_000)" in CHAT
    and "mentionSearchGeneration" in CHAT
    and "private func loadMoreMentionMembers()" in CHAT,
    "@ must paint locally, page members, debounce search and ignore stale responses",
)
require(
    "query: String = \"\"" in API
    and "&q=\\(encodedQuery)" in API
    and "const rawQuery = query && query.get" in SERVER
    and ".includes(rawQuery)" in SERVER,
    "mention search must run against the full group membership on the server",
)
require(
    "private struct MentionIndexedMember: Identifiable" in PANEL
    and "private var indexedMembers: [MentionIndexedMember] = []" in PANEL
    and "private func rebuildIndex()" in PANEL
    and "$0.searchText.contains(key)" in PANEL
    and "onQueryChange(value)" in PANEL
    and "onAppear {\n                                if !loading { onLoadMore() }" in PANEL,
    "the panel must index names once and fetch additional members only as needed",
)
require(
    "python3 tools/verify-chat-mention-performance.py" in WORKFLOW,
    "mention latency regression must stay in the iOS gate",
)

print("chat-mention-performance: passed")
