#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
EVENTS = (ROOT / "Modules" / "MusicFeature" /
          "RecommendationEngine.swift").read_text(encoding="utf-8")
PLAYER = (ROOT / "Modules" / "MusicFeature" /
          "MusicShare.swift").read_text(encoding="utf-8")
MODES = (ROOT / "Modules" / "MusicFeature" /
         "MusicPlayerModeSidebar.swift").read_text(encoding="utf-8")
PLACEMENT = (ROOT / "server" / "lib" / "shard-data-placement.js").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("Douyin-grade music recommendation failed: " + message)


require(
    "MUSIC_RECOMMEND_FILE = 'music-recommend.json'" in SERVER
    and "function recordMusicEvents(" in SERVER
    and "function musicGlobalStats(" in SERVER
    and "function musicUserSignals(" in SERVER
    and "function musicCollaborativeScores(" in SERVER
    and "sessionBoost" in SERVER
    and "function mixMusicTrafficPools(" in SERVER
    and "precision: 0.44" in SERVER
    and "fresh: 0.30" in SERVER
    and "exploration: 0.24" in SERVER
    and "trafficPool" in SERVER,
    "server ranking must combine events, global completion, session interest, collaboration and traffic pools",
)
require(
    "parts[1] === 'events'" in SERVER
    and "parts[1] === 'recommend'" in SERVER
    and "musicTracks(user.id, mode)" in SERVER
    and "music-recommend.json" in PLACEMENT,
    "the recommendation endpoints and replicated event data must be wired",
)
require(
    "func musicEvents(" in API
    and "func musicRecommendations(" in API
    and "var recommendScore: Double?" in PLAYER
    and "var completionRate: Double?" in PLAYER
    and "var trafficPool: String?" in PLAYER
    and "serverRecommendation" in PLAYER
    and "adaptiveRefreshTask" in PLAYER
    and "private func refreshAdaptiveRecommendations" in PLAYER
    and "MusicPlayer.shared.setQueue(selected, adaptive: true)" in PLAYER,
    "the client must upload events and refresh an adaptive recommendation tail",
)
require(
    "private var outbox: [RemoteEvent]" in EVENTS
    and "func flushRemote()" in EVENTS
    and "API.shared.musicEvents" in EVENTS
    and ".play, .complete, .like, .unlike, .share" in EVENTS,
    "high-value playback events must be durable and uploaded immediately",
)
require(
    "listeningModeID: String" in PLAYER
    and "$0.id == listeningModeID" in PLAYER
    and "return hash % 901" in PLAYER
    and "listeningMode.affinity(for: track)" in PLAYER
    and "private var affinityTerms: [String]" in MODES
    and "func affinity(for track: MusicTrack) -> Int" in MODES
    and 'case "heartbreak":' in MODES
    and 'case "gaming", "game-score":' in MODES
    and "let catalog = tracks.isEmpty ? player.queue : tracks" in PLAYER
    and "listeningModeID: item.id" in PLAYER
    and "if let first = rebuilt.first" in PLAYER
    and "rebuilt.contains(where: { $0.id == current.id })" not in PLAYER,
    "each listening mode must rebuild from the whole catalog, use semantic "
    "mode affinity and start with that mode's own first track",
)
require(
    "python3 tools/verify-music-recommendation-douyin.py" in WORKFLOW,
    "the recommendation-system regression must run in the iOS gate",
)

print("music-recommendation-douyin: passed")
