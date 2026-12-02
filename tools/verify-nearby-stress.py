#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONFIG = (ROOT / "Sources" / "StressTestConfiguration.swift").read_text(encoding="utf-8")
FIXTURE = (ROOT / "Sources" / "NearbyStressFixture.swift").read_text(encoding="utf-8")
PAGE = (ROOT / "Sources" / "NearbyPageView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("nearby stress verification failed: " + message)


require(
    'value("XINGYAN_NEARBY_STRESS")' in CONFIG
    and 'profileValue("nearby-")' in CONFIG
    and "enum NearbyStressFixture" in FIXTURE
    and "static let all: [NearbyPerson]" in FIXTURE
    and "StressAvatarFixture.path(index)" in FIXTURE,
    "nearby pressure data must be deterministic and fully local",
)
require(
    "private var stressMode: Bool { NearbyStressFixture.isActive }" in PAGE
    and "if stressMode {\n            _ = NearbyStressFixture.all" in PAGE
    and "virtualCount = NearbyStressFixture.visibleCount(" in PAGE
    and "people = NearbyStressFixture.people(gender: filter, maxKm: maxKm)" in PAGE
    and "if !stressMode && loc.denied" in PAGE
    and "if stressMode {\n            exposureOff = false\n            await reload(force: true)" in PAGE
    and "guard !stressMode else { return }" in PAGE,
    "the nearby page must bypass location and network only in stress mode",
)
require(
    "python3 tools/verify-nearby-stress.py" in WORKFLOW,
    "nearby pressure fixture must run in the iOS verification gate",
)

print("nearby-stress: passed")
