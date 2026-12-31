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
    "private let promotionIcon = UIImageView()" in CARD
    and 'systemName: "megaphone.fill"' in CARD
    and "promotionLabel.attributedText = NSAttributedString(" in CARD
    and ".kern: 0.55" in CARD
    and "sponsorLabel.font = pfUIFont(12.5, .medium)" in CARD
    and "adLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 36)"
    in CARD
    and "adLabel.heightAnchor.constraint(equalToConstant: 20)" in CARD
    and "promotionHeightConstraint.constant = promotion == nil ? 0 : 32"
    in CARD
    and "let isPromotion = moment.promotion != nil" in CARD
    and "let sponsor = (moment.promotion?.sponsor ?? \"\")" in CARD
    and "nameLabel.text = sponsor.isEmpty" in CARD
    and "nameLabel.textColor = isPromotion\n"
        "            ? themedPrimaryInk\n"
        "            : themedAuthorInk" in CARD
    and "UIColor(NearbyIslandPalette.socialSurface(dark))" in CARD
    and "cardStack.setCustomSpacing(10, after: promotionView)" in CARD,
    "sponsored rows need one clean brand typography hierarchy: compact "
    "megaphone disclosure line, primary brand name, secondary ad capsule and "
    "theme-matched surface without changing media size",
)
require(
    "card.layer.cornerRadius = 0" in CARD
    and "card.backgroundColor = UIColor(C.momentsBg)" in CARD
    and "static let horizontalInset: CGFloat = 16" in CARD
    and "static let trailingInset: CGFloat = 16" in CARD,
    "the native timeline must use the measured open WeChat surface and breathing",
)
require(
    "radius: MomentMediaLayout.singleRadius" in CARD
    and "radius: 18" in CARD,
    "single photos and video must use the premium native media treatment",
)
require(
    "momentUIFont(17, .regular, relativeTo: .body)" in CARD,
    "moment copy must use the refined editorial type scale",
)
require(
    "static let avatar: CGFloat = 40" in CARD
    and "NativeMomentAvatarView(" in CARD
    and "nameLabel.textColor = MomentSemanticColor.authorNameUI" in CARD
    and "UIStackView(arrangedSubviews: [avatar, detailStack])" in CARD
    and "detailStack.addArrangedSubview(bodyView)" in CARD
    and "detailStack.addArrangedSubview(mediaHost)" in CARD
    and "detailStack.addArrangedSubview(metaRow)" in CARD
    and "metaRow.addArrangedSubview(timeLabel)" in CARD
    and "metaRow.addArrangedSubview(actionHost)" in CARD,
    "the avatar and all right-column content must share WeChat's measured hierarchy",
)
require(
    "private func updateDetailRhythm()" in CARD
    and "let nameToBody: CGFloat = bodyView.isHidden ? 8 : 8" in CARD
    and "let bodyToNext: CGFloat = mediaHost.isHidden ? 12 : 16" in CARD,
    "text, media and mixed posts must keep one vertical rhythm when modules are absent",
)
require(
    "momentProfileFooterHeight" not in DISCOVER
    and "let portraitHeaderHeight = L.coverH\n            + personalAlbumHeaderHeight" in DISCOVER
    and "headerHeight: feedHeaderHeight" in DISCOVER
    and "private func landscapeMomentProfileRail(\n"
        "        width: CGFloat\n"
        "    ) -> some View" in DISCOVER
    and "RemoteImage(path: cover, icon: \"photo\", mode: .fill, maxSide: 2560)"
    in DISCOVER
    and "let visualHeight = L.coverH + extra" in DISCOVER
    and ".offset(y: 21)" in DISCOVER
    and "headerContainer.clipsToBounds = false" in FEED,
    "cover must keep one full-height local image layer and the original signature placement",
)

print("moment-editorial: passed")
