#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativePlusPanel.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("plus panel verification failed: " + message)


require(
    "struct ChatPlusPanelMaterial" in PANELS
    and "NativeUltraThinFrostedSurface(" in PANELS
    and "showsEdge: false" in PANELS
    and ".regularMaterial" not in PANELS,
    "the panel background must use the shared native iOS 27 glass surface",
)
require(
    "struct NativePlusPanel: UIViewRepresentable" in NATIVE
    and "final class NativePlusPanelView: UIView, UICollectionViewDataSource," in NATIVE
    and "UICollectionViewDelegate, UIGestureRecognizerDelegate" in NATIVE
    and "UIPanGestureRecognizer(" in NATIVE
    and "gestureRecognizerShouldBegin(" in NATIVE
    and "private final class NativePlusPagedGridLayout: UICollectionViewFlowLayout" in NATIVE
    and "private final class NativePlusCollectionCell: UICollectionViewCell" in NATIVE
    and "private final class NativePlusTileView: UIControl" in NATIVE,
    "plus panel implementation must use the native collection view paging kernel",
)
require(
    "private static func tint(for action: String?) -> UIColor" in NATIVE
    and "case \"photo\", \"chain\", \"link\":" in NATIVE
    and "UIColor(red: 0.14, green: 0.52, blue: 0.91, alpha: 1)" in NATIVE
    and "UIColor(red: 0.93, green: 0.25, blue: 0.48, alpha: 1)" in NATIVE
    and "UIColor(red: 0.13, green: 0.79, blue: 0.63, alpha: 1)" in NATIVE
    and "private let iconTile = UIView()" in NATIVE
    and "iconTile.backgroundColor = NativePlusTileView.tint(for: item.action)" in NATIVE
    and "icon.tintColor = .white" in NATIVE
    and "label.textColor = UIColor.label.withAlphaComponent(0.78)" in NATIVE
    and "iconTile.layer.cornerRadius = 14" in NATIVE
    and "case \"photo\": return \"photo.fill\"" in NATIVE
    and "UIViewPropertyAnimator.runningPropertyAnimator(" in NATIVE
    and "self.transform = self.isHighlighted" in NATIVE
    and "self.alpha = self.isHighlighted ? 0.72 : 1" in NATIVE,
    "plus tiles must use the latest iMessage app-drawer style: rounded "
    "colored app tiles with white SF Symbols and quiet native labels",
)
require(
    "NativePlusTileView.color(for:" not in NATIVE
    and "LocationVisual.accent" not in NATIVE
    and "0xFF8A73" not in NATIVE
    and "0x9F7AFF" not in NATIVE
    and "0xFFD34B" not in NATIVE,
    "plus tiles must use WhatsApp-style semantic symbol colors instead of "
    "legacy decorative boxes",
)
require(
    ".shadow(" not in NATIVE[
        NATIVE.index("private final class NativePlusTileView: UIControl"):
    ]
    and "RoundedRectangle(cornerRadius: L.v(14, 4.5, 16)" not in NATIVE,
    "plus tiles must not restore decorative cards or shadows",
)
require(
    "pointSize: L.v(22, 7, 24)" in NATIVE
    and "weight: .semibold" in NATIVE
    and "systemFont(ofSize: L.v(11.5, 3.5, 13), weight: .medium)" in NATIVE,
    "plus tile symbols and labels must use the latest iMessage app-drawer scale",
)
require(
    "private let selectionFeedback = UISelectionFeedbackGenerator()" in NATIVE
    and "private let pageFeedback = UISelectionFeedbackGenerator()" in NATIVE
    and NATIVE.count(".selectionChanged()") >= 2
    and "collectionView.isPagingEnabled = true" in NATIVE
    and "collectionView.decelerationRate = .fast" in NATIVE
    and "func scrollViewWillEndDragging(" in NATIVE
    and "targetContentOffset.pointee.x = CGFloat(next) * bounds.width" in NATIVE
    and "func scrollViewDidEndDragging(" in NATIVE,
    "plus panel paging must give the scroll gesture priority and keep native haptics",
)

print("plus-panel: passed")
