#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
CONFIG = (ROOT / "Sources" / "StressTestConfiguration.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group picker stress verification failed: " + message)


require(
    "StressTestConfiguration.groupPickerCount" in PROFILE
    and "XINGYAN_GROUP_PICKER_STRESS" in CONFIG
    and "allPressure ? 10_000 : 0" in CONFIG
    and "groupPickerStressApplied" in PROFILE
    and "let selected = Array(pickerContacts.prefix(count))" in PROFILE
    and "picked = Set(selected.map(\\.id))" in PROFILE
    and "private var selectedContacts: [User]" in PROFILE
    and "private var selectedPeopleStrip: some View" in PROFILE
    and "GroupCreationAvatar(users: selectedContacts" in PROFILE
    and "private enum GroupPickerStressFixture" in PROFILE
    and "Alexandria Montgomery-Wellington" in PROFILE
    and "عبد الرحمن محمد الطويل" in PROFILE
    and "Екатерина Александровна Соколова" in PROFILE
    and "selectedContacts.prefix(24)" in PROFILE
    and "selectedContacts.count - visible.count" in PROFILE,
    "the group picker fixture must exercise mixed names and a bounded selected strip",
)
require(
    "struct GroupCreateView: View" in PROFILE
    and PROFILE.split("struct GroupCreateView: View", 1)[1].split(
        "struct ServiceView", 1
    )[0].count("private var pageCanvas: Color { C.pageBg }") == 1
    and "Color.dyn(0xFFFFFF, 0x000000)" not in PROFILE.split(
        "struct GroupCreateView: View", 1
    )[1].split("struct ServiceView", 1)[0],
    "the group picker must use the shared 191919 dark canvas instead "
    "of a separate pure-black sheet",
)
require(
    "private var pageChrome: Color { Color.dyn(0xF2F2F7, 0x151517) }"
    in PROFILE.split("struct GroupCreateView: View", 1)[1].split(
        "struct ServiceView", 1
    )[0],
    "the create-group top chrome must use the requested 151517 dark surface",
)
require(
    "private var displayedContactSections: [GroupPickerContactSection] = []" in PROFILE
    and "private var selectedContactCache: [User] = []" in PROFILE
    and "private var groupDirectoryBuilding = true" in PROFILE
    and "private func rebuildGroupDirectory()" in PROFILE
    and "Task.detached(priority: .userInitiated)" in PROFILE
    and "private func toggle(_ user: User)" in PROFILE
    and 'Text(Tr("正在整理联系人…"))' in PROFILE
    and "pickerContacts.filter { picked.contains" not in PROFILE[
        PROFILE.index("struct GroupCreateView"):
        PROFILE.index("struct ServiceView",
                       PROFILE.index("struct GroupCreateView"))
    ],
    "group selection must update a small cache instead of sorting the full "
    "contact directory on every checkmark",
)

print("group-picker-stress: passed")
