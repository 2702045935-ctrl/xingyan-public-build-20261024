#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CARD = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment text layout verification failed: " + message)


require(
    "enum NativeMomentTextLayout" in CARD
    and "blankRun > 1" in CARD
    and "RichText.lines(\n            normalized,\n            size: MomentTextHierarchy.bodySize\n        )" in CARD,
    "moment text must normalise line endings, trailing spaces and excessive blank lines",
)
require(
    "static let bodySize: CGFloat = 16" in CARD
    and "static let bodyLineSpacing: CGFloat = 5" in CARD
    and "static let metadataSize: CGFloat = 12" in CARD
    and "paragraph.lineSpacing = MomentTextHierarchy.bodyLineSpacing" in CARD
    and "bodyView.isScrollEnabled = false" in CARD,
    "moment copy must use the compact native body and metadata hierarchy",
)
require(
    "timeLabel.attributedText = metadata" in CARD
    and ".foregroundColor: UIColor(C.subLabel)" in CARD
    and ".foregroundColor: UIColor(C.link)" in CARD
    and "let nameToBody: CGFloat = bodyView.isHidden ? 8 : 5" in CARD,
    "time, location and body spacing must form distinct hierarchy levels",
)
require(
    "python3 tools/verify-moment-text-layout.py" in WORKFLOW,
    "moment text layout regression must run in the iOS gate",
)

print("moment-text-layout: passed")
