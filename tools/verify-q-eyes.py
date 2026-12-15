#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SEARCH = (ROOT / "Sources" / "SearchPage.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("Q eye verification failed: " + message)


require(
    "private struct SearchVoiceEyes: View" in SEARCH
    and "let active: Bool" in SEARCH
    and "let cancel: Bool" in SEARCH
    and "RoundedRectangle(cornerRadius: 3.4, style: .continuous)" in SEARCH
    and "width: 7.2, height: 10.2" in SEARCH
    and "Ellipse()" in SEARCH
    and ".scaleEffect(y: active ? 0.76 : 1)" in SEARCH
    and ".scaleEffect(x: cancel ? 1.05 : 1, y: cancel ? 0.84 : 1)" in SEARCH
    and "SearchVoiceEyes(\n                    active: voiceHolding" in SEARCH,
    "the hold-to-talk capsule must include a restrained Q eye pair that "
    "squints while listening and changes tone for cancellation",
)
require(
    "private func blinkLoop() async" in SEARCH
    and "private func glanceLoop() async" in SEARCH
    and "!active && !cancel && !reduceMotion && surfaceMotionActive" in SEARCH
    and "withAnimation(.easeInOut(duration: 0.08)) { blink = 1 }" in SEARCH
    and "withAnimation(.easeInOut(duration: 0.46))" in SEARCH,
    "Q search eyes must blink and glance gently while idle and stop off-surface",
)
require(
    "private struct SearchVoiceHalfArcShape: Shape" in SEARCH
    and "SearchVoiceHalfArcShape()" in SEARCH
    and ".trim(from: 0, to: arcProgress)" in SEARCH
    and "dictation.listening ? 0.94 : 0.40" in SEARCH
    and "voiceCancel ? 0.22" in SEARCH
    and "StrokeStyle(" in SEARCH
    and ".offset(y: -20)" in SEARCH,
    "the hold-to-talk capsule needs a restrained half arc that advances "
    "when listening starts and retracts for cancellation",
)
require(
    "python3 tools/verify-q-eyes.py" in WORKFLOW,
    "the search Q-eye regression must run in the iOS gate",
)

print("q-eyes: passed")
