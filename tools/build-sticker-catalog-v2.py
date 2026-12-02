#!/usr/bin/env python3
"""Build one versioned sticker catalog containing new and legacy packs."""

from __future__ import annotations

import json
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
EMOJI = ROOT / "server" / "public" / "emoji"
LEGACY = EMOJI / "packs.json"
OUTPUT = EMOJI / "packs-v2.json"
VERSION = 2

NEW_CATEGORIES = [
    {"id": "gif-motion", "name": "GIF 动图"},
    {"id": "character-memes", "name": "角色表情"},
    {"id": "classic-memes", "name": "经典表情"},
]

NEW_PACKS = [
    {
        "id": "gif-motion-all",
        "name": "GIF 动图 · 全部",
        "category": "gif-motion",
        "icon": "/emoji/covers/gif-motion-all.png",
    },
    {
        "id": "doro-daily",
        "name": "Doro · 静态",
        "category": "character-memes",
        "icon": "/emoji/covers/doro-daily.png",
    },
    {
        "id": "mygo-daily",
        "name": "MyGO · 日常",
        "category": "character-memes",
        "icon": "/emoji/covers/mygo-daily.png",
    },
    {
        "id": "mygo-update-01",
        "name": "MyGO · 更新集",
        "category": "character-memes",
        "icon": "/emoji/covers/mygo-update-01.png",
    },
    {
        "id": "yuanshen-stills",
        "name": "元神经典图集",
        "category": "classic-memes",
        "icon": "/emoji/covers/yuanshen-stills.png",
    },
]


def normalized_old_pack(raw: dict) -> dict:
    pack = dict(raw)
    pack["dir"] = "/" + str(pack["dir"]).lstrip("/")
    pack["icon"] = "/" + str(pack["icon"]).lstrip("/")
    pack["files"] = [str(name) for name in pack.get("files", [])]
    return pack


def new_pack(spec: dict) -> dict:
    folder = EMOJI / spec["id"]
    source = json.loads((folder / "pack.json").read_text(encoding="utf-8"))
    pack = source["packs"][0]
    assert pack["id"] == spec["id"]
    files = [str(name) for name in pack.get("files", [])]
    for name in files:
        assert (folder / name).is_file(), f"missing new sticker: {folder / name}"
        assert (folder / name).stat().st_size > 0
    return {
        "id": spec["id"],
        "name": spec["name"],
        "category": spec["category"],
        "dir": f"/emoji/{spec['id']}",
        "icon": spec["icon"],
        "files": files,
    }


def build_payload() -> dict:
    legacy = json.loads(LEGACY.read_text(encoding="utf-8"))
    legacy_categories = list(legacy.get("categories") or [])
    legacy_packs = [normalized_old_pack(pack) for pack in legacy.get("packs") or []]

    assert len(legacy_categories) == 10, "retired live catalog coverage changed"
    assert len(legacy_packs) == 22, "retired live pack coverage changed"
    assert all(pack["files"] for pack in legacy_packs)

    categories = NEW_CATEGORIES + legacy_categories
    packs = [new_pack(spec) for spec in NEW_PACKS] + legacy_packs

    category_ids = {category["id"] for category in categories}
    pack_ids = {pack["id"] for pack in packs}
    assert len(category_ids) == len(categories), "duplicate sticker category"
    assert len(pack_ids) == len(packs), "duplicate sticker pack"
    assert all(pack["category"] in category_ids for pack in packs)
    assert sum(len(pack["files"]) for pack in packs[:5]) == 471

    payload = {
        "version": VERSION,
        "categories": categories,
        "packs": packs,
    }
    return payload


def render(payload: dict) -> str:
    return json.dumps(payload, ensure_ascii=False, indent=2) + "\n"


def main() -> None:
    payload = build_payload()
    output = render(payload)
    if sys.argv[1:] == ["--check"]:
        if not OUTPUT.is_file() or OUTPUT.read_text(encoding="utf-8") != output:
            raise SystemExit("packs-v2.json is stale; run this tool without --check")
    elif sys.argv[1:]:
        raise SystemExit("usage: build-sticker-catalog-v2.py [--check]")
    else:
        OUTPUT.write_text(output, encoding="utf-8")

    print(
        f"sticker-catalog-v2: {len(payload['categories'])} categories, "
        f"{len(payload['packs'])} packs, "
        f"{sum(len(pack['files']) for pack in payload['packs'])} files"
    )


if __name__ == "__main__":
    main()
