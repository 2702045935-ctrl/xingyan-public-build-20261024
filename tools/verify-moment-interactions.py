#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CELL = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(
    encoding="utf-8"
)
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(
    encoding="utf-8"
)
COMMENTS = (ROOT / "Sources" / "MomentCommentsSheet.swift").read_text(
    encoding="utf-8"
)
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
MOMENT_CELL = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(
    encoding="utf-8"
)
NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")
LIKE_SHEET = (ROOT / "Sources" / "MomentLikesViews.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
LIKE_ACTION = CELL.split("@objc private func toggleLike()", 1)[1].split(
    "@objc private func openLikes()", 1
)[0]
DISCOVER_LIKE = DISCOVER.split("private func like(", 1)[1].split(
    "private func togglePin(", 1
)[0]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment interaction verification failed: " + message)


require(
    "private var likeInFlight = false" in CELL
    and "private var likeGeneration = 0" in CELL
    and "private var queuedLikeDesired: Bool?" in CELL
    and "private func sendLike(" in CELL
    and "actions.like(moment, desired)" in CELL
    and "guard let self, self.likeGeneration == generation" in CELL
    and "self.presentLike(\n                    self.confirmedLiked" in CELL,
    "feed likes need one in-flight mutation, a generation token and failure rollback",
)
require(
    "private func refreshLikePresentation(" in CELL
    and "presentLike(\n            desired,\n            from: base,\n            moment: moment,\n            actions: actions\n        )"
    in LIKE_ACTION
    and "private func presentLike(" in CELL
    and "refreshLikePresentation(effective, actions: actions)" in CELL
    and "configureSocial(moment, actions: actions)" not in LIKE_ACTION
    and "CATransition" not in CELL
    and "let previousMomentID = moment?.id" in CELL
    and "if item.moment.likedByMe == pendingLike,\n                   !likeInFlight,\n                   queuedLikeDesired == nil"
    in CELL,
    "likes must update their own surface without rebuilding comment text "
    "or dropping an optimistic state during a slower feed reload",
)
require(
    "completion(err)" in DISCOVER_LIKE
    and "completion(nil)" in DISCOVER_LIKE
    and "await reload()" not in DISCOVER_LIKE,
    "discover like actions must confirm locally without reloading and "
    "re-laying out unrelated moment text",
)
require(
    "confirmedMomentReplacements: [String: String]" in DISCOVER
    and "confirmedMomentReplacements[optimisticID] = created.id" in DISCOVER
    and "private func canonicalMoment(_ moment: Moment) -> Moment" in DISCOVER
    and "confirmedMomentReplacements[moment.id] == nil" in DISCOVER
    and "commentsSheet = canonicalMoment(moment)" in DISCOVER
    and "moments.first(where: { $0.id == confirmedID })" in DISCOVER,
    "a confirmed local post must immediately stop showing the publishing "
    "guard even if the native list still holds the optimistic card",
)
require(
    "LocalStore.stageOutboxFile(" in DISCOVER
    and "LocalStore.keepOriginalAsync(up, from: file)" in DISCOVER
    and "enum MomentVideoResolver" in CORE
    and "LocalStore.localURL(path)" in CORE
    and "MomentVideoResolver.url(for: rawPath)" in MOMENT_CELL
    and "MomentVideoResolver.url(for: raw)" in MOMENT_CELL,
    "moment videos must stay in protected local storage and resolve the "
    "confirmed server path back to the durable original",
)
require(
    "struct ScrollActiveGlassMask" in NAV
    and "NativeUltraThinFrostedSurface(" in NAV
    and "shape: AnyShape(Rectangle())" in NAV
    and "Color.black.opacity(0.16)" in NAV
    and "Color.white.opacity(0.07)" in NAV
    and ".mask(\n                    LinearGradient(" in NAV
    and "location: 0.56" in NAV
    and "let landscape =\n"
        "            L.width > L.height\n"
        "            || DeviceAdaptiveCapabilities.isBookPhoneViewport("
    in DISCOVER
    and "if !landscape {\n"
        "                ScrollActiveGlassMask(\n"
        "                    base: momentsBackground,\n"
        "                    active: solid\n"
        "                )" in DISCOVER,
    "the moments scroll mask must use native Liquid Glass with a clear "
    "refractive surface and a soft vertical mask in portrait, while "
    "landscape stays free of the portrait top mask",
)
require(
    "enum MomentSemanticColor" in CORE
    and "static var authorName: Color" in CORE
    and "static var likeName: Color" in CORE
    and "nameLabel.textColor = MomentSemanticColor.authorNameUI" in MOMENT_CELL
    and "styledLikeSummary(" in MOMENT_CELL
    and "MomentSemanticColor.likeNameUI" in MOMENT_CELL
    and "MomentSemanticColor.likeName" in LIKE_SHEET
    and "NearbyIslandPalette.coral(islandDark)" in LIKE_SHEET
    and "fallbackName: name" in LIKE_SHEET,
    "moment authors and people who liked must use distinct semantic accent "
    "colors without tinting the surrounding body copy",
)
require(
    'let pendingID = "local-comment-" + UUID().uuidString' in COMMENTS
    and "live.comments = before + [pending]" in COMMENTS
    and "live.comments = before\n                text = value" in COMMENTS
    and "private func deleteComment(_ id: String)" in COMMENTS
    and "deletingComments.insert(id)" in COMMENTS
    and "live.comments = before\n                app.show(error)" in COMMENTS,
    "comments and deletions must be optimistic with deterministic rollback",
)
require(
    "private var pullRefreshIndicator" in DISCOVER
    and "下拉回到现在" in DISCOVER
    and "松开，回到现在" in DISCOVER
    and "正在回到现在" in DISCOVER
    and "ForEach(0..<5, id: \\.self)" in DISCOVER
    and ".systemAnimation(.easeOut(duration: 0.14), value: pullY)"
    in DISCOVER
    and ".systemAnimation(.easeOut(duration: 0.18), value: pulling)"
    in DISCOVER
    and ".spring(" not in DISCOVER[
        DISCOVER.index("private var pullRefreshIndicator"):
        DISCOVER.index("private func momentViewerOverlay")
    ],
    "moments pull-to-refresh must use a quiet timeline-to-now state "
    "with restrained, non-spring motion",
)
require(
    "private var momentsPublishButton: some View" in DISCOVER
    and "NativeMediaGlassSurface(" in DISCOVER[
        DISCOVER.index("private var momentsPublishButton"):
        DISCOVER.index("private var momentStressStatus")
    ]
    and "liquid: true" in DISCOVER[
        DISCOVER.index("private var momentsPublishButton"):
        DISCOVER.index("private var momentStressStatus")
    ]
    and "XDesignPressStyle(scale: 0.94)" in DISCOVER
    and "LongPressGesture(minimumDuration: 0.45, maximumDistance: 26)"
    in DISCOVER
    and "showVideoShoot = true" in DISCOVER
    and 'accessibilityLabel(Tr("发动态"))' in DISCOVER,
    "Moments publishing must be a real native-glass button with press "
    "feedback and long-press video capture",
)
require(
    "let selectedInk = dark" in DISCOVER
    and "let accent = UIColor.systemBlue" in DISCOVER
    and "let focus = min(1, max(0, 1 - distance))" in DISCOVER
    and "let pillWidth = max(66, textSize.width + 24)" in DISCOVER
    and "accent.withAlphaComponent(dark ? 0.20 : 0.12)" in DISCOVER
    and "accent.withAlphaComponent(dark ? 0.42 : 0.30)" in DISCOVER,
    "the iOS 27 Moments time compass must use one adaptive system-blue "
    "focus and matching glass selection pill in both appearances",
)
require(
    "python3 tools/verify-moment-interactions.py" in WORKFLOW,
    "moment like/comment state regressions must stay in the iOS gate",
)

print("moment-interactions: passed")
