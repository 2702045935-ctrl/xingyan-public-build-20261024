#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SEND = (ROOT / "Sources" / "MessageSendEffects.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
EFFECT = (ROOT / "Sources" / "StickerEffectOverlay.swift").read_text(
    encoding="utf-8"
)
HANDWRITING = (ROOT / "Sources" / "MessageHandwriting.swift").read_text(
    encoding="utf-8"
)
HEART = (ROOT / "Sources" / "IMessageHeartArt.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(
            "real message send effect verification failed: " + message
        )


require(
    "struct EffectMessageBubble: View" in SEND
    and "EffectMessageBubble(" in SEND
    and "TimelineView(.animation(" in SEND
    and "TimelineView(.animation(" in SEND[
        SEND.index("struct BubbleSendEffectOverlay: View"):
    ]
    and "invisibleInkLayer(" in SEND
    and "BubbleSendEffectPlayback" in SEND
    and "let frame: CGRect?" in SEND
    and "let text: String" in SEND
    and "return StickerFullscreenEffect.messageEffectChoices.map" in SEND
    and "case .bubble:\n            return BubbleSendEffect.allCases.map" in SEND
    and "var defaultSelection: MessageSendEffectSelection" in SEND
    and ".highPriorityGesture(" in SEND
    and "deadline: .now() + 0.34" in SEND
    and "UIResponder.resignFirstResponder" in SEND
    and ".ignoresSafeArea(.keyboard, edges: .bottom)" in SEND
    and "private func presentSendEffectPicker()" in CHAT
    and "focused = false\n        panel = .none\n        sendEffectTab = .screen"
    in CHAT,
    "the effect picker must expose the standard screen/bubble catalog and "
    "play effects on the real outgoing bubble with a reliable high-priority "
    "long press and automatic keyboard dismissal",
)
require(
    "func bubbleFrameInWindow() -> CGRect?" in CELL
    and "func setBubbleSendEffectVisibility(_ visible: Bool)" in CELL
    and "bubbleView.convert(bubbleView.bounds, to: nil)" in CELL
    and "func bubbleFrameInWindow(for id: String) -> CGRect?" in TIMELINE
    and "func setBubbleSendEffectVisibility(for id: String, visible: Bool)"
    in TIMELINE
    and "nativeMessageController.bubbleFrameInWindow(for: itemID)" in CHAT
    and "nativeMessageController.setBubbleSendEffectVisibility(" in CHAT
    and "restoreBubbleSendEffectSource()" in CHAT
    and "presentBubbleSendEffect(" in CHAT
    and "attempt < 9" in CHAT,
    "bubble effects must resolve and temporarily take over the actual "
    "near-native message bubble frame",
)
require(
    "var text: String = \"\"" in EFFECT
    and "private var currentText = \"\"" in EFFECT
    and "private func makeEffectMessageBubble(text: String) -> UIImage" in EFFECT
    and "bubble.contents = messageImage.cgImage" in EFFECT
    and "private func launchFireworkRocket(" in EFFECT
    and "private func playEcho(token: UUID, origin: CGPoint?)" in EFFECT
    and "private func playSpotlight(token: UUID)" in EFFECT
    and "private func playLasers(token: UUID)" in EFFECT
    and "opacityRange" not in EFFECT
    and "alphaRange = 0.46" in EFFECT
    and "alphaRange = 0.32" in EFFECT
    and "if bounds.width < 2 || bounds.height < 2" in EFFECT
    and "case .balloons: return 4.60" in EFFECT
    and "width: 0.94," in EFFECT
    and ".frame(maxWidth: .infinity, maxHeight: .infinity)" in EFFECT,
    "screen effects must render the actual message text and native "
    "Core Animation choreography after SwiftUI has laid out a nonzero "
    "full-screen stage",
)
require(
    "struct FullscreenTextEffectPlayback: Equatable" in SEND
    and "let origin: CGPoint?" in SEND[SEND.index(
        "struct FullscreenTextEffectPlayback: Equatable"
    ):]
    and "ForEach(0..<20" not in SEND
    and "playSelectedSendEffect(" in CHAT
    and "origin: bubbleAnchor(for: itemID)" in CHAT,
    "full-screen text must launch from the real message and avoid the old "
    "decorative star-dot animation",
)
require(
    "private struct SendEffectThumbnailArtwork: View" in SEND
    and "private func drawSpotlight(" in SEND
    and "private func drawConfetti(" in SEND
    and "struct StickerEffectStageRepresentable: UIViewRepresentable"
    in EFFECT
    and "final class StickerEffectStageView: UIView" in EFFECT
    and "private struct SendEffectLivePreview: View" in SEND
    and "private func portraitContent(" in SEND
    and "private func landscapeContent(" in SEND
    and "private func pickerGlassFill(" in SEND
    and "NativeMediaGlassSurface(" in SEND
    and "matchedGeometryEffect(" in SEND
    and "let replayToken: Int" in SEND
    and "private var playbackKey: String" in SEND
    and "StickerEffectStageRepresentable(\n"
        "                                playback: playback" in SEND
    and "BubbleSendEffectOverlay(\n"
        "                                playback: playback,\n"
        "                                preview: true" in SEND
    and "FullscreenTextEffectStage(" in SEND
    and "private struct FullscreenTextEffectStage: View" in SEND
    and "playbackOwnerKey == key" in SEND
    and "scheduleReplay(for: key)" in SEND
    and "previewReplayToken &+= 1" in SEND
    and "playback.playsFeedback = false" in SEND
    and "var playsFeedback: Bool = true" in EFFECT
    and "allowsFeedback = playback.playsFeedback" in EFFECT
    and "private struct DanmakuMarqueeField: UIViewRepresentable" in SEND
    and "private final class DanmakuMarqueeView: UIView" in SEND
    and 'forKey: "danmaku.marquee"' in SEND
    and "move.repeatCount = .infinity" in SEND
    and "private func presentConfettiSendEffect(" in CHAT
    and "bubbleFrame: frame" in CHAT
    and "private func launchConfettiBubble(" in EFFECT
    and "private func burstConfetti(" in EFFECT
    and "StickerParticleArt.confettiRibbon" in EFFECT
    and "private func addSpotlightCone(" in EFFECT
    and "private func addSpotlightLamp(" in EFFECT
    and "private func spotlightFlickerValues(" in EFFECT,
    "the effect showcase must use native system glass, a portrait/landscape "
    "responsive iMessage-style chooser, and one live preview backed by the "
    "same stage engines used for sending: StickerEffectStageRepresentable, "
    "BubbleSendEffectOverlay and FullscreenTextEffectStage, with automatic "
    "and manual replay",
)
require(
    "final class HandwritingCanvasView: UIView" in HANDWRITING
    and "enum MessageHandwritingMode" in HANDWRITING
    and "case handwriting" in HANDWRITING
    and "case doodle" in HANDWRITING
    and "event?.coalescedTouches(for: touch)" in HANDWRITING
    and "func reloadStrokes(" in HANDWRITING
    and "func clearCanvas()" in HANDWRITING
    and "func renderImage(" in HANDWRITING
    and "func undo()" in HANDWRITING
    and "func redo()" in HANDWRITING
    and "private enum HandwritingTool" in HANDWRITING
    and "case highlighter" in HANDWRITING
    and "case eraser" in HANDWRITING
    and "withAlphaComponent(0.38)" in HANDWRITING
    and "func applyDrawingStyle()" in HANDWRITING
    and all(
        token in HANDWRITING
        for token in (
            "case slate",
            "case red",
            "case mint",
            "case teal",
            "case indigo",
            "case violet",
            "case rose",
            "case coral",
            "case orange",
            "case sunlight",
            "case custom",
        )
    )
    and "HandwritingInk.presets" in HANDWRITING
    and "ColorPicker(" in HANDWRITING
    and "supportsOpacity: true" in HANDWRITING
    and "private var selectedInkColor: UIColor" in HANDWRITING
    and "struct MessageHandwritingPadView: View" in HANDWRITING
    and "showHandwriting = true" in CHAT
    and ".fullScreenCover(isPresented: $showHandwriting)" in CHAT
    and "case \"handwriting\":" in CHAT
    and "MessageHandwritingPadView(" in CHAT
    and "mode: handwritingMode" in CHAT
    and "handwritingMode = .handwriting" in CHAT
    and "handwritingMode = .doodle" in CHAT
    and 'case "doodle":' in CHAT
    and 'id: "doodle-fallback"' in CHAT
    and "private var handwritingToolBar: some View" in HANDWRITING
    and "private var doodleToolBar: some View" in HANDWRITING
    and "let landscape = proxy.size.width > proxy.size.height" in HANDWRITING
    and "HandwritingCanvasRepresentable(draft: draft)" in HANDWRITING
    and "width: proxy.size.width," in HANDWRITING
    and "height: proxy.size.height" in HANDWRITING
    and ".ignoresSafeArea()" in HANDWRITING
    and "RoundedRectangle(cornerRadius: 30" not in HANDWRITING
    and "if landscape {\n"
        "                        compactToolBar\n"
        "                    } else {" in HANDWRITING
    and "private var compactToolBar: some View" in HANDWRITING
    and "if mode == .handwriting {" in HANDWRITING
    and "draft.strokeColor = HandwritingInk.graphite.color(dark: dark)" in HANDWRITING
    and "case \"handwriting\": return \"scribble.variable\"" in (
        ROOT / "Sources" / "NativePlusPanel.swift"
    ).read_text(encoding="utf-8"),
    "the plus drawer must expose separate Handwriting and Doodle entries: "
    "handwriting uses a minimal plain-paper pen surface with undo/redo/clear, "
    "while doodle keeps the full color spectrum, highlighter and eraser; "
    "the panel must present as a true full-screen cover in landscape with "
    "a compact tool rail instead of being confined to the auxiliary pane",
)
require(
    "enum IMessageHeartArt" in HEART
    and "static let image: UIImage" in HEART
    and "static let cgImage: CGImage" in HEART
    and "static let loveMoteImage: CGImage" in HEART
    and "static func uiPath(in rect: CGRect) -> UIBezierPath" in HEART
    and "private static func drawBody(" in HEART
    and "drawVessels" not in HEART
    and "0.070, 0.350" in HEART
    and "0.930, 0.350" in HEART
    and "glossyArc" in HEART
    and "format.scale = 3" in HEART
    and "UIColor(hex: 0xFF4665)" in HEART
    and "UIColor(hex: 0x790022)" in HEART
    and "AnatomicalHeartArt" not in HEART
    and "AnatomicalHeartArt" not in EFFECT
    and "AnatomicalHeartArt" not in SEND
    and "heartLayer.contents = IMessageHeartArt.cgImage" in EFFECT
    and "IMessageHeartArt.loveMoteImage" in EFFECT
    and "risingHearts.emitterCells = moteSpecs.map" in EFFECT
    and "heartbeat.values = [" in EFFECT
    and "case .hearts: return 2.80" in EFFECT
    and "Image(uiImage: IMessageHeartArt.image)" in SEND
    and "heartRect.height * 1.22" in SEND,
    "the replayable heart effect must match Apple Messages: a symmetrical "
    "glossy red heart with dimensional shading, a double-beat entrance and "
    "small hearts rising freely above it instead of an anatomical or "
    "silhouette-clipped treatment",
)
require(
    "private enum FireworkShellStyle: Equatable" in EFFECT
    and "case peony" in EFFECT
    and "case chrysanthemum" in EFFECT
    and "case willow" in EFFECT
    and "case ring" in EFFECT
    and "case palm" in EFFECT
    and "case crossette" in EFFECT
    and "case strobe" in EFFECT
    and "case doubleShell" in EFFECT
    and "case heart" in EFFECT
    and "case saturn" in EFFECT
    and "private func burstFirework(" in EFFECT
    and "control: CGPoint" in EFFECT
    and "path.addQuadCurve(" in EFFECT
    and "follow.path = path.cgPath" in EFFECT
    and "flash.type = .radial" in EFFECT
    and "case .firework: return 10.65" in EFFECT
    and "addVeil(strength: 0.30, duration: 10.48)" in EFFECT
    and "let volleys: [" in EFFECT
    and "for sequence in 0..<volleys.count" in EFFECT
    and "x: bounds.width * shell.x" in EFFECT
    and "y: bounds.height * shell.y" in EFFECT
    and "let flightDuration = 0.34" in EFFECT
    and "for index in 0..<8" in EFFECT
    and "private func burstShapeFirework(" in EFFECT
    and "case .heart:" in EFFECT
    and "case .saturn:" in EFFECT
    and "let count = 40" in EFFECT
    and "min(bounds.width, bounds.height) * 0.35" in EFFECT
    and "let accentColors: [Color] = [" in SEND
    and "radius * q * q * 0.56" in SEND
    and "size.height * 0.54" in SEND
    and "if style == 4" in SEND,
    "long-press fireworks must be a full-screen 10.65-second show with "
    "curved rocket trails and distinct peony, chrysanthemum, willow, ring, "
    "palm, crossette, strobe, double-shell, heart and Saturn shells, each "
    "with physical gravity, fading embers and its own preview silhouette",
)
require(
    "enum MessageSendEffectStore" in SEND
    and "var storageKey: String?" in SEND
    and "init?(storageKey: String)" in SEND
    and "func replayableSendEffect(" in CHAT
    and 'key: "replay"' in CHAT
    and 'case "replay":' in CHAT
    and "carryForwardSendEffect(" in CHAT
    and "MessageSendEffectStore.remember(" in CHAT
    and "playSelectedSendEffect(" in CHAT,
    "an explicitly sent effect must survive confirmation and be replayable "
    "from the message menu without resending the message",
)
require(
    "struct FireworkAtmospherePulse" in EFFECT
    and "struct FireworkAtmosphereOverlay: View" in EFFECT
    and "final class FireworkAtmosphereStageView: UIView" in EFFECT
    and ".blendMode(.plusLighter)" in EFFECT
    and "onAtmosphere?(FireworkAtmospherePulse(" in EFFECT
    and "let depths: [CGFloat] = [" in EFFECT
    and "depthScale: CGFloat" in EFFECT
    and "firework.atmosphere.bloom" in EFFECT
    and "private func detonateBombChain(" in EFFECT
    and "case .bomb: return 3.25" in EFFECT
    and "bomb.chain.shake.x." in EFFECT
    and "private func addFlameTongueWall(token: UUID)" in EFFECT
    and "private func flameTonguePath(" in EFFECT
    and "fire.tongue.morph." in EFFECT
    and "addStormCloudCeiling(" in EFFECT
    and "emoji.lightning.aftershock." in EFFECT
    and "cold.shiver.x" in EFFECT
    and "cold.frost.vignette" in EFFECT
    and "case .fire: return 3.60" in EFFECT
    and "FireworkAtmosphereOverlay(" in CHAT
    and "effectAtmosphereDuration" in CHAT
    and "effect == .bomb" in CHAT
    and "effect == .fire" in CHAT
    and "micro.motion == .lightning" in CHAT
    and "micro.motion == .cold" in CHAT,
    "heavy send effects must drive a live chat atmosphere: color-synchronized "
    "bubble/avatar glow, deep firework depth and smoke, staged bomb chain "
    "detonations, full-screen Bezier fire tongues without square sprites, "
    "rolling storm lightning and a visible cold shiver",
)
require(
    "python3 tools/verify-message-send-effects-real.py" in WORKFLOW,
    "the real send-effect and handwriting verification must run in the iOS gate",
)

print("message-send-effects-real: passed")
