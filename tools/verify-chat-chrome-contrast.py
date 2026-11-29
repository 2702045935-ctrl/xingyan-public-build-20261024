#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE_LIST = (ROOT / "Sources" / "NativeStaticList.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat chrome contrast verification failed: " + message)


require(
    "private struct NativeChatFrostedEdgeMaterial" in CHAT
    and ".systemThinMaterialDark" in CHAT
    and ".systemThinMaterialLight" in CHAT
    and "private struct ChatFrostedEdgeMask" in CHAT
    and "let base: Color" in CHAT
    and "base.opacity(0.90)" in CHAT
    and "base.opacity(0.94)" in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom, base: chatBottomMaskBase)" not in CHAT
    and ".toolbarBackground(.hidden, for: .navigationBar)" in CHAT
    and "ChatTopGlassBackdrop" not in CHAT
    and "ChatImmersiveEdgeMask" not in CHAT
    and "ChatMaterialGrainOverlay()" not in CHAT,
    "chat must use the native navigation bar material and native bottom frosted falloff",
)
require(
    "NativeMediaGlassSurface(\n                            shape: AnyShape(composerFieldShape),\n                            showsEdge: false\n                        )"
    in CHAT
    and "composerUsesLightInk ? .dark : .light" in CHAT
    and "if panel != .none && !(panel == .emoji && emojiPanelExpanded)"
    not in CHAT,
    "composer field must use one floating wallpaper-aware native glass surface",
)
require(
    ".toolbarBackground(.hidden, for: .navigationBar)" in CHAT
    and "ToolbarItemGroup(placement: .topBarTrailing)" in CHAT
    and "private var chatNativeToolbarReserve: CGFloat {\n        L.navH + 6\n    }" in CHAT
    and "Color.clear\n                .frame(height: chatNativeToolbarReserve)" in CHAT
    and "reservedTopInset: chatNativeToolbarReserve" in CHAT
    and "let reservedTopInset: CGFloat" in NATIVE_LIST
    and "collection.contentInset.top = reservedTopInset" in NATIVE_LIST
    and "collection.verticalScrollIndicatorInsets.top = reservedTopInset" in NATIVE_LIST
    and "legacyGlass" not in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom, base: chatBottomMaskBase)" not in CHAT,
    "native floating chat controls need matching list and scrollbar content insets",
)
require(
    CHAT.count("if !path.isEmpty { return true }") >= 2,
    "unsampled custom wallpapers must default to light chrome instead of system light ink",
)
require(
    ".toolbarBackground(.hidden, for: .navigationBar)" in CHAT
    and "ToolbarItem(placement: .topBarLeading)" in CHAT
    and "ToolbarItem(placement: .principal)" in CHAT
    and "Color.clear\n                .frame(height: chatNativeToolbarReserve)" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" not in CHAT
    and ".glassEffect(" not in CHAT,
    "chat header must be entirely rendered by the native navigation system",
)
require(
    "Self.prefersLightInk(for: backgroundBottomLuminance)" in CHAT
    and "? Color.white\n            : Color(hex: 0x111315)" in CHAT
    and ".environment(\\.colorScheme, lightInk ? .dark : .light)" in CHAT
    and "lightInk\n                                   ? Color.black.opacity(0.10)"
    in CHAT
    and "composerUtilityInk.opacity(0.82)" in CHAT,
    "composer controls must use contrast-selected solid ink and matching glass",
)
require(
    "python3 tools/verify-chat-chrome-contrast.py" in WORKFLOW,
    "chat chrome contrast regression must run in the iOS gate",
)

print("chat-chrome-contrast: passed")
