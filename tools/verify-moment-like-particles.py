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
    "NativeMomentLikeParticleBurst: UIView" in CARD
    and "private let emitter = CAEmitterLayer()" in CARD
    and "private static func particleCell() -> CAEmitterCell" in CARD
    and "emitter.birthRate = 1" in CARD
    and "emitter?.birthRate = 0" in CARD
    and "likeBurst.isUserInteractionEnabled = false" in CARD,
    "likes must use one reusable Core Animation emitter instead of "
    "allocating a tree of particle views on every tap",
)
require(
    "private let likeHaptic = UIImpactFeedbackGenerator(style: .light)" in CARD
    and "likeHaptic.prepare()" in CARD
    and "likeHaptic.impactOccurred()" in CARD
    and "likeBurst.burst()" in CARD
    and "UIAccessibility.isReduceMotionEnabled" in CARD
    and "private final class NativeMomentLikeButton: UIButton" in CARD
    and "bounds.insetBy(dx: -6, dy: -6)" in CARD
    and "private var likeAvatarPaths: [Int: String] = [:]" in CARD,
    "particle feedback must be tied to a new like and respect Reduce Motion",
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
    "python3 tools/verify-moment-like-particles.py" in WORKFLOW,
    "moment like particle regression must run in the iOS gate",
)

print("moment-like-particles: passed")
