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
    and "NativeTabDockGlassSurface(surface: surface)" in SOLID
    and "dockBackground\n                .ignoresSafeArea(edges: .bottom)" in SOLID
    and ".fill(.ultraThinMaterial)" in NATIVE
    and "surface.opacity(scheme == .dark ? 0.16 : 0.08)" in NATIVE
    and "Color.black.opacity(0.06)" not in NATIVE
    and "if reduceTransparency {\n                surface" in NATIVE
    and "ForEach(titles.indices" in SOLID
    and "UITabBar" not in SOLID,
    "the rendered legacy dock must be an ordinary fixed SwiftUI bar with a "
    "lighter native translucent material closer to App Store translucency",
)
require(
    "UIBlurEffect(" not in SOLID
    and "UIGlassEffect(" not in SOLID
    and "backgroundEffect" not in SOLID
    and "UIVisualEffectView" not in SOLID
    and "TabGlassBackdrop" not in SOLID,
    "the dock must use one shared system material without a second glass slab",
)
require(
    "C.hairline.opacity(scheme == .dark ? 0.34 : 0.24)" in SOLID,
    "the translucent dock must retain a restrained separator",
)
appearance_block = NATIVE[
    NATIVE.index("private func applyColors"):
    NATIVE.index("private func refresh")
]
require(
    "if #available(iOS 26.0, *) {\n            // Keep UIKit's Liquid Glass appearance untouched."
    in appearance_block
    and appearance_block.index("bar.standardAppearance = appearance")
    > appearance_block.index("return"),
    "iOS 26 must leave standardAppearance and scrollEdgeAppearance to UIKit "
    "so the dock keeps App Store Liquid Glass transparency instead of a "
    "replaced legacy backdrop",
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
    "the custom tab glyphs must use the restrained Apple optical size",
)
require(
    "static let standardHeight: CGFloat = 49" in SOLID
    and NATIVE.count("static let standardHeight: CGFloat = 49") >= 2
    and 'static var tabH: CGFloat { o("tabH", 49) }' in CORE
    and ".frame(height: SolidNativeTabBar.standardHeight + L.safeBottom)" in DOCK,
    "the root dock must keep WeChat's 49pt content height above the "
    "system bottom safe area",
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
    "the Apple dock transparency regression must run in the iOS gate",
)

print("tab-apple-transparency: passed")
