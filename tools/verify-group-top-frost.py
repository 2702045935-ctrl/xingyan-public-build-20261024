#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE_LIST = (ROOT / "Sources" / "NativeStaticList.swift").read_text(encoding="utf-8")
CHAT_FLAT = " ".join(CHAT.split())


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group top frost verification failed: " + message)


require(
    "private struct NativeChatFrostedEdgeMaterial" not in CHAT
    and "private struct ChatFrostedEdgeMask" not in CHAT
    and "NativeTopGlassMask(active: true" in CHAT
    and "base: chatTopMaskBase" in CHAT
    and "chatTopNavigation" in CHAT,
    "chat top chrome must use the shared native frosted header",
)
require(
    "sv.topEdgeEffect.style = .automatic" in (
        ROOT / "Sources" / "ScrollProbe.swift"
    ).read_text(encoding="utf-8"),
    "message scrolling must expose the system top-edge effect",
)
require(
    "private struct ChatHeaderGlassGroup" in CHAT
    and "private var whatsAppChatHeader: some View" in CHAT
    and "AnyShape(capsule)" in CHAT
    and "interactive: false" in CHAT
    and "capsule.stroke(\n                    LinearGradient(" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and ".glassEffect(" not in CHAT,
    "the restored header must keep its adaptive native-glass capsule hierarchy",
)
require(
    "chatBackdrop" in CHAT
    and "NativeTopGlassMask(active: true" in CHAT
    and "base: chatTopMaskBase" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatTopGlassBackdrop" not in CHAT,
    "the top edge must use the shared light-and-dark frosted mask",
)

print("group-top-frost: passed")
