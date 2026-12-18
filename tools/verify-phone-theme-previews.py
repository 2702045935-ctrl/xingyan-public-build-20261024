#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PRIVACY = (ROOT / "Sources" / "PrivacyView.swift").read_text(encoding="utf-8")
THEMES = (ROOT / "Sources" / "ChatThemes.swift").read_text(encoding="utf-8")
WALLPAPER = (ROOT / "Sources" / "ChatBackgroundSheet.swift").read_text(encoding="utf-8")
WEATHER = (ROOT / "Sources" / "PlatformAcademy.swift").read_text(encoding="utf-8")
MALL_SKY = (ROOT / "Sources" / "MallFloor.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("phone preview verification failed: " + message)


require(
    ".frame(width: 112, height: 216)" in PRIVACY
    and "AngularGradient(" in PRIVACY
    and "RoundedRectangle(cornerRadius: 24.8, style: .continuous)" in PRIVACY
    and "Color(hex: 0xB7B9BD)" in PRIVACY
    and "Color.white.opacity(0.24)" in PRIVACY
    and "Color(hex: 0x2B3550)" in PRIVACY,
    "appearance choices must use a compact portrait phone with titanium and glass detail",
)
require(
    "private struct ChatThemeHeroCard" in THEMES
    and ".listStyle(.insetGrouped)" in THEMES
    and "private struct ChatThemeMiniature" in THEMES
    and ".frame(width: 68, height: 92)" in THEMES,
    "each theme row must include a miniature phone preview",
)
require(
    ".frame(width: 184, height: 304)" in WALLPAPER
    and "wallpaperArtwork(path: path, effect: effect)" in WALLPAPER
    and 'previewBubble(Tr("你好"), mine: false)' in WALLPAPER
    and 'previewBubble(Tr("好"), mine: true)' in WALLPAPER
    and 'Text(Tr("输入消息"))' in WALLPAPER
    and "battery.75" not in WALLPAPER,
    "the wallpaper picker must use one restrained live chat preview without "
    "a decorative phone bezel or fake status bar",
)
require(
    "hourlyForecast" in WEATHER and "dailyForecast" in WEATHER,
    "the bundled weather system must include hourly and daily forecasts",
)
require(
    "RoundedRectangle(cornerRadius: 18, style: .continuous)" in WEATHER
    and "RoundedRectangle(cornerRadius: 16, style: .continuous)" in WEATHER
    and ".fill(C.floatingSurface)" in WEATHER
    and ".fill(C.controlSurface)" in WEATHER,
    "weather must use the previous lightweight flat card surfaces",
)
require(
    "minimumInterval: lightweight ? 1.0 / 8.0 : 1.0 / 12.0" in MALL_SKY
    and "Canvas(opaque: false, rendersAsynchronously: true)" in MALL_SKY
    and "1.0 / 20.0" not in MALL_SKY
    and "legacySkyGradient" in MALL_SKY
    and "legacyClouds" in MALL_SKY
    and "legacyRain" in MALL_SKY
    and "legacySnow" in MALL_SKY
    and "paused: paused" in MALL_SKY,
    "weather must use the bounded asynchronous lightweight sky renderer",
)
require(
    "WeatherScreenRainGlassOverlay(" not in WEATHER
    and "WeatherRainImpactOverlay(" not in WEATHER
    and ".weatherRainImpacts(" not in WEATHER
    and ".symbolRenderingMode(.hierarchical)" in WEATHER,
    "weather must not attach independent rain canvases to every card",
)

print("phone-theme-previews: passed")
