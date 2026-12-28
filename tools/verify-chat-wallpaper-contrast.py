#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat wallpaper contrast verification failed: " + message)


require(
    "private var currentWallpaperLuminance: Double?" in CHAT
    and "private var wallpaperContrastUsesLightInk: Bool?" in CHAT
    and "private var wallpaperTopContrastUsesLightInk: Bool?" in CHAT
    and "private var wallpaperBottomContrastUsesLightInk: Bool?" in CHAT
    and "case .blackBlur:\n            return true" in CHAT
    and "case .whiteBlur:\n            return false" in CHAT
    and 'if path == "solid:white" || path == "solid:black" {\n'
        "            return scheme == .dark\n"
        "        }" in CHAT
    and "return Self.prefersLightInk(for: luminance)" in CHAT
    and "backgroundTopLuminance" in CHAT
    and "backgroundBottomLuminance" in CHAT
    and "private var senderNameUsesLightInk: Bool {\n"
        "        wallpaperContrastUsesLightInk ?? (scheme == .dark)\n"
        "    }" in CHAT
    and "private var composerUsesLightInk: Bool {\n"
        "        wallpaperBottomContrastUsesLightInk ?? (scheme == .dark)\n"
        "    }" in CHAT
    and "private var topBarUsesLightInk: Bool {\n"
        "        wallpaperTopContrastUsesLightInk ?? (scheme == .dark)\n"
        "    }" in CHAT,
    "wallpaper changes must drive separate top, body and bottom semantic ink "
    "decisions from the sampled wallpaper tone",
)
require(
    "case .auto, .original:\n                wallpaperReadabilityVeil" in CHAT
    and "let original = resolvedBackgroundEffect == .original" in CHAT
    and "let midpoint = max(" in CHAT
    and "let darkVeil = original" in CHAT
    and "let lightVeil = original" in CHAT
    and "lightInk ? 0.055 + 0.085 * midpoint : 0" in CHAT
    and "lightInk ? 0 : 0.045 + 0.075 * midpoint" in CHAT,
    "original wallpapers need a tone-aware static contrast floor without "
    "turning the canvas into a solid block or adding edge masks",
)
require(
    "adaptiveTopGlyphShadow" not in CHAT
    and "adaptiveTopOutline" not in CHAT
    and "titleOutline: nil" in CHAT
    and 'nameLabel.layer.shadowColor = nil' in CELL
    and "nameLabel.layer.shadowOpacity = 0" in CELL
    and "nameLabel.layer.shadowRadius = 0" in CELL
    and "nameLabel.layer.shadowOffset = .zero" in CELL
    and "model.usesLightSystemInk = senderNameUsesLightInk" in CHAT
    and "timeMaterialView.effect = (hidden || clearGlass || reduced)" in CELL
    and "UIBlurEffect(style: dark" in CELL,
    "wallpaper text must use adaptive semantic ink and system material, never "
    "an outline, stroke or shadow-based contrast patch",
)
require(
    "python3 tools/verify-chat-wallpaper-contrast.py" in WORKFLOW,
    "wallpaper contrast regression must run in the iOS gate",
)

print("chat-wallpaper-contrast: passed")
