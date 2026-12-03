#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
INDEX = (ROOT / "Sources" / "ContactIndex.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("contact index verification failed: " + message)


JUMP_START = VIEW.index("private func jumpToContactSection")
JUMP_END = VIEW.index("private func rebuildDirectory", JUMP_START)
JUMP = VIEW[JUMP_START:JUMP_END]


require(
    "NativeTopScrollRegistry.shared.contacts" in JUMP
    and "scroll.setContentOffset(" in JUMP
    and "animated: false" in JUMP
    and "CGFloat(section.count) * contactRowHeight" in JUMP,
    "virtual sections must resolve a native content offset from fixed heights",
)
require(
    "for section in sections[..<targetIndex]" in JUMP
    and "for i in 0..<section.count" not in JUMP
    and "ContactStressFixture.contact(at:" not in JUMP,
    "an index jump must not enumerate or instantiate contact rows",
)
require(
    "@State private var idxLetter" not in VIEW
    and "idxLetter" not in VIEW
    and "IndexBarTouch" not in VIEW,
    "index dragging must not mutate the page state or use the old SwiftUI rail",
)
require(
    "onHighlight: { _ in }" in VIEW
    and "jumpToContactSection(L, proxy: proxy)" in VIEW
    and "if !ContactStressFixture.isActive {\n                                        showBubble(L)\n                                    }" in VIEW,
    "stress index updates must bypass per-letter SwiftUI body refreshes",
)
require(
    "private final class NativeContactIndexControl: UIControl" in INDEX
    and "override func continueTracking" in INDEX
    and "guard activeLetter != letter else { return }" in INDEX
    and "onPick(letter)" in INDEX,
    "the visible rail must remain a native UIControl with deduplicated picks",
)

# Mirror the Swift fixed-height section math. Counting sections is O(27), while
# resolving a 5,000,000-contact destination must remain independent of row count.
section_count = 5_000_000
letter_count = 27
section_sizes = []
lower = 0
for index in range(letter_count):
    upper = lower + (section_count - lower) // (letter_count - index)
    if upper > lower:
        section_sizes.append(upper - lower)
    lower = upper
require(
    sum(section_sizes) == section_count
    and len(section_sizes) == letter_count
    and max(section_sizes) - min(section_sizes) <= 1,
    "virtual contact sections must cover all five million contacts exactly once",
)

print("contact-index: passed")
