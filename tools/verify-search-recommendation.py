#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
KERNEL = (ROOT / "server" / "lib" / "search-ranking.js").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SEARCH = (ROOT / "Sources" / "SearchPage.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("search recommendation verification failed: " + message)


require(
    "class SearchRankingKernel" in KERNEL
    and "fieldScore" in KERNEL
    and "recencyScore" in KERNEL
    and "profile.targets" in KERNEL
    and "schedulePersist" in KERNEL,
    "search ranking must combine lexical match, recency and persistent preferences",
)
require(
    "parts[0] === 'search' && parts[1] === 'events'" in SERVER
    and "searchRankingKernel.rank" in SERVER
    and "feedVisibleTo(v, me.id)" in SERVER
    and "engine: 'xingyan-search-v1'" in SERVER,
    "unified search must filter permissions, rank every section and accept feedback",
)
require(
    "scope=" in API
    and "limit=30" in API
    and "func searchEvents" in API
    and "recordSearchHit" in SEARCH,
    "client search must forward scope and report result clicks",
)
require(
    "var showsDiscovery: Bool = true" in SEARCH
    and "showsDiscovery: false" in CHATS
    and "!contactsOnly && showsDiscovery && !hot.isEmpty" in SEARCH
    and 'Tr("搜索会话、联系人和内容")' in SEARCH
    and "!showsDiscovery" in SEARCH,
    "the conversation search entry must use a quiet, fully query-driven landing state",
)
require(
    "private struct SearchLocalIndex" in SEARCH
    and "private static let resultLimit = 30" in SEARCH
    and "Task.detached(priority: .userInitiated)" in SEARCH
    and "private func scheduleLocalSearch()" in SEARCH
    and "localSearchResults = next" in SEARCH
    and "searchNormalizedFields(" in SEARCH
    and "searchPinyinMemoLock" in SEARCH,
    "conversation search must prebuild a normalized local index, cap eager "
    "rows and filter off the main thread instead of recomputing every "
    "chat/contact on each keystroke",
)
header_block = CHATS[
    CHATS.index("private var chatTopHeader"):
    CHATS.index("private var nativeUnreadTotalBadge")
]
require(
    'Image(systemName: "magnifyingglass")' in CHATS
    and 'Image(systemName: "magnifyingglass")' in header_block
    and "showSearch = true" in header_block
    and "chatsSearchBar" not in CHATS
    and "landscapeFloatingSearch" not in CHATS
    and "IOS27ConversationSearchControl" not in CHATS
    and ".allowsHitTesting(chatTopScrolled > 0)" not in header_block,
    "conversation search must be one always-visible top magnifying-glass "
    "control that opens the native search page without any search field row",
)
require(
    "python3 tools/verify-search-recommendation.py" in WORKFLOW
    and "node server/test/search-ranking.test.js" in WORKFLOW,
    "search ranking tests must run in the iOS gate",
)

print("search-recommendation: passed")
