#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
STORE = (ROOT / "Sources" / "StickerStore.swift").read_text(encoding="utf-8")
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
    "sticker store must use native navigation, search, toolbar and grouped list",
)
require(
    "ForEach(mineServer.singleList" in STORE
    and "confirmRemove = sticker" in STORE
    and "API.shared.removeSingleSticker(s)" in STORE
    and "optimistic.singles = mineServer.singleList.filter" in STORE
    and "mineServer = previous" in STORE
    and "await load()" in STORE,
    "captured stickers must remain deletable from the native store",
)
require(
    "python3 tools/verify-sticker-store-native.py" in WORKFLOW,
    "native sticker store regression must run in the iOS gate",
)

print("sticker-store-native: passed")
