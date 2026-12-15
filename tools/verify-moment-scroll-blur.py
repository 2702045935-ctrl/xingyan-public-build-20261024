#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment scroll blur verification failed: " + message)


require(
    "private final class NativeMomentViewportBlurView: UIView" in FEED
    and "let effectView = UIVisualEffectView(effect: nil)" in FEED
    and "let bottomBlurView = NativeMomentViewportBlurView()" in FEED
    and "bottomBlurView.layer.mask = context.coordinator.bottomBlurMask"
    in FEED
    and "effectView.frame = bounds" in FEED
    and "UIBlurEffect(style: dark" in FEED
    and ".systemUltraThinMaterialDark" in FEED
    and ".systemUltraThinMaterialLight" in FEED,
    "the moments feed must use one native viewport blur surface",
)
require(
    "currentY - lastContentY > 0.2" in FEED
    and "setBottomBlurVisible(true)" in FEED
    and "setBottomBlurVisible(false)" in FEED
    and "withDuration: visible ? 0.20 : 0.26" in FEED,
    "the bottom blur must fade in only on the downward scroll direction",
)
require(
    "table.contentOffset.y\n                    + max(0, table.bounds.height - height)"
    in FEED,
    "the blur surface must stay pinned to the viewport instead of a row",
)

print("moment-scroll-blur: passed")
