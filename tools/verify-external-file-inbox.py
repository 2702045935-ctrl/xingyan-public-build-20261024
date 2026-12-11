#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "ExternalFileInbox.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("external file inbox verification failed: " + message)


require(
    'NavBar(title: Tr("文件收件箱"))' in VIEW
    and "private var fileTypeSummary: String" in VIEW
    and "LazyVStack(spacing: 8)" in VIEW
    and "fileTile(item)" in VIEW
    and "Text(look.badge.uppercased())" in VIEW,
    "incoming files must use a native-style inbox hierarchy with type, size "
    "and a clear preview action",
)
require(
    'fileAction(Tr("打开")' in VIEW
    and 'fileAction(Tr("转发")' in VIEW
    and 'fileAction(Tr("收藏")' in VIEW
    and 'Label(Tr("系统分享")' in VIEW
    and 'Label(Tr("面对面快传")' in VIEW
    and ".background {\n            ZStack {\n                Rectangle().fill(.ultraThinMaterial)" in VIEW,
    "the file inbox must keep functional primary actions, secondary menu and "
    "a native glass send dock",
)
require(
    "FilePreviewSheet(name: f.name, local: f.local)" in VIEW
    and "ShareSheet(items: inbox.files.map(\\.local))" in VIEW
    and "FaceToFaceFileSheet(" in VIEW
    and "API.shared.send(chatId: chat.id, kind: \"file\"" in VIEW,
    "preview, share, nearby transfer and original-format sending must remain "
    "connected",
)
require(
    "python3 tools/verify-external-file-inbox.py" in WORKFLOW,
    "external file inbox regression must run in the iOS gate",
)

print("external-file-inbox: passed")
