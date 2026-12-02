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
    and "base.opacity(0.62)" in CHAT
    and "base.opacity(0.56)" in CHAT
    and "base.opacity(0.50)" in CHAT
    and "base.opacity(0.46)" in CHAT
    and "base.opacity(0.24)" in CHAT
    and "base.opacity(0.22)" in CHAT
    and "base.opacity(0.94)" in CHAT
    and "ChatFrostedEdgeMask(edge: .top, base: chatTopMaskBase)" in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom, base: chatBottomMaskBase)" not in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "private struct ChatHeaderGlassGroup" in CHAT
    and ".saturation(0.68)" in CHAT
    and "Color(hex: 0x1B1E20).opacity(0.44)" in CHAT
    and "if lightInk {" in CHAT
    and "ChatTopGlassBackdrop" not in CHAT
    and "ChatImmersiveEdgeMask" not in CHAT
    and "ChatMaterialGrainOverlay()" not in CHAT,
    "chat must keep the original frosted header with visible text transmission",
)
require(
    "NativeComposerFrostedMaterial()" in CHAT
    and "composerUsesLightInk ? .dark : .light" in CHAT
    and "struct NativeComposerFrostedMaterial" in (
        ROOT / "Sources" / "NavGlass.swift"
    ).read_text(encoding="utf-8")
    and "if panel != .none && !(panel == .emoji && emojiPanelExpanded)"
    not in CHAT,
    "composer controls must share one floating wallpaper-aware native frosted surface",
)
require(
    "ChatFrostedEdgeMask(edge: .top, base: chatTopMaskBase)" in CHAT
    and "private var chatTopNavigation: AnyView" in CHAT
    and "return AnyView(whatsAppChatHeader)" in CHAT
    and "AnyShape(capsule)" in CHAT
    and ".environment(\\.colorScheme, lightInk ? .dark : .light)" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom, base: chatBottomMaskBase)" not in CHAT,
    "the original chat header must use its adaptive capsules and frosted top rail",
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
    and "NativeComposerFrostedMaterial()" in CHAT
    and "composerUtilityInk.opacity(0.82)" in CHAT,
    "composer controls must use contrast-selected ink in one matching frosted bar",
)
require(
    "python3 tools/verify-chat-chrome-contrast.py" in WORKFLOW,
    "chat chrome contrast regression must run in the iOS gate",
)

print("chat-chrome-contrast: passed")
