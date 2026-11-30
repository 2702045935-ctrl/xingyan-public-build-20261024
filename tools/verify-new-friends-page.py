#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("new-friends page verification failed: " + message)


require(
    "List {" in PROFILE
    and ".listStyle(.plain)" in PROFILE
    and ".listRowInsets(EdgeInsets())" in PROFILE
    and ".environment(\\.defaultMinListRowHeight, 0)" in PROFILE
    and ".swipeActions(edge: .trailing, allowsFullSwipe: false)" in PROFILE
    and "deleteRequestRecord(user, isIncoming: isIncoming)" in PROFILE
    and "respond(user, false, quiet: true)" in PROFILE,
    "every friend-request record must use native left-swipe deletion",
)
require(
    "let incomingIds = Set(incomingRows.map(\\.id))" in PROFILE
    and "let addedIds = Set(shownAdded.map(\\.id))" in PROFILE
    and "let expiredIds = Set(incomingRows.filter(requestExpired).map(\\.id))" in PROFILE
    and "shownIncoming.contains" not in PROFILE
    and "let dated = shownRequests.map" in PROFILE,
    "long request lists must precompute row state and date buckets once per render",
)
require(
    "return days < 3 ? Tr(\"近三天\") : Tr(\"三天前\")" in PROFILE,
    "request dates must use the measured two-bucket time layout",
)
require(
    "Avatar(path: user.avatarPath, size: 40, radius: 6)" in PROFILE
    and "HStack(spacing: 11)" in PROFILE
    and "pfStyled(size: 17, weight: .regular)" in PROFILE
    and "pfStyled(size: 14, weight: .regular)" in PROFILE
    and "pfStyled(size: 15, weight: .regular)" in PROFILE
    and "let rowHeight: CGFloat = isIncoming && !isExpired ? 66 : 60" in PROFILE,
    "avatar, name, note, status and request-row heights must match the measured PT layout",
)
require(
    ".frame(height: 30)\n        .background(pageCanvas)" in PROFILE
    and ".padding(.leading, 16)" in PROFILE
    and ".padding(.trailing, 24)" in PROFILE
    and ".frame(height: 0.5)\n                .padding(.leading, 20)" in PROFILE,
    "section headers and separators must use the measured WeChat rhythm",
)
require(
    "hiddenRequestIds" in PROFILE
    and "hiddenRequestsStorageKey" in PROFILE
    and '"chris.newFriends.hidden.v1."' in PROFILE,
    "deleted request records must stay hidden per account after reopen",
)

print("new-friends-page: passed")
