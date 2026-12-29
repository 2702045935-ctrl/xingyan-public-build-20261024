#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat top title verification failed: " + message)


require(
    "Text(displayedChatHeaderTitle)" in CHATS
    and "systemTextFont(\n"
        "                            30,\n"
        "                            .bold,\n"
        "                            relativeTo: .largeTitle\n"
        "                        )" in CHATS
    and ".tracking(-0.34)" in CHATS
    and ".foregroundStyle(C.label)" in CHATS,
    "connection states must reuse the latest Apple large navigation title",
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
    "the iOS 27 large title must stay clean with a 42pt search layer below",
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
