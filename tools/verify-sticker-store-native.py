#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
STORE = (ROOT / "Sources" / "StickerStoreNative.swift").read_text(encoding="utf-8")
CATALOG = (ROOT / "Sources" / "StickerCatalog.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("native sticker store verification failed: " + message)


require(
    "struct StickerStore: View" in STORE
    and "NavigationStack {" in STORE
    and ".listStyle(.insetGrouped)" in STORE
    and '.navigationTitle(Tr("表情商店"))' in STORE
    and ".navigationBarTitleDisplayMode(.large)" in STORE
    and ".searchable(text: $keyword" in STORE
    and "ToolbarItemGroup(placement: .topBarTrailing)" in STORE
    and ".toolbar(.hidden, for: .navigationBar)" not in STORE,
    "sticker store and pack preview must use native navigation, search, toolbar and grouped lists",
)
require(
    STORE.count(".listStyle(.insetGrouped)") >= 2
    and ".navigationBarTitleDisplayMode(.inline)" in STORE
    and ".presentationDragIndicator(.visible)" in STORE
    and 'Button(Tr("完成"))' in STORE,
    "the pack preview must be an independent native navigation presentation",
)
require(
    not any(token in STORE for token in [
        "NavBar(",
        "CardGlassBox(",
        "PanelCard(",
        "PanelHeroCard(",
        "private var heroCard",
        "private func shopCard",
        "private var categoryChips",
    ]),
    "the legacy hand-drawn sticker store must not remain",
)
require(
    "ForEach(mineServer.singleList" in STORE
    and "confirmRemove = sticker" in STORE
    and "API.shared.removeSingleSticker(sticker)" in STORE
    and "optimistic.singles = mineServer.singleList.filter" in STORE
    and "mineServer = previous" in STORE
    and "await load()" in STORE,
    "captured stickers must remain deletable from the native store",
)
require(
    "python3 tools/verify-sticker-store-native.py" in WORKFLOW,
    "native sticker store regression must run in the iOS gate",
)
require(
    "StickerCatalog.shared.loadBundledIfNeeded()" not in STORE
    and "await StickerCatalog.shared.loadIfNeeded()" in STORE
    and "remotePayloads" in CATALOG,
    "the store must prefer one complete online catalog and use bundled packs only offline",
)
require(
    "final class StickerPackDownloader" in CATALOG
    and "let batchSize = 6" in CATALOG
    and "StickerDiskCache.shared.store(data, for: path)" in CATALOG
    and "await downloader.download(pack: remote)" in STORE
    and "StickerLib.addRemote(pack.id)" in STORE
    and "downloader.progress[pack.id]" in STORE,
    "catalog packs must download as complete cached packs before installation",
)

print("sticker-store-native: passed")
