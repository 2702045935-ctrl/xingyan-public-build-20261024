#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "Sources" / "NativeChatList.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat refresh control verification failed: " + message)


require(
    "private final class ChatRefreshControl: UIRefreshControl" in SOURCE
    and "private let trackLayer = CAShapeLayer()" in SOURCE
    and "private let orbitLayer = CAShapeLayer()" in SOURCE
    and "override func beginRefreshing()" in SOURCE
    and 'forKey: "xingyan.refresh.spin"' in SOURCE
    and "override func endRefreshing()" in SOURCE,
    "the chat list must use a custom native refresh ring",
)
require(
    "let refresh = ChatRefreshControl(frame: .zero)" in SOURCE
    and "let refresh = UIRefreshControl()" not in SOURCE,
    "the list must install the designed refresh control",
)
require(
    "update(progress: pullDistance / 72)" in SOURCE
    and "scrollView.adjustedContentInset.top" in SOURCE,
    "the refresh ring must track native pull distance",
)

print("chat-refresh-control: passed")
