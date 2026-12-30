#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat scroll motion verification failed: " + message)


require(
    "chatScrollMotionActive = true" in TIMELINE
    and "private func updateChatScrollMotion(" in TIMELINE
    and "private func applyChatScrollMotion(" in TIMELINE
    and "private func settleChatScrollMotion(" in TIMELINE
    and "edgeProgress: progress" in TIMELINE
    and "verticalDirection: delta" in TIMELINE
    and "settleChatScrollMotion(\n                    in: scrollView as? UICollectionView" in TIMELINE
    and "applyChatScrollMotion(\n                        to: bubble,\n                        in: collectionView" in TIMELINE
    and "CADisplayLink" not in TIMELINE,
    "chat scrolling must add scroll-linked depth and momentum settling on "
    "the display layer without a display-link loop",
)
require(
    "func applyScrollMotion(" in BUBBLE
    and "func settleScrollMotion()" in BUBBLE
    and "func resetScrollMotion()" in BUBBLE
    and "let scale = 1 - 0.018 * eased" in BUBBLE
    and "let vertical = -direction * 2.6 * eased" in BUBBLE
    and "let horizontal = inward * eased" in BUBBLE
    and "avatarTransform = CGAffineTransform(" in BUBBLE
    and "usingSpringWithDamping: 0.82" in BUBBLE
    and "contentView.transform = .identity" in BUBBLE
    and "avatarView.transform = .identity" in BUBBLE
    and "UIAccessibility.isReduceMotionEnabled" in BUBBLE,
    "the iMessage-style scroll motion must use restrained transform depth, "
    "avatar parallax, reduced-motion support and a spring settle",
)
motion_block = BUBBLE[
    BUBBLE.index("func applyScrollMotion("):
    BUBBLE.index("func settleScrollMotion()", BUBBLE.index("func applyScrollMotion("))
]
require(
    "alpha" not in motion_block
    and "prefetchItemsAt" in TIMELINE
    and "collection.prefetchDataSource = context.coordinator" in TIMELINE
    and "cell.contentView.alpha = 1" in TIMELINE
    and "python3 tools/verify-chat-scroll-motion.py" in WORKFLOW,
    "scroll depth must never reintroduce text opacity fades and must keep "
    "the existing prefetch kernel intact",
)

print("chat-scroll-motion: passed")
