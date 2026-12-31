#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("tab first-frame verification failed: " + message)


require(
    "private func selectTab(_ next: Int)" in MAIN
    and "mountedTabs.insert(next)" in MAIN
    and "guard tab != next else { return }" in MAIN
    and "withTransaction(transaction)" in MAIN
    and "transaction.disablesAnimations = true" in MAIN,
    "the destination tab must be mounted before selection is published",
)
require(
    "SolidNativeTabBar(selection: Binding(" in MAIN
    and "NativeTabBar(selection: Binding(" in MAIN
    and "get: { tab }" in MAIN
    and "set: { selectTab($0) })" in MAIN
    and "if #available(iOS 26.0, *) {\n            NativeTabBar(selection: Binding("
    in MAIN,
    "the native iOS 26 dock and fallback dock must share the atomic "
    "mount-and-select path",
)
require(
    "SolidNativeTabBar(selection: Binding(" in MAIN
    and ".frame(height: SolidNativeTabBar.standardHeight)" in MAIN
    and ".frame(height: NativeTabBar.standardHeight)" in MAIN
    and ".padding(.bottom, rootTabBarBottomGap)" in MAIN
    and "NativeUltraThinFrostedSurface(" in NATIVE
    and "NativeTabDockGlassSurface(surface: surface)" in NATIVE,
    "iOS 26 must use the native 49pt UIGlassEffect UITabBar while the "
    "fallback keeps the identical short capsule dimensions and bottom gap",
)
require(
    MAIN.count("selectTab(") >= 5
    and "\n                tab = 0" not in MAIN
    and "if v { tab = 0;" not in MAIN,
    "programmatic tab changes must not bypass the atomic mount path",
)
require(
    "private struct SystemTabDotBadge: View" in MAIN
    and "ChatNotificationVisual.color" in MAIN
    and "if i == 3 && meDot {\n                                SystemTabDotBadge()" in MAIN
    and "static let badge = ChatNotificationVisual.ui" in NATIVE
    and "frame(minWidth: 18, minHeight: 18)" in NATIVE
    and "let dotSize = ChatBadgeMetrics.dot" in NATIVE
    and ".frame(width: dotSize, height: dotSize)" in NATIVE
    and "ChatBadgeMetrics.iconBadgeOffsetX" in NATIVE
    and "ChatBadgeMetrics.iconBadgeOffsetY" in NATIVE
    and "items[3].badgeValue = nil" in NATIVE
    and "func updateWorldDot(in bar: UITabBar, visible: Bool)" in NATIVE
    and "width: ChatBadgeMetrics.dot,\n                height: ChatBadgeMetrics.dot" in NATIVE
    and "items[4].badgeValue = meDot ? \"\" : nil" in NATIVE
    and "items.forEach { $0.badgeColor = NativeTabBarVisual.badge }" in NATIVE
    and "BrandTabBadgeView" not in NATIVE
    and "dotIndexes" not in NATIVE,
    "avatar, primary tab and World badges must share the same flat iMessage "
    "system-blue capsule, dot geometry and top-right icon anchor",
)

print("tab-first-frame: passed")
