#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
EFFECT = (ROOT / "Sources" / "StickerEffectOverlay.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("sticker fullscreen effect verification failed: " + message)


require(
    "enum StickerFullscreenEffect: String, Equatable" in EFFECT
    and "case bomb" in EFFECT
    and "case firework" in EFFECT
    and "case confetti" in EFFECT
    and "case hearts" in EFFECT
    and "case petals" in EFFECT
    and "case balloons" in EFFECT
    and "case stars" in EFFECT
    and "case gift" in EFFECT
    and "case bubbles" in EFFECT
    and "case rainbow" in EFFECT
    and "case snow" in EFFECT
    and "case music" in EFFECT
    and "case fire" in EFFECT
    and "static func detect(" in EFFECT
    and 'compact == "💣"' in EFFECT
    and 'compact == "💥"' in EFFECT
    and 'compact == "[炸弹]"' in EFFECT
    and 'compact == "❤"' in EFFECT
    and 'compact == "🌹"' in EFFECT
    and 'compact == "🎈"' in EFFECT
    and 'compact == "✨"' in EFFECT
    and 'compact == "🎁"' in EFFECT
    and 'compact == "🫧"' in EFFECT
    and 'compact == "🌈"' in EFFECT
    and 'compact == "❄"' in EFFECT
    and 'compact == "🎵"' in EFFECT
    and 'compact == "🔥"' in EFFECT
    and "components(separatedBy: .whitespacesAndNewlines)" in EFFECT
    and "全屏动效只由单条表情触发" in EFFECT
    and "stickerPath" in EFFECT,
    "only standalone effect emoji or matching sticker assets may select one of "
    "the thirteen fullscreen effects",
)
require(
    "CAEmitterLayer" in EFFECT
    and "CAEmitterCell" in EFFECT
    and "CAGradientLayer" in EFFECT
    and "CAKeyframeAnimation" in EFFECT
    and "emitter.birthRate = 0" in EFFECT
    and "schedule(after: 0.11, token: token)" in EFFECT,
    "fullscreen effects must use native Core Animation emitters and keyframes "
    "with bounded birth",
)
require(
    "static let petal: CGImage = makePetal()" in EFFECT
    and "static let balloon: CGImage = makeBalloon()" in EFFECT
    and "static let star: CGImage = makeStar()" in EFFECT
    and "static let bubble: CGImage = makeBubble()" in EFFECT
    and "static let snowflake: CGImage = makeSnowflake()" in EFFECT
    and "static let musicNote: CGImage = makeMusicNote()" in EFFECT
    and "private func playPetals(token: UUID)" in EFFECT
    and "private func playBalloons(token: UUID)" in EFFECT
    and "private func playStars(token: UUID)" in EFFECT
    and "private func playGift(token: UUID)" in EFFECT
    and "private func makeGiftBoxLayer() -> CALayer" in EFFECT
    and "private func playBubbles(token: UUID)" in EFFECT
    and "private func playRainbow(token: UUID)" in EFFECT
    and "private func playSnow(token: UUID)" in EFFECT
    and "private func playMusic(token: UUID)" in EFFECT
    and "private func playFire(token: UUID)" in EFFECT,
    "expanded effects must cover rose petals, balloons, stars, gift burst and "
    "cheers bubbles, rainbow, snow, music and fire with native vector artwork",
)
require(
    "struct StickerEffectOverlay: View" in EFFECT
    and ".ignoresSafeArea()" in EFFECT
    and ".allowsHitTesting(false)" in EFFECT
    and "static func dismantleUIView" in EFFECT
    and "view.stop()" in EFFECT
    and "private func clearVisuals()" in EFFECT
    and "scheduled.forEach { $0.cancel() }" in EFFECT
    and "effectLayers.forEach { $0.removeFromSuperlayer() }" in EFFECT
    and "schedule(after: effect.duration, token: token)" in EFFECT,
    "the fullscreen effect must span the safe area, never intercept touches, "
    "auto-finish and remove every animation layer",
)
require(
    "guard context.coordinator.token != playback.id else { return }" in EFFECT
    and "context.coordinator.token = playback.id" in EFFECT
    and "context.coordinator.onFinished = onFinished" in EFFECT
    and "callback?(token)" in EFFECT,
    "each playback token must start at most once and clean up through its callback",
)
require(
    "@State private var stickerEffectPlayback: StickerEffectPlayback?" in CHAT
    and "@State private var stickerEffectSeenIDs: Set<String> = []" in CHAT
    and "@State private var stickerEffectSeenOrder: [String] = []" in CHAT
    and "StickerEffectOverlay(playback: playback)" in CHAT
    and "stickerEffectPlayback = nil" in CHAT
    and ".allowsHitTesting(false)" in CHAT,
    "chat must own one transient fullscreen overlay and clear it after completion",
)
require(
    "private func playStickerFullscreenEffect(" in CHAT
    and "private func playIncomingStickerEffectIfNeeded(" in CHAT
    and 'if kind == "text" || kind == "sticker"' in CHAT
    and "MessageSendSound.play()" in CHAT
    and CHAT.index("MessageSendSound.play()")
    < CHAT.index("playStickerFullscreenEffect(\n                raw: content")
    and "upsertVisibleMessage(message)\n            playIncomingStickerEffectIfNeeded(message)"
    in CHAT
    and "message.senderId != myId" in CHAT
    and 'message.kindName == "text" || message.kindName == "sticker"' in CHAT
    and "message.isRecalled" in CHAT
    and "guard stickerEffectSeenIDs.insert(key).inserted else { return }" in CHAT
    and "if stickerEffectSeenOrder.count > 256" in CHAT,
    "effects must trigger on accepted outgoing messages and newly arrived "
    "peer messages only, with bounded event de-duplication",
)
send_function = CHAT[
    CHAT.index("private func send(kind: String"):
    CHAT.index("private func playStickerFullscreenEffect(")
]
realtime_function = CHAT[
    CHAT.index("private func handleRealtimeEvent("):
    CHAT.index("private func markPeerTyping(")
]
require(
    CHAT.count("StickerFullscreenEffect.detect(") == 2
    and send_function.count("playStickerFullscreenEffect(") == 1
    and realtime_function.count("playIncomingStickerEffectIfNeeded(message)") == 1
    and "StickerEffectOverlay" not in (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
        encoding="utf-8"
    ),
    "historical load, pagination and row rendering must not replay effects",
)
require(
    "python3 tools/verify-sticker-fullscreen-effects.py" in WORKFLOW,
    "fullscreen sticker effect regression must run in the iOS gate",
)

print("sticker-fullscreen-effects: passed")
