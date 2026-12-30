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
    and "let batchSize = 4" in CATALOG
    and "enum StickerAssetSource" in CATALOG
    and "API.mediaUploadBase + normalized" in CATALOG
    and "static func data(\n        for url: URL,\n        timeout: TimeInterval = 60" in CATALOG
    and "request.timeoutInterval = timeout" in CATALOG
    and "static func fetchValidated(" in CATALOG
    and "for attempt in 0..<safeAttempts" in CATALOG
    and "attempts: Int = 4" in CATALOG
    and "StickerAssetSource\n                            .fetchValidated(path: path)" in CATALOG
    and "StickerAssetSource.candidates(for: path)" in CATALOG
    and "Task.detached(priority: .userInitiated)" in CATALOG
    and "enum StickerAssetValidator" in CATALOG
    and "CGImageSourceCreateWithData(" in CATALOG
    and "CGImageSourceCreateImageAtIndex(" in CATALOG
    and "com.compuserve.gif" in CATALOG
    and "StickerDiskCache.shared.remove(for: path)" in CATALOG
    and "StickerAssetValidator.isValidImageData(" in CATALOG
    and "UIImage(data: data)" not in CATALOG
    and "StickerDiskCache.shared.store(data, for: path)" in CATALOG
    and "return !failed && completed == paths.count" in CATALOG
    and "await downloader.download(pack: remote)" in STORE
    and "StickerLib.addRemote(pack.id)" in STORE
    and "downloader.progress[pack.id]" in STORE,
    "catalog packs must validate cached and downloaded image containers before "
    "installation, discard corrupt cache entries and retry real GIF assets "
    "with bounded concurrency and long-form media timeouts",
)

require(
    "private var allPacks: [StickerStorePack] {\n        catalog.packs.map" in STORE
    and "BuiltinPacks.all.map" not in STORE
    and "serverShop" not in STORE,
    "store discovery must render the versioned catalog as its only source",
)
require(
    "@State private var importingMemoji = false" in STORE
    and 'Tr("导入系统拟我表情")' in STORE
    and 'Tr("在系统“信息”里长按拟我表情 → 复制，再回到这里点一次。")'
    in STORE
    and "UIPasteboard.general.image" in STORE
    and "private func importSystemMemoji()" in STORE
    and "private func uploadTransparentStickerPNG(" in STORE
    and 'req.setValue("image/png", forHTTPHeaderField: "Content-Type")'
    in STORE
    and 'req.setValue("1", forHTTPHeaderField: "x-chris-compressed")'
    in STORE
    and "private func stickerPNGData(_ image: UIImage) -> Data?" in STORE
    and "format.opaque = false" in STORE
    and "API.shared.addSingleSticker(url)" in STORE,
    "system Memoji access must stay inside Apple's public clipboard boundary: "
    "import the user's copied transparent sticker through the native PNG "
    "upload path instead of reading private system Memoji assets",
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
