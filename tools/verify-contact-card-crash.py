#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(
    encoding="utf-8"
)
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("contact card crash verification failed: " + message)


load_start = CONTACTS.index("private func load() async")
load_end = CONTACTS.index("private func loadFriendMeta()", load_start)
load = CONTACTS[load_start:load_end]

require(
    "async let" not in load
    and "try? await API.shared.user(id: user.id)" in load
    and "await loadFriendMeta()" in load
    and "try? await API.shared.moments(" in load
    and load.index("API.shared.user") < load.index("loadFriendMeta")
    < load.index("API.shared.moments"),
    "contact cards must avoid async-let teardown and load cached-first serially",
)
require(
    "struct TapAvatarCard: ViewModifier" in CORE
    and "@State private var routingChat = false" in CORE
    and "guard !routingChat else { return }" in CORE
    and "pendingChat = chat\n                                        cardUser = nil" in CORE
    and "app.presentChatAfterCardDismissal(chat)" in CORE
    and "@State private var nextChat: Chat?" not in CORE
    and "get: { nextChat != nil }" not in CORE,
    "contact-card messaging must dismiss once, lock the route, then hand "
    "off to the root chat presenter after the cover has fully closed",
)
require(
    "private var pendingChatAfterCoverDismissal: Chat?" in APP
    and "func presentChatAfterCardDismissal(_ chat: Chat)" in APP
    and "func openChatCoverDidDismiss()" in APP
    and "pendingChatAfterCoverDismissal = chat\n            openChat = nil" in APP
    and "onDismiss: { app.openChatCoverDidDismiss() }" in MAIN,
    "root chat presentation must reserve the target chat and resume it "
    "from the cover dismissal state instead of racing another cover",
)
contact_open = CONTACTS[
    CONTACTS.index("private func openChat(then after"):
    CONTACTS.index("private var tagText", CONTACTS.index("private func openChat(then after"))
]
profile_open = PROFILE[
    PROFILE.index("private func openChat(_ user: User)"):
    PROFILE.index("private func load() async", PROFILE.index("private func openChat(_ user: User)"))
]
require(
    "app.chats.first(where:" in contact_open
    and "app.prepareChatForImmediatePresentation(existing)" in contact_open
    and contact_open.index("app.prepareChatForImmediatePresentation(existing)")
        < contact_open.index("API.shared.openDirect")
    and "app.chats.first(where:" in profile_open
    and "app.prepareChatForImmediatePresentation(existing)" in profile_open
    and profile_open.index("app.prepareChatForImmediatePresentation(existing)")
        < profile_open.index("API.shared.openDirect"),
    "existing direct chats must open from the local conversation cache before "
    "any network openDirect request",
)

print("contact-card-crash: passed")
