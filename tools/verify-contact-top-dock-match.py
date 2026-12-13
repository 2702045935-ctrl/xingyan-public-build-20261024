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
    and "surface.opacity(scheme == .dark ? 0.50 : 0.36)" in DOCK,
    "the bottom dock must remain the shared native material source",
)
require(
    "NativeTabDockGlassSurface(surface: contactsTopFill)" in CONTACTS
    and "contactsTopFill\n                                .opacity(navScrolled > 0 ? 0 : 1)"
        in CONTACTS
    and ".opacity(navScrolled > 0 ? 1 : 0)" in CONTACTS
    and ".fill(C.hairline.opacity(0.72))" in CONTACTS
    and "NativeTopGlassMask(" not in CONTACTS[
        CONTACTS.index("contactsTopHeader\n"):
        CONTACTS.index("zIndex(1)", CONTACTS.index("contactsTopHeader\n"))
    ],
    "the contacts top mask must reuse the bottom dock material instead of "
    "an independent header tint",
)
require(
    "python3 tools/verify-contact-top-dock-match.py" in WORKFLOW,
    "contact top/dock material parity must stay in the iOS gate",
)

print("contact-top-dock-match: passed")
