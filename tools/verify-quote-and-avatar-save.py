#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "ProfileEditNew.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("quote/avatar verification failed: " + message)


require(
    "tap.require(toFail: quoteTap)" in BUBBLE
    and "quoteTap.cancelsTouchesInView = true" in BUBBLE
    and "quoteInspect = quoteInspectItem(for: quote)" in CHAT
    and "private func quoteInspectItem(for quote: QuoteRef)" in CHAT
    and "case \"text\":\n                fullText = source.body" in CHAT
    and "case \"link\":\n                fullText = nativeReadableText(" in CHAT,
    "quote taps must open the original message without the bubble tap stealing the gesture",
)
quote_cover = CHAT[
    CHAT.index(".fullScreenCover(item: $quoteInspect)"):
    CHAT.index(".sheet(isPresented: $showStarTargets)")
]
quote_sheet = CHAT[
    CHAT.index("struct QuoteInspectView: View"):
    CHAT.index("enum MessageDeliveryState")
]
require(
    ".fullScreenCover(item: $quoteInspect)" in CHAT
    and ".sheet(item: $quoteInspect)" not in CHAT
    and ".presentationDetents" not in quote_cover
    and "GeometryReader { proxy in" in quote_sheet
    and "let landscape = proxy.size.width > proxy.size.height" in quote_sheet
    and "private func portraitLayout(" in quote_sheet
    and "private func landscapeLayout(" in quote_sheet
    and ".frame(maxWidth: 560)" not in quote_sheet
    and "private func quoteCard(" not in quote_sheet
    and "RoundedRectangle(cornerRadius: 22" not in quote_sheet
    and "quoteImage(\n                    height:" in quote_sheet
    and ".statusBarHidden(true)" in quote_sheet
    and ".persistentSystemOverlays(.hidden)" in quote_sheet
    and "private var topBar: some View" in quote_sheet
    and "private var actions: some View" in quote_sheet,
    "quoted messages must open on a responsive edge-to-edge full-screen "
    "canvas like WeChat, without a centered rounded modal card",
)
require(
    "quoteTextLabel.numberOfLines = 0" in BUBBLE
    and "quoteTextLabel.lineBreakMode = .byWordWrapping" in BUBBLE
    and "private static func quoteHeight(_ model: NativeChatBubbleModel,\n                                    width: CGFloat)" in BUBBLE
    and "let textBubbleWidth = quoteBlock > 0" in BUBBLE
    and "min(rect.height, body.lineHeight * 8)" not in BUBBLE
    and ".lineLimit(2)" not in CHAT[
        CHAT.index("private func quotedTextBubble"):
        CHAT.index("private func quoteThumbnail")
    ],
    "quoted messages must show their complete text and grow to fit",
)
require(
    "func uploadAvatar(_ image: UIImage) async throws -> String" in API
    and "func updateMyAvatar(_ url: String) async throws -> User?" in API
    and "uploadRawJPEG(data, timeout: 30)" in API
    and "timeout: attempt == 0 ? 10 : 8" in API
    and ".prefix(2)" in API
    and "stageLocalAvatarPreview(image)" in PROFILE
    and "avatarState = .localPending(" in PROFILE
    and "app.markMyAvatarPending(path: localPath)" in PROFILE
    and "API.shared.uploadAvatar(image)" in APP
    and "API.shared.updateMyAvatar(url)" in APP
    and "func schedulePendingMyAvatarSync()" in APP
    and "avatarMutationTask" not in PROFILE,
    "avatar saving must persist locally first and use the AppState bounded "
    "upload/confirmation retry path",
)
require(
    "python3 tools/verify-quote-and-avatar-save.py" in WORKFLOW,
    "quote and avatar save regressions must stay in the iOS gate",
)

print("quote-avatar-save: passed")
