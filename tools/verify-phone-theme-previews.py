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
    "struct ChatThemeHeroCard" in THEMES
    and ".listStyle(.insetGrouped)" in THEMES
    and "struct ChatThemeMiniature" in THEMES
    and ".frame(width: 58, height: 82)" in THEMES,
    "each theme row must include a miniature phone preview",
)
require(
    ".frame(width: 214, height: 408)" in WALLPAPER,
    "the chat wallpaper picker must preview the full phone screen",
)
require(
    'Text("9:41")' in WALLPAPER and "battery.75" in WALLPAPER,
    "the wallpaper phone preview must include a native status bar",
)
require(
    "hourlyForecast" in WEATHER and "dailyForecast" in WEATHER,
    "the bundled weather system must include hourly and daily forecasts",
)
require(
    "private struct WeatherGlassSurface" in WEATHER
    and "NativeMediaGlassSurface(" in WEATHER
    and "WeatherGlassSurface(radius: 18)" in WEATHER
    and "WeatherGlassSurface(radius: 16)" in WEATHER
    and "interactive: false" in WEATHER,
    "weather cards and controls must preserve the sky through native glass",
)
require(
    "private struct WeatherSkySun" in MALL_SKY
    and "private struct WeatherCloudBank" in MALL_SKY
    and "MeshGradient(" in MALL_SKY
    and "private struct WeatherDeepStarField" in MALL_SKY
    and "var count = 520" in MALL_SKY
    and "for index in 0..<count" in MALL_SKY
    and "for layer in 0..<3" in MALL_SKY
    and "for index in 0..<180" in MALL_SKY,
    "weather must keep native gradients, physical sun, cloud depth, snow, and layered rain",
)
require(
    "private struct WeatherScreenRainGlassOverlay" in WEATHER
    and "private struct WeatherRainImpactOverlay" in WEATHER
    and ".symbolRenderingMode(.multicolor)" in WEATHER,
    "weather must use native symbols and rain on the screen glass without losing card impacts",
)

print("phone-theme-previews: passed")
