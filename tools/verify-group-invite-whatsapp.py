#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "MorePages2.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
SHARE = (ROOT / "Sources" / "CardShareView.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
DESIGN = (ROOT / "Sources" / "GroupInviteDesign.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group invite whatsapp verification failed: " + message)


face_group = PROFILE.split("struct FaceGroupView: View", 1)[1].split(
    "struct ServiceView: View",
    1,
)[0]


require(
    'NavBar(title: Tr("邀请加入")' in VIEW
    and "private var inviteHeader: some View" in VIEW
    and "private var qrInviteCard: some View" in VIEW
    and "private var inviteActions: some View" in VIEW
    and "private func inviteActionRow(" in VIEW,
    "invite page must use a branded header, QR card and native action hierarchy",
)
require(
    "private let whatsappGreen = Color(hex: 0x25D366)" in VIEW
    and "private func copyInviteLink()" in VIEW
    and "UIPasteboard.general.string = url" in VIEW
    and "ShareSheet(items: [url])" in VIEW
    and "API.shared.groupInvite(chatId: chat.id)" in VIEW,
    "copy, share and QR generation must remain real invite actions",
)
require(
    "struct SelectionCheck: View" in CORE
    and "enum CheckmarkVisual" in CORE
    and "static let blue = Color(uiColor: .systemBlue)" in CORE
    and "var tint: Color = CheckmarkVisual.blue" in CORE
    and "selected ? tint : Color.clear" in CORE
    and "Image(systemName: \"checkmark\")" in CORE
    and "SelectionCheck(" in GROUP
    and "SelectionCheck(" in SHARE
    and "SelectionCheck(" in CHAT,
    "selected circles must show a filled tint and a high-contrast white check",
)
require(
    "struct GroupInviteHero: View" in DESIGN
    and "struct GroupInvitePrimaryButton: View" in DESIGN
    and "GroupInviteVisual.accent" in DESIGN
    and "GroupInviteHero(" in GROUP
    and "GroupInvitePrimaryButton(" in GROUP,
    "friend invitation must retain the branded hero and highlighted primary action",
)
require(
    'navigationTitle(Tr("面对面建群"))' in face_group
    and ".navigationBarTitleDisplayMode(.inline)" in face_group
    and ".toolbar(.visible, for: .navigationBar)" in face_group
    and "Color(uiColor: .systemGroupedBackground)" in face_group
    and "Color(uiColor: .secondarySystemGroupedBackground)" in face_group
    and "private var faceHeader: some View" in face_group
    and "private var codeEntry: some View" in face_group
    and "private var primaryAction: some View" in face_group
    and "private var keypad: some View" in face_group
    and "Color(uiColor: .systemBlue)" in face_group
    and "Color(uiColor: .systemRed)" in face_group
    and ".rounded" in face_group
    and ".monospacedDigit()" in face_group
    and "FacePrimaryPressStyle" in face_group
    and "FaceKeypadButtonStyle" in face_group
    and "accessibilityReduceMotion" in face_group
    and "UIImpactFeedbackGenerator(style: .light)" in face_group
    and "accessibilityLabel(" in face_group
    and "GroupInviteHero(" not in face_group
    and "GroupInvitePrimaryButton(" not in face_group,
    "face-to-face group creation must use the Apple passcode-style layout, "
    "native navigation and system blue/red hierarchy",
)
require(
    "API.shared.faceGroup(code: digits)" in face_group
    and "await app.loadChats()" in face_group
    and "onJoined(chat)" in face_group
    and "dismiss()" in face_group
    and 'keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "⌫"]'
    in face_group,
    "face-to-face group creation must keep the real four-digit API, chat "
    "refresh, join callback and dismissal flow",
)
require(
    "python3 tools/verify-group-invite-whatsapp.py" in WORKFLOW,
    "invite page layout must stay in the iOS gate",
)

print("group-invite-whatsapp: passed")
