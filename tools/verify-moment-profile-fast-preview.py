#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(
    encoding="utf-8"
)
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment profile fast-preview failed: " + message)


require(
    "onOpenMoments: { _ in\n                                        pendingMoments = u" in CORE
    and ".fullScreenCover(item: $nextMoments) { target in" in CORE
    and "MomentsView(target: target)" in CORE
    and "nextMoments = moments" in CORE,
    "the contact card must dismiss before presenting the target moments route",
)
require(
    "onAppear {\n            seedMomentPreview()" in CONTACTS
    and "private func seedMomentPreview()" in CONTACTS
    and "thumbs = Array(images.prefix(5))" in CONTACTS
    and "if let list = try? await API.shared.moments(" in CONTACTS
    and "Keep the cached" in CONTACTS
    and "async let momentList" not in CONTACTS
    and "ImageStore.shared.prefetchImage(cover, maxSide: 720)" in CONTACTS,
    "contact cards must seed locally and load remote previews serially",
)
require(
    "private func seedTargetMomentsIfNeeded()" in DISCOVER
    and "guard moments.isEmpty, let userId = feedUserId, !userId.isEmpty else"
    in DISCOVER
    and "let cached = LocalStore.cachedMoments(userId: userId)" in DISCOVER
    and "let available = app.moments.filter {" in DISCOVER,
    "target and personal moments must seed from app and local cache before "
    "the network reload",
)
require(
    "let cacheUserId = feedUserId ?? app.me?.id ?? \"\"" in DISCOVER
    and "LocalStore.saveMoments(mergedPage, userId: cacheUserId)" in DISCOVER,
    "target moment pages must persist so the next profile visit paints locally",
)
require(
    "python3 tools/verify-moment-profile-fast-preview.py" in WORKFLOW,
    "moment profile first-frame regression must stay in the iOS gate",
)

print("moment-profile-fast-preview: passed")
