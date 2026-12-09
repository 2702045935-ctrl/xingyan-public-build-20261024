#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(
    encoding="utf-8"
)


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

print("contact-card-crash: passed")
