#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONFIG = (ROOT / "Sources" / "StressTestConfiguration.swift").read_text(
    encoding="utf-8"
)
FIXTURE = (ROOT / "Sources" / "ChatStressFixture.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat layout chaos verification failed: " + message)


require(
    'environment["XINGYAN_CHAT_LAYOUT_CHAOS"]' in CONFIG
    and "static let chatLayoutChaos: Bool" in CONFIG
    and "return chaosChat(at: index)" in FIXTURE
    and "private static func chaosChat(at index: Int) -> Chat" in FIXTURE,
    "the local stress harness must expose a heterogeneous conversation profile",
)
for token in (
    "非常非常长而且必须被稳定截断",
    "王小明👨‍👩‍👧‍👦",
    "Очень длинное название",
    "رسائل الفريق الدولي",
    "😀😃😄😁😆🥹",
    "let unread = index % 29 == 0 ? 0 : ((index * 37) % 128) + 1",
    "pinned: index % 7 == 0",
    "muted: index % 17 == 0",
    "qqLevel:",
    "announce:",
    "oaId: isOfficial",
    "avatar: index % 5 == 0 ? \"\"",
    "case 3: age = 60 * 60 * 24 * 5",
):
    require(token in FIXTURE, "chaos fixture is missing layout case: " + token)
require(
    "python3 tools/verify-chat-layout-chaos.py" in WORKFLOW,
    "the heterogeneous conversation layout regression must run in the iOS gate",
)

print("chat-layout-chaos: passed")
