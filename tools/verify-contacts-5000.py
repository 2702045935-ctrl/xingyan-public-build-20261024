#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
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
    "private func updateContactsScrollMask" not in CONTACTS
    and "navScrolled" not in CONTACTS
    and "NativeTopScrollObserver(\n                                    onChange: { y in"
    in CONTACTS
    and "active: contactsTopScrolled > 0" in CONTACTS
    and "NativeTopScrollRegistry.shared.contacts = scroll" in CONTACTS,
    "contacts must keep a stable header state while sharing the frosted "
    "scroll mask",
)
require(
    "avatar: StressAvatarFixture.path(index)" in FIXTURE
    and "base + \"#stress-avatar-\\(index)\"" in (
        ROOT / "Sources" / "StressAvatarFixture.swift"
    ).read_text(encoding="utf-8"),
    "large-contact stress must exercise unique avatar decode and cache keys",
)
require(
    "struct AvatarAmbientCornerGlow: View" in CORE
    and "final class AvatarAmbientColorCache" in CORE
    and "enum AvatarAmbientColorSampler" in CORE
    and 'CIFilter(name: "CIAreaAverage")' in CORE
    and "center: UnitPoint(x: 0.34, y: 0.38)" in CORE
    and "width: min(168, geo.size.width * 0.38)" in CORE
    and "height: min(120, geo.size.height * 0.86)" in CORE
    and "onLoaded: { image in" in CORE
    and ".animation(.easeInOut(duration: 0.36), value: tint)" in CORE
    and "if path.isEmpty {\n            tint = nil" in CORE
    and "enum AvatarAmbientColorWarmup" in CORE
    and "AvatarAmbientCornerGlow(" not in CONTACTS
    and "ContactAmbientPreferenceKey" not in CONTACTS
    and "ContactAmbientSample" not in CONTACTS
    and "ambientAvatarPath" not in CONTACTS
    and "AvatarAmbientColorWarmup.prepare(" not in CONTACTS,
    "the contacts mask must stay on the clean base surface without avatar "
    "colour sampling or corner glow",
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
