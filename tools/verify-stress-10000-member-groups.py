from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONFIG = (ROOT / "Sources" / "StressTestConfiguration.swift").read_text(
    encoding="utf-8"
)
FIXTURE = (ROOT / "Sources" / "MessageStressFixture.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("stress-10000-member-groups failed: " + message)


require(
    "private static let maxStressGroups = 5_000" in CONFIG
    and 'environment["XINGYAN_STRESS_GROUPS"]' in CONFIG,
    "the stress fixture must retain the requested 5000 groups instead of silently capping at 3000",
)
require(
    'environment["XINGYAN_STRESS_MEMBERS"]' in CONFIG
    and "min(10_000, raw)" in CONFIG,
    "each stress group must allow 10000 logical members",
)
require(
    "static let groupCount = StressTestConfiguration.messageGroupCount" in FIXTURE
    and "return (0..<groupCount).map { group in" in FIXTURE
    and "memberCount: memberIDs.count" in FIXTURE,
    "one fixture object per group must retain the full logical member count",
)
require(
    "static let members: [User] = (0..<StressTestConfiguration.memberCount).map" in FIXTURE,
    "the 10000 member identities must be shared rather than copied per group",
)

print("stress-10000-member-groups: passed")
