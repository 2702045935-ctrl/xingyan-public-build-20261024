#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
STYLE_START = CHAT.index("private struct ComposerIconButtonStyle")
STYLE_END = CHAT.index("private struct ComposerSendButtonStyle", STYLE_START)
INLINE_CONTROL_STYLE = CHAT[STYLE_START:STYLE_END]
COMPOSER_START = CHAT.index("private var activeComposer")
COMPOSER_END = CHAT.index("private var panelView", COMPOSER_START)
COMPOSER = CHAT[COMPOSER_START:COMPOSER_END]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("composer native field verification failed: " + message)


require(
    "private var composerBarShape: RoundedRectangle" in CHAT
    and "private var composerDockShape: RoundedRectangle" in CHAT
    and "NativeMediaGlassSurface(" in COMPOSER
    and "clear: true" in COMPOSER
    and "showsEdge: true" in COMPOSER
    and "tint: composerGlassTint" in COMPOSER
    and "composerBarShape.stroke(" in COMPOSER
    and ".clipShape(composerDockShape)" in COMPOSER
    and ".padding(.horizontal, ChatComposerMetrics.outerHorizontalPadding)" in COMPOSER
    and "composerUsesLightInk ? .dark : .light" in CHAT,
    "the full composer row must float as one clear native glass dock",
)
require(
    "NativeMediaGlassSurface" not in INLINE_CONTROL_STYLE
    and "Circle()\n                    .fill(" in INLINE_CONTROL_STYLE,
    "microphone, emoji and plus controls must not draw nested glass",
)
require(
    COMPOSER.count("NativeMediaGlassSurface(") == 1
    and "Color(hex: 0x1B1E20).opacity(0.42)" not in COMPOSER
    and ".saturation(0.72)" not in COMPOSER,
    "the clear composer surface must use one tinted native glass layer",
)
require(
    "composerBarShape.stroke(" in COMPOSER
    and ".shadow(" in COMPOSER
    and ".padding(.bottom, ChatComposerMetrics.outerVerticalPadding)" in COMPOSER
    and "background(alignment: .bottom)" not in COMPOSER
    and ".overlay(alignment: .top) {\n                    Rectangle()" not in COMPOSER,
    "the floating composer needs its own edge, shadow and inset instead of a full-width footer",
)
require(
    ".blendMode(.overlay)" not in CHAT
    and "composerBarShape\n                        .fill(" not in CHAT
    and "Color(hex: 0x1B1E20).opacity(0.42)" not in COMPOSER
    and ".saturation(0.72)" not in COMPOSER,
    "composer must expose system material without custom tint or saturation layers",
)
require(
    "private func inlineQuotePreview(_ q: Message)" in CHAT
    and ".padding(.bottom, quote == nil ? 0 : 58)" in CHAT
    and ".overlay(alignment: .bottom) {\n                    if let q = quote" in CHAT
    and "inlineQuotePreview(q)" in CHAT
    and 'Image(systemName: "text.quote")' in CHAT
    and 'Text(Tr("引用"))' in CHAT
    and ".background(adaptiveComposerSurface)" not in CHAT,
    "message quotes must follow the text inside the composer glass",
)

print("composer-native-field: passed")
