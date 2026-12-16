#!/usr/bin/env python3
"""Old-to-new chat return must page from its own contiguous cursor."""

from __future__ import annotations


PAGE_SIZE = 120
WINDOW_LIMIT = 600


class NewerReturnModel:
    def __init__(self) -> None:
        self.server_latest = 1001
        # Start in an older window with one live tail message already appended.
        self.items = list(range(2, 601)) + [1001]
        self.cursor = 600
        self.has_newer = True

    def add_live(self, seq: int) -> None:
        self.server_latest = seq
        self.items = sorted(set(self.items).union([seq]))
        if len(self.items) > WINDOW_LIMIT:
            self.items = self.items[-WINDOW_LIMIT:]
        if not self.has_newer:
            assert seq == self.cursor + 1
            self.cursor = seq

    def consume_newer(self) -> int:
        assert self.has_newer
        start = self.cursor + 1
        end = min(self.server_latest, start + PAGE_SIZE - 1)
        if start > end:
            raise AssertionError("cursor moved past an unfilled gap")
        page = list(range(start, end + 1))
        more = end < self.server_latest
        self.cursor = page[-1]
        self.items = sorted(set(self.items).union(page))
        if len(self.items) > WINDOW_LIMIT:
            self.items = self.items[-WINDOW_LIMIT:]
        self.has_newer = more
        if not more:
            self.cursor = max(self.cursor, self.items[-1])
        return len(page)


def verify_source() -> None:
    from pathlib import Path

    root = Path(__file__).resolve().parents[1]
    chat = (root / "Sources" / "ChatDetailView.swift").read_text(
        encoding="utf-8"
    )
    timeline = (root / "Sources" / "NativeChatTimeline.swift").read_text(
        encoding="utf-8"
    )
    workflow = (root / ".github" / "workflows" / "build-ios.yml").read_text(
        encoding="utf-8"
    )

    def require(condition: bool, message: str) -> None:
        if not condition:
            raise SystemExit("chat newer return verification failed: " + message)

    load_newer = chat[
        chat.index("private func loadNewer() async"):
        chat.index("private func autoOpenShopCard()")
    ]
    load_older = chat[
        chat.index("private func loadOlder() async"):
        chat.index("private func loadNewer() async")
    ]
    append = chat[
        chat.index("private func appendVisibleMessage"):
        chat.index("/// Local stress profile only")
    ]
    require(
        "@State private var newerHistoryCursor = 0" in chat
        and "let cursor = newerHistoryCursor" in load_newer
        and "anchorSeq: cursor" in load_newer
        and "newestHistorySeq" not in load_newer.split("let cursor =")[0]
        and "hasNewer = more" in load_newer
        and "newerHistoryCursor = more ? rawMax : max(rawMax, newestHistorySeq)"
        in load_newer,
        "old-to-new paging must use an independent contiguous page cursor",
    )
    require(
        "if overflow > 0 {\n                hasNewer = true\n"
        "                newerHistoryCursor = bounded.lazy.compactMap(\\.seq).max()"
        in load_older
        and "if !hasNewer, let seq = message.seq, seq > 0" in append
        and "else if seq > newerHistoryCursor + 1" in append
        and "hasNewer = true" in append,
        "live tail messages may stay visible but must never advance past an "
        "unfilled old-to-new gap",
    )
    require(
        "private var newerAwaitingApply = false" in timeline
        and "private var newerRunwayPending = false" in timeline
        and "private func requestNewerIfNearEnd()" in timeline
        and "guard parent.hasNewer," in timeline
        and "parent.desiredPageSize" in timeline
        and "self?.requestNewerIfNearEnd()" in timeline
        and "if active { requestNewerIfNearEnd() }" in timeline
        and "private var olderAwaitingApply = false" in timeline
        and "private func requestOlderIfNearStart()" in timeline,
        "the reverse runway must be isolated from the unchanged older-page "
        "prefetch structure",
    )
    pre_anchor = timeline[
        timeline.index("self.publishVisibleRange(collection)"):
        timeline.index("if let tail = self.pendingTailID")
    ]
    anchor_start = timeline.index("attrs.frame.minY - anchor.1")
    anchor_end = timeline.index(
        "ChatScrollHandle.shared.clearPendingPrepend()",
        anchor_start
    )
    require(
        "continueNewerRunway" not in pre_anchor
        and "if continueNewerRunway" in timeline[anchor_start:anchor_end],
        "a newer runway continuation must be evaluated only after the old "
        "viewport anchor has been restored, otherwise it can cascade pages "
        "against pre-compensation indices",
    )
    require(
        "python3 tools/verify-chat-newer-return.py" in workflow,
        "old-to-new return regression must run in the iOS gate",
    )


def verify_model() -> None:
    model = NewerReturnModel()
    pages = 0
    while model.has_newer:
        model.consume_newer()
        pages += 1
        if pages == 1:
            # A live message arrives while the first gap page is in flight.
            model.add_live(1002)
        if pages == 3:
            model.add_live(1003)
        if pages > 20:
            raise AssertionError("old-to-new return did not converge")

    if model.has_newer:
        raise AssertionError("old-to-new return stayed in paging state")
    if model.items != list(range(404, 1004)):
        missing = sorted(set(range(404, 1004)).difference(model.items))
        raise AssertionError(
            f"returned window is not contiguous at latest: missing={missing}"
        )
    if model.cursor != 1003:
        raise AssertionError(f"latest cursor is {model.cursor}, expected 1003")


if __name__ == "__main__":
    verify_source()
    verify_model()
    print("chat-newer-return: passed")
