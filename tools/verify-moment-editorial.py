#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
CARD = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment editorial verification failed: " + message)


require(
    "struct MomentPromotion: Codable, Hashable" in API,
    "moments must expose optional sponsored-content metadata",
)
require(
    "var promotion: MomentPromotion? = nil" in API,
    "existing moments must keep decoding without ad metadata",
)
require(
    "configurePromotion" in CARD
    and "NativeMomentRowCell: UITableViewCell" in CARD,
    "ads must share the native card skeleton instead of creating a second feed layout",
)
require(
    "card.layer.cornerRadius = 0" in CARD
    and "card.backgroundColor = UIColor(C.pageBg)" in CARD
    and "static let horizontalInset: CGFloat = 22" in CARD
    and "static let trailingInset: CGFloat = 20" in CARD,
    "the native timeline must use the measured open WeChat surface and breathing",
)
require(
    "radius: MomentMediaLayout.singleRadius" in CARD
    and "radius: 18" in CARD,
    "single photos and video must use the premium native media treatment",
)
require(
    "private enum MomentTextHierarchy" in CARD
    and "static let bodySize: CGFloat = 16" in CARD
    and "private func updateDetailRhythm()" in CARD
    and "let nameToBody: CGFloat = bodyView.isHidden ? 8 : 5" in CARD
    and ".foregroundColor: UIColor(C.link)" in CARD,
    "moment copy, metadata and location must use a distinct editorial hierarchy",
)
require(
    "static let avatar: CGFloat = 43" in CARD
    and "NativeMomentAvatarView(" in CARD
    and "nameLabel.textColor = UIColor(C.link)" in CARD
    and "UIStackView(arrangedSubviews: [avatar, detailStack])" in CARD
    and "detailStack.addArrangedSubview(bodyView)" in CARD
    and "detailStack.addArrangedSubview(mediaCanvas)" in CARD
    and "detailStack.addArrangedSubview(timeLabel)" in CARD,
    "the avatar and all right-column content must share WeChat's measured hierarchy",
)
require(
    "private func updateDetailRhythm()" in CARD
    and "let nameToBody: CGFloat = bodyView.isHidden ? 8 : 5" in CARD
    and "let bodyToNext: CGFloat = mediaCanvas.isHidden ? 10 : 8" in CARD,
    "text, media and mixed posts must keep one vertical rhythm when modules are absent",
)
require(
    "momentProfileFooterHeight" not in DISCOVER
    and "headerHeight: L.coverH + (coverLocked ? coverLockPull : 0)" in DISCOVER
    and "RemoteImage(path: cover, icon: \"photo\", mode: .fill, maxSide: 2560)"
    in DISCOVER
    and "let visualHeight = L.coverH + extra" in DISCOVER
    and "topOverdraw" not in DISCOVER
    and "bottomOverdraw" not in DISCOVER
    and ".offset(y: 21)" in DISCOVER
    and "headerContainer.clipsToBounds = false" in FEED,
    "cover must restore the 11/20 single-layer height with the original signature placement",
)

print("moment-editorial: passed")
