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
    and "private var worldToolbar: some View" in WORLD
    and "private func worldToolbarButton(" in WORLD
    and ".safeAreaInset(edge: .top, spacing: 0)" in WORLD
    and ".toolbar(.hidden, for: .navigationBar)" in WORLD
    and '.navigationTitle(Tr("世界"))' not in WORLD
    and ".toolbar {" not in WORLD
    and "private var portraitWorldList: some View {\n        List {" in WORLD
    and ".listStyle(.insetGrouped)" in WORLD
    and ".scrollContentBackground(.hidden)" in WORLD
    and 'worldListSectionHeader(Tr("内容与现场"))' in WORLD
    and 'worldListSectionHeader(Tr("发现"))' in WORLD
    and 'worldListSectionHeader(Tr("服务与工具"))' in WORLD
    and "private var landscapeWorldContent: some View" in WORLD
    and "StarWorldGroupSurface" in WORLD
    and "LazyVGrid(columns: landscapeWorldColumns" in WORLD
    and ".navigationDestination(for: StarWorldRoute.self)" in WORLD
    and ".navigationDestination(item: $route)" not in WORLD
    and "navigationPath.append(StarWorldRoute.search)" in WORLD
    and "NavigationStack(path: $navigationPath) {" in WORLD,
    "the world tab must use a native inset-grouped list in portrait and a "
    "kept two-pane adaptive grid in landscape",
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
    and 'Text(Tr("世界"))' in WORLD
    and ".font(pf(28, .bold))" in WORLD
    and 'Text(Tr("内容、工具与服务"))' in WORLD
    and "Image(systemName: symbol)" in WORLD
    and ".background(C.searchBg, in: Circle())" in WORLD
    and "qrcode.viewfinder" in WORLD
    and "magnifyingglass" in WORLD
    and "worldToolbarButton(\n"
        "                \"qrcode.viewfinder\","
    in WORLD
    and "worldToolbarButton(\n"
        "                \"magnifyingglass\","
    in WORLD
    and all(token not in WORLD for token in (
        "0xE26A2C",
        "0xD97706",
        ".orange",
        "Color.orange",
    )),
    "world must restore the previous custom toolbar lockup while keeping "
    "brand-green route accents and no orange",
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
    "UIBackgroundModes" in INFO,
    "the app must retain the navigation-capable background contract",
)
require(
    "python3 tools/verify-star-map.py" in WORKFLOW,
    "world regression must run in the iOS gate",
)

print("star-world: passed")
