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
    and ".navigationTitle(headerState.title)" in STORE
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
    and "remotePayloads" not in CATALOG
    and "static let minimumCatalogVersion = 2" in CATALOG
    and "var isComplete: Bool" in CATALOG
    and "private func replace(with payload:" in CATALOG
    and "emoji/packs-v2.json" in CATALOG
    and "emoji/packs.json" not in CATALOG,
    "the store must use one complete versioned catalog with no runtime merge",
)
require(
    "final class StickerPackDownloader" in CATALOG
    and "let batchSize = 2" in CATALOG
    and "enum StickerAssetSource" in CATALOG
    and "API.mediaUploadBase + normalized" in CATALOG
    and "static func data(\n        for url: URL,\n        timeout: TimeInterval = 60" in CATALOG
    and "request.timeoutInterval = timeout" in CATALOG
    and "for attempt in 0..<2" in CATALOG
    and "StickerAssetSource.data(\n                                    for: url" in CATALOG
    and "StickerAssetSource.candidates(for: path)" in CATALOG
    and "UIImage(data: data)" not in CATALOG
    and "StickerDiskCache.shared.store(data, for: path)" in CATALOG
    and "return !failed && completed == paths.count" in CATALOG
    and "await downloader.download(pack: remote)" in STORE
    and "StickerLib.addRemote(pack.id)" in STORE
    and "downloader.progress[pack.id]" in STORE,
    "catalog packs must download every nonempty asset before installation "
    "with bounded concurrency, long-form media timeouts and per-file retries",
)

require(
    "private var allPacks: [StickerStorePack] {\n        catalog.packs.map" in STORE
    and "BuiltinPacks.all.map" not in STORE
    and "serverShop" not in STORE,
    "store discovery must render the versioned catalog as its only source",
)
require(
    ".navigationTitle(headerState.title)" in STORE
    and "case collecting" in STORE
    and "case connecting" in STORE
    and "case refreshing" in STORE
    and "case offline" in STORE
    and "case downloading" in STORE
    and "case downloaded" in STORE
    and "case failed" in STORE
    and 'Picker(Tr("分类")' not in STORE,
    "the large-title area must own live statuses instead of category selection",
)

print("sticker-store-native: passed")
