#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("pat system position verification failed: " + message)


require(
    "bubbleView.isHidden = model.style == .system || isPat" in CELL
    and "if model.style == .pat {\n            let boxWidth" in CELL
    and "x: (width - boxWidth) / 2" in CELL
    and "systemFrame: systemFrame" in CELL
    and "bubbleFrame: .zero" in CELL
    and "avatarFrame: .zero" in CELL,
    "pat messages must render as centered system notices without bubbles or avatars",
)
require(
    "python3 tools/verify-pat-system-position.py" in WORKFLOW,
    "pat placement regression must run in the iOS gate",
)

print("pat-system-position: passed")
