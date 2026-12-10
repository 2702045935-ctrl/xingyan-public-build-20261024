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
    "var selectionID: String { model?.id ?? \"\" }" in CELL
    and "for cell in collection.visibleCells.compactMap({" in TIMELINE
    and "where cell.selectionID == id" in TIMELINE,
    "selection updates must match the cell message id instead of the render item id",
)

print("multiselect-live-state: passed")
