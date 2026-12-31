#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat top title verification failed: " + message)


require(
    "Text(displayedChatHeaderTitle)" in CHATS
    and "systemTextFont(" in CHATS
    and ".foregroundStyle(C.label)" in CHATS
    and "34," in CHATS.split(
        "private var chatTopHeader: some View", 1
    )[1].split(
        "private var nativeUnreadTotalBadge", 1
    )[0]
    and "relativeTo: .largeTitle" in CHATS
    and "17," not in CHATS.split(
        "private var chatTopHeader: some View", 1
    )[1].split(
        "private var nativeUnreadTotalBadge", 1
    )[0]
    and "if chatTopScrolled > 0" not in CHATS.split(
        "private var chatTopHeader: some View", 1
    )[1].split(
        "private var nativeUnreadTotalBadge", 1
    )[0],
    "conversation page must render one large title directly in its original "
    "top-left header slot without a second compact or external title",
)
require(
    ".frame(maxWidth: .infinity, alignment: .leading)\n"
    "            .padding(.trailing, 104)" in CHATS
    and "chatHeaderStatus\n"
    "            }\n"
    "            .frame(maxWidth: .infinity, alignment: .leading)"
    in CHATS.split(
        "private var chatTopHeader: some View", 1
    )[1].split(
        "private var nativeUnreadTotalBadge", 1
    )[0],
    "the conversation large title must own the full leading column so it "
    "cannot collapse to zero width behind the native controls, and every "
    "connection state must remain in that same title slot",
)
require(
    "Text(chatTopTitle)\n                    .font(pf(22, .bold))" not in CHATS,
    "the oversized chat top title must not return",
)
require(
    "private var navTitle: String {\n        return chatListBrandTitle\n    }"
    in CHATS
    and "chatsHeaderH: CGFloat { 60 }" in CHATS
    and "chatsSearchH: CGFloat { 42 }" in CHATS,
    "the centered title group must stay clean with a 42pt search layer below",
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
