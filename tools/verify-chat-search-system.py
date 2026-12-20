#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
SEARCH = (ROOT / "Sources" / "MorePages.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
MESSAGE_STORE = (
    ROOT / "server" / "lib" / "message-reliability.js"
).read_text(encoding="utf-8")
AUTHORITY_RUNTIME = (
    ROOT / "server" / "lib" / "shard-authority-runtime.js"
).read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat search verification failed: " + message)


require(
    ".fullScreenCover(isPresented: $showSearch)" in CHAT
    and ".sheet(isPresented: $showSearch)" not in CHAT
    and "ChatSearchView(chat: liveChat)" in CHAT,
    "chat history search must open as a full-screen destination",
)
require(
    "private struct SearchDateGroup" in SEARCH
    and "private var groupedRows:" in SEARCH
    and ".listStyle(.insetGrouped)" in SEARCH
    and ".scrollContentBackground(.hidden)" in SEARCH
    and "ForEach(groupedRows)" in SEARCH
    and "message.id == rows.last?.id" in SEARCH,
    "results must use native grouped lists, date sections and contiguous paging",
)
require(
    "const result = searchStoredMessages(chat.id" in SERVER
    and "function searchStoredMessages(chatId, options)" in SERVER
    and "loadMessages(chat.id)" not in SERVER[
        SERVER.index("// 查找聊天记录"):
        SERVER.index("// 清空聊天记录")
    ]
    and "shardAuthorityRuntime.searchMessages" in SERVER
    and "messageReliability.searchMessages" in SERVER
    and "senderAvatar: sender.avatar || ''" in SERVER,
    "chat search route must use the durable full-history search engine, "
    "with a complete legacy fallback",
)
require(
    "CREATE VIRTUAL TABLE IF NOT EXISTS chat_search_fts" in MESSAGE_STORE
    and "tokenize='trigram'" in MESSAGE_STORE
    and "instr(d.search_text, ?) > 0" in MESSAGE_STORE
    and "backfillChatSearchIndex(chat)" in MESSAGE_STORE
    and "upsertSearchMessage(persisted)" in MESSAGE_STORE
    and "searchMessages(chatId, options)" in AUTHORITY_RUNTIME,
    "search must use an incremental full-text index with short-query fallback "
    "and authority-store support",
)
require(
    "private func cachedSearchHits(" in SEARCH
    and "LocalStore.cachedChatTail(chat.id, limit: 2_000)" in SEARCH
    and "mergeSearchHits(remote: r.messages, local: hits)" in SEARCH
    and "clearSearchSpinnerIfNeeded(token: mine)" in SEARCH
    and "query: query" in SEARCH
    and "filter: filterValue" in SEARCH
    and "memberId: member" in SEARCH
    and "from: from, to: to" in SEARCH
    and "before: before" in SEARCH
    and "before: Int? = nil" in API,
    "search must render local history immediately, preserve member, type, "
    "date and cursor filters, and never leave the spinner unbounded",
)
require(
    "python3 tools/verify-chat-search-system.py" in WORKFLOW,
    "chat search regression must run in the iOS gate",
)
require(
    "loadAroundSearchResult(" in CHAT
    and "before: targetSeq + 1" in CHAT
    and "since: max(0, targetSeq - 1)" in CHAT
    and "那条消息在更早的记录里，往上翻就能看到" not in CHAT,
    "search result jumps must load the exact target window and scroll to its "
    "message id",
)
require(
    "node server/test/chat-search-index.test.js" in WORKFLOW
    and "node server/test/chat-search-server.test.js" in WORKFLOW,
    "full-text index regression must run in the iOS gate",
)

print("chat-search-system: passed")
