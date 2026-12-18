#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CARD = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")
FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(encoding="utf-8")
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment like particles verification failed: " + message)


require(
    "private final class NativeMomentLikeButton: UIButton" in CARD
    and "private let orbitPrimary = CAShapeLayer()" in CARD
    and "private let orbitAccent = CAShapeLayer()" in CARD
    and "private let sheen = CAGradientLayer()" in CARD
    and "func playLikeEffect()" in CARD
    and 'CAKeyframeAnimation(keyPath: "transform.scale")' in CARD
    and 'CABasicAnimation(keyPath: "transform.rotation.z")' in CARD
    and "CAAnimationGroup()" in CARD
    and "UIAccessibility.isReduceMotionEnabled" in CARD
    and "likeButton.playLikeEffect()" in CARD
    and "likeButton.cancelLikeEffect()" in CARD
    and "NativeMomentLikeParticleBurst" not in CARD
    and "CAEmitterLayer" not in CARD,
    "moment likes must use a restrained one-shot orbital halo and light "
    "sheen with reduced-motion fallback instead of particle emitters",
)
require(
    "private let likeHaptic = UIImpactFeedbackGenerator(style: .light)" in CARD
    and "likeHaptic.prepare()" in CARD
    and "likeHaptic.impactOccurred()" in CARD
    and "bounds.insetBy(dx: -6, dy: -6)" in CARD
    and "private var likeAvatarPaths: [Int: String] = [:]" in CARD,
    "the like effect must keep the subtle native haptic and expanded hit target",
)
require(
    "private enum NativeMomentNearbyEffect" in CARD
    and "private var nearbyEffectLayers: [CALayer] = []" in CARD
    and "private func playNearbyRose()" in CARD
    and "private func playNearbyLightning()" in CARD
    and "if actions.nearbyLikeEffects" in CARD
    and "nearbyLikeEffects: Bool" not in CARD
    and "var nearbyLikeEffects = false" in CARD
    and "nearbyLikeEffects: feedScope == .nearby && isPublicMomentFeed"
    in DISCOVER,
    "rose and lightning like feedback must stay opt-in and only activate "
    "inside the public nearby Moments scope",
)
require(
    "var contentHeightChanged: ((Moment) -> Void)? = nil" in CARD
    and "actions.contentHeightChanged?(effective)" in CARD
    and "private func actions(for table: UITableView) -> NativeMomentActions" in FEED
    and 'let rowID = "moment:\\(moment.id)"' in FEED
    and "self.rowMomentOverrides[rowID] = moment" in FEED
    and "self.invalidateRowHeight(for: rowID)" in FEED
    and "rowMomentOverrides[item.id]" in FEED
    and "table.beginUpdates()\n                    table.endUpdates()" in FEED,
    "a like that reveals the social row must invalidate the cached row height "
    "without compressing the post content upward",
)
require(
    "private func presentLike(" in CARD
    and "if desired, !displayed {\n            actions.contentHeightChanged?(effective)\n            optimisticLiked = desired\n            configureActions(effective, actions: actions)\n            refreshLikePresentation(effective, actions: actions)"
    in CARD
    and "configureActions(effective, actions: actions)" in CARD
    and "refreshLikePresentation(effective, actions: actions)" in CARD
    and "actions.contentHeightChanged?(effective)" in CARD
    and "private func sendLike(" in CARD
    and "queuedLikeDesired = desired" in CARD
    and "self.confirmedLiked = desired" in CARD
    and "self.presentLike(\n                    self.confirmedLiked,\n                    from: desired,\n                    moment: self.moment ?? moment,\n                    actions: actions\n                )"
    in CARD,
    "liking must update the heart, avatars and summary immediately, serialize "
    "rapid taps and restore the confirmed state on failure",
)
require(
    "applyMomentLikeLocally(id: moment.id, desired: desired)\n        Task { @MainActor in"
    in DISCOVER
    and "applyMomentLikeLocally(id: moment.id, desired: !desired)" in DISCOVER
    and DISCOVER.count("applyMomentLikeLocally(") >= 4
    and "onLikeChanged?(id, desired)" in DISCOVER
    and "completion(nil)\n                    }\n                    await app.loadMoments()"
    not in DISCOVER
    and "guard signatureChanged else {\n                reconcileUpdatedMoments(moments)"
    in FEED
    and "private func reconcileUpdatedMoments(_ moments: [Moment])" in FEED
    and "if ev.action == \"like\", ev.userId == app.me?.id { return }" in DISCOVER
    and "if ev.action == \"like\", ev.userId == me?.id {\n                return"
    in APP,
    "liking a moment must apply a targeted local state update and keep the "
    "native feed rows stable without a full feed request, snapshot reload or "
    "self-like realtime refresh",
)
require(
    "python3 tools/verify-moment-like-particles.py" in WORKFLOW,
    "moment like particle regression must run in the iOS gate",
)

print("moment-like-feedback: passed")
