#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
TABBAR = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("Duo adaptation verification failed: " + message)


require(
    "@State private var viewportSize = CGSize(width: L.width, height: L.height)"
    in MAIN
    and "private struct MainViewportSizeKey: PreferenceKey" in MAIN
    and "private var isDuoFamily: Bool" in MAIN
    and "SIMULATOR_MODEL_IDENTIFIER" in MAIN
    and "XINGYAN_DEVICE_LAYOUT" in MAIN
    and ".contains(\"duo\")" in MAIN
    and "private var usesTrailingDock: Bool" in MAIN
    and "guard isDuoFamily else { return false }" in MAIN
    and "if width >= 700 {" in MAIN
    and "width >= 560, width > height * 1.04" in MAIN
    and "width >= 270" in MAIN
    and "width <= 304" in MAIN
    and "height / width >= 1.70" in MAIN,
    "the shell must derive inner and cover layouts from the live viewport",
)
require(
    "safeAreaInset(edge: .trailing, spacing: 0)" in MAIN
    and "axis: .trailing" in MAIN
    and ".frame(width: SolidNativeTabBar.railWidth)" in MAIN
    and "if usesTrailingDock {\n"
    "                tabPages.safeAreaInset" in MAIN
    and ".frame(maxWidth: .infinity, maxHeight: .infinity)" in MAIN
    and "C.pageBg.ignoresSafeArea()" in MAIN,
    "inner and cover displays must use one right rail without letterboxing",
)
require(
    "enum NativeTabDockAxis" in TABBAR
    and "case trailing" in TABBAR
    and "static let railWidth: CGFloat = 64" in TABBAR
    and "private var trailingDock: some View" in TABBAR
    and "ForEach(titles.indices, id: \\.self)" in TABBAR
    and "private func trailingTabButton" in TABBAR
    and "private func trailingTabLabel" in TABBAR
    and "NativeMediaGlassSurface(" in TABBAR
    and "NativeDockPressStyle()" in TABBAR
    and "matchedGeometryEffect(" in TABBAR,
    "the dock must reuse every tab action, badge and video preview in rail mode",
)
require(
    "private struct ChatViewportSizeKey: PreferenceKey" in CHAT
    and "private var chatUsesLandscapeLayout: Bool" in CHAT
    and "private var chatLandscapeSidebar: some View" in CHAT
    and "chatUsesLandscapeLayout ? chatLandscapeSidebarWidth : 0" in CHAT
    and "let collectionWidth = collection.bounds.width"
    in (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
        encoding="utf-8"
    ),
    "chat must preserve one state path while reflowing across fold and rotation",
)
require(
    "python3 tools/verify-duo-adaptation.py" in WORKFLOW,
    "Duo shell regression must stay in the iOS build gate",
)

print("duo-adaptation: passed")
