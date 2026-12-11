#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
EYES = (ROOT / "Sources" / "JarvisEyes.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("Q eye verification failed: " + message)


require(
    "private var eyeW: CGFloat { size * 0.225 }" in EYES
    and "private var eyeH: CGFloat { size * 0.295 }" in EYES
    and "RoundedRectangle(\n            cornerRadius: eyeW * 0.48" in EYES
    and "eyeW * 0.46" in EYES
    and "eyeW * 0.16" in EYES
    and ".scaleEffect(y: max(0.07, 1 - blink * 0.93))" in EYES
    and "rotationEffect(.degrees(Double(lookX) * 2.2))" in EYES
    and "if blink > 0.76" in EYES,
    "the assistant mark must use a plump Q eye with layered gloss, "
    "stable blink scaling and a compact closed-eye line",
)
require(
    "HStack(spacing: size * 0.13)" in EYES
    and ".scaleEffect(1 + breathe * 0.035)" in EYES
    and ".offset(y: nod * size * 0.022)" in EYES
    and "!staticOnly && surfaceMotionActive" in EYES,
    "the Q eye pair must keep restrained spacing and stop off-surface",
)
require(
    "python3 tools/verify-q-eyes.py" in WORKFLOW,
    "the Q eye regression must run in the iOS gate",
)

print("q-eyes: passed")
