#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("simple moment time verification failed: " + message)


require(
    "static let height: CGFloat = 46" in VIEW
    and "private static let selectedDateFont" in VIEW
    and "private static let weekdayFont" not in VIEW
    and "private static let monthFont" not in VIEW
    and "let focusPath = UIBezierPath(" not in VIEW
    and "context.fillEllipse" not in VIEW,
    "the everyday date ruler must remove weekday stacks, month labels, focus "
    "outline and decorative dots",
)
require(
    "let text = (mark.month + mark.day) as NSString" in VIEW
    and "let pillWidth = max(66, textSize.width + 24)" in VIEW
    and "width: pillWidth" in VIEW
    and "height: 28" in VIEW
    and "Text(Tr(\"选择日期\"))" in VIEW
    and "Button(Tr(\"完成\"))" in VIEW
    and ".presentationDetents([.height(330)])" in VIEW,
    "the date ruler must keep one readable selected-date pill and a plain "
    "native wheel sheet",
)
require(
    "python3 tools/verify-moment-time-simple.py" in WORKFLOW,
    "simple moment date regression must stay in the iOS build gate",
)

print("moment-time-simple: passed")
