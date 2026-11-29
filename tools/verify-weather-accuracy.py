#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
WEATHER = (ROOT / "Sources" / "MallFloor.swift").read_text(encoding="utf-8")
LOCATION = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("weather accuracy verification failed: " + message)


require(
    "kCLLocationAccuracyNearestTenMeters" in LOCATION
    and "if !DDCity.shared.manual || lat == 0 || lon == 0" in WEATHER
    and "city: picked.isEmpty ? nil : picked" in WEATHER
    and "lat: lat == 0 ? nil : lat" in WEATHER
    and "lon: lon == 0 ? nil : lon" in WEATHER,
    "weather must keep precise coordinates and never fall back to a city-only request",
)
require(
    "const requestedCity =" in SERVER
    and "const city = requestedCity ||" in SERVER,
    "weather must distinguish an explicit city from the display fallback",
)
require(
    "if (!weather) return fail(res, 503, '天气暂时拿不到');" in SERVER,
    "weather failures must be surfaced instead of returning a fake payload",
)
require(
    "condition: 'partly', code: 2, isDay: true, temp: 18" not in SERVER,
    "weather must never return fake 18 C data",
)
require(
    "python3 tools/verify-weather-accuracy.py" in WORKFLOW,
    "weather coordinate and fallback regression must run in the iOS gate",
)

print("weather-accuracy: passed")
