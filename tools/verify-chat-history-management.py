#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "Sources" / "ChatHistoryView.swift").read_text(encoding="utf-8")
SYNC = (ROOT / "Sources" / "ChatSyncAssistant.swift").read_text(encoding="utf-8")
NEARBY = (ROOT / "Sources" / "NearbyDrop.swift").read_text(encoding="utf-8")
INFO = (ROOT / "Info.plist").read_text(encoding="utf-8")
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
    and ".navigationBarTitleDisplayMode(.large)" in SOURCE
    and "NavBar(" not in SOURCE,
    "chat history management must use native grouped settings navigation",
)
require(
    "ChatSyncAssistantView()" in SOURCE
    and ".fileImporter(" not in SOURCE
    and "API.shared.exportChats(" not in SOURCE
    and "API.shared.importChats(" not in SOURCE,
    "the history page must expose one sync-assistant entry without duplicate import/export UI",
)
require(
    "NearbyDropCenter" in SYNC
    and "drop.startHosting(" in SYNC
    and "drop.join(invite)" in SYNC
    and "drop.send(files: [url])" in SYNC
    and "API.shared.exportChats(format: \"json\")" in SYNC
    and "API.shared.importChats(payload: object)" in SYNC
    and "onChatBackupReceived" in NEARBY
    and "contains(\"chat-sync-\")" in NEARBY,
    "sync assistant must transfer an encrypted device-to-device backup and import it",
)
require(
    "context == Data(sessionId.utf8)" in NEARBY
    and "chatBackupAckPrefix" in NEARBY
    and "acknowledgeChatBackupImport" in NEARBY
    and "onChatBackupImportAcknowledged" in SYNC
    and "ProgressView(value: progress)" in SYNC
    and ".onChange(of: role)" in SYNC
    and "resetTransfer()" in SYNC,
    "sync assistant must verify the QR invitation, report real progress and close both ends",
)
require(
    "_xydrop._tcp" in INFO
    and "_xydrop._udp" in INFO
    and "面对面迁移聊天记录" in INFO,
    "the app must declare the Bonjour service and local-network migration purpose",
)
require(
    'Text(Tr("面对面迁移聊天记录"))' in SYNC
    and "private var transferHero: some View" in SYNC
    and "primaryAction" in SYNC
    and ".hidesTabBar()" in SYNC
    and ".safeAreaInset(edge: .bottom, spacing: 0)" in SYNC
    and "ScannerView { text in" in SYNC,
    "sync assistant must present the full system-style transfer workflow",
)
require(
    "python3 tools/verify-chat-history-management.py" in WORKFLOW,
    "chat history management regression must run in the iOS gate",
)

print("chat-history-management: passed")
