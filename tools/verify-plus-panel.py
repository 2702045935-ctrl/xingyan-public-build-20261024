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
    and "NativeMediaGlassSurface(" in PANELS
    and "showsEdge: false" in PANELS
    and ".regularMaterial" not in PANELS,
    "the panel background must use the shared native system glass surface",
)
require(
    "struct NativePlusPanel: UIViewRepresentable" in NATIVE
    and "final class NativePlusPanelView: UIView, UICollectionViewDataSource, UICollectionViewDelegate" in NATIVE
    and "private final class NativePlusPagedGridLayout: UICollectionViewFlowLayout" in NATIVE
    and "private final class NativePlusCollectionCell: UICollectionViewCell" in NATIVE
    and "private final class NativePlusTileView: UIControl" in NATIVE,
    "plus panel implementation must use the native collection view paging kernel",
)
require(
    "box.backgroundColor = .clear" in NATIVE
    and "icon.tintColor = .white" in NATIVE
    and "fillGradient.startPoint = CGPoint(x: 0.16, y: 0.04)" in NATIVE
    and "NativePlusTileView.adjusted(base, brightness: 0.12)" in NATIVE
    and "label.textColor = .secondaryLabel" in NATIVE
    and "UIViewPropertyAnimator.runningPropertyAnimator(" in NATIVE
    and "self.box.transform = self.isHighlighted" in NATIVE
    and "CGAffineTransform(scaleX: 0.94, y: 0.94)" in NATIVE
    and "self.transform = self.isHighlighted" not in NATIVE,
    "plus tiles must use one quiet Apple-style system surface with tinted symbols",
)
require(
    ".shadow(" not in NATIVE
    and "RoundedRectangle(cornerRadius: L.v(14, 4.5, 16)" not in NATIVE,
    "plus tiles must not restore decorative cards or shadows",
)
require(
    "pointSize: L.v(24, 7.2, 27)" in NATIVE
    and "weight: .semibold" in NATIVE
    and "systemFont(ofSize: L.v(12.5, 3.8, 14), weight: .medium)" in NATIVE,
    "plus tile symbols must use the refined high-quality menu weight",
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
