#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NATIVE_CHAT = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
NATIVE_MOMENT = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(
    encoding="utf-8"
)
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(encoding="utf-8")
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("nickname typography verification failed: " + message)


require(
    "enum NicknameTypography" in CORE
    and "return (17, .semibold, .headline)" in CORE
    and "return (12.5, .semibold, .caption1)" in CORE
    and "return (17, .regular, .body)" in CORE
    and "return (20, .semibold, .title2)" in CORE
    and "return (16, .semibold, .headline)" in CORE
    and "return (13.5, .semibold, .subheadline)" in CORE,
    "nickname roles must map to Apple text styles and calibrated weights",
)
require(
    "UIFontMetrics(forTextStyle: spec.style)" in CORE
    and "scaledFont(for: base, maximumPointSize: maximum)" in CORE
    and "maximumPointSize: maximum" in CORE
    and "NicknameTypography.tracking(role)" in CORE,
    "nickname typography must scale with Dynamic Type and carry optical tracking",
)
require(
    CHATS.count(".nicknameStyle(.conversation)") >= 2
    and "NicknameTypography.uiFont(.conversation)" in NATIVE_CHAT
    and ".kern: NicknameTypography.tracking(.conversation)" in NATIVE_CHAT
    and ".nicknameStyle(.sender)" in CHAT,
    "SwiftUI and native conversation titles must share font, weight and tracking",
)
require(
    ".nicknameStyle(.contact)" in CONTACTS
    and ".nicknameStyle(.identity)" in CONTACTS
    and ".nicknameStyle(.profile)" in CONTACTS
    and ".nicknameStyle(.identity)" in SIDEBAR
    and ".nicknameStyle(.profile)" in ME,
    "contact rows, identity cards, profile heroes and the sidebar must not drift",
)
require(
    "Button {\n            path.append(\"profile\")" in ME
    and "size: 78" in ME
    and ".listRowInsets(EdgeInsets())" in ME
    and ".listRowBackground(Color.clear)" in ME
    and ".listRowSeparator(.hidden)" in ME,
    "my-profile hero must be immersive without a grouped card behind the avatar",
)
require(
    "NicknameTypography.uiFont(.moment)" in NATIVE_MOMENT
    and "NicknameTypography.uiFont(.participant)" in NATIVE_MOMENT
    and "label.attributedText = commentText" in NATIVE_MOMENT,
    "moment authors and comment participants must use Apple name hierarchy",
)
require(
    "python3 tools/verify-nickname-typography.py" in WORKFLOW,
    "nickname typography regression must run in the iOS gate",
)

print("nickname-typography: passed")
