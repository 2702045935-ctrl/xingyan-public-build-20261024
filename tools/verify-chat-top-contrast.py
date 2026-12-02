#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DETAIL = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat top contrast verification failed: " + message)


require(
    "adaptiveTopGlyphShadow" in DETAIL
    and "? OfficialAccountVisual.glow : adaptiveTopGlyphShadow" in DETAIL,
    "top-bar glyphs need an adaptive contrast edge",
)
require(
    "private struct NativeChatFrostedEdgeMaterial" not in DETAIL
    and "private struct ChatFrostedEdgeMask" not in DETAIL
    and "NativeTopGlassMask(active: true" in DETAIL
    and "base: chatTopMaskBase" in DETAIL
    and "struct NativeTopGlassMask" in NAV
    and "NativeFrostedHeaderMaterial()" in NAV
    and "ChatTopGlassBackdrop" not in DETAIL
    and "ChatImmersiveEdgeMask" not in DETAIL,
    "chat chrome must use the shared native-frosted top mask",
)
require(
    "base.opacity(0.64)" in NAV
    and "base.opacity(0.56)" in NAV
    and "base.opacity(0.24)" in NAV
    and "base.opacity(0.20)" in NAV
    and "ChatMaterialGrainOverlay" not in DETAIL,
    "chat masks must keep the page-colour falloff through native frost",
)
require(
    "titleOutline: adaptiveTopOutline.opacity(0.55)" in DETAIL,
    "selection-mode title must retain a readable outline",
)

print("chat-top-contrast: passed")
