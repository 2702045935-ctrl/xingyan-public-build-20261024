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


require(
    'NavBar(title: Tr("邀请加入")' in VIEW
    and "private var inviteHeader: some View" in VIEW
    and "private var qrInviteCard: some View" in VIEW
    and "private var inviteLinkCard: some View" in VIEW
    and "private var inviteActions: some View" in VIEW
    and "private func inviteActionRow(" in VIEW,
    "invite page must use one group identity card, QR card, link preview "
    "and native action hierarchy",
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
    "struct GroupInviteSurface<Content: View>: View" in DESIGN
    and "struct GroupInviteRowButtonStyle: ButtonStyle" in DESIGN
    and "struct GroupInviteGroupIdentityCard: View" in DESIGN
    and "struct GroupInviteHero: View" in DESIGN
    and "struct GroupInvitePrimaryButton: View" in DESIGN
    and "GroupInviteVisual.accent" in DESIGN
    and "GroupInviteHero(" in PROFILE
    and "GroupInviteGroupIdentityCard(" in GROUP
    and "GroupInviteGroupIdentityCard(" in VIEW
    and "GroupInviteGroupIdentityCard(" in DESIGN
    and "GroupInvitePrimaryButton(" in PROFILE
    and "GroupInvitePrimaryButton(" in GROUP
    and "GroupInvitePrimaryButton(" in VIEW
    and "private var selectedFriendsSection" in GROUP
    and "private var emptyCandidatesView" in GROUP
    and "LinearGradient" not in DESIGN
    and ".shadow(" not in DESIGN,
    "every invite page must share one quiet system surface, group identity "
    "card, selected-friend rail and one highlighted primary action",
)
require(
    "python3 tools/verify-group-invite-whatsapp.py" in WORKFLOW,
    "invite page layout must stay in the iOS gate",
)

print("group-invite-whatsapp: passed")
