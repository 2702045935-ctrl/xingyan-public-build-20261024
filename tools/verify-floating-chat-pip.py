#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PUSH = (ROOT / "Sources" / "PushCenter.swift").read_text(encoding="utf-8")
FLOATING = (ROOT / "Sources" / "FloatingChatPiP.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("floating chat verification failed: " + message)


require(
    "@Published var floatingChat: Chat?" in APP
    and "@Published var floatingChatExpanded = true" in APP
    and "func presentFloatingChat(_ chat: Chat)" in APP
    and "func minimizeFloatingChat()" in APP
    and "func closeFloatingChat()" in APP
    and "floatingChatExpanded = false" in APP
    and "floatingChat = nil" in APP
    and "if let floatingChat, floatingChatExpanded" in APP,
    "floating chat lifecycle must stay owned by the app state",
)
push_start = MAIN.index(".onReceive(NotificationCenter.default.publisher(for: .chrisOpenChat))")
push_end = MAIN.index(".onChange(of: app.wantChatsTab)", push_start)
push_block = MAIN[push_start:push_end]
route_start = MAIN.index("private func routePendingNotificationChat()")
route_end = MAIN.index("private func handleHomeShortcut", route_start)
route_block = MAIN[route_start:route_end]
require(
    "NotificationRouteQueue.shared.enqueueChat(chatId)" in push_block
    and "routePendingNotificationChat()" in push_block
    and "app.openChatFromNotification(chatId: chatId)" in route_block
    and route_block.index("app.openChatFromNotification(chatId: chatId)")
    < route_block.index("selectTab(0)")
    and "app.pendingPushChatId = chatId" in route_block,
    "push taps must prefer the floating chat and only fall back for an unknown conversation",
)
require(
    "FloatingChatPiP(isEnabled: floatingLayerOwnsRoot)" in MAIN
    and "app.openChat == nil" in MAIN
    and "app.openMiniApp == nil" in MAIN
    and "app.scanWebURL == nil" in MAIN
    and "app.nearbyDropInvite == nil" in MAIN
    and "!mallSheet.open" in MAIN
    and MAIN.count("FloatingChatPiP(") >= 5,
    "the floating conversation must have one visible host across root and full-screen containers",
)
require(
    "onFloatingBack == nil,\n               let floating = app.floatingChat,\n               floating.id != chat.id" in CHAT
    and "FloatingChatPiP(isEnabled: true)" in CHAT,
    "a different floating conversation must remain visible while another chat page is open",
)
require(
    "let onFloatingBack: (() -> Void)?" in CHAT
    and "if let onFloatingBack" in CHAT
    and "onFloatingBack()" in CHAT
    and "onFloatingBack: { app.closeFloatingChat() }" in FLOATING,
    "back from the floating conversation must close the PiP and reveal the page below",
)
require(
    "app.floatingChatExpanded = true" in FLOATING
    and "app.minimizeFloatingChat()" not in FLOATING
    and "app.closeFloatingChat()" in FLOATING
    and "                    } else {\n"
        "                        Color.clear" in FLOATING,
    "notification PiP must never collapse into a second floating mini window",
)
require(
    "floatingChatExpanded = true\n        floatingChat = chat" in APP
    and "if openChat?.id == chat.id" in APP
    and 'floatingChat.anchorVersion' in FLOATING
    and "let size = CGSize(width: 152, height: 86)" in FLOATING
    and "NativeMediaGlassSurface(" in FLOATING
    and "interactive: true" in FLOATING
    and "let preview = (chat.lastMessage?.preview ?? \"\")" in FLOATING
    and "Text(chat.name)" in FLOATING
    and "matchedGeometryEffect(" in FLOATING
    and "let snappedX = resolved.x < proxy.size.width / 2 ? minX : maxX" in FLOATING
    and "TimelineView(" not in FLOATING
    and "AngularGradient(" not in FLOATING
    and ".accessibilityValue(chat.name)" in FLOATING
    and '@AppStorage("floatingChat.splitFraction") private var splitFraction = 0.5' in FLOATING
    and "let fraction = min(1, max(0.28, CGFloat(splitFraction)))" in FLOATING
    and "let split = min(full, max(minimum, available * fraction))" in FLOATING
    and "y: proxy.size.height - size.height / 2" in FLOATING
    and "let shape = Rectangle()" in FLOATING
    and "width: proxy.size.width" in FLOATING
    and ".overlay(alignment: .top)" in FLOATING
    and "C.hairline.opacity(scheme == .dark ? 0.88 : 0.62)" in FLOATING
    and "frame(height: 0.5)" in FLOATING
    and "UnevenRoundedRectangle(" not in FLOATING
    and "storedY = 0.26" in FLOATING,
    "notification PiP must use native glass and rise from the bottom edge "
    "to an equal full-width split with one native divider",
)
require(
    "@State private var expandedToFull = false" in FLOATING
    and "@State private var expandedDragTranslation: CGFloat = 0" in FLOATING
    and "private func expandedMetrics(in proxy: GeometryProxy)" in FLOATING
    and "private func finishExpandedResize(" in FLOATING
    and "struct NativeFloatingChatResizeHandle: UIViewRepresentable" in FLOATING
    and "final class NativeFloatingChatResizeHandleView:" in FLOATING
    and "private let panGesture: UIPanGestureRecognizer" in FLOATING
    and "UIPanGestureRecognizer(target: nil, action: nil)" in FLOATING
    and "panGesture.cancelsTouchesInView = true" in FLOATING
    and "func gestureRecognizerShouldBegin(" in FLOATING
    and "let projected = translation + velocity * 0.16" in FLOATING
    and "let handleHeight: CGFloat = 32" in FLOATING
    and "NativeFloatingChatResizeHandle(" in FLOATING
    and "private func expandedResizeGesture(" not in FLOATING
    and "DragGesture(minimumDistance: 1)" not in FLOATING
    and "let shouldMinimize = releasedHeight < metrics.minimum - 80" in FLOATING
    and "expandedToFull = shouldFull" in FLOATING
    and "splitFraction = Double(" in FLOATING
    and "app.closeFloatingChat()" in FLOATING
    and "grip.widthAnchor.constraint(equalToConstant: 38)" in FLOATING
    and "grip.heightAnchor.constraint(equalToConstant: 5)" in FLOATING
    and "grip.isHidden = true" in FLOATING
    and 'Tr("调整悬浮会话高度")' in FLOATING
    and "override func accessibilityIncrement()" in FLOATING
    and "override func accessibilityDecrement()" in FLOATING,
    "notification PiP must keep continuous top/bottom resizing on a native "
    "UIPanGestureRecognizer with velocity projection, full-width hit area, "
    "haptics and accessibility, while hiding the visible grip so the sheet "
    "still drags without showing a control handle",
)
require(
    "private func resetSplitForPresentation()" in FLOATING
    and "splitFraction = 0.5" in FLOATING
    and "let minimum = min(\n"
        "            max(160, available * 0.24),\n"
        "            max(120, full * 0.5)\n"
        "        )" in FLOATING,
    "each notification split must enter at an equal 50/50 top/bottom ratio "
    "in both portrait and landscape before the user drags it",
)
require(
    "if app.openChatFromNotification(chatId: chatId) { return }" in MAIN
    and route_block.index("app.openChatFromNotification(chatId: chatId)")
        < route_block.index("await app.loadChats()"),
    "a notification tap must route through the cached floating-chat entry "
    "before any network refresh",
)
require(
    "AVPictureInPictureController" not in FLOATING
    and "isPictureInPictureButton" not in FLOATING
    and "allowsHitTesting(false)" not in FLOATING,
    "floating chat must be its own interactive layer with no system PiP button",
)
require(
    "private static var landscapeRequesters: Set<String> = []" in PUSH
    and "private static func updateLandscapeRequest(" in PUSH
    and "static func setFloatingChatLandscape(_ enabled: Bool)" in PUSH
    and "updateLandscapeRequest(\"floatingChat\", enabled: enabled)" in PUSH
    and "updateLandscapeRequest(\"music\", enabled: enabled)" in PUSH
    and "[.portrait, .landscapeLeft, .landscapeRight]" in PUSH
    and "scene.requestGeometryUpdate(" in PUSH
    and "@Published var floatingChat: Chat? {\n"
        "        didSet { syncFloatingChatOrientation() }\n"
        "    }" in APP
    and "@Published var floatingChatExpanded = true {\n"
        "        didSet { syncFloatingChatOrientation() }\n"
        "    }" in APP
    and "private func syncFloatingChatOrientation()" in APP
    and "PushCenter.setFloatingChatLandscape(\n"
        "            floatingChat != nil && floatingChatExpanded\n"
        "        )" in APP
    and "let portrait = proxy.size.height >= proxy.size.width" in FLOATING
    and "width: proxy.size.width" in FLOATING,
    "expanded notification PiP must rotate with the device, use the full "
    "split width, and release portrait-only control on minimize or close",
)
require(
    "python3 tools/verify-floating-chat-pip.py" in WORKFLOW,
    "floating chat regression must run in the iOS gate",
)

print("floating-chat-pip: passed")
