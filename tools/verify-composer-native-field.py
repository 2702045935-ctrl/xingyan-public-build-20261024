#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHAT_FLAT = " ".join(CHAT.split())
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
FIELD = (ROOT / "Sources" / "ChatComposerField.swift").read_text(
    encoding="utf-8"
)
STYLE_START = CHAT.index("private struct ComposerIconButtonStyle")
STYLE_END = CHAT.index("private struct ComposerSendButtonStyle", STYLE_START)
INLINE_CONTROL_STYLE = CHAT[STYLE_START:STYLE_END]
COMPOSER_START = CHAT.index("private var composerPlusButton")
COMPOSER_END = CHAT.index("private var panelView", COMPOSER_START)
COMPOSER = CHAT[COMPOSER_START:COMPOSER_END]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("composer native field verification failed: " + message)


require(
    "private var composerDockShape: RoundedRectangle" in CHAT
    and "shape: AnyShape(composerDockShape)" in COMPOSER
    and "shape: AnyShape(Circle())" in COMPOSER
    and "struct ChatEmojiPanelMaterial" in PANELS
    and "NativeUltraThinFrostedSurface(" in PANELS
    and ".scaleEffect(focused ?" not in COMPOSER
    and "ComposerTapBounceModifier(" in COMPOSER
    and "baseScale: 1" in COMPOSER
    and "controller.renderedScale" in FIELD
    and "var renderedScale: CGFloat" in FIELD
    and "@Published private(set) var focusScale: CGFloat = 1" in FIELD
    and "@Published private(set) var sendScale: CGFloat = 1" in FIELD
    and "@Published private(set) var voiceScale: CGFloat = 1" in FIELD
    and "composerTapBounce.setVoiceHold(" in CHAT
    and "@State private var voiceHoldScale: CGFloat = 1" not in CHAT
    and "private func animateVoiceHold(_ pressed: Bool)" in CHAT
    and ".clipShape(composerDockShape)" in COMPOSER
    and ".padding(.horizontal, ChatComposerMetrics.outerHorizontalPadding)" in COMPOSER
    and "ChatTheme.usesClearGlass ? .light : scheme" in CHAT,
    "the composer must reuse the emoji-panel ultra-thin frosted surface with "
    "one native focus rebound for the input dock and standalone plus control",
)
require(
    "NativeMediaGlassSurface" not in INLINE_CONTROL_STYLE
    and "Circle()\n                    .fill(" in INLINE_CONTROL_STYLE,
    "microphone, emoji and plus controls must not draw nested glass",
)
require(
    "ChatEmojiPanelMaterial(" in COMPOSER[
        :COMPOSER.index("private var composerPanelSurface")
    ]
    and COMPOSER[
        :COMPOSER.index("private var composerPanelSurface")
    ].count("ChatEmojiPanelMaterial(") == 2
    and "NativeMediaGlassSurface(" not in COMPOSER
    and "Color(hex: 0x1B1E20).opacity(0.42)" not in COMPOSER
    and ".saturation(0.72)" not in COMPOSER,
    "the composer input dock and standalone plus control must use the same "
    "two native emoji-panel glass surfaces without custom overlays",
)
require(
    "ChatEmojiPanelMaterial(" in COMPOSER
    and ".scaleEffect(focused ?" not in COMPOSER
    and ".padding(.bottom, ChatComposerMetrics.outerVerticalPadding)" in COMPOSER
    and "background(alignment: .bottom)" not in COMPOSER
    and ".overlay(alignment: .top) {\n                    Rectangle()" not in COMPOSER,
    "the floating composer must rebound as one glass surface without a "
    "persistent zoom",
)
require(
    "context.coordinator.syncFirstResponder(view)" in FIELD
    and "func syncFirstResponder(_ view: UITextView)" in FIELD
    and "private var lastDesiredFocus: Bool?" in FIELD
    and "private var pendingFocus: Bool?" in FIELD
    and "guard desired != lastDesiredFocus || pendingFocus != nil else" in FIELD
    and "if !desired, !view.isFirstResponder, !focusSyncScheduled" in FIELD
    and "let target = self.pendingFocus ?? desired" in FIELD
    and "pendingFocus = true" in FIELD
    and "pendingFocus = false" in FIELD
    and "DispatchQueue.main.async { [weak self] in" in FIELD
    and "if showPlusDrawer { pendingPlusDrawerAction = nil "
        "closeComposerPlusDrawer( runPending: false )"
    in CHAT_FLAT,
    "tap-to-focus must apply only the newest intent, never resign from a stale "
    "false update, and close any open attachment drawer before the keyboard "
    "transaction begins",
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
    and "if let q = quote {\n                inlineQuotePreview(q)" in CHAT
    and ".padding(.bottom, 6)" in CHAT
    and "inlineQuotePreview(q)" in CHAT
    and 'Image(systemName: "text.quote")' in CHAT
    and 'Text(Tr("引用"))' in CHAT
    and ".background(adaptiveComposerSurface)" not in CHAT,
    "message quotes must sit in their own elevated reply strip directly above "
    "the Messages input capsule",
)
require(
    COMPOSER.count(
        ".padding(.trailing, ChatComposerMetrics.innerHorizontalPadding)"
    ) == 1
    and ".padding(.leading, 12)" in COMPOSER
    and "composerPlusControl\n\n                HStack(alignment: .bottom, spacing: 0)"
    in COMPOSER
    and ".padding(.trailing, composerCanExpand ? 28 : 0)" in COMPOSER
    and ".padding(.leading, 3)" not in COMPOSER
    and "HStack(spacing: ChatComposerMetrics.controlSpacing)" in COMPOSER
    and "composerPlaceholderInk" in CHAT
    and ".lineLimit(1)" in COMPOSER
    and ".truncationMode(.tail)" in COMPOSER
    and ".padding(.leading, 2)" not in COMPOSER
    and "XingyanSendButtonSurface(" in COMPOSER
    and "shadow(color: C.green.opacity(0.22)" not in COMPOSER
    and "? singleLineDockHeight / 2" in CHAT
    and "height: ChatComposerMetrics.textFieldMinHeight" in COMPOSER,
    "the composer must use one balanced inset system, an exact single-line "
    "capsule, a caret-aligned quiet placeholder and a restrained native send button",
)
require(
    "let measured = max(used, ceil(font?.lineHeight ?? 0))" in FIELD
    and "let verticalInset = max(0, floor((bounds.height - measured) / 2))"
    in FIELD,
    "the empty insertion point must share the placeholder baseline so the first "
    "character never jumps the caret",
)
require(
    "bounds.height > 1, bounds.width > 20" in FIELD
    and "if bridge.textView !== view" in FIELD
    and "[weak coordinator = context.coordinator]" in FIELD
    and "if fontChanged || colorChanged || textReplaced" in FIELD
    and "if fontChanged || textReplaced" in FIELD
    and "bridge.restoreSelection(in: view)" not in FIELD
    and "pulseGeneration &+= 1" in FIELD
    and "abs(location.x - bounds.midX) <= width / 2" in FIELD
    and "self.scale = 0.92" in FIELD,
    "focus updates must avoid rebinding closure graphs, fighting the caret "
    "selection, resetting typing attributes or re-laying out unchanged text "
    "on every tap, and the centered single-generation q-bounce must not wedge "
    "UIKit's focus transaction",
)
begin_block = FIELD[
    FIELD.index("func textViewDidBeginEditing"):
    FIELD.index("func textViewDidEndEditing")
]
end_block = FIELD[
    FIELD.index("func textViewDidEndEditing"):
    FIELD.index("func textViewDidChangeSelection")
]
touch_block = FIELD[
    FIELD.index("override func touchesBegan"):
    FIELD.index("private func shouldTriggerCenterBounce")
]
require(
    "let wasFirstResponder = isFirstResponder" in touch_block
    and touch_block.index("let wasFirstResponder = isFirstResponder")
        < touch_block.index("super.touchesBegan")
    and "guard wasFirstResponder," in touch_block
    and "self.isFirstResponder" in touch_block
    and "DispatchQueue.main.async" in begin_block
    and "DispatchQueue.main.async" in end_block
    and "parent.focused" not in begin_block.split(
        "DispatchQueue.main.async", 1
    )[0]
    and "parent.focused" not in end_block.split(
        "DispatchQueue.main.async", 1
    )[0]
    and COMPOSER.count("interactive: false") >= 2,
    "focus acquisition and composer glass must stay non-reentrant: no "
    "interactive UIGlassEffect on the scaled dock, no rebound before first "
    "responder, and SwiftUI focus state published after UIKit returns",
)

print("composer-native-field: passed")
