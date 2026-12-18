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
    and "struct GroupInviteCardBubble: View" in DESIGN
    and "WeChatMessageCard(width: ChatMessageSurface.cardWidth" in DESIGN
    and "private var cardDetail: String" in DESIGN
    and "GroupInviteAvatar(info: info, size: 48, radius: 12)" in DESIGN
    and ".frame(minHeight: 78)" in DESIGN
    and ".frame(height: 32)" in DESIGN
    and "struct GroupInviteLandingView: View" in DESIGN
    and "API.shared.joinByInvite(code: invitationCode)" in DESIGN
    and "app.presentChatAfterCardDismissal" in CHAT,
    "group invites need one mainstream card language and a real join page",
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
    and 'UIImage(systemName: "person.3.fill")' in CELL
    and "UIColor(ChatMessageSurface.cardFill)" in CELL
    and "ChatMessageSurface.cardRadius" in CELL
    and "model.footerTitle = Tr(\"群聊邀请\")" in CHAT
    and "GroupInviteLandingView(info: info)" in CHAT
    and "groupInviteCard = invite" in CHAT,
    "native chat cells must render and open group invite cards",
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
    and "(body.kind || 'text') !== 'text' && !groupInviteControl" in SERVER,
    "control-only group invite cards must not be blocked by media restrictions",
)
require(
    "py tools/verify-group-invite-card.py" in WORKFLOW
    or "python3 tools/verify-group-invite-card.py" in WORKFLOW,
    "group invite card regression must stay in the iOS build gate",
)

print("group-invite-card: passed")
