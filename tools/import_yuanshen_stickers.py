#!/usr/bin/env python3
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import shutil

from PIL import Image, ImageOps


ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path.home() / "Desktop" / "yuanshen"
OUTPUT = ROOT / "server" / "public" / "emoji"
MEDIA_EXT = {".gif", ".png", ".jpg", ".jpeg", ".webp"}
MAX_SIDE = 720
MAX_GIF_BYTES = 5 * 1024 * 1024

Image.MAX_IMAGE_PIXELS = None

PACKS = [
    {
        "id": "gif-motion-all",
        "name": "GIF 动图 · 全部",
        "category": "gif-motion",
        "sources": ["Doro表情包", "mygo表情包", "mygo表情包/更新1", ""],
        "extensions": {".gif", ".webp"},
        "animated_only": True,
    },
    {
        "id": "doro-daily",
        "name": "Doro · 静态",
        "category": "character-memes",
        "sources": ["Doro表情包"],
        "extensions": {".png", ".jpg", ".jpeg", ".webp"},
        "static_only": True,
    },
    {
        "id": "mygo-daily",
        "name": "MyGO · 日常",
        "category": "character-memes",
        "sources": ["mygo表情包"],
        "extensions": {".png", ".jpg", ".jpeg", ".webp"},
        "static_only": True,
    },
    {
        "id": "mygo-update-01",
        "name": "MyGO · 更新集",
        "category": "character-memes",
        "sources": ["mygo表情包/更新1"],
        "extensions": {".png", ".jpg", ".jpeg", ".webp"},
        "static_only": True,
    },
    {
        "id": "yuanshen-stills",
        "name": "元神经典图集",
        "category": "classic-memes",
        "sources": [""],
        "extensions": {".png", ".jpg", ".jpeg", ".webp"},
        "static_only": True,
    },
]


def source_files(spec: dict) -> list[Path]:
    extensions = spec.get("extensions", MEDIA_EXT)
    found: list[Path] = []
    for relative in spec.get("sources", [spec.get("source", "")]):
        source = SOURCE / relative
        found.extend(
            path
            for path in source.glob("*")
            if path.is_file() and path.suffix.lower() in extensions
        )
    return sorted(set(found))


def normalized_frames(image: Image.Image) -> tuple[list[Image.Image], int]:
    frames: list[Image.Image] = []
    duration = int(image.info.get("duration", 80) or 80)
    for index in range(getattr(image, "n_frames", 1)):
        image.seek(index)
        frame = image.convert("RGBA")
        if max(frame.size) > MAX_SIDE:
            frame.thumbnail((MAX_SIDE, MAX_SIDE), Image.Resampling.LANCZOS)
        frames.append(frame.copy())
    return frames, max(40, duration)


def save_static(image: Image.Image, target: Path) -> None:
    frame = ImageOps.exif_transpose(image).convert("RGBA")
    if max(frame.size) > MAX_SIDE:
        frame.thumbnail((MAX_SIDE, MAX_SIDE), Image.Resampling.LANCZOS)
    if target.suffix.lower() in {".jpg", ".jpeg"} and not _has_alpha(frame):
        frame.convert("RGB").save(target, quality=90, optimize=True)
    else:
        frame.save(target, "PNG", optimize=True)


def save_animated(image: Image.Image, target: Path) -> None:
    frames, duration = normalized_frames(image)
    frames[0].save(
        target,
        "GIF",
        save_all=True,
        append_images=frames[1:],
        duration=duration,
        loop=0,
        disposal=2,
        optimize=True,
    )


def _has_alpha(image: Image.Image) -> bool:
    return image.mode in {"RGBA", "LA"} and image.getextrema()[-1][0] < 255


def choose_icon(items: list[dict]) -> str:
    animated = [item for item in items if item["animated"]]
    candidates = animated or items

    def score(item: dict) -> tuple[float, int, int]:
        width = max(1, int(item["width"]))
        height = max(1, int(item["height"]))
        aspect_penalty = abs(1 - width / height)
        return (
            aspect_penalty,
            -min(width, height),
            -int(item["animated"]),
        )

    return min(candidates, key=score)["file"]


def import_pack(spec: dict) -> dict:
    pack_dir = OUTPUT / spec["id"]
    if pack_dir.exists():
        shutil.rmtree(pack_dir)
    pack_dir.mkdir(parents=True)

    seen: set[str] = set()
    items: list[dict] = []
    for source in source_files(spec):
        raw = source.read_bytes()
        digest = hashlib.sha256(raw).hexdigest()
        if digest in seen:
            continue
        seen.add(digest)

        try:
            with Image.open(source) as image:
                frames = int(getattr(image, "n_frames", 1))
                is_animated = frames > 1
                if spec.get("animated_only") and not is_animated:
                    continue
                if spec.get("static_only") and is_animated:
                    continue
                output_ext = ".gif" if is_animated else (
                    ".jpg" if source.suffix.lower() in {".jpg", ".jpeg"}
                    and not _has_alpha(ImageOps.exif_transpose(image).convert("RGBA"))
                    else ".png"
                )
                filename = f"emoji-{len(items) + 1:03d}{output_ext}"
                target = pack_dir / filename

                if is_animated:
                    should_reencode = (
                        source.suffix.lower() == ".webp"
                        or max(image.size) > MAX_SIDE
                        or len(raw) > MAX_GIF_BYTES
                    )
                    if should_reencode:
                        save_animated(image, target)
                    else:
                        shutil.copy2(source, target)
                else:
                    save_static(image, target)

                with Image.open(target) as output:
                    width, height = output.size
                    animated = int(getattr(output, "n_frames", 1)) > 1
        except Exception as error:
            print(f"skip {source}: {error}")
            continue

        items.append(
            {
                "file": filename,
                "width": width,
                "height": height,
                "animated": animated,
                "source": str(source.relative_to(SOURCE)),
            }
        )

    if not items:
        raise RuntimeError(f"no usable files for {spec['id']}")

    icon = choose_icon(items)
    manifest = {
        "id": spec["id"],
        "name": spec["name"],
        "category": spec["category"],
        "count": len(items),
        "icon": icon,
        "items": items,
    }
    (pack_dir / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )

    pack_payload = {
        "categories": [
            {
                "id": spec["category"],
                "name": {
                    "gif-motion": "GIF 动图",
                    "character-memes": "角色表情",
                    "classic-memes": "经典表情",
                }[spec["category"]],
            }
        ],
        "packs": [
            {
                "id": spec["id"],
                "name": spec["name"],
                "category": spec["category"],
                "dir": f"/emoji/{spec['id']}",
                "icon": f"/emoji/{spec['id']}/{icon}",
                "files": [item["file"] for item in items],
            }
        ],
    }
    (pack_dir / "pack.json").write_text(
        json.dumps(pack_payload, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    return manifest


def main() -> None:
    if not SOURCE.is_dir():
        raise SystemExit(f"source folder not found: {SOURCE}")
    OUTPUT.mkdir(parents=True, exist_ok=True)
    stale = OUTPUT / "yuanshen-motion"
    if stale.exists():
        shutil.rmtree(stale)

    manifests = [import_pack(spec) for spec in PACKS]
    category_names = {
        "gif-motion": "GIF 动图",
        "character-memes": "角色表情",
        "classic-memes": "经典表情",
    }
    catalog = {
        "categories": [
            {"id": key, "name": value}
            for key, value in category_names.items()
        ],
        "packs": [
            {
                "id": spec["id"],
                "name": spec["name"],
                "category": spec["category"],
                "dir": f"/emoji/{spec['id']}",
                "icon": f"/emoji/{spec['id']}/{manifest['icon']}",
                "files": [item["file"] for item in manifest["items"]],
            }
            for spec, manifest in zip(PACKS, manifests, strict=True)
        ],
    }
    (OUTPUT / "packs.json").write_text(
        json.dumps(catalog, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )

    for manifest in manifests:
        print(
            f"{manifest['name']}: {manifest['count']} items"
        )
    print("excluded: S字母M表情包（成人向内容不进入公共商店）")


if __name__ == "__main__":
    main()
