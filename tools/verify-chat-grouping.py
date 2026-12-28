#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat grouping verification failed: " + message)


require(
    "private enum NativeChatSection: String, Equatable" in CHATS
    and "case pinned" in CHATS
    and "case service" in CHATS
    and "case group" in CHATS
    and "case direct" in CHATS
    and "case all" in CHATS
    and 'return Lang.isEnglish\n                ? "News & Services"' in CHATS
    and '? "Groups"' in CHATS
    and '? "Direct"' in CHATS
    and 'case .pinned: return "pin.fill"' in CHATS
    and 'case .service: return "newspaper.fill"' in CHATS
    and 'case .group: return "person.2.fill"' in CHATS
    and 'case .direct: return "bubble.left.fill"' in CHATS,
    "conversation sections must provide one localized, semantic grouping "
    "taxonomy with restrained native symbols",
)
require(
    "case groupHeader" in CHATS
    and "let section: NativeChatSection?" in CHATS
    and "let sectionCount: Int" in CHATS
    and "var hidesDivider: Bool" in CHATS
    and "private func nativeChatGroupHeader(" in CHATS
    and "private func closeChatGroup(" in CHATS
    and "result[result.count - 1].hidesDivider = true" in CHATS,
    "group headers and section-end dividers must be first-class native list "
    "entries instead of being inferred inside row views",
)
entries = CHATS[
    CHATS.index("private func nativeChatEntries"):
    CHATS.index("private var nativeChatAppearance")
]
require(
    "let newsEntry = chatEntries.first { $0.kind == .news }" in entries
    and "let otherEntries = chatEntries.filter { $0.kind != .news }" in entries
    and "var pinnedEntries = otherEntries.filter { $0.chat?.pinned == true }"
    in entries
    and "if let newsEntry, newsEntry.chat?.pinned == true" in entries
    and "let regularEntries = otherEntries.filter { $0.chat?.pinned != true }"
    in entries
    and "if let regularNewsEntry" in entries
    and "if !StressChatWindow.isActive" in entries
    and "serviceRows.append(contentsOf: officialEntries)" in entries
    and "let personalEntries = regularEntries.filter" in entries
    and "let groupEntries = personalEntries.filter" in entries
    and "let directEntries = personalEntries.filter" in entries
    and CHATS.index("entries.append(nativeChatGroupHeader(\n"
                    "                    .direct,")
        < CHATS.index("entries.append(nativeChatGroupHeader(\n"
                      "                    .group,")
    and entries.count("nativeChatGroupHeader(") >= 5,
    "pinned, news/services, groups and direct chats must be mutually "
    "exclusive sections while preserving pinned order and official identity",
)
require(
    "count: StressChatWindow.isActive ? 0 : pinnedEntries.count" in entries
    and "count: StressChatWindow.isActive ? 0 : serviceRows.count" in entries
    and "entries.append(nativeChatGroupHeader(.all, count: 0))" in entries
    and "entries.append(contentsOf: StressChatWindow.isActive\n"
        "                ? pinnedEntries\n"
        "                : closeChatGroup(pinnedEntries))" in entries
    and "entries.append(contentsOf: regularEntries)" in entries,
    "stress windows must keep stable zero-count headers and avoid flipping "
    "the previous tail divider so pure append stays intact",
)
require(
    "private var chatGroupHeaderHeight: CGFloat { 42 }" in CHATS
    and "RoundedRectangle(cornerRadius: 6.5, style: .continuous)" in CHATS
    and "Image(systemName: section.symbol)" in CHATS
    and "Text(section.title)" in CHATS
    and "Text(\"\\(entry.sectionCount)\")" in CHATS
    and "background(countFill, in: Capsule(style: .continuous))" in CHATS
    and ".frame(height: chatGroupHeaderHeight, alignment: .bottom)" in CHATS
    and ".background(chatsPageFill)" in CHATS
    and ".accessibilityElement(children: .combine)" in CHATS
    and ".allowsHitTesting(false)" in CHATS,
    "section headers must use an inset neutral glyph tile, count capsule, "
    "page-canvas spacing and passive accessibility",
)
require(
    "case .groupHeader:\n            chatGroupHeader(entry)" in CHATS
    and "case .groupHeader:\n            return chatGroupHeaderHeight" in CHATS
    and "guard entry.kind == .chat || entry.kind == .news" in CHATS
    and "configuration.showsDivider = !entry.hidesDivider" in CHATS,
    "group headers must stay virtualized and only section-end conversation "
    "rows may suppress their hairline",
)
require(
    "python3 tools/verify-chat-grouping.py" in WORKFLOW,
    "conversation grouping regression must run in the iOS gate",
)

print("chat-grouping: passed")
