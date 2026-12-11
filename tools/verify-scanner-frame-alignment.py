#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SCANNER = (ROOT / "Sources" / "ScannerView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("scanner frame verification failed: " + message)


require(
    "ScannerOverlay()" in SCANNER
    and "private struct ScannerOverlay: View" in SCANNER
    and "ScannerMask(rect: rect)" in SCANNER
    and ".position(x: rect.midX, y: rect.midY)" in SCANNER
    and "ScannerMask(frameSize:" not in SCANNER,
    "scan corners, border and cutout mask must share one rect and center",
)
require(
    "python3 tools/verify-scanner-frame-alignment.py" in WORKFLOW,
    "scanner alignment regression must run in the iOS gate",
)

print("scanner-frame-alignment: passed")
