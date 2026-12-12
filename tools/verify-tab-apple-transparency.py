#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NATIVE = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
SOLID = NATIVE[
    NATIVE.index("struct SolidNativeTabBar"):
    NATIVE.index("struct NativeTabBar", NATIVE.index("struct SolidNativeTabBar"))
]
DOCK_START = MAIN.index("SolidNativeTabBar(selection: Binding(")
DOCK = MAIN[
    DOCK_START:
    MAIN.index(".transition(.move(edge: .bottom))", DOCK_START)
]
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("tab Apple transparency verification failed: " + message)


require(
    "struct SolidNativeTabBar: View" in SOLID
    and "let surface: Color" in SOLID
    and "NativeMediaGlassSurface(" in SOLID
    and "shape: AnyShape(Rectangle())" in SOLID
    and "clear: true" in SOLID
    and "tint: surface" in SOLID
    and ".ignoresSafeArea(edges: .bottom)" in SOLID
    and "ForEach(titles.indices" in SOLID
    and "UITabBar" not in SOLID,
    "the rendered dock must use the shared native glass surface",
)
require(
    "UIBlurEffect(" not in SOLID
    and "UIGlassEffect(" not in SOLID
    and "backgroundEffect" not in SOLID
    and "systemChromeMaterial" not in SOLID
    and "ultraThinMaterial" not in SOLID,
    "the dock must route glass through the centralized native material",
)
require(
    "C.hairline.opacity(0.72)" in SOLID,
    "the opaque dock must retain a restrained separator",
)
require(
    ".frame(height: SolidNativeTabBar.standardHeight + L.safeBottom)" in DOCK
    and ".offset(y: L.safeBottom)" in DOCK
    and ".ignoresSafeArea(edges: .bottom)" in DOCK
    and ".clipShape(Capsule(style: .continuous))" not in DOCK
    and ".padding(.horizontal, 18)" not in DOCK,
    "the dock must preserve its original full width and height without capsule cropping",
)
require(
    "python3 tools/verify-tab-apple-transparency.py" in WORKFLOW,
    "the Apple dock glass regression must run in the iOS gate",
)

print("tab-apple-transparency: passed")
