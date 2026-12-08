#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NATIVE = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
APPEARANCE = NATIVE[
    NATIVE.index("private func applyColors"):
    NATIVE.index("private func refresh", NATIVE.index("private func applyColors"))
]
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("tab Apple transparency verification failed: " + message)


require(
    "appearance.configureWithDefaultBackground()" in APPEARANCE
    and "appearance.backgroundColor = .clear" in APPEARANCE
    and "bar.isOpaque = false" in NATIVE
    and "bar.isTranslucent = !reduceTransparency" in NATIVE
    and "bar.backgroundColor = .clear" in NATIVE,
    "the dock must keep UIKit's adaptive translucent material without a tint plate",
)
require(
    "systemChromeMaterialDark" not in APPEARANCE
    and "hex: 0x111114" not in APPEARANCE
    and ".withAlphaComponent(0.68)" not in APPEARANCE,
    "the dock must not cover Apple glass with the former opaque dark smoke layer",
)
require(
    "appearance.configureWithOpaqueBackground()" in NATIVE
    and "appearance.backgroundColor = UIColor(themed)" in NATIVE,
    "Reduce Transparency must still receive a fully opaque accessible fallback",
)
require(
    "scheme == .dark ? 0.16 : 0.22" in NATIVE,
    "the dock separator must stay lighter than the native glass edge",
)
require(
    ".frame(height: NativeTabBar.floatingHeight)" in MAIN
    and ".clipShape(Capsule(style: .continuous))" in MAIN
    and ".padding(.horizontal, 18)" in MAIN
    and ".padding(.top, 8)" in MAIN
    and ".padding(.bottom, 6)" in MAIN
    and ".offset(y: L.safeBottom)" not in MAIN,
    "the native material must float as an inset capsule instead of a full-width slab",
)
require(
    "python3 tools/verify-tab-apple-transparency.py" in WORKFLOW,
    "the Apple dock transparency regression must run in the iOS gate",
)

print("tab-apple-transparency: passed")
