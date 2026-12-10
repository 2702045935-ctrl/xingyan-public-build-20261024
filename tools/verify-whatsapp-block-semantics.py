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
    'Tr("屏蔽联系人")' in CONTACTS
    and 'Tr("解除屏蔽")' in CONTACTS
    and "colors: PanelTint.blue" in CONTACTS
    and CONTACTS.count("PanelDangerRow(") >= 2,
    "contacts must use WhatsApp labels and neutral/red action hierarchy",
)
require(
    'Tr("你已屏蔽此联系人")' in CHAT
    and "UnreadDot(size: 7, border: ChatTheme.composerBg)" in CHAT
    and 'Tr("此联系人无法给你打电话或发送消息。点按以解除屏蔽。")' in CHAT
    and 'reason.contains("屏蔽此联系人")' in CHAT,
    "blocked chats must expose the WhatsApp-style status and unblock action",
)
require(
    "private var localRelationshipEnded: Bool" in CHAT
    and "if localRelationshipEnded { return false }" in CHAT
    and 'body.contains("你们已解除好友关系")' in CHAT
    and "Task { await refreshPeerRelation() }" in CHAT,
    "deleted and blocked state must persist for the whole conversation",
)
require(
    'Tr("屏蔽联系人？")' in PROFILE
    and 'Tr("已屏蔽")' in PROFILE
    and 'Tr("已屏蔽")' in GROUP
    and 'Tr("没有已屏蔽的联系人")' in PRIVACY
    and 'Tr("解除屏蔽")' in PRIVACY,
    "profile, group and privacy surfaces must share the same vocabulary",
)
require(
    "return fail(res, 403, '消息已发出，但被对方拒收了')" in SERVER
    and "return fail(res, 403, '你已屏蔽此联系人，无法发送消息')" in SERVER,
    "server outcomes must match WhatsApp's sent-but-rejected semantics",
)

print("whatsapp-block-semantics: passed")
