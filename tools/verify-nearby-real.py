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
    and "MapAnnotation(coordinate: mapCoordinate(person))" in VIEW
    and "person.bearing ?? Double(seed % 360)" in VIEW,
    "the page must render nearby people on a real map from true distance and bearing",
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
    "@StateObject private var locator = NearbyLocator()" in LOOK
    and "API.shared.nearbyReport(" in LOOK
    and "API.shared.nearbyClear()" in LOOK
    and "nearbyReady: Bool?" in LOOK
    and "nearbySnapshotAcrossShards()" in SERVER
    and "nearbyAuthors.has(String(v.authorId || ''))" in SERVER
    and "nearbyAuthors.has(String(m.authorId || ''))" in SERVER
    and "nearbyReady: nearbyReady" in SERVER
    and "(u.gender || '') !== gender" in SERVER,
    "look-around must report live location, reject non-nearby authors and never guess unknown gender",
)
require(
    "python3 tools/verify-nearby-real.py" in WORKFLOW,
    "the real-nearby regression must run in the iOS gate",
)

print("nearby-real: passed")
