#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHAT_FLAT = " ".join(CHAT.split())
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat feed skeleton verification failed: " + message)


require(
    "enum ChatFeedMetrics" in CHAT
    and "static let runGap: CGFloat = 6" in CHAT
    and "static let senderChangeGap: CGFloat = 14" in CHAT
    and "static let systemGap: CGFloat = 20" in CHAT
    and "static let metadataGap: CGFloat = 4" in CHAT
    and "static let statusGap: CGFloat = 3" in CHAT
    and "static let textHorizontalPadding: CGFloat = 13" in CHAT
    and "static let textVerticalPadding: CGFloat = 10" in CHAT,
    "chat feed must expose one consistent WeChat-style spacing scale",
)
require(
    "showsAvatar: true" in CHAT
    and "if mine {\n                Spacer().frame(width: ChatFeedMetrics.avatarGap)"
    in CHAT
    and "else if reservesAvatarSpace" in CHAT,
    "both sides must preserve a visible avatar on every message",
)
require(
    "return same ? ChatFeedMetrics.runGap : ChatFeedMetrics.senderChangeGap"
    in CHAT
    and "return same ? 3 : 14" not in CHAT
    and 'UIConfig.num("msgGapSame", 6)' not in CHAT
    and 'UIConfig.num("msgGapOther", 16)' not in CHAT,
    "direct and group chats must use one sender-run gap rule",
)
require(
    "private func pendingIsRunStart" in CHAT
    and ".padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)" in CHAT_FLAT
    and ".padding(.vertical, ChatFeedMetrics.textVerticalPadding)" in CHAT_FLAT
    and "Avatar(path: myAvatarPath," in CHAT
    and "private func pendingGapAfter" in CHAT
    and "private func pendingTextLineSpacing" in CHAT
    and "WhatsAppMessageTicks(count: 1," not in CHAT,
    "pending messages must use the same row, avatar and spacing skeleton without checkmarks",
)
require(
    "L.bubblePadHPill" not in CHAT
    and "L.bubblePadV" not in CHAT
    and "ChatFeedMetrics.textHorizontalPadding" in CHAT
    and "ChatFeedMetrics.textVerticalPadding" in CHAT,
    "text-like messages must not retain their own padding implementation",
)
require(
    "var bottomGap: CGFloat = ChatFeedMetrics.runGap" in BUBBLE
    and "let paragraph = ChatFeedMetrics.bodyParagraphStyle" in BUBBLE
    and ".font: ChatFeedMetrics.bodyFont" in BUBBLE
    and "ChatFeedMetrics.minimumBubbleHeight" in BUBBLE
    and "ChatFeedMetrics.senderHeight" in BUBBLE
    and "ChatFeedMetrics.statusGap" in BUBBLE
    and "ChatFeedMetrics.quoteImageReserve" in BUBBLE
    and "ChatFeedMetrics.quoteHorizontalPadding" in BUBBLE
    and "ChatFeedMetrics.bubbleRadius" in BUBBLE
    and "ChatFeedMetrics.compactBubbleRadius" in BUBBLE
    and "static let bubbleRadius: CGFloat = 8" in CHAT
    and "static let compactBubbleRadius: CGFloat = 8" in CHAT
    and "ChatFeedMetrics.timeHorizontalPadding" in BUBBLE
    and "ChatFeedMetrics.timeGapTop" in BUBBLE,
    "native rows, quote cards, timestamps, status rows and radii must consume "
    "the shared ChatFeedMetrics scale instead of local literals",
)
require(
    "python3 tools/verify-chat-feed-skeleton.py" in WORKFLOW,
    "chat feed skeleton regression must run in the iOS gate",
)

print("chat-feed-skeleton: passed")
