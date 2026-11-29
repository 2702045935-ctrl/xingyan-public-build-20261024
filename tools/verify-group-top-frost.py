#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHAT_FLAT = " ".join(CHAT.split())


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group top frost verification failed: " + message)


require(
    "private struct NativeChatFrostedEdgeMaterial" in CHAT
    and ".systemThinMaterialDark" in CHAT
    and "private struct ChatFrostedEdgeMask" in CHAT
    and "let base: Color" in CHAT
    and ".toolbarBackground(.hidden, for: .navigationBar)" in CHAT
    and "ToolbarItem(placement: .principal)" in CHAT,
    "chat top chrome must be the floating native system toolbar",
)
require(
    "sv.topEdgeEffect.style = .automatic" in (
        ROOT / "Sources" / "ScrollProbe.swift"
    ).read_text(encoding="utf-8"),
    "message scrolling must expose the system top-edge effect",
)
require(
    "ToolbarItem(placement: .topBarLeading)" in CHAT
    and "ToolbarItemGroup(placement: .topBarTrailing)" in CHAT
    and "Color.clear\n                .frame(height: L.navH)" in CHAT
    and ".glassEffect(" not in CHAT,
    "the floating native toolbar must not let message text scroll behind it",
)
require(
    "chatBackdrop" in CHAT
    and ".toolbarBackground(.hidden, for: .navigationBar)" in CHAT
    and "ChatFrostedEdgeMask(edge: .top, base: chatTopMaskBase)" not in CHAT
    and "ChatTopGlassBackdrop" not in CHAT,
    "the top edge must float without a custom glass layer over the wallpaper",
)

print("group-top-frost: passed")
