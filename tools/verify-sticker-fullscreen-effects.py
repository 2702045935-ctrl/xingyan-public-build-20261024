#!/usr/bin/env python3
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
EFFECT = (ROOT / "Sources" / "StickerEffectOverlay.swift").read_text(
    encoding="utf-8"
)
SEND_EFFECTS = (
    ROOT / "Sources" / "MessageSendEffects.swift"
).read_text(encoding="utf-8")
ARTWORK = (ROOT / "Sources" / "XingyanEmojiArtwork.swift").read_text(
    encoding="utf-8"
)
ORIGINAL = (
    ROOT / "Sources" / "XingyanClassicEmojiRenderer.swift"
).read_text(encoding="utf-8")
CLASSIC = (ROOT / "Sources" / "ClassicEmoji.swift").read_text(
    encoding="utf-8"
)
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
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
    "static let messageEffectChoices: [StickerFullscreenEffect] = [" in SEND_EFFECTS
    and ".echo," in SEND_EFFECTS
    and ".spotlight," in SEND_EFFECTS
    and ".lasers," in SEND_EFFECTS
    and "private func playEcho(token: UUID, origin: CGPoint?)" in EFFECT
    and "private func playSpotlight(token: UUID)" in EFFECT
    and "private func playLasers(token: UUID)" in EFFECT
    and "guard !reduceMotion else { return }" not in CHAT[
        CHAT.index("private func playSelectedSendEffect("):
        CHAT.index("private func deliverStickerEffect(")
    ]
    and "struct BubbleSendEffectOverlay: View" in SEND_EFFECTS
    and "case .invisibleInk:" in SEND_EFFECTS
    and "withAnimation(\n                .spring(" in SEND_EFFECTS,
    "the long-press effect picker must expose the authentic Apple screen "
    "catalog and visibly animate explicit screen/bubble effects even when "
    "Reduce Motion suppresses decorative automatic motion",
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
    "format.scale = 3" in EFFECT
    and "format.preferredRange = .extended" in EFFECT
    and "let deep = mixed(color, toward: .black, amount: 0.48)" in EFFECT
    and "if let specular = CGGradient(" in EFFECT
    and "if let caustic = CGGradient(" in EFFECT
    and "let reflectedString = UIBezierPath()" in EFFECT
    and "private func previewBalloonPath(in rect: CGRect) -> Path" in SEND_EFFECTS
    and "let reflected = string.applying(" in SEND_EFFECTS
    and "context.fill(knot, with: .color(color.opacity(0.88)))" in SEND_EFFECTS,
    "balloons must use high-resolution curved artwork with layered specular "
    "reflection, edge light, caustic translucency, knots and doubled strings "
    "in both the live stage and SwiftUI previews",
)
require(
    "private func playHearts(token: UUID)" in EFFECT
    and "IMessageHeartArt.cgImage" in EFFECT
    and "IMessageHeartArt.loveMoteImage" in EFFECT
    and "risingHearts.emitterCells" in EFFECT
    and "risingHearts.emitterPosition" in EFFECT
    and "heartbeat.keyTimes =" in EFFECT
    and "case .hearts: return 2.80" in EFFECT
    and "private func drawHearts(" in SEND_EFFECTS
    and "Image(uiImage: IMessageHeartArt.image)" in SEND_EFFECTS,
    "the hearts effect must pulse one glossy Apple Messages-style heart "
    "and animate small hearts upward across the fullscreen stage",
)
require(
    "enum XingyanEmojiArtwork" in ARTWORK
    and "static func isClassic(_ glyph: String) -> Bool" in ARTWORK
    and "ClassicEmojiSet.all.map" in ARTWORK
    and "ClassicEmojiOriginalRenderer.image(" in ARTWORK
    and "private static func renderSystemFallback(" in ARTWORK
    and "NSCache<NSString, UIImage>" in ARTWORK
    and "totalCostLimit = 40 * 1024 * 1024" in ARTWORK
    and 'UIFont(name: "AppleColorEmoji"' in ARTWORK
    and "if kind == \"original\"" in ARTWORK
    and "enum ClassicEmojiOriginalRenderer" in ORIGINAL
    and "static func image(" in ORIGINAL
    and "UIGraphicsImageRenderer" in ORIGINAL
    and "static func facePath() -> UIBezierPath" in ORIGINAL
    and "sculpted silhouettes" in ORIGINAL
    and "private static func faceSpec(for glyph: String)" in ORIGINAL
    and "private static func drawFace(" in ORIGINAL
    and "private static func drawFlexedArm(" in ORIGINAL
    and "private static func drawHeartArt(" in ORIGINAL
    and "AppleColorEmoji" not in ORIGINAL
    and "CIColorControls" not in ORIGINAL
    and "CIHueAdjust" not in ORIGINAL
    and "CISharpenLuminance" not in ORIGINAL
    and "XingyanEmojiArtwork.image(for: glyph, size: size)" in EFFECT
    and "if XingyanEmojiArtwork.isClassic(glyph)" in PANELS
    and "XingyanEmojiArtwork.image(" in PANELS
    and "XingyanEmojiArtwork.isClassic(trimmedBody)" in CHAT
    and "model.image = XingyanEmojiArtwork.image(" in CHAT
    and "XingyanEmojiArtwork.isClassic(\n                message.body.trimmingCharacters(in: .whitespacesAndNewlines)" in CHAT,
    "the classic first page, native bubbles, SwiftUI fallback and native "
    "animation renderer must share one cached original vector artwork path",
)
classic_glyphs = {
    glyph.replace("\ufe0f", "")
    for glyph in re.findall(r'glyph:\s*"([^"]+)"', CLASSIC)
}
missing_original_glyphs = sorted(
    glyph for glyph in classic_glyphs if f'"{glyph}"' not in ORIGINAL
)
require(
    len(classic_glyphs) >= 100 and not missing_original_glyphs,
    "every classic first-page glyph needs its own original silhouette entry; "
    f"missing={missing_original_glyphs}",
)
require(
    "let origin: CGPoint?" in EFFECT
    and "init(effect: StickerFullscreenEffect, origin: CGPoint? = nil)" in EFFECT
    and "private func launchBombGlyph(" in EFFECT
    and "private func playBomb(token: UUID, origin: CGPoint? = nil)" in EFFECT
    and "private func explodeBomb(at center: CGPoint, token: UUID)" in EFFECT
    and "schedule(after: 0.42, token: token)" in EFFECT
    and 'StickerEmojiArt.image(for: "💣", size: side)' in EFFECT
    and "let start = origin ?? fallbackStart" in EFFECT
    and "bomb.jump" in EFFECT,
    "the bomb must jump from the real message-bubble origin, scale through "
    "the air and schedule its explosion only after reaching the center",
)
require(
    "struct StickerEmojiEffect: Equatable" in EFFECT
    and "case bounce" in EFFECT
    and "case swing" in EFFECT
    and "case drift" in EFFECT
    and "case drop" in EFFECT
    and "case sparkle" in EFFECT
    and "case flip" in EFFECT
    and "case lunar" in EFFECT
    and "case solar" in EFFECT
    and "case slash" in EFFECT
    and "case heartbreak" in EFFECT
    and "case cold" in EFFECT
    and "case lightning" in EFFECT
    and "static func detect(" in EFFECT
    and "compact.count == 1" in EFFECT
    and "(0x1F311...0x1F31D).contains(value)" in EFFECT
    and "value == 0x2600" in EFFECT
    and "value == 0x1F52A" in EFFECT
    and "value == 0x1F494" in EFFECT
    and "value == 0x1F976 || value == 0x1F9CA" in EFFECT
    and "value == 0x26A1 || value == 0x26C8 || value == 0x1F329" in EFFECT
    and "scalar.properties.isEmojiPresentation" in EFFECT
    and "if stickerPath" in EFFECT
    and "return StickerEmojiEffect(glyph: \"\", motion: .sparkle)" in EFFECT
    and "private func playEmojiEffect(" in EFFECT
    and "StickerEmojiArt.image(" in EFFECT
    and "UIGraphicsImageRenderer(" in EFFECT
    and "CATransform3DScale(" in EFFECT
    and "emojiMotionAnimation(" in EFFECT
    and "private func addLunarOrbit(" in EFFECT
    and "private func addSolarHalo(" in EFFECT
    and "private func addSolarRays(" in EFFECT
    and "private func addSlashTrail(" in EFFECT
    and "private func addHeartbreakGlyph(" in EFFECT
    and "private func addColdHalo(" in EFFECT
    and "private func addColdCrystals(" in EFFECT
    and "halo.type = .radial" in EFFECT
    and "StickerParticleArt.star" in EFFECT
    and "particleLongitude = -0.78" in EFFECT
    and '"moon.satellite"' in EFFECT
    and '"slash.trail"' in EFFECT
    and '"heartbreak.crack"' in EFFECT
    and '"cold.crystals"' in EFFECT
    and "StickerParticleArt.snowflake" in EFFECT
    and "schedule(after: 0.12, token: token)" in EFFECT,
    "every other single emoji and sticker asset must use a bounded native "
    "Core Animation micro-effect with its own rendered glyph, never replaying "
    "the thirteen fullscreen signatures",
)
require(
    "var accentColor: UIColor" in EFFECT
    and "var impactStrength: CGFloat" in EFFECT
    and "guard motion == .pop || motion == .press else { return }" in EFFECT
    and "private func addEmojiImpactCascade(" in EFFECT
    and "private func addEmojiMotionSignature(" in EFFECT
    and "private func addEmojiPhysicalRecoil(" in EFFECT
    and "private func addSkySlashTrail(" in EFFECT
    and "private func addSkyLightning(" in EFFECT
    and "private func addGlideTrail(" in EFFECT
    and "private func addOrbitTrails(" in EFFECT
    and "private func addPendulumTrail(" in EFFECT
    and "private func addGroundRipple(" in EFFECT
    and "private func addSparkleGlints(" in EFFECT
    and "private func addTrembleCrackles(" in EFFECT
    and "private func addFlipHalo(" in EFFECT
    and "private func addPulseEcho(" in EFFECT
    and "private func addRadialRays(" in EFFECT
    and "pitch: CGFloat = 0" in EFFECT
    and "CATransform3DRotate(transform, pitch, 1, 0, 0)" in EFFECT
    and "let startX = min(38 - center.x" in EFFECT
    and "let endX = max(" in EFFECT
    and "let mainStart = CGPoint(x: bounds.width * 0.27, y: -26)" in EFFECT
    and '"emoji.lightning.main"' in EFFECT
    and '"emoji.lightning.branch.right"' in EFFECT
    and '"emoji.lightning.branch.left"' in EFFECT
    and "flashFade.values = [0, 0.90, 0.14, 0.64, 0.10, 0.36, 0]" in EFFECT
    and "particleBirthRate * 5.8" in EFFECT
    and "emitter.emitterCells = [primaryParticles, afterglowParticles]" in EFFECT
    and 'layer.removeAnimation(forKey: "emoji.shake.x")' in EFFECT,
    "every emoji must keep its own semantic 3D choreography while sharing "
    "bomb-grade launch, overshoot, recoil, afterglow and cleanup: blades cross "
    "the sky, lightning draws a forked return-stroke flash, and only gestures "
    "whose meaning is release use an open impact burst",
)
semantic_motions = (
    "pulse", "press", "glide", "spin", "tremble", "sink", "pop"
)
require(
    all(f"case .{motion}:" in EFFECT for motion in semantic_motions)
    and all(EFFECT.count(f"case .{motion}:") >= 3
            for motion in semantic_motions)
    and "private static func semanticMotion(" in EFFECT
    and "private static func stickerMotion(" in EFFECT
    and "private static let angryGlyphs" in EFFECT
    and "private static let sadGlyphs" in EFFECT
    and "private static let loveGlyphs" in EFFECT
    and "private static let birdGlyphs" in EFFECT
    and "private static let drinkGlyphs" in EFFECT
    and "private static let movementGlyphs" in EFFECT
    and "private static let spinGlyphs" in EFFECT
    and 'if glyph.contains("⚕")' in EFFECT
    and 'switch key {' in EFFECT
    and 'case "cry", "sob":' in EFFECT
    and "return .sink" in EFFECT
    and "return .tremble" in EFFECT
    and "return .glide" in EFFECT
    and "return .pulse" in EFFECT
    and "return .press" in EFFECT
    and "return .pop" in EFFECT,
    "every base emoji family must resolve to its own semantic motion: "
    "mood, gestures, love, people, animals, food, weather, festivals, "
    "sports and symbols",
)
require(
    "private struct EmojiPanelGlyphTile: View" in PANELS
    and "private struct EmojiPanelGlyphPose: Equatable" in PANELS
    and "private static func plan(" in PANELS
    and "playSemanticMotion()" in PANELS
    and "StickerEmojiEffect.detect(in: glyph)?.motion" in PANELS
    and "withTransaction(transaction)" in PANELS
    and "await Task.yield()" in PANELS
    and "guard !Task.isCancelled else { return }" in PANELS
    and "rotation3DEffect(" in PANELS
    and "@Environment(\\.accessibilityReduceMotion)" in PANELS
    and "motionTask?.cancel()" in PANELS
    and "EmojiPanelGlyphTile(" in PANELS,
    "base emoji taps must show one bounded, cancellable, reduced-motion-aware "
    "native preview using the same semantic classifier as sent messages",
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
fire_block = EFFECT[
    EFFECT.index("private func playFire(token: UUID)"):
    EFFECT.index("private func addSideFire(isLeft: Bool, token: UUID)")
]
require(
    "static let flame: CGImage = makeFlame()" in EFFECT
    and "private static func makeFlame()" in EFFECT
    and "heat.frame = bounds" in fire_block
    and '"fire.heat"' in fire_block
    and "emitter.emitterSize = CGSize(width: max(1, bounds.width * 1.04), height: 1)"
    in fire_block
    and "content: StickerParticleArt.glow" in fire_block
    and "addFlameTongueWall(token: token)" in fire_block
    and "embers.emitterShape = .rectangle" in fire_block
    and "width: max(1, bounds.width * 1.08)" in fire_block
    and "height: max(1, bounds.height * 0.96)" in fire_block
    and "addSideFire(isLeft: true, token: token)" in fire_block
    and "addSideFire(isLeft: false, token: token)" in fire_block
    and "private func addSideFire(isLeft: Bool, token: UUID)" in EFFECT
    and "emitter.emitterPosition = CGPoint(\n            x: isLeft ? CGFloat(-18) : bounds.width + 18"
    in EFFECT,
    "fire must burn across the entire screen with a full heat layer, soft "
    "volumetric emitters and rectangle-distributed rising embers",
)
require(
    "private func addFlameTongueWall(token: UUID)" in EFFECT
    and "private func flameTonguePath(" in EFFECT
    and "root.mask = mask" in EFFECT
    and "fire.tongue.morph." in EFFECT
    and "fire.tongue.breath." in EFFECT
    and "fire.tongue.drift." in EFFECT
    and "StickerParticleArt.flame" not in fire_block,
    "the fire redesign must use full-screen morphing Bezier flame tongues "
    "and soft glow volumes instead of square-looking particle sprites",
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
    and "schedule(after: playback.duration, token: token)" in EFFECT,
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
    and "StickerEffectOverlay(" in CHAT
    and "playback: playback,\n                        onAtmosphere:" in CHAT
    and "stickerEffectPlayback = nil" in CHAT
    and ".allowsHitTesting(false)" in CHAT,
    "chat must own one transient fullscreen overlay and clear it after completion",
)
require(
    "private func playStickerFullscreenEffect(" in CHAT
    and "private func playIncomingStickerEffectIfNeeded(" in CHAT
    and "private func deliverStickerEffect(" in CHAT
    and "private func bubbleAnchor(for itemID: String) -> CGPoint?" in CHAT
    and "nativeMessageController.frameInWindow(for: itemID)" in CHAT
    and "itemID: nativePendingItemID(pending.id)" in CHAT
    and 'if kind == "text" || kind == "sticker"' in CHAT
    and CHAT.count("StickerEmojiEffect.detect(") == 2
    and "StickerEffectPlayback(\n                    micro: micro," in CHAT
    and "MessageSendSound.play(isMuted: liveChat.muted == true)" in CHAT
    and CHAT.index("MessageSendSound.play(isMuted: liveChat.muted == true)")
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
