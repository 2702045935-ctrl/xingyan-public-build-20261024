#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
EFFECT = (ROOT / "Sources" / "PatStarlightEffect.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("pat starlight link verification failed: " + message)


require(
    "struct PatStarlightPlayback: Identifiable, Equatable" in EFFECT
    and "let from: CGPoint?" in EFFECT
    and "let to: CGPoint?" in EFFECT
    and "resolvedEndpoints(" in EFFECT
    and "CAEmitterLayer()" in EFFECT
    and "CAKeyframeAnimation(keyPath: \"position\")" in EFFECT
    and "move.path = path.cgPath" in EFFECT
    and "UIAccessibility.isReduceMotionEnabled" in EFFECT
    and "scheduleCleanup(for:" in EFFECT
    and "effectLayers.forEach { $0.removeFromSuperlayer() }" in EFFECT
    and "move.beginTime = now + 0.02 + Double(index) * 0.035" in EFFECT,
    "pat starlight must link two concrete avatar points with a restrained, "
    "bounded native path and sparkle bloom",
)
require(
    "func avatarFrameInWindow() -> CGRect?" in CELL
    and "avatarView.convert(avatarView.bounds, to: nil)" in CELL
    and "func avatarFrameInWindow(for id: String) -> CGRect?" in TIMELINE
    and "collection.cellForItem(at: indexPath)" in TIMELINE
    and "cell.avatarFrameInWindow()" in TIMELINE,
    "the chat timeline must expose the real on-screen avatar frame for a "
    "specific message",
)
require(
    "@State private var patStarlightPlayback: PatStarlightPlayback?" in CHAT
    and "PatStarlightOverlay(playback: playback)" in CHAT
    and "avatarAnchor(for: ev.patFrom)" in CHAT
    and "avatarAnchor(for: ev.patTo)" in CHAT
    and "let target = anchorMessageID.flatMap(avatarPoint(for:))" in CHAT
    and "from: avatarAnchor(for: myId)" in CHAT
    and "to: target" in CHAT
    and "anchorMessageID: item.id" in CHAT
    and "anchorMessageID: message.id" in CHAT,
    "outgoing and incoming pats must connect the actual sender and target "
    "avatars instead of using a generic centered burst",
)

print("pat-starlight-link: passed")
