#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("account sidebar verification failed: " + message)


require(
    "static let maxWidth: CGFloat = 320" in SIDEBAR
    and "static let minimumTrailingReveal: CGFloat = 48" in SIDEBAR
    and "static func panelWidth(for containerWidth: CGFloat)" in SIDEBAR
    and "containerWidth - minimumTrailingReveal" in SIDEBAR
    and "static let cornerRadius: CGFloat = 24" in SIDEBAR
    and "struct AccountSidebarShape: Shape" in SIDEBAR,
    "account sidebar must remain a 320-point overlay with visible main-page reveal",
)
require(
    "static let rowHeight: CGFloat = 52" in SIDEBAR
    and "static let profileHeight: CGFloat = 72" in SIDEBAR
    and "static let avatarSize: CGFloat = 56" in SIDEBAR
    and "sectionTitle(Tr(\"快捷\"))" in SIDEBAR
    and "sectionTitle(Tr(\"管理\"))" in SIDEBAR
    and "private var footer: some View" in SIDEBAR,
    "account sidebar must keep the fixed identity, scrolling actions and fixed footer",
)
require(
    "AccountSidebarOverlay(" in MAIN
    and ".onReceive(NotificationCenter.default.publisher(for: .chrisOpenAccountSidebar))" in MAIN
    and "NotificationCenter.default.post(\n                        name: .chrisOpenAccountSidebar" in CHATS
    and "showAccounts = true" not in CHATS
    and ".sheet(isPresented: $showAccounts)" not in CHATS,
    "the avatar must open the global non-full-screen account drawer",
)
require(
    "isOpen ? dragTranslation : -width - 24" in SIDEBAR
    and "horizontal < -72 || velocity < -520" in SIDEBAR
    and ".simultaneousGesture(" in SIDEBAR
    and ".allowsHitTesting(isOpen)" in SIDEBAR,
    "the drawer must support scrim dismissal and a restrained swipe-close gesture",
)
require(
    "AccountSidebarConversationRail" not in SIDEBAR
    and "AccountSidebarAvatarRail" not in SIDEBAR
    and "private var accountScrim: Color" in SIDEBAR
    and "scheme == .dark ? Color.black.opacity(0.18) : Color.clear" in SIDEBAR
    and "accountScrim\n                    .ignoresSafeArea()" in SIDEBAR,
    "the dark scrim must share the black canvas while the real conversation stays revealed",
)
require(
    "static func panelWidth(for containerWidth: CGFloat)" in SIDEBAR
    and "static func contentPush(for containerWidth: CGFloat)" in SIDEBAR
    and "showAccountSidebar" in MAIN
    and "? AccountSidebarMetrics.contentPush(for: L.width)" in MAIN,
    "opening the drawer must push the active conversation page by the sidebar width",
)
require(
    "private struct AccountSidebarFlowLight" not in SIDEBAR
    and ".repeatForever(autoreverses: true)" not in SIDEBAR
    and "NativeMediaGlassSurface(" not in SIDEBAR
    and "if scheme == .dark {\n                Color.black" in SIDEBAR
    and "NativeGlassHeaderMaterial(forcedDark: false)" in SIDEBAR
    and "Rectangle().fill(panelColorGlow)" in SIDEBAR
    and "panelTint" in SIDEBAR
    and "active: isOpen" in SIDEBAR
    and "level: active ? max(0, app.me?.qqLevel ?? 0) : 0" in SIDEBAR
    and ".animation(.easeOut(duration: 0.20), value: isOpen)" in SIDEBAR
    and ".spring" not in SIDEBAR,
    "dark sidebar must use pure black while light keeps the lightweight material",
)
require(
    ".frame(width: 28, height: 28)" in SIDEBAR
    and "RoundedRectangle(cornerRadius: 7, style: .continuous)" in SIDEBAR
    and "SupportView()" in SIDEBAR
    and "FeedbackView()" not in SIDEBAR,
    "sidebar actions must use system icon tiles and one unified help center",
)
require(
    "struct AccountSidebarPressStyle: ButtonStyle" in SIDEBAR
    and "configuration.isPressed" in SIDEBAR
    and "Color.primary.opacity(" in SIDEBAR
    and "struct AccountSidebarShape: Shape" in SIDEBAR,
    "sidebar material and press states must use the shared restrained surface system",
)
require(
    "python3 tools/verify-account-sidebar.py" in WORKFLOW,
    "the account sidebar regression must run in the iOS gate",
)

print("account-sidebar: passed")
