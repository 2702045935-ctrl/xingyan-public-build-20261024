#!/usr/bin/env python3
import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
EMOJI = ROOT / "server" / "public" / "emoji"
CATALOG = EMOJI / "packs.json"
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CATALOG_SWIFT = (ROOT / "Sources" / "StickerCatalog.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("yuanshen sticker verification failed: " + message)


payload = json.loads(CATALOG.read_text(encoding="utf-8"))
packs = payload.get("packs") or []
require(len(packs) == 5, "five curated public packs are required")
require(
    not any((EMOJI / "s-letters-m").exists() for _ in [0]),
    "adult-only source pack must not be published",
)

all_files: list[Path] = []
aspects: set[float] = set()
dimensions: set[tuple[int, int]] = set()
for pack in packs:
    files = pack.get("files") or []
    require(bool(files), f'{pack.get("id")} must not be empty')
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

require(len(all_files) == 473, "curated sticker inventory changed unexpectedly")
require(
    len(aspects) >= 20 and len(dimensions) >= 40,
    "stickers must keep a meaningful range of native aspect ratios and sizes",
)
require(
    "static func stickerSize(_ size: CGSize) -> CGSize" in CHAT
    and "let longest: CGFloat = 112" in CHAT
    and "let shortest = max(48, longest" in CHAT
    and "? ImageBubble.stickerSize(" in CHAT
    and "stickerLook ? .fit : .fill" in CHAT,
    "chat stickers must retain their own aspect-derived size",
)
require(
    'Bundle.main.url(forResource: "packs"' in CATALOG_SWIFT
    and 'subdirectory: "emoji"' in CATALOG_SWIFT
    and 'cp -R server/public/emoji/* "$APP/emoji/"' in WORKFLOW,
    "imported packs must load and send from the app bundle without the server",
)
require(
    "python3 tools/verify-yuanshen-sticker-packs.py" in WORKFLOW,
    "desktop sticker import must run in the iOS verification gate",
)

print("yuanshen-stickers: passed")
