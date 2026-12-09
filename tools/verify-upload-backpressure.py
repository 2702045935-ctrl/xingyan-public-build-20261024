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
    "Task.sleep(nanoseconds: delays[attempt])" not in API,
    "upload admission control must queue on the server, not retry at the client",
)

print("upload-backpressure: passed")
