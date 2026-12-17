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
    and "var tintOpacity: Double = 0.08" in NATIVE
    and ".fill(surface.opacity(tintOpacity))" in NATIVE
    and "surface.opacity(scheme == .dark ? 0.16 : 0.08)" not in NATIVE
    and "Color.black.opacity(0.06)" not in NATIVE
    and "if reduceTransparency {\n                surface" in NATIVE
    and "ForEach(titles.indices" in SOLID
    and "UITabBar" not in SOLID,
    "the rendered legacy dock must keep the unchanged 8% light surface and "
    "use a lighter clear-glass tint for its dark floating capsule",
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
    "if scheme != .dark {\n                Rectangle()\n"
        "                    .fill(C.hairline.opacity(0.24))" in SOLID
    and "NativeTabDockGlassSurface(\n                surface: surface,\n"
        "                tintOpacity: 0.025\n            )" in SOLID
    and "cornerRadius: Self.standardHeight / 2" in SOLID
    and ".padding(.horizontal, 10)" in SOLID
    and ".shadow(\n                color: Color.black.opacity(0.26),\n"
        "                radius: 18," in SOLID,
    "the dark legacy dock must become a floating UIBar-style capsule with "
    "ultra-thin native material, low tint, a fine specular border and soft "
    "shadow while the light full-width dock stays unchanged",
)
appearance_block = NATIVE[
    NATIVE.index("private func applyColors"):
    NATIVE.index("private func refresh")
]
ios26_start = appearance_block.index("if #available(iOS 26.0, *)")
ios26_block = appearance_block[
    ios26_start:
    appearance_block.index("return", ios26_start)
]
require(
    "if #available(iOS 26.0, *) {\n            // Keep the system-drawn Liquid Glass pill"
    in appearance_block
    and "appearance.configureWithTransparentBackground()" in ios26_block
    and "bar.standardAppearance = appearance" in ios26_block
    and "bar.scrollEdgeAppearance = appearance" in ios26_block
    and "bar.backgroundColor = .clear" in ios26_block
    and "bar.isOpaque = false" in ios26_block
    and "bar.isTranslucent = true" in ios26_block,
    "iOS 26 must keep the system-drawn Liquid Glass pill while clearing "
    "UIKit's full-width bar background so scrolling content shows through",
)
require(
    "private let darkGlassView = UIVisualEffectView(effect: nil)" in NATIVE
    and "func setCustomDarkGlass(_ enabled: Bool)" in NATIVE
    and "nativeSystemGlassEffect(\n"
        "                interactive: false,\n"
        "                dark: true,\n"
        "                clear: true,\n"
        "                tint: nil,\n"
        "                liquid: true\n"
        "            )" in NATIVE
    and "let pillHeight = min(52, contentHeight)" in NATIVE
    and "darkGlassShadow.layer.shadowOpacity = 0.30" in NATIVE
    and "darkGlassView.layer.borderColor = UIColor.white\n"
        "            .withAlphaComponent(0.15).cgColor" in NATIVE
    and "compactBar?.setCustomDarkGlass(scheme == .dark)" in ios26_block
    and "compactBar?.clearsNativeBackdrop = scheme == .dark" in ios26_block,
    "iOS 26 dark mode must replace the heavier system dark slab with an "
    "App-Store-style floating native clear-glass capsule, while light mode "
    "keeps the untouched system Liquid Glass tab bar",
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
    and ".offset(y: L.safeBottom)" not in DOCK
    and "if rootTabBarVisible {\n"
        "                rootTabBar\n"
        "                    .padding(.leading, L.safeLeft)\n"
        "                    .padding(.trailing, L.safeRight)\n"
        "                    .zIndex(20)\n"
        "            }"
    in MAIN
    and ".background(C.pageBg.ignoresSafeArea())\n"
        "        .ignoresSafeArea(edges: [.horizontal, .bottom])\n"
        "        .overlay(alignment: .top)" in MAIN
    and ".safeAreaInset(edge: .bottom, spacing: 0)" not in MAIN
    and ".clipShape(Capsule(style: .continuous))" not in DOCK
    and ".padding(.horizontal, 18)" not in DOCK,
    "the dock must overlay full-height scrolling content without reserving "
    "an opaque safe-area strip or cropping the system glass",
)
require(
    "python3 tools/verify-tab-apple-transparency.py" in WORKFLOW,
    "the Apple dock transparency regression must run in the iOS gate",
)

print("tab-apple-transparency: passed")
