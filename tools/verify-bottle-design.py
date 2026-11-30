#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
BOTTLE = (ROOT / "Sources" / "BottleView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("bottle design verification failed: " + message)


require(
    "private var header: some View" in BOTTLE
    and "private var statusChip: some View" in BOTTLE
    and "private func bottleLetter(" in BOTTLE
    and "private var pickDock: some View" in BOTTLE
    and 'Text(Tr("写一封漂流信"))' in BOTTLE
    and 'Tr("封进瓶子，扔向海面")' in BOTTLE,
    "the bottle flow must use the immersive sea, letter and sealing layouts",
)
require(
    "BottleSea(mode: fx, actionAt: fxAt, active: scenePhase == .active)" in BOTTLE
    and "TimelineView(.animation(minimumInterval: 1.0 / 24.0" in BOTTLE
    and "paused: !active" in BOTTLE
    and "for i in 0..<38" in BOTTLE
    and "for layer in 0..<3" in BOTTLE
    and "x += 10" in BOTTLE
    and ".ultraThinMaterial" not in BOTTLE
    and ".glassEffect(" not in BOTTLE,
    "the bottle sea must remain lightweight, pause when inactive and avoid live glass",
)
require(
    "python3 tools/verify-bottle-design.py" in WORKFLOW,
    "the bottle design regression must run in the iOS gate",
)

print("bottle-design: passed")
