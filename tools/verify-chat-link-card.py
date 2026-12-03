#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat link card verification failed: " + message)


require(
    "private var standaloneWebURL: URL?" in CHAT
    and "!raw.contains(where: { $0.isWhitespace })" in CHAT
    and "!RichText.looksBadLink(url)" in CHAT,
    "only a safe standalone web URL may become a chat link card",
)
require(
    "if let link = standaloneWebURL" in CHAT
    and "messageLinkCard(link)" in CHAT
    and "onOpenWeb?(link)" in CHAT,
    "standalone links must render as a tappable message card",
)
require(
    "private var linkMessageURL: URL?" in CHAT
    and 'for key in ["url", "link", "href"]' in CHAT
    and "NSDataDetector(" in CHAT
    and "} else if let url = linkMessageURL {\n                tappableLinkCard(url)"
    in CHAT,
    "shared link messages and URL payloads must never fall back to inert text",
)
require(
    "private func messageLinkCard(_ url: URL)" in CHAT
    and 'Text(Tr("网页链接"))' in CHAT
    and 'Image(systemName: "arrow.up.right")' in CHAT
    and "Text(richBody(message.body))" in CHAT,
    "link cards must preserve message chrome while inline text links remain inline",
)
require(
    "private final class ChatWebLinkPreviewStore" in CHAT
    and "og:title" in CHAT
    and "og:description" in CHAT
    and "og:image" in CHAT
    and "twitter:image" in CHAT
    and "CGImageSourceCreateThumbnailAtIndex" in CHAT
    and "Image(uiImage: image)" in CHAT
    and "URLSession.shared.data(for: request)" in CHAT,
    "link cards must fetch, downsample and render the destination site's real preview",
)
require(
    "python3 tools/verify-chat-link-card.py" in WORKFLOW,
    "chat link card regression must run in the iOS gate",
)

print("chat-link-card: passed")
