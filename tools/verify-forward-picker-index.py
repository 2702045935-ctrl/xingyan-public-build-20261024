#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ACTIONS = (ROOT / "Sources" / "MessageActions.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("forward picker verification failed: " + message)


picker = ACTIONS[
    ACTIONS.index("struct ForwardPickerView: View"):
    ACTIONS.index("struct MultiSelectBar: View")
]


require(
    "private struct ForwardPickerSection: Identifiable" in ACTIONS
    and "private struct ForwardPickerDirectory" in ACTIONS
    and "pinyinInitial(chat.name)" in ACTIONS
    and "left.name.localizedCompare(right.name)" in ACTIONS
    and 'if $0 == "#" { return false }' in ACTIONS,
    "forward targets must be deduplicated, alphabetized and grouped by "
    "the same locale-aware initial rules used by native contacts",
)

require(
    "ScrollViewReader { proxy in" in picker
    and "pinnedViews: [.sectionHeaders]" in picker
    and "private func pickerSectionHeader(" in picker
    and ".id(\"forward-letter-\\(letter)\")" in picker
    and "ContactIndexBar(" in picker
    and "available: Set(sections.map(\\.letter))" in picker
    and "proxy.scrollTo(\"forward-letter-\\(letter)\", anchor: .top)" in picker
    and "LetterBubble(letter: bubbleLetter)" in picker,
    "the forward picker must expose a real pinned alphabetical list with "
    "a scrub-able right-side index and native letter feedback",
)

require(
    "directoryReady && trimmedKeyword.isEmpty && !sections.isEmpty" in picker
    and "L.safeRight + 16" in picker
    and "(showsDirectoryIndex ? 42 : 0)" in picker
    and ".padding(.trailing, L.safeRight)" in picker,
    "the index must hide during search and reserve safe trailing space "
    "without covering rows or colliding with landscape safe areas",
)

require(
    "pickerTopBar" in picker
    and "Text(contentSummary)" in picker
    and "Text(picked.isEmpty" in picker
    and "CheckmarkVisual.blue.opacity(" in picker
    and "selectedChatsStrip" in picker
    and "pickerAvatar(chat, size: 42)" in picker
    and "SelectionCheck(" in picker
    and ".padding(.trailing, 14)" in picker
    and ".frame(height: 62)" in picker,
    "rows must keep a stable 62pt target with avatar, two-line identity "
    "hierarchy and a trailing selection mark",
)

require(
    "private func sendSelected()" in picker
    and "withTaskGroup(of: (Int, Int).self)" in picker
    and "app.previewOutgoingMessage(" in picker
    and "pickedOrder.first(where: { picked.contains($0) })" in picker
    and "pickedOrder.append(id)" in picker
    and "pickedOrder.removeAll { $0 == id }" in picker
    and "app.presentChatAfterCardDismissal(target)" in picker
    and "onSent()\n        dismiss()" in picker
    and picker.index("onSent()\n        dismiss()")
        < picker.index("app.previewOutgoingMessage(")
    and "await app.loadChats()" in picker,
    "forwarding must dismiss immediately, publish optimistic summaries, jump "
    "to the first selected target and retain the ordered send path",
)

require(
    "python3 tools/verify-forward-picker-index.py" in WORKFLOW,
    "forward picker index regression must run in the iOS gate",
)

print("forward-picker-index: passed")
