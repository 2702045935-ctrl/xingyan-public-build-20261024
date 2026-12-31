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
    and "chatTopNavigation" in CHAT
    and "private var messagesChatHeader: some View" in CHAT
    and "private struct ChatHeaderGlassGroup" not in CHAT,
    "chat top chrome must use the transparent Messages-style header without "
    "restoring a full-width or multi-capsule glass mask",
)
require(
    "sv.topEdgeEffect.style = .automatic" in (
        ROOT / "Sources" / "ScrollProbe.swift"
    ).read_text(encoding="utf-8"),
    "message scrolling must expose the system top-edge effect",
)
require(
    "private var messagesChatHeader: some View" in CHAT
    and "return ZStack(alignment: .center)" in CHAT
    and "messagesChatAvatar" in CHAT
    and "messagesIdentityGlass(" in CHAT
    and "ChatHeaderGlassGroup" not in CHAT
    and "NativeFrostedHeaderMaterial(chrome: prominent)" not in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and ".glassEffect(" not in CHAT,
    "the Messages header must remain a direct transparent action layer while "
    "only the name beneath the large avatar receives the native glass capsule",
)
require(
    "chatBackdrop" in CHAT
    and "private var messagesChatHeader: some View" in CHAT
    and "ChatHeaderGlassGroup" not in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatTopGlassBackdrop" not in CHAT,
    "the message surface must retain the transparent chat canvas without "
    "custom chrome or page masks",
)

print("group-top-frost: passed")
