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
    "box.backgroundColor = .clear" in NATIVE
    and "box.layer.cornerCurve = .continuous" in NATIVE
    and "fillGradient.startPoint = CGPoint(x: 0.5, y: 0)" in NATIVE
    and "fillGradient.endPoint = CGPoint(x: 0.5, y: 1)" in NATIVE
    and "fillGradient.colors = [top.cgColor, bottom.cgColor]" in NATIVE
    and "let capsuleHeight: CGFloat = 40" in NATIVE
    and "box.layer.cornerRadius = capsuleHeight / 2" in NATIVE
    and "UIColor(white: 0.97, alpha: 0.98)" in NATIVE
    and "UIColor(white: 0.21, alpha: 0.96)" in NATIVE
    and "icon.tintColor = isDark" in NATIVE
    and "label.textColor = .secondaryLabel" in NATIVE
    and "UIViewPropertyAnimator.runningPropertyAnimator(" in NATIVE
    and "self.box.transform = .identity" in NATIVE
    and "self.box.alpha = self.isHighlighted ? 0.72 : 1" in NATIVE
    and "self.transform = self.isHighlighted" not in NATIVE,
    "plus tiles must use one quiet capsule-shaped system gray surface",
)
require(
    "NativePlusTileView.color(for:" not in NATIVE
    and "LocationVisual.accent" not in NATIVE
    and "0xFF8A73" not in NATIVE
    and "0x9F7AFF" not in NATIVE
    and "0xFFD34B" not in NATIVE,
    "plus tiles must not assign feature-specific rainbow colors",
)
require(
    ".shadow(" not in NATIVE[
        NATIVE.index("private final class NativePlusTileView: UIControl"):
    ]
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
