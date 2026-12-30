#!/usr/bin/env python3
import plistlib
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(encoding="utf-8")
MAIN_TAB = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
INFO = plistlib.loads((ROOT / "Info.plist").read_bytes())


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("star world verification failed: " + message)


for retired in (
    "StarWorld3D.swift",
    "StarWorldLoadingOverlay.swift",
    "StarWorldPlazaScene.swift",
    "StarWorldUSDZScene.swift",
):
    require(
        not (ROOT / "Sources" / retired).exists(),
        f"retired world implementation must be deleted: {retired}",
    )

require(
    "struct StarWorldSystemView: View" in WORLD
    and "private enum StarWorldRoute" in WORLD
    and '.navigationTitle(Tr("世界"))' in WORLD
    and ".navigationBarTitleDisplayMode(.large)" in WORLD
    and ".toolbar {" in WORLD
    and ".toolbar(.hidden, for: .navigationBar)" not in WORLD
    and "private var portraitWorldList: some View {\n        List {" in WORLD
    and ".listStyle(.insetGrouped)" in WORLD
    and ".scrollContentBackground(.hidden)" in WORLD
    and 'worldListSectionHeader(Tr("内容与现场"))' in WORLD
    and 'worldListSectionHeader(Tr("发现"))' in WORLD
    and 'worldListSectionHeader(Tr("服务与工具"))' in WORLD
    and "portraitWorldContent\n            .background(C.pageBg)" in WORLD
    and "if isLandscapeViewport {" not in WORLD
    and ".navigationDestination(for: StarWorldRoute.self)" in WORLD
    and ".navigationDestination(item: $route)" not in WORLD
    and "NavigationLink(value: StarWorldRoute.search)" in WORLD
    and "NavigationStack(path: $navigationPath) {" in WORLD,
    "the world tab must keep the same native inset-grouped list hierarchy "
    "in portrait and landscape without switching to a custom dashboard",
)
require(
    all(marker not in WORLD for marker in (
        "SceneKit",
        "SCNView",
        "广场",
        "房间",
        "3D",
        "StarWorldLoadingOverlay",
    )),
    "the new world page must not retain plaza, room, SceneKit or loading-scene code",
)
require(
    ".tint(OrbitTheme.jadeDeep)" in WORLD
    and "Image(systemName: \"qrcode.viewfinder\")\n                            .foregroundStyle(OrbitTheme.jadeDeep)"
    in WORLD
    and "Image(systemName: \"magnifyingglass\")\n                            .foregroundStyle(OrbitTheme.jadeDeep)"
    in WORLD
    and all(token not in WORLD for token in (
        "0xE26A2C",
        "0xD97706",
        ".orange",
        "Color.orange",
    )),
    "world toolbar and entry accents must use the fixed brand green without orange",
)
require(
    "if mountedTabs.contains(index)" in MAIN_TAB
    and "StarWorldSystemView(embedded: true, active: tab == 3)" in MAIN_TAB
    and "StarWorldExperienceView" not in MAIN_TAB
    and ".statusBarHidden(false)\n        .environment(\\.surfaceMotionActive" in MAIN_TAB
    and MAIN_TAB.count(".statusBarHidden(false)") >= 2,
    "the world tab must mount the new system page with visible system status bars",
)
require(
    "private var latestMomentPreviews: [String]" in WORLD
    and "if item == .moments, !latestMomentPreviews.isEmpty" in WORLD
    and "momentPreviewCluster(latestMomentPreviews)" in WORLD
    and "private func momentPreviewCluster(" in WORLD
    and "private func momentPreviewTile(" in WORLD
    and ".frame(width: 72, height: 44, alignment: .trailing)" in WORLD
    and "mode: .fill,\n            maxSide: 240" in WORLD
    and ".strokeBorder(\n                Color.white.opacity(0.28)" in WORLD
    and "for image in moment.images ?? [] where !image.isEmpty" in WORLD
    and "remotePreview[.moments]" in WORLD,
    "the world page Life Circle row must restore a restrained three-photo "
    "triptych preview from recent moments with a remote preview fallback",
)
require(
    "private var currentMomentPreviewImage: String" in WORLD
    and "private func openMomentPhotoPreview(startIndex: Int = 0)" in WORLD
    and "momentPreviewPager: PhotoPager.Item?" in WORLD
    and "PhotoPager(\n                    paths: item.paths" in WORLD
    and "arrow.up.left.and.arrow.down.right" in WORLD
    and "openMomentPhotoPreview(startIndex: 0)" in WORLD,
    "the World Life Circle main image and preview triptych must open real "
    "photos in the native pager with a restrained preview control",
)
require(
    "UIBackgroundModes" in INFO,
    "the app must retain the navigation-capable background contract",
)
require(
    "python3 tools/verify-star-map.py" in WORKFLOW,
    "world regression must run in the iOS gate",
)

print("star-world: passed")
