#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHAT_DEFERRED = (ROOT / "Sources" / "ChatDeferred.swift").read_text(
    encoding="utf-8"
)
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
DEVICE_NAV = (
    ROOT / "Sources" / "DeviceAdaptiveNavigation.swift"
).read_text(encoding="utf-8")
CHAT_ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(
    encoding="utf-8"
)
NATIVE_CHAT_LIST = (
    ROOT / "Sources" / "NativeChatList.swift"
).read_text(encoding="utf-8")
NATIVE_MEDIA_PICKER = (
    ROOT / "Sources" / "NativeMediaPicker.swift"
).read_text(encoding="utf-8")
NATIVE_CAMERA = (
    ROOT / "Sources" / "NativeCameraView.swift"
).read_text(encoding="utf-8")
PICK_CONTACT = (ROOT / "Sources" / "PickContactView.swift").read_text(
    encoding="utf-8"
)
AI_CALL = (ROOT / "Sources" / "AICallHarmony.swift").read_text(
    encoding="utf-8"
)
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(
    encoding="utf-8"
)
STRESS_CONTACTS = (
    ROOT / "Sources" / "NativeStressContactList.swift"
).read_text(encoding="utf-8")
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(
    encoding="utf-8"
)
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(
    encoding="utf-8"
)
READER = (ROOT / "Sources" / "MomentPhotoReader.swift").read_text(
    encoding="utf-8"
)
MEDIA_BUBBLES = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(
    encoding="utf-8"
)
VIDEO_FEED = (ROOT / "Modules" / "VideoFeature" / "FeedView.swift").read_text(
    encoding="utf-8"
)
VIDEO_SUPPORT = (
    ROOT / "Modules" / "VideoFeature" / "VideoFeatureSupport.swift"
).read_text(encoding="utf-8")
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
MEDIA = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(
    encoding="utf-8"
)
PUSH = (ROOT / "Sources" / "PushCenter.swift").read_text(encoding="utf-8")
TIMELINE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat landscape verification failed: " + message)


require(
    "static var width: CGFloat {" in CORE
    and "static var width: CGFloat = {" not in CORE
    and "L.width = geo.size.width" not in APP
    and ".onChange(of: geo.size.width) { w in L.width = w }" not in APP
    and "private static var activeWindow: UIWindow?" in CORE
    and "$0.activationState == .foregroundActive" in CORE
    and "scene?.windows.first(where: { $0.isKeyWindow })" in CORE
    and "static var safeTop: CGFloat {\n        activeWindow?.safeAreaInsets.top" in CORE
    and "static var safeBottom: CGFloat {\n        max(0, activeWindow?.safeAreaInsets.bottom" in CORE
    and "static var safeLeft: CGFloat {\n        max(0, activeWindow?.safeAreaInsets.left" in CORE
    and "static var safeRight: CGFloat {\n        max(0, activeWindow?.safeAreaInsets.right" in CORE
    and "static var referenceWidth: CGFloat { min(width, height) }" in CORE
    and "static var compactPhone: Bool { referenceWidth <= 375 }" in CORE
    and "min(max(lo, referenceWidth * vw / 100), hi)" in CORE
    and "referenceWidth >= 398 && referenceWidth <= 425" in CORE,
    "layout width and safe areas must come live from the active foreground "
    "window on every rotation while optical scale follows the short side",
)
require(
    "static func setRootLandscape(_ enabled: Bool)" in PUSH
    and 'updateLandscapeRequest("root", enabled: enabled)' in PUSH
    and "static func setChatDetailLandscape(_ requesterID: String" in PUSH
    and 'updateLandscapeRequest("chatDetail:" + requesterID' in PUSH
    and "static func setMomentsLandscape(_ requesterID: String" in PUSH
    and 'updateLandscapeRequest("moments:" + requesterID' in PUSH
    and "let allowed = !landscapeRequesters.isEmpty" in PUSH
    and "[.portrait, .landscapeLeft, .landscapeRight]" in PUSH,
    "root list/world surfaces and chat detail must share the coordinated "
    "native orientation requester pool",
)
require(
    "private var rootLandscapeActive: Bool" in MAIN
    and "private var rootLandscapeSignature: String" in MAIN
    and "private func syncRootLandscape()" in MAIN
    and "PushCenter.setRootLandscape(rootLandscapeActive)" in MAIN
    and ".onChange(of: rootLandscapeSignature)" in MAIN
    and "PushCenter.setRootLandscape(false)" in MAIN
    and "private var rootLandscapeActive: Bool {\n        true\n    }" in MAIN
    and "@State private var rootViewportSize = CGSize(" in MAIN
    and "private var usesPadNavigation: Bool" in MAIN
    and "rootViewportSize.width > rootViewportSize.height" in MAIN
    and "rootViewportSize.width >= 600" in MAIN
    and "DeviceAdaptiveCapabilities.isBookPhoneViewport(" in MAIN
    and "!isPad && min(size.width, size.height) >= 600" in DEVICE_NAV
    and "GeometryReader { proxy in\n            eventShell" in MAIN
    and ".onChange(of: proxy.size)" in MAIN
    and "rootViewportSize = size" in MAIN
    and "DeviceNavigationRail(" in MAIN
    and "padNavigationContentInset" in MAIN,
    "every primary page and nested NavigationStack page must allow landscape; "
    "wide landscape phones and regular-width iPads use the compact floating "
    "glass navigation rail while preserving the native content kernels; "
    "the root must track its live viewport so rotating back to portrait "
    "immediately restores the bottom URBar",
)
require(
    "static let padRailWidth: CGFloat = 76" in DEVICE_NAV
    and "static func padRailButtonHeight(" in DEVICE_NAV
    and "static func padRailHeight(" in DEVICE_NAV
    and "viewportHeight - fixed" in DEVICE_NAV
    and "available / 5" in DEVICE_NAV
    and "NativeMediaGlassSurface(" in DEVICE_NAV
    and "veilStrength: 0.14" in DEVICE_NAV
    and "cornerRadius: 28" in DEVICE_NAV
    and "DeviceAdaptiveMetrics.padRailTopInset(" in DEVICE_NAV
    and "alignment: .topLeading" in DEVICE_NAV
    and "radius: 14" in DEVICE_NAV
    and "Color(hex: 0xF7F7FA)" in DEVICE_NAV
    and "Color.white.opacity(0.76)" in DEVICE_NAV
    and "Color.white.opacity(0.18)" in DEVICE_NAV
    and "Color(hex: 0x111113)" in DEVICE_NAV
    and "Color.white.opacity(0.72)" in DEVICE_NAV
    and "scheme == .dark ? 0 : 0.07" in DEVICE_NAV
    and ".brightness(configuration.isPressed ? 0.06 : 0)" in DEVICE_NAV
    and ".interactiveSpring(" in DEVICE_NAV
    and "railFill.ignoresSafeArea()" not in DEVICE_NAV,
    "the landscape side navigation must be the compact floating URBar glass "
    "capsule instead of an opaque full-height sidebar, with a luminous "
    "selected light-glass layer and clear active/inactive ink hierarchy",
)
require(
    "enum ChatLandscapeBackButtonPlacement" in CHAT_DEFERRED
    and "case belowSideNavigation" in CHAT_DEFERRED
    and "backButtonPlacement: ChatLandscapeBackButtonPlacement =\n"
        "            .belowSideNavigation" in CHAT_DEFERRED
    and "DeviceAdaptiveMetrics.padRailHeight(" in CHAT_DEFERRED
    and "viewportHeight: L.height" in CHAT_DEFERRED
    and "DeviceAdaptiveMetrics.sideReturnGap" in CHAT_DEFERRED
    and "DeviceAdaptiveMetrics.padRailTopInset(" in CHAT_DEFERRED
    and "L.width >= 600" in CHAT_DEFERRED
    and "backButtonLeadingInset" in CHAT_DEFERRED
    and "backButtonHorizontalOffset" in CHAT_DEFERRED
    and "11 - DeviceAdaptiveMetrics.padRailWidth" in CHAT_DEFERRED
    and "backButtonTopInset" in CHAT_DEFERRED
    and "DeviceSideNavigationBackButton(action: onClose)" in CHAT_DEFERRED
    and "struct DeviceSideNavigationBackButton: View" in DEVICE_NAV
    and "NativeMediaGlassSurface(" in DEVICE_NAV[
        DEVICE_NAV.index("struct DeviceSideNavigationBackButton: View"):
        DEVICE_NAV.index("struct DeviceNavigationRail: View")
    ]
    and "buttonStyle(DeviceNavigationRailPressStyle())" in DEVICE_NAV[
        DEVICE_NAV.index("struct DeviceSideNavigationBackButton: View"):
        DEVICE_NAV.index("struct DeviceNavigationRail: View")
    ]
    and "backButtonPlacement: .belowSideNavigation" in CHAT,
    "every landscape auxiliary pane return control must default to the "
    "reserved rail column below the floating side URBar and stay centered "
    "on its optical axis",
)
require(
    "showsCancelButton = true" in NATIVE_MEDIA_PICKER
    and "grid.showsCancelButton = showsCancelButton" in NATIVE_MEDIA_PICKER
    and "if showsCancelButton {" in NATIVE_MEDIA_PICKER
    and "showsCancelButton: !containedInLandscapePane" in CHAT
    and "showsCloseButton: Bool = true" in NATIVE_CAMERA
    and "if showsCloseButton {" in NATIVE_CAMERA
    and "showsCloseButton: !containedInLandscapePane" in CHAT
    and "showsCancelButton: Bool = true" in PICK_CONTACT
    and "showsCancelButton: !containedInLandscapePane" in CHAT
    and "showsBackButton: Bool = true" in AI_CALL
    and "showsBackButton: !containedInLandscapePane" in CHAT
    and CHAT.count("showsBackButton: true") >= 7,
    "every plus destination in landscape must suppress its duplicate top "
    "return control and use the shared auxiliary-pane return below the "
    "side URBar while portrait keeps the destination's native control",
)
require(
    "@State private var landscapeRequesterID = UUID().uuidString" in CHAT
    and "PushCenter.setChatDetailLandscape(" in CHAT
    and "landscapeRequesterID," in CHAT
    and "enabled: true" in CHAT
    and "enabled: false" in CHAT
    and "if onFloatingBack == nil {" in CHAT,
    "full-screen chat must request landscape for its own lifetime while the "
    "floating PiP keeps its separate lifecycle",
)
require(
    "private var portraitWorldContent: some View" in WORLD
    and "private var landscapeWorldContent: some View" in WORLD
    and "let wideBookLayout =\n"
    "                    proxy.size.width > proxy.size.height\n"
    "                    || DeviceAdaptiveCapabilities.isBookPhoneViewport(\n"
    "                        proxy.size\n"
    "                    )" in WORLD
    and "if wideBookLayout {\n"
    "                        landscapeWorldContent\n"
    "                    } else {\n"
    "                        portraitWorldContent\n"
    "                    }" in WORLD
    and "ScrollView(.vertical, showsIndicators: false)" in WORLD[
        WORLD.index("private var landscapeWorldContent"):
        WORLD.index("private func landscapeMomentsCard(")
    ]
    and ".navigationBarTitleDisplayMode(.large)" in WORLD
    and "worldBackdrop.ignoresSafeArea()" in WORLD,
    "the world hub must keep its native large-title list on regular phones "
    "and use two equal-width panes on phone landscape or an unfolded Duo "
    "book viewport in either orientation",
)
require(
    "NavigationStack(path: $path) {\n            nativeMeList" in ME
    and "if proxy.size.width > proxy.size.height {" not in ME,
    "the Me tab must keep the same native iMessage account list in portrait "
    "and landscape instead of replacing it with a custom two-column dashboard",
)
require(
    "PushCenter.setMomentsLandscape(" in DISCOVER
    and "PushCenter.setMomentsLandscape(\n                landscapeRequesterID,\n                enabled: false\n            )" in DISCOVER
    and "momentNativeFeed(landscape: false)" in DISCOVER
    and "private var landscapeMomentsTimeline: some View" in DISCOVER
    and "momentNativeFeed(landscape: true)" in DISCOVER
    and "private static let landscapeMomentSplitRatioKey" in DISCOVER
    and "min(0.62, max(0.38, value))" in DISCOVER
    and "private func momentsLandscapeDivider(" in DISCOVER
    and "momentsLandscapeDivider(" in DISCOVER
    and "setLandscapeMomentSplitRatio(" in DISCOVER
    and "DragGesture(" in DISCOVER
    and "landscapeMomentSplitRatio = next" in DISCOVER
    and "accessibilityAdjustableAction" in DISCOVER
    and "private func momentNativeFeed(\n        landscape: Bool\n    )" in DISCOVER,
    "moments must keep the native feed in portrait and use a draggable, "
    "persisted 38–62 profile-rail plus feed split in landscape",
)
require(
    "if readerPresented {\n                    portraitReader(height: geo.size.height)\n                }"
    in READER
    and "if landscape {\n                        landscapeReader" not in READER,
    "the moments photo reader must keep the same native bottom-sheet reading "
    "hierarchy in portrait and landscape",
)
require(
    "if controls && !pip.active && landscape" not in MEDIA_BUBBLES
    and "if landscape {\n                            videoPlaybackBar"
    not in MEDIA_BUBBLES
    and "VStack(spacing: 10) {\n                            videoPlaybackBar\n                            videoActionBar\n                        }"
    in MEDIA_BUBBLES
    and "PlayerLayerView(player: player)" not in MEDIA_BUBBLES,
    "the opened video player must keep the same native bottom playback "
    "controls in portrait and landscape instead of inventing a side rail",
)
require(
    "private static var activeWindow: UIWindow?" in VIDEO_SUPPORT
    and "$0.activationState == .foregroundActive" in VIDEO_SUPPORT
    and "static var safeLeft: CGFloat" in VIDEO_SUPPORT
    and "static var safeRight: CGFloat" in VIDEO_SUPPORT
    and "let landscape = geo.size.width > geo.size.height" in VIDEO_FEED
    and "ZStack(alignment: landscape ? .trailing : .bottom)" in VIDEO_FEED
    and "width: landscape ? panelWidth : nil" in VIDEO_FEED
    and "videoGravity: L.width > L.height" in VIDEO_FEED
    and "? .resizeAspect" in VIDEO_FEED
    and ": .resizeAspectFill" in VIDEO_FEED
    and "v.playerLayer.videoGravity = videoGravity" in VIDEO_FEED
    and ".padding(.leading, max(6, L.safeLeft + 6))" in VIDEO_FEED
    and ".padding(.trailing, max(6, L.safeRight + 6))" in VIDEO_FEED,
    "world video playback must resolve live foreground-window side safe "
    "areas, use aspect-fit in landscape, and turn comments into a right-side "
    "iPad panel",
)
require(
    ".ignoresSafeArea(edges: [.horizontal, .bottom])" in MAIN
    and "rootTabBar\n"
        "                    .padding(.leading, rootTabBarLeadingInset)\n"
        "                    .padding(.trailing, rootTabBarTrailingInset)" in MAIN
    and ".padding(.leading, max(16, L.safeLeft + 16))" in CONTACTS
    and ".padding(.trailing, max(16, L.safeRight + 16))" in CONTACTS
    and ".padding(.trailing, L.safeRight)" in CONTACTS
    and "override func layoutSubviews()" in STRESS_CONTACTS
    and "let safe = window?.safeAreaInsets ?? .zero" in STRESS_CONTACTS
    and "labelLeadingConstraint?.constant = 16 + max(0, safe.left)" in STRESS_CONTACTS
    and "labelTrailingConstraint?.constant = -12 - max(0, safe.right)" in STRESS_CONTACTS
    and ".padding(.leading, max(18, L.safeLeft + 18))" in WORLD
    and ".padding(.trailing, max(18, L.safeRight + 18))" in WORLD
    and ".padding(.leading, max(18, L.safeLeft + 18))" in ME
    and ".padding(.trailing, max(18, L.safeRight + 18))" in ME
    and ".padding(.leading, L.safeLeft)" in DISCOVER
    and ".padding(.trailing, L.safeRight)" in DISCOVER
    and "solid ? 1 : 0" in DISCOVER,
    "non-conversation landscape pages must keep live safe-area insets while "
    "the restored conversation layout keeps its December 16 fixed grid",
)
require(
    "let full = L.height" in CHATS
    and "UIScreen.main.bounds.height" not in CHATS
    and "chatsContentMaxWidth" in CHATS
    and "chatsContentSideInset" in CHATS
    and ".frame(maxWidth: chatsContentMaxWidth)" in CHATS
    and ".frame(height: chatsHeaderH)" in CHATS
    and ".frame(height: chatsSearchH)" in CHATS
    and "let widthChanged = collection.bounds.width > 1" in TIMELINE
    and "collection.collectionViewLayout.invalidateLayout()" in TIMELINE,
    "restored conversation chrome must keep its shared width rail and "
    "invalidate the timeline after rotation",
)
require(
    "private var landscapeSplitActive = false" in CHATS
    and "private var landscapeSplitChat: Chat?" in CHATS
    and "private var landscapeSplitRatio =" in CHATS
    and "private func shouldUseLandscapeSplit(_ size: CGSize) -> Bool" in CHATS
    and "size.width > size.height && size.width >= 500" in CHATS
    and "DeviceAdaptiveCapabilities.isBookPhoneViewport(size)" in CHATS
    and "splitVisible ? landscapeRightWidth : 0" in CHATS
    and "auxiliaryWidth: landscapeLeftWidth" in CHATS
    and "width: landscapeRightWidth" in CHATS
    and "private func chatLandscapeDivider(" in CHATS
    and "chris.chats.landscapeSplitRatio.v1" in CHATS
    and "min(0.62, max(0.38, value))" in CHATS
    and "setLandscapeSplitRatio(" in CHATS
    and "DragGesture(" in CHATS
    and "containedInLandscapePane: true" in CHATS
    and "landscapePresentationRouter:" in CHATS
    and "ChatLandscapeAuxiliaryPane(" in CHATS
    and "landscapePresentationRouter.dismiss(" in CHATS
    and "左侧选择会话，右侧继续聊天" in CHATS,
    "book-fold large screens in either orientation and phone landscape must "
    "use the same resizable 38–62 percent native split: conversation list on "
    "the left and active chat on the right, with persisted divider ratio and "
    "no timeline kernel replacement",
)
require(
    "NavigationStack(path: $path) {\n"
    "                    // Type-erase the root before NavigationStack captures it.\n"
    "                    // Letting SwiftUI infer the full modifier-stack type here\n"
    "                    // makes Swift recursively decode an extremely deep\n"
    "                    // generic metadata graph at launch on iOS 27.\n"
    "                    AnyView(" in CHATS,
    "the conversation NavigationStack root must be type-erased before "
    "SwiftUI captures its modifier stack; otherwise launch can overflow "
    "Swift generic metadata decoding on iOS 27",
)
require(
    "if !landscape {\n                    chatsHeaderBackdrop\n                }"
    in CHATS
    and "if !landscape {\n"
        "                                    NativeTopBlurMask(\n"
        "                                        active: chatTopScrolled > 0\n"
        "                                    )" in CHATS
    and "if !landscape {\n"
        "                ScrollActiveGlassMask(\n"
        "                    base: momentsBackground,\n"
        "                    active: solid\n"
        "                )" in DISCOVER,
    "landscape conversation and Moments pages must suppress the portrait "
    "top mask and its backdrop instead of merely making it transparent",
)
require(
    "guard L.width > L.height else { return 240 }" in MEDIA
    and "return min(200, max(132, L.height - 166))" in MEDIA
    and "if L.width > L.height {\n            return min(92, max(64, L.height * 0.22))"
    in CHAT,
    "landscape media height and composer expansion must adapt to the short "
    "viewport like WhatsApp instead of keeping portrait limits",
)
require(
    "private func presentLandscapeEmojiPane()" in CHAT
    and "ChatLandscapeEmojiPane(" in CHAT
    and "private struct ChatLandscapeEmojiPane: View" in CHAT
    and "availableHeight: max(1, proxy.size.height - 44)" in CHAT
    and "if !containedInLandscapePane {\n"
        "                let shape = RoundedRectangle(" in CHAT
    and "var availableHeight: CGFloat? = nil" in PANELS
    and "if let availableHeight {\n"
        "            return max(minimumHeight, availableHeight)" in PANELS,
    "landscape chat must host the emoji panel in the left auxiliary pane, "
    "clamp it to the live pane height, and avoid rendering a duplicate "
    "composer panel on the right",
)
require(
    "UICollectionViewDragDelegate" in NATIVE_MEDIA_PICKER
    and "collection.dragDelegate = self" in NATIVE_MEDIA_PICKER
    and "collection.dragInteractionEnabled = maxImages > 1" in NATIVE_MEDIA_PICKER
    and "itemsForBeginning session: UIDragSession" in NATIVE_MEDIA_PICKER
    and "chosen = selected.filter" in NATIVE_MEDIA_PICKER
    and "NSItemProvider(object: payload)" in NATIVE_MEDIA_PICKER
    and "NSItemProviderWriting" in NATIVE_MEDIA_PICKER
    and "layout.minimumInteritemSpacing = 1" in NATIVE_MEDIA_PICKER
    and "UIEdgeInsets(top: 1, left: 1, bottom: 1, right: 1)"
        in NATIVE_MEDIA_PICKER
    and "selection.backgroundColor = .systemBlue" in NATIVE_MEDIA_PICKER
    and 'selection.text = order > 0 ? "\\(order)" : ""'
        in NATIVE_MEDIA_PICKER
    and "showsSelection: maxImages > 1" in NATIVE_MEDIA_PICKER
    and "liveBadge.bottomAnchor.constraint(equalTo: contentView.bottomAnchor"
        in NATIVE_MEDIA_PICKER
    and ".onDrop(\n"
        "            of: [UTType.image],\n"
        "            isTargeted: $photoDropTargeted" in CHAT
    and "private func acceptDroppedPhotos(" in CHAT
    and "stageDraftImages(ordered)" in CHAT
    and "photoDropTargetPreview" in CHAT
    and "可一次拖入多张，最多 9 张" in CHAT,
    "landscape plus photos must support a genuine system photo drag session: "
    "selected images become stacked NSItemProvider drag items, and the chat "
    "pane accepts them as a real image drop target before staging up to nine; "
    "the picker must retain native Photos blue numbered selection circles, "
    "empty unselected rings, square 1pt gutters and bottom-aligned Live badges",
)
require(
    "private final class ChatLandscapeSelectionModel: ObservableObject" in CHATS
    and "private struct LandscapePinnedSelectionObserver" in CHATS
    and "selected: selectedChatID == chat.id" in CHATS
    and "selected ? .isSelected : []" in CHATS
    and "isSelected: landscapeSelection.chatID == chat.id" in CHATS
    and "selectedItemID: landscapeSelection.chatID.map" in CHATS
    and "var selectedItemID: Item.ID? = nil" in NATIVE_CHAT_LIST
    and "reconfigureNativeRowsForSelection()" in NATIVE_CHAT_LIST
    and "cell.configure(configuration)" in NATIVE_CHAT_LIST
    and "var isSelected: Bool = false" in CHAT_ROW
    and "tint.withAlphaComponent(0.145)" in CHAT_ROW
    and "selectionBackdrop.layer.cornerRadius = 18" in CHAT_ROW
    and "selectionGradient.cornerRadius" in CHAT_ROW
    and "func updateSelection(_ selected: Bool, animated: Bool)" in CHAT_ROW
    and "usingSpringWithDamping: 0.80" in CHAT_ROW
    and "cell.updateSelection(" in NATIVE_CHAT_LIST
    and "SystemHaptics.selection()" in NATIVE_MEDIA_PICKER,
    "landscape split selection must style both pinned avatars and native "
    "conversation rows with the same Messages tinted rounded selection, "
    "animate its spring transition, provide photo-selection haptics, update "
    "only native row cells and preserve pinned scroll state",
)
require(
    "if L.width > L.height {\n"
        "            return AnyView(landscapeMessagesChatHeader)" in CHAT
    and "private var landscapeMessagesChatHeader: some View" in CHAT
    and "NativeGlassActionButton(" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "tint: .white" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "pressHighlight: .white" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ].count("NativeGlassActionButton(") == 1
    and 'symbol: "chevron.left"' not in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "if let back = navBackAction" not in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "NativeGlassHostingButton(" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "pressHighlight: nil" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "NativeMediaGlassSurface(" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "interactive: true" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "Capsule(style: .continuous)" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "messagesChatAvatar(size: 42)" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "messagesIdentityGlass(" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and ".frame(height: 27)" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "if L.width <= L.height {\n"
        "                    NativeUltraThinFrostedSurface(showsEdge: false)" in CHAT,
    "landscape chat detail must use compact iMessage glass toolbar controls "
    "with a large centered avatar, a separate glass name capsule below it, "
    "one native video control, no redundant landscape back button and no "
    "full-width portrait header material",
)
require(
    "private var usesFloatingLandscapeSearch: Bool" in CHATS
    and "landscapeSplitActive\n"
        "            && L.width > L.height\n"
        "            && !StressChatWindow.isActive" in CHATS
    and "if !usesFloatingLandscapeSearch" in CHATS
    and "private var landscapeFloatingChatSearch: some View" in CHATS
    and "NativeGlassHostingButton(" in CHATS[
        CHATS.index("private var landscapeFloatingChatSearch"):
        CHATS.index("private var chatsSearchBar")
    ]
    and "showsGlassBackground: true" in CHATS[
        CHATS.index("private var landscapeFloatingChatSearch"):
        CHATS.index("private var chatsSearchBar")
    ]
    and "if splitVisible {\n"
        "                    landscapeFloatingChatSearch" in CHATS
    and ".padding(.bottom, landscapeSearchBottomInset)" in CHATS
    and "usesFloatingLandscapeSearch ? 58 : 0" in CHATS,
    "landscape conversation search must leave the top list rail and become "
    "one bottom-floating native system-glass search capsule over the left "
    "pane, clear of the dock and with matching bottom scroll clearance",
)
require(
    "@State private var chatHeaderScrolling = false" in CHAT
    and "L.width > L.height && chatHeaderScrolling" in CHAT
    and "chartHeaderScrolling" not in CHAT
    and "chatHeaderScrolling = scrolling" in CHAT
    and ".allowsHitTesting(\n"
        "                !(L.width > L.height && chatHeaderScrolling)\n"
        "            )" in CHAT,
    "all landscape chat header controls, including back, video and centered "
    "identity, must fade and stop hit-testing together while the timeline is "
    "scrolling, then return on rest while portrait remains unchanged",
)
require(
    "navFadeForFloor\n"
        "                                * (landscape && chatTopScrolled > 0\n"
        "                                    ? 0\n"
        "                                    : 1)" in CHATS
    and "!(landscape && chatTopScrolled > 0)" in CHATS
    and "value: chatTopScrolled" in CHATS,
    "the landscape conversation list header and filter bar must fade as one "
    "chrome layer after scrolling and restore at the top without replacing "
    "the native virtualized list",
)
require(
    "python3 tools/verify-chat-landscape.py" in WORKFLOW,
    "chat landscape adaptation regression must stay in the iOS gate",
)

# Folded outer display and regular phones must keep their compact phone
# layout. An unfolded Duo reports the phone idiom, but both live dimensions
# are at least 600, so portrait and landscape converge on the same book layout.
def simulates_book_phone(width: float, height: float) -> bool:
    return min(width, height) >= 600


def simulates_rail(
    width: float,
    height: float,
    *,
    is_pad: bool = False,
    regular: bool = True,
) -> bool:
    return (
        (is_pad and regular)
        or (width > height and width >= 600)
        or (not is_pad and simulates_book_phone(width, height))
    )


def simulates_split(
    width: float,
    height: float,
    *,
    is_pad: bool = False,
) -> bool:
    return (
        (width > height and width >= 500)
        or (not is_pad and simulates_book_phone(width, height))
    )


assert not simulates_rail(390, 844)
assert not simulates_split(390, 844)
assert simulates_rail(844, 390)
assert simulates_split(844, 390)
assert simulates_rail(768, 1024)
assert simulates_split(768, 1024)
assert simulates_rail(1024, 768)
assert simulates_split(1024, 768)

require(
    "@State private var momentsScrollActive = false" in DISCOVER
    and "onScrollActive: handleMomentScrollActive" in DISCOVER
    and "landscape && momentsScrollActive" in DISCOVER
    and ".opacity(\n"
        "            landscape && momentsScrollActive\n"
        "                ? 0\n"
        "                : 1\n"
        "        )" in DISCOVER
    and "value: momentsScrollActive" in DISCOVER,
    "landscape Moments navigation, compass and filters must fade and stop "
    "hit-testing as one top-chrome group while the native feed scrolls, then "
    "return when scrolling settles; portrait remains unchanged",
)

print("chat-landscape: passed")
