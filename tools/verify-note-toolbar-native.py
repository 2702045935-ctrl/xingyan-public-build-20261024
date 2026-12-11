#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NOTE = (ROOT / "Sources" / "FavoriteNote.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("note toolbar verification failed: " + message)


require(
    'noteTool("checklist", Tr("清单")) { insertChecklist() }' in NOTE
    and 'noteTool("tablecells", Tr("表格")) { insertTable() }' in NOTE
    and 'noteTool("camera", Tr("相机")) { showCamera = true }' in NOTE
    and 'noteTool("photo", Tr("照片")) { showPic = true }' in NOTE
    and 'noteTool("list.bullet", Tr("项目符号"))' in NOTE
    and 'noteTool("link", Tr("链接"))' in NOTE
    and 'noteTool("minus", Tr("分隔线")) { insertSeparator() }' in NOTE
    and 'Tr("扫描文稿")' not in NOTE,
    "every remaining note toolbar control must perform a real editing action",
)
require(
    "private func toggleChecklist(at index: Int)" in NOTE
    and "API.shared.updateFavorite(" in NOTE
    and "noteTableRow(line)" in NOTE
    and "private func linkedText(_ raw: String) -> Text" in NOTE
    and "AttributedString(" in NOTE,
    "checklists, tables and links must remain interactive after saving",
)
require(
    'line.hasPrefix("[样式]")' in NOTE
    and 'body = "[样式]\\(bodyStyle)\\n" + body' in NOTE
    and "_bodyStyle = State(initialValue: style)" in NOTE,
    "body formatting must persist and restore when a note is reopened",
)
require(
    "python3 tools/verify-note-toolbar-native.py" in WORKFLOW,
    "note toolbar regression must run in the iOS gate",
)

print("note-toolbar-native: passed")
