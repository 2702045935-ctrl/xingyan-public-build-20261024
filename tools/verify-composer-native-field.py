#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
STYLE_START = CHAT.index("private struct ComposerIconButtonStyle")
STYLE_END = CHAT.index("private struct ComposerSendButtonStyle", STYLE_START)
INLINE_CONTROL_STYLE = CHAT[STYLE_START:STYLE_END]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("composer native field verification failed: " + message)


require(
    "private var composerBarShape: RoundedRectangle" in CHAT
    and "shape: AnyShape(composerBarShape)" in CHAT
    and "interactive: false" in CHAT
    and "showsEdge: false" in CHAT
    and "composerUsesLightInk ? .dark : .light" in CHAT
    and ".clipShape(composerBarShape)" in CHAT,
    "the complete composer bar must use one native floating glass capsule",
)
require(
    "NativeMediaGlassSurface" not in INLINE_CONTROL_STYLE
    and "Circle()\n                    .fill(" in INLINE_CONTROL_STYLE,
    "microphone, emoji and plus controls must not draw nested glass",
)
require(
    "if panel != .none && !(panel == .emoji && emojiPanelExpanded)"
    not in CHAT
    and "ChatFrostedEdgeMask(edge: .bottom, base: chatBottomMaskBase)" not in CHAT
    and "radius: 12" in CHAT
    and "x: 0" in CHAT
    and "y: 5" in CHAT,
    "the composer must float without any full-width bottom mask",
)
require(
    "Color.white.opacity(0.62)" in CHAT
    and "Color.white.opacity(0.16)" in CHAT,
    "composer glass needs a restrained specular hairline",
)
require(
    ".blendMode(.overlay)" not in CHAT
    and "composerBarShape\n                        .fill(" not in CHAT
    and "NativeMediaGlassSurface(\n                    shape: AnyShape(composerBarShape)" in CHAT,
    "composer must expose the native blur and refraction without a tinted overlayer",
)

print("composer-native-field: passed")
