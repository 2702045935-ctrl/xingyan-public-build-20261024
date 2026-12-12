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
    and "RichText.lines(normalized, size: 17)" in CARD,
    "moment text must normalise line endings, trailing spaces and excessive blank lines",
)
require(
    "momentUIFont(17, .regular, relativeTo: .body)" in CARD
    and "paragraph.lineBreakMode = .byWordWrapping" in CARD
    and "paragraph.lineBreakStrategy = .standard" in CARD
    and "paragraph.lineSpacing = 5" in CARD
    and "paragraph.paragraphSpacing = 11" in CARD
    and "paragraph.firstLineHeadIndent = 0" in CARD
    and "paragraph.headIndent = 0" in CARD
    and "bodyView.isScrollEnabled = false" in CARD,
    "moment copy must let native TextKit wrap lines with automatic paragraph rhythm",
)
require(
    "private func applyMomentSpecialColors(" in CARD
    and "＃" in CARD
    and "private enum MomentTagPolicy" in CARD
    and r"(?<![A-Za-z0-9_/&=])[#＃]" in CARD
    and "CharacterSet.letters.contains($0)" in CARD
    and "MomentTagPolicy.isTopic(raw)" in CARD
    and "let isHexColor = [3, 4, 6, 8].contains(values.count)" in CARD
    and "p{L}" in CARD
    and "p{N}" in CARD
    and "UIColor(Color.dyn(0xA64D00, 0xFFB65C))" in CARD
    and "NSIntersectionRange($0, candidate).length > 0" in CARD,
    "moment hashtags, mentions and links must use distinct semantic colors "
    "without recoloring normal copy or link contents",
)
tag_palette = CARD.split(
    "private static let momentTagColors", 1
)[1].split("private func momentTagColor", 1)[0]
require(
    tag_palette.count("UIColor(Color.dyn(") == 8
    and "0x315D8C, 0x8FB8E1" in tag_palette
    and "0x2E654F, 0x8CC7A8" in tag_palette
    and "0x8B3F43, 0xDFA0A2" in tag_palette
    and "hash = hash &* 16_777_619" in CARD
    and "momentTagColor(for: raw)" in CARD
    and "!overlapsSemantic(match.range)" in CARD,
    "hashtags need a stable eight-color ballpoint-ink palette without "
    "random scroll-time colors or mentions stealing the tag color",
)
require(
    "marker must start a token" in CARD
    and "contain at least one letter" in CARD
    and "accept an optional closing marker" in CARD,
    "the tag policy must document the WeChat-level topic boundary",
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
