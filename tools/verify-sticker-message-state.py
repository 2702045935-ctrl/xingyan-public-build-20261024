#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("sticker message state verification failed: " + message)


require(
    "private func sendSticker(_ raw: String)" in CHAT
    and 'send(kind: "sticker", content: path)' in CHAT
    and 'case "sticker": return "[动画表情]"' in CHAT
    and 'case "sticker":\n            model.style = .media' in CHAT
    and "model.sticker = true" in CHAT
    and "StickerBubble(path: message.body)" in CHAT
    and "struct StickerBubble: View" in MEDIA,
    "animated stickers must use their own sticker kind and local optimistic bubble",
)
require(
    "case 'sticker': return '[动画表情]'" in SERVER
    and "message.kind === 'sticker'" in SERVER
    and "sticker: stickerPreview || undefined" in SERVER
    and "stickerPreview" in SERVER,
    "the server must preserve sticker semantics and expose the preview asset",
)
require(
    "var sticker: String?" in API
    and "previewStickerPath:" in CHATS
    and 'kind == "sticker"' in CHATS
    and "var previewStickerPath: String" in ROW
    and "private let previewStickerView = UIImageView()" in ROW
    and "private func loadStickerPreview(_ path: String)" in ROW
    and "StickerImageCache.decodeAsync(" in ROW
    and "previewStickerView.startAnimating()" in ROW,
    "only sticker previews in the conversation list must animate",
)
require(
    'case "image":\n            model.style = .media' in CHAT
    and "ImageBubble(path: message.imagePath" in CHAT,
    "ordinary images must remain image messages rather than animated stickers",
)

print("sticker-message-state: passed")
