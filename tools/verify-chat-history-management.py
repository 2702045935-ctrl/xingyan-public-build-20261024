#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "Sources" / "ChatHistoryView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat history management verification failed: " + message)


require(
    "List {" in SOURCE
    and ".listStyle(.insetGrouped)" in SOURCE
    and '.navigationTitle(Tr("同步助手"))' in SOURCE
    and 'Label(Tr("星言同步助手")' in SOURCE
    and ".navigationBarTitleDisplayMode(.large)" in SOURCE
    and "NavBar(" not in SOURCE,
    "chat history management must use native grouped settings navigation",
)
require(
    'title: Tr("导出聊天记录")' in SOURCE
    and 'title: Tr("导出为文本")' in SOURCE
    and 'title: Tr("从文件导入")' in SOURCE
    and ".fileImporter(" in SOURCE
    and ".sheet(item: $shareFile)" in SOURCE
    and "API.shared.exportChats(" in SOURCE
    and "API.shared.importChats(" in SOURCE,
    "system export, text export and file restore must remain available",
)
require(
    'Text(Tr("扫码换设备"))' in SOURCE
    and "showMigrationScanner = true" in SOURCE
    and "ScannerView { text in" in SOURCE
    and "PairApproveView(startCode:" in SOURCE
    and "一次性登录确认码" in SOURCE
    and "不会直接包含聊天内容" in SOURCE,
    "QR device transfer must use a one-time pairing code rather than embedding history",
)
require(
    "python3 tools/verify-chat-history-management.py" in WORKFLOW,
    "chat history management regression must run in the iOS gate",
)

print("chat-history-management: passed")
