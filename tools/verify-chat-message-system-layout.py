#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
TRANSLATION = (
    ROOT / "Sources" / "NativeMessageTranslation.swift"
).read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(encoding="utf-8")
GLYPH = (ROOT / "Sources" / "ComposerQSmileGlyph.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat rich-text verification failed: " + message)


require(
    "linked[range].font = pfStyled(size: richBaseFontSize, weight: .medium)" in CHAT
    and "linked[range].underlineStyle = .single" in CHAT
    and "private var richBaseFontSize: CGFloat" in CHAT
    and "seg.font = pfStyled(size: richBaseFontSize, weight: .medium)" in CHAT
    and "AdaptiveLinkColor.best(on: resolved)" in CHAT
    and "Color.dyn(0x0F8B65, 0x36CA95)" in CHAT
    and "seg.foregroundColor = bubblePrimaryInk" in CHAT,
    "links, mentions and code-like text must share one adaptive rich-text hierarchy",
)
require(
    'mine ? "mine" : "other"' in CHAT
    and 'senderNameUsesLightInk ? "light" : "adaptive"' in CHAT
    and "ChatTheme.preset.rawValue" in CHAT
    and "currentNickname" in CHAT
    and "currentUsername" in CHAT,
    "rich-text cache keys must include theme, direction, typography and mention identity",
)
require(
    "private func textLineSpacing(_ raw: String) -> CGFloat" in CHAT
    and "private func normalizedChatParagraphs(_ raw: String) -> String" in CHAT
    and "static var paragraphLineHeight: CGFloat" in CHAT
    and "max(22, ceil(bodyFont.lineHeight * 1.15))" in CHAT
    and "static var bodyTextLineSpacing: CGFloat" in CHAT
    and "max(0, paragraphLineHeight - bodyFont.lineHeight)" in CHAT
    and "ChatFeedMetrics.bodyTextLineSpacing" in CHAT
    and "paragraph.minimumLineHeight = paragraphLineHeight" in CHAT
    and "paragraph.maximumLineHeight = paragraphLineHeight" in CHAT
    and "paragraph.lineSpacing = 0" in CHAT
    and "paragraph.paragraphSpacing = 0" in CHAT
    and "paragraph.lineBreakStrategy = [.pushOut]" in CHAT
    and "let paragraph = ChatFeedMetrics.bodyParagraphStyle" in CHAT
    and "paragraphLineSpacing" not in CHAT
    and "paragraphSpacing:" not in CHAT
    and "private static let readableBodyParagraphStyle: NSParagraphStyle =\n"
        "        ChatFeedMetrics.bodyParagraphStyle" in BUBBLE
    and "case .text:" in BUBBLE
    and "let rect = (model.title as NSString).boundingRect(" in BUBBLE
    and "let s = normalizedChatParagraphs(" in CHAT
    and "padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)" in CHAT
    and "textWithInlineMetadata" not in CHAT
    and "MessageRowVisual" not in CHAT,
    "plain text, images and multi-image layout must remain on the stable baseline",
)
require(
    "ImageBubble(path: message.imagePath" in CHAT
    and "imagesGridBubble" in CHAT
    and "VideoBubble(message: message" in CHAT,
    "image, multi-image and video message rendering must remain unchanged",
)
require(
    ".saturation(stickerLook ? 1.025 : 1)" in CHAT
    and ".contrast(stickerLook ? 1.025 : 1)" in CHAT
    and CHAT.count(".compositingGroup()") >= 1
    and "scheme == .dark ? 0.30 : 0.14" in CHAT
    and "radius: stickerLook ? 9 : 7" in CHAT
    and "radius: 2.5" in CHAT,
    "transparent stickers must float with Apple-level contact and ambient depth",
)
require(
    "ImageBubble.thumb(box ?? CGSize(width: 150, height: 150))" in CHAT
    and "let normalized = ImageBubble.thumb(cached)" in CHAT
    and "ImageSizeCache.put(path, normalized)" in CHAT,
    "legacy oversized image cache values must be normalized before native row sizing",
)
require(
    "showsAvatar: true" in CHAT
    and "let isRunStart = pendingIsRunStart(p)\n        let showsAvatar = true" in CHAT
    and "return same ? ChatFeedMetrics.runGap : ChatFeedMetrics.senderChangeGap"
    in CHAT
    and "if mine {\n                Spacer().frame(width: ChatFeedMetrics.avatarGap)"
    in CHAT,
    "direct and group messages must share one stable avatar/name run hierarchy",
)
require(
    "var showsSenderName = true" in BUBBLE
    and "nameLabel.text = model.showsSenderName ? model.senderName : \"\""
    in BUBBLE
    and "if model.senderName.isEmpty || !model.showsSenderName" in BUBBLE
    and "showsSenderName: !sender.isEmpty" in CHAT
    and "nameLabel.numberOfLines = 1" in BUBBLE
    and "nameLabel.lineBreakMode = .byTruncatingTail" in BUBBLE
    and "ceil(ChatFeedMetrics.senderFont.lineHeight) + 3" in BUBBLE
    and "nameLabel.layer.shadowOpacity = 0" in BUBBLE
    and "online: false" in BUBBLE
    and "QQLevelBadge(level: senderQQLevel" not in CHAT
    and "avatarView.isAccessibilityElement = !model.senderName.isEmpty" in BUBBLE
    and "avatarView.accessibilityLabel = model.senderName" in BUBBLE
    and "onAvatarTap: { [self] id in\n                openAvatar(id)"
    in CHAT,
    "group messages must show one clean single-line sender label at each run "
    "start, with a flat avatar and no online dot, level badge or text shadow",
)
require(
    CHAT.count("NativeMediaGlassSurface") <= 15
    and "NativeGlassControlMaterial()" in CHAT
    and "ChatMediaCardMetrics.radius" in CHAT,
    "per-row timestamps and media controls must use the lightweight system chrome",
)
require(
    "private func albumContainer<Content: View>" in CHAT
    and CHAT.count("albumContainer {") == 1
    and "private func albumStack(_ paths: [String]) -> some View" in CHAT
    and "ChatAlbumStackLayout.layers(" in CHAT
    and "stackedMultiImageGlass" not in CHAT
    and ".rotation3DEffect(" not in CHAT
    and "ChatMediaCardMetrics.border" in CHAT
    and "ChatMediaCardMetrics.shadow" in CHAT,
    "single images and multi-image album stacks must share one clean system "
    "photo surface without a grid or 3D gimmick",
)
require(
    "private struct ChatHeaderButtonStyle: ButtonStyle" in CHAT
    and "? ink.opacity(0.09)" in CHAT
    and "opacity(configuration.isPressed ? 0.72 : 1)" in CHAT
    and "ChatHeaderButtonStyle(ink: adaptiveTopAccent)" in CHAT
    and ".scaleEffect(\n"
        "                configuration.isPressed && !reduceMotion ? 0.95 : 1\n"
        "            )" in CHAT[
        CHAT.index("private struct ChatHeaderButtonStyle"):
        CHAT.index("private struct ComposerSendButtonStyle")
    ]
    and ".interactiveSpring(" in CHAT[
        CHAT.index("private struct ChatHeaderButtonStyle"):
        CHAT.index("private struct ComposerSendButtonStyle")
    ],
    "chat header glass controls must use native dimming plus a restrained "
    "iMessage press rebound",
)
header_block = CHAT[
    CHAT.index("private var messagesChatHeader: some View"):
    CHAT.index("private var chatTopNavigation: AnyView")
]
require(
    "static let messagesHeaderMinHeight: CGFloat = 44" in CHAT
    and "messagesBackUnreadControl(action: back)" in header_block
    and "private func messagesBackUnreadControl(" in CHAT
    and 'Image(systemName: "chevron.left")' in CHAT
    and "Text(UnreadBadgeText.value(count))" in CHAT
    and "private var adaptiveTopAccent: Color {\n"
        "        adaptiveTopInk\n"
        "    }" in CHAT
    and 'Image(systemName: "video")\n'
        "                        .font(.system(size: 17, weight: .semibold))"
    in header_block
    and "minHeight: ChatChromeMetrics.messagesHeaderMinHeight,\n"
        "            alignment: .center" in header_block
    and "VStack(spacing: 4)" in header_block
    and "messagesChatAvatar" in header_block
    and "ChatChromeMetrics.headerAvatar" in header_block
    and "messagesIdentityGlass(" in header_block
    and ".frame(height: 29)" in header_block
    and "HStack(spacing: 5)" in header_block
    and "Text(title)" in header_block
    and "NativeUltraThinFrostedSurface(" in header_block,
    "the Messages header must keep one native navigation row with monochrome "
    "interactive glass back and video controls while centering a 58pt "
    "identity portrait above a separate Liquid Glass name capsule",
)
require(
    "shape.fill(ChatTheme.bubbleMine)" in CHAT
    and "shape.fill(ChatTheme.bubbleOther)" in CHAT
    and "bubbleGloss" not in CHAT
    and "bubbleShade" not in CHAT
    and "bubbleIridescent" not in CHAT
    and ".fill(C.cardBg)" in CHAT,
    "message surfaces must stay opaque and stable across wallpaper and theme "
    "changes, with received bubbles using the shared clean flat system fill",
)
require(
    "case \"translate\":" in CHAT
    and "startMessageTranslation(_ m: Message)" in CHAT
    and "NativeMessageTranslationOverlay(" in CHAT
    and "import Translation" in TRANSLATION
    and "case english = \"en\"" in TRANSLATION
    and "case french = \"fr\"" in TRANSLATION
    and "case japanese = \"ja\"" in TRANSLATION
    and "TranslationSession.Configuration(" in TRANSLATION
    and ".translationTask(configuration)" in TRANSLATION
    and "session.prepareTranslation()" in TRANSLATION
    and "session.translate(" in TRANSLATION
    and "API.shared.scanTranslate(" in TRANSLATION
    and "import AVFoundation" in TRANSLATION
    and "AVSpeechSynthesizer" in TRANSLATION
    and "TranslationSpeechController" in TRANSLATION
    and "speech.toggle(" in TRANSLATION
    and "speaker.wave.2.fill" in TRANSLATION
    and 'Tr("停止朗读")' in TRANSLATION
    and 'Tr("朗读")' in TRANSLATION
    and "NativeMediaGlassSurface(" in TRANSLATION
    and "private var messagesChatHeader: some View" in CHAT
    and "static let headerAvatar: CGFloat = 58" in CHAT
    and "NativeTopBlurMask(" in CHAT
    and "? 1\n                            : CGFloat(chatHeaderBlurProgress)" in CHAT,
    "chat long-press translation must use Apple Translation on iOS 18+, "
    "support English, French and Japanese with a native glass result panel "
    "and dynamic replay plus native AVSpeechSynthesizer read-aloud, while "
    "the Messages header keeps a 58pt avatar and "
    "progressive blur through the top safe area",
)
require(
    "var isLayoutSpacer: Bool" in BUBBLE
    and 'id == "__bottom" || id == "native-spacer"' in BUBBLE
    and "let layoutSpacer = model.isLayoutSpacer" in BUBBLE
    and "systemLabel.isHidden = layoutSpacer" in BUBBLE
    and "let systemFrame = model.isLayoutSpacer\n                ? .zero" in BUBBLE,
    "composer-clearance rows must reserve height without painting two empty "
    "system-message capsules over the wallpaper",
)
jump_start = CHAT.index(
    "if !atBottomNow\n"
    "                && chatJumpCapsuleVisible\n"
    "                && !(isStarWorld && newsMode)"
)
JUMP = CHAT[jump_start:CHAT.index(".zIndex(55)", jump_start)]
require(
    "private func jumpToFirstUnread()" in CHAT
    and "let moved = nativeMessageController.scrollToID(" in CHAT
    and "if moved { return }" in CHAT
    and "private func scrollToLatestConversation()" in CHAT
    and "if nativeMessageController.scrollToBottom(animated: true)" in CHAT
    and "scroll.contentSize.height - scroll.bounds.height" in CHAT
    and "private var chatJumpPillHeight: CGFloat" in CHAT
    and "L.width > L.height ? 38 : 44" in CHAT
    and "private var chatJumpTrailingInset: CGFloat" in CHAT
    and "private func revealChatJumpCapsule(" in CHAT
    and "private func hideChatJumpCapsule()" in CHAT
    and "hideAfter: 4_500_000_000" in CHAT
    and "hideAfter: 2_200_000_000" in CHAT
    and "chatJumpCapsuleVisible" in JUMP
    and 'Image(systemName: "chevron.down")' in JUMP
    and JUMP.count('Image(systemName: "chevron.down")') == 1
    and ".rotationEffect(" in JUMP
    and "chatJumpTargetIsAbove" in JUMP
    and "let targetIsAbove: Bool" in CHAT
    and "targetIsAbove = firstUnread < currentTop" in CHAT
    and "chatJumpTargetIsAbove = targetIsAbove" in CHAT
    and "minWidth: 66" in JUMP
    and ".padding(.vertical, 4)" in JUMP
    and "chevron.up" not in JUMP
    and "NativeMediaGlassSurface(" in JUMP
    and "Capsule(style: .continuous)" in JUMP
    and "chatUnreadJumpCount > 0" in JUMP
    and 'Tr("未读消息")' in JUMP
    and 'Tr("回到最新消息")' in JUMP
    and "jumpToFirstUnread()" in JUMP
    and "scrollToLatestConversation()" in JUMP
    and ".padding(.trailing, chatJumpTrailingInset)" in JUMP
    and JUMP.count("Spacer(minLength: 0)") >= 3
    and ".padding(.bottom, chatFloatingControlBottomInset)" not in JUMP
    and "chatJumpWallShape" not in CHAT,
    "the chat jump control must appear only transiently after the reader "
    "leaves the bottom or a new message arrives as one floating native glass "
    "capsule; its single arrow points toward the oldest unread message, "
    "rotating down for newer messages and up for unread messages above the "
    "visible viewport",
)
require(
    "struct ComposerQSmileGlyph: View" in GLYPH
    and "ComposerQSmileGlyph(color: ink)" in CHAT
    and "struct ComposerFiveBarMicGlyph: View" in GLYPH
    and "ComposerFiveBarMicGlyph(color: adaptiveMicInk)" in CHAT
    and 'face.smiling' not in CHAT
    and 'Image(systemName: "keyboard")' in CHAT
    and 'Image(systemName: "mic")' not in CHAT
    and 'Image(systemName: armed ? "checkmark" : "arrow.up")'
    in (ROOT / "Sources" / "ChatComposerField.swift").read_text(
        encoding="utf-8"
    ),
    "the composer must restore the original Xingyan ghost grimace and use "
    "its five vertical-bar voice glyph before the iMessage blue send arrow",
)
require(
    "private struct FullScreenTextDocument: Identifiable" in CHAT
    and "private struct FullScreenTextReader: View" in CHAT
    and "private func openFullScreenText(_ message: Message) -> Bool" in CHAT
    and "private func presentFullScreenText(_ text: String)" in CHAT
    and 'label: "全屏阅读"' in CHAT
    and ".fullScreenCover(item: $fullTextDocument)" in CHAT
    and "Text(document.text)" in CHAT
    and ".multilineTextAlignment(.center)" in CHAT
    and "minHeight: max(0, geo.size.height - 134)" in CHAT
    and "alignment: .center" in CHAT
    and "if !openFullScreenText(message)" in CHAT,
    "QQ-style full-screen text reading must open from the text bubble and "
    "long-press menu with centered typography, copying and native dismissal",
)
require(
    "private var isFriendAcceptedPrompt: Bool" in CHAT
    and "private var friendPromptAccent: Color" in CHAT
    and "private var friendPromptSurface: LinearGradient" in CHAT
    and "private var friendPromptDetailInk: Color" in CHAT
    and "Color(hex: 0x72DFC0)" in CHAT
    and "Color(hex: 0x177A64)" in CHAT
    and 'if let comma = raw.range(of: "，")' in CHAT
    and "return friendPromptAccent" in CHAT
    and "let friendAccepted = !pat" in BUBBLE
    and "UIColor(hex: 0x72DFC0)" in BUBBLE
    and "UIColor(hex: 0x177A64)" in BUBBLE
    and "let highlightAlpha: CGFloat = friendWord" in BUBBLE,
    "the newly accepted friend system prompt must remove duplicated copy "
    "and use a restrained jade/mint semantic palette with independent "
    "light and dark hierarchy",
)
require(
    "private func startHeaderVideoCall()" in CHAT
    and CHAT.count("startHeaderVideoCall()") >= 3
    and 'app.show(Tr("你已屏蔽对方，无法发起视频通话"))' in CHAT
    and "startRealCall(video: true)" in CHAT[
        CHAT.index("private func startHeaderVideoCall()"):
        CHAT.index("private func startRealCall(video: Bool)")
    ]
    and CHAT.count(".zIndex(3)") >= 2
    and CHAT.count(".zIndex(1)") >= 1,
    "the portrait and landscape Messages header video buttons must keep "
    "their hit layer above the centered identity control and report a "
    "blocked-contact reason instead of silently doing nothing",
)
require(
    "python3 tools/verify-chat-message-system-layout.py" in WORKFLOW,
    "chat rich-text regression must run in the iOS gate",
)

print("chat-message-system-layout: passed")
