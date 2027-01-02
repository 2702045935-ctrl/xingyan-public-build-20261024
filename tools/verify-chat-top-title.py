#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat top title verification failed: " + message)


require(
    "Text(displayedChatHeaderTitle)" in CHATS
    and "private var scrolledChatHeaderTitle: String" in CHATS
    and "let count = max(0, unreadTotal)" in CHATS
    and '"\\(displayedChatHeaderTitle)（\\(count)）"' in CHATS
    and "app.chats.count" not in (
        CHATS.split("private var scrolledChatHeaderTitle", 1)[1]
        .split("private var unreadTotal", 1)[0]
    )
    and "Text(scrolledChatHeaderTitle)" in CHATS
    and "systemTextFont(" in CHATS
    and ".foregroundStyle(C.label)" in CHATS
    and "34," in CHATS.split(
        "private var chatTopHeader: some View", 1
    )[1].split(
        "private var nativeUnreadTotalBadge", 1
    )[0]
    and "relativeTo: .largeTitle" in CHATS
    and "else if chatTopScrolled > 0" in CHATS.split(
        "private var chatTopHeader: some View", 1
    )[1].split(
        "private var nativeUnreadTotalBadge", 1
    )[0]
    and "17," in CHATS.split(
        "private var chatTopHeader: some View", 1
    )[1].split(
        "private var nativeUnreadTotalBadge", 1
    )[0]
    and "matchedGeometryEffect(" in CHATS.split(
        "private var chatTopHeader: some View", 1
    )[1].split(
        "private var nativeUnreadTotalBadge", 1
    )[0]
    and "value: chatTopScrolled" in CHATS,
    "conversation page must keep the large leading title at rest and "
    "scroll-morph it into one centered 17pt title with the live total "
    "unread message count used by the red badge and a spring interaction",
)
require(
    CHATS.count(".padding(.trailing, 152)") >= 2
    and "if chatHeaderShowsStatusTitle" in CHATS
    and "chatHeaderStatus" in CHATS
    and "Text(chatHeaderState.title)" in CHATS
    and "private var chatHeaderShowsStatusTitle: Bool" in CHATS,
    "the conversation large title must own the full leading column, and "
    "connection states must replace that same title slot rather than "
    "creating a second line or floating status outside it",
)
require(
    "Text(chatTopTitle)\n                    .font(pf(22, .bold))" not in CHATS,
    "the oversized chat top title must not return",
)
require(
    "private var navTitle: String {\n        return chatListBrandTitle\n    }"
    in CHATS
    and "chatsHeaderH: CGFloat { 60 }" in CHATS
    and "chatsSearchH" not in CHATS,
    "the centered title group must stay clean without a conversation search "
    "strip, reserving one consistent trailing rail for search, compose and account",
)
require(
    "private enum ChatHeaderState: Equatable" in CHATS
    and "case collecting" in CHATS
    and "case refreshing" in CHATS
    and "case updating" in CHATS
    and "case connecting" in CHATS
    and "case offline" in CHATS
    and "case live" in CHATS
    and "case updated" in CHATS
    and "chatHeaderStatus" in CHATS
    and "if chatFilter != .all" not in CHATS.split("private var chatTopHeader", 1)[1].split(
        "private var nativeUnreadTotalBadge", 1
    )[0],
    "the IM title area must show live connection states instead of category selection",
)

print("chat-top-title: passed")
