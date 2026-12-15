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
    and "actionHost.widthAnchor.constraint(equalToConstant: 72)" in CARD
    and "actionStack.spacing = 8" in CARD,
    "time and actions must share one compact WeChat metadata row",
)
require(
    "static var surface: UIColor" in CARD
    and "UIColor(Color.dyn(0xF8F8F6, 0x1A1A1C))" in CARD
    and "socialView.backgroundColor = NativeMomentSocialMetrics.surface" in CARD
    and "socialView.layer.cornerRadius = 8" in CARD
    and "socialView.layer.borderWidth = 0" in CARD
    and "likeSummaryLabel.textColor = UIColor(C.label).withAlphaComponent(0.82)" in CARD,
    "likes and comments must use a flat WeChat surface instead of a bordered card",
)
require(
    "private let socialRule = UIView()" in CARD
    and "static let ruleHeight: CGFloat = 0.5" in CARD
    and "equalToConstant: NativeMomentSocialMetrics.ruleHeight" in CARD
    and "let hasComments = !(moment.comments ?? []).isEmpty" in CARD
    and "socialRule.isHidden = !hasComments" in CARD
    and "momentUIFont(14, .regular, relativeTo: .subheadline)" in CARD,
    "comment names and body text must use one restrained social typography scale",
)
require(
    "python3 tools/verify-moment-wechat-hierarchy.py" in WORKFLOW,
    "WeChat moment hierarchy regression must run in the iOS gate",
)

print("moment-wechat-hierarchy: passed")
