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
GLYPH = NATIVE[
    NATIVE.index("static func image("):
    NATIVE.index("private static func conversation", NATIVE.index(
        "static func image("
    ))
]
BUBBLE = NATIVE[
    NATIVE.index("private enum NativeTabBubbleArtwork"):
    NATIVE.index("private final class CompactDotTabBar")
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
    and "private var dockShape: RoundedRectangle" in SOLID
    and ".frame(height: Self.standardHeight)\n"
        "            .clipShape(dockShape)" in SOLID
    and ".fill(.ultraThinMaterial)" in NATIVE
    and "let tintOpacity: Double = scheme == .dark ? 0.28 : 0.08" in NATIVE
    and "surface.opacity(tintOpacity)" in NATIVE
    and "appearance.backgroundColor = .clear" in NATIVE
    and "Color.black.opacity(0.06)" not in NATIVE
    and "if reduceTransparency {\n                surface" in NATIVE
    and "ForEach(titles.indices" in SOLID
    and "UITabBar" not in SOLID,
    "the floating dock must keep only the native glass capsule without a "
    "full-width support strip underneath",
)
require(
    "if #available(iOS 26.0, *) {\n            NativeTabBar(selection: Binding("
    in MAIN
    and ".frame(height: NativeTabBar.standardHeight)" in MAIN
    and ".padding(.bottom, rootTabBarBottomGap)" in MAIN
    and "struct NativeTabBar: UIViewRepresentable" in NATIVE
    and "appearance.configureWithTransparentBackground()" in NATIVE
    and "bar.isTranslucent = true" in NATIVE,
    "iOS 26 must render the native UIKit Liquid Glass dock at the same "
    "49pt height and bottom gap as the fallback",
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
    "dockShape.stroke(\n"
    "                    C.hairline.opacity(scheme == .dark ? 0.34 : 0.22)," in SOLID,
    "the floating dock must retain a restrained capsule edge",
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
    and "bar.isTranslucent = true" in ios26_block
    and "layer.cornerRadius = max(0, min(bounds.width, bounds.height) / 2)" in NATIVE
    and "layer.masksToBounds = true" in NATIVE
    and "child.backgroundColor = .clear\n"
        "            child.isOpaque = false\n"
        "            child.layer.backgroundColor = UIColor.clear.cgColor" in NATIVE,
    "iOS 26 must keep the system-drawn Liquid Glass pill while clearing "
    "UIKit's full-width bar background and opaque support tray so only the "
    "rounded floating glass capsule is visible over scrolling content",
)
require(
    "private enum NativeTabGlyph" in NATIVE
    and "private enum NativeTabBubbleArtwork" in NATIVE
    and "NativeTabBubbleArtwork.image(" in GLYPH
    and "UIGraphicsImageRenderer(" in BUBBLE
    and "let body = CGGradient(" in BUBBLE
    and "let gloss = CGGradient(" in BUBBLE
    and "context.drawRadialGradient(" in BUBBLE
    and "bubble.move(to: CGPoint(x: 12.2, y: 2.8))" in BUBBLE
    and "to: CGPoint(x: 22.4, y: 9.0)" in BUBBLE
    and "controlPoint1: CGPoint(x: 17.7, y: 2.8)" in BUBBLE
    and "bubble.addLine(to: CGPoint(x: 17.5, y: 3.2))" not in BUBBLE
    and "UIColor(hex: 0x86E1FF)" in BUBBLE
    and "UIColor(hex: 0x289DFF)" in BUBBLE
    and "UIColor(hex: 0x0068E8)" in BUBBLE
    and ".withRenderingMode(.alwaysOriginal)" in BUBBLE
    and 'return selected ? "person.2.fill" : "person.2"' in GLYPH
    and 'return selected ? "play.rectangle.fill" : "play.rectangle"' in GLYPH
    and 'return selected ? "globe.americas.fill" : "globe.americas"' in GLYPH
    and 'return selected\n                ? "person.crop.circle.fill"\n'
        '                : "person.crop.circle"' in GLYPH
    and "withRenderingMode(.alwaysTemplate)" in GLYPH
    and "let usesOriginalArtwork = index == 0\n"
        "            || (index == 4 && hasAvatarImage)" in SOLID
    and "UIGraphicsImageRenderer" not in GLYPH
    and "UIBezierPath" not in GLYPH
    and "private struct SelectedChatMouths" not in NATIVE
    and "private struct SelectedWorldOrbitMotion" not in NATIVE
    and "private struct RaisedVideoDockSurface" not in NATIVE
    and "private func glyphStyle" not in SOLID
    and ".blendMode(.destinationOut)" not in SOLID
    and ".offset(y: -7)" not in SOLID
    and "ring.lineWidth" not in SOLID,
    "the first Messages dock glyph must use a native scale dimensional glass "
    "bubble with a genuinely round dome head, bright-blue selected body, depth shade, specular gloss and "
    "original rendering; tabs two through five keep native SF Symbol "
    "outline/fill pairs with template tinting, while only the real profile "
    "avatar may replace the profile glyph",
)
require(
    'static var tabIcon: CGFloat { o("tabIcon", 24) }'
    in CORE
    and 'static var tabIconBox: CGFloat { o("tabIconBox", 25) }'
    in CORE,
    "the custom tab glyphs must use one 24pt Apple optical size on every phone",
)
require(
    "static let standardHeight: CGFloat = XDesign.Layout.dockVisualHeight" in SOLID
    and "static let dockVisualHeight: CGFloat = 49" in (
        ROOT / "Sources" / "XDesign.swift"
    ).read_text(encoding="utf-8")
    and "static let dockCornerRadius: CGFloat = 25" in (
        ROOT / "Sources" / "XDesign.swift"
    ).read_text(encoding="utf-8")
    and NATIVE.count("static let standardHeight: CGFloat = XDesign.Layout.dockVisualHeight") == 1
    and NATIVE.count("static let standardHeight: CGFloat = 49") == 1
    and 'static var tabH: CGFloat { o("tabH", 49) }' in CORE
    and ".frame(height: SolidNativeTabBar.standardHeight)" in DOCK
    and ".padding(.bottom, rootTabBarBottomGap)" in DOCK,
    "both dock implementations must use the shared short 49pt capsule "
    "with 25pt continuous corners",
)
require(
    "private var rootTabBarBottomGap: CGFloat {\n"
    "        min(17, max(8, L.safeBottom * 0.5))\n"
    "    }" in MAIN
    and ".frame(height: SolidNativeTabBar.standardHeight)" in DOCK
    and ".padding(.bottom, rootTabBarBottomGap)" in DOCK
    and ".offset(y: L.safeBottom)" not in DOCK
    and "if rootTabBarVisible {\n"
        "                rootTabBar\n"
        "                    .padding(.leading, rootTabBarLeadingInset)\n"
        "                    .padding(.trailing, rootTabBarTrailingInset)\n"
        "                    .persistentSystemOverlays(\n"
        "                        tab == 0 ? .hidden : .automatic\n"
        "                    )\n"
        "                    .statusBarHidden(false)\n"
        "                    .zIndex(20)\n"
        "            }"
    in MAIN
    and ".background(rootTabBackdrop.ignoresSafeArea())\n"
        "        .ignoresSafeArea(edges: [.horizontal, .bottom])\n"
        "        .overlay(alignment: .top)" in MAIN
    and ".safeAreaInset(edge: .bottom, spacing: 0)" not in MAIN
    and ".clipShape(Capsule(style: .continuous))" not in DOCK
    and ".padding(.horizontal, 18)" not in DOCK,
    "the short glass capsule must own its bounds directly and sit above "
    "a clear safe-area gap without reserving a support tray",
)
require(
    "if rootTabBarVisible {\n"
    "                rootTabBar\n"
    "                    .padding(.leading, rootTabBarLeadingInset)\n"
    "                    .padding(.trailing, rootTabBarTrailingInset)\n"
    "                    .persistentSystemOverlays(\n"
    "                        tab == 0 ? .hidden : .automatic\n"
    "                    )\n"
    "                    .statusBarHidden(false)\n"
    "                    .zIndex(20)\n"
    "            }" in MAIN,
    "every page must use the same adaptive floating side inset while keeping "
    "the status bar and conversation home-indicator rule unchanged",
)
require(
    "python3 tools/verify-tab-apple-transparency.py" in WORKFLOW,
    "the Apple dock transparency regression must run in the iOS gate",
)

print("tab-apple-transparency: passed")
