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
    "bubbleView.isHidden = model.style == .system" in CELL
    and "if model.style == .pat {\n            let boxWidth" in CELL
    and "x: (width - boxWidth) / 2" in CELL
    and "systemFrame: systemFrame" in CELL
    and "bubbleFrame: bubbleFrame" in CELL
    and "avatarFrame: .zero" in CELL,
    "pat messages must render as centered warm system capsules without avatars",
)
require(
    "Color.dyn(0xFFF7EC, 0x2A241F)" in CELL
    and "UIColor(hex: 0xD9772B)" in CELL
    and "bubbleLayer.strokeColor = model.style == .pat" in CELL,
    "pat messages must keep a restrained two-tone warm texture",
)
require(
    "contentView.bringSubviewToFront(systemLabel)" in CELL
    and "contentView.bringSubviewToFront(selectionView)" in CELL
    and "systemLabel.layer.zPosition = isPat ? 2 : 0" in CELL
    and "bubbleView.layer.zPosition = 0" in CELL,
    "the pat label must stay above its capsule background",
)
require(
    "python3 tools/verify-pat-system-position.py" in WORKFLOW,
    "pat placement regression must run in the iOS gate",
)

print("pat-system-position: passed")
