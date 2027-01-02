#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
HANDWRITING = (ROOT / "Sources" / "MessageHandwriting.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(
    encoding="utf-8"
)
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
PREVIEW = (ROOT / "Sources" / "MessagePreviewCatalog.swift").read_text(
    encoding="utf-8"
)
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
RELIABILITY = (
    ROOT / "server" / "lib" / "message-reliability.js"
).read_text(encoding="utf-8")
WORKFLOW = (
    ROOT / ".github" / "workflows" / "build-ios.yml"
).read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("vector handwriting verification failed: " + message)


require(
    "struct HandwritingMessagePayload: Codable, Hashable" in HANDWRITING
    and "static let maximumPointCount = 3_600" in HANDWRITING
    and "var encodedJSON: String?" in HANDWRITING
    and "standard.utf8.count <= 160_000" in HANDWRITING
    and "private enum HandwritingCompactWire" in HANDWRITING
    and "static let maximumJSONBytes = 3_950" in HANDWRITING
    and "static func encode(" in HANDWRITING
    and "static func decode(" in HANDWRITING
    and "return Data(bytes).base64EncodedString()" in HANDWRITING
    and "static func resolvedKind(" in HANDWRITING
    and 'return Self(json: trimmed) == nil ? nil : "handwriting"' in HANDWRITING
    and "private enum HandwritingVectorExporter" in HANDWRITING
    and "static func simplified(" in HANDWRITING
    and "private static func decimated(" in HANDWRITING
    and "canvas.makePayload(" in HANDWRITING
    and "HandwritingPlaybackView: UIView" in HANDWRITING
    and "CABasicAnimation(" in HANDWRITING
    and 'keyPath: "strokeEnd"' in HANDWRITING
    and "struct HandwritingReplayView: View" in HANDWRITING
    and "var onSendPayload: ((HandwritingMessagePayload) -> Void)? = nil"
    in HANDWRITING
    and "var onSend: ((UIImage) -> Void)? = nil" in HANDWRITING
    and "if mode == .handwriting,\n           let onSendPayload" in HANDWRITING
    and "let image = draft.render(on: canvasBackground)" in HANDWRITING,
    "handwriting must send a bounded vector path payload and replay native "
    "CAShapeLayer strokes instead of flattening the canvas into a UIImage",
)
require(
    "onSendPayload: { payload in" in CHAT
    and "guard let content = payload.encodedJSON" in CHAT
    and 'kind: "handwriting"' in CHAT
    and "onSend: { image in" in CHAT
    and "sendMedia(\n                            .image(" in CHAT
    and "nativeCamera: false" in CHAT
    and ".fullScreenCover(item: $handwritingReplayItem)" in CHAT
    and "HandwritingReplayView(item: item)" in CHAT
    and 'case "handwriting":' in CHAT
    and "model.handwriting = payload" in CHAT
    and "HandwritingReplayItem(" in CHAT,
    "handwriting must persist as kind=handwriting vector content, while "
    "doodle keeps the original image-message path",
)
require(
    "var handwriting: HandwritingMessagePayload?" in BUBBLE
    and "private let handwritingView = HandwritingPlaybackView()" in BUBBLE
    and "handwritingView.configure(" in BUBBLE
    and "HandwritingPlaybackRegistry.shared" in BUBBLE
    and "handwritingView.frame = bounds" in BUBBLE
    and "handwritingBadge" in BUBBLE
    and "handwritingView.image" not in BUBBLE,
    "the native message cell must draw the vector handwriting view directly "
    "inside the bubble and offer inline/full-screen replay",
)
require(
    'case "handwriting":' in PREVIEW
    and 'label(mode == .doodle ? "[涂鸦]" : "[手写]")' in PREVIEW
    and "let resolvedKind = HandwritingMessagePayload.resolvedKind(" in PREVIEW,
    "conversation, search, record and forward previews must label vector "
    "handwriting without leaking JSON coordinates",
)
require(
    "HandwritingMessagePayload.resolvedKind(" in (
        ROOT / "Sources" / "API.swift"
    ).read_text(encoding="utf-8")
    and "HandwritingMessagePayload.resolvedKind(" in (
        ROOT / "Sources" / "ChatsView.swift"
    ).read_text(encoding="utf-8"),
    "clients must recognize intact and old-server-truncated handwriting "
    "payloads even when the stored kind was downgraded to text",
)
require(
    "function sanitizeHandwritingPayload(raw)" in SERVER
    and "pointCount > 3600" in SERVER
    and "if (typeof o.packed === 'string')" in SERVER
    and "bytes.readUInt16LE(offset) > 4095" in SERVER
    and "clean.length <= 160000" in SERVER
    and "'chat_record',\n    /* 2027-01-02：手写改为矢量笔画消息" in SERVER
    and "'location', 'redpacket', 'link', 'chat_record', 'handwriting'" in SERVER
    and "case 'handwriting':" in SERVER
    and "kind === 'handwriting' ? 160000" in SERVER
    and "function imKindBlocked" in SERVER
    and "handwriting: im.text" in SERVER,
    "the chat service must accept, bound, preview and forward vector "
    "handwriting without routing it through media upload rules",
)
require(
    "if (kind === 'handwriting')" in RELIABILITY
    and "'手写 涂鸦'" in RELIABILITY
    and "return '手写'" in RELIABILITY,
    "full-history search must not index thousands of stroke coordinates",
)
require(
    "python3 tools/verify-vector-handwriting.py" in WORKFLOW,
    "vector handwriting regression must run in the iOS gate",
)
require(
    "node server/test/handwriting-compact.test.js" in WORKFLOW,
    "compact handwriting wire compatibility must run in the iOS gate",
)

print("vector-handwriting: passed")
