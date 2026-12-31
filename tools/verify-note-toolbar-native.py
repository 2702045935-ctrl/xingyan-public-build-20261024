#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NOTE = (ROOT / "Sources" / "FavoriteNote.swift").read_text(encoding="utf-8")
LOCAL = (ROOT / "Sources" / "LocalStore.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("note toolbar verification failed: " + message)


require(
    "private struct NativeNoteToolbar: UIViewRepresentable" in NOTE
    and "func makeUIView(context: Context) -> UIToolbar" in NOTE
    and "UIBarButtonItem(barButtonSystemItem: .flexibleSpace" in NOTE
    and "case .checklist:" in NOTE
    and "case .table(let rows, let cols):" in NOTE
    and "case .customTable:" in NOTE
    and "case .camera:" in NOTE
    and "case .photo:" in NOTE
    and "case .bullet:" in NOTE
    and "case .format(let value):" in NOTE
    and "case .markup:" in NOTE
    and "case .link:" in NOTE
    and "case .separator:" in NOTE
    and "paintbrush.pointed.fill" in NOTE
    and "MessageHandwritingPadView(" in NOTE
    and "mode: .doodle" in NOTE
    and 'title: Tr("备忘录标记")' in NOTE
    and 'sendTitle: Tr("完成")' in NOTE
    and 'Tr("扫描文稿")' not in NOTE,
    "the note insertion row must stay one real native UIToolbar and expose "
    "the Apple Notes-style markup brush entry",
)
require(
    "private func toggleChecklist(at index: Int)" in NOTE
    and "API.shared.updateFavorite(" in NOTE
    and "noteTableRow(line)" in NOTE
    and "private func linkedText(_ raw: String) -> Text" in NOTE
    and "AttributedString(" in NOTE
    and "private struct NoteTableDraft" in NOTE
    and "private struct NoteNativeTableGrid: View" in NOTE
    and "private struct NoteTableSizeSheet: View" in NOTE
    and "private enum NoteTableCodec" in NOTE
    and "private func insertTable(rows: Int, cols: Int)" in NOTE
    and "body = NoteTableCodec.appending(tables, to: body)" in NOTE
    and "case .table(_, let table):" in NOTE
    and "table: .constant(table)" in NOTE,
    "checklists, native tables and links must perform real persistent edits",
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
require(
    "static func stageNoteImage(_ image: UIImage) async -> StoredNoteImage?"
        in LOCAL
    and "static func promoteNoteImage(" in LOCAL
    and "static func discardStagedNoteImage(" in LOCAL
    and "func uploadNoteJPEG(_ data: Data) async throws -> String" in API
    and "await LocalStore.stageNoteImage(img)" in NOTE
    and "pendingImageUploads[stored.name] = upload" in NOTE
    and "LocalStore.promoteNoteImage(" in NOTE
    and "await settlePendingPhotos()" in NOTE
    and "本地媒体目录" in LOCAL,
    "note camera/gallery photos must land atomically on local storage before "
    "background sync and remain readable offline",
)

print("note-toolbar-native: passed")
