#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(encoding="utf-8")
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("world and me typography verification failed: " + message)


require(
    "systemTextFont(13, .semibold, relativeTo: .footnote)" in WORLD
    and WORLD.count("systemTextFont(17, .regular, relativeTo: .body)") >= 2
    and WORLD.count("systemTextFont(13, .regular, relativeTo: .footnote)") >= 2
    and ".foregroundStyle(C.subLabel)" in WORLD,
    "world rows and section headers must use the shared Apple text hierarchy",
)
require(
    "systemTextFont(13, .semibold, relativeTo: .footnote)" in ME
    and "systemTextFont(17, .regular, relativeTo: .body)" in ME
    and ".nicknameStyle(.identity)" in ME
    and ".nicknameStyle(.profile)" in ME
    and ".multilineTextAlignment(.center)" in ME,
    "me rows, sections and identity text must use the same hierarchy as world",
)
require(
    "python3 tools/verify-world-me-typography.py" in WORKFLOW,
    "world and me typography regression must run in the iOS gate",
)
require(
    "scheme == .dark ? Color(hex: 0x151517) : Color.clear"
    in WORLD
    and "scheme == .dark ? Color(hex: 0x151517) : Color.clear"
    in ME
    and "scheme == .dark ? Visibility.visible : Visibility.automatic"
    in WORLD
    and "scheme == .dark ? Visibility.visible : Visibility.automatic"
    in ME,
    "world and me dark toolbars must stay #151517 while light toolbars "
    "keep the system mask",
)

print("world-me-typography: passed")
