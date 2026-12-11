#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
BALL = (
    ROOT / "Modules" / "MusicFeature" / "MiniPlayerBall.swift"
).read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("music ball chat overlay verification failed: " + message)


require(
    "MiniPlayerBall(hidden: tab == 0)" in MAIN
    and "MiniPlayerBall(hidden: musicSheet.open)" not in APP,
    "the root tab layer must own one global music ball instead of stacking duplicates",
)
require(
    "private func chatDest" in CHATS
    and ".toolbar(.hidden, for: .navigationBar)\n            .overlay {\n"
        "                MiniPlayerBall()\n"
        "                    .zIndex(260)\n"
        "            }" in CHATS,
    "the chats navigation stack must mount the music ball above pushed chat destinations",
)
require(
    "python3 tools/verify-music-ball-chat-overlay.py" in WORKFLOW,
    "the music ball conversation regression must run in the iOS gate",
)
require(
    '@Environment(\\.accessibilityReduceMotion) private var reduceMotion' in BALL
    and "private static let rotationTimer = Timer.publish(" in BALL
    and "guard showing, player.playing," in BALL
    and "!reduceMotion, !dragging else { return }" in BALL
    and ".rotationEffect(.degrees(coverRotation))" in BALL
    and "every: 1.0 / 30.0" in BALL,
    "the floating music disc must rotate only while playing and honor Reduce Motion",
)

print("music-ball-chat-overlay: passed")
