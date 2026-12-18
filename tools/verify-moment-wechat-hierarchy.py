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
    "private let socialCommentsLabel = UILabel()" in CARD
    and "socialCommentsLabel.numberOfLines = 0" in CARD
    and "for (index, comment) in comments.enumerated()" in CARD
    and "socialCommentsLabel.attributedText = comments.isEmpty ? nil : commentText" in CARD
    and "socialCommentsHeightConstraint.constant = max(" in CARD
    and "allCommentsButton" not in CARD
    and '查看全部 \\(comments.count) 条评论' not in CARD
    and "likeSummaryLabel.numberOfLines = 0" in CARD
    and "let joined = names.joined(separator: \"、\")" in CARD
    and "let joined = names.joined(separator: \", \")" in CARD
    and "for like in likes {" in CARD
    and "likesHeightConstraint.constant = max(" in CARD,
    "Moments must show every comment in full and every liker name with "
    "wrapping height instead of truncating to two rows or a view-all button",
)
require(
    "private enum NativeMomentCommentGlyph" in CARD
    and "static let image: UIImage? = render()" in CARD
    and "let echo = UIBezierPath()" in CARD
    and "context.setBlendMode(.clear)" in CARD
    and "withAlphaComponent(0.055)" in CARD
    and "let textLines = UIBezierPath()" in CARD
    and "withAlphaComponent(0.74)" in CARD
    and "commentConfig.image = NativeMomentCommentGlyph.image" in CARD
    and 'commentConfig.image = UIImage(systemName: "bubble.right")' not in CARD,
    "the comment action must use its own optical glyph instead of the "
    "default SF Symbol bubble",
)
require(
    "python3 tools/verify-moment-wechat-hierarchy.py" in WORKFLOW,
    "WeChat moment hierarchy regression must run in the iOS gate",
)

print("moment-wechat-hierarchy: passed")
