#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
VIEW = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment own publish verification failed: " + message)


require(
    "MomentCreatePayload" in API
    and "async throws -> Moment?" in API
    and "for attempt in 0..<3" in API
    and "return moment" in API
    and "throw lastError" in API,
    "posting must confirm the canonical created moment through idempotent retry",
)
require(
    "locallyPostedMoments" in VIEW
    and "insertLocallyPostedMoment(created)" in VIEW,
    "a successful publish must enter the visible feed immediately",
)
require(
    "pendingLocal + cleanPage.filter" in VIEW,
    "a stale server page must not erase a just-published moment",
)
require(
    'let optimisticID = "local-moment-\\(requestId)"' in VIEW
    and "insertLocallyPostedMoment(optimistic)" in VIEW
    and "resetComposer()\n        Task {" in VIEW
    and "removeLocallyPostedMoment(optimisticID)" in VIEW
    and "video: video?.path" in VIEW,
    "photos and videos must enter the local Moments timeline before upload",
)
require(
    "publishError" in VIEW
    and "Text(publishError)" in VIEW
    and "publishError = message" in VIEW,
    "publish failures must stay visible and must not silently clear the draft",
)
require(
    "requestId: String = UUID().uuidString" in API
    and '"requestId": requestId' in API
    and "publishRequestId" in VIEW
    and "let requestId = publishRequestId" in VIEW
    and "requestId: requestId" in VIEW
    and "createRequestId: requestId" in (
        ROOT / "server" / "server.js"
    ).read_text(encoding="utf-8")
    and "alreadyCreated: true" in (
        ROOT / "server" / "server.js"
    ).read_text(encoding="utf-8"),
    "moment publishing must reuse one idempotency key until the draft commits",
)

CARD = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")
require(
    "likeAvatarStack.spacing = -6" in CARD
    and "likeAvatarStack.addArrangedSubview($0)" in CARD
    and "layer.borderWidth = ringColor == nil ? 0 : 1.5" in CARD,
    "liked-user native avatars must overlap as one connected stack",
)
require(
    "FileManager.default.fileExists(atPath: localVideoPath)" in VIEW
    and "video: video?.path" in VIEW,
    "an optimistic video must open from its local file before upload completes",
)

SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
require(
    "async function ensureMomentFriendIndex" in SERVER
    and "syncFriendshipCacheFromOwners([userId], 650)" in SERVER
    and "await ensureMomentFriendIndex(user.id);" in SERVER,
    "Moments reads must refresh friends from shard owners before visibility filtering",
)
require(
    "/__shard/moment-replicate" in SERVER
    and "moment-replication-outbox.json" in SERVER
    and "JSON.stringify({ op: 'delete', id })" in SERVER
    and "primeMomentReplicationState();" in SERVER,
    "moment publishes and tombstones must replicate durably across shards",
)
require(
    "let mergedPage = applyNewestMomentPage(feed.moments)" in VIEW
    and "LocalStore.saveMoments(mergedPage" in VIEW
    and "forgetMomentLocally(event.momentId)" in VIEW,
    "deleted moments must disappear from live state and the local cache immediately",
)
require(
    "guard !list.isEmpty else" in (
        ROOT / "Sources" / "LocalStore.swift"
    ).read_text(encoding="utf-8"),
    "an empty confirmed feed must clear the stale local Moments cache",
)

print("moment-own-publish: passed")
