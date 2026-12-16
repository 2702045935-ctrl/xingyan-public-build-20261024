#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
DOCK = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("contact top/dock mask verification failed: " + message)


require(
    "struct NativeTabDockGlassSurface: View" in DOCK
    and "private var dockBackground: some View {\n"
        "        NativeTabDockGlassSurface(surface: surface)\n"
        "    }" in DOCK
    and "Rectangle()\n                    .fill(.ultraThinMaterial)" in DOCK
    and "surface.opacity(scheme == .dark ? 0.16 : 0.08)" in DOCK,
    "the bottom dock must remain the shared native material source",
)
require(
    "NativeTopGlassMask(" in CONTACTS
    and "active: navScrolled > 0" in CONTACTS
    and "base: contactsCanvas" in CONTACTS
    and "baseFrosted: usesDarkContacts" in CONTACTS
    and "matchesBaseSurface: true" in CONTACTS
    and "NativeTabDockGlassSurface(surface: contactsTopFill)" not in CONTACTS,
    "the contacts top mask must retain the December 15 same-base hierarchy "
    "without flattening the title/search layer",
)
require(
    "python3 tools/verify-contact-top-dock-match.py" in WORKFLOW,
    "contact top/dock material parity must stay in the iOS gate",
)

print("contact-top-dock-match: passed")
