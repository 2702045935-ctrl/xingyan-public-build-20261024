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
    "chatScrollMotionActive = false" in TIMELINE
    and "private func updateChatScrollMotion(" in TIMELINE
    and "private func applyChatScrollMotion(" in TIMELINE
    and "private func settleChatScrollMotion(" in TIMELINE
    and "edgeProgress: progress" in TIMELINE
    and "verticalDirection: delta" in TIMELINE
    and "settleChatScrollMotion(\n                    in: scrollView as? UICollectionView" in TIMELINE
    and "applyChatScrollMotion(\n                        to: bubble,\n                        in: collectionView" in TIMELINE
    and "CADisplayLink" not in TIMELINE,
    "chat scrolling must keep the native scroll plane rigid like Messages; "
    "the old row parallax path must remain disabled without introducing a "
    "display-link loop",
)
require(
    "func applyScrollMotion(" in BUBBLE
    and "func settleScrollMotion()" in BUBBLE
    and "func resetScrollMotion()" in BUBBLE
    and "contentView.transform = .identity" in BUBBLE
    and "avatarView.transform = .identity" in BUBBLE
    and "Authentic Messages scrolling keeps bubbles rigid" in BUBBLE
    and "let scale = 1 - 0.018 * eased" not in BUBBLE
    and "let horizontal = inward * eased" not in BUBBLE
    and "usingSpringWithDamping: 0.82" not in BUBBLE,
    "Messages bubbles must remain rigid while scrolling instead of using "
    "row scale, horizontal motion or avatar counter-parallax",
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
    "native scrolling must keep the existing prefetch kernel intact and "
    "must not reintroduce text opacity fades",
)

print("chat-scroll-motion: passed")
