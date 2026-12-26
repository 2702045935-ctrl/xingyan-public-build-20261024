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
    and "get: { tab }" in MAIN
    and "set: { selectTab($0) })" in MAIN,
    "the restored b2612160826 dock must use the atomic mount-and-select path",
)
require(
    ".safeAreaInset(edge: .bottom, spacing: 0)" in MAIN
    and ".frame(height: SolidNativeTabBar.standardHeight + L.safeBottom)" in MAIN
    and ".ignoresSafeArea(edges: rootTabBarVisible ? [] : .bottom)" in MAIN,
    "the restored December 16 dock must use the fixed solid glass surface "
    "inside the bottom safe-area inset",
)
require(
    MAIN.count("selectTab(") >= 5
    and "\n                tab = 0" not in MAIN
    and "if v { tab = 0;" not in MAIN,
    "programmatic tab changes must not bypass the atomic mount path",
)
require(
    "static let badge = ChatNotificationVisual.ui" in NATIVE
    and "Capsule().fill(Color(uiColor: NativeTabBarVisual.badge))" in NATIVE
    and "UnreadBadgeText.value(badge)" in NATIVE
    and "Circle()\n                .fill(Color(uiColor: NativeTabBarVisual.badge))" in NATIVE
    and "frame(width: 7, height: 7)" in NATIVE
    and "BrandTabBadgeView" not in NATIVE
    and "dotIndexes" not in NATIVE,
    "restored dock badges must use the shared notification red and compact dot",
)

print("tab-first-frame: passed")
