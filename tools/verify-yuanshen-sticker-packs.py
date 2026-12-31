#!/usr/bin/env python3
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
EMOJI = ROOT / "server" / "public" / "emoji"
CATALOG = EMOJI / "packs-v2.json"
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CATALOG_SWIFT = (ROOT / "Sources" / "StickerCatalog.swift").read_text(
    encoding="utf-8"
)
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
API_SWIFT = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("yuanshen sticker verification failed: " + message)


payload = json.loads(CATALOG.read_text(encoding="utf-8"))
packs = payload.get("packs") or []
pack_ids = {pack["id"] for pack in packs}
new_ids = {
    "gif-motion-all",
    "doro-daily",
    "mygo-daily",
    "mygo-update-01",
    "yuanshen-stills",
}
legacy_ids = {
    "wx-1",
    "ap1-1",
    "ap2-1",
    "ap3-1",
    "ap3-2",
    "ap4-1",
    "ap5-1",
    "ap6-1",
    "ap7-1",
    "ap7-2",
    "ap8-1",
    "ap8-2",
    "ap8-3",
    "ap8-4",
    "ap8-5",
    "ap8-6",
    "ap8-7",
    "ap8-8",
    "ap8-9",
    "ap8-10",
    "ap9-1",
    "ap9-2",
}
require(payload.get("version") == 2, "catalog must use schema version 2")
require(len(payload.get("categories") or []) == 13, "catalog category count changed")
require(len(packs) == 27, "catalog must contain five new and 22 legacy packs")
require(new_ids <= pack_ids and legacy_ids <= pack_ids, "new or legacy packs are missing")
require(
    [pack["id"] for pack in packs].count("gif-motion-all") == 1,
    "GIFs must be isolated in their own store pack",
)
require(
    not any((EMOJI / "s-letters-m").exists() for _ in [0]),
    "adult-only source pack must not be published",
)

all_files: list[Path] = []
aspects: set[float] = set()
dimensions: set[tuple[int, int]] = set()
new_packs = [pack for pack in packs if pack["id"] in new_ids]
for pack in packs:
    files = pack.get("files") or []
    require(bool(files), f'{pack.get("id")} must not be empty')
    icon = str(pack.get("icon") or "")
    require(
        str(pack.get("dir") or "").startswith("/emoji/")
        and icon.startswith("/emoji/"),
        f'{pack["id"]} paths must be absolute emoji paths',
    )
    require(
        all(name.rsplit(".", 1)[-1].lower() in {"gif", "png", "jpg", "jpeg"}
            for name in files),
        f'{pack["id"]} contains an unsupported asset',
    )

for pack in new_packs:
    files = pack.get("files") or []
    icon = str(pack.get("icon") or "")
    require(
        icon.startswith("/emoji/covers/") and (EMOJI / icon.removeprefix("/emoji/")).is_file(),
        f'{pack["id"]} must use a bundled lightweight cover',
    )
    folder = EMOJI / pack["dir"].removeprefix("/emoji/")
    manifest = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
    require(manifest["count"] == len(files), f'{pack["id"]} count mismatch')
    for item in manifest["items"]:
        width = int(item["width"])
        height = int(item["height"])
        require(width > 1 and height > 1, f'{pack["id"]} has invalid dimensions')
        aspects.add(round(width / height, 3))
        dimensions.add((width, height))
    for name in files:
        target = folder / name
        require(target.is_file(), f"missing sticker: {target}")
        require(target.stat().st_size > 0, f"empty sticker: {target}")
        require(
            target.suffix.lower() in {".gif", ".png", ".jpg", ".jpeg"},
            f"unsupported sticker format: {target}",
        )
        all_files.append(target)

require(
    len(all_files) >= 471
    and len(all_files) == sum(len(pack.get("files") or []) for pack in new_packs),
    "the published sticker inventory must remain complete and non-empty",
)
require(
    len(aspects) >= 20 and len(dimensions) >= 40,
    "stickers must keep a meaningful range of native aspect ratios and sizes",
)
require(
    "static func stickerSize(_ size: CGSize) -> CGSize" in CHAT
    and "let longest: CGFloat = 112" in CHAT
    and "let shortest = max(48, longest" in CHAT
    and "private var isSticker: Bool" in CHAT
    and 'path.hasPrefix("/emoji/") || path.contains("/emj")' in CHAT
    and "private var stickerLook: Bool { isSticker || smallSticker }" in CHAT
    and "ImageBubble.stickerSize(" in CHAT
    and "mode: stickerLook ? .fit : .fill" in CHAT,
    "incoming sticker kinds must render as stickers and retain aspect-derived size",
)
for pack in new_packs:
    manifest = json.loads(
        (
            EMOJI
            / pack["dir"].removeprefix("/emoji/")
            / "manifest.json"
        ).read_text(encoding="utf-8")
    )
    animated_count = sum(1 for item in manifest["items"] if item["animated"])
    if pack["id"] == "gif-motion-all":
        require(
            animated_count == len(manifest["items"])
            and all(item["file"].endswith(".gif") for item in manifest["items"]),
            "the GIF pack must contain only real animated GIF files",
        )
    else:
        require(
            animated_count == 0,
            "static packs must not mix GIF animations into still-image packs",
        )
require(
    'url.lowercased().hasSuffix(".gif")' in PANELS
    and "AnimatedStickerView(\n                        image: image," in PANELS
    and "StickerThumb(url: value, fillsFrame: false)" in PANELS
    and "private static func squareGifFrame(_ image: CGImage) -> UIImage" in PANELS
    and "let side: CGFloat = 128" in PANELS
    and "format.opaque = false" in PANELS,
    "animated GIFs must be centered on one transparent square canvas",
)
require(
    "final class StickerDiskCache" in PANELS
    and "StickerDiskCache.shared.data(for: url)" in PANELS
    and "StickerDiskCache.shared.store(data, for: url)" in PANELS
    and "StickerDiskCache.shared.remove(for: url)" in PANELS
    and "200 * 1024 * 1024" in PANELS
    and "160 * 1024 * 1024" in PANELS,
    "lazy sticker assets must have a bounded local disk cache",
)
require(
    "enum StickerAssetSource" in CATALOG_SWIFT
    and 'normalized.hasPrefix("/emoji/")' in CATALOG_SWIFT
    and "API.mediaUploadBase + normalized" in CATALOG_SWIFT
    and "StickerAssetSource.candidates(for: path)" in CATALOG_SWIFT
    and "let candidates = StickerAssetSource.candidates(for: url)" in PANELS
    and "for candidate in candidates" in PANELS
    and "guard let u = API.shared.assetURL(url)" not in PANELS,
    "catalog emoji assets must use the direct media origin before the public "
    "ingress so installed pack contents never disappear",
)
require(
    "ProgressView()" in PANELS
    and "for attempt in 0..<2" in PANELS
    and "AppLog.error(\n                            \"表情加载\"" in PANELS
    and 'Image(systemName: "photo.badge.exclamationmark")' in PANELS,
    "sticker thumbnails must retry and never fail into an unexplained blank cell",
)
require(
    "private actor StickerDecodeGate" in PANELS
    and "private let limit = 2" in PANELS
    and "nonisolated static func decodeAsync" in PANELS
    and "await StickerImageCache.decodeAsync(" in PANELS
    and "Task.detached(priority: .utility" in PANELS,
    "GIF decoding and disk reads must stay off the main thread and be bounded",
)
require(
    "repeating: GridItem(.flexible(), spacing: 10),\n        count: 4" in PANELS
    and "private var stickerCellSide: CGFloat" in PANELS
    and "LazyVGrid(columns: stickerCols, spacing: 10)" in PANELS
    and "private func stickerTile(_ value: String)" in PANELS
    and "frame(width: stickerCellSide - 10" in PANELS
    and ".frame(width: stickerCellSide, height: stickerCellHeight)" in PANELS
    and "contentMode: fillsFrame ? .scaleAspectFill : .scaleAspectFit" in PANELS
    and "StickerThumb(url: value, fillsFrame: false)" in PANELS
    and "private var activePanelPage: some View" in PANELS
    and "TabView(selection: $tab)" not in PANELS,
    "image and GIF stickers must use one active four-column iMessage square-slot page",
)
require(
    "private func tabChrome<Content: View>" in PANELS
    and "private let panelTabWidth: CGFloat = 46" in PANELS
    and "private let panelTabHeight: CGFloat = 42" in PANELS
    and "HStack(spacing: 2)" in PANELS
    and "HStack(spacing: 4)" in PANELS
    and "RoundedRectangle(cornerRadius: 13, style: .continuous)" in PANELS
    and ".frame(height: 48)" in PANELS
    and ".fill(C.hairline.opacity(0.32))" in PANELS,
    "the whole emoji panel must share one iMessage segmented tab rail, "
    "grid, bottom bar and half-sheet rhythm",
)
require(
    'Bundle.main.url(forResource: "packs-v2"' in CATALOG_SWIFT
    and 'subdirectory: "emoji"' in CATALOG_SWIFT
    and "func loadBundledIfNeeded()" in CATALOG_SWIFT
    and "static let minimumCatalogVersion = 2" in CATALOG_SWIFT
    and "var isComplete: Bool" in CATALOG_SWIFT
    and "replace(with: payload)" in CATALOG_SWIFT
    and 'API.shared.assetURL("emoji/packs-v2.json")' in CATALOG_SWIFT
    and "emoji/packs.json" not in CATALOG_SWIFT
    and "remotePayloads" not in CATALOG_SWIFT
    and "let fileName = ns.lastPathComponent as NSString" in API_SWIFT
    and "forResource: fileName.deletingPathExtension" in API_SWIFT
    and "subdirectory: ns.deletingLastPathComponent" in API_SWIFT
    and 'cp server/public/emoji/packs-v2.json "$APP/emoji/packs-v2.json"' in WORKFLOW
    and 'cp -R server/public/emoji/covers "$APP/emoji/covers"' in WORKFLOW
    and 'cp server/public/emoji/packs.json "$APP/emoji/packs.json"' not in WORKFLOW
    and 'nova-courier "$APP/emoji/nova-courier"' not in WORKFLOW,
    "the app must bundle one complete versioned catalog and lightweight covers only",
)
require(
    "python3 tools/verify-yuanshen-sticker-packs.py" in WORKFLOW,
    "desktop sticker import must run in the iOS verification gate",
)

print("yuanshen-stickers: passed")
