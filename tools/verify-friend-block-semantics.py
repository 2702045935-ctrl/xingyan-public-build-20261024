#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
PRIVACY = (ROOT / "Sources" / "PrivacyView.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("friend/block semantics verification failed: " + message)


require(
    "var addState: String?" in API
    and "var addReason: String?" in API
    and "var blockedMe: Bool?" in API,
    "search results must decode the server's authoritative add/block state",
)
require(
    'let state = sentTo.contains(u.id) ? "requested" : (u.addState ?? rel)' in PROFILE
    and 'state == "blocked"' in PROFILE
    and 'state == "blocked_by_peer" || state == "banned"' in PROFILE
    and 'disabledResultChip(Tr("已加入黑名单"))' in PROFILE
    and 'disabledResultChip(Tr("暂时无法添加"))' in PROFILE,
    "blocked and unavailable accounts must not show an add-friend action",
)
require(
    ".contentShape(Rectangle())\n        .onTapGesture {\n            target = u\n        }" in PROFILE,
    "tapping a search result must open the profile before sending a request",
)

blocked = SERVER.index("else if (blocked) { addState = 'blocked'")
friend = SERVER.index("else if (relation === 'friend')")
pending = SERVER.index("else if (relation === 'requested')")
require(
    blocked < friend < pending,
    "block state must take precedence over stale friendship request state",
)
require(
    "if (existing && existing.block === true)" in SERVER
    and "block: true,\n          blockedAt: existing.blockedAt || now()" in SERVER
    and "parts[1] === 'blocklist'" in SERVER,
    "deleting a friend must not silently remove the blacklist entry",
)
require(
    "func blockedUsers() async throws -> [User]" in API
    and "struct FriendBlocklistView: View" in PRIVACY
    and "API.shared.blockedUsers()" in PRIVACY
    and "setFriendMeta(userId: user.id, block: false)" in PRIVACY,
    "friend permissions need a reachable blacklist and unblock path",
)
require(
    "private var relationshipEdges: [String: RelationshipEdge] = [:]" in APP
    and 'let key = "chris.relationshipEdges.v1." + userId' in APP
    and "func applyFriendBlocked(userId: String," in APP
    and "func isFriendBlocked(_ userId: String) -> Bool" in APP
    and "relationshipEdges[userId]?.blockState == \"blocked\"" in APP
    and "private var peerIsBlockedByMe: Bool" in (
        ROOT / "Sources" / "ChatDetailView.swift"
    ).read_text(encoding="utf-8")
    and "!peerId.isEmpty && app.isFriendBlocked(peerId)" in (
        ROOT / "Sources" / "ChatDetailView.swift"
    ).read_text(encoding="utf-8")
    and "if !peerIsBlockedByMe" in (
        ROOT / "Sources" / "ChatDetailView.swift"
    ).read_text(encoding="utf-8")
    and "app.applyFriendBlocked(userId: user.id, blocked: false)" in PRIVACY
    and "contactVisualRevision &+= 1" in APP
    and "struct RelationshipEdge: Equatable, Codable" in API,
    "block state must be durable, reconnect-weathered and applied to "
    "message and call controls without a dead first frame",
)
require(
    "alreadyRequested: true" in SERVER
    and "alreadyAccepted: true" in SERVER
    and "alreadyCreated: true" in SERVER
    and "createRequestId: requestId" in SERVER
    and "requestId: groupCreateRequestId" in PROFILE
    and "requestId: String = UUID().uuidString" in API,
    "friend requests, accept and group creation must be idempotent operations",
)
require(
    "async function relationshipGuardAcrossShards" in SERVER
    and "if (!guard || !guard.available)" in SERVER
    and "if (guard.blockedByOwner)" in SERVER
    and "if (guard.blockedByPeer)" in SERVER
    and "deleted: edge.friendState === 'deleted'" in SERVER
    and "app.isFriendBlocked(u.id)" in CONTACTS
    and "app.isFriendBlocked(peer.id)" in GROUP
    and "peerBlockedByMe" not in (
        ROOT / "Sources" / "ChatDetailView.swift"
    ).read_text(encoding="utf-8"),
    "all host surfaces must share one authoritative block decision and the "
    "server must fail closed across shards",
)

print("friend-block-semantics: passed")
