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
    "onOpenMoments: { _ in\n                                        nextMoments = u" in CORE
    and "navigationDestination(isPresented: Binding(" in CORE
    and "MomentsView(target: target)" in CORE
    and "pendingMoments" not in CORE,
    "moments must push directly from the contact card without a second modal handoff",
)
require(
    "onAppear {\n            seedMomentPreview()" in CONTACTS
    and "private func seedMomentPreview()" in CONTACTS
    and "thumbs = Array(images.prefix(5))" in CONTACTS
    and "async let momentList: [Moment]? = try? await API.shared.moments(" in CONTACTS
    and "ImageStore.shared.prefetchImage(cover, maxSide: 720)" in CONTACTS,
    "contact cards must seed and prefetch the moments preview before remote completion",
)
require(
    "private func seedTargetMomentsIfNeeded()" in DISCOVER
    and "guard moments.isEmpty, let target else { return }" in DISCOVER
    and "let cached = LocalStore.cachedMoments(userId: target.id)" in DISCOVER
    and "let available = app.moments.filter {" in DISCOVER,
    "target moments must seed from app and local cache before the network reload",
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
