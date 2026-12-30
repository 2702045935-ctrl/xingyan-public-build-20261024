#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CARD = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")
FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(encoding="utf-8")
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
CITY = (ROOT / "Sources" / "MomentCityIdentity.swift").read_text(encoding="utf-8")
EN = (ROOT / "Sources" / "L10n.swift").read_text(encoding="utf-8")
RU = (ROOT / "Sources" / "L10nRussian.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("quiet moment layout verification failed: " + message)


require(
    "static let horizontalInset: CGFloat = 16" in CARD
    and "static let trailingInset: CGFloat = 16" in CARD
    and "static let avatar: CGFloat = 40" in CARD
    and "static let avatarGap: CGFloat = 10" in CARD
    and "top: 18," in CARD
    and "bottom: 18," in CARD,
    "moment rows must share one 16pt page rail, 40pt avatar and 18pt vertical rhythm",
)
require(
    "actionPill.backgroundColor = .clear" in CARD
    and "actionPill.layer.cornerRadius = 0" in CARD
    and "actionHost.widthAnchor.constraint(equalToConstant: 72)" in CARD
    and "actionStack.spacing = 8" in CARD
    and "metaRow.heightAnchor.constraint(equalToConstant: 24)" in CARD
    and "nameLabel.textColor = MomentSemanticColor.authorNameUI" in CARD
    and "timeLabel.textColor = UIColor(C.subLabel).withAlphaComponent(0.88)" in CARD,
    "metadata and actions must read as one quiet line without another pill surface",
)
require(
    "let nameToBody: CGFloat = bodyView.isHidden ? 8 : 8" in CARD
    and "let bodyToNext: CGFloat = mediaHost.isHidden ? 12 : 16" in CARD
    and "detailStack.setCustomSpacing(bodyIsLong ? 2 : bodyToNext, after: bodyView)" in CARD
    and "mediaCanvas.clipsToBounds = true" in CARD
    and "mediaHost.addSubview(mediaCanvas)" in CARD
    and "mediaCanvas.leadingAnchor.constraint(equalTo: mediaHost.leadingAnchor)" in CARD
    and "mediaCanvas.trailingAnchor.constraint(\n                lessThanOrEqualTo: mediaHost.trailingAnchor\n            )" in CARD
    and "socialStack.spacing = NativeMomentSocialMetrics.spacing" in CARD
    and "static let spacing: CGFloat = 8" in CARD
    and "top: NativeMomentSocialMetrics.verticalInset," in CARD
    and "left: 11," in CARD
    and "bottom: NativeMomentSocialMetrics.verticalInset," in CARD
    and "right: 11" in CARD,
    "body, media and social groups need one restrained spacing ladder",
)
require(
    "python3 tools/verify-moment-quiet-layout.py" in WORKFLOW,
    "the quiet moment hierarchy regression must run in the iOS gate",
)
require(
    "static let dividerAlpha: CGFloat = 0.52" in CARD
    and "private let dividerHost = UIView()" in CARD
    and "private let rowDivider = UIView()" in CARD
    and "rootStack.addArrangedSubview(dividerHost)" in CARD
    and "dividerHost.isHidden = item.isLast" in CARD
    and "equalTo: dividerHost.leadingAnchor,\n                constant: NativeMomentTimelineMetrics.contentInset"
    in CARD
    and "constant: -NativeMomentTimelineMetrics.trailingInset" in CARD
    and "withAlphaComponent(NativeMomentTimelineMetrics.dividerAlpha)" in CARD,
    "each adjacent moment pair must share one neutral content-aligned hairline",
)
require(
    "private var socialCommentsHeightConstraint: NSLayoutConstraint!" in CARD
    and "commentText.boundingRect(" in CARD
    and "socialCommentsHeightConstraint.constant = max(" in CARD
    and "content += socialCommentsHeightConstraint.constant" in CARD
    and "content += likesHeightConstraint.constant" in CARD
    and "moreHeightConstraint = moreButton.heightAnchor.constraint(equalToConstant: 24)" in CARD
    and "moreHeightConstraint.constant = canManage ? 24 : 0" in CARD
    and "nameRow.addGestureRecognizer" not in CARD
    and "let commentNameColor = themedAuthorInk" in CARD,
    "all comments, all liker names, author actions and compact metadata must "
    "keep measured rhythm without truncation holes or gesture overlap",
)
require(
    "private let dayView = UIView()" not in CARD
    and "private let dayLabel = UILabel()" not in CARD
    and "configureDayView()" not in CARD
    and "showsDayHeader" not in CARD
    and "showsDayHeader" not in FEED
    and "MomentTimeCompass(" in DISCOVER,
    "dated rows must be removed while the shared top Moments time compass remains",
)
require(
    "enum MomentCityIdentity" in CITY
    and "static func resolvedCurrentCity(" in CITY
    and 'nearbyCity, selectedCity, user?.region ?? ""' in CITY
    and "searchText(location).contains(normalizedTarget)" in CITY
    and "explicitCityName(location)" in CITY
    and "currentCity: () -> String = { \"\" }" in CARD
    and "MomentCityIdentity.isSameCity(" in CARD
    and "metaRow.addArrangedSubview(sameCityBadge)" in CARD
    and "sameCityBadge.isHidden = !sameCity" in CARD
    and "sameCityLabel.text = Tr(\"同城\")" in CARD
    and "currentCity: { momentCurrentCity }" in DISCOVER
    and "resolveNearbyCity(lat: lat, lng: lng)" in DISCOVER
    and '"同城": "Local"' in EN
    and '"同城": "В этом городе"' in RU,
    "same-city Moments must derive city from real location or profile data, "
    "fail closed without a trustworthy city, and render one restrained badge "
    "without changing nearby distance semantics",
)

print("moment-quiet-layout: passed")
