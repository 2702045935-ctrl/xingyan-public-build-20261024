#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CARD = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment WeChat hierarchy verification failed: " + message)


require(
    "private let metaRow = UIStackView()" in CARD
    and "metaRow.addArrangedSubview(timeLabel)" in CARD
    and "metaRow.addArrangedSubview(actionHost)" in CARD
    and "actionHost.widthAnchor.constraint(equalToConstant: 74)" in CARD,
    "time and actions must share one compact WeChat metadata row",
)
require(
    "socialView.backgroundColor = UIColor(Color.dyn(0xF7F7F7, 0x1D1D1F))" in CARD
    and "socialView.layer.cornerRadius = 6" in CARD
    and "socialView.layer.borderWidth = 0" in CARD
    and "private let likeGlyph = UIImageView(image: UIImage(systemName: \"heart.fill\"))" in CARD
    and "likeSummaryLabel.textColor = UIColor(C.link)" in CARD,
    "likes and comments must use a flat WeChat surface instead of a bordered card",
)
require(
    "private let socialRule = UIView()" in CARD
    and "socialRule.heightAnchor.constraint(equalToConstant: 0.5)" in CARD
    and "if !likes.isEmpty && !comments.isEmpty" in CARD
    and "momentUIFont(14, .regular, relativeTo: .subheadline)" in CARD,
    "comment names and body text must use one restrained social typography scale",
)
require(
    "python3 tools/verify-moment-wechat-hierarchy.py" in WORKFLOW,
    "WeChat moment hierarchy regression must run in the iOS gate",
)

print("moment-wechat-hierarchy: passed")
