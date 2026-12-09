#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group picker stress verification failed: " + message)


require(
    "XINGYAN_GROUP_PICKER_STRESS" in PROFILE
    and "groupPickerStressApplied" in PROFILE
    and "picked = Set(app.contacts.prefix(count).map(\\.id))" in PROFILE
    and "private var selectedContacts: [User]" in PROFILE
    and "private var selectedPeopleStrip: some View" in PROFILE
    and "GroupCreationAvatar(users: selectedContacts" in PROFILE,
    "a local-only group picker fixture must preselect large invite sets",
)

print("group-picker-stress: passed")
