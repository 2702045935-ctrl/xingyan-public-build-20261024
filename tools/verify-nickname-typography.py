#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NATIVE_CHAT = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE_BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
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
    and "return (23, .semibold, .title2)" in CORE
    and "case .profileHero: return -0.36" in CORE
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
    "static let titleFontSize: CGFloat = 17" in NATIVE_CHAT
    and "static let previewFontSize: CGFloat = 15" in NATIVE_CHAT
    and "static var titleFont: UIFont" in NATIVE_CHAT
    and "font(titleFontSize, weight: .regular, textStyle: .headline)"
    in NATIVE_CHAT
    and "font(titleFontSize, weight: .semibold, textStyle: .headline)"
    in NATIVE_CHAT
    and "static var previewFont: UIFont" in NATIVE_CHAT
    and "font(previewFontSize, weight: .regular, textStyle: .subheadline)"
    in NATIVE_CHAT
    and "static var titleBaseline: CGFloat" in NATIVE_CHAT
    and "static var previewBaseline: CGFloat" in NATIVE_CHAT
    and "NativeChatRowMetrics.swiftFont(" in CHATS
    and ".font(pf(12, .medium))" in CHAT,
    "SwiftUI and native conversation rows must share the title/preview hierarchy",
)
require(
    ".nicknameStyle(.contact)" in CONTACTS
    and ".nicknameStyle(.profile)" in CONTACTS
    and ".nicknameStyle(.identity)" in SIDEBAR
    and "private var meProfileCard" in ME
    and "relativeTo: .title3" in ME,
    "contact rows, identity cards, account cards and the sidebar must not drift",
)
require(
    "path.append(\"profile\")" in ME
    and "size: 60" in ME
    and "radius: 30" in ME
    and "private var meProfileCard" in ME
    and "private var mePageHeader" in ME
    and 'Text("XINGYAN ID · " + username)' in ME
    and ".tracking(0.12)" in ME,
    "the iOS 27 Me account card must use the horizontal Apple identity hierarchy",
)
require(
    "NicknameTypography.uiFont(.moment)" in NATIVE_MOMENT
    and "NicknameTypography.uiFont(.participant)" in NATIVE_MOMENT
    and "socialCommentsLabel.attributedText = comments.isEmpty ? nil : commentText"
    in NATIVE_MOMENT,
    "moment authors and complete comment participants must use Apple name hierarchy",
)
require(
    "nameLabel.numberOfLines = 1" in NATIVE_BUBBLE
    and "nameLabel.lineBreakMode = .byTruncatingTail" in NATIVE_BUBBLE
    and "let nameWidth = max(1, maxBubble)" in NATIVE_BUBBLE
    and "ceil(ChatFeedMetrics.senderFont.lineHeight) + 3" in NATIVE_BUBBLE
    and "let resolvedNameWidth = model.usesWallpaperBackdrop" in NATIVE_BUBBLE
    and "width: max(1, resolvedNameWidth)" in NATIVE_BUBBLE
    and "nameLabel.numberOfLines = 1" in NATIVE_BUBBLE,
    "group sender names must stay one truncating line on the fixed rail or "
    "the wallpaper-safe contrast chip without shifting the hierarchy",
)
require(
    "python3 tools/verify-nickname-typography.py" in WORKFLOW,
    "nickname typography regression must run in the iOS gate",
)

print("nickname-typography: passed")
