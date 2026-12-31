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
    and "private struct ChatHeaderGlassGroup" not in DETAIL
    and "private var messagesChatHeader: some View" in DETAIL
    and "ZStack(alignment: .top)" in DETAIL
    and "messagesChatAvatar" in DETAIL
    and "NativeGlassActionButton(" in DETAIL
    and "NativeGlassHostingButton(" in DETAIL
    and 'symbol: "video"' in DETAIL
    and "ChatTopGlassBackdrop" not in DETAIL
    and "ChatImmersiveEdgeMask" not in DETAIL,
    "the Messages-style chat header must keep UIKit glass controls and one "
    "native hosted identity control on the transparent conversation canvas "
    "without a full-bar material or mask",
)
require(
    "NativeTopGlassMask" in NAV
    and "struct NativeFrostedHeaderMaterial" in NAV
    and "ChatMaterialGrainOverlay" not in DETAIL,
    "the message scroll edge must retain one shared system frost implementation",
)
require(
    "titleOutline: adaptiveTopOutline.opacity(0.55)" in DETAIL,
    "selection-mode title must retain a readable outline",
)

print("chat-top-contrast: passed")
