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
    "NativeTabBar(selection: Binding(" in MAIN
    and "get: { tab }" in MAIN
    and "set: { selectTab($0) })" in MAIN,
    "the b2612071519 native tab bar must use the atomic mount-and-select path",
)
require(
    "if #available(iOS 26.0, *) {\n            NativeTabBar(selection: Binding("
    in MAIN
    and "} else {\n            SolidNativeTabBar(selection: Binding(" in MAIN
    and ".frame(height: NativeTabBar.standardHeight + L.safeBottom)" in MAIN
    and ".frame(height: SolidNativeTabBar.standardHeight + L.safeBottom)" in MAIN,
    "iOS 26 and newer must use the previous UIKit UITabBar Liquid Glass dock "
    "while earlier systems use the custom solid dock with per-button jelly",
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
    and "static let badge = UIColor.systemRed" in NATIVE
    and "frame(minWidth: 18, minHeight: 18)" in NATIVE
    and "let dotSize: CGFloat = index == 3 ? 7 : 8" in NATIVE
    and ".frame(width: dotSize, height: dotSize)" in NATIVE
    and "items[3].badgeValue = nil" in NATIVE
    and "func updateWorldDot(in bar: UITabBar, visible: Bool)" in NATIVE
    and "width: 7,\n                height: 7" in NATIVE
    and "items[4].badgeValue = meDot ? \"\" : nil" in NATIVE
    and "items.forEach { $0.badgeColor = NativeTabBarVisual.badge }" in NATIVE
    and "BrandTabBadgeView" not in NATIVE
    and "dotIndexes" not in NATIVE,
    "avatar and primary tab badges must use Apple system red while the World "
    "unread dot uses the smaller WeChat-sized 7pt dot",
)

print("tab-first-frame: passed")
