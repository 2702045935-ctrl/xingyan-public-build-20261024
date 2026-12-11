#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat forward lead verification failed: " + message)


require(
    "let onPrefetchingEnd: (() -> Void)?" in TIMELINE
    and "let prefetchNewerRows: Int" in TIMELINE
    and "requestNewerPrefetchIfNearEnd()" in TIMELINE
    and "parent.onPrefetchingEnd?()" in TIMELINE
    and "if let last = indexPaths.map(\\.item).max(),\n               last >= max(0, order.count - 25)" in TIMELINE,
    "newer lead must be a separate callback while preserving the stable page trigger",
)
require(
    "private func prefetchForwardLead()" in CHAT
    and 'direction: "newer"' in CHAT
    and "forwardLeadMessages = rows" in CHAT
    and "newestHistorySeq == seq" in CHAT
    and "onPrefetchingEnd: {\n                prefetchForwardLead()" in CHAT
    and "prefetchNewerRows: 96" in CHAT,
    "returning from history must preload one newer page without inserting it",
)
load_newer = CHAT[
    CHAT.index("private func loadNewer() async"):
    CHAT.index("private func autoOpenShopCard()", CHAT.index("private func loadNewer() async"))
]
require(
    "await forwardLeadTask.value" in load_newer
    and "if let lead = takeForwardLead(for: seq)" in load_newer
    and "page = (nil, lead.messages, lead.hasMore)" in load_newer
    and "newestHistorySeq" in load_newer,
    "the real newer-page consumption must use the preloaded page at the current tail",
)
require(
    "private func loadOlder() async" in CHAT
    and "onApproachingStart: { autoLoadOlder() }" in CHAT
    and "requestOlderIfNearStart()" in TIMELINE
    and "ChatScrollHandle.shared.prepareForPrepend()" in CHAT,
    "the existing older-history path must remain unchanged",
)
require(
    "python3 tools/verify-chat-forward-lead.py" in WORKFLOW,
    "forward lead regression must run in the iOS gate",
)

print("chat-forward-lead: passed")
