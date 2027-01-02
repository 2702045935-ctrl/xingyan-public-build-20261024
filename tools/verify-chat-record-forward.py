#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
RECORD = (ROOT / "Sources" / "ChatRecord.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(encoding="utf-8")
CATALOG = (
    ROOT / "Sources" / "MessagePreviewCatalog.swift"
).read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat record forwarding verification failed: " + message)


require(
    "var version: Int" in RECORD
    and "init(from decoder: Decoder) throws" in RECORD
    and "static func compatible(kind: String," in RECORD
    and "looksLikeSerializedRecord(raw)" in RECORD
    and "private static func repair(_ raw: String)" in RECORD
    and "decodeIfPresent(String.self, forKey: .content)" in RECORD
    and "AnyJSON" in RECORD
    and "encoder.outputFormatting = [.sortedKeys]" in RECORD,
    "chat record snapshots must be versioned and tolerate legacy or partial JSON",
)
require(
    "ChatRecordSnapshot.normalizedRecord(" in CHAT
    and "kind: normalized.0" in CHAT
    and "content: normalized.1" in CHAT
    and 'case "chat_record":' in CHAT
    and "model.chatRecord = true" in CHAT
    and "ChatRecordSnapshot.compatible(" in CHAT
    and "if let snapshot = ChatRecordSnapshot.compatible(" in CHAT
    and 'snapshot.previewLines.joined(separator: "\\n")' in CHAT,
    "multi-select forwarding must normalize records and render the WeChat-style "
    "structured card",
)
require(
    '["chat_record", "chatrecord", "record", "preview"]\n'
    '            .contains(normalizedKind)' in CHATS
    and "ChatRecordSnapshot.compatible(\n"
        "                kind: normalizedKind,\n"
        "                content: value\n"
        "            ) != nil" in CHATS
    and "return (\n                MessagePreviewCatalog.conversationPreview(" in CHATS
    and "ChatRecordSnapshot.compatible(\n"
        "                kind: normalizedKind,\n"
        "                content: input\n"
        "            ) != nil" in CHATS,
    "conversation previews must never expose serialized chat-record JSON",
)
require(
    "static func looksLikeSerializedRecord(_ raw: String) -> Bool" in RECORD
    and "ChatRecordSnapshot.looksLikeSerializedRecord(content)" in CATALOG
    and "ChatRecordSnapshot.looksLikeSerializedRecord(raw)" in CHATS
    and 'return label("聊天记录")' in CATALOG
    and "kind: normalizedKind" in CHATS
    and "let normalizedKind = kind.trimmingCharacters(" in CHATS,
    "conversation rows must normalize mixed-case, missing-kind and truncated "
    "chat-record payloads to the clean localized label 聊天记录 instead of "
    "falling back to raw preview text",
)
require(
    "let forwardBuilding = false" in CHAT
    or "@State private var forwardBuilding = false" in CHAT
    and "Task.detached(priority: .userInitiated)" in CHAT
    and 'kind: "chat_record"' in CHAT
    and "name: snapshot.id + \".json\"" in CHAT
    and "recordCount: snapshot.records.count" in CHAT
    and "var recordCount: Int? = nil" in (
        ROOT / "Sources" / "MessageActions.swift"
    ).read_text(encoding="utf-8")
    and "await withTaskGroup(of: (Int, Int).self)" in (
        ROOT / "Sources" / "MessageActions.swift"
    ).read_text(encoding="utf-8"),
    "multi-select records must encode and stage locally off-main, then "
    "forward to independent chats in parallel",
)
require(
    '"audio", "location", "link", "card", "music", "miniapp",' in RECORD
    and "objectText(" in RECORD
    and 'case "announce", "oa", "sysnotice":' in RECORD
    and "ChatRecordSnapshot.kindLabel(record.kind)" in RECORD
    and '"text", readable.isEmpty' in RECORD,
    "record contents must never fall back to raw JSON for cards, audio or links",
)
require(
    "var chatRecord = false" in CELL
    and "if model.chatRecord" in CELL
    and "detailLabel.numberOfLines = 3" in CELL
    and "else if model.chatRecord" in CELL
    and "NativeChatCardMetrics.chatRecordHeight" in CELL,
    "the native bubble must reserve a dedicated three-line chat-record layout",
)
require(
    "var chatRecordSource = \"\"" in CELL
    and "private let chatRecordMetaLabel = UILabel()" in CELL
    and "private let chatRecordPreviewSurface = UIView()" in CELL
    and "private let detailLabel = NativeInsetLabel()" in CELL
    and "private static func chatRecordPreviewText(" in CELL
    and "iconView.isHidden = true" in CELL
    and "chatRecordMetaLabel.isHidden = true" in CELL
    and "for: .systemFont(ofSize: 16.5, weight: .semibold)" in CELL
    and "chatRecordPreviewSurface.frame = previewFrame" in CELL
    and "detailLabel.contentInsets = UIEdgeInsets(" in CELL
    and "static let chatRecordHeight: CGFloat = 164" in CELL
    and "static let chatRecordFooterHeight: CGFloat = 36" in CELL
    and "let recordFooterHeight =\n                        NativeChatCardMetrics.chatRecordFooterHeight"
    in CELL
    and "cardFooterAction.backgroundColor = .clear" in CELL
    and "model.chatRecordSource = snapshot.sourceName" in CHAT,
    "the merged-chat card must follow WeChat by showing the title directly "
    "above three real sender-weighted message lines, with no icon tile or "
    "secondary source line, plus the message-count footer",
)
require(
    'guard !readable.isEmpty else { return nil }\n'
        '        return ForwardItem(kind: "text", content: readable)' in CHAT
    and "amount: message.moneyCardAmount," in CHAT
    and "hasQuote: message.quote != nil," in CHAT
    and "limit: 4000" in CHAT,
    "single-message forwarding must never fail merely because a stateful or "
    "legacy message kind has no native forward card; preserve native kinds "
    "when safe and otherwise forward a readable text form",
)
require(
    "private struct ChatRecordTranscriptRow" in RECORD
    and "private struct ChatRecordTranscriptSection" in RECORD
    and "ChatDefaultWallpaper(preset: ChatTheme.preset)" in RECORD
    and "TimeFmt.minutesBetween(" in RECORD
    and "showsSenderName: isGroupConversation" in RECORD
    and "showsTime: row.showsTime" in RECORD
    and "alignment: mine ? .trailing : .leading" in RECORD
    and "BubbleFill(" in RECORD
    and "BubbleShape(" in RECORD
    and "ChatRecordAlbum(paths: paths)" in RECORD
    and "width: 136" in RECORD
    and "fallbackName: headerTitle" in RECORD,
    "opening a merged record must render a native chat transcript with "
    "centered time separators, sender-aware bubbles, avatars, album media "
    "and compact system-blue attachment cards",
)
require(
    "app.previewOutgoingMessage(" in (
        ROOT / "Sources" / "MessageActions.swift"
    ).read_text(encoding="utf-8")
    and "onSent()\n        dismiss()" in (
        ROOT / "Sources" / "MessageActions.swift"
    ).read_text(encoding="utf-8")
    and "plans.append(ForwardSendPlan(" in (
        ROOT / "Sources" / "MessageActions.swift"
    ).read_text(encoding="utf-8")
    and "await app.loadChats()" in (
        ROOT / "Sources" / "MessageActions.swift"
    ).read_text(encoding="utf-8"),
    "multi-select forwarding must paint optimistic conversation previews and "
    "dismiss immediately while network fanout continues in the background",
)
require(
    "version: Math.max(2, Number(o.version) || 2)" in SERVER
    and "typeof content !== 'string'" in SERVER
    and "const rowKind = str(row && row.kind, 30) || 'text'" in SERVER
    and "rowKind === 'handwriting' ? 160000 : 4000" in SERVER,
    "the server must preserve the version and normalize record payload "
    "content while retaining full vector handwriting rows",
)
require(
    "python3 tools/verify-chat-record-forward.py" in WORKFLOW,
    "chat record forwarding must run in the iOS gate",
)

print("chat-record-forward: passed")
