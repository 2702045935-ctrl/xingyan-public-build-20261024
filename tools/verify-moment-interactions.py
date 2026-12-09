#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CELL = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(
    encoding="utf-8"
)
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(
    encoding="utf-8"
)
COMMENTS = (ROOT / "Sources" / "MomentCommentsSheet.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment interaction verification failed: " + message)


require(
    "private var likeInFlight = false" in CELL
    and "private var likeGeneration = 0" in CELL
    and "guard let moment, !likeInFlight else { return }" in CELL
    and "actions.like(moment, desired)" in CELL
    and "self.optimisticLiked = base" in CELL,
    "feed likes need one in-flight mutation, a generation token and failure rollback",
)
require(
    "completion(error)" in DISCOVER
    and "completion(nil)" in DISCOVER
    and "Task { await reload() }" in DISCOVER,
    "discover like actions must confirm immediately and refresh in the background",
)
require(
    'let pendingID = "local-comment-" + UUID().uuidString' in COMMENTS
    and "live.comments = before + [pending]" in COMMENTS
    and "live.comments = before\n                text = value" in COMMENTS
    and "private func deleteComment(_ id: String)" in COMMENTS
    and "deletingComments.insert(id)" in COMMENTS
    and "live.comments = before\n                app.show(error)" in COMMENTS,
    "comments and deletions must be optimistic with deterministic rollback",
)
require(
    "python3 tools/verify-moment-interactions.py" in WORKFLOW,
    "moment like/comment state regressions must stay in the iOS gate",
)

print("moment-interactions: passed")
