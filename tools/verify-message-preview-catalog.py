#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CATALOG = (ROOT / "Sources" / "MessagePreviewCatalog.swift").read_text(
    encoding="utf-8"
)
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
RECORD = (ROOT / "Sources" / "ChatRecord.swift").read_text(encoding="utf-8")
MORE = (ROOT / "Sources" / "MorePages.swift").read_text(encoding="utf-8")
AGGREGATE = (ROOT / "Sources" / "UnreadAggregateSheet.swift").read_text(
    encoding="utf-8"
)
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
EN = (
    (ROOT / "Sources" / "L10n.swift").read_text(encoding="utf-8")
    + (ROOT / "Sources" / "L10nEnglishSupplement.swift").read_text(
        encoding="utf-8"
    )
)
RU = (ROOT / "Sources" / "L10nRussian.swift").read_text(encoding="utf-8")
JA = (ROOT / "Sources" / "L10nJapanese.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("message preview catalog failed: " + message)


KINDS = [
    "text", "image", "images", "video", "livephoto", "audio", "voice",
    "file", "sticker", "emoji", "location", "card", "transfer",
    "redpacket", "balance", "gift", "link", "oa", "music", "miniapp",
    "mini", "app", "mall", "channels", "channel", "feed", "shortvideo",
    "chat_record", "chatrecord", "record", "preview", "call", "voicecall",
    "videocall", "screenshare", "dice", "wheel", "fortune", "rps",
    "company", "note", "announce", "sysnotice", "system", "pat",
    "recall", "quote",
]
TAGS = [
    "[图片]", "[视频]", "[实况]", "[语音]", "[文件]", "[动画表情]",
    "[表情]", "[位置]", "[名片]", "[群邀请]", "[转账]", "[红包]",
    "[礼物]", "[链接]", "[文章]", "[音乐]", "[小程序]", "[商品]",
    "[视频号]", "[聊天记录]", "[语音通话]", "[视频通话]", "[骰子]",
    "[转盘]", "[运势]", "[猜拳]", "[转账卡]", "[经营账户]", "[群公告]",
    "[笔记]", "[引用]", "[消息]", "[消息已撤回]", "[通知]", "[屏幕共享]",
]

require(
    "enum MessagePreviewCatalog" in CATALOG
    and "static func conversationPreview(" in CATALOG
    and "static func preview(" in CATALOG
    and all(f'"{kind}"' in CATALOG for kind in KINDS),
    "the shared preview catalog must cover every message kind",
)
require(
    all(f'label("{tag}")' in CATALOG for tag in TAGS),
    "every preview kind must resolve to its complete bracketed WeChat label",
)
require(
    "isVideoFile(base)" in CATALOG
    and "moneySuffix(" in CATALOG
    and "GroupInviteCardInfo(json: content)" in CATALOG
    and "ChatRecordSnapshot.compatible(" in CATALOG
    and "JSONSerialization.jsonObject" in CATALOG,
    "the catalog must render detailed file, card, money, record and payload previews",
)
require(
    "ChatRecordSnapshot.looksLikeSerializedRecord(content)" in CATALOG
    and 'return label("聊天记录")' in CATALOG
    and "ChatRecordSnapshot.looksLikeSerializedRecord(content)" in CATALOG.split(
        'case "text":', 1
    )[1]
    and "ChatRecordSnapshot.looksLikeSerializedRecord(raw)" in CHATS
    and "let normalizedKind = kind.trimmingCharacters(" in CHATS,
    "conversation previews must collapse valid, missing-kind and truncated "
    "chat-record payloads to one clean 聊天记录 label",
)
require(
    "MessagePreviewCatalog.conversationPreview(" in APP
    and "MessagePreviewCatalog.conversationPreview(" in CHATS
    and "MessagePreviewCatalog.preview(" in CHAT
    and "MessagePreviewCatalog.preview(" in RECORD
    and "MessagePreviewCatalog.preview(" in MORE
    and "MessagePreviewCatalog.conversationPreview(" in AGGREGATE
    and "MessagePreviewCatalog.preview(" in API,
    "lists, search, records, forwarding, aggregate inbox and pending rows must all share one catalog",
)
require(
    "private func fallbackPreview(_ kind: String) -> String" in CHATS
    and "switch kind" not in CHATS.split(
        "private func fallbackPreview(_ kind: String) -> String", 1
    )[1].split("private func patPreviewText", 1)[0],
    "conversation fallback must not keep a second incomplete kind switch",
)
require(
    "case 'emoji': return '[表情]'" in SERVER
    and "case 'recall': return '[消息已撤回]'" in SERVER
    and "case 'screenshare': return '[屏幕共享]'" in SERVER
    and "return title ? '[链接] ' + title : '[链接]';" in SERVER
    and "const title = previewTextSlice(o.title || '', 24);" in SERVER,
    "the server preview formatter must match the complete client catalog",
)
require(
    all(
        f'"{tag}":' in EN
        and f'"{tag}":' in RU
        and f'"{tag}":' in JA
        for tag in TAGS
    ),
    "every bracketed preview label must be localized in English, Russian and Japanese",
)
require(
    "python3 tools/verify-message-preview-catalog.py" in WORKFLOW,
    "complete preview catalog regression must run in the iOS gate",
)

print("message-preview-catalog: passed")
