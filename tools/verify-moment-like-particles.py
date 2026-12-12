#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CARD = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")
FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment like particles verification failed: " + message)


require(
    "NativeMomentLikeParticleBurst" not in CARD
    and "CAEmitterLayer" not in CARD
    and "likeBurst" not in CARD,
    "moment likes must stay a quiet native button without particle bursts",
)
require(
    "private let likeHaptic = UIImpactFeedbackGenerator(style: .light)" in CARD
    and "likeHaptic.prepare()" in CARD
    and "likeHaptic.impactOccurred()" in CARD
    and "private final class NativeMomentLikeButton: UIButton" in CARD
    and "bounds.insetBy(dx: -6, dy: -6)" in CARD
    and "private var likeAvatarPaths: [Int: String] = [:]" in CARD,
    "like feedback must keep only a subtle native haptic and expanded hit target",
)
require(
    "var contentHeightChanged: ((Moment) -> Void)? = nil" in CARD
    and "actions.contentHeightChanged?(moment)" in CARD
    and "private func actions(for table: UITableView) -> NativeMomentActions" in FEED
    and "self.invalidateRowHeight(for: moment.id)" in FEED
    and "table.beginUpdates()\n                        table.endUpdates()" in FEED,
    "a like that reveals the social row must invalidate the cached row height "
    "without compressing the post content upward",
)
require(
    "configureActions(moment, actions: actions)\n            actions.like(moment, desired)"
    in CARD
    and "if error != nil {\n                    self.optimisticLiked = base"
    in CARD
    and "} else {\n                    self.refreshLikePresentation(moment, actions: actions)\n                    actions.contentHeightChanged?(moment)"
    in CARD,
    "liking must switch only the heart immediately and defer social-row "
    "layout changes until the server confirms",
)
require(
    "python3 tools/verify-moment-like-particles.py" in WORKFLOW,
    "moment like particle regression must run in the iOS gate",
)

print("moment-like-feedback: passed")
