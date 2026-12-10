#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("pinned chat order verification failed: " + message)


order_block = APP[
    APP.index("private func orderedChatsForList"):
    APP.index("private func mergeServerChat", APP.index("private func orderedChatsForList"))
]
require(
    "rows.filter { $0.pinned == true }.sorted" in order_block
    and "pinnedRanks[$0.id] ?? Int.max" in order_block
    and "return $0.id < $1.id" in order_block,
    "pinned rows must have a stable rank independent of server activity",
)
require(
    "private func ensurePinnedRanksLoaded()" in APP
    and 'UserDefaults.standard.data(forKey: "chris.pinnedOrder." + userId)' in APP
    and "private func persistPinnedRanks()" in APP,
    "pinned order must persist per signed-in account",
)
require(
    "pinnedRanks[chatId] = (pinnedRanks.values.min() ?? 0) - 1" in APP
    and "pinnedRanks.removeValue(forKey: chatId)" in APP,
    "new pins must enter at the top and unpins must release their slot",
)

print("pinned-chat-order: passed")
