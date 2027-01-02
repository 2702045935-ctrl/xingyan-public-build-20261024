#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")
CELL = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat row stability verification failed: " + message)


require(
    "table.rowHeight = NativeChatRowMetrics.rowHeight" in LIST
    and "table.estimatedRowHeight = 0" in LIST
    and "table.rowHeight = UITableView.automaticDimension" not in LIST,
    "conversation rows must use deterministic fixed heights instead of self-sizing",
)
require(
    "table.topEdgeEffect.style = .hard" in LIST
    and "table.topEdgeEffect.isHidden = true" in LIST
    and "table.topEdgeEffect.style = .soft" not in LIST
    and "configureScrollEdgeEffects(for: table)" in LIST
    and "configureScrollEdgeEffects(for: controller.tableView)" in LIST
    and "table.bottomEdgeEffect.style = .hard" in LIST,
    "the conversation list must disable the deforming top scroll edge",
)
require(
    "let hidden = y <= 8" not in LIST
    and "scrollView.topEdgeEffect.isHidden = hidden" not in LIST
    and "showsNativeTopEdgeEffect" not in LIST,
    "the conversation list must not re-enable a deforming scroll edge by offset",
)
require(
    "func tableView(_ tableView: UITableView,\n"
    "                       willDisplay cell: UITableViewCell" in LIST
    and "cell.transform = .identity" in LIST
    and "cell.contentView.transform = .identity" in LIST
    and "cell.layer.removeAllAnimations()" in LIST,
    "every displayed conversation cell must clear transforms and implicit animations",
)
require(
    "override func prepareForReuse()" in CELL
    and "override func prepareForReuse() {\n"
        "        super.prepareForReuse()\n"
        "        resetRowPresentation()" in CELL
    and "func resetRowPresentation()" in CELL
    and LIST.count("resetRowPresentation()") >= 2
    and "foreground.layer.removeAllAnimations()" in CELL,
    "reused rows must reset any system compression transform",
)
highlight = CELL[
    CELL.index("override func setHighlighted"):
    CELL.index("func resetRowPresentation()", CELL.index("override func setHighlighted"))
]
require(
    "CGAffineTransform" not in highlight
    and ".transform" not in highlight
    and ".scale" not in highlight
    and "highlightBackdrop.alpha" in highlight,
    "pressed conversation rows must use a color overlay and never deform row geometry",
)
require(
    all(
        line.strip() == "foreground.transform = .identity"
        for line in CELL.splitlines()
        if "foreground.transform =" in line
    )
    and "highlightBackdrop.isUserInteractionEnabled = false" in CELL,
    "conversation-row foreground geometry must stay rigid across highlight and reuse",
)
prepare = CELL[
    CELL.index("override func prepareForReuse"):
    CELL.index("func configure(", CELL.index("override func prepareForReuse"))
]
require(
    "divider.isHidden" not in prepare
    and "divider.isHidden = !configuration.showsDivider" in CELL,
    "the row divider must stay lifecycle-stable and only follow real configuration",
)
require(
    "if nextOrder == order {" in LIST
    and "refreshVisibleRows(ids: Set(reload))" in LIST
    and "private func refreshVisibleRows(ids: Set<Item.ID>)" in LIST
    and "private func restoreViewport(" in LIST
    and "UIView.performWithoutAnimation" in LIST
    and "dataSource.apply(snapshot, animatingDifferences: animated) {\n"
        "                    applyCompletion()\n"
        "                }" in LIST
    and "scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {\n"
        "            scrollIndicator?.fadeOut()\n"
        "            endRequestInFlight = false\n"
        "            startRequestInFlight = false\n"
        "            DispatchQueue.main.async { [weak self] in\n"
        "                self?.flushPendingItems()\n"
        "            }\n"
        "        }" in LIST
    and "titleRowHeightConstraint?.constant = NativeChatRowMetrics.titleRowHeight" in CELL
    and "titleFont: NativeChatRowMetrics.titleEmphasisFont" in CELL
    and "previewFont: previewLabel.font" in CELL,
    "content updates must refresh visible rows in place while reorders restore "
    "the viewport inside the same frame",
)
require(
    "let isPurePermutation = nextOrder.count == order.count\n"
        "                && Set(nextOrder) == Set(order)" in LIST
    and "if isPurePermutation, !keepsTopAnchor {" in LIST
    and "pendingItems = next\n"
        "                lookup = nextLookup\n"
        "                refreshVisibleRows(ids: Set(reload))" in LIST
    and "func scrollViewDidScrollToTop(_ scrollView: UIScrollView)" in LIST
    and "applyGeneration += 1\n        }\n\n        func scrollViewDidEndDragging"
        not in LIST,
    "activity-only reorders must be frozen away from the top while visible "
    "rows refresh in place; the committed order applies atomically at the top, "
    "and starting a drag must never cancel an in-flight viewport restoration",
)
require(
    "python3 tools/verify-chat-row-stability.py" in WORKFLOW,
    "chat row stability must run in the iOS gate",
)

print("chat-row-stability: passed")
