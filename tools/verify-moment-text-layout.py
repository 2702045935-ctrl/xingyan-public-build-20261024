#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CARD = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")
FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment text layout verification failed: " + message)


require(
    "enum NativeMomentTextLayout" in CARD
    and "blankRun > 1" in CARD
    and "RichText.lines(normalized, size: 16.5)" in CARD,
    "moment text must normalise line endings, trailing spaces and excessive blank lines",
)
require(
    "momentUIFont(16.5, .regular, relativeTo: .body)" in CARD
    and "paragraph.lineBreakMode = .byWordWrapping" in CARD
    and "paragraph.lineBreakStrategy = .standard" in CARD
    and "paragraph.lineSpacing = 6" in CARD
    and "paragraph.paragraphSpacing = 3" in CARD
    and "bodyView.isScrollEnabled = false" in CARD,
    "moment copy must let native TextKit wrap lines with automatic paragraph rhythm",
)
require(
    "private let expandHost = UIView()" in CARD
    and "private let expandButton = UIButton(type: .system)" in CARD
    and "bodyView.textContainer.maximumNumberOfLines = bodyIsLong && !bodyExpanded ? 6 : 0"
    in CARD
    and 'expandButton.setTitle(Tr(bodyExpanded ? "收起" : "全文"), for: .normal)' in CARD
    and "bodyIsLong = textBounds.height > collapsedHeight" in CARD
    and "bodyView.textContainer.lineBreakMode = bodyIsLong && !bodyExpanded"
    in CARD
    and "private var expandedMomentIDs = Set<String>()" in FEED
    and "self.expandedMomentIDs.contains(item.id)" in FEED
    and "cell.setBodyExpanded(expanded)" in FEED,
    "long moments must collapse to six lines and keep expansion state across reuse",
)
require(
    "UIView.performWithoutAnimation {\n                table.beginUpdates()" in FEED
    and "UIView.animate(\n                withDuration: 0.22" not in FEED,
    "long-text expansion must resize without a spring or bounce transition",
)
require(
    "python3 tools/verify-moment-text-layout.py" in WORKFLOW,
    "moment text layout regression must run in the iOS gate",
)

print("moment-text-layout: passed")
