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
    "@State private var showPlusDrawer = false" in CHAT
    and "PlusDrawerSheet(" in CHAT
    and "isPresented: $showPlusDrawer" in CHAT
    and "pendingPlusDrawerAction = .pickPhoto(image)" in CHAT
    and "pendingPlusDrawerAction = .openLibrary" in CHAT
    and "panel == .plus" not in CHAT
    and "plusPanelHeight" not in CHAT
    and "ChatPhotoDrawer(" not in CHAT,
    "conversation plus content must present through one native sheet drawer",
)
require(
    "struct PlusDrawerSheet: View" in NATIVE_PLUS
    and "@ObservedObject var store: RecentPhotoStore" in NATIVE_PLUS
    and "ChatPlusPanelMaterial()" in NATIVE_PLUS
    and "NativePlusAlbumPicker(" in NATIVE_PLUS
    and "ChatPhotoAlbumGrid(" not in NATIVE_PLUS
    and "struct NativePlusAlbumPicker: UIViewControllerRepresentable" in NATIVE_PLUS
    and "PHPickerViewController(configuration: configuration)" in NATIVE_PLUS
    and "configuration.filter = .images" in NATIVE_PLUS
    and "configuration.selectionLimit = 1" in NATIVE_PLUS
    and "configuration.preferredAssetRepresentationMode = .current" in NATIVE_PLUS
    and "provider.loadDataRepresentation(forTypeIdentifier: type)" in NATIVE_PLUS
    and "RemoteImage.downsampled(" in NATIVE_PLUS
    and "maxSide: 2400" in NATIVE_PLUS
    and "Self.makeSeamless(picker.view)" in NATIVE_PLUS
    and "view is UIScrollView" in NATIVE_PLUS
    and "collection.backgroundView = nil" in NATIVE_PLUS
    and "picker.view.backgroundColor = .clear" in NATIVE_PLUS
    and "onCancel: { dismiss() }" in NATIVE_PLUS
    and "struct PlusDrawerPresentationModifier" in NATIVE_PLUS
    and "private var detents: Set<PresentationDetent>" in NATIVE_PLUS
    and "[.fraction(0.72), .large]" in NATIVE_PLUS
    and "[.fraction(0.44), .large]" in NATIVE_PLUS
    and "@State private var selectedDetent: PresentationDetent = .fraction(0.44)"
    in NATIVE_PLUS
    and ".presentationDetents(detents, selection: selection)" in NATIVE_PLUS
    and "private var plusDrawerDragRail: some View" in NATIVE_PLUS
    and "DragGesture(minimumDistance: 2, coordinateSpace: .global)"
    in NATIVE_PLUS
    and "selectedDetent = .large" in NATIVE_PLUS
    and "selectedDetent = standardDetent" in NATIVE_PLUS
    and "if dy > 82, selectedDetent != .large" in NATIVE_PLUS
    and "onVerticalDrag: handleDrawerDrag" in NATIVE_PLUS
    and "UIGestureRecognizerDelegate" in NATIVE_PLUS
    and "private func handleDrawerPan(_ gesture: UIPanGestureRecognizer)"
    in NATIVE_PLUS
    and ".presentationDragIndicator(.visible)" in NATIVE_PLUS
    and ".presentationBackground(Color.clear)" in NATIVE_PLUS
    and ".presentationBackgroundInteraction(" in NATIVE_PLUS
    and ".enabled(upThrough: backgroundInteractionLimit)" in NATIVE_PLUS
    and "NativePlusPanel(" in NATIVE_PLUS,
    "the plus drawer must reveal Apple's native PHPicker album while preserving "
    "the native pull-up detents and original glass material",
)
drawer_start = NATIVE_PLUS.index("struct PlusDrawerSheet: View")
drawer_end = NATIVE_PLUS.index(
    "/// System Photos picker embedded beneath",
    drawer_start,
)
drawer = NATIVE_PLUS[drawer_start:drawer_end]
require(
    "ZStack(\n                alignment: landscape ? .trailing : .bottom\n            )"
    in drawer
    and drawer.index("NativePlusAlbumPicker(")
    < drawer.index("NativePlusPanel(")
    and ".padding(.bottom, safeBottom)" in drawer
    and "LinearGradient(" in drawer
    and ".allowsHitTesting(false)" in drawer
    and ".blur(" not in drawer
    and drawer.count("ChatPlusPanelMaterial()") == 1
    and "hairline" not in NATIVE_PLUS
    and "Rectangle()" not in drawer,
    "the plus drawer must be one continuous glass surface: PHPicker fills the "
    "canvas while a cheap non-blur gradient joins the attachment grid floating "
    "over it at the bottom in portrait and on the side in landscape, without "
    "a second glass surface or split line",
)
require(
    "struct ChatPhotoAlbumGrid: View" in RECENT
    and "LazyVGrid(columns: columns, spacing: spacing)" in RECENT
    and "RecentAssetThumbnail(" in RECENT
    and "onOpenLibrary: onOpenLibrary" in RECENT
    and ".task { await store.loadIfNeeded(requestAccess: true) }" in RECENT,
    "the native drawer must reveal one bounded, cached three-column album grid",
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
    and "gridGap * CGFloat(max(0, columns - 1))" in NATIVE_PLUS
    and "box.backgroundColor = .clear" in NATIVE_PLUS
    and "box.layer.cornerCurve = .continuous" in NATIVE_PLUS
    and "let tileSide: CGFloat = 48" in NATIVE_PLUS
    and "box.layer.cornerRadius = 16" in NATIVE_PLUS
    and "fillGradient.colors = [top.cgColor, bottom.cgColor]" in NATIVE_PLUS
    and "UIColor(white: 0.985, alpha: 0.99)" in NATIVE_PLUS
    and "UIColor(white: 0.21, alpha: 0.97)" in NATIVE_PLUS
    and "icon.tintColor = isDark" in NATIVE_PLUS
    and "label.textColor = .secondaryLabel" in NATIVE_PLUS
    and "collectionView.isPagingEnabled = true" in NATIVE_PLUS
    and "collectionView.decelerationRate = .fast" in NATIVE_PLUS
    and "collectionView.isPrefetchingEnabled = false" in NATIVE_PLUS
    and "if abs(lastLayoutWidth - bounds.width) > 0.5" in NATIVE_PLUS
    and "let firstPage = max(0, Int(floor(rect.minX / width)))" in NATIVE_PLUS
    and "UISelectionFeedbackGenerator()" in NATIVE_PLUS
    and "UIViewPropertyAnimator(" in NATIVE_PLUS
    and "CGAffineTransform(scaleX: 0.94, y: 0.94)" in NATIVE_PLUS
    and "dampingRatio: isHighlighted ? 0.90 : 0.68" in NATIVE_PLUS
    and "topInset + CGFloat(row) * (rowHeight + rowGap)" in NATIVE_PLUS
    and "struct PlusPanel: View" not in PANELS,
    "plus panel must keep one WhatsApp-style neutral rounded-tile grid that "
    "recenters while resized and uses native spring press feedback",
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
    and "PlusDrawerSheet(\n                items: plusItems" in CHAT
    and "@State private var plusButtonDragGuardUntil = Date.distantPast"
    in CHAT
    and "private func openComposerPlusDrawer()" in CHAT
    and "value.translation.height < -24" in CHAT
    and NATIVE_PLUS.count("NativePlusPanel(") >= 1
    and "items: items," in NATIVE_PLUS,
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
