#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(
    encoding="utf-8"
)
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(
    encoding="utf-8"
)
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(
    encoding="utf-8"
)
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(
            "root dark canvas parity verification failed: " + message
        )


require(
    "chatsIsDark\n            ? Color(hex: 0x101012)" in CHATS
    and "chatsIsDark\n            ? Color(hex: 0x101012)\n"
        "            : Color(uiColor: .systemGroupedBackground)" in CHATS,
    "the conversation page must remain the #101012 dark-canvas baseline",
)
require(
    "if let occasion = festivalOccasion {\n"
    "            return occasion.theme.canvas(dark: usesDarkContacts)\n"
    "        }\n"
    "        return usesDarkContacts ? Color(hex: 0x101012) : C.chatsRowBg" in CONTACTS
    and "if let occasion = festivalOccasion {\n"
    "            return occasion.theme.rowSurface(dark: usesDarkContacts)\n"
    "        }\n"
    "        return usesDarkContacts ? Color(hex: 0x101012) : C.chatsRowBg" in CONTACTS
    and "return usesDarkContacts ? Color(hex: 0x101012) : "
    "Color(hex: 0xEEF0F4)" in CONTACTS
    and ".background(contactsBackdrop.ignoresSafeArea())" in CONTACTS
    and "base: contactsCanvas" in CONTACTS,
    "Contacts canvas, rows, search and top mask must match #101012 "
    "outside festival skins",
)
require(
    "if let occasion = festivalOccasion {\n"
    "            return occasion.theme.canvas(dark: worldIsDark)\n"
    "        }\n"
    "        return worldIsDark\n"
    "            ? Color(hex: 0x101012)\n"
    "            : C.pageBg" in WORLD
    and "if proxy.size.width > proxy.size.height {\n"
    "                        landscapeWorldContent\n"
    "                    } else {\n"
    "                        portraitWorldContent\n"
    "                    }" in WORLD
    and ".background(worldBackdrop.ignoresSafeArea())" in WORLD
    and ".scrollContentBackground(.hidden)\n"
    "        .background(worldBackdrop.ignoresSafeArea())" in WORLD,
    "the active World tab must use #101012 for its portrait and 50/50 "
    "landscape canvases outside festival skins",
)
require(
    "private var worldCanvas: Color {\n"
    "        AppCanvas.isDark(appearance: app.appearance, scheme: scheme)\n"
    "            ? Color(hex: 0x101012)\n"
    "            : C.luminousCanvas\n"
    "    }" in DISCOVER
    and ".background(worldCanvas.ignoresSafeArea())" in DISCOVER
    and "base: worldCanvas" in DISCOVER,
    "the discover backing surface must match the World tab in dark mode",
)
require(
    "private var meCanvas: Color {\n"
    "        if let occasion = festivalOccasion {\n"
    "            return occasion.theme.canvas(dark: scheme == .dark)\n"
    "        }\n"
    "        return scheme == .dark\n"
    "            ? Color(hex: 0x101012)\n"
    "            : Color(hex: 0xF2F2F7)\n"
    "    }" in ME
    and "meCanvas" in ME
    and ".background {" in ME,
    "the Me page must use #101012 in dark mode outside festival skins while "
    "the light grouped page uses WhatsApp's #F2F2F7 canvas",
)
require(
    "python3 tools/verify-root-dark-canvas-parity.py" in WORKFLOW,
    "the root dark-canvas parity regression must stay in the iOS gate",
)

print("root-dark-canvas-parity: passed")
