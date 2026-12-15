#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(
    encoding="utf-8"
)
MENU = (ROOT / "Sources" / "MessageActions.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("multi-select live state verification failed: " + message)


require(
    "func setSelectionMode(_ enabled: Bool)" in TIMELINE
    and "reflectSelectionMode(enabled)" in TIMELINE
    and "func setSelectionMode(_ enabled: Bool)" in CELL
    and "selectionView.isHidden = !enabled" in CELL
    and "selectionHitView.isHidden = !enabled" in CELL
    and "nativeMessageController.setSelectionMode(false)" in CHAT
    and CHAT.count("nativeMessageController.setSelectionMode(true)") >= 2,
    "multi-select enter and exit must update visible native cells atomically",
)
require(
    "if model?.selectionMode == true" in CELL
    and "selectionView.layer.removeAllAnimations()" in CELL
    and "CATransaction.setDisableActions(true)" in CELL
    and CHAT.index("nativeMessageController.setSelectionMode(false)")
    < CHAT.index("selectMode = false", CHAT.index("private func exitSelectMode"))
    and "DispatchQueue.main.async {\n            nativeMessageController.setSelectionMode(false)\n        }" in CHAT,
    "selection must render locally before callbacks and clear native presentation "
    "before SwiftUI state on exit",
)
require(
    "var selectionID: String { model?.id ?? \"\" }" in CELL
    and "for cell in collection.visibleCells.compactMap({" in TIMELINE
    and "where cell.selectionID == id" in TIMELINE,
    "selection updates must match the cell message id instead of the render item id",
)
require(
    'selected.contains(message.id) ? "selected" : ""' not in CHAT
    and 'selectMode ? "selection-mode" : ""' in CHAT
    and CHAT.count("transaction.disablesAnimations = true") >= 2
    and "nativeMessageController.updateSelection(id: m.id, selected: isSelected)" in CHAT
    and "CATransaction.setDisableActions(true)" in CELL,
    "selection must update the native checkmark without reloading or animating "
    "the whole message row",
)
multiselect_bar = MENU[
    MENU.index("struct MultiSelectBar: View"):
    MENU.index("private final class NativeMultiSelectButton")
]
require(
    "NativeMultiSelectBar(" in multiselect_bar
    and "NativeMultiSelectBar: UIViewRepresentable" in MENU
    and "UIVisualEffectView(effect: nil)" in MENU
    and "nativeSystemGlassEffect(" in MENU
    and "interactive: true" in MENU
    and "clear: true" in MENU
    and "UIStackView()" in MENU
    and "stack.distribution = .fillEqually" in MENU
    and "UIButton.Configuration.plain()" in MENU
    and "glassView.layer.cornerRadius = bounds.height / 2" in MENU
    and "glassView.layer.cornerCurve = .continuous" in MENU
    and ".frame(width: barWidth, height: 56)" in multiselect_bar
    and ".frame(maxWidth: .infinity, alignment: .center)" in multiselect_bar
    and ".padding(.bottom, max(14, L.safeBottom + 8))" in multiselect_bar
    and "C.tabBg" not in multiselect_bar
    and "HairLine()" not in multiselect_bar,
    "long-press multi-select must use a fully native UIKit glass UIBar that "
    "floats centered above the safe area instead of a solid full-width strip",
)

print("multiselect-live-state: passed")
