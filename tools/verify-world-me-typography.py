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
    and "systemTextFont(17, .regular, relativeTo: .body)" in WORLD
    and "systemTextFont(\n                        15,\n"
        "                        .regular,\n"
        "                        relativeTo: .subheadline\n"
        "                    )" in WORLD
    and ".foregroundStyle(.secondary)" in WORLD,
    "world rows, previews and section headers must use the iMessage "
    "17/15/13 native type hierarchy",
)
require(
    "systemTextFont(13, .medium, relativeTo: .footnote)" in ME
    and "systemTextFont(17, .regular, relativeTo: .body)" in ME
    and "private var mePageHeader" in ME
    and "private var meProfileCard" in ME
    and ".textCase(.uppercase)" in ME
    and "relativeTo: .title2" in ME
    and "systemTextFont(34, .bold, relativeTo: .largeTitle)" in ME,
    "me rows and account text must keep the 17pt body hierarchy with a "
    "larger identity-card name and 34pt page title "
    "while WhatsApp-style section labels use restrained 13pt medium ink",
)
require(
    "python3 tools/verify-world-me-typography.py" in WORKFLOW,
    "world and me typography regression must run in the iOS gate",
)
require(
    ".toolbarBackground(" not in WORLD
    and ".toolbarBackground(" not in ME,
    "world and me must keep the previous native system navigation mask",
)

print("world-me-typography: passed")
