#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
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
    and "static var referenceWidth: CGFloat { min(width, height) }" in CORE
    and "static var compactPhone: Bool { referenceWidth <= 375 }" in CORE
    and "min(max(lo, referenceWidth * vw / 100), hi)" in CORE
    and "referenceWidth >= 398 && referenceWidth <= 425" in CORE,
    "layout width and safe areas must come live from the active foreground "
    "window on every rotation while optical scale follows the short side",
)
require(
    "static func setChatListLandscape(_ enabled: Bool)" in PUSH
    and 'updateLandscapeRequest("chatList", enabled: enabled)' in PUSH
    and "static func setChatDetailLandscape(_ requesterID: String" in PUSH
    and 'updateLandscapeRequest("chatDetail:" + requesterID' in PUSH
    and "let allowed = !landscapeRequesters.isEmpty" in PUSH
    and "[.portrait, .landscapeLeft, .landscapeRight]" in PUSH,
    "conversation list and chat detail must share the coordinated native "
    "orientation requester pool",
)
require(
    "private var chatListLandscapeActive: Bool" in MAIN
    and "private var chatListLandscapeSignature: String" in MAIN
    and "private func syncChatListLandscape()" in MAIN
    and "PushCenter.setChatListLandscape(chatListLandscapeActive)" in MAIN
    and ".onChange(of: chatListLandscapeSignature)" in MAIN
    and "PushCenter.setChatListLandscape(false)" in MAIN
    and "tab == 0" in MAIN,
    "the conversation list must allow landscape only while it is the active "
    "root surface and release it when another module takes over",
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
