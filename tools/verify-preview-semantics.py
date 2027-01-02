#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
CATALOG = (ROOT / "Sources" / "MessagePreviewCatalog.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("preview semantics verification failed: " + message)


neutral_preview_body = ROW.split(
    "private static func previewTokenColor", 1
)[1].split("private func loadStickerPreview", 1)[0]


require(
    'sessionCopy(zh: "[草稿] ", en: "[Draft] ", ru: "[Черновик] ")' in CHATS,
    "draft previews must use the WeChat-style bracketed prefix in both list implementations",
)
require(
    "if let prefix = draftPrefixes.first(where: { preview.hasPrefix($0) })" in CHATS
    and "Text(prefix).foregroundColor(ChatListVisual.previewAccentInk)" in CHATS
    and "Text(content).foregroundColor(ChatListVisual.conversationPreviewInk)" in CHATS
    and "let draftRegex = try! NSRegularExpression" in ROW,
    "only the draft tag should be red while the draft body stays neutral",
)
require(
    "private static func previewTokenColor" in ROW
    and "private static func previewKindColor" in ROW
    and neutral_preview_body.count("return nil") == 2,
    "media and file tokens in the native conversation row must stay neutral instead of being rainbow-colored",
)
require(
    "static var previewFont: UIFont" in ROW
    and "font(previewFontSize, weight: .regular, textStyle: .subheadline)" in ROW
    and "previewLabel.font = NativeChatRowMetrics.previewFont" in ROW
    and "NativeChatRowMetrics.swiftFont(" in CHATS
    and "static let previewInk = Color.dyn(0x8E8E93, 0x9C9CA1)" in CHATS
    and "static let conversationPreviewInk = Color.dyn(0x8E8E93, 0x9C9CA1)" in CHATS,
    "light conversation previews must use the same Apple Messages system-gray "
    "ink while dark previews keep their existing neutral hierarchy",
)
require(
    "private static let previewAccentInk = UIColor { trait in" in ROW
    and "trait.userInterfaceStyle == .dark" in ROW
    and "? UIColor(hex: 0xFA5151)\n            : .systemBlue" in ROW
    and "private static let previewFailureInk = UIColor { trait in" in ROW
    and "? UIColor(hex: 0xFA5151)\n            : .systemRed" in ROW
    and "static let previewAccentInk = Color.dyn(0x007AFF, 0xFA5151)" in CHATS
    and "foregroundColor: Self.previewAccentInk" in ROW,
    "mention and draft prefixes must use iMessage system blue in light mode "
    "while preserving the established red accent in dark mode",
)
require(
    "const clean = path.basename(name.split('?')[0] || '').trim();" in SERVER
    and "return clean ? '[文件] ' + previewTextSlice(clean, 30) : '[文件]';" in SERVER,
    "file previews must use [文件] followed by the visible filename",
)
require(
    "case 'image': return '[图片]'" in SERVER
    and "case 'video': return '[视频]'" in SERVER
    and "case 'sticker': return '[动画表情]'" in SERVER
    and "preview = who + ': ' + preview" in SERVER,
    "image, video, sticker and group sender previews must match WeChat",
)
require(
    "greaterThanOrEqualToConstant: NativeChatRowMetrics.timeRailWidth" in ROW
    and "previewLabel.font = NativeChatRowMetrics.previewFont" in ROW,
    "the WeChat preview font and adaptive time rail must stay intact",
)
require(
    "private func looksLikeStructuredPayload" in CHATS
    and "JSONSerialization.jsonObject" in CHATS
    and 'value.hasPrefix("[")' not in CHATS,
    "bracketed preview labels must not be mistaken for structured JSON payloads",
)
require(
    "preview = Self.visiblePreview(" in API
    and "ChatRecordSnapshot.compatible(" in API
    and "MessagePreviewCatalog.preview(" in API
    and 'return Tr("[聊天记录]")' in API
    and "ChatRecordSnapshot.compatible(\n"
        "                kind: normalizedKind,\n"
        "                content: value\n"
        "            ) != nil" in CHATS
    and "ChatRecordSnapshot.compatible(\n"
        "                kind: normalizedKind,\n"
        "                content: input\n"
        "            ) != nil" in CHATS
    and "ChatRecordSnapshot.looksLikeSerializedRecord(" in CHATS
    and "ChatRecordSnapshot.looksLikeSerializedRecord(content)" in CATALOG,
    "decoded legacy summaries and both conversation rows must never expose raw JSON",
)
require(
    "MessagePreviewCatalog.conversationPreview(" in CHATS
    and '["chat_record", "chatrecord", "record", "preview"].contains(kind)'
    in CATALOG
    and 'return label("聊天记录")' in CATALOG
    and 'label("[聊天记录]")' in CATALOG
    and "MessagePreviewCatalog.conversationPreview(" in (
        ROOT / "Sources" / "App.swift"
    ).read_text(encoding="utf-8"),
    "conversation previews for chat records must use only the clean localized "
    "chat-history label without raw JSON, titles or counts",
)
for token in ("[文件]", "[文章]", "[名片]", "[消息已撤回]"):
    require(token in CHATS, "special preview label is missing: " + token)
require(
    'preview.contains("发送失败")' in CHATS
    and 'preview.localizedCaseInsensitiveContains("failed to send")' in CHATS,
    "failed-send previews must use the accent color in both row implementations",
)
require(
    "func normalizedConversationLine(_ input: String, limit: Int = 96) -> String" in CHATS
    and CHATS.count("normalizedConversationLine(") >= 6
    and "split(whereSeparator: { $0.isWhitespace })" in CHATS
    and "String(collapsed.prefix(limit))" in CHATS
    and "levelLabel" not in ROW
    and "configuration.levelText" not in ROW
    and "QQLevelBadge(level: lv" not in CHATS,
    "large text collections must normalize preview text without rendering "
    "conversation-list level badges",
)
require(
    "python3 tools/verify-preview-semantics.py" in WORKFLOW,
    "conversation preview semantics regression must run in the iOS gate",
)
require(
    "fileprivate func sanitizedPreviewText(" in CHATS
    and "private static let protocolPreviewKinds: Set<String>" in CHATS
    and "fileprivate func previewCodeToken(" in CHATS
    and "fileprivate func splitPreviewPrefix(" in CHATS
    and "let sanitized = sanitizedPreviewText(value, kind: kind)" in CHATS
    and "let value = row.sanitizedPreviewText(input, kind: kind)" in CHATS
    and "caseInsensitiveCompare(\"[object Object]\") == .orderedSame" in CHATS
    and "return MessagePreviewCatalog.conversationPreview(" in CHATS
    and 'case "mall"' in CATALOG,
    "both conversation rows must sanitize legacy protocol tokens, JSON payloads "
    "and sender-prefixed code into readable semantic previews",
)
require(
    "case 'mall': {" in SERVER
    and "case 'channels':" in SERVER
    and "case 'audio':\n    case 'voice': return '[语音]'" in SERVER
    and "return '[' + m.kind + ']'" not in SERVER
    and "return previewTextOf({\n    kind: String(kind || 'text')," in SERVER
    and "return '消息';" in SERVER,
    "server preview generation and push previews must share one semantic "
    "formatter and never expose internal kind enums",
)

print("preview-semantics: passed")
