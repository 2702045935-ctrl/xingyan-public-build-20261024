#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE_PLUS = (ROOT / "Sources" / "NativePlusPanel.swift").read_text(encoding="utf-8")
RECENT = (ROOT / "Sources" / "RecentPhotoRail.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("plus panel verification failed: " + message)


require(
    "struct ChatPlusPanelMaterial" in PANELS
    and "NativeMediaGlassSurface(" in PANELS
    and ".fill(.regularMaterial)" not in PANELS,
    "plus panel must use the shared native system glass surface",
)
require(
    "if panel == .plus" in CHAT
    and "ChatPlusPanelMaterial()" in CHAT
    and "@State private var plusPanelHeight: CGFloat = 0" in CHAT
    and "@State private var plusOpenRevealTask: Task<Void, Never>?" in CHAT
    and "NativePanelResizeHandle(" in CHAT
    and "accessibilityTitle: Tr(\"调整加号面板高度\")" in CHAT
    and ".frame(height: 18)" in CHAT
    and "let drawerHeight = max(0, plusResolved - plusMinimum)" in CHAT
    and "ChatPhotoDrawer(" in CHAT
    and "maximumHeight: drawerMaximum" in CHAT
    and "plusResolved - 18 - drawerHeight" not in CHAT
    and "ChatRecentPhotoStrip.drawerHeight" in CHAT
    and "Task.sleep(nanoseconds: 40_000_000)" in CHAT
    and ".accessibilityHidden(drawerHeight < 1)" in CHAT,
    "conversation plus panel must resize with an animated pull-out album drawer",
)
require(
    "struct ChatPhotoDrawer: View" in RECENT
    and "private struct ChatPhotoAlbumGrid: View" in RECENT
    and "LazyVGrid(columns: columns, spacing: spacing)" in RECENT
    and ".frame(height: max(120, maximumHeight), alignment: .top)" in RECENT
    and ".allowsHitTesting(reveal < 0.35)" in RECENT
    and ".allowsHitTesting(reveal > 0.65)" in RECENT
    and "RecentAssetThumbnail(" in RECENT
    and "onOpenLibrary: onOpenLibrary" in RECENT,
    "the plus drawer must reveal a bounded, cached three-column album grid",
)
require(
    "struct NativePanelResizeHandle: UIViewRepresentable" in PANELS
    and "final class NativePanelResizeHandleView: UIView" in PANELS
    and "UIPanGestureRecognizer(" in PANELS
    and "handlePan(_ gesture: UIPanGestureRecognizer)" in PANELS
    and "velocity * 0.12" in PANELS
    and "selectionFeedback.selectionChanged()" in PANELS
    and "snapFeedback.impactOccurred(intensity: 0.72)" in PANELS
    and "override func accessibilityIncrement()" in PANELS
    and "override func accessibilityDecrement()" in PANELS
    and "DragGesture(minimumDistance: 1)" not in PANELS[
        PANELS.index("struct NativePanelResizeHandle"):
        PANELS.index("final class NativePanelResizeHandleView")
    ],
    "the plus drawer must use a native UIKit pan recognizer with continuous "
    "tracking, velocity projection and native haptics",
)
require(
    "struct NativePlusPanel: UIViewRepresentable" in NATIVE_PLUS
    and "final class NativePlusPanelView: UIView, UICollectionViewDataSource, UICollectionViewDelegate" in NATIVE_PLUS
    and "private final class NativePlusPagedGridLayout: UICollectionViewFlowLayout" in NATIVE_PLUS
    and "stride(from: 0, to: max(1, items.count), by: 8)" in NATIVE_PLUS
    and "let usable = max(1, width - gridPad * 2 - gridGap * 3)" in NATIVE_PLUS
    and "box.backgroundColor = .clear" in NATIVE_PLUS
    and "box.layer.cornerCurve = .continuous" in NATIVE_PLUS
    and "let capsuleHeight: CGFloat = 40" in NATIVE_PLUS
    and "box.layer.cornerRadius = capsuleHeight / 2" in NATIVE_PLUS
    and "fillGradient.colors = [top.cgColor, bottom.cgColor]" in NATIVE_PLUS
    and "UIColor(white: 0.97, alpha: 0.98)" in NATIVE_PLUS
    and "UIColor(white: 0.21, alpha: 0.96)" in NATIVE_PLUS
    and "icon.tintColor = isDark" in NATIVE_PLUS
    and "label.textColor = .secondaryLabel" in NATIVE_PLUS
    and "collectionView.isPagingEnabled = true" in NATIVE_PLUS
    and "collectionView.decelerationRate = .fast" in NATIVE_PLUS
    and "collectionView.isPrefetchingEnabled = false" in NATIVE_PLUS
    and "if abs(lastLayoutWidth - bounds.width) > 0.5" in NATIVE_PLUS
    and "let firstPage = max(0, Int(floor(rect.minX / width)))" in NATIVE_PLUS
    and "UISelectionFeedbackGenerator()" in NATIVE_PLUS
    and "UIViewPropertyAnimator.runningPropertyAnimator(" in NATIVE_PLUS
    and "NativePlusPanel(items: plusItems" in CHAT
    and "topInset + CGFloat(row) * (rowHeight + rowGap)" in NATIVE_PLUS
    and "struct PlusPanel: View" not in PANELS,
    "plus panel must keep one neutral capsule grid that recenters while resized",
)
require(
    "RoundedRectangle(cornerRadius: L.v(14, 4.5, 16)" not in PANELS,
    "plus tiles must not retain the old glass-card layers",
)
require(
    "_plusItems = State(initialValue: Self.localPlusItems)" in CHAT
    and "private static var localPlusItems: [PlusItem]" in CHAT
    and "private func refreshPlusPanelConfig() async" in CHAT
    and '.task(id: "plus-panel-\\(chat.id)")' in CHAT
    and "if panel == .plus && plusItems.isEmpty" not in CHAT
    and "NativePlusPanel(items: plusItems" in CHAT
    and ".accessibilityHidden(panel != .plus)" in CHAT,
    "the plus panel must be prebuilt from local defaults and refreshed in the background",
)
require(
    "recentPhotos.loadIfNeeded(force: true" not in CHAT
    and ".task { await store.loadIfNeeded(requestAccess: true) }" in (
        ROOT / "Sources" / "RecentPhotoRail.swift"
    ).read_text(encoding="utf-8"),
    "opening the plus panel must reuse the recent-photo cache without forcing a library reload",
)

print("plus-panel-native: passed")
