#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
DETAIL = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
GROUP_INFO = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
MORE_PAGES = (ROOT / "Sources" / "MorePages.swift").read_text(encoding="utf-8")
MORE_PAGES_2 = (ROOT / "Sources" / "MorePages2.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group preview verification failed: " + message)


require(
    "function lastPreviewMessage(messages)" in SERVER
    and "message.kind === 'system'" in SERVER
    and "!String(message.content || message.preview || '').trim()" in SERVER,
    "empty group system rows must be skipped when choosing the latest preview",
)
require(
    "if raw.isEmpty, isGroupAvatar, chat.lastMessage == nil" in CHATS
    and "else if preview.isEmpty, isGroup, chat.lastMessage == nil" in CHATS,
    "member-count copy is only valid when a group has no last message at all",
)
require(
    "static let previewMemberLimit = 9" in CORE
    and "GroupMosaicGeometry.previewCount(memberIds.count)" in CORE
    and "case 5:" in CORE
    and "case 6:" in CORE
    and "case 7:" in CORE
    and "case 8:" in CORE
    and "boxes = (0..<9).map" in CORE,
    "the shared mosaic must make every 5-9 member layout reachable",
)
require(
    CHATS.count("GroupMosaicGeometry.previewMemberLimit") >= 2
    and "groupPreviewTotal: mosaic" in CHATS
    and "(0..<GroupMosaicGeometry.previewMemberLimit).map" in NATIVE
    and "memberCount > GroupMosaicGeometry.previewMemberLimit" in NATIVE
    and "GroupMosaicGeometry.overflowText(for: memberCount)" in NATIVE,
    "conversation rows must pass nine preview members and render overflow",
)
require(
    "var groupMemberCount: Int = 0" in NATIVE
    and "private let groupCountLabel = UILabel()" in NATIVE
    and "groupCountLabel.text = configuration.groupMemberCount > 0" in NATIVE
    and "groupMemberCount: isGroup" in CHATS
    and 'Text("(\\(count))")' in CHATS
    and 'Text("(\\(liveGroupMemberCount))")' not in DETAIL
    and "private func groupMemberCountCopy(_ count: Int) -> String" in DETAIL
    and 'return "\\(count) 位成员"' in DETAIL
    and "return groupMemberCountCopy(count)" in DETAIL
    and "let displayTitle = groupCount > 0" in DETAIL
    and 'title + "，" + groupMemberCountCopy(groupCount)' in DETAIL
    and "Text(title)" in DETAIL
    and ".font(systemTextFont(\n"
        "                            13,\n"
        "                            .semibold,\n"
        "                            relativeTo: .footnote\n"
        "                        ))" in DETAIL
    and "Text(messagesChatSubtitle)" in DETAIL
    and "private var messagesChatHeader: some View" in DETAIL
    and ".monospacedDigit()" in DETAIL
    and 'Text("（\\(groupCount)）")' not in DETAIL
    and ".accessibilityLabel(displayTitle)" in DETAIL,
    "group rows show the QQ-style member count beside the group name while "
    "the chat header keeps its two-line hierarchy",
)
require(
    "private func wechatSmallGroupTitle(" in CHATS
    and "preservesNamedGroup" not in CHATS
    and 'if !rawTitle.isEmpty' in CHATS
    and 'rawTitle != "未知用户"' in CHATS
    and 'rawTitle != "群聊"' in CHATS
    and 'rawTitle != "新的会话"' in CHATS
    and "guard count > 1, count < 5, !memberIds.isEmpty" in CHATS
    and 'names.joined(separator: "、")' in CHATS
    and CHATS.count("wechatSmallGroupTitle(\n") >= 2,
    "every appearance must keep renamed group titles while only untitled "
    "small groups fall back to member names",
)
require(
    "var showsGroupSenderPrefix: Bool = false" in NATIVE
    and "configuration.showsGroupSenderPrefix" in NATIVE
    and "let separator = (Lang.isEnglish || Lang.isRussian)" in NATIVE
    and "? \": \"\n                    : \"：\"" in NATIVE
    and "groupSenderRange" not in NATIVE
    and "groupSenderInk" not in NATIVE
    and "senderPrefix" not in CHATS[
        CHATS.index("private func previewInkText"):
        CHATS.index("private static let mentionStopCharacters")
    ]
    and "let colon = (Lang.isEnglish || Lang.isRussian)" in CHATS
    and "body = head + colon + tail" in CHATS
    and "compactHead" in NATIVE
    and "let showsGroupSenderPrefix = isGroup" in CHATS
    and "&& (preview.contains(\"：\") || preview.contains(\":\"))" in CHATS
    and "private func conversationGroupCountCopy(" in CHATS
    and 'refined ? "\\(count) 位成员" : "\\(count)人星友连接"' in CHATS
    and "showsGroupSenderPrefix: showsGroupSenderPrefix" in CHATS
    and "let showsMemberBadge = !isGroup" in CHATS
    and "&& (chat.memberTier?.isEmpty == false)" in CHATS
    and "memberText: showsMemberBadge ? (chat.memberShort ?? \"\") : \"\""
    in CHATS
    and "memberLabel.backgroundColor = configuration.memberColor" in NATIVE
    and "showsSenderName: !sender.isEmpty" in DETAIL,
    "group rows must keep sender and message in one regular preview type scale "
    "and colour, reserve no member-badge width in group titles, and preserve "
    "the localized colon and empty-member fallback",
)
require(
    'avatarPath.contains("/uploads/group-")' in GROUP_INFO
    and 'avatarPath.contains("/uploads/group-")' in MORE_PAGES,
    "generated group-avatar placeholders must stay on the member mosaic fallback",
)
group_items = GROUP_INFO[
    GROUP_INFO.index("private var groupInfoNativeItems"):
    GROUP_INFO.index("private func", GROUP_INFO.index("private var groupInfoNativeItems"))
]
require(
    "private var liveChat: Chat" in GROUP_INFO
    and "GroupQRView(chat: liveChat)" in GROUP_INFO
    and "liveChat.name" in GROUP_INFO
    and "liveChat.avatar" in GROUP_INFO
    and "updateChatInfo(chatId: chat.id, name: liveChat.name" in GROUP_INFO,
    "group info must follow renamed chats from the live conversation store",
)
require(
    "QQLevelBadge(" not in GROUP_INFO,
    "group member names and group profile rows must not append legacy level stars",
)
require(
    "private var usesGeneratedGroupAvatar: Bool" in MORE_PAGES_2
    and "let avatarShape = group" in MORE_PAGES_2
    and "private func inviteActionRow(" in MORE_PAGES_2,
    "group invite must show the real or mosaic group avatar in both the header "
    "and QR centre and use a restrained system action list",
)
require(
    "@State private var showGroupCreate = false" in CHATS
    and "private func presentGroupCreate()" in CHATS
    and "groupCreateOverlay" not in CHATS
    and ".fullScreenCover(isPresented: $showGroupCreate)" in CHATS
    and "hidesRootTabBar: true" in CHATS
    and "onCancel: {" in CHATS
    and "closeGroupCreate()" in CHATS
    and 'path.append("newGroup")' not in CHATS
    and "deadline: .now() + XDesign.Motion.page" in CHATS,
    "the group composer must present as one native full-screen page",
)
require(
    "app.ensureChatVisible(chat)\n                    onCreated(chat)\n                    dismiss()"
    in PROFILE
    and 'app.show(Tr("群建好了"))' not in PROFILE
    and "Task { await app.loadChats() }" in PROFILE,
    "a created group must enter immediately and refresh the list in the background",
)
require(
    "let humanContacts = app.contacts.filter { $0.bot != true }" in PROFILE
    and "guard user.bot != true else { return }" in PROFILE
    and "let memberIds = picked.filter { humanIds.contains($0) }" in PROFILE
    and "memberIds: Array(memberIds)" in PROFILE,
    "official accounts must never enter group member candidates or payloads",
)
require(
    "const isOA = (u) => !!(u && (u.oaId || u.oaDigest));" in SERVER,
    "the contacts API must not overfilter rows needed by conversation avatars",
)
require(
    'groupSectionTitle(Tr("联系人"))' in PROFILE
    and "Color.clear.frame(height: max(24, L.safeBottom + 12))" not in PROFILE,
    "the group picker must label the contact directory and avoid fake blank rows",
)
require(
    "private func groupCreatePrimaryButton(" in PROFILE
    and "Color(hex: 0xFF5B63)" in PROFILE
    and "Color(hex: 0xD82F4F)" in PROFILE
    and "Color(hex: 0x9D1B3D)" in PROFILE
    and "GroupCreatePrimaryButtonStyle" in PROFILE
    and "configuration.isPressed && enabled ? 0.982 : 1" in PROFILE,
    "the group action must use the premium ruby system button and explicit disabled state",
)
require(
    "python3 tools/verify-group-preview.py" in WORKFLOW,
    "group preview regression must run in the iOS gate",
)

print("group-preview: passed")
