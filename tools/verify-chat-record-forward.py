#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
RECORD = (ROOT / "Sources" / "ChatRecord.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PICKER = (ROOT / "Sources" / "MessageActions.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat record forward verification failed: " + message)


require(
    "struct ChatRecordSnapshot" in RECORD
    and "struct ChatRecordEntry" in RECORD
    and "struct ChatRecordDetailView" in RECORD
    and "ForEach(group.records)" in RECORD
    and "record.senderName" in RECORD
    and "RemoteImage(path: path" in RECORD,
    "forwarded chat records must decode to a read-only snapshot with sender and media rows",
)
require(
    'ForwardItem(kind: "chat_record"' in CHAT
    and "ChatRecordEntry(" in CHAT
    and "model.style = .card" in CHAT
    and 'case "chat_record"' in CHAT
    and "chatRecordPreview = snapshot" in CHAT
    and "ChatRecordDetailView(snapshot: snapshot)" in CHAT,
    "multi-select forward must send one chat_record and open its record page",
)
require(
    "case \"forward\":\n            selectMode = true\n            selected = [m.id]" in CHAT
    and "model.selectionMode = selectMode" in CHAT
    and "var selectionMode = false" in BUBBLE
    and "selectionView.isHidden = !model.selectionMode" in BUBBLE
    and "private let selectionHitView = UIView()" in BUBBLE
    and "contentView.addSubview(selectionHitView)" in BUBBLE
    and "selectionHitView.frame = contentView.bounds" in BUBBLE
    and "selectionHitView.isUserInteractionEnabled = model.selectionMode" in BUBBLE
    and "selectionHitView.addGestureRecognizer(selectionTap)" in BUBBLE
    and "func updateSelection(_ selected: Bool)" in BUBBLE
    and "UIView.performWithoutAnimation" in BUBBLE
    and "nativeMessageController.updateSelection(id: m.id, selected: isSelected)" in CHAT
    and "func updateSelection(id: String, selected: Bool)" in (
        ROOT / "Sources" / "NativeChatTimeline.swift"
    ).read_text(encoding="utf-8")
    and "cell.updateSelection(selected)" in (
        ROOT / "Sources" / "NativeChatTimeline.swift"
    ).read_text(encoding="utf-8")
    and "selectionView.tintColor = .systemBlue" in BUBBLE
    and "let selectionGutter: CGFloat = model.selectionMode ? 28 : 0" in BUBBLE,
    "multi-select must reveal and tap selection circles across the whole message row",
)
require(
    "private var onLongPress: ((String, CGRect) -> Void)?" in BUBBLE
    and "source.convert(\n            source.bounds,\n            to: window ?? source\n        )" in BUBBLE
    and "openActions(message, anchor: anchor)" in CHAT
    and "private func openActions(_ m: Message, anchor: CGRect? = nil)" in CHAT
    and "if let anchor, anchor.width > 1, anchor.height > 1" in CHAT,
    "native long-press menus must anchor to the current bubble or card frame",
)
require(
    'case "chat_record": return Tr("聊天记录")' in PICKER
    and "ChatRecordSnapshot(json: items[0].content)" in PICKER,
    "the forward picker must describe merged records instead of raw JSON",
)
require(
    "'chat_record'" in SERVER
    and "type === 'chat_record' ? 600000" in SERVER
    and "[聊天记录]" in SERVER
    and "o.records.slice(0, 100)" in SERVER,
    "the server must accept, bound and preview merged chat records",
)
require(
    "python3 tools/verify-chat-record-forward.py" in WORKFLOW,
    "merged chat-record forwarding must stay in the iOS gate",
)

print("chat-record-forward: passed")
