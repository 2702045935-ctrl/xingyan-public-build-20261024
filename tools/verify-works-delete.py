#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MISC = (ROOT / "Sources" / "MiscPages.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
EN = (ROOT / "Sources" / "L10nEnglishSupplement.swift").read_text(encoding="utf-8")
RU = (ROOT / "Sources" / "L10nRussian.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
WORKS = MISC.split("struct WorksView: View", 1)[1].split(
    "private struct FeedWorkThumbnail", 1
)[0]
GRID = WORKS.split("LazyVGrid(columns: cols", 1)[1].split(
    ".padding(.horizontal, Metrics.gridInset)", 1
)[0]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("works delete verification failed: " + message)


require(
    "@State private var selectedWorkIds: Set<String> = []" in WORKS
    and "@State private var isManagingWorks = false" in WORKS
    and "@State private var deletingWorks = false" in WORKS
    and "@State private var showDeleteConfirmation = false" in WORKS
    and "private var manageableWorks: [FeedItem]" in WORKS,
    "works management must use explicit selection and deletion state",
)
require(
    "private var topControls" in WORKS
    and ".padding(.top, L.safeTop + 8)" in WORKS
    and ".frame(width: 44, height: 44)" in WORKS
    and 'Tr("取消")' in WORKS
    and 'Tr("管理作品")' in WORKS
    and 'Tr("更换背景")' in WORKS
    and 'Tr("编辑主页")' in WORKS
    and "NativeMediaGlassSurface(" in WORKS,
    "works controls must stay in one safe-area toolbar with native glass",
)
require(
    "tileMenu" not in WORKS
    and "pendingDelete" not in WORKS
    and "deletingId" not in WORKS
    and ".contextMenu" not in GRID
    and "Menu {" not in GRID
    and "ellipsis" not in GRID,
    "browse grid tiles must not carry floating menus or delete controls",
)
require(
    "private func workTile(_ work: FeedItem)" in WORKS
    and "workSelectionBadge(isSelected:" in WORKS
    and "private func toggleWorkSelection(_ work: FeedItem)" in WORKS
    and "SystemHaptics.selection()" in WORKS
    and "isWorkSelected(work) ? .isSelected : []" in WORKS,
    "management mode must select works on the cover with native feedback",
)
require(
    ".confirmationDialog(\n            Tr(\"删除所选作品？\")" in WORKS
    and "deleteSelectedWorks()" in WORKS
    and "API.shared.feedDelete(work.id)" in WORKS
    and "works.removeAll { removedIds.contains($0.id) }" in WORKS
    and "likedWorks.removeAll { removedIds.contains($0.id) }" in WORKS
    and "SystemHaptics.success()" in WORKS
    and "SystemHaptics.error()" in WORKS
    and 'app.show(Tr("作品已删除"))' in WORKS
    and 'app.show(Tr("作品删除失败，请重试"))' in WORKS
    and "API.shared.feedSocial(" in WORKS,
    "deleting works must confirm, call the server, remove local state and refresh social counts",
)
require(
    ".safeAreaInset(edge: .bottom, spacing: 0) {\n            tabs" in WORKS
    and ".padding(.bottom, max(8, L.safeBottom + 6))" in WORKS
    and ".background(Color.clear)" in WORKS
    and "cornerRadius: 28" in WORKS,
    "the works bottom controls must stay as one floating Liquid Glass capsule "
    "while preserving selection and deletion entry points",
)
require(
    "func feedDelete(_ id: String) async -> Bool" in API
    and "return true" in API[API.index("func feedDelete"):API.index("func feedDelete") + 500]
    and "return false" in API[API.index("func feedDelete"):API.index("func feedDelete") + 500],
    "work deletion must expose real success and failure to the UI",
)
for key in [
    "管理作品",
    "更换背景",
    "删除作品",
    "删除所选作品？",
    "作品已删除",
    "作品删除失败，请重试",
]:
    require(
        f'"{key}":' in EN and f'"{key}":' in RU,
        f"work control translation missing for {key}",
    )
require(
    "python3 tools/verify-works-delete.py" in WORKFLOW,
    "works control and deletion gate must run in the iOS workflow",
)

print("works-delete: passed")
