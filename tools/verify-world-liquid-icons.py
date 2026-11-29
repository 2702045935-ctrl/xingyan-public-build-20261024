#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("world liquid icon verification failed: " + message)


require(
    "private struct StarWorldLiquidIcon: View" in WORLD
    and "NativeMediaGlassSurface(" in WORLD
    and "interactive: true" in WORLD
    and "shape: AnyShape(shape)" in WORLD,
    "world page icons must use the native interactive liquid-glass surface",
)
require(
    "tint.opacity(scheme == .dark ? 0.36 : 0.17)" in WORLD
    and "tint.opacity(scheme == .dark ? 0.20 : 0.08)" in WORLD,
    "category color must remain a restrained transparent tint",
)
require(
    "StarWorldLiquidIcon(symbol: item.symbol, tint: item.tint)" in WORLD
    and ".background(\n                        item.tint," not in WORLD,
    "every content and tool row must replace the opaque icon tile",
)
require(
    "python3 tools/verify-world-liquid-icons.py" in WORKFLOW,
    "world liquid icon regression must run in the iOS gate",
)

print("world-liquid-icons: passed")
