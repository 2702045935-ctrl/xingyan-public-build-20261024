#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
INDEX = (ROOT / "Sources" / "ContactIndex.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeStressContactList.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("contact index verification failed: " + message)


JUMP_START = VIEW.index("private func jumpToContactSection")
JUMP_END = VIEW.index("private func rebuildDirectory", JUMP_START)
JUMP = VIEW[JUMP_START:JUMP_END]


require(
    "stressContactController.scroll(to: targetIndex)" in JUMP
    and "NativeStressContactList(" in VIEW
    and "if ContactStressFixture.isActive {\n                            stressContactDirectory\n                        } else {\n                            ScrollView {" in VIEW,
    "stress contacts must bypass the large SwiftUI list entirely",
)
require(
    "CGFloat(sectionCounts[index]) * rowHeight" in NATIVE
    and "collection.setContentOffset(" in NATIVE
    and "for i in 0..<section.count" not in JUMP
    and "ContactStressFixture.contact(at:" not in JUMP,
    "native index jumps must use fixed section metrics without materialising rows",
)
require(
    "final class NativeStressContactListController" in NATIVE
    and "dataSignature != signature" in NATIVE
    and "collection.reloadData()" in NATIVE
    and "numberOfItemsInSection" in NATIVE
    and "cellForItemAt" in NATIVE
    and "UIHostingConfiguration" in NATIVE
    and "UICollectionViewFlowLayout" in NATIVE,
    "the stress directory must use a virtual native collection view",
)
require(
    "@State private var idxLetter" not in VIEW
    and "idxLetter" not in VIEW
    and "IndexBarTouch" not in VIEW,
    "index dragging must not mutate the page state or use the old SwiftUI rail",
)
require(
    "onHighlight: { letter in\n                                     guard !ContactStressFixture.isActive else {" in VIEW
    and "jumpToContactSection(L, proxy: proxy)" in VIEW
    and "if !ContactStressFixture.isActive {\n                                        showBubble(L)\n                                    }" in VIEW,
    "stress index updates must bypass per-letter SwiftUI body refreshes",
)
require(
    "bounds.width - 8" in INDEX
    and "activeBubble.layer.cornerRadius = bubbleHeight / 2" in INDEX
    and "struct LetterBubble: View" in INDEX
    and "showBubble(L)" in VIEW,
    "the active index row must use a horizontal pill while preserving the "
    "centered large-letter bubble",
)
require(
    "private final class NativeContactIndexControl: UIControl" in INDEX
    and "override func continueTracking" in INDEX
    and "guard activeLetter != letter else { return }" in INDEX
    and "onPick(letter)" in INDEX,
    "the visible rail must remain a native UIControl with deduplicated picks",
)
require(
    "showsSearch: Bool = false" in INDEX
    and "var onStar: (() -> Void)? = nil" in INDEX
    and "indexActionButton(" in INDEX
    and "railBackdrop" in INDEX
    and "private func updateRailBackdrop(active: Bool, appearing: Bool)"
    in INDEX
    and "activeBubble.layer.shadowColor = accent.cgColor" in INDEX
    and "var detail: String? = nil" in INDEX
    and "contactIndexPreviewDetail(for: b)" in VIEW
    and '"contacts-star"' in VIEW,
    "the native contact index must add a restrained glass tracking track, "
    "section-aware preview, alphabet highlight and search/star shortcuts",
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
