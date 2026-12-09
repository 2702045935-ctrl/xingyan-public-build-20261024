#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
DETAIL = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
GROUP_INFO = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
MORE_PAGES = (ROOT / "Sources" / "MorePages.swift").read_text(encoding="utf-8")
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
    "var groupMemberCount: Int" in NATIVE
    and "private let groupCountLabel = UILabel()" in NATIVE
    and r'? "(\(configuration.groupMemberCount))"' in NATIVE
    and "groupMemberCount: isGroup" in CHATS
    and 'Text("(\\(liveGroupMemberCount))")' in DETAIL
    and "layoutPriority(1)" in DETAIL,
    "WeChat group titles must keep the count as a secondary suffix while the name truncates first",
)
require(
    'avatarPath.contains("/uploads/group-")' in GROUP_INFO
    and 'avatarPath.contains("/uploads/group-")' in MORE_PAGES,
    "generated group-avatar placeholders must stay on the member mosaic fallback",
)
require(
    "@State private var showGroupCreate = false" in CHATS
    and "private func presentGroupCreate()" in CHATS
    and "private var groupCreateOverlay: some View" in CHATS
    and "if showGroupCreate {" in CHATS
    and "hidesRootTabBar: false" in CHATS
    and "onCancel: {" in CHATS
    and "closeGroupCreate()" in CHATS
    and ".fullScreenCover(isPresented: $showGroupCreate)" not in CHATS
    and 'path.append("newGroup")' not in CHATS
    and "deadline: .now() + XDesign.Motion.page" in CHATS,
    "the home-page group composer must remain layered over the intact page",
)
require(
    "python3 tools/verify-group-preview.py" in WORKFLOW,
    "group preview regression must run in the iOS gate",
)

print("group-preview: passed")
