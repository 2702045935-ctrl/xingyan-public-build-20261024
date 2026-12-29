#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Sources"
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def read(name: str) -> str:
    return (SOURCE / name).read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("design-system verification failed: " + message)


design = read("XDesign.swift")
orbit = read("OrbitTheme.swift")
tab = read("NativeTabBar.swift")
plus = read("NativePlusPanel.swift")
sheet = read("BottomSheetSystem.swift")
camera = read("NativeCameraView.swift")
sidebar = read("AccountSidebarView.swift")
me = read("MeView.swift")
discover = read("DiscoverView.swift")
core = read("Core.swift")
main = read("MainTab.swift")

require(
    "enum XDesign" in design
    and "static let xxs: CGFloat = 4" in design
    and "static let xl: CGFloat = 24" in design
    and "static let row: CGFloat = 8" in design
    and "static let card: CGFloat = 12" in design
    and "static let media: CGFloat = 18" in design
    and "static let sheet: CGFloat = 20" in design
    and "static let minimum: CGFloat = 44" in design
    and "static let press = 0.075" in design
    and "static let release = 0.20" in design
    and "static let control = 0.18" in design
    and "static let page = 0.28" in design
    and "static let conversationRow: CGFloat = 74" in design
    and "static let contactRow: CGFloat = 56" in design,
    "shared spacing, radius, hit, motion and row tokens must stay centralized",
)
require(
    "cornerRadius: XDesign.Radius.card" in orbit
    and "lineWidth: XDesign.Stroke.hairline" in orbit
    and "XDesign.font(.sectionTitle)" in orbit
    and "XDesign.font(.caption)" in orbit,
    "Orbit cards and section typography must consume the shared tokens",
)
require(
    "static let dockCompactInset: CGFloat = 18" in design
    and "static let dockRegularInset: CGFloat = 22" in design
    and "static let dockLargeInset: CGFloat = 24" in design
    and "static let dockWideInset: CGFloat = 26" in design
    and "static func dockInset(for referenceWidth: CGFloat)" in design
    and "static let dockSafeAreaGap: CGFloat = 12" in design
    and "static let dockCornerRadius: CGFloat = 25" in design,
    "the floating glass dock must consume shared side, safe-area and radius tokens",
)
require(
    "XDesign.uiFont(.tab)" in tab
    and "private enum NativeTabGlyph" in tab
    and "25-unit optical grid" in tab
    and "private enum Spec" in tab
    and "static let stroke: CGFloat = 1.7" in tab
    and "static let fineStroke: CGFloat = 1.45" in tab
    and "static let node: CGFloat = 2.0" in tab
    and "static let selectedRingStroke: CGFloat = 1.35" in tab
    and "frontBody.fill()" in tab
    and "backBody.fill()" in tab
    and "frontBody.lineWidth = 2.35" in tab
    and "radius: 10.15" in tab
    and "UIGraphicsImageRenderer(" in tab
    and "format.preferredRange = .extended" in tab
    and "let side = L.tabIcon" in tab
    and "static let standardHeight: CGFloat = 49" in tab
    and "NativeTabBar.standardHeight + L.safeBottom" in main
    and "rootTabBar\n"
        "                    .padding(.leading, rootTabBarLeadingInset)\n"
        "                    .padding(.trailing, rootTabBarTrailingInset)\n"
        "                    .persistentSystemOverlays(\n"
        "                        tab == 0 ? .hidden : .automatic\n"
        "                    )\n"
        "                    .statusBarHidden(false)\n"
        "                    .zIndex(20)" in main
    and "XDesign.Layout.dockInset(for: L.referenceWidth)" in main
    and "XDesign.Layout.dockSafeAreaGap" in main
    and ".ignoresSafeArea(edges: [.horizontal, .bottom])" in main
    and "context.scaleBy(" in tab
    and "NativeTabDockGlassSurface" in tab
    and "cornerRadius: XDesign.Layout.dockCornerRadius" in tab
    and "lineWidth: XDesign.Stroke.hairline" in tab
    and "XDesign.Layout.plusTile" in plus
    and "XDesign.Space.xs" in plus
    and "icon.frame = CGRect(" in plus
    and "UISelectionFeedbackGenerator" in plus
    and "UIViewPropertyAnimator.runningPropertyAnimator(" in plus,
    "tab and plus-panel shells must consume the shared tokens",
)
require(
    "XDesign.Radius.sheet" in sheet
    and "XDesign.Layout.pageInset" in sheet
    and "XDesign.font(.pageTitle)" in sheet
    and "XDesign.font(.body)" in sheet
    and "XDesign.font(.meta)" in sheet
    and "XDesign.Motion.control" in sheet,
    "system menus must share the sheet radius, type and motion language",
)
require(
    "XDesign.Hit.minimum" in camera
    and "XDesign.Motion.control" in camera
    and ".spring" not in camera
    and "XDesign.Motion.control" in sidebar,
    "camera and drawer controls must share hit targets and motion timing",
)
require(
    "XDesign.Radius.sheet" in me
    and "XDesign.Radius.card" in me
    and "XDesign.Radius.sheet" in discover,
    "identity cards and main-page panels must share the global sheet/card ladder",
)
require(
    "frame(height: XDesign.Stroke.hairline)" in core
    and ".easeOut(duration: XDesign.Motion.control)" in main,
    "global hairlines and navigation chrome must share the system tokens",
)
require(
    "python3 tools/verify-design-system.py" in WORKFLOW,
    "the design-system regression must run in the iOS gate",
)

print("design-system: passed")
