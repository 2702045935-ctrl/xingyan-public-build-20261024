#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(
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
    "pat messages must render as centered system text without an outer "
    "capsule or avatars",
)
require(
    "resolvedPatSurface" not in CELL
    and "resolvedPatBorder" not in CELL
    and "private static func patPalette(on background: UIColor)" in CELL
    and "UIColor(hex: 0xFFC56B)" in CELL
    and "UIColor(hex: 0x9B4A00)" in CELL
    and "bubbleLayer.fillColor = UIColor.clear.cgColor" in CELL
    and "model.style == .pat\n            ? UIColor.clear.cgColor" in CELL
    and "usesLightSystemInk: model.usesLightSystemInk" in CELL,
    "pat text must derive readable ink and accents from the live wallpaper "
    "without painting a bubble surface",
)
require(
    "contentView.bringSubviewToFront(systemLabel)" in CELL
    and "contentView.bringSubviewToFront(selectionView)" in CELL
    and "contentView.bringSubviewToFront(selectionHitView)" in CELL
    and "systemLabel.layer.zPosition = isPat ? 2 : 0" in CELL
    and "bubbleView.layer.zPosition = 0" in CELL
    and "systemLabel.backgroundColor = .clear" in CELL
    and "systemLabel.isOpaque = false" in CELL,
    "pat text must stay above the wallpaper surface and below selection chrome",
)
require(
    "Capsule(style: .continuous).fill(surface)" not in CHAT
    and "Capsule(style: .continuous).stroke(border" not in CHAT
    and "plain: false,\n                    wechatGroup: isGroup" not in CHAT,
    "the SwiftUI pat line must not draw an outer bubble capsule",
)
require(
    "python3 tools/verify-pat-system-position.py" in WORKFLOW,
    "pat placement regression must run in the iOS gate",
)

print("pat-system-position: passed")
