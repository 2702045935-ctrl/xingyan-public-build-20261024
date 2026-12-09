#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SPEECH = (ROOT / "Sources" / "Speech.swift").read_text(encoding="utf-8")
SETTINGS = (ROOT / "Sources" / "BotVoiceSettingsView.swift").read_text(
    encoding="utf-8"
)
AICALL = (ROOT / "Sources" / "AICall.swift").read_text(encoding="utf-8")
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
    "SpeechVoiceCatalog.chineseVoices" in SETTINGS
    and "SpeechVoiceCatalog.qualityLabel(v)" in SETTINGS
    and "自动选择最佳音色" in SETTINGS,
    "voice settings must expose the natural voice automatically",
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
