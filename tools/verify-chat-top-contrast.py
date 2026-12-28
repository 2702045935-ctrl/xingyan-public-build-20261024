#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DETAIL = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat top contrast verification failed: " + message)


require(
    "adaptiveTopGlyphShadow" not in DETAIL
    and "adaptiveTopOutline" not in DETAIL
    and "titleOutline: nil" in DETAIL
    and "private var wallpaperTopContrastUsesLightInk: Bool?" in DETAIL
    and "private var topBarUsesLightInk: Bool {\n"
        "        wallpaperTopContrastUsesLightInk ?? (scheme == .dark)\n"
        "    }" in DETAIL,
    "top-bar text and glyphs must use sampled wallpaper contrast without "
    "outlining, stroking or shadow compensation",
)
require(
    "private struct NativeChatFrostedEdgeMaterial" not in DETAIL
    and "private struct ChatFrostedEdgeMask" not in DETAIL
    and "private struct ChatHeaderGlassGroup" not in DETAIL
    and "private var messagesChatHeader: some View" in DETAIL
    and "ZStack(alignment: .top)" in DETAIL
    and "messagesChatAvatar" in DETAIL
    and "foregroundStyle(adaptiveTopAccent)" in DETAIL
    and "ChatHeaderMoreGlyph(ink: adaptiveTopInk)" in DETAIL
    and "ChatTopGlassBackdrop" not in DETAIL
    and "ChatImmersiveEdgeMask" not in DETAIL,
    "the Messages-style chat header must keep direct native controls on the "
    "transparent conversation canvas without a full-bar material or mask",
)
require(
    "NativeTopGlassMask" in NAV
    and "struct NativeFrostedHeaderMaterial" in NAV
    and "ChatMaterialGrainOverlay" not in DETAIL,
    "the message scroll edge must retain one shared system frost implementation",
)
print("chat-top-contrast: passed")
