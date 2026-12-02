#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("emoji category swipe verification failed: " + message)


require("TabView(selection: $tab)" in PANELS
        and ".tabViewStyle(.page(indexDisplayMode: .never))" in PANELS,
        "emoji pages must remain horizontally swipable")
require("ScrollViewReader { tabProxy in" in PANELS
        and "tabProxy.scrollTo(value, anchor: .center)" in PANELS
        and ".id(singleTabIndex)" in PANELS,
        "the category strip must follow the selected page and scroll horizontally")
require("StickerThumb(url: pack.icon, fillsFrame: true)" in PANELS
        and "StickerThumb(url: sticker, fillsFrame: true)" in PANELS
        and "contentMode: fillsFrame ? .scaleAspectFill : .scaleAspectFit" in PANELS,
        "category thumbnails and GIFs must fill one identical square slot")
require("final class VisibilityAwareAnimatedImageView: UIImageView" in PANELS
        and "UIScrollView.didScrollNotification" in PANELS
        and "stopAnimating()" in PANELS
        and "startAnimating()" in PANELS,
        "GIFs must pause as soon as they leave the visible category viewport")
require("max(52, (L.width - 48) / 5)" in PANELS
        and "min(64, max(52, (L.width - 48) / 5))" not in PANELS,
        "five sticker columns must fill the panel width without a bottom/right gap")

print("emoji-category-swipe: passed")
