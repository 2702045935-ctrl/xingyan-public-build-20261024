#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
INFO = (ROOT / "Info.plist").read_text(encoding="utf-8")
PUSH = (ROOT / "Sources" / "PushCenter.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatTimeline.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat landscape verification failed: " + message)


require(
    "<string>UIInterfaceOrientationPortrait</string>" in INFO
    and "<string>UIInterfaceOrientationLandscapeLeft</string>" in INFO
    and "<string>UIInterfaceOrientationLandscapeRight</string>" in INFO,
    "the app manifest must advertise portrait and both landscape directions",
)
require(
    "static var width: CGFloat {" in CORE
    and "static var width: CGFloat = {" not in CORE
    and ".windows.first?.bounds.width" in CORE
    and "L.width =" not in APP
    and "app.syncWindowAppearance()" in APP,
    "global layout metrics must read the live window width after rotation",
)
require(
    "private static var supportedOrientations: UIInterfaceOrientationMask = [\n"
    "        .portrait,\n"
    "        .landscapeLeft,\n"
    "        .landscapeRight\n"
    "    ]" in PUSH
    and "supportedOrientations = [.portrait, .landscapeLeft, .landscapeRight]"
    in PUSH
    and "guard enabled else { return }" in PUSH,
    "the application delegate must keep rotation enabled after music exits",
)
require(
    "private struct ChatViewportSizeKey: PreferenceKey" in CHAT
    and "@State private var chatViewportSize = CGSize.zero" in CHAT
    and "private var chatUsesLandscapeLayout: Bool" in CHAT
    and "chatViewportSize.width > chatViewportSize.height" in CHAT
    and "private var chatLandscapeSidebarWidth: CGFloat" in CHAT
    and "max(224, chatViewportSize.width * 0.27)" in CHAT,
    "chat must derive a bounded adaptive landscape rail from its real viewport",
)
require(
    "private var chatLandscapeSidebar: some View" in CHAT
    and "chatLandscapeAvatar" in CHAT
    and "landscapeMemberAvatar" in CHAT
    and "landscapeSidebarAction" in CHAT
    and "prefix(5)" in CHAT
    and "GridItem(.adaptive(minimum: 112), spacing: 8)" in CHAT
    and "NativeMediaGlassSurface(" in CHAT
    and "ChatLandscapeGlassButtonStyle()" in CHAT
    and "if chatUsesLandscapeLayout {\n"
    "                chatLandscapeSidebar" in CHAT
    and ".padding(\n"
    "                    .leading,\n"
    "                    chatUsesLandscapeLayout ? chatLandscapeSidebarWidth : 0\n"
    "                )" in CHAT,
    "landscape chat must use a left context rail and inset the message pane",
)
require(
    CHAT.count(
        "chatUsesLandscapeLayout ? chatLandscapeSidebarWidth : 0"
    ) >= 3
    and "if isGroup && !selectMode && !groupAnnouncement.isEmpty\n"
    "                && !chatUsesLandscapeLayout {" in CHAT
    and ".ignoresSafeArea(edges: [.top, .bottom, .leading])" in CHAT,
    "header, composer and group context must share the same landscape-safe "
    "column without duplicated announcement chrome",
)
require(
    "let collectionWidth = collection.bounds.width" in NATIVE
    and "if widthChanged {\n"
    "                width = collectionWidth\n"
    "                rowSizes.removeAll()\n"
    "                collection.collectionViewLayout.invalidateLayout()" in NATIVE
    and NATIVE.index("if widthChanged {")
    < NATIVE.index("guard nextOrder != order || nextSignatures != signatures"),
    "rotation must invalidate cached native row heights even when message "
    "content did not change",
)
require(
    "python3 tools/verify-chat-landscape.py" in WORKFLOW,
    "landscape chat regression must stay in the iOS build gate",
)

print("chat-landscape: passed")
