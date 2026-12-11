#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
STATE = (ROOT / "Sources" / "OfficialAccountState.swift").read_text(
    encoding="utf-8"
)
DIRECTORY = (ROOT / "Sources" / "OfficialAccounts.swift").read_text(
    encoding="utf-8"
)
SEARCH = (ROOT / "Sources" / "SearchPage.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("official directory search verification failed: " + message)


require(
    "func directory(for chats: [Chat]) -> [OfficialAccountState]" in STATE
    and "candidates.append(contentsOf: builtInDirectory())" in STATE
    and "candidates.append(contentsOf: chats.compactMap { state(for: $0) })" in STATE
    and "Conversation visibility is a presentation choice" in STATE
    and 'return "oa:" + id' in STATE
    and "case .pay: return 0" in STATE,
    "all official accounts must share one directory independent of conversation visibility",
)
require(
    "private var platformDirectory: [OfficialAccountState]" in DIRECTORY
    and "officialAccounts.directory(for: app.chats)" in DIRECTORY
    and "private func officialStateRow(" in DIRECTORY
    and 'text: Tr("平台与隐藏官方号")' in DIRECTORY
    and "case .pay:" in DIRECTORY
    and "case .weather:" in DIRECTORY
    and "case .chat(let chatId):" in DIRECTORY,
    "the official account page must render platform, hidden and chat-backed accounts",
)
require(
    "@ObservedObject private var officialAccounts = OfficialAccountStore.shared" in SEARCH
    and '("official", "公众号", "megaphone")' in SEARCH
    and "private var matchedOfficialAccounts: [OfficialAccountState]" in SEARCH
    and "officialAccounts.directory(for: app.chats)" in SEARCH
    and "private func xhsOfficialAccountRow(" in SEARCH
    and "private func nativeOfficialAccountRow(" in SEARCH
    and "openOfficialSearchResult(account)" in SEARCH
    and "matchedOfficialAccounts.count" in SEARCH,
    "search must use the complete official account index in both result layouts",
)
require(
    "python3 tools/verify-official-directory-search.py" in WORKFLOW,
    "the official directory and search regression must run in the iOS gate",
)

print("official-directory-search: passed")
