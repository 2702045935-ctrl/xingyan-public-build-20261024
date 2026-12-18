#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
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

print("chat-performance: passed")
