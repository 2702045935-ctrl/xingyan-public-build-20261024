#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
PRIVACY = (ROOT / "Sources" / "PrivacyView.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("WhatsApp block semantics verification failed: " + message)


require(
    'Tr("加入黑名单")' in CONTACTS
    and 'Tr("移出黑名单")' in CONTACTS
    and "colors: PanelTint.blue" in CONTACTS
    and "colors: PanelTint.gray" in CONTACTS
    and CONTACTS.count("PanelDangerRow(") >= 1
    and 'title: Tr("删除好友")' in CONTACTS,
    "contacts must separate reversible blocklist actions from destructive "
    "friend deletion",
)
require(
    'Tr("你已将对方加入黑名单")' in CHAT
    and "UnreadDot(size: 7, border: ChatTheme.composerBg)" in CHAT
    and 'Tr("对方无法给你发消息。点按这里可移出黑名单。")' in CHAT
    and 'reason.contains("已将对方加入黑名单")' in CHAT
    and 'reason.contains("屏蔽此联系人")' in CHAT,
    "blocked chats must expose the blocklist status and one unambiguous "
    "remove-from-blocklist action",
)
require(
    "private var localRelationshipEnded: Bool" in CHAT
    and "if localRelationshipEnded { return false }" in CHAT
    and 'body.contains("你们已解除好友关系")' in CHAT
    and "Task { await refreshPeerRelation() }" in CHAT,
    "deleted and blocked state must persist for the whole conversation",
)
require(
    'Tr("加入黑名单？")' in PROFILE
    and 'Tr("已加入黑名单")' in PROFILE
    and 'Tr("已加入黑名单")' in GROUP
    and 'Tr("加入黑名单？")' in GROUP
    and 'Tr("移出黑名单")' in PRIVACY
    and 'Tr("通讯录黑名单")' in PRIVACY
    and 'Tr("黑名单是空的")' in PRIVACY,
    "profile, group and privacy surfaces must share one blocklist vocabulary",
)
require(
    "return '消息已发出，但被对方拒收了'" in SERVER
    and "'你已将对方加入黑名单，请先移出黑名单'" in SERVER
    and "async function relationshipGuardAcrossShards" in SERVER
    and "enqueueSocketRelationshipTask(" in SERVER
    and "if (await relationshipBlockedAcrossShards(user.id, blockGuardPeer))"
    not in SERVER,
    "server outcomes must use the strict cross-shard relationship guard and "
    "one blocklist vocabulary",
)

print("whatsapp-block-semantics: passed")
