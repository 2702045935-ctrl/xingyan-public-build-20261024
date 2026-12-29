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
        "            .frame(height: Self.standardHeight)\n"
        "            .clipShape(dockShape)\n"
        "            .overlay {\n"
        "                dockShape.strokeBorder(\n"
        "                    dockRim,\n"
        "                    lineWidth: XDesign.Stroke.hairline\n"
        "                )\n"
        "            }" in DOCK
    and ".fill(.ultraThinMaterial)" in DOCK
    and "let tintOpacity: Double = scheme == .dark ? 0.28 : 0.08" in DOCK
    and ".fill(surface.opacity(tintOpacity))" in DOCK,
    "the bottom dock must remain the shared native material source",
)
require(
    "NativeTopGlassMask(" in CONTACTS
    and "active: contactsTopScrolled > 0" in CONTACTS
    and "base: contactsCanvas" in CONTACTS
    and "messagesStyle: true" in CONTACTS
    and "baseFrosted: true" in CONTACTS
    and "matchesBaseSurface: !usesDarkContacts" in CONTACTS
    and "NativeScrollEdgeElementBridge(" in CONTACTS
    and "navScrolled" not in CONTACTS
    and "NativeTabDockGlassSurface(surface: contactsTopFill)" not in CONTACTS,
    "the contacts header must share the native frosted scroll mask while "
    "remaining on the contacts canvas",
)
require(
    "python3 tools/verify-contact-top-dock-match.py" in WORKFLOW,
    "contact top/dock material parity must stay in the iOS gate",
)

print("contact-top-dock-match: passed")
