#!/usr/bin/env python3
import re
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
THEMES = (ROOT / "Sources" / "ChatThemes.swift").read_text(encoding="utf-8")
SHOP = (ROOT / "Sources" / "ShopLink.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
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
    "if let link = linkMessageURL" in CHAT
    and "sharedLinkBubble(link)" in CHAT
    and "messageLinkCard(link)" in CHAT
    and "onOpenWeb?(link)" in CHAT,
    "standalone and shared links must render as tappable message cards",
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
    "model.style = .card" in CHAT
    and "model.linkURL = url.absoluteString" in CHAT
    and "let urls = nativeAllWebURLs(message.body)" in CHAT
    and "RichText.allowsInlineLinkification(message.body)" in CHAT
    and "detector?.matches(" in CHAT
    and "handleNativeMessageTap" in CHAT
    and "web = WebURL(url: url)" in CHAT
    and "attributed.addAttributes([" in BUBBLE
    and ".link: url" in BUBBLE
    and "loadLinkPreview(model.linkURL)" in BUBBLE
    and "ChatWebLinkPreviewStore.shared.preview(for: url)" in BUBBLE,
    "linked share copy must use the native clickable preview card",
)
require(
    "static func allowsInlineLinkification(_ text: String) -> Bool" in CORE
    and "static func allowsInlineLinkDetection(_ text: String) -> Bool" in CORE
    and "trimmed.count <= 240" in CORE
    and "lineBreaks <= 4" in CORE
    and "private static let inlineLinkCandidateRegex" in BUBBLE
    and "let allowsInlineLinks = Self.hasInlineLinkCandidate(raw)" in BUBBLE
    and "let usesLinkTextView = Self.hasInlineLinkCandidate(model.title)" in BUBBLE
    and "bodyTextView.dataDetectorTypes = usesLinkTextView ? [.link] : []" in BUBBLE
    and "allowsLinks: Bool = true" in CHAT
    and "allowsLinks: allowsLinks" in CHAT,
    "plain text must bypass TextKit while URL tokens remain clickable",
)
require(
    "private func messageLinkCard(_ url: URL)" in CHAT
    and 'Text(Tr("网页链接"))' in CHAT
    and 'Image(systemName: "arrow.up.right")' in CHAT
    and "Text(richBody(message.body))" in CHAT,
    "link cards must preserve message chrome while inline text links remain inline",
)
require(
    ".aspectRatio(1.91, contentMode: .fit)" in CHAT
    and "private struct ChatLinkCardPressStyle: ButtonStyle" in CHAT
    and 'Text(Tr("网页链接"))' in CHAT
    and "let previewSide = NativeChatCardMetrics.linkPreview" in BUBBLE
    and "static let linkPreview: CGFloat = 56" in BUBBLE
    and "static let linkHeight: CGFloat = 80" in BUBBLE
    and "UIColor(ChatMessageSurface.cardBorder)" in BUBBLE,
    "native and fallback link cards must use the same mature hierarchy: "
    "real preview, concise title, two-line summary and shared surface edge",
)
require(
    "private var bubbleLinkInk: Color" in CHAT
    and "enum AdaptiveLinkColor" in THEMES
    and "static let onDarkBubble = UIColor.white" in THEMES
    and "static let onLightBubble = UIColor(hex: 0x001133)" in THEMES
    and "return lightContrast >= darkContrast ? onDarkBubble : onLightBubble" in THEMES
    and "AdaptiveLinkColor.best(on: resolved)" in CHAT
    and ": AdaptiveLinkColor.best(on: bubbleColor)" in BUBBLE
    and "linkColor: linkInk" in BUBBLE
    and "bodyTextView.linkTextAttributes" in BUBBLE
    and ".underlineStyle: NSUnderlineStyle.single.rawValue" in BUBBLE,
    "links must choose high contrast from the actual themed bubble color",
)
require(
    "primaryInk: ChatTheme.ink" in CHAT
    and "secondaryInk: ChatTheme.secondary" in CHAT
    and "linkInk: ChatTheme.link" in CHAT
    and "primaryInk: bubblePrimaryInk" not in CHAT
    and "secondaryInk: bubbleSecondaryInk" not in CHAT
    and "linkInk: bubbleLinkInk" not in CHAT,
    "link cards must use their own card-surface contrast on both message sides",
)
require(
    "ExternalLinkRouter.openWithFallback(url)" in CHAT
    and "static func openWithFallback(" in SHOP
    and "UIApplication.shared.open(url, options: [:]) { opened in" in SHOP
    and "Task { @MainActor in onFailure(url) }" in SHOP
    and "ExternalLinkRouter.openWithFallback(u, onFailure: inApp)" in SHOP,
    "marketplace links must fall back to the in-app browser when the system app refuses",
)
require(
    "(?:https?://|www\\\\.)[A-Za-z0-9._~:/?#@!$&'*+,;=%\\\\[\\\\]-]+" in CORE
    and "(?:/[A-Za-z0-9._~:/?#@!$&'*+,;=%\\\\[\\\\]-]*)?" in CORE
    and 'let full = token.lowercased().hasPrefix("http") ? token : "https://" + token' in CORE
    and "[^\\\\s，。、）)】」]+" not in CORE,
    "inline links must stop at Chinese share copy instead of styling the whole message",
)
sample = "7.89 复制打开抖音，看看【作品】 https://v.douyin.com/iRABC123/ 立即观看"
match = re.search(
    r"(?:https?://|www\.)[A-Za-z0-9._~:/?#@!$&'*+,;=%\[\]-]+",
    sample,
)
require(
    match is not None
    and match.group(0) == "https://v.douyin.com/iRABC123/"
    and match.start() > 0
    and match.end() < len(sample),
    "a Douyin share URL must remain inline while surrounding copy stays plain text",
)
require(
    "final class ChatWebLinkPreviewStore" in CHAT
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
