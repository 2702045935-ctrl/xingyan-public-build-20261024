#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
NATIVE_PLUS = (ROOT / "Sources" / "NativePlusPanel.swift").read_text(
    encoding="utf-8"
)
HOST = (ROOT / "Sources" / "NativePlusDrawerHost.swift").read_text(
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
    and "NativeUltraThinFrostedSurface(" in PANELS
    and ".fill(.regularMaterial)" not in PANELS,
    "plus panel must use the shared native iOS 27 glass surface",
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
    "struct PlusDrawerOverlay: View" in HOST
    and "final class PlusDrawerMotionModel: ObservableObject" in HOST
    and "protocol NativePlusDrawerNativeDriving: AnyObject" in HOST
    and "struct NativePlusDrawerHost: UIViewControllerRepresentable" in HOST
    and "final class NativePlusDrawerHostController: UIViewController," in HOST
    and "NativePlusDrawerNativeDriving" in HOST
    and "UIViewPropertyAnimator(" in HOST
    and "UISpringTimingParameters(" in HOST
    and "CADisplayLink(" in HOST
    and "drawerView.layer.maskedCorners" in HOST
    and "shadowView.layer.shadowPath" in HOST
    and "override func hitTest(" in HOST
    and "hosting.rootView = AnyView(content)" in HOST
    and "link.preferredFrameRateRange" in HOST
    and "setHostingHeight(" in HOST
    and "struct NativePlusDrawerDragActions" in NATIVE_PLUS
    and "struct NativePlusDrawerDragHandle: UIViewRepresentable" in NATIVE_PLUS
    and "final class NativePlusDrawerDragHandleView: UIView" in NATIVE_PLUS
    and "struct NativePlusPullGestureSurface: UIViewRepresentable" in NATIVE_PLUS
    and "final class NativePlusPullGestureView: UIView, UIGestureRecognizerDelegate" in NATIVE_PLUS
    and "UIPanGestureRecognizer(" in NATIVE_PLUS
    and "UIGestureRecognizerDelegate" in NATIVE_PLUS
    and "gestureRecognizerShouldBegin(" in NATIVE_PLUS
    and "shouldRecognizeSimultaneouslyWith" in NATIVE_PLUS
    and "private var drawerDragActions: NativePlusDrawerDragActions" in HOST
    and "velocityY * 0.17" in HOST
    and "UISpringTimingParameters(" in HOST
    and "private func resistedHeight(" in HOST
    and "projected < resting * 0.44" in HOST
    and "target = expanded" in HOST
    and "let radius = min(30, clamped / 2)" in HOST
    and "hosting.view.autoresizingMask = [.flexibleWidth]" in HOST
    and "abs(hosting.view.frame.height - neededHeight) > 0.5" in HOST
    and "PHPickerViewController" not in NATIVE_PLUS
    and "PHPickerViewController" not in HOST
    and ".presentationDetents(" not in NATIVE_PLUS
    and ".presentationDetents(" not in HOST,
    "the plus drawer must use a UIKit view-controller container, "
    "UIViewPropertyAnimator, native spring timing, display-link height "
    "mirroring and native hit-testing/clipping instead of a SwiftUI overlay",
)
drawer = HOST[HOST.index("struct NativePlusDrawerSurface: View"):]
require(
    "struct PlusDrawerScrim: View" in HOST
    and
    "ChatPhotoAlbumGrid(" in drawer
    and "showsLibraryTile: false" in drawer
    and "topInset: 4" in drawer
    and ".clipped()" in drawer
    and "await store.loadIfNeeded(" in drawer
    and "force: true," in drawer
    and "requestAccess: true" in drawer
    and drawer.index("NativePlusPanel(") < drawer.index("ChatPhotoAlbumGrid(")
    and "Color.black" in HOST
    and ".opacity(0.12 * reveal)" in HOST
    and ".onTapGesture {" in HOST
    and drawer.count("ChatPlusPanelMaterial()") == 1,
    "the iMessage drawer must keep one fixed compact app strip above one "
    "continuous PhotoKit gallery clipped to the remaining sheet",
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
    and "plusDrawerMotion.prepareToPresent()" in CHAT
    and "plusDrawerMotion.requestDismiss" in CHAT
    and "plusDrawerMotion.beginExternalPull()" in CHAT
    and "plusDrawerMotion.setExternalPullHeight(" in CHAT
    and "plusDrawerMotion.settleExternalPull(" in CHAT
    and ".allowsHitTesting(!plusButtonDragging)" in CHAT
    and "private struct ComposerPlusDrawerLiftModifier: ViewModifier" not in CHAT
    and "max(0, motion.height - safeBottom - bottomPadding)" not in CHAT
    and "ComposerPlusDrawerLiftModifier(" not in CHAT
    and "guard !composerInputLocked, !showPlusDrawer else { return }" in CHAT
    and "if showPlusDrawer, !containedInLandscapePane" in CHAT
    and "chatHeaderOverlayHeight" in CHAT[CHAT.index("private var plusDrawerExpandedHeight"):CHAT.index("private func presentComposerPlusDrawer")]
    and "max(246, L.height * 0.30)" in CHAT
    and "let preferred = min(360, max(260, L.height * 0.70))" in CHAT
    and "L.height - L.safeTop" in CHAT[CHAT.index("private var plusDrawerExpandedHeight"):CHAT.index("private func presentComposerPlusDrawer")]
    and "backButtonPlacement: .belowSideNavigation" in CHAT
    and ".zIndex(0)" in CHAT
    and ".zIndex(1)" in CHAT,
    "both tapping plus and pulling upward from the plus button must draw "
    "the same native drawer over the fixed composer without lifting or "
    "reflowing the input dock, while leaving room for the header at full height",
)
require(
    "struct ChatPhotoAlbumGrid: View" in RECENT
    and "var showsLibraryTile = true" in RECENT
    and "var onPickMany: (([UIImage]) -> Void)?" in RECENT
    and "@State private var selectionMode = false" in RECENT
    and "private var photoLibraryControls: some View" in RECENT
    and 'Text(Tr("最近项目"))' in RECENT
    and 'Button(Tr("选择"))' in RECENT
    and 'Text(Tr("添加"))' in RECENT
    and "private func selectionBadge(for asset: PHAsset)" in RECENT
    and "private func commitSelection()" in RECENT
    and "onPickMany: onPickPhotos" in HOST
    and "onPickPhotos: onPickPhotos" in HOST
    and "case pickPhotos([UIImage])" in CHAT
    and "case .pickPhotos(let images):" in CHAT
    and "stageDraftImages(images)" in CHAT
    and "let count = min(6, max(4, Int(floor(usable / 96))))" in RECENT
    and "GridItem(\n"
        "                .fixed(side)," in RECENT
    and "width: metrics.side,\n"
        "                    height: metrics.side" in RECENT
    and "gridPlaceholder(side: metrics.side)" in RECENT
    and "private let spacing: CGFloat = 1" in RECENT
    and "private let cornerRadius: CGFloat = 0" in RECENT
    and "private let horizontalPadding: CGFloat = 1" in RECENT
    and "asset.mediaSubtypes.contains(.photoLive)" in RECENT
    and 'Image(systemName: "livephoto")' in RECENT
    and 'Text("LIVE")' in RECENT
    and "alignment: .bottomLeading" in RECENT
    and "LazyVGrid(" in RECENT
    and "columns: metrics.columns," in RECENT
    and "spacing: spacing" in RECENT
    and "RecentAssetThumbnail(" in RECENT
    and "onOpenLibrary: onOpenLibrary" in RECENT
    and "await store.loadIfNeeded(force: true, requestAccess: true)" in RECENT
    and "UIApplication.didBecomeActiveNotification" in RECENT
    and "guard !isLoading, force || !loaded || assets.isEmpty else { return }"
    in RECENT,
    "the drawer must force-refresh the real, cached PhotoKit album grid on "
    "every opening and after returning from Settings, with every thumbnail "
    "locked to the same full-bleed square native Photos-grid side, fixed "
    "columns and a LIVE badge for Live Photos",
)
require(
    "private var fetchResult: PHFetchResult<PHAsset>?" in RECENT
    and "private let pageSize = 120" in RECENT
    and "func loadMoreIfNeeded(current asset: PHAsset)" in RECENT
    and "result.enumerateObjects(at: indexes, options: [])" in RECENT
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
    and "pages = items.isEmpty ? [] : [items]" in NATIVE_PLUS
    and "collectionView.isPagingEnabled = false" in NATIVE_PLUS
    and "collectionView.isScrollEnabled = items.count > 4" in NATIVE_PLUS
    and "let usable = max(1, width - gridPad * 2 - gridGap * 3)" in NATIVE_PLUS
    and "private static func tint(for action: String?) -> UIColor" in NATIVE_PLUS
    and "case \"photo\", \"chain\", \"link\":" in NATIVE_PLUS
    and "UIColor(red: 0.14, green: 0.52, blue: 0.91, alpha: 1)" in NATIVE_PLUS
    and "UIColor(red: 0.93, green: 0.25, blue: 0.48, alpha: 1)" in NATIVE_PLUS
    and "iconTile.backgroundColor = NativePlusTileView.tint(for: item.action)" in NATIVE_PLUS
    and "icon.tintColor = .white" in NATIVE_PLUS
    and "label.textColor = UIColor.label.withAlphaComponent(0.78)" in NATIVE_PLUS
    and "case \"photo\": return \"photo.fill\"" in NATIVE_PLUS
    and "collectionView.decelerationRate = .fast" in NATIVE_PLUS
    and "collectionView.isPrefetchingEnabled = false" in NATIVE_PLUS
    and "override func layoutAttributesForItem(at indexPath: IndexPath)" in NATIVE_PLUS
    and "override var collectionViewContentSize: CGSize" in NATIVE_PLUS
    and "UISelectionFeedbackGenerator()" in NATIVE_PLUS
    and "UIViewPropertyAnimator.runningPropertyAnimator(" in NATIVE_PLUS
    and "x: gridPad + CGFloat(indexPath.item) * (tileWidth + gridGap)" in NATIVE_PLUS
    and "CGFloat(max(0, count - 1)) * gridGap" in NATIVE_PLUS
    and "struct PlusPanel: View" not in PANELS,
    "the iMessage drawer must use one 4-visible app row with white symbols "
    "on native glass and an edge-to-edge recent photo wall",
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
    and "NativePlusPanel(\n                items: items," in HOST,
    "the plus panel must stay prebuilt from local defaults and refresh in "
    "the background",
)
require(
    "recentPhotos.loadIfNeeded(force: true" not in CHAT
    and "await store.loadIfNeeded(force: true, requestAccess: true)"
    in RECENT
    and "private let thumbCache = NSCache<NSString, UIImage>()" in RECENT,
    "opening the plus panel refreshes only the PHAsset list while retaining "
    "the cached thumbnail and image data",
)

print("plus-panel-native: passed")
