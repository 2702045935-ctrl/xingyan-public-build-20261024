#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
HISTORY = (ROOT / "Sources" / "ChatHistoryView.swift").read_text(
    encoding="utf-8"
)
STORAGE = (ROOT / "Sources" / "StorageView.swift").read_text(encoding="utf-8")
LOCAL = (ROOT / "Sources" / "LocalStore.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("direct content action verification failed: " + message)


require(
    "suppressesContentAcknowledgement" in APP
    and '"已删除", "已清空", "已移除"' in APP
    and '"正在删除"' in APP,
    "ordinary content success acknowledgements must stay quiet",
)
require(
    "confirmClear" not in GROUP
    and "confirmQuit" not in GROUP
    and "kickTarget" not in GROUP
    and "confirmDeleteFriend" not in GROUP
    and 'ChatInfoDangerRow(title: Tr("清空聊天记录")) { clearHistory() }'
    in GROUP,
    "group and direct chat destructive actions must execute in one tap",
)
require(
    "confirmationDialog(Tr(\"清空这个会话的聊天记录？\")" not in HISTORY
    and "confirmationDialog(Tr(\"清空全部聊天记录？\")" not in HISTORY
    and "confirmationDialog(Tr(\"清空这个会话的聊天记录？\")" not in STORAGE
    and "confirmationDialog(Tr(\"确定清理本机留的媒体和聊天底稿？\")" not in LOCAL
    and "confirmationDialog(Tr(\"设置群公告？\")" not in GROUP,
    "history and storage cleanup must not add a second confirmation layer",
)
require(
    "python3 tools/verify-direct-content-actions.py" in WORKFLOW,
    "direct destructive actions must stay in the iOS gate",
)

print("direct-content-actions: passed")
