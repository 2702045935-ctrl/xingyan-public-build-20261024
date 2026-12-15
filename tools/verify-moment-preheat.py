#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
FEED = (ROOT / "Sources" / "NativeMomentFeed.swift").read_text(
    encoding="utf-8"
)
ROW = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment preheat verification failed: " + message)


require(
    "private var pendingPreheatWorkItem: DispatchWorkItem?" in FEED
    and "private var preheatedMomentIDs = Set<String>()" in FEED
    and "private var preheatedMomentLimits: [String: Int] = [:]" in FEED
    and "private var preheatedMomentOrder: [String] = []" in FEED
    and "pendingPreheatWorkItem?.cancel()" in FEED,
    "moments scrolling must own one coalesced, cancellable preheat task",
)
require(
    "private func preheatRunway(in table: UITableView," in FEED
    and "let ahead = force ? 2 : 7" in FEED
    and "let behind = force ? 1 : 2" in FEED
    and "let heightBudget = force ? 4 : 3" in FEED
    and "let prefetchBudget = force ? 4 : 3" in FEED
    and "prefetchMomentIfNeeded(item.moment, imageLimit: 4)" in FEED
    and "preheatedMomentOrder.count > 256" in FEED
    and "preheatedMomentLimits.removeValue(forKey: expired)" in FEED,
    "the scroll runway must be direction-biased and budgeted for heights, "
    "images, and a bounded deduplication cache",
)
require(
    "scheduleScrollPreheat(in: table, direction: 0)" in FEED
    and "scheduleScrollPreheat(\n                            in: table,\n                            direction: direction\n                        )"
    in FEED
    and "deadline: .now() + 0.016" in FEED
    and "pendingPreheatWorkItem == nil" in FEED,
    "moment heating must run only around scroll movement and coalesce to one "
    "next-frame pass",
)
require(
    "prefetchMomentIfNeeded(item.moment)" in FEED
    and "imageLimit: imageLimit" in FEED
    and "static func prefetch(_ moment: Moment, imageLimit: Int? = nil)" in ROW
    and "images.prefix(max(0, $0))" in ROW,
    "UIKit prefetch and the scrolling runway must share one source-prefetch "
    "entry point with an optional image budget",
)

preheat = FEED.split(
    "private func preheatRunway(", 1
)[1].split("private func scheduleScrollPreheat", 1)[0]
require(
    "requestNextPage" not in preheat
    and "dataSource" not in preheat
    and "snapshot" not in preheat
    and "contentOffset" not in preheat
    and "scrollToRow" not in preheat,
    "preheat must remain read-only and must not page, reorder or move moments",
)
require(
    "python3 tools/verify-moment-preheat.py" in WORKFLOW,
    "the moment scroll preheat regression must run in the iOS gate",
)

print("moment-preheat: passed")
