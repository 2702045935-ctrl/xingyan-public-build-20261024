from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONFIG = (ROOT / "Sources" / "StressTestConfiguration.swift").read_text(
    encoding="utf-8"
)
FIXTURE = (ROOT / "Sources" / "MessageStressFixture.swift").read_text(
    encoding="utf-8"
)
VIEW = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("stress-10000-member-groups failed: " + message)


require(
    "private static let maxStressGroups = 10_000" in CONFIG
    and 'environment["XINGYAN_STRESS_GROUPS"]' in CONFIG,
    "the stress fixture must retain the requested 10000 groups instead of silently capping",
)
require(
    'environment["XINGYAN_STRESS_MEMBERS"]' in CONFIG
    and "min(10_000, raw)" in CONFIG,
    "each stress group must allow 10000 logical members",
)
require(
    "static let groupCount = StressTestConfiguration.messageGroupCount" in FIXTURE
    and "static func chats(range: Range<Int>) -> [Chat]" in FIXTURE
    and "static func chat(at group: Int) -> Chat?" in FIXTURE
    and "memberCount: StressTestConfiguration.memberCount" in FIXTURE
    and "memberIds: memberPreviewIDs" in FIXTURE
    and "memberIdsTruncated: memberPreviewIDs.count < StressTestConfiguration.memberCount" in FIXTURE,
    "groups must be generated on demand while retaining the full logical member count",
)
require(
    "static let members: [User] = (0..<StressTestConfiguration.memberCount).map" in FIXTURE
    and "private static let memberIDs: [String] = members.map(\\.id)" in FIXTURE,
    "the 10000 member identities must be shared rather than copied per group",
)
require(
    "private enum StressChatWindow" in VIEW
    and "StressChatWindow.chats(" in VIEW
    and "stressWindowStart..<stressLoadedCount" in VIEW
    and "stressWindowStart - StressChatWindow.pageSize" in VIEW,
    "the group stress source must materialize only its active page window",
)

print("stress-10000-member-groups: passed")
