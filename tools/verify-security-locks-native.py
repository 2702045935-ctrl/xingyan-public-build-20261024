#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VOICE = (ROOT / "Sources" / "VoiceLock.swift").read_text(encoding="utf-8")
GESTURE = (ROOT / "Sources" / "GestureLock.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("security locks verification failed: " + message)


require(
    "NavBar(" not in VOICE
    and '.navigationTitle(Tr("声音锁"))' in VOICE
    and ".navigationBarTitleDisplayMode(.inline)" in VOICE
    and "List {" in VOICE
    and ".listStyle(.insetGrouped)" in VOICE
    and 'Button(Tr("重新设置声音锁"))' in VOICE
    and 'Button(Tr("关闭声音锁"), role: .destructive)' in VOICE
    and "VoiceReadButton(" in VOICE
    and "VoiceLevelBars(" in VOICE
    and "VoiceLockStore.enable(" in VOICE,
    "voice lock setup must use native settings sections and preserve its state machine",
)
require(
    "NavBar(" not in GESTURE
    and '.navigationTitle(Tr("安全锁"))' in GESTURE
    and ".navigationBarTitleDisplayMode(.inline)" in GESTURE
    and "List {" in GESTURE
    and ".listStyle(.insetGrouped)" in GESTURE
    and 'Button(Tr("修改手势密码"))' in GESTURE
    and 'Button(Tr("关闭手势密码"), role: .destructive)' in GESTURE
    and "PatternPad(" in GESTURE
    and "GestureStore.clear()" in GESTURE,
    "gesture security lock must use native settings sections and preserve verification",
)
require(
    "python3 tools/verify-security-locks-native.py" in WORKFLOW,
    "security lock native regression must run in the iOS gate",
)

print("security-locks-native: passed")
