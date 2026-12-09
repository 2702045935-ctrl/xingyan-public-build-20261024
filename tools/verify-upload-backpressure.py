#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("upload backpressure verification failed: " + message)


require(
    "let maxParallel = 4" in CHAT
    and "while next < min(maxParallel, total)" in CHAT
    and "while next < min(6, total)" not in CHAT,
    "multi-image uploads must stay below the owner-shard media limit",
)
require(
    "message.contains(\"\u5a92\u4f53\u5904\u7406\u7e41\u5fd9\")" in API
    and "Task.sleep(nanoseconds: delays[attempt])" in API
    and "let delays: [UInt64] = [250_000_000, 600_000_000, 1_200_000_000]"
    in API,
    "transient media backpressure must retry with bounded backoff",
)

print("upload-backpressure: passed")
