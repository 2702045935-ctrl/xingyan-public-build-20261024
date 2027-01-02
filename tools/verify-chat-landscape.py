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
LANDSCAPE_SEARCH = CHATS[
    CHATS.index("private func landscapeFloatingSearch("):
    CHATS.index("private func refreshPayOfficialPreview")
]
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
    "final class DeviceLandscapeReturnCenter" in DEVICE_NAV
    and "@Published private(set) var action: (() -> Void)?" in DEVICE_NAV
    and "if returnCenter.tab == selection," in DEVICE_NAV
    and "private var registrations: [Registration] = []" in DEVICE_NAV
    and "func deviceLandscapeBackDock(" in DEVICE_NAV
    and ".deviceLandscapeBackDock(" in MAIN
    and ".deviceLandscapeBackDock(" in DISCOVER
    and "if !(landscape && usesLandscapeRailBack)" in DISCOVER
    and "private func railBackButton(" in DEVICE_NAV
    and "Image(systemName: \"chevron.left\")" in DEVICE_NAV
    and 'Text(Tr("返回"))' in DEVICE_NAV
    and "private func syncLandscapeReturnDock()" in CHATS
    and "private var landscapeReturnSignature: String" in CHATS
    and "showsBackButton: !landscapeUsesSideRail" in CHATS
    and "var showsBackButton = true" in CHAT_DEFERRED
    and "presentation.showsBackButton && showsBackButton" in CHAT_DEFERRED
    and "private var landscapeUsesSideReturn: Bool" in CHAT
    and "!landscapeUsesSideReturn" in CHAT,
    "in landscape with the floating side rail, the single shared back "
    "control must sit below the five navigation items for the active tab, "
    "including chat, Moments, World destinations and Contacts navigation "
    "instead of duplicating a floating return button at the top of a pane",
)

require(
    "onVideoPreview: handleVideoDockPreview" in MAIN
    and "onUnreadLongPress: {" in MAIN
    and "onVideoPreview: ((Bool) -> Void)? = nil" in DEVICE_NAV
    and "onUnreadLongPress: (() -> Void)? = nil" in DEVICE_NAV
    and "private var railDragGesture: some Gesture" in DEVICE_NAV
    and "private func scheduleLongPress(" in DEVICE_NAV
    and "onVideoPreview?(true)" in DEVICE_NAV
    and "onVideoPreview?(false)" in DEVICE_NAV
    and "onUnreadLongPress?()" in DEVICE_NAV
    and "slideTarget" in DEVICE_NAV
    and "dampingFraction: 0.47" in DEVICE_NAV,
    "the landscape rail must be a real vertical URBar: tap and drag across "
    "tabs, spring squish on press, long-press unread aggregate on Chats, "
    "long-press video preview on Video and matching root-dock haptics",
)

require(
    "GeometryReader { viewport in\n"
    "            NavigationStack(path: $path)" in CONTACTS
    and "width: viewport.size.width," in CONTACTS
    and "height: viewport.size.height," in CONTACTS
    and "let feedWidth = max(1, available - railWidth)" in DISCOVER
    and ".frame(\n"
        "                            width: feedWidth,\n"
        "                            height: proxy.size.height," in DISCOVER,
    "landscape Moments and Contacts must constrain their right content "
    "columns to the exact remaining viewport width so the native feed and "
    "contact list reach the right edge without an empty strip",
)

require(
    "private var tabBarOcclusionTokens: Set<UUID> = []" in APP
    and "func setTabBarOccluded(_ token: UUID, _ hidden: Bool)" in APP
    and "func resetTabBarOcclusion()" in APP
    and "struct HidesTabBar: ViewModifier" in CORE
    and "@Environment(\\.deviceNavigationTabIsActive)" in CORE
    and "app.setTabBarOccluded(registration, tabIsActive)" in CORE
    and ".environment(\\.deviceNavigationTabIsActive, tab == index)" in MAIN,
    "portrait dock restoration must use per-view occlusion tokens scoped to "
    "the active mounted tab so hidden landscape tabs cannot leave the bottom "
    "bar missing after rotating back to portrait",
)
require(
    "@State private var chatListScrolling = false" in CHAT
    and "if chatListScrolling != scrolling" in CHAT
    and "private var landscapeTopChromeHidden: Bool" in CHAT
    and "L.width > L.height\n"
        "            && chatListScrolling\n"
        "            && !selectMode" in CHAT
    and ".opacity(landscapeTopChromeHidden ? 0 : 1)" in CHAT
    and ".allowsHitTesting(!landscapeTopChromeHidden)" in CHAT,
    "all landscape chat top chrome, including banners and controls, must "
    "fade fully out while the native message timeline is scrolling and "
    "restore only after scroll motion ends",
)
require(
    "static let padRailWidth: CGFloat = 76" in DEVICE_NAV
    and "NativeMediaGlassSurface(" in DEVICE_NAV
    and "veilStrength: 0.18" in DEVICE_NAV
    and "cornerRadius: 34" in DEVICE_NAV
    and "alignment: .leading" in DEVICE_NAV
    and "padding(.top, max(10, L.safeTop + 8))" not in DEVICE_NAV
    and "radius: 18" in DEVICE_NAV
    and "Color(hex: 0xF7F7FA)" in DEVICE_NAV
    and "Color(uiColor: .systemBlue)" in DEVICE_NAV
    and "veilStrength: 0.12" in DEVICE_NAV
    and ".brightness(configuration.isPressed ? 0.045 : 0)" in DEVICE_NAV
    and ".scaleEffect(configuration.isPressed ? 0.90 : 1)" in DEVICE_NAV
    and ".offset(y: configuration.isPressed ? 1.5 : 0)" in DEVICE_NAV
    and ".interactiveSpring(" in DEVICE_NAV
    and "railFill.ignoresSafeArea()" not in DEVICE_NAV,
    "the landscape side navigation must be the vertically centered compact "
    "iOS 27 Liquid Glass dock, with a blue translucent selected glass capsule, "
    "luminous top-edge refraction and spring press feedback",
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
    and "if proxy.size.width > proxy.size.height {\n"
    "                        landscapeWorldContent\n"
    "                    } else {\n"
    "                        portraitWorldContent\n"
    "                    }" in WORLD
    and "ScrollView(.vertical, showsIndicators: false)" in WORLD[
        WORLD.index("private var landscapeWorldContent"):
        WORLD.index("private var landscapeMomentsCard")
    ]
    and ".navigationBarTitleDisplayMode(.large)" in WORLD
    and "worldBackdrop.ignoresSafeArea()" in WORLD,
    "the world hub must keep its native large-title list in portrait and "
    "use two independent equal-width scroll panes in landscape",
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
    and ".padding(.leading, 18)" in WORLD
    and ".padding(.trailing, 18)" in WORLD
    and ".padding(.trailing, max(18, L.safeRight + 18))" not in WORLD
    and ".padding(.leading, max(18, L.safeLeft + 18))" in ME
    and ".padding(.trailing, max(18, L.safeRight + 18))" in ME
    and ".padding(.leading, L.safeLeft)" in DISCOVER
    and ".padding(.trailing, L.safeRight)" in DISCOVER
    and "solid ? 1 : 0" in DISCOVER,
    "the world landscape panes must fill the root shell that already owns "
    "the rail and safe-area offsets, while Me keeps its live safe-area "
    "insets and the restored conversation layout keeps its December 16 grid",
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
    "landscape conversations must use a resizable 38–62 percent native split: "
    "conversation list on the left and the active chat pane on the right, "
    "with persisted divider ratio and no timeline kernel replacement",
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
    "let showsLandscapeSearch = splitVisible\n"
        "                && landscapePresentationRouter.presentation == nil"
    in CHATS
    and "let visibleEntries =\n"
        "                landscape\n"
        "                && landscapeSplitActive\n"
        "                && !StressChatWindow.isActive\n"
        "                ? rawEntries.filter { $0.id != \"search\" }\n"
        "                : rawEntries" in CHATS
    and "items: visibleEntries," in CHATS
    and "L.width > L.height\n"
        "                && landscapeSplitActive" not in CHATS
    and "if showsLandscapeSearch {" in CHATS
    and "private func landscapeFloatingSearch(" in CHATS
    and "IOS27ConversationSearchControl(" in LANDSCAPE_SEARCH
    and "presentation: .prominent" in LANDSCAPE_SEARCH
    and "private struct IOS27ConversationSearchControl" in CHATS
    and "height: presentation.height" in CHATS
    and "NativeMediaGlassSurface(" in CHATS[
        CHATS.index("private struct IOS27ConversationSearchControl"):
        CHATS.index("private enum StressChatWindow")
    ]
    and "liquid: true" in CHATS[
        CHATS.index("private struct IOS27ConversationSearchControl"):
        CHATS.index("private enum StressChatWindow")
    ]
    and ".overlay {" not in LANDSCAPE_SEARCH
    and ".shadow(" not in LANDSCAPE_SEARCH
    and ".strokeBorder(" not in LANDSCAPE_SEARCH,
    "the iOS 27 landscape floating search capsule must use the native liquid "
    "glass surface with no custom border or shadow, and show only on the "
    "conversation root while removing the portrait list search row in the "
    "same layout pass so landscape never renders two search boxes",
)
require(
    "if !landscape {\n                    chatsHeaderBackdrop\n                }"
    in CHATS
    and "if !landscape {\n"
        "                                    NativeTopBlurMask(\n"
        "                                        active: chatTopScrolled > 0,\n"
        "                                        tracksChatListScroll: true,\n"
        "                                        scrollDistance: 24,\n"
        "                                        sameBaseVeil: true,\n"
        "                                        bottomOverscan: 56\n"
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
    and "messagesBackUnreadControl(action: back)" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "NativeMediaGlassSurface(" in CHAT
    and "InteractiveNativeGlassBackUnread" not in CHAT
    and "interactive: true" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "Capsule(style: .continuous)" in CHAT[
        CHAT.index("private var landscapeMessagesChatHeader"):
        CHAT.index("private var chatNavigationTitle")
    ]
    and "messagesChatAvatar(\n"
        "                        size: ChatChromeMetrics.headerAvatar\n"
        "                    )" in CHAT[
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
        "                    NativeTopBlurMask(\n"
        "                        active: selectMode\n"
        "                            || chatHeaderBlurProgress > 0.001,\n"
        "                        progress: selectMode\n"
        "                            ? 1\n"
        "                            : CGFloat(chatHeaderBlurProgress),\n"
        "                        sameBaseVeil: false\n"
        "                    )" in CHAT,
    "landscape chat detail must use compact iMessage glass toolbar controls "
    "with a large centered avatar, a separate glass name capsule below it, "
    "interactive native glass back/video controls and no full-width "
    "portrait header material",
)
require(
    "python3 tools/verify-chat-landscape.py" in WORKFLOW,
    "chat landscape adaptation regression must stay in the iOS gate",
)

print("chat-landscape: passed")
