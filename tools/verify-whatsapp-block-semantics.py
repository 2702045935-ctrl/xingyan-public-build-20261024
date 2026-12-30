#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
OPEN_APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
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
    and "tint: Color(uiColor: .systemBlue)" in CONTACTS
    and "tint: Color(uiColor: .systemGray)" in CONTACTS
    and "private func contactMoreRow(" in CONTACTS
    and "destructive: true" in CONTACTS
    and 'title: Tr("删除好友")' in CONTACTS
    and "closeMore { confirmUnblock = true }" in CONTACTS,
    "contacts must separate reversible blocklist actions from destructive "
    "friend deletion",
)
require(
    'Tr("你已将对方加入黑名单")' in CHAT
    and 'Image(systemName: "exclamationmark.triangle.fill")' in CHAT
    and 'Tr("对方无法给你发消息。移出黑名单后才能继续聊天。")' in CHAT
    and 'Tr("移出黑名单？")' in CHAT
    and 'Tr("确认移出")' in CHAT
    and "unblockConfirmationPending" in CHAT
    and "unblockConfirmationArmed" in CHAT
    and "private func beginUnblockConfirmation()" in CHAT
    and "private func confirmUnblock()" in CHAT
    and "private func lockedComposerShell" in CHAT
    and 'reason.contains("已将对方加入黑名单")' in CHAT
    and 'reason.contains("屏蔽此联系人")' in CHAT,
    "blocked chats must lock the composer with an exclamation mark, "
    "semantic bottom edge and a two-step unblock confirmation",
)
require(
    "private var localRelationshipEnded: Bool" in CHAT
    and "if app.isFriendRemoved(peerId)" in CHAT
    and "|| serverPeerRelation == \"deleted\"" in CHAT
    and "if localRelationshipEnded { return false }" in CHAT
    and 'body.contains("你们已解除好友关系")' in CHAT
    and 'Tr("你们已解除朋友关系")' in CHAT
    and 'Tr("输入框已锁定。发送朋友验证申请，对方通过后才能继续聊天。")' in CHAT
    and "func isFriendRemoved(" in OPEN_APP
    and "Task { await refreshPeerRelation() }" in CHAT,
    "deleted and blocked state must persist for the whole conversation and "
    "replacement responses must not restore an active composer",
)
require(
    'Tr("加入黑名单？")' in PROFILE
    and 'Tr("已加入黑名单")' in PROFILE
    and 'Tr("已加入黑名单")' in GROUP
    and 'Tr("加入黑名单？")' in GROUP
    and 'Tr("移出黑名单")' in PRIVACY
    and 'Tr("通讯录黑名单")' in PRIVACY
    and 'Tr("黑名单是空的")' in PRIVACY
    and "pendingUnblock = user" in PRIVACY
    and "confirmUnblock = true" in PROFILE
    and "confirmUnblock = true" in GROUP,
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
