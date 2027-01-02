#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(encoding="utf-8")
SIZING = (ROOT / "Sources" / "NativeChatRowSizing.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(encoding="utf-8")
SURFACE = (ROOT / "Sources" / "WeChatMessageCardCompatibility.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat layout stability verification failed: " + message)


require(
    "static let runGap: CGFloat = 17" in CHAT
    and "static let senderChangeGap: CGFloat = 18" in CHAT
    and "static let systemGap: CGFloat = 20" in CHAT
    and "static let metadataGap: CGFloat = 4" in CHAT
    and "static let timeGapTop: CGFloat = 26" in CHAT
    and "static let timeGapBottom: CGFloat = 20" in CHAT
    and "static let avatarGap: CGFloat = 9" in CHAT
    and "static let outerInset: CGFloat = 16" in CHAT,
    "adjacent messages, sender changes and system rows need one stable rhythm",
)
require(
    "static var cardWidth: CGFloat {" in SURFACE
    and "let typeScale = UIFontMetrics(forTextStyle: .body)" in SURFACE
    and "floor(min(available, base * requestedScale))" in SURFACE
    and "static var maxBubbleWidth: CGFloat" in CHAT
    and "UIFontMetrics(forTextStyle: .body)" in CHAT
    and "let wechatBaseline = min(292, max(220, L.width * 0.68))" in CHAT
    and "return min(available, max(220, wechatBaseline * requestedScale))" in CHAT
    and "static let cardPadding: CGFloat = 12" in SURFACE
    and "static let cardRadius: CGFloat = 14" in SURFACE
    and ".aspectRatio(1.91, contentMode: .fit)" in CHAT,
    "chat cards and text bubbles must adapt to available width and text size",
)
require(
    "if !usesPlainDefaultChatChrome {\n                    ZStack {\n                        NativeGlassControlMaterial()" in CHAT,
    "default chat wallpaper must keep WeChat-style plain time labels without a frame",
)
require(
    "fileprivate var invalidateSizeHandler: ((String) -> Void)?" in NATIVE
    and "func invalidateSize(for id: String)" in NATIVE
    and "rowSizes.remove([id])" in NATIVE
    and "nativeMessageController.invalidateSize(" in CHAT
    and "for: nativeMessageItemID(message)" in CHAT,
    "async image and card growth must invalidate native row height to prevent overlap",
)
require(
    "UIHostingConfiguration" not in NATIVE
    and "UIHostingController" not in NATIVE
    and "let nativeCell: (UICollectionView, IndexPath, Item) -> UICollectionViewCell?"
    in NATIVE
    and "let nativeSize: (Item, CGFloat) -> CGSize?" in NATIVE,
    "the chat timeline must have no SwiftUI row fallback",
)
require(
    "final class NativeChatRowSizeStore<ID: Hashable>" in SIZING
    and "final class NativeChatBubbleCell: UICollectionViewCell" in BUBBLE
    and "clipsToBounds = true" in BUBBLE
    and "contentView.clipsToBounds = true" in BUBBLE
    and "static func size(for model: NativeChatBubbleModel, width: CGFloat)" in BUBBLE
    and "override func layoutSubviews()" in BUBBLE,
    "chat rows need one cached geometry contract with hard row boundaries",
)
require(
    "case .media:\n            let gallery = model.galleryPaths.count > 1" in BUBBLE
    and "case .text:\n            titleLabel.isHidden = true" in BUBBLE
    and "case .system:\n            break" in BUBBLE
    and "case .file:" in BUBBLE
    and "case .card:" in BUBBLE
    and "let quoteHeight = Self.quoteHeight(" in BUBBLE
    and "let paragraph = NSMutableParagraphStyle()" in BUBBLE
    and "private static let readableBodyParagraphStyle: NSParagraphStyle =" in BUBBLE
    and "ChatFeedMetrics.bodyParagraphStyle" in BUBBLE
    and "normalizedChatParagraphs(expanded)" in CHAT
    and "imageView.frame = bubbleView.bounds" in BUBBLE
    and "mediaMetaLabel.frame = CGRect(" in BUBBLE
    and "imageView.contentMode = model.sticker ? .scaleAspectFit : .scaleAspectFill"
    in BUBBLE
    and "loadLinkPreview(model.linkURL)" in BUBBLE
    and "loadMapSnapshot(latitude: latitude, longitude: longitude)" in BUBBLE
    and "MKMapSnapshotter(options: options)" in BUBBLE
    and "model.latitude = point.lat" in CHAT
    and "contentView.clipsToBounds = true" in BUBBLE,
    "native image, video, file, link and map cards must keep disjoint fixed frames",
)
require(
    "premeasure(" not in NATIVE
    and "rowSizes.retainOnly(nextIDs)" in NATIVE,
    "history prefetch must size rows lazily and release geometry outside the window",
)
require(
    "timeLabel.adjustsFontForContentSizeCategory = true" in BUBBLE
    and "UIFontMetrics(forTextStyle: .caption1).scaledFont(" in BUBBLE
    and "let measured = (model.timeText as NSString).size(" in BUBBLE
    and "x: (width - bandWidth) / 2" in BUBBLE
    and "UIContentSizeCategory.didChangeNotification" in NATIVE
    and "self.rowSizes.removeAll()" in NATIVE
    and "collection.collectionViewLayout.invalidateLayout()" in NATIVE,
    "chat time separators must use native Dynamic Type and invalidate row geometry",
)
require(
    "model.sticker = nativeLooksLikeSticker(path: path, pixel: pixel)" in CHAT
    and "return sticker\n            ? ImageBubble.stickerSize(size)\n"
        "            : ChatMediaBubbleSizing.size(for: size)" in CHAT
    and "imageView.contentMode = model.sticker ? .scaleAspectFit : .scaleAspectFill"
    in BUBBLE
    and "StickerImageCache.decodeAsync(" in BUBBLE
    and "loadFileThumbnail(model.imagePath, name: model.title)" in BUBBLE
    and "QLThumbnailGenerator.Request(" in BUBBLE,
    "stickers and files must keep their dedicated native sizing and thumbnails",
)
require(
    "private let bodyTextView = UITextView()" in BUBBLE
    and "private func nativeBodyText(" in BUBBLE
    and "NSRegularExpression(" in BUBBLE
    and ".link: url" in BUBBLE
    and "shouldInteractWith URL: URL" in BUBBLE
    and "model.mentionsCurrentUser = message.mentionsUser(myId)" in CHAT
    and "case .pat:" in BUBBLE
    and "systemLabel.frame = layout.systemFrame" in BUBBLE
    and "systemFrame: systemFrame" in BUBBLE
    and "StarWhisperLine(" in CHAT
    and "wechatGroup: isGroup" in CHAT,
    "pat and starlight rows must keep their label in the visible text lane "
    "without an outer bubble frame",
)
require(
    "private static func nativeSystemText(" in BUBBLE
    and "let attributed = nativeSystemText(" in BUBBLE
    and "usesLightSystemInk: model.usesLightSystemInk" in BUBBLE
    and "([\"邀请\", \"加入了群聊\", \"加入\"], .systemGreen)" in BUBBLE
    and "([\"已成为朋友\", \"已成为好友\"], friendAccent)" in BUBBLE
    and "([\"移出\", \"退出\", \"踢出\", \"撤回\"]," in BUBBLE
    and "([\"解散\", \"删除\", \"拉黑\", \"黑名单\"], .systemRed)" in BUBBLE
    and "([\"禁言\", \"全员禁言\"], UIColor.systemOrange)" in BUBBLE
    and "([\"通话\", \"语音通话\", \"视频通话\"], .systemBlue)" in BUBBLE
    and "let highlightAlpha: CGFloat = friendWord" in BUBBLE
    and "color.withAlphaComponent(\n                            highlightAlpha" in BUBBLE,
    "native system and group events must color their semantic words",
)
require(
    "struct NativeChatQuoteModel" in BUBBLE
    and "private let quoteContainer = UIView()" in BUBBLE
    and "private func layoutQuote()" in BUBBLE
    and "private func loadQuoteImage(_ path: String)" in BUBBLE
    and "onOpenQuote?(quote)" in BUBBLE
    and "model.quote = nativeQuoteModel(quote)" in CHAT
    and "let sourceThumb: String" in CHAT
    and "let inlineSummary = normalizedQuoteSummary(" in CHAT
    and "quoteSourceSummary(source, kind: kind)" in CHAT
    and 'd["text"] = MessagePreviewCatalog.preview(' in CHAT
    and "quoteInspect = quoteInspectItem(" in CHAT,
    "quoted messages must render and open as native quote cards",
)
require(
    "private let timeMaterialView = UIVisualEffectView(effect: nil)" in BUBBLE
    and "systemUltraThinMaterialDark" in BUBBLE
    and "systemUltraThinMaterialLight" in BUBBLE
    and "timeLabel.backgroundColor = .clear" in BUBBLE
    and "timeMaterialView.frame = layout.timeFrame" in BUBBLE
    and "timeMaterialView.layer.cornerRadius = timeMaterialView.bounds.height / 2"
    in BUBBLE,
    "chat time separators must use the same frosted material as the composer",
)
require(
    "for (index, layer) in layers.enumerated()" in BUBBLE
    and "backing.frame = layer.frame" in BUBBLE
    and "photo.frame = layer.frame" in BUBBLE
    and "backing.layer.shadowPath = UIBezierPath(" in BUBBLE
    and "selectionView.image = selectionImage(" in BUBBLE
    and "selectionGlowView.layer.shadowOpacity = 0.08" in BUBBLE
    and "selectionGlowView.frame = contentView.bounds.insetBy(" in BUBBLE
    and "applySelectionVisual(" in BUBBLE
    and "statusLabel.text = model.failed" in BUBBLE
    and "model.deliveryText = mine" in CHAT
    and "model.asrBusy = asrBusy.contains(message.id)" in CHAT
    and "progressView.progress = Float(min(1, max(0, progress)))" in BUBBLE
    and "message.isCallRecord" in CHAT
    and "redialAsk = message" in CHAT,
    "native rows must cover multi-image, selection, receipts, failure, progress, ASR and calls",
)
require(
    "python3 tools/verify-chat-layout-stability.py" in WORKFLOW,
    "chat layout stability regression must remain in the iOS gate",
)
require(
    "override var isHighlighted: Bool" in BUBBLE
    and "override var isSelected: Bool" in BUBBLE
    and "backgroundConfiguration = .clear()" in BUBBLE
    and "collection.allowsSelection = false" in NATIVE,
    "scrolling over the bottom row must not commit UIKit's selected-cell flash",
)
require(
    "sphere: true, sphereIntensity: 1.45" not in CHAT
    and "sphereIntensity: 1.45" not in CHAT
    and ".shadow(color: Color.black.opacity(0.26), radius: 3, y: 1.4)" not in CHAT
    and "struct AvatarSphereFinish: View" in (
        ROOT / "Sources" / "Core.swift"
    ).read_text(encoding="utf-8")
    and "let gain = max(0, min(1.8, intensity))" in (
        ROOT / "Sources" / "Core.swift"
    ).read_text(encoding="utf-8"),
    "the active-chat header avatar must use the same clean WhatsApp photo "
    "material as conversation rows without a decorative shadow",
)
require(
    "private func updateEdgeBlurVisibility" in NATIVE
    and "updateEdgeBlurVisibility(scrollView, active: active)" in NATIVE
    and "private let edgeFeather = CAGradientLayer()" not in NATIVE
    and "updateViewportFeather" not in NATIVE
    and "updateEdgeFade" not in NATIVE
    and "UIAccessibility.isReduceMotionEnabled" in BUBBLE
    and "contentView.alpha = 1" in BUBBLE,
    "chat scrolling must keep text opacity stable without a viewport "
    "feather or per-cell brightness changes",
)
message_count_change = CHAT.split(
    ".onChange(of: messageTailRevision)", 1
)[1].split(".onChange(of: loading)", 1)[0]
require(
    "let next = gap <= 4 && !hasNewer" in CHAT
    and "!hasNewer && (wasAtBottom || atBottom)" in CHAT
    and ".onChange(of: hasNewer) { newer in\n"
        "            guard newer else { return }\n"
        "            atBottom = false\n"
        "            wasAtBottom = false\n"
        "        }" in CHAT
    and "guard atBottomNow else { return }" in message_count_change
    and "messages.last?.senderId == myId" not in message_count_change
    and "nativeMessageController.scrollToBottom(\n"
        "                animated: shouldAnimateAutomaticBottomScroll\n"
        "            )" in message_count_change,
    "incoming messages may follow the tail only while the user is actually "
    "within 4pt of the bottom; being the latest sender must never steal the anchor",
)
require(
    "private var messageTailRevision: String" in CHAT
    and r'"\(messages.count)|\(messages.last?.id ?? "")"' in CHAT
    and "private var deferredAutomaticTailPin = false" in CHAT
    and "if atBottomNow { deferredAutomaticTailPin = true }" in CHAT
    and "private func flushDeferredAutomaticTailPin()" in CHAT
    and "flushDeferredAutomaticTailPin()" in CHAT,
    "chat entry must follow a same-sized sliding message window and retain "
    "an automatic tail pin across first-frame settling",
)
require(
    "let hasOptimisticTail = !outbox.isEmpty\n"
    "            || !sendingMedia.isEmpty\n"
    "            || (sendingFileProgress != nil && !sendingFileName.isEmpty)\n"
    "        if !hasNewer || hasOptimisticTail {\n"
    "            items.append(NativeGroupItem(id: \"__bottom\", kind: .bottom))\n"
    "            items.append(NativeGroupItem(id: \"native-spacer\", kind: .spacer))\n"
    "        }" in CHAT,
    "a paginated browsing window must not render the composer's blank tail "
    "spacer between old messages and the next newer page",
)

print("chat-layout-stability: passed")
