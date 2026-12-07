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
    "pfStyled(size: 16.5, weight: .medium)" in CHATS
    and "NativeChatRowMetrics.font(16.5, weight: .medium, textStyle: .headline)"
    in NATIVE_CHAT
    and ".font(pf(12, .medium))" in CHAT,
    "SwiftUI and native conversation titles must share point size and weight",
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
    "NavigationLink(value: \"profile\")" in ME
    and "size: 72" in ME
    and "radius: 36" in ME
    and "Section {\n            NavigationLink(value: \"profile\")" in ME
    and ".listRowBackground(Color.clear)" not in ME
    and ".listRowSeparator(.hidden)" not in ME
    and "RoundedRectangle(cornerRadius: 24, style: .continuous)" not in ME
    and "private func meStat(" not in ME,
    "my-profile hero must use the December 2 centered identity inside a native grouped card",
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
