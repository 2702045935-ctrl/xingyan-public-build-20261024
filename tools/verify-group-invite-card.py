#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DESIGN = (ROOT / "Sources" / "GroupInviteDesign.swift").read_text(
    encoding="utf-8"
)
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
INVITE = (ROOT / "Sources" / "MorePages2.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
LOCATION = (ROOT / "Sources" / "LiveLocation.swift").read_text(encoding="utf-8")
MAP = (ROOT / "Sources" / "LocationView.swift").read_text(encoding="utf-8")
PLUS = (ROOT / "Sources" / "NativePlusPanel.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group invite card verification failed: " + message)


require(
    "struct GroupInviteCardInfo" in DESIGN
    and "cardType" in DESIGN
    and "struct GroupInviteIdentityAvatar: View" in DESIGN
    and "@EnvironmentObject private var app: AppState" in DESIGN
    and "GroupAvatarMosaic(" in DESIGN
    and "struct GroupInviteCardBubble: View" in DESIGN
    and "WeChatMessageCard(width: ChatMessageSurface.cardWidth" in DESIGN
    and "private var cardDetail: String" in DESIGN
    and "private var footerMemberLine: String" in DESIGN
    and "GroupInviteIdentityAvatar(\n                        info: info,\n                        size: 52," in DESIGN
    and "showsInviterBadge" in DESIGN
    and ".frame(minHeight: 74)" in DESIGN
    and ".frame(height: 32)" in DESIGN
    and 'Text(Tr("加入群聊"))' in DESIGN
    and "struct GroupInviteLandingView: View" in DESIGN
    and "API.shared.joinByInvite(code: invitationCode)" in DESIGN
    and "app.presentChatAfterCardDismissal" in CHAT,
    "group invites need one system-level invite credential with visible "
    "group and inviter avatars plus a real join page",
)
require(
    'Tr("发送群邀请卡")' in INVITE
    and "ForwardPickerView(items: [inviteForwardItem])" in INVITE
    and "GroupInviteCardInfo(" in INVITE
    and "private enum GroupInviteDelivery" in GROUP
    and "preferredChatId: existingChat?.id" in GROUP
    and "let concurrency = min(4, targets.count)" in GROUP
    and "API.shared.directChat(" in GROUP
    and 'kind: "card"' in GROUP
    and "for attempt in 0..<2" in GROUP
    and "clientId: clientId" in GROUP
    and "API.shared.addGroupMembers" not in GROUP,
    "friend invitations must reuse cached direct chats, send real invite "
    "cards with bounded retries, and never silently discard delivery errors",
)
require(
    "var groupInvite: GroupInviteCardInfo?" in CELL
    and "var groupInviteId = \"\"" in CELL
    and "var groupInviteMemberIds: [String] = []" in CELL
    and "var groupInviteMemberPaths: [String] = []" in CELL
    and "var groupInviteInviterAvatarPath = \"\"" in CELL
    and "private let groupInviteAvatarView = NativeChatAvatarView()" in CELL
    and "private let groupInviteInviterAvatarView = UIImageView()" in CELL
    and "groupInviteAvatarView.configure(" in CELL
    and "groupInviteAvatarView.isHidden = false" in CELL
    and "groupInviteInviterAvatarView.isHidden = !hasInviter" in CELL
    and "loadGroupInviteInviterAvatar(inviterPath)" in CELL
    and "UIColor(ChatMessageSurface.cardFill)" in CELL
    and "ChatMessageSurface.cardRadius" in CELL
    and "cardFooterAction.backgroundColor = jade.withAlphaComponent(" in CELL
    and "cardFooterChevron.isHidden = true" in CELL
    and "model.groupInviteMemberIds = previewMembers" in CHAT
    and "model.groupInviteMemberPaths = previewMembers.map" in CHAT
    and "model.groupInviteInviterAvatarPath" in CHAT
    and "model.footerTitle = Tr(\"群聊邀请\")" in CHAT
    and "model.footerTrailing = Tr(\"加入群聊\")" in CHAT
    and "GroupInviteLandingView(info: info)" in CHAT
    and "groupInviteCard = invite" in CHAT,
    "native chat cells must render the same visible group mosaic/photo and "
    "inviter avatar as the SwiftUI invitation card",
)
require(
    "LocationVisual.accent.opacity(0.42)" in LOCATION
    and "colors: [LocationVisual.accent," in LOCATION
    and "UIColor(LocationVisual.accent).setFill()" in MAP
    and "v.tintColor = UIColor(LocationVisual.accent)" in MAP
    and "NativePlusTileView.color(for:" not in PLUS
    and "LocationVisual.accent" not in PLUS,
    "location markers and buttons keep the jade palette while the plus panel stays neutral",
)
require(
    "function cardFallbackLabel(content)" in SERVER
    and "o.cardType === 'group_invite'" in SERVER
    and "[群邀请]" in SERVER,
    "conversation previews must identify group invite cards instead of contacts",
)
require(
    "let groupInviteControl = false" in SERVER
    and "groupInviteControl = !!card && card.cardType === 'group_invite'" in SERVER
    and "(body.kind || 'text') !== 'text'" in SERVER
    and "(body.kind || 'text') !== 'handwriting'" in SERVER
    and "&& !groupInviteControl" in SERVER,
    "control-only group invite cards and vector handwriting must not be "
    "blocked by media restrictions",
)
require(
    "py tools/verify-group-invite-card.py" in WORKFLOW
    or "python3 tools/verify-group-invite-card.py" in WORKFLOW,
    "group invite card regression must stay in the iOS build gate",
)

print("group-invite-card: passed")
