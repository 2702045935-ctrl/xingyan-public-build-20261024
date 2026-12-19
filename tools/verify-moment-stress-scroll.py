#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(encoding="utf-8")
FIXTURE = (ROOT / "Sources" / "MomentStressFixture.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
MANAGE = (ROOT / "Sources" / "UserManage.swift").read_text(encoding="utf-8")
SETTINGS = (ROOT / "Sources" / "StressFixtureSettings.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment stress scroll verification failed: " + message)


moments = VIEW.split("struct MomentsView: View", 1)[1].split(
    "struct MomentGroup:", 1
)[0]
feed_body = moments.split("var body: some View", 1)[1].split(
    ".navigationBarBackButtonHidden", 1
)[0]

require(
    "NativeMomentFeed(" in moments,
    "Moments must use the native feed kernel",
)
require(
    "MomentFeedCard(" not in moments
    and "nativeMomentRow(" not in moments,
    "Moments must not retain a SwiftUI card fallback",
)
require(
    "ScrollView {" not in feed_body
    and "LazyVStack" not in feed_body
    and "momentList" not in moments,
    "Moments must not retain the SwiftUI list or a fallback rendering path",
)
require(
    "onApproachingEnd:" in moments
    and "await loadMoreMoments()" in moments,
    "native prefetch must own page consumption",
)
require(
    "final class MomentTimeCompassControl: UIControl" in VIEW
    and "override func beginTracking" in VIEW
    and "override func continueTracking" in VIEW
    and "override func endTracking" in VIEW
    and "private var displayIndex: CGFloat" in VIEW
    and "private var marksIdentity = \"\"" in VIEW
    and "private static let selectedDateFont = UIFont.monospacedDigitSystemFont(" in VIEW
    and "private static let weekdayFont" not in VIEW
    and "private static let monthFont" not in VIEW
    and "let marksChanged = nextIdentity != marksIdentity" in VIEW
    and "var onOpenCalendar: (() -> Void)?" in VIEW
    and "private struct MomentDateJumpSheet: View" in VIEW
    and ".datePickerStyle(.wheel)" in VIEW
    and "displayedComponents: .date" in VIEW
    and "let accent = Color(hex: 0xFFD60A)" in VIEW
    and "private func jumpToMomentDate(_ date: Date)" in VIEW
    and "onSelect?(marks[index])" in VIEW
    and "contentDays.sort { $0.date > $1.date }" in VIEW
    and "while let day = cursor, day >= oldestDay" in VIEW
    and "momentID: content?.momentID" in VIEW
    and "hasContent: content != nil" in VIEW
    and "markIndices[key]" in VIEW
    and "private final class MomentTimeMarkCache" in VIEW
    and "momentTimeMarkCache.marks(signature: signature)" in VIEW
    and "onVisibleMomentChange" in VIEW,
    "the Moments time compass must be a complete scroll-linked daily ruler",
)
require(
    "at: String? = nil" in API
    and "payload.oldestAt, payload.newestAt" in API
    and "const at = str(query.get('at'), 40);" in SERVER
    and "String(m.createdAt || '') <= at" in SERVER
    and "oldestAt,\n      newestAt," in SERVER
    and "private func updateMomentTimeBounds(" in VIEW
    and "await loadMomentTime(mark.id)" in VIEW
    and "at: at,\n            userId: feedUserId" in VIEW,
    "the complete time ruler must load any selected historical day "
    "through server-side date positioning",
)
require(
    '"虚拟滚动 · \\(MomentStressFixture.count)"' in moments,
    "stress rows must expose the virtual source count",
)
require(
    "private static let stressMomentWindow = StressTestConfiguration.momentStressInitialCount"
    in moments
    and 'environment["XINGYAN_MOMENT_STRESS_PRELOAD"]' in (
        ROOT / "Sources" / "StressTestConfiguration.swift"
    ).read_text(encoding="utf-8"),
    "stress runs must support fixed preload levels without hand-scrolling thousands of rows",
)
require(
    "setStressLoadedMoments(" in moments
    and "stressLoadedMoments.append(contentsOf:" not in moments,
    "stress pages must use the same revisioned data path as server pages",
)
require(
    "private var sourceMomentCount = 0" in FEED
    and "private var sourceFirstMomentID: String?" in FEED
    and "private var sourceLastMomentID: String?" in FEED
    and "private var lookup: [String: NativeMomentFeedItem]" not in FEED
    and "moments.prefix(sourceMoments.count).map" not in FEED
    and "let added = items.dropFirst(previousItemCount).map(\\.id)" in FEED,
    "append optimization must avoid full-history ID scans without changing paging",
)
require(
    "UITableView" in FEED
    and "UITableViewDiffableDataSource" in FEED
    and "UITableViewDataSourcePrefetching" in FEED
    and "prefetchRowsAt indexPaths" in FEED
    and "NativeMomentRowCell" in FEED
    and "UIHostingConfiguration" not in FEED,
    "feed rows, reuse, diffing and prefetch must all be native UIKit",
)
require(
    "table.delaysContentTouches = true" in FEED
    and "table.canCancelContentTouches = true" in FEED
    and "table.isDirectionalLockEnabled = true" in FEED
    and "table.panGestureRecognizer.cancelsTouchesInView = true" in FEED,
    "moment scrolling must own the pan before image and comment controls, "
    "lock to the vertical direction and cancel content taps once scrolling starts",
)
require(
    "table.rowHeight = 1" in FEED
    and "table.estimatedRowHeight = 340" in FEED,
    "large moment feeds must keep exact rows while using a non-zero height "
    "estimate so millions of virtual rows are not measured up front",
)
require(
    "private static func lockVerticalLayout(_ view: UIView)" in ROW
    and "].forEach(Self.lockVerticalLayout)" in ROW
    and "Self.lockVerticalLayout(socialCommentsLabel)" in ROW,
    "moment images, copy, comments and likes must keep their natural "
    "height when layout or reaction state changes",
)
require(
    "onContentSizeChanged" not in FEED
    and "String(item.moment.hashValue)" not in FEED
    and "override func didMoveToWindow()" in ROW
    and "func memoryCached(path: String, maxSide: CGFloat)" in ROW
    and "if let cached = NativeMomentImageStore.shared.cached(" in ROW
    and "private func installMediaIfNeeded()" in ROW
    and "if window != nil {\n            installMediaIfNeeded()" in ROW
    and "private func installVideoPlayerIfNeeded()" in ROW
    and "private static weak var activePlaybackControl" in ROW
    and "private static func videoCardSize(for moment: Moment" in ROW
    and "let maxWidth = min(240, cardWidth)" in ROW
    and "let maxHeight: CGFloat = 240" in ROW
    and "16.0 / 9.0" in ROW
    and "9.0 / 16.0" in ROW
    and "private let socialCommentsLabel = UILabel()" in ROW
    and "socialCommentsLabel.numberOfLines = 0" in ROW
    and "socialStack.addArrangedSubview(likesButton)" in ROW
    and "socialStack.addArrangedSubview(socialCommentsLabel)" in ROW
    and "private func updateSocialHeight()" in ROW
    and "socialHeightConstraint.priority = .required" in ROW
    and "private enum NativeMomentSocialMetrics" in ROW
    and "socialCommentsHeightConstraint = socialCommentsLabel.heightAnchor" in ROW
    and "likeSummaryLabel.numberOfLines = 0" in ROW
    and "NativeMomentSocialMetrics.likesHeight" in ROW
    and "NativeMomentSocialMetrics.ruleHeight" in ROW
    and "likeSummaryLabel.lineBreakMode = .byWordWrapping" in ROW
    and "removeSocialSubview" not in ROW
    and "insertSocialSubview" not in ROW,
    "moment handfeel work must stay inside the reusable row: lazy remote "
    "images, playback only for visible media and stable social subviews",
)
require(
    "final class NativeMomentRowCell: UITableViewCell" in ROW
    and "UIStackView" in ROW
    and "UITextView" in ROW
    and "NativeMomentMediaControl" in ROW
    and "prefetchRowsAt indexPaths" in FEED
    and "items.count - 40" in FEED
    and "bounds.height * 4" in FEED,
    "native moment rows must preserve the card layout and load with a runway",
)
require(
    "UIView.performWithoutAnimation {\n                    cell.configure(" in FEED
    and "func clearScrollPresentationAnimations()" in ROW
    and "transform = .identity\n            contentView.transform = .identity" in ROW
    and "mediaCanvas.transform = .identity" in ROW
    and "control.imageView.transform = .identity" in ROW
    and "control.imageView.layer.removeAllAnimations()" in ROW
    and "for cell in table.visibleCells" in FEED
    and "(cell as? NativeMomentRowCell)?.clearScrollPresentationAnimations()" in FEED,
    "moment rows must freeze media presentation while leaving scrolling and prefetch unchanged",
)
scroll_body = FEED.split(
    "func scrollViewDidScroll(_ scrollView: UIScrollView)", 1
)[1].split("func scrollViewWillBeginDragging", 1)[0]
drag_start = FEED.split(
    "func scrollViewWillBeginDragging", 1
)[1].split("func scrollViewDidEndDragging", 1)[0]
require(
    "clearScrollPresentationAnimations" not in scroll_body
    and "for cell in table.visibleCells" in drag_start
    and "(cell as? NativeMomentRowCell)?\n                        .clearScrollPresentationAnimations()"
    in drag_start,
    "moment scroll presentation must be cleared once when dragging starts, "
    "not on every scroll callback",
)
require(
    "private var currentPath = \"\"" in ROW
    and "let pathChanged = normalized != currentPath" in ROW
    and "if !pathChanged, image != nil || pendingStarted { return }" in ROW
    and "UIView.performWithoutAnimation {\n            image = nil" in ROW
    and "self.image = loaded\n                    self.placeholder.isHidden = true"
    in ROW,
    "async moment images must swap without implicit scale, spring or reuse animation",
)
require(
    "private var retryTask: Task<Void, Never>?" in ROW
    and "self.pendingStarted = false" in ROW
    and "self.scheduleRetry(request: request)" in ROW
    and "guard retryCount < 3 else { return }" in ROW
    and "self.loadPendingIfVisible(request: request)" in ROW,
    "failed moment image loads must become retryable and back off without "
    "staying stuck on an empty cell",
)
require(
    "private let nativeMomentFeedVirtualSourceThreshold = 20_000" in FEED
    and "func applyVirtual(moments: [Moment]" in FEED
    and "table.dataSource = self" in FEED
    and "func tableView(_ tableView: UITableView,\n                       numberOfRowsInSection" in FEED
    and "private func virtualItem(at index: Int)" in FEED
    and "virtualDayText.removeAll(keepingCapacity: true)" in FEED,
    "large Moments histories must use a virtual row source instead of "
    "materializing the complete feed or parsing every date on the main thread",
)
require(
    "table.topEdgeEffect.style = .hard" in FEED
    and "table.topEdgeEffect.isHidden = true" in FEED
    and "table.bottomEdgeEffect.style = .hard" in FEED
    and "table.bottomEdgeEffect.isHidden = true" in FEED,
    "moment rows must disable the iOS 26 deforming scroll-edge effect",
)
require(
    "table.showsVerticalScrollIndicator = true" in FEED
    and "table.indicatorStyle = dark ? .white : .black" in FEED
    and "controller.tableView.indicatorStyle = dark ? .white : .black" in FEED
    and "table.flashScrollIndicators()" in FEED
    and "if active, let table = scrollView as? UITableView" in FEED,
    "the native moment scrollbar must stay theme-visible and flash whenever "
    "dragging or deceleration begins",
)
require(
    "actionPill.backgroundColor = .clear" in ROW
    and "actionPill.trailingAnchor.constraint(equalTo: actionHost.trailingAnchor)" in ROW
    and "UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)" in ROW
    and "private enum NativeMomentCommentGlyph" in ROW
    and "commentConfig.image = NativeMomentCommentGlyph.image" in ROW
    and "UIImage(systemName: \"ellipsis\")" in ROW
    and "moreButton" in ROW
    and "moreButton.isHidden = !canManage" in ROW
    and "moreButton.isUserInteractionEnabled = canManage" in ROW
    and "actions?.more(moment)" in ROW,
    "only manageable personal moments may expose the native more control; "
    "the public feed stays free of per-post menus",
)
require(
    "private static let momentPageSize = 70" in VIEW,
    "the production moments runway must page seventy items at a time",
)
require(
    "let preserveHeightsOnPersonalAppend = mineOnly" in FEED
    and "&& dayKey == sourceDayKey\n                && isPureAppend" in FEED
    and "if !preserveHeightsOnPersonalAppend {\n                invalidateAllRowHeights()\n            }"
    in FEED,
    "personal Moments page appends must keep measured row heights while the "
    "public life circle retains its existing invalidation path",
)
require(
    "onAppear" not in FEED
    and "ScrollView {" not in FEED
    and "endRequestInFlight" in FEED
    and "requestNextPage()" in FEED,
    "feed paging must be a single native runway without SwiftUI on-appear triggers",
)
require(
    '"#\\(index + 1) · \\(bodySamples[index % bodySamples.count])"' in FIXTURE,
    "stress cards must expose exact ordinals for displacement checks",
)
require(
    '"XINGYAN_MOMENT_STRESS"' in SETTINGS
    and "(7_000_000, \"700 万上限\")" in SETTINGS
    and "压力夹只使用本机虚拟数据" in SETTINGS
    and "StressFixtureSettingsView()" in MANAGE
    and "性能压力夹" in MANAGE
    and "UserDefaults.standard.object(forKey: key) as? NSNumber" in (
        ROOT / "Sources" / "StressTestConfiguration.swift"
    ).read_text(encoding="utf-8"),
    "the app must expose a runtime Moments pressure fixture with safe local "
    "presets and a restart-scoped configuration",
)

print("moment-stress-scroll: passed")
