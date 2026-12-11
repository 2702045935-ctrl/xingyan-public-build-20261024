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
        raise SystemExit("chat historical lead verification failed: " + message)


require(
    "let onPrefetchingStart: (() -> Void)?" in TIMELINE
    and "let prefetchOlderRows: Int" in TIMELINE
    and "requestOlderPrefetchIfNearStart()" in TIMELINE
    and "parent.onPrefetchingStart?()" in TIMELINE
    and "if active { requestOlderIfNearStart() }" in TIMELINE
    and "if let first = indexPaths.map(\\.item).min(),\n               first <= parent.prefetchRows" in TIMELINE,
    "historical lead must use its own callback and threshold",
)
require(
    "@State private var historicalLeadMessages: [Message] = []" in CHAT
    and "private func prefetchHistoricalLead()" in CHAT
    and 'direction: "older"' in CHAT
    and "historicalLeadMessages = rows" in CHAT
    and "historicalLeadMessages.removeAll" in CHAT
    and "prefetchOlderRows: 96" in CHAT
    and "onPrefetchingStart: {\n                prefetchHistoricalLead()" in CHAT,
    "backward prefetch must buffer one older page without inserting it",
)
load_older = CHAT[
    CHAT.index("private func loadOlder() async"):
    CHAT.index("private func loadNewer() async", CHAT.index("private func loadOlder() async"))
]
require(
    "await historicalLeadTask.value" in load_older
    and "if let lead = takeHistoricalLead(for: seq)" in load_older
    and "page = (nil, lead.messages, lead.hasMore)" in load_older
    and "ChatScrollHandle.shared.prepareForPrepend()" in load_older,
    "the real older-page consumption must use the preloaded page and preserve anchor compensation",
)
require(
    "onApproachingEnd: { autoLoadNewer() }" in CHAT
    and "private func autoLoadNewer()" in CHAT
    and "private func requestNewer()" in TIMELINE
    and "last >= max(0, order.count - 25)" in TIMELINE,
    "the stable forward prefetch path must remain untouched",
)
require(
    "python3 tools/verify-chat-historical-lead.py" in WORKFLOW,
    "historical lead regression must run in the iOS gate",
)

print("chat-historical-lead: passed")
