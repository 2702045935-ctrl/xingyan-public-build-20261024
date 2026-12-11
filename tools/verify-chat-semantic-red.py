#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat semantic red verification failed: " + message)


require(
    '(["移出", "退出", "踢出", "撤回"], UIColor(hex: 0xFF3B30))' in CELL
    and '(["解散", "删除", "拉黑", "黑名单"], .systemRed)' in CELL
    and ".foregroundColor(C.red.opacity(0.94))" in CHAT
    and 'if raw.contains("退出") || raw.contains("移出") {\n            return C.red'
    in CHAT,
    "destructive chat semantics must use one high-contrast red language",
)
require(
    "python3 tools/verify-chat-semantic-red.py" in WORKFLOW,
    "chat semantic color regression must run in the iOS gate",
)

print("chat-semantic-red: passed")
