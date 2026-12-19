#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
KERNEL = (ROOT / "server" / "lib" / "moment-nearby-ranking.js").read_text(
    encoding="utf-8"
)
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
VIEW = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(
    encoding="utf-8"
)
COMMENTS = (ROOT / "Sources" / "MomentCommentsSheet.swift").read_text(
    encoding="utf-8"
)
FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(
    encoding="utf-8"
)
LIKES = (ROOT / "Sources" / "MomentLikesViews.swift").read_text(
    encoding="utf-8"
)
TEST = (ROOT / "server" / "test" / "moment-nearby-ranking.test.js").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("nearby moments algorithm verification failed: " + message)


require(
    "class MomentNearbyRankingKernel" in KERNEL
    and "EVENT_WEIGHT" in KERNEL
    and "impression: -0.018" in KERNEL
    and "not_interested: -13.0" in KERNEL
    and "type === 'hide' || type === 'not_interested'" in KERNEL
    and "profile.suppressedAuthors" in KERNEL
    and "const distance = Math.exp(" in KERNEL
    and "const freshness = Math.exp(-ageHours / 34)" in KERNEL
    and "const social = clamp(" in KERNEL
    and "const interest = clamp(" in KERNEL
    and "const novelty = 1 / (1 + impressions * 0.14)" in KERNEL
    and "function diversify(rows, limit)" in KERNEL
    and "protectedPage && totalForAuthor >= 2" in KERNEL
    and "explorationTurn" in KERNEL
    and "hash01(" in KERNEL
    and "trimProfile(profile)" in KERNEL
    and "fs.renameSync(temp, this.file)" in KERNEL,
    "nearby recommendations must use persistent multi-signal recall, "
    "ranking, fatigue, negative feedback, exploration and reranking",
)
require(
    "momentNearbyRankingKernel = new MomentNearbyRankingKernel" in SERVER
    and "feedMode === 'nearby'" in SERVER
    and "nearbySnapshotAcrossShards()" in SERVER
    and "nearbyKm(origin, row)" in SERVER
    and "momentNearbyRankingKernel.rank(" in SERVER
    and "friendIds: Array.from(friendSetForFeed)" in SERVER
    and "out.nearbyKm = Math.round(" in SERVER
    and "out.nearbyReason = recommendation.reason" in SERVER
    and "parts[1] === 'events'" in SERVER
    and "momentNearbyRankingKernel.record(user.id, body.events)" in SERVER
    and "if (!isFriend && visibility !== 'public') return false" in SERVER,
    "the server must only recall opted-in nearby authors and rank their "
    "visible public moments with explicit nearby feedback events",
)
require(
    "mode: String? = nil" in API
    and "radiusKm: Double? = nil" in API
    and 'path += "&mode=\\(encoded)"' in API
    and "func momentNearbyEvents(" in API
    and "var nearbyKm: Double? = nil" in API
    and "var nearbyReason: String? = nil" in API
    and "var nearbyRecall: [String: Double]? = nil" in API,
    "the client API must carry real coordinates and parse ranking metadata",
)
require(
    "var nearbyVisible: Bool? = nil" in API
    and "nearbyVisible: Bool = false" in API
    and '"nearbyVisible": nearbyVisible' in API
    and "const nearbyVisible = body.nearbyVisible === true" in SERVER
    and "moment.nearbyLat = nearbyRound(nearbyLat)" in SERVER
    and "moment.nearbyLng = nearbyRound(nearbyLng)" in SERVER
    and "nearbyVisible: m.nearbyVisible === true" in SERVER
    and "if (m.nearbyVisible !== true) return false" in SERVER
    and "function momentOpenableByViewer(m, viewerId)" in SERVER
    and "@State private var nearbyVisible = false" in VIEW
    and "private var nearbyComposerRow: some View" in VIEW
    and "private func setNearbyVisibility(_ enabled: Bool)" in VIEW
    and "nearbyVisible: postingNearbyVisible" in VIEW
    and "nearbyLat: postingNearbyLat" in VIEW
    and "nearbyLng: postingNearbyLng" in VIEW,
    "publishing to nearby must be an explicit real location-aware opt-in "
    "stored by the server and required by the nearby feed",
)
require(
    "@StateObject private var nearbyLocator = NearbyLocator()" in VIEW
    and "private var feedScope: FeedScope = .friends" in VIEW
    and "private var momentScopePicker: some View" in VIEW
    and "nearbyFeedBanner" in VIEW
    and "private func reloadNearbyMoments() async" in VIEW
    and 'mode: "nearby"' in VIEW
    and "nearbyLocator.start()" in VIEW
    and "private func recordMomentFeedback(" in VIEW
    and 'recordMomentFeedback("impression"' in VIEW
    and 'recordMomentFeedback("open"' in VIEW
    and 'momentFeedbackQueue.count >= 80' in VIEW
    and 'Button(Tr("不感兴趣"), role: .destructive)' in VIEW
    and "momentFeedRevision &+= 1" in VIEW
    and "if let km = moment.nearbyKm" in ROW,
    "Moments must expose a real nearby scope, location states, batched "
    "feedback and an explicit not-interested action",
)
require(
    "private var isNearbyIslandFeed: Bool" in VIEW
    and "enum NearbyIslandPalette" in VIEW
    and "private struct NearbyIslandScene: View" in VIEW
    and "private struct NearbyIslandBackdrop: View" in VIEW
    and "private struct NearbyIslandHeader: View" in VIEW
    and "struct NearbyIslandWavePattern: View" in VIEW
    and "private struct NearbyIslandMedallion: View" in VIEW
    and "private struct NearbyIslandRadiusPill: View" in VIEW
    and "NearbyIslandBackdrop(dark: momentsIsDark)" in VIEW
    and "NearbyIslandHeader(" in VIEW
    and "NearbyIslandRadiusPill(" in VIEW
    and "lighthouseBase" in VIEW
    and "palmBase" in VIEW
    and "NearbyIslandWavePattern(opacity:" in VIEW
    and "static func feedSurface(_ dark: Bool)" in VIEW
    and "static func socialSurface(_ dark: Bool)" in VIEW
    and "islandTheme: isNearbyIslandFeed" in VIEW
    and "private func nearbyIslandActionButton(" in VIEW,
    "the nearby beach scope must use a dedicated island scene with sea, "
    "waves, islands, lighthouse, palm, island-glass banner and medallion "
    "states rather than a generic themed feed",
)
require(
    "var islandTheme = false" in ROW
    and "self.islandTheme = actions.islandTheme" in ROW
    and "NearbyIslandPalette.feedSurface" in ROW
    and "NearbyIslandPalette.socialSurface" in ROW
    and "NearbyIslandPalette.divider" in ROW
    and "islandStyle: isNearbyIslandFeed" in VIEW
    and "var islandStyle: Bool" in COMMENTS
    and "NearbyIslandPalette.feedSurface(islandDark)" in COMMENTS
    and "NearbyIslandWavePattern(" in COMMENTS
    and "NearbyIslandPalette.commentGlass(islandDark)" in COMMENTS
    and "NativeMomentFeed" not in COMMENTS
    and "var islandStyle: Bool = false" in LIKES
    and "NearbyIslandPalette.commentTop(islandDark)" in LIKES
    and "MomentLikesSheet(likes: likes, islandStyle: islandStyle)" in LIKES
    and "NearbyIslandPalette" not in FEED
    and "islandTheme" not in FEED,
    "the nearby theme must recolour the existing presentation cells and "
    "comments drawer through static palette hooks without touching the "
    "NativeMomentFeed scroll/prefetch kernel",
)
require(
    "let keepsVisibleFeed = nearbyFeedState != .idle" in VIEW
    and "if let cachedLat, let cachedLng" in VIEW
    and "try? await Task.sleep(nanoseconds: 100_000_000)" in VIEW
    and "ViewThatFits(in: .horizontal)" in VIEW
    and "private var nearbyStateLead: some View" in VIEW
    and "size: 50" in VIEW
    and "private struct NearbyIslandRadiusPill: View" in VIEW,
    "nearby refresh must reuse cached coordinates, preserve visible rows "
    "while loading, and use a compact adaptive island status strip",
)
require(
    "reranking must cap a single author in the first page" in TEST
    and "not interested must suppress that author" in TEST
    and "close fresh content must outrank far stale content" in TEST,
    "the ranking kernel must have regression coverage for proximity, "
    "freshness, negative feedback and author diversity",
)

print("nearby-moments-algorithm: passed")
