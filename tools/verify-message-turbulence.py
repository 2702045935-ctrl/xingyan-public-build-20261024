#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONFIG = (ROOT / "Sources" / "StressTestConfiguration.swift").read_text(
    encoding="utf-8"
)
FIXTURE = (ROOT / "Sources" / "MessageTurbulenceFixture.swift").read_text(
    encoding="utf-8"
)
MESSAGE_FIXTURE = (ROOT / "Sources" / "MessageStressFixture.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CONVERSATION_FIXTURE = (
    ROOT / "Sources" / "ConversationTurbulenceFixture.swift"
).read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("message turbulence verification failed: " + message)


require(
    'environment["XINGYAN_MESSAGE_TURBULENCE"]' in CONFIG
    and 'profile == "messages-turbulence"' in CONFIG
    and "static let messageTurbulence: Bool" in CONFIG
    and "turbulenceProfile ? 10_000 : nil" in CONFIG,
    "message turbulence must be an explicit local stress profile",
)
require(
    "enum MessageTurbulenceFixture" in FIXTURE
    and "static let burstCount = 24" in FIXTURE
    and "static let burstSize = 60" in FIXTURE
    and "static let initialUnread = 137" in FIXTURE
    and "($0 * 17 + burst * 13) % burstSize" in FIXTURE
    and "replay.insert(previous" in FIXTURE,
    "the turbulence fixture must replay rows out of order and duplicate rows",
)
for token in (
    'case 2:\n            kind = "image"',
    'kind = "images"',
    'kind = "video"',
    'kind = "audio"',
    'kind = "file"',
    'kind = "location"',
    'kind = "transfer"',
    'kind = "redpacket"',
    'kind = "call"',
    'kind = "system"',
    'kind = "pat"',
    'kind = "card"',
    'kind = "miniapp"',
    'kind = "mall"',
    "mentions = [myId]",
    "mentionAll = true",
    "recalled = true",
):
    require(token in FIXTURE, "turbulence fixture is missing " + token)
require(
    "MessageTurbulenceFixture.initialUnread" in MESSAGE_FIXTURE
    and 'preview: turbulence\n                    ? "@我 99+ 未读' in MESSAGE_FIXTURE
    and "flagged: turbulence" in MESSAGE_FIXTURE,
    "the stress conversation must expose numeric, mention and flagged red badges",
)
require(
    'task(id: "message-turbulence-\\(chat.id)")' in CHAT
    and "await runMessageTurbulenceIfNeeded()" in CHAT
    and "upsertVisibleMessage(row)" in CHAT
    and "unreadHere = min(999, unreadHere + 1)" in CHAT
    and "pinToBottomSoon()" in CHAT,
    "the chat must inject the local turbulence without replacing its scroll kernel",
)
require(
    "python3 tools/verify-message-turbulence.py" in WORKFLOW,
    "message turbulence must stay in the iOS build gate",
)
require(
    "enum ConversationTurbulenceFixture" in CONVERSATION_FIXTURE
    and "static let isActive = MessageTurbulenceFixture.isActive" in CONVERSATION_FIXTURE
    and "static let maxRows = 18" in CONVERSATION_FIXTURE
    and "static let unreadCounts = [0, 1, 17, 99, 137, 999]" in CONVERSATION_FIXTURE
    and "static func mutate(_ chat: Chat, index: Int, tick: Int) -> Chat" in CONVERSATION_FIXTURE
    and "next.lastMessage = LastMessage(" in CONVERSATION_FIXTURE
    and "ConversationTurbulenceFixture.isActive" in CHATS
    and "private func advanceConversationTurbulence()" in CHATS
    and "private func rotateTurbulenceEntries(" in CHATS
    and "stressChatEntries = next" in CHATS,
    "the conversation-list page must have its own local-only live turbulence",
)

print("message-turbulence: passed")
