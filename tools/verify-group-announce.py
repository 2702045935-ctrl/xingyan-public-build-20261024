#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
INFO = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group announce verification failed: " + message)


require(
    "func applyChatAnnouncementLocally(chatId: String, announce: String)" in APP,
    "the app state must expose a deterministic local announcement update",
)
require(
    'private static let deletedGroupAnnouncementsKey =\n        "chris.groupAnnouncement.deleted"' in APP
    and "deletedGroupAnnouncements.insert(chatId)" in APP
    and "deletedGroupAnnouncements.remove(chatId)" in APP
    and "func effectiveGroupAnnouncement(chatId: String," in APP
    and "if deletedGroupAnnouncements.contains(chatId) { return \"\" }" in APP
    and "reconcileGroupAnnouncement(" in APP
    and "app.effectiveGroupAnnouncement(" in CHAT
    and "guard !groupAnnouncementDocument.isEmpty else { return [] }" in CHAT,
    "deleted announcements need a persistent tombstone that wins over stale history",
)
require(
    "app.applyChatAnnouncementLocally(chatId: chat.id, announce: text)" in INFO,
    "publishing an announcement must update the live chat row immediately",
)
require(
    "_ = try? await API.shared.send(chatId: chat.id, kind: \"announce\"" not in INFO,
    "announcement message failures must not be swallowed",
)
require(
    "群公告已保存，但群消息发送失败" in INFO,
    "a failed announcement message must report a precise error",
)
require(
    "onDelete" in INFO and "删除公告" in INFO,
    "group owners must have an announcement deletion action",
)
require(
    "app.applyChatAnnouncementLocally(chatId: chat.id, announce: \"\")" in INFO,
    "deleting an announcement must clear the live local chat row",
)
require(
    "struct ChatAnnouncement: Codable, Hashable, Identifiable" in API
    and "var announces: [ChatAnnouncement]?" in API
    and "func publishChatAnnouncement(chatId: String," in API
    and "chat.announces.unshift(record)" in SERVER
    and "chat.announces = chat.announces.slice(0, 100)" in SERVER
    and "announcements: announcementHistory" in INFO
    and "?.announces ?? []" in CHAT,
    "publishing announcements must append durable records instead of "
    "overwriting the only visible announcement",
)
require(
    "private var groupEventNotice: some View" in CHAT
    and "if isGroup && !selectMode && !groupAnnouncement.isEmpty" in CHAT
    and 'Image(systemName: "megaphone.fill")' in CHAT
    and "announcePage = groupAnnouncement" in CHAT
    and "Text(groupAnnouncement)" in CHAT
    and ".font(pf(12, .medium))" in CHAT
    and ".foregroundStyle(adaptiveSystemInk)" in CHAT
    and "if !announceCollapsed" in CHAT
    and "announceCollapsed.toggle()" in CHAT
    and 'Tr(announceCollapsed ? "展开群公告" : "收起群公告")' in CHAT
    and "foregroundStyle(C.red.opacity(0.82))" in CHAT
    and "adaptiveSystemSecondaryInk.opacity(0.68)" in CHAT
    and "dismissedAnnouncementSignature != groupAnnouncementSignature" in CHAT
    and "private func dismissGroupAnnouncementBanner()" in CHAT
    and 'Image(systemName: "xmark")' in CHAT
    and 'Tr("关闭群公告")' in CHAT
    and 'return Tr("群邀请")' in CHAT
    and "let highlight = usesLightInk" in CHAT
    and "Text(inviter).foregroundColor(highlight)" in CHAT
    and "Text(invitees).foregroundColor(highlight)" in CHAT
    and "RoundedRectangle(cornerRadius: 14, style: .continuous)" in CHAT
    and "WeChatMessageCard(width: 286, padding: 0)" in MEDIA
    and 'Text(Tr("群内通知"))' in MEDIA,
    "group announcements must remain visible under the chat header and open on tap",
)
require(
    "private func receiveLiveAnnouncement(_ message: Message)" in CHAT
    and 'if message.kindName == "announce"' in CHAT
    and "app.applyChatAnnouncementLocally(chatId: chat.id, announce: text)"
    in CHAT
    and "UserDefaults.standard.removeObject(forKey: groupAnnouncementDismissKey)"
    in CHAT
    and "pulseGroupAnnouncement()" in CHAT
    and "announcementArrivalPulse" in CHAT
    and "lastLiveAnnouncementMessageID" in CHAT,
    "new announcements must apply and reveal immediately from the realtime "
    "message path without reloading the chat timeline",
)
require(
    "NativeMediaGlassSurface(" in CHAT
    and "cornerRadius: 22" in CHAT
    and "veilStrength: scheme == .dark ? 0.24 : 0.16" in CHAT
    and ".lineLimit(2)" in CHAT
    and ".frame(minHeight: announceCollapsed ? 52 : 62)" in CHAT,
    "the in-chat announcement strip must use the same native glass notification "
    "language as the foreground group banner",
)
require(
    "private struct PendingAnnouncementMutation" in APP
    and "private var pendingAnnouncementMutations: [String: PendingAnnouncementMutation] = [:]"
    in APP
    and "func recordChatAnnouncementLocally(chatId: String," in APP
    and "private func applyAnnouncementOverlay(_ server: Chat," in APP
    and "out = applyAnnouncementOverlay(server, local: local)" in APP
    and "return applyAnnouncementOverlay(server, local: nil)" in APP
    and "?? applyAnnouncementOverlay(incomingChat, local: nil)" in APP
    and "if (x.announce ?? \"\") != (y.announce ?? \"\") { return false }"
    in APP
    and "if (x.announces ?? []) != (y.announces ?? []) { return false }"
    in APP
    and "app.recordChatAnnouncementLocally(" in INFO
    and "@Binding var text: String" in INFO
    and "text: $announcePage" in CHAT
    and "result.announcement" in INFO
    and "-> (error: String?, announcement: ChatAnnouncement?)" in API
    and "fallbackName: liveChat.name" in INFO
    and 'message.contains("接口不存在")' in API
    and "await updateChatInfo(" in API
    and 'id: "legacy-" + UUID().uuidString' in API,
    "announcement publish/delete must keep a token-scoped pending mutation, "
    "fold the returned history record into the live chat, and let stale "
    "list or realtime snapshots converge without blanking the edited notice; "
    "old shards must fall back to the existing chat-info endpoint",
)

print("group-announce: passed")
