#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SPEECH = (ROOT / "Sources" / "Speech.swift").read_text(encoding="utf-8")
AICALL = (ROOT / "Sources" / "AICall.swift").read_text(encoding="utf-8")
DETAIL = (ROOT / "Sources" / "ChatDetailView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("natural speech verification failed: " + message)


require(
    "enum SpeechVoiceCatalog" in SPEECH
    and "case .premium: return 3" in SPEECH
    and "case .enhanced: return 2" in SPEECH
    and "SpeechVoiceCatalog.resolve(Speaker.chosenVoice)" in SPEECH
    and "u.pitchMultiplier = 0.98" in SPEECH,
    "read-aloud must prefer premium and enhanced offline voices without lowering pitch",
)
require(
    "import NaturalLanguage" in SPEECH
    and "NLLanguageRecognizer.dominantLanguage(\n            for: clean\n        )"
    in SPEECH
    and "static func automaticVoice(" in SPEECH
    and "private static func scriptFallbackLanguage(" in SPEECH
    and "private static func bestVoice(" in SPEECH
    and "func speakAutomatically(_ text: String)" in SPEECH
    and "utterance.voice = SpeechVoiceCatalog.automaticVoice(" in SPEECH
    and "Speaker.shared.speakAutomatically(readableText(m))" in DETAIL,
    "long-press read-aloud must detect any supported language on-device, "
    "select the best installed voice for that language and fall back cleanly "
    "when a dedicated voice is unavailable",
)
require(
    not (ROOT / "Sources" / "BotVoiceSettingsView.swift").exists(),
    "the legacy Xiaoxing voice settings page must stay removed",
)
require(
    "SpeechVoiceCatalog.resolve(\"\")" in AICALL
    and "u.pitchMultiplier = 0.96" in AICALL,
    "AI calls must use the same natural voice hierarchy",
)
require(
    "python3 tools/verify-natural-speech.py" in WORKFLOW,
    "natural speech regression must stay in the iOS gate",
)

print("natural-speech: passed")
