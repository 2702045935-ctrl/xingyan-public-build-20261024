#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SURFACE = (ROOT / "Sources" / "WeChatMessageCardCompatibility.swift").read_text(
    encoding="utf-8"
)
CARD = (ROOT / "Sources" / "WeChatMessageCards.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
RED_PACKET = (ROOT / "Sources" / "RedPacket.swift").read_text(encoding="utf-8")
SHOP = (ROOT / "Sources" / "ShopLink.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat card system verification failed: " + message)


require(
    "static var cardWidth: CGFloat {" in SURFACE
    and "UIFontMetrics(forTextStyle: .body)" in SURFACE
    and "let available = max(" in SURFACE
    and "floor(min(available, base * requestedScale))" in SURFACE
    and "static let cardPadding: CGFloat = 12" in SURFACE
    and "static let cardRadius: CGFloat = 14" in SURFACE
    and "static let innerRadius: CGFloat = 10" in SURFACE
    and "static let mediaRadius: CGFloat = 10" in SURFACE
    and "static let compactHeight: CGFloat = 68" in SURFACE,
    "all native chat cards must share one responsive measured size system",
)
require(
    "width: CGFloat = ChatMessageSurface.cardWidth" in CARD
    and "padding: CGFloat = ChatMessageSurface.cardPadding" in CARD
    and "cornerRadius: ChatMessageSurface.cardRadius" in CARD
    and ".stroke(ChatMessageSurface.cardBorder" in CARD,
    "the shared message card must use the Apple surface tokens",
)
require(
    "width: ChatMessageSurface.cardWidth" in CHAT
    and "width: min(maxBubbleWidth, ChatMessageSurface.cardWidth)" in CHAT
    and "width: min(ChatMessageSurface.cardWidth, maxBubbleWidth)" in CHAT
    and "cornerRadius: ChatMessageSurface.innerRadius" in CHAT
    and "struct CallRecordBubble" in CHAT,
    "location, transfer, gift, file, quote and call cards must share width and radius",
)
require(
    "width: ChatMessageSurface.cardWidth" in RED_PACKET
    and "cornerRadius: ChatMessageSurface.cardRadius" in RED_PACKET,
    "red packet cards must share the same card geometry",
)
require(
    "ChatMessageSurface.mediaRadius" in SHOP,
    "shop link media must share the card media radius",
)
require(
    "python3 tools/verify-chat-card-system.py" in WORKFLOW,
    "the unified chat card system must stay in the iOS build gate",
)

print("chat-card-system: passed")
