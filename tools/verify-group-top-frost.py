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
    "private struct NativeChatFrostedEdgeMaterial" in CHAT
    and ".systemThinMaterialDark" in CHAT
    and "private struct ChatFrostedEdgeMask" in CHAT
    and "let base: Color" in CHAT
    and "ChatFrostedEdgeMask(edge: .top, base: chatTopMaskBase)" in CHAT
    and "chatTopNavigation" in CHAT,
    "chat top chrome must restore the original frosted header",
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
    and "ChatFrostedEdgeMask(edge: .top, base: chatTopMaskBase)" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatTopGlassBackdrop" not in CHAT,
    "the restored top edge must use the original light frosted mask",
)

print("group-top-frost: passed")
