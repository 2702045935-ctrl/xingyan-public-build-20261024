#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NATIVE = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
SOLID = NATIVE[
    NATIVE.index("struct SolidNativeTabBar"):
    NATIVE.index("struct NativeTabBar", NATIVE.index("struct SolidNativeTabBar"))
]
BOTTOM_SOLID = SOLID[
    SOLID.index("private var bottomDock"):
    SOLID.index("private var trailingDock")
]
TRAILING_SOLID = SOLID[
    SOLID.index("private var trailingDock"):
    SOLID.index("@ViewBuilder\n    private func tabButton")
]
BOTTOM_END = MAIN.index(".transition(.move(edge: .bottom))")
DOCK_START = MAIN.rindex("SolidNativeTabBar(\n", 0, BOTTOM_END)
DOCK = MAIN[
    DOCK_START:
    BOTTOM_END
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
    and "dockBackground\n                .ignoresSafeArea(edges: .bottom)" in SOLID
    and "private var dockBackground: some View {\n"
    "        NativeTabDockGlassSurface(surface: surface)\n"
    "    }" in SOLID
    and ".fill(.ultraThinMaterial)" in NATIVE
    and "surface.opacity(scheme == .dark ? 0.50 : 0.36)" in NATIVE
    and "ForEach(titles.indices" in SOLID
    and "UITabBar" not in SOLID,
    "the rendered dock must be an ordinary fixed SwiftUI bar with a restrained "
    "native frosted material",
)
require(
    "UIBlurEffect(" not in SOLID
    and "UIGlassEffect(" not in SOLID
    and "backgroundEffect" not in SOLID
    and "UIVisualEffectView" not in SOLID
    and "Capsule(style: .continuous)" not in BOTTOM_SOLID,
    "the bottom dock must keep its original frosted surface without the "
    "interactive rail material",
)
require(
    "NativeMediaGlassSurface(" in TRAILING_SOLID
    and "interactive: true" in TRAILING_SOLID
    and "clear: true" in TRAILING_SOLID
    and "NativeDockPressStyle()" in SOLID
    and "matchedGeometryEffect(" in SOLID
    and "Capsule(style: .continuous)" in TRAILING_SOLID
    and "SolidNativeTabBar.railWidth" in MAIN
    and "axis: .trailing" in MAIN,
    "Duo's trailing dock must use native interactive glass with liquid selection",
)
require(
    "C.hairline.opacity(0.72)" in SOLID,
    "the translucent dock must retain a restrained separator",
)
require(
    "private enum NativeTabGlyph" in NATIVE
    and "drawLinearGradient(" in NATIVE
    and "let northAmerica = landPath" in NATIVE
    and "private struct SelectedChatMouths" not in NATIVE
    and "private struct SelectedWorldOrbitMotion" not in NATIVE
    and "private struct RaisedVideoDockSurface" not in NATIVE
    and "private func glyphStyle" not in SOLID
    and ".blendMode(.destinationOut)" not in SOLID
    and ".offset(y: -7)" not in SOLID
    and "ring.lineWidth" not in SOLID,
    "the quiet dock must retain Xingyan's custom glyph artwork "
    "without animated mouths, orbit dots, raised pedestals or glossy ink",
)
require(
    'static var tabIcon: CGFloat { o("tabIcon", compactPhone ? 23 : 24) }'
    in CORE
    and 'static var tabIconBox: CGFloat { o("tabIconBox", compactPhone ? 24 : 25) }'
    in CORE,
    "the custom tab glyphs must keep the native optical size",
)
require(
    "height: SolidNativeTabBar.standardHeight" in DOCK
    and "+ L.safeBottom" in DOCK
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
