#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
STRESS = (ROOT / "Sources" / "StressTestConfiguration.swift").read_text(
    encoding="utf-8"
)
FIXTURE = (ROOT / "Sources" / "ContactStressFixture.swift").read_text(
    encoding="utf-8"
)
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("contacts 5000 verification failed: " + message)


require(
    'value("XINGYAN_CONTACT_STRESS")' in STRESS
    and 'profileValue("contacts-")' in STRESS
    and "static let count = StressTestConfiguration.contactCount" in FIXTURE
    and "static let retainedLimit = min(count, 5_000)" in FIXTURE
    and "(0..<retainedLimit).map" in FIXTURE
    and "(0..<count).map" not in FIXTURE,
    "the app must expose a local 5000-contact stress fixture",
)
require(
    "contacts = ContactStressFixture.contacts" in APP
    and "guard !ContactStressFixture.isActive else { return }" in APP,
    "stress contacts must not be replaced by a server refresh",
)
require(
    "let next: CGFloat = y > 8 ? 1 : 0" in CONTACTS
    and "let next = y > 8 ? y : 0" not in CONTACTS,
    "contact scrolling must notify SwiftUI only when crossing the top-chrome edge",
)
require(
    "avatar: StressAvatarFixture.path(index)" in FIXTURE
    and "base + \"#stress-avatar-\\(index)\"" in (
        ROOT / "Sources" / "StressAvatarFixture.swift"
    ).read_text(encoding="utf-8"),
    "large-contact stress must exercise unique avatar decode and cache keys",
)
require(
    "private struct ContactTopAmbientImage" in CONTACTS
    and "RemoteImage(" in CONTACTS
    and ".blur(radius: 28)" in CONTACTS
    and ".opacity(dark ? 0.15 : 0.10)" in CONTACTS
    and "ContactAmbientPreferenceKey.self" in CONTACTS
    and "geo.frame(in: .global).minY" in CONTACTS
    and "ContactStressFixture.contact(at: index)" in CONTACTS
    and "ContactTopAmbientImage(\n                                    path: ambientAvatarPath" in CONTACTS,
    "the contacts mask must derive a restrained ambient layer from the "
    "avatar currently passing the top edge",
)
require(
    "private var sections: [ContactSection] {\n        directory.sections\n    }"
    in CONTACTS
    and "directory.usersByID[id]" in CONTACTS
    and "ContactDirectorySnapshot.build(" in CONTACTS
    and "Task.detached(priority: .userInitiated)" in CONTACTS
    and "initial(for: user.name, cache: &initialCache)" in CONTACTS,
    "10k-contact rendering must build one directory snapshot off the main thread",
)

print("contacts-5000: passed")
