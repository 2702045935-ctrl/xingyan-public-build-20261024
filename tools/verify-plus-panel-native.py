#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE_PLUS = (ROOT / "Sources" / "NativePlusPanel.swift").read_text(
    encoding="utf-8"
)
RECENT = (ROOT / "Sources" / "RecentPhotoRail.swift").read_text(
    encoding="utf-8"
)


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
    and "PlusDrawerOverlay(" in CHAT
    and "showPlusDrawer:" not in CHAT
    and ".sheet(\n            isPresented: $showPlusDrawer" not in CHAT
    and "pendingPlusDrawerAction = .pickPhoto(image)" in CHAT
    and "pendingPlusDrawerAction = .openLibrary" in CHAT
    and "panel == .plus" not in CHAT
    and "ChatPhotoDrawer(" not in CHAT,
    "conversation plus content must present through the in-chat pull drawer",
)
require(
    "struct PlusDrawerOverlay: View" in NATIVE_PLUS
    and "struct NativePlusDrawerDragActions" in NATIVE_PLUS
    and "struct NativePlusDrawerDragHandle: UIViewRepresentable" in NATIVE_PLUS
    and "final class NativePlusDrawerDragHandleView: UIView" in NATIVE_PLUS
    and "struct NativePlusPullGestureSurface: UIViewRepresentable" in NATIVE_PLUS
    and "final class NativePlusPullGestureView: UIView, UIGestureRecognizerDelegate" in NATIVE_PLUS
    and "UIPanGestureRecognizer(" in NATIVE_PLUS
    and "UIGestureRecognizerDelegate" in NATIVE_PLUS
    and "gestureRecognizerShouldBegin(" in NATIVE_PLUS
    and "shouldRecognizeSimultaneouslyWith" in NATIVE_PLUS
    and "@ObservedObject var motion: PlusDrawerMotionModel" in NATIVE_PLUS
    and "let restingHeight: CGFloat" in NATIVE_PLUS
    and "let expandedHeight: CGFloat" in NATIVE_PLUS
    and "@ObservedObject var store: RecentPhotoStore" in NATIVE_PLUS
    and "ChatPlusPanelMaterial()" in NATIVE_PLUS
    and "NativePlusPanel(" in NATIVE_PLUS
    and "ChatPhotoAlbumGrid(" in NATIVE_PLUS
    and "private var drawerDragActions: NativePlusDrawerDragActions"
    in NATIVE_PLUS
    and "velocityY * 0.17" in NATIVE_PLUS
    and "initialVelocity: normalizedVelocity" in NATIVE_PLUS
    and "private func resistedDrawerHeight(" in NATIVE_PLUS
    and "projected < resting * 0.44" in NATIVE_PLUS
    and "target = expanded" in NATIVE_PLUS
    and "TopRounded(radius: 30)" in NATIVE_PLUS
    and "PHPickerViewController" not in NATIVE_PLUS
    and ".presentationDetents(" not in NATIVE_PLUS,
    "the plus drawer must use native UIKit pan tracking, velocity "
    "projection, rubber-banding and spring detent settlement",
)
drawer_start = NATIVE_PLUS.index("struct PlusDrawerOverlay: View")
drawer_end = NATIVE_PLUS.index(
    "final class NativePlusPanelView:",
    drawer_start,
)
drawer = NATIVE_PLUS[drawer_start:drawer_end]
require(
    "ChatPhotoAlbumGrid(" in drawer
    and "showsLibraryTile: false" in drawer
    and "topInset: 32 + plusPanelHeight + 6" in drawer
    and "drawerHeaderFade" in drawer
    and ".allowsHitTesting(false)" in drawer
    and drawer.index("ChatPhotoAlbumGrid(") < drawer.index("NativePlusPanel(")
    and "Color.black" in drawer
    and ".opacity(0.18 * reveal)" in drawer
    and ".clipShape(TopRounded(radius: 30))" in drawer
    and ".onTapGesture { onDismiss() }" in drawer
    and drawer.count("ChatPlusPanelMaterial()") == 1,
    "the feature tray must float over one continuous PhotoKit gallery "
    "inside the pull drawer instead of stacking a second album block",
)
require(
    "@State private var plusDrawerMotion = PlusDrawerMotionModel()" in CHAT
    and "@State private var plusButtonDragging = false" in CHAT
    and "private var plusDrawerRestingHeight: CGFloat" in CHAT
    and "private var plusDrawerExpandedHeight: CGFloat" in CHAT
    and "private func presentComposerPlusDrawer()" in CHAT
    and "private func closeComposerPlusDrawer(runPending: Bool)" in CHAT
    and "NativePlusPullGestureSurface(" in CHAT
    and "private func beginComposerPlusPull()" in CHAT
    and "private func updateComposerPlusPull(" in CHAT
    and "private func endComposerPlusPull(" in CHAT
    and "plusDrawerMotion.height = min(" in CHAT
    and "response: 0.42" in CHAT
    and ".allowsHitTesting(!plusButtonDragging)" in CHAT
    and "PlusDrawerComposerLiftModifier(" in CHAT
    and "motion.height - safeBottom - 10" in NATIVE_PLUS
    and ".zIndex(0)" in CHAT
    and ".zIndex(1)" in CHAT,
    "both tapping plus and pulling upward from the plus button must draw "
    "the same drawer out from behind the floating composer",
)
require(
    "struct ChatPhotoAlbumGrid: View" in RECENT
    and "var showsLibraryTile = true" in RECENT
    and "let count = min(8, max(3, Int(floor(usable / 110))))" in RECENT
    and "LazyVGrid(columns: columns, spacing: spacing)" in RECENT
    and "RecentAssetThumbnail(" in RECENT
    and "onOpenLibrary: onOpenLibrary" in RECENT
    and ".task { await store.loadIfNeeded(requestAccess: true) }" in RECENT,
    "the drawer must reveal one adaptive, cached PhotoKit album grid",
)
require(
    "private var fetchResult: PHFetchResult<PHAsset>?" in RECENT
    and "private let pageSize = 120" in RECENT
    and "func loadMoreIfNeeded(current asset: PHAsset)" in RECENT
    and "result.enumerateObjects(in: range, options: [])" in RECENT
    and "assets.append(contentsOf: page)" in RECENT,
    "the embedded gallery must stay directly connected to the full photo "
    "library and page in PHAsset batches",
)
require(
    "struct NativePanelResizeHandle: UIViewRepresentable" in PANELS
    and "final class NativePanelResizeHandleView: UIView" in PANELS
    and "UIPanGestureRecognizer(" in PANELS
    and "handlePan(_ gesture: UIPanGestureRecognizer)" in PANELS
    and "velocity * 0.12" in PANELS,
    "the emoji panel must retain its native resize handle",
)
require(
    "struct NativePlusPanel: UIViewRepresentable" in NATIVE_PLUS
    and "final class NativePlusPanelView: UIView, UICollectionViewDataSource," in NATIVE_PLUS
    and "UICollectionViewDelegate, UIGestureRecognizerDelegate" in NATIVE_PLUS
    and "private final class NativePlusPagedGridLayout: UICollectionViewFlowLayout" in NATIVE_PLUS
    and "stride(from: 0, to: max(1, items.count), by: 8)" in NATIVE_PLUS
    and "let usable = max(1, width - gridPad * 2 - gridGap * 3)" in NATIVE_PLUS
    and "private static func tint(for action: String?) -> UIColor" in NATIVE_PLUS
    and "case \"photo\", \"chain\", \"link\":" in NATIVE_PLUS
    and "UIColor(red: 0.14, green: 0.52, blue: 0.91, alpha: 1)" in NATIVE_PLUS
    and "UIColor(red: 0.93, green: 0.25, blue: 0.48, alpha: 1)" in NATIVE_PLUS
    and "icon.tintColor = NativePlusTileView.tint(for: item.action)" in NATIVE_PLUS
    and "label.textColor = UIColor.label.withAlphaComponent(0.84)" in NATIVE_PLUS
    and "case \"photo\": return \"photo.fill\"" in NATIVE_PLUS
    and "collectionView.isPagingEnabled = true" in NATIVE_PLUS
    and "collectionView.decelerationRate = .fast" in NATIVE_PLUS
    and "collectionView.isPrefetchingEnabled = false" in NATIVE_PLUS
    and "let firstPage = max(0, Int(floor(rect.minX / width)))" in NATIVE_PLUS
    and "UISelectionFeedbackGenerator()" in NATIVE_PLUS
    and "UIViewPropertyAnimator.runningPropertyAnimator(" in NATIVE_PLUS
    and "topInset + CGFloat(row) * (rowHeight + rowGap)" in NATIVE_PLUS
    and "struct PlusPanel: View" not in PANELS,
    "the 4x2 feature tray must use WhatsApp-style colored symbols without "
    "decorative card capsules",
)
require(
    "RoundedRectangle(cornerRadius: L.v(14, 4.5, 16)" not in PANELS,
    "plus tiles must not retain old glass-card layers",
)
require(
    "_plusItems = State(initialValue: Self.localPlusItems)" in CHAT
    and "private static var localPlusItems: [PlusItem]" in CHAT
    and "private func refreshPlusPanelConfig() async" in CHAT
    and '.task(id: "plus-panel-\\(chat.id)")' in CHAT
    and "items: plusItems," in CHAT
    and "NativePlusPanel(\n                    items: items," in NATIVE_PLUS,
    "the plus panel must stay prebuilt from local defaults and refresh in "
    "the background",
)
require(
    "recentPhotos.loadIfNeeded(force: true" not in CHAT
    and ".task { await store.loadIfNeeded(requestAccess: true) }" in RECENT,
    "opening the plus panel must reuse the recent-photo cache without forcing "
    "a library reload",
)

print("plus-panel-native: passed")
