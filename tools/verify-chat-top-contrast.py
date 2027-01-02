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
    and "foregroundStyle(adaptiveTopAccent)" in DETAIL
    and "Image(systemName: \"video\")" in DETAIL
    and "NativeTopBlurMask(" in DETAIL
    and "chatHeaderBlurProgress" in DETAIL
    and "ChatTopGlassBackdrop" not in DETAIL
    and "ChatImmersiveEdgeMask" not in DETAIL,
    "the Messages-style chat header must keep direct native controls on the "
    "transparent conversation canvas with a scroll-driven progressive blur "
    "that reaches through the top safe area",
)
require(
    "NativeTopGlassMask" in NAV
    and "struct NativeFrostedHeaderMaterial" in NAV
    and "ChatMaterialGrainOverlay" not in DETAIL,
    "the message scroll edge must retain one shared system frost implementation",
)
require(
    "private var messagesSelectionHeader: some View" in DETAIL
    and "selectionHeaderButton(" in DETAIL
    and "messagesIdentityGlass(" in DETAIL
    and "foregroundStyle(adaptiveTopInk)" in DETAIL
    and "NativeMediaGlassSurface(" in DETAIL,
    "selection-mode controls must stay readable through native adaptive "
    "liquid-glass buttons and a centered glass count capsule",
)

print("chat-top-contrast: passed")
