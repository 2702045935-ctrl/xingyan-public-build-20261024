#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("native chat time verification failed: " + message)


require(
    "nativeMessageTime(message.createdAt)" in CHAT
    and "Text(date, format: .dateTime.hour().minute())" in CHAT
    and "Text(date, format: .dateTime.month().day().hour().minute())" in CHAT
    and "Text(date, format: .dateTime.year().month().day().hour().minute())" in CHAT
    and ".font(.system(.caption, design: .default, weight: .medium).monospacedDigit())" in CHAT
    and "Text(TimeFmt.bubble(message.createdAt))" not in CHAT,
    "chat separators must use localized system date formatting and Dynamic Type",
)
require(
    "python3 tools/verify-chat-native-time.py" in WORKFLOW,
    "native chat time regression must run in the iOS gate",
)

print("chat-native-time: passed")
