#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
FIELD = (ROOT / "Sources" / "ChatComposerField.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("fullscreen composer verification failed: " + message)


require(
    ".fullScreenCover(isPresented: $showFullComposer" not in CHAT
    and "@Namespace private var composerMorph" in CHAT
    and "if showFullComposer {" in CHAT
    and "FullScreenComposerView(" in CHAT
    and "morphNamespace: composerMorph" in CHAT
    and "private func finishFullComposer(sendAfter: Bool)" in CHAT
    and 'id: "composer-expanded-surface"' in CHAT
    and "isSource: !showFullComposer" in CHAT,
    "fullscreen editing must expand as an in-place overlay with one shared "
    "matched surface instead of a detached full-screen cover",
)
require(
    "struct FullScreenComposerView: View" in FIELD
    and "let bridge: ChatComposerBridge" in FIELD
    and "let morphNamespace: Namespace.ID" in FIELD
    and "ChatComposerTextField(" in FIELD
    and "onScroll: handleScroll" in FIELD
    and "private func handleScroll()" in FIELD
    and "chromeVisible = false" in FIELD
    and "private var sendButton: some View" in FIELD
    and "DragGesture(minimumDistance: 0)" in FIELD
    and "private func sendNow(strongHaptic: Bool)" in FIELD
    and "sendDragActive" in FIELD
    and "private var isSendArmed: Bool" in FIELD
    and "tapBounce.pulse(reduceMotion: reduceMotion)" in FIELD
    and "ComposerTapBounceModifier(" in FIELD
    and "private var editorShape: RoundedRectangle" in FIELD
    and 'id: "composer-expanded-surface"' in FIELD
    and "isSource: true" in FIELD,
    "the expanded editor must reuse the native composer text view, keep "
    "selection continuity, fade chrome on scroll and support pull-to-send",
)
require(
    "fileprivate func restoreSelection(in view: UITextView)" in FIELD
    and "if count == 0, lastSelection.location > 0" in FIELD
    and "if bridge.textView !== view" in FIELD
    and "bridge.attach(view)" in FIELD
    and "bridge.rememberSelection(in: view)" in FIELD
    and "context.coordinator.syncFirstResponder(view)" in FIELD
    and "func scrollViewDidScroll(_ scrollView: UIScrollView)" in FIELD
    and "var onScroll: (() -> Void)? = nil" in FIELD,
    "compact and fullscreen editors must share one caret/selection state and "
    "report native TextKit scrolling without replacing UITextView",
)

print("fullscreen-composer: passed")
