#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "ProfileEditNew.swift").read_text(encoding="utf-8")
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
    "@State private var avatarMutationTask: Task<Void, Never>?" in PROFILE
    and "40_000_000_000" in PROFILE
    and "avatarMutationTask?.cancel()" in PROFILE
    and "avatarState = .failed(" in PROFILE
    and ".onDisappear {\n            avatarMutationTask?.cancel()" in PROFILE,
    "avatar saving must keep a bounded mutation state and never leave the toolbar spinning",
)
require(
    "python3 tools/verify-quote-and-avatar-save.py" in WORKFLOW,
    "quote and avatar save regressions must stay in the iOS gate",
)

print("quote-avatar-save: passed")
