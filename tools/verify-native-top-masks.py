#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")
NATIVE_LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("native top mask verification failed: " + message)


require("struct NativeTopGlassMask" in NAV
        and "struct NativeFrostedHeaderMaterial" in NAV
        and "UIBlurEffect(style: scheme == .dark" in NAV
        and "messagesStyle" in NAV
        and "NativeComposerFrostedMaterial()" in NAV
        and "if !active {\n                    Color.clear" in NAV
        and "if !reduceTransparency {\n                            NativeFrostedHeaderMaterial()" in NAV
        and "UIScrollEdgeElementContainerInteraction" in NAV
        and "table.topEdgeEffect.style = .hard" in NATIVE_LIST
        and "NativeFrostedHeaderMaterial()" in NAV
        and NAV.count("UIGlassEffect(") == 1
        and "liquid: Bool = true" in NAV
        and "glassEffect(" not in NAV,
        "shared top mask must use native materials while media controls keep one system glass component")
require("NativeGlassControlMaterial" in NAV
        and "NativeMediaGlassSurface(\n            shape: shape,\n            interactive: interactive"
        in NAV
        and "shape\n            .fill(C.floatingSurface)" not in NAV,
        "controls must use the single native system glass source")
require(
    "var base: Color = C.pageBg" in NAV
    and "var baseFrosted = false" in NAV
        and "if !reduceTransparency {\n                                        if dockMaterial {" in NAV
        and "NativeFrostedHeaderMaterial(\n                                                chrome: baseFrosted\n                                            )"
        in NAV
        and ".systemChromeMaterialDark" in NAV
        and ".init(color: base.opacity(0.36),\n                                                      location: 0)"
        in NAV
        and ".init(color: base.opacity(0.28),\n                                                      location: 0.58)"
        in NAV
        and ".init(color: base.opacity(0.20),\n                                                      location: 0.88)"
        in NAV
        and ".init(color: base.opacity(0.14),\n                                                      location: 1)"
        in NAV
        and "Color.white.opacity(0.06)" in NAV
        and "base.opacity(0.58)" in NAV
    and ".init(color: base.opacity(0.64), location: 0)" in NAV
    and ".init(color: base.opacity(0.56), location: 0)" in NAV
    and ".init(color: base.opacity(0.24), location: 0.80)" in NAV,
    "light and dark scroll masks must fade the exact page tint through native blur",
)
require(
    "messagesStyle: true" in CHATS
    and "baseFrosted: true" in CHATS
    and "base: chatsChromeFill" in CHATS
    and "NativeTopGlassMask(" in CHATS,
    "the conversation list must keep the restored native frosted top chrome",
)
require(
    "if baseFrosted {\n                                        NativeFrostedHeaderMaterial()"
    in NAV
    and "base.opacity(baseFrosted ? 0.72 : 0.10)" in NAV
    and "base.opacity(baseFrosted ? 0.44 : 0.04)" in NAV
    and "base.opacity(baseFrosted ? 0.16 : 0.015)" in NAV
    and "(baseFrosted ? 1.0 : 0.78)" in NAV,
    "the light conversation top mask must use the thicker system header "
    "material and a measured wash instead of remaining nearly transparent",
)
require(
    "table.topEdgeEffect.style = .hard" in NATIVE_LIST
    and "table.topEdgeEffect.isHidden = true" in NATIVE_LIST
    and "scrollView.topEdgeEffect.isHidden = hidden" not in NATIVE_LIST
    and "NativeChatListScrollRegistry.shared.chats = table" in NATIVE_LIST,
    "chat list must keep the native scroll-edge deformation permanently disabled",
)
require(
    "UIScrollEdgeElementContainerInteraction" in NAV
    and "interaction.edge = .top" in NAV
    and "let edgeShape = UIView()" in NAV
    and "if #available(iOS 26.0, *), !isDark" not in NAV
    and ".ignoresSafeArea(edges: .top)" in NAV
    and "NativeTopGlassMask(" in CHATS
    and "active: chatTopScrolled > 0" in CHATS
    and "base: chatsChromeFill" in CHATS
    and "onOffsetChange:" in CHATS
    and "NativeTopGlassMask(active: scrolled > 0)" not in CHATS,
    "chat header must use the shared scroll mask without native content deformation",
)
require(
    "NativeChatsTopEdgeChrome" not in NAV
    and "struct NativeTopGlassMask" in NAV
    and "struct NativeFrostedHeaderMaterial" in NAV,
    "the old custom conversation mask must be removed",
)
require(
    "Color.clear\n                        .frame(height: L.safeTop + chatsHeaderH + chatsSearchH)"
    in CHATS
    and "id: \"search\",\n                kind: .search" in CHATS
    and ".frame(height: chatsSearchH)" in CHATS
    and ".offset(y: -6)" not in CHATS
    and "NativeTopGlassMask(" in CHATS
    and "active: chatTopScrolled > 0" in CHATS
    and "chatTopHeader\n                        .background" in CHATS,
    "resting search must use the unified inset row while the mask activates "
    "only after scrolling",
)
require(
    "NativeTopGlassMask(" in CONTACTS
    and "active: contactsTopScrolled > 0" in CONTACTS
    and "base: contactsCanvas" in CONTACTS
    and "messagesStyle: true" in CONTACTS
    and "baseFrosted: true" in CONTACTS
    and "matchesBaseSurface: !usesDarkContacts" in CONTACTS
    and "private func updateContactsScrollMask" not in CONTACTS
    and "navScrolled" not in CONTACTS
    and "NativeTopScrollObserver(\n                                    onChange: { y in"
    in CONTACTS
    and "NativeScrollEdgeElementBridge(" in CONTACTS
    and ".saturation(0.30)" in CONTACTS
    and ".brightness(-0.16)" in CONTACTS
    and ".opacity(0.08)" in CONTACTS
    and ".blendMode(.multiply)" in CONTACTS
    and "NativeTopScrollRegistry.shared.contacts = scroll" in CONTACTS
    and "onScrollViewReady:" in NAV
    and "var retries = 80" in NAV
    and "topScrollTracking($navScrolled" not in CONTACTS
    and "TopGlassBar(" not in CONTACTS
    and "TopGlassLine(" not in CONTACTS,
    "contacts must use the shared dark Chrome frosted scroll mask while "
    "keeping the native edge bridge and light surface unchanged",
)
require(
    "guard let window = view.window else { return nil }" in NAV
    and "let reference = view.convert(view.bounds, to: window)" in NAV
    and "func isEffectivelyVisible(_ candidate: UIView) -> Bool" in NAV
    and "let overlap = frame.intersection(reference)" in NAV
    and "inspect(window)" in NAV
    and "if let scroll, scroll.window != nil {\n                observeIfNeeded()\n                publish(scroll)"
    in NAV
    and "private func publish(_ scroll: UIScrollView)" in NAV,
    "native background observers must bind the visible scroll view spatially aligned with the observer",
)
require("NativeTopGlassMask(active: navScrolled > 0," in DISCOVER
        and "base: worldCanvas" in DISCOVER
        and "NativeTopScrollObserver" in DISCOVER
        and "topScrollTracking($navScrolled" not in DISCOVER
        and "TopGlassBar(" not in DISCOVER
        and "TopGlassLine(" not in DISCOVER,
        "world top bar must observe the native scroll view and use the shared material")
require(
    "NativeChatFrostedEdgeMaterial" not in CHAT
    and "ChatFrostedEdgeMask" not in CHAT
    and "NativeTopGlassMask" not in CHAT
    and "NativeScrollEdgeElementBridge" not in CHAT
    and "private var messagesChatHeader: some View" in CHAT
    and "ChatHeaderGlassGroup" not in CHAT
    and "ChatEmojiPanelMaterial(shape: AnyShape(shape))" in CHAT
    and "ChatPanelNativeGlassMaterial()" in CHAT
    and "NativeUltraThinFrostedSurface(showsEdge: false)" in CHAT
    and ".ignoresSafeArea(edges: .top)" in CHAT
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatImmersiveEdgeMask" not in CHAT
    and "ChatTopGlassBackdrop" not in CHAT,
    "the chat page must keep one ultra-thin frosted header covering the "
    "time region and one matching input material without thick masks",
)

print("native-top-masks: passed")
