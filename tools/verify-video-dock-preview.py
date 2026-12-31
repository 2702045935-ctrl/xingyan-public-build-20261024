#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("video dock preview verification failed: " + message)


require(
    "private struct DockVideoPeekCard: View" in MAIN
    and "private struct DockVideoPeekPlayer: UIViewRepresentable" in MAIN
    and "private final class DockVideoPeekLayerView: UIView" in MAIN
    and "AVPlayerLooper(" in MAIN
    and "queue.isMuted = true" in MAIN
    and "static func dismantleUIView(" in MAIN
    and "queue?.removeAllItems()" in MAIN
    and "item.mine != true" in MAIN,
    "the video dock peek must play one muted non-self trending clip "
    "and release its player when hidden",
)
require(
    TAB.count("onVideoPreview: ((Bool) -> Void)? = nil") >= 2
    and "TabBarTouchLayer(" in TAB
    and "minimumPressDuration: 0.42" in TAB
    and "dockPress" in TAB
    and "onLongPressBegan" in TAB
    and "dockLongPressBegan" in TAB
    and "handleDockLongPressBegan" in TAB
    and "handleDockLongPressEnded" in TAB
    and TAB.count("onVideoPreview?(true)") >= 2
    and TAB.count("onVideoPreview?(false)") >= 2
    and "selection = index" in TAB
    and "return NativeTabGlyph.image(\n"
        "            index: index,\n"
        "            selected: selected,\n"
        "            dark: scheme == .dark\n"
        "        ) ?? UIImage()" in TAB,
    "the video glyph must stay native on both dock runtimes while long press "
    "shows and hides the preview",
)
require(
    MAIN.count("onVideoPreview: handleVideoDockPreview") >= 1
    and "dockVideoPreviewVisible = true" in MAIN
    and "dockVideoPreviewVisible = false" in MAIN
    and "API.shared.feed(tab: \"recommend\")" in MAIN,
    "the main tab host must own one feed preview and close it on release",
)
require(
    "python3 tools/verify-video-dock-preview.py" in WORKFLOW,
    "the video dock preview regression must run in the iOS gate",
)

print("video-dock-preview: passed")
