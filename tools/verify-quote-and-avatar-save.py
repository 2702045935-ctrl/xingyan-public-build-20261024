#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "ProfileEditNew.swift").read_text(encoding="utf-8")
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
require(
    "quoteTextLabel.numberOfLines = 8" in BUBBLE
    and "quoteTextLabel.lineBreakMode = .byTruncatingTail" in BUBBLE
    and "private static func quoteHeight(_ model: NativeChatBubbleModel,\n                                    width: CGFloat)" in BUBBLE
    and "let textBubbleWidth = quoteBlock > 0" in BUBBLE
    and "Tr(\"查看全文\")" in BUBBLE
    and ".lineLimit(8)" in CHAT[
        CHAT.index("private func quotedTextBubble"):
        CHAT.index("private func quoteThumbnail")
    ]
    and ".lineLimit(2)" not in CHAT[
        CHAT.index("private func quotedTextBubble"):
        CHAT.index("private func quoteThumbnail")
    ],
    "quoted messages must show their complete text and grow to fit",
)
require(
    "func uploadAvatar(_ image: UIImage) async throws -> String" in API
    and "func updateMyAvatar(_ url: String) async throws -> User?" in API
    and "timeout: 12" in API
    and ".prefix(2)" in API
    and "API.shared.uploadAvatar(image)" in PROFILE
    and "API.shared.updateMyAvatar(url)" in PROFILE
    and "avatarState = .failed(" in PROFILE
    and "avatarMutationTask" not in PROFILE,
    "avatar saving must use a dedicated bounded upload and confirmation path",
)
require(
    "python3 tools/verify-quote-and-avatar-save.py" in WORKFLOW,
    "quote and avatar save regressions must stay in the iOS gate",
)

print("quote-avatar-save: passed")
