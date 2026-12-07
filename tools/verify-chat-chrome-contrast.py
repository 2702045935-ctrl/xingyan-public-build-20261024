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
    "private struct NativeChatFrostedEdgeMaterial" not in CHAT
    and "private struct ChatFrostedEdgeMask" not in CHAT
    and "NativeTopGlassMask(active: true" in CHAT
    and "base: chatTopMaskBase" in CHAT
    and "messagesStyle: true" in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom" not in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "private struct ChatHeaderGlassGroup" in CHAT
    and "showsEdge: true,\n                    clear: true" in CHAT
    and "tint: lightInk\n                        ? Color(hex: 0x111813).opacity(0.18)" in CHAT
    and "ChatTopGlassBackdrop" not in CHAT
    and "ChatImmersiveEdgeMask" not in CHAT
    and "ChatMaterialGrainOverlay()" not in CHAT,
    "chat header controls must float on one native clear glass surface",
)
require(
    "NativeMediaGlassSurface(\n                    shape: AnyShape(composerDockShape)" in CHAT
    and "showsEdge: true,\n                    clear: true" in CHAT
    and "tint: composerGlassTint" in CHAT
    and "composerBarShape.stroke(" in CHAT
    and "composerUsesLightInk ? .dark : .light" in CHAT
    and "NativeComposerFrostedMaterial()" not in CHAT
    and "if panel != .none && !(panel == .emoji && emojiPanelExpanded)"
    not in CHAT,
    "the full composer row must float on one wallpaper-aware clear glass dock",
)
require(
    "NativeTopGlassMask(active: true" in CHAT
    and "struct NativeTopGlassMask" in (
        ROOT / "Sources" / "NavGlass.swift"
    ).read_text(encoding="utf-8")
    and "private var chatTopNavigation: AnyView" in CHAT
    and "return AnyView(whatsAppChatHeader)" in CHAT
    and ".environment(\\.colorScheme, lightInk ? .dark : .light)" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom" not in CHAT,
    "the chat header must use native control fills and the Messages-style top rail",
)
require(
    CHAT.count("if !path.isEmpty { return true }") >= 2,
    "unsampled custom wallpapers must default to light chrome instead of system light ink",
)
require(
    "private struct ChatHeaderGlassGroup" in CHAT
    and "private var whatsAppChatHeader: some View" in CHAT
    and "if let back = navBackAction" in CHAT
    and "Image(systemName: \"video\")" in CHAT
    and "Image(systemName: \"phone\")" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and ".glassEffect(" not in CHAT,
    "chat header must restore the original back, title, call and menu controls",
)
require(
    "Self.prefersLightInk(for: backgroundBottomLuminance)" in CHAT
    and "? Color.white.opacity(0.88)\n            : Color(hex: 0x343A3E)" in CHAT
    and "composerUsesLightInk ? .dark : .light" in CHAT
    and "NativeMediaGlassSurface(" in CHAT
    and "clear: true" in CHAT
    and "composerUtilityInk.opacity(0.82)" in CHAT,
    "composer controls must use contrast-selected ink on one clear native glass bar",
)
require(
    "python3 tools/verify-chat-chrome-contrast.py" in WORKFLOW,
    "chat chrome contrast regression must run in the iOS gate",
)

print("chat-chrome-contrast: passed")
