#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat news row verification failed: " + message)


require(
    "case news" in CHATS
    and "let isNews = chat.bot == \"qqnews\"" in CHATS
    and "kind: isNews ? .news : .chat" in CHATS
    and "let newsEntry = chatEntries.first { $0.kind == .news }" in CHATS
    and "serviceRows.append(regularNewsEntry)" in CHATS
    and "guard entry.kind == .chat || entry.kind == .news" in CHATS
    and "case .official, .weather, .chat, .news:" in CHATS,
    "the qqnews conversation must become one dedicated, non-duplicated "
    "news entry while staying inside the native list kernel",
)
require(
    'zh: "时刻新闻"' in CHATS
    and 'en: "Top Stories"' in CHATS
    and 'zh: "热点"' in CHATS
    and "private func newsConversationPreview(" in CHATS
    and 'raw.contains("只报新闻")' in CHATS
    and 'zh: "今日热点已更新 · 点击查看快讯"' in CHATS
    and 'zh: "今日热点 · 实时更新"' in CHATS
    and "preview = newsConversationPreview(preview, chat: chat)" in CHATS
    and "if isNews {\n            avatarPaths = []" in CHATS
    and "isNews: isNews," in CHATS
    and "newsBadgeText: isNews ? newsConversationBadge : \"\"" in CHATS
    and "onPin: { pinned in togglePin(chat, pinned: pinned) }" in CHATS
    and "onDelete: { remove(chat) }" in CHATS,
    "the news row must own localized editorial copy, a branded copy-free "
    "avatar and the same pin/unread/hide/delete actions as every row",
)
require(
    "var isNews: Bool = false" in ROW
    and "var newsBadgeText: String = \"\"" in ROW
    and "private final class NativeNewsChatAvatarView: UIView" in ROW
    and "UIColor(hex: 0xFF7167).cgColor" in ROW
    and "UIColor(hex: 0xE13A50).cgColor" in ROW
    and "UIColor(hex: 0xA41D3E).cgColor" in ROW
    and 'systemName: "newspaper.fill"' in ROW
    and "private let newsAvatarView = NativeNewsChatAvatarView()" in ROW
    and "newsAvatarView.isHidden = !configuration.isNews" in ROW
    and "newsAvatarView.leadingAnchor.constraint(" in ROW
    and "equalTo: avatarView.leadingAnchor" in ROW
    and "newsAvatarView.trailingAnchor.constraint(" in ROW
    and "equalTo: avatarView.trailingAnchor" in ROW,
    "the news conversation must render one glossy ruby editorial emblem "
    "locked to the existing 48pt avatar frame",
)
require(
    "private let newsBadge = PaddingLabel(" in ROW
    and "titleRow.addArrangedSubview(newsBadge)" in ROW
    and "newsBadge.isHidden = !configuration.isNews" in ROW
    and "configuration.isLight\n                ? UIColor(hex: 0xD52D4B)" in ROW
    and "configuration.isLight ? 0.10 : 0.17" in ROW
    and "newsBadge.layer.cornerRadius = 4.5" in ROW
    and "newsBadge.setContentCompressionResistancePriority(" in ROW
    and "weight: (configuration.showsOfficialMark || configuration.isNews)"
    in ROW,
    "the news badge must stay restrained, localized and optically fixed "
    "beside the semibold editorial title",
)
require(
    "python3 tools/verify-chat-news-row.py" in WORKFLOW,
    "conversation news-row regression must run in the iOS gate",
)

print("chat-news-row: passed")
