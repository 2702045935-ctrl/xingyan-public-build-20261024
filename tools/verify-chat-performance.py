#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(
    encoding="utf-8"
)
LINK_STATE = (ROOT / "Sources" / "RealtimeLinkState.swift").read_text(
    encoding="utf-8"
)
ALL_SWIFT = "\n".join(
    path.read_text(encoding="utf-8")
    for path in sorted((ROOT / "Sources").glob("*.swift"))
)
VOICE = (ROOT / "Sources" / "VoiceRecorder.swift").read_text(encoding="utf-8")
HOST = (ROOT / "Sources" / "NativePlusDrawerHost.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat performance verification failed: " + message)


require(
    "private let recentPhotos = RecentPhotoStore.shared" in CHAT
    and "private let voicePlayer = VoicePlayer.shared" in CHAT
    and "@State private var voicePlayingID = \"\"" in CHAT
    and ".onReceive(voicePlayer.$playingID)" in CHAT,
    "photo-library and voice-playback high-frequency publishers must not "
    "invalidate the whole conversation view",
)
require(
    "final class VoiceRecorderMeter: ObservableObject" in VOICE
    and "@Published var level: CGFloat = 0" in VOICE
    and "let meter = VoiceRecorderMeter()" in VOICE
    and "if seconds != nextSeconds" in VOICE
    and "if abs(nextLevel - meter.level) > 0.004" in VOICE
    and "if willTranscribe != t" in VOICE
    and "if willCancel != c" in VOICE
    and "VoiceRecorderMeterView(" in CHAT
    and "@ObservedObject var meter: VoiceRecorderMeter" in CHAT
    and "recorder.level" not in CHAT,
    "recording meters must publish at waveform frequency only; recording "
    "seconds/cancel state must stay stable so the chat page does not redraw "
    "at 16 Hz",
)
require(
    "private let bodyLabel = UILabel()" in BUBBLE
    and "bodyLabel.attributedText = attributed" in BUBBLE
    and "bodyTextView.attributedText = attributed" in BUBBLE
    and "bodyLabel.frame = bodyTextView.frame" in BUBBLE
    and "let detector: NSDataDetector? = allowsInlineLinks" in BUBBLE,
    "ordinary text messages must render through a lightweight label; link "
    "detection must only allocate TextKit/NSDataDetector when needed",
)
require(
    "struct PlusDrawerOverlay: View {\n    let motion: PlusDrawerMotionModel" in HOST
    and "struct PlusDrawerScrim: View {\n    @ObservedObject var motion" in HOST
    and "link.preferredFrameRateRange = CAFrameRateRange(" in HOST
    and "minimum: 60" in HOST
    and "maximum: 60" in HOST
    and "preferred: 60" in HOST
    and "let neededHeight = max(hostingHeight, clamped)" in HOST
    and "abs(hosting.view.frame.height - neededHeight) > 0.5" in HOST
    and "hosting.rootView = AnyView(content)" in HOST,
    "native drawer height updates must be isolated to the scrim and composer "
    "offset; the drawer and photo grid must not rebuild every display frame",
)
require(
    "final class RealtimeLinkState: ObservableObject" in LINK_STATE
    and "static let shared = RealtimeLinkState()" in LINK_STATE
    and "@ObservedObject private var realtime = RealtimeLinkState.shared" in APP
    and "@ObservedObject private var realtime = RealtimeLinkState.shared" in CHATS
    and "@ObservedObject private var realtime = RealtimeLinkState.shared" in CHAT
    and "@ObservedObject private var realtime = Realtime.shared" not in ALL_SWIFT
    and "guard ev.tick > 0" in APP
    and "guard ev.tick > 0, ev.chatId == chat.id" in CHAT,
    "high-frequency realtime events must not invalidate the whole root, "
    "conversation list or open chat SwiftUI tree",
)
require(
    "private struct FontKey: Hashable" in CHAT
    and "private static let metricLock = NSLock()" in CHAT
    and "private static func cachedFont(" in CHAT
    and "private static let mentionRegex" in BUBBLE
    and "private static let inlineLinkCandidateRegex" in BUBBLE
    and "private static let readableBodyParagraphStyle" in BUBBLE
    and "let usesLinkTextView = Self.hasInlineLinkCandidate(model.title)" in BUBBLE
    and "return NSAttributedString(string: raw, attributes: base)" in BUBBLE
    and "let bodyCacheMatches = bodyTextCache != nil" in BUBBLE
    and "let hidden = timeMaterialView.isHidden" in BUBBLE
    and "timeMaterialView.effect = (hidden || clearGlass || reduced)" in BUBBLE,
    "chat rows must cache dynamic fonts, attributed body text, regexes and "
    "hidden timestamp material instead of rebuilding them for every cell pass",
)
require(
    "private final class NativeAvatarTonePipeline" in ROW
    and "private var tasks: [String: Task<UIImage, Never>] = [:]" in ROW
    and "if let running = tasks[cacheKey]" in ROW
    and "Task.detached(priority: .utility)" in ROW
    and "ImageStore.shared.put(toneKey, image)" in ROW,
    "avatar tone adjustment must be coalesced by stable cache key at utility "
    "priority instead of launching duplicate high-priority Core Image jobs",
)
require(
    "nativeMessageSignature(message)" in CHAT
    and "private func nativeMessageSignature(_ message: Message) -> String" in CHAT
    and "String(describing: message)" not in CHAT,
    "visible-row signatures must use a deterministic field fingerprint instead "
    "of Mirror-based String(describing:) reflection",
)

print("chat-performance: passed")
