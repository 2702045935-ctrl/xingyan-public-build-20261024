#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
CELL = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(
    encoding="utf-8"
)
MENU = (ROOT / "Sources" / "MessageActions.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("multi-select live state verification failed: " + message)


require(
    "func setSelectionMode(_ enabled: Bool)" in TIMELINE
    and "reflectSelectionMode(enabled)" in TIMELINE
    and "func setSelectionMode(_ enabled: Bool)" in CELL
    and "selectionView.isHidden = !enabled" in CELL
    and "selectionHitView.isHidden = !enabled" in CELL
    and "nativeMessageController.setSelectionMode(false)" in CHAT
    and CHAT.count("nativeMessageController.setSelectionMode(true)") >= 1,
    "multi-select enter and exit must update visible native cells atomically",
)
require(
    "if model?.selectionMode == true" in CELL
    and "selectionView.layer.removeAllAnimations()" in CELL
    and "CATransaction.setDisableActions(true)" in CELL
    and CHAT.index("nativeMessageController.setSelectionMode(false)")
    < CHAT.index("selectMode = false", CHAT.index("private func exitSelectMode"))
    and "DispatchQueue.main.async {\n            nativeMessageController.setSelectionMode(false)\n        }" in CHAT,
    "selection must render locally before callbacks and clear native presentation "
    "before SwiftUI state on exit",
)
require(
    "var selectionID: String { model?.id ?? \"\" }" in CELL
    and "for cell in collection.visibleCells.compactMap({" in TIMELINE
    and "where cell.selectionID == id" in TIMELINE,
    "selection updates must match the cell message id instead of the render item id",
)
require(
    "private let selectionGlowView = UIView()" in CELL
    and "private func applySelectionVisual(" in CELL
    and "selectionView.image = selectionImage(" in CELL
    and "bubbleView.alpha = dimmed" in CELL
    and "UIViewPropertyAnimator(" in CELL
    and "UISpringTimingParameters(" in CELL
    and "selectionGlowView.frame = contentView.bounds.insetBy(" in CELL
    and "UIColor.systemBlue.withAlphaComponent(0.10)" in CELL
    and 'systemName: selected ? "checkmark.circle.fill"' in CELL.replace(
        "\n                    ? \"checkmark.circle.fill\"",
        " ? \"checkmark.circle.fill\""
    )
    and "private let countBadge = UIView()" in MENU
    and "UIViewPropertyAnimator(" in MENU
    and "UISpringTimingParameters(" in MENU
    and "countLabel.text = count > 99 ? \"99+\"" in MENU
    and 'Text(Tr("已选择"))' in CHAT,
    "multi-select must present an iOS 27 native row wash, native SF Symbol "
    "selection checks, focus dimming, interruptible spring feedback and a "
    "live glass count bar",
)
require(
    "private var messagesSelectionHeader: some View" in CHAT
    and 'Tr("取消全选")' in CHAT
    and 'Tr("全选")' in CHAT
    and "private func toggleSelectAllMessages()" in CHAT
    and "private func selectionHeaderButton(" in CHAT
    and ".appleNumericTextTransition()" in CHAT
    and ".appleSymbolReplaceTransition()" in CHAT
    and "if #available(iOS 17.0, *)" in CHAT
    and ".contentTransition(.numericText())" in CHAT
    and ".contentTransition(.symbolEffect(.replace))" in CHAT
    and "value: selectMode" in CHAT
    and ".transition(\n                                .asymmetric(" in CHAT,
    "the long-press multi-select page must use a dedicated iOS 27 glass "
    "selection header, live numeric count, select-all control and spring "
    "bar presentation with an iOS 16-safe fallback instead of the normal "
    "chat navigation bar",
)
require(
    'selected.contains(message.id) ? "selected" : ""' not in CHAT
    and 'selectMode ? "selection-mode" : ""' in CHAT
    and CHAT.count("transaction.disablesAnimations = true") >= 2
    and "nativeMessageController.updateSelection(id: m.id, selected: isSelected)" in CHAT
    and "CATransaction.setDisableActions(true)" in CELL,
    "selection must update the native checkmark without reloading or animating "
    "the whole message row",
)
multiselect_bar = MENU[
    MENU.index("struct MultiSelectBar: View"):
    MENU.index("private final class NativeMultiSelectButton")
]
require(
    "NativeMultiSelectBar(" in multiselect_bar
    and "NativeMultiSelectBar: UIViewRepresentable" in MENU
    and "UIVisualEffectView(effect: nil)" in MENU
    and "nativeSystemGlassEffect(" in MENU
    and "interactive: true" in MENU
    and "clear: true" in MENU
    and "UIStackView()" in MENU
    and "stack.distribution = .fillEqually" in MENU
    and "UIButton.Configuration.plain()" in MENU
    and "glassView.layer.cornerRadius = bounds.height / 2" in MENU
    and "glassView.layer.cornerCurve = .continuous" in MENU
    and ".frame(width: barWidth, height: 56)" in multiselect_bar
    and ".frame(maxWidth: .infinity, alignment: .center)" in multiselect_bar
    and ".padding(.bottom, max(14, L.safeBottom + 8))" in multiselect_bar
    and "C.tabBg" not in multiselect_bar
    and "HairLine()" not in multiselect_bar,
    "long-press multi-select must use a fully native UIKit glass UIBar that "
    "floats centered above the safe area instead of a solid full-width strip",
)
require(
    "private let moreButton = NativeMultiSelectButton(" in multiselect_bar
    and "moreButton.showsMenuAsPrimaryAction = true" in multiselect_bar
    and "moreButton.menu = UIMenu(children: actions)" in multiselect_bar
    and 'Tr("逐条转发")' in multiselect_bar
    and 'Tr("合并转发")' in multiselect_bar
    and 'Tr("保存到手机")' in multiselect_bar
    and 'Tr("复制")' in multiselect_bar
    and 'Tr("举报")' in multiselect_bar
    and "rebuildMenu(" in multiselect_bar,
    "the native multi-select bar must expose WeChat-level forwarding, "
    "favorite, delete and a complete native More menu",
)
require(
    "private func handleMultiForwardButton()" in CHAT
    and "private func forwardSelectedMessages(individually: Bool)" in CHAT
    and "private func forwardSelectedMerged(" in CHAT
    and "private func multiCopy()" in CHAT
    and "private func multiSaveMedia()" in CHAT
    and "private func multiReport()" in CHAT
    and 'Tr("转发所选消息")' in CHAT
    and 'Tr("逐条转发")' in CHAT
    and 'Tr("合并转发")' in CHAT
    and "PHPhotoLibrary.shared().performChanges" in CHAT
    and "PHAssetChangeRequest.creationRequestForAssetFromVideo" in CHAT
    and "preserveDuplicates: forwardPreservesDuplicates" in CHAT
    and "onDelete: { multiDelete() }" in CHAT
    and 'app.show(Tr("已删除"))' not in CHAT,
    "multi-select must support separate forwarding, merged forwarding, copy, "
    "favorite, immediate delete, report and local media saving",
)
require(
    "var preserveDuplicates: Bool = false" in MENU
    and "if preserveDuplicates { return items }" in MENU,
    "separate forwarding must preserve repeated messages in the exact "
    "selection order",
)

print("multiselect-live-state: passed")
