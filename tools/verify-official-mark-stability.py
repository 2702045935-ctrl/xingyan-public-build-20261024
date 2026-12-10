#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "NativeOfficialBadgeView.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("official mark stability verification failed: " + message)


require(
    "widthAnchor.constraint(equalToConstant: 14)" in VIEW
    and "heightAnchor.constraint(equalToConstant: 14)" in VIEW,
    "the official verification mark must keep a square fixed frame",
)
require(
    VIEW.count("setContentCompressionResistancePriority(.required") == 2
    and VIEW.count("setContentHuggingPriority(.required") == 2,
    "the mark must never be stretched or compressed by the title stack",
)

print("official-mark-stability: passed")
