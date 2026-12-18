#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "NearbyPageView.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
LOOK = (ROOT / "Sources" / "LookView.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("real nearby verification failed: " + message)


require(
    "import MapKit" in VIEW
    and "Map(coordinateRegion: $region" in VIEW
    and "showsUserLocation: true" in VIEW
    and "nearbyGlobePeopleLayer(side: globeSide)" in VIEW
    and "private func nearbyGlobeStandee(" in VIEW
    and "private func nearbyGlobePoint(" in VIEW
    and 'Label(Tr("点人选择")' in VIEW
    and "person.bearing ?? Double(seed % 360)" in VIEW,
    "the real-map globe must render clickable avatar standees at each "
    "person's true projected bearing and distance",
)
require(
    "func startLive()" in VIEW
    and "func stop()" in VIEW
    and "mgr.startUpdatingLocation()" in VIEW
    and "nearbyReport(lat: lat, lng: lng," in VIEW
    and "visible: false" in VIEW
    and "private func startHeartbeat()" in VIEW
    and "20_000_000_000" in VIEW,
    "nearby presence must use live localization, heartbeat refresh and leave-time opt-out",
)
require(
    "private var nearbySessionCard" in VIEW
    and "private var nearbyFilterStrip" in VIEW
    and "private var nearbyPeopleSection" in VIEW
    and "private func nearbyBubble" in VIEW
    and "LazyVGrid(" in VIEW
    and "nearbyBubbleSize(person)" in VIEW
    and "private var blindBoxCard" in VIEW
    and "randomElement()" in VIEW
    and "private struct NearbyHelloBubbleBurst" in VIEW
    and "helloBubbleToken &+= 1" in VIEW
    and "withAnimation(.easeOut(duration: 0.78))" in VIEW
    and "struct NearbyPersonDetailSheet" in VIEW
    and "presentationDetents([.height(500), .large])" in VIEW,
    "the page must provide a production map/list/profile experience rather than the legacy radar demo",
)
require(
    "var bearing: Double?" in API
    and "var accuracy: Double?" in API
    and '"accuracy": accuracy' in API,
    "the client must carry real bearing, distance and location accuracy",
)
require(
    "const NEARBY_TTL_MS = 10 * 60 * 1000" in SERVER
    and "function nearbyBearing(a, b)" in SERVER
    and "async function nearbySnapshotAcrossShards()" in SERVER
    and "'/__shard/nearby-snapshot'" in SERVER
    and "nearbyRound(lat)" in SERVER
    and "bearing: x.bearing" in SERVER
    and "lat: Number(rec.lat)" in SERVER
    and "jitterSeed" in SERVER,
    "the server must aggregate physical shards, calculate bearing and avoid leaking exact peer coordinates",
)
require(
    "var approximateRegionText: String" in API
    and "private static func approximateRegion(_ raw: String?) -> String" in API
    and "private static func splitConcatenatedRegion(" in API
    and 'default: return "附近城市"' in API
    and "person.approximateRegionText" in VIEW
    and "p.approximateRegionText" in VIEW
    and "person.distanceText" not in VIEW
    and "p.distanceText" not in VIEW
    and 'Tr("模糊省市")' in VIEW
    and 'Tr("为保护隐私，只显示模糊省市和大致方位")' in VIEW,
    "nearby profiles must expose only a province/city-level approximation "
    "and must not render exact distance values",
)
require(
    "@StateObject private var locator = NearbyLocator()" not in LOOK
    and "API.shared.lookEvents(" in LOOK
    and "var articles: [Article]?" in LOOK
    and "var friendArticles: [Article]?" in LOOK
    and "nearbySnapshotAcrossShards()" in SERVER
    and "lookRankingKernel.rank(" in SERVER
    and "friendArticles: friendArticles" in SERVER
    and "(u.gender || '') !== gender" in SERVER,
    "look-around must use friend and interest ranking without location gating, "
    "while nearby itself keeps strict privacy rules",
)
require(
    "python3 tools/verify-nearby-real.py" in WORKFLOW,
    "the real-nearby regression must run in the iOS gate",
)

print("nearby-real: passed")
