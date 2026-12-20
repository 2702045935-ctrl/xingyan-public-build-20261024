#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CHAT_ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(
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
    and "(tab == 0 || tab == 1 || tab == 3 || tab == 4)" in MAIN,
    "conversation list, contacts, world and Me must allow landscape while "
    "active at the root and keep that capability across their own navigation "
    "stacks",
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
    "private var isLandscapeViewport: Bool" in WORLD
    and "private var portraitWorldContent: some View" in WORLD
    and "private var landscapeWorldContent: some View" in WORLD
    and "// 横屏采用 iPad 式双栏：左侧固定动态入口，右侧为高密度自适应图标组。" in WORLD
    and "private var landscapeMomentsCard: some View" in WORLD
    and "GridItem(.adaptive(minimum: 70, maximum: 108), spacing: 8)" in WORLD
    and "isLandscapeViewport ? .inline : .large" in WORLD,
    "the world hub must request landscape only while active and switch to "
    "an iPad-style two-pane dashboard with an adaptive app grid",
)
require(
    "if proxy.size.width > proxy.size.height {\n"
        "                    landscapeMeList(in: proxy)\n"
        "                } else {\n"
        "                    nativeMeList" in ME
    and "private func landscapeMeList(\n        in proxy: GeometryProxy\n    )" in ME
    and "private var landscapeProfileColumn: some View" in ME
    and "private var landscapeMeGroupColumns: [[Int]]" in ME
    and "private var landscapeGroupsArea: some View" in ME
    and "private func landscapeSectionCard(" in ME
    and "private var landscapeManageCard: some View" in ME
    and ".navigationBarTitleDisplayMode(.inline)" in ME
    and "let railWidth = min(\n            340,\n"
        "            max(268, proxy.size.width * 0.34)\n"
        "        )" in ME,
    "the Me tab must switch to an iPad-style fixed profile rail and two-column "
    "native grouped settings layout in landscape while preserving the portrait "
    "List",
)
require(
    "PushCenter.setMomentsLandscape(" in DISCOVER
    and "PushCenter.setMomentsLandscape(\n                landscapeRequesterID,\n                enabled: false\n            )" in DISCOVER
    and "private var isLandscapeMomentLayout: Bool" in DISCOVER
    and "private var landscapeMomentRailWidth: CGFloat" in DISCOVER
    and "private func momentNativeFeed(\n        landscape: Bool\n    )" in DISCOVER
    and "private var landscapeMomentProfileRail: some View" in DISCOVER
    and "private var landscapeAlbumStrip: some View" in DISCOVER
    and "isLandscapeMomentLayout\n                    ? landscapeMomentRailWidth\n                    : 0" in DISCOVER
    and "? MomentTimeCompass.height + 6" in DISCOVER,
    "moments must switch to an iPad-style fixed cover/profile rail and a "
    "native feed column while preserving the portrait cover header",
)
require(
    "let landscape = geo.size.width > geo.size.height" in READER
    and "landscapeReader(height: geo.size.height)" in READER
    and "private func landscapeReader(height: CGFloat)" in READER
    and "return readerPanel(landscape: true)\n            .frame(width: panelWidth, height: panelHeight)" in READER
    and "alignment: .trailing" in READER
    and "maxWidth: .infinity, maxHeight: .infinity" in READER,
    "the moments photo reader must keep the full landscape photo and offer "
    "reading as an optional trailing overlay",
)
require(
    "let landscape = geo.size.width > geo.size.height" in MEDIA_BUBBLES
    and "private var videoLandscapeActionBar: some View" in MEDIA_BUBBLES
    and "videoLandscapeActionBar" in MEDIA_BUBBLES
    and "maxWidth: min(\n                                        520," in MEDIA_BUBBLES
    and "PlayerLayerView(player: player)" not in MEDIA_BUBBLES,
    "the opened video player must move actions into a side rail and keep "
    "the scrubber compact enough for the landscape viewport",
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
        "                    .padding(.leading, L.safeLeft)\n"
        "                    .padding(.trailing, L.safeRight)" in MAIN
    and ".padding(.leading, L.safeLeft)" in CHATS
    and ".padding(.trailing, L.safeRight)" in CHATS
    and ".padding(.leading, max(12, L.safeLeft + 12))" in CHATS
    and ".padding(.trailing, max(12, L.safeRight + 12))" in CHATS
    and "static var contentLeading: CGFloat" in CHATS
    and "static var contentTrailing: CGFloat" in CHATS
    and "static var contentDividerLeading: CGFloat" in CHATS
    and CHATS.count(".padding(.leading, ChatListVisual.contentLeading)") == 5
    and CHATS.count(".padding(.trailing, ChatListVisual.contentTrailing)") == 5
    and CHATS.count(".padding(.leading, ChatListVisual.contentDividerLeading)") == 4
    and "override func layoutSubviews()" in CHAT_ROW
    and "let safe = window?.safeAreaInsets ?? .zero" in CHAT_ROW
    and "avatarLeadingConstraint?.constant = leading" in CHAT_ROW
    and "previewTrailingConstraint?.constant = -(trailing + previewTrailingReserve)" in CHAT_ROW
    and "timeTrailingConstraint?.constant = -trailing" in CHAT_ROW
    and "dividerLeadingConstraint?.constant = dividerLeading" in CHAT_ROW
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
    and "L.safeLeft\n"
        "                    + (isLandscapeMomentLayout" in DISCOVER
    and ".padding(.trailing, L.safeRight)" in DISCOVER
    and "solid && !isLandscapeMomentLayout ? 1 : 0" in DISCOVER
    and ".animation(.easeOut(duration: 0.22),\n"
        "                   value: isLandscapeMomentLayout)" in DISCOVER,
    "landscape chrome must fill the physical viewport while foreground rows "
    "and controls inset only by the live window safe area; no whole-page "
    "horizontal gutter is allowed, and the Moments scroll mask must fade "
    "fully out in the landscape two-pane layout",
)
require(
    "let full = L.height" in CHATS
    and "UIScreen.main.bounds.height" not in CHATS
    and "chatsContentMaxWidth" not in CHATS
    and "chatsContentSideInset" not in CHATS
    and ".frame(maxWidth: .infinity)\n        .frame(height: chatsHeaderH)" in CHATS
    and ".frame(maxWidth: .infinity)\n        .frame(height: chatsSearchH)" in CHATS
    and "// 顶栏交互层必须高于其下方的分隔线、筛选条和透明占位。" in CHATS
    and ".zIndex(4)" in CHATS
    and "let widthChanged = collection.bounds.width > 1" in TIMELINE
    and "collection.collectionViewLayout.invalidateLayout()" in TIMELINE,
    "conversation chrome must fill the live safe viewport and keep the "
    "interactive header above decorative overlays after every rotation",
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
    "python3 tools/verify-chat-landscape.py" in WORKFLOW,
    "chat landscape adaptation regression must stay in the iOS gate",
)

print("chat-landscape: passed")
