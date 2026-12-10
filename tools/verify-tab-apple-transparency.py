#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NATIVE = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
DOCK_START = MAIN.index("NativeTabBar(selection: Binding(")
DOCK = MAIN[
    DOCK_START:
    MAIN.index(".transition(.move(edge: .bottom))", DOCK_START)
]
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
    and "appearance.backgroundEffect = UIBlurEffect(" in APPEARANCE
    and "style: .systemChromeMaterial" in APPEARANCE
    and "withAlphaComponent(0.88)" in APPEARANCE
    and "bar.isOpaque = false" in NATIVE
    and "bar.isTranslucent = true" in NATIVE
    and "bar.backgroundColor = .clear" in NATIVE,
    "the dock must be the standard system material mask",
)
require(
    "appearance.configureWithOpaqueBackground()" not in APPEARANCE
    and "appearance.backgroundEffect = nil" not in APPEARANCE
    and "systemChromeMaterialDark" not in APPEARANCE
    and "systemUltraThinMaterial" not in APPEARANCE,
    "the dock must not fall back to an opaque or ultra-clear material",
)
require(
    "UIColor.separator.withAlphaComponent(0.28)" in NATIVE,
    "the opaque dock must retain a restrained system separator",
)
require(
    ".frame(height: NativeTabBar.standardHeight + L.safeBottom)" in DOCK
    and ".offset(y: L.safeBottom)" in DOCK
    and ".ignoresSafeArea(edges: .bottom)" in DOCK
    and ".clipShape(Capsule(style: .continuous))" not in DOCK
    and ".padding(.horizontal, 18)" not in DOCK,
    "the dock must preserve its original full width and height without capsule cropping",
)
require(
    "python3 tools/verify-tab-apple-transparency.py" in WORKFLOW,
    "the Apple dock transparency regression must run in the iOS gate",
)

print("tab-apple-transparency: passed")
