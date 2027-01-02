#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MENU = (ROOT / "Sources" / "MessageActions.swift").read_text(encoding="utf-8")
DETAIL = (ROOT / "Sources" / "ChatDetailView.swift").read_text(
    encoding="utf-8"
)
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("message menu polish verification failed: " + message)


require(
    "struct MsgMenuBox" in MENU
    and "NativeMediaGlassSurface(" in MENU
    and "private var trayTint: Color?" in MENU
    and "Color(hex: 0x2C2C2E).opacity(0.78)" in MENU
    and "Color(hex: 0xF8F8FA).opacity(0.88)" in MENU
    and "tint: trayTint" in MENU
    and "RoundedRectangle(cornerRadius: 24, style: .continuous)" in MENU
    and "func accent(for action: MsgAction) -> Color" in MENU
    and "action.danger" in MENU
    and "radius: 24," in MENU
    and "private struct MsgMenuRowPressStyle: ButtonStyle" in MENU,
    "long-press message menu must use one restrained iMessage-style native "
    "glass context card with neutral light/dark material",
)
require(
    "static let itemH: CGFloat = 44" in MENU
    and "static let maximumVisibleRows = 8" in MENU
    and "ScrollView(.vertical, showsIndicators: false)" in MENU
    and "Text(Tr(action.label))" in MENU
    and ".padding(.horizontal, 14)" in MENU
    and ".padding(.vertical, Self.padV)" in MENU
    and "Circle()" not in MENU[
        MENU.index("struct MsgMenuBox"):
        MENU.index("private struct MsgMenuRowPressStyle")
    ],
    "message menu rows must use a compact native vertical hierarchy with "
    "44pt rows, dividers and no decorative icon medallions",
)
require(
    "python3 tools/verify-message-menu-polish.py" in WORKFLOW,
    "message menu regression must run in the iOS gate",
)
require(
    "private var onLongPress: ((String, CGRect, UIImage?) -> Void)?"
    in BUBBLE
    and "previewSnapshot(of: source)" in BUBBLE
    and "private func previewSnapshot(of view: UIView) -> UIImage?" in BUBBLE
    and "view.drawHierarchy(" in BUBBLE
    and "@State private var actionPreviewImage: UIImage?" in DETAIL
    and "private func openActions(" in DETAIL
    and "actionPreviewImage = previewImage" in DETAIL
    and "openActions(" in DETAIL
    and "previewImage: preview" in DETAIL
    and "Image(uiImage: actionPreviewImage)" in DETAIL
    and "messageLargePreview(m)" in DETAIL
    and "NativeMediaGlassSurface(" in DETAIL
    and "dismissActionMessage()" in DETAIL,
    "long-press message actions must lift a crisp large preview over native "
    "glass and return cleanly to the conversation",
)
require(
    "private struct ReEditDraftBanner: View" in DETAIL
    and "ReEditDraftBanner(" in DETAIL
    and "NativeMediaGlassSurface(" in DETAIL[
        DETAIL.index("private struct ReEditDraftBanner"):
        DETAIL.index("private struct IMessageThinkingBubble")
    ]
    and "Text(Tr(\"重新编辑\"))" in DETAIL
    and "input = draft" in DETAIL
    and "reEditDraft = draft" in DETAIL
    and "if kind == \"text\", reEditDraft != nil" in DETAIL
    and 'case "reedit":' in DETAIL
    and 'case "replay", "reedit":' in MENU,
    "recalled-message re-editing must use a native glass draft banner with "
    "preview text, one explicit blue edit action, a clear dismiss action, "
    "composer focus handoff and automatic cleanup after sending",
)

print("message-menu-polish: passed")
