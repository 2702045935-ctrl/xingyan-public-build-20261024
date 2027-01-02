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
        and "table.topEdgeEffect.isHidden = true" in NATIVE_LIST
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
    "NativeTopGlassMask" not in CHATS
    and "if !landscape {\n"
        "                                    NativeTopBlurMask(\n"
        "                                        active: chatTopScrolled > 0,\n"
        "                                        tracksChatListScroll: true,\n"
        "                                        scrollDistance: 24,\n"
        "                                        sameBaseVeil: true,\n"
        "                                        bottomOverscan: 56\n"
        "                                    )" in CHATS
    and "NativeScrollEdgeElementBridge(" not in CHATS
    and "showsNativeTopEdgeEffect" not in CHATS,
    "the conversation list must use the non-deforming native blur mask "
    "in portrait without a scroll-edge bridge, and must omit it in landscape",
)
require(
    "struct NativeTopBlurMask: UIViewRepresentable" in NAV
    and "private let blurView = UIVisualEffectView(effect: nil)" in NAV
    and "private let tintView = UIView()" in NAV
    and "blurView.contentView.addSubview(tintView)" in NAV
    and "tintView.backgroundColor = dark && sameBaseVeil\n"
        "            ? UIColor(hex: 0x101012).withAlphaComponent(0.18)\n"
        "            : .clear" in NAV
    and "UIBlurEffect(" in NAV
    and ".systemUltraThinMaterialDark" in NAV
    and ".systemUltraThinMaterialLight" in NAV
    and ".systemThinMaterialDark" in NAV
    and ".systemThinMaterialLight" in NAV
    and ".systemChromeMaterialDark" in NAV
    and ".systemChromeMaterialLight" in NAV
    and "let style: UIBlurEffect.Style = dark\n"
        "                    ? (sameBaseVeil\n"
        "                        ? .systemThinMaterialDark\n"
        "                        : .systemChromeMaterialDark)\n"
        "                    : (sameBaseVeil\n"
        "                        ? .systemThinMaterialLight\n"
        "                        : .systemChromeMaterialLight)" in NAV
    and "private let depthGradient = CAGradientLayer()" in NAV
    and "blurView.contentView.layer.addSublayer(depthGradient)" in NAV
    and "depthGradient.colors = dark" in NAV
    and "depthGradient.opacity = Float(\n"
        "            nextProgress * (sameBaseVeil ? 0.40 : 1)\n"
        "        )" in NAV
    and "CAGradientLayer" in NAV
    and "blurView.effect = nil" in NAV
    and "blurView.effect = UIBlurEffect(" in NAV
    and "blurView.overrideUserInterfaceStyle = dark ? .dark : .light" in NAV
    and "private var appliedActive: Bool?" in NAV
    and "private var appliedProgress: CGFloat?" in NAV
    and "var progress: CGFloat? = nil" in NAV
    and "var tracksChatListScroll: Bool = false" in NAV
    and "var scrollDistance: CGFloat = 24" in NAV
    and "var sameBaseVeil: Bool = false" in NAV
    and "var bottomOverscan: CGFloat = 0" in NAV
    and "blurView.frame = visualFrame" in NAV
    and "fadeMask.frame = visualFrame" in NAV
    and "private let veilView = UIView()" in NAV
    and "veilView.backgroundColor = dark\n"
        "            ? UIColor(hex: 0x101012).withAlphaComponent(0.28)\n"
        "            : UIColor.systemGroupedBackground.withAlphaComponent(0.34)" in NAV
    and "fadeMask.locations = [0, 0.36, 0.72, 0.92, 1]" in NAV
    and "UIColor.black.withAlphaComponent(0.28).cgColor" in NAV
    and "veilView.alpha = nextProgress" in NAV
    and "NativeChatListScrollRegistry.shared.chats" in NAV
    and "\\.contentOffset" in NAV
    and "scroll.contentOffset.y\n"
        "                    + scroll.adjustedContentInset.top" in NAV
    and "blurView.alpha = nextProgress" in NAV
    and "blurView.alpha = 0" in NAV
    and "layer.mask = fadeMask" in NAV
    and "NativeTopBlurMask().ignoresSafeArea" not in CHATS,
    "the conversation scroll mask must stay invisible at rest, use "
    "Messages-strength thin material with a restrained grouped surface, "
    "render only a compact 56pt feather below the header, keep the deeper "
    "Chrome treatment for chat detail, observe the native chat list offset "
    "directly and ramp progressive blur across 24pt without rebuilding "
    "SwiftUI during scroll",
)
require(
    "table.topEdgeEffect.style = .hard" in NATIVE_LIST
    and "table.topEdgeEffect.isHidden = true" in NATIVE_LIST
    and "table.topEdgeEffect.style = .soft" not in NATIVE_LIST
    and "configureScrollEdgeEffects(for: table)" in NATIVE_LIST
    and "configureScrollEdgeEffects(for: controller.tableView)" in NATIVE_LIST,
    "the deforming top edge effect must stay disabled on the conversation list",
)
require(
    "scrollView.topEdgeEffect.isHidden = hidden" not in NATIVE_LIST
    and "let hidden = y <= 8" not in NATIVE_LIST
    and "NativeChatListScrollRegistry.shared.chats = table" in NATIVE_LIST,
    "chat list must not toggle a deforming scroll edge with offset",
)
require(
    "UIScrollEdgeElementContainerInteraction" in NAV
    and "interaction.edge = .top" in NAV
    and "let edgeShape = UIView()" in NAV
    and "if #available(iOS 26.0, *), !isDark" not in NAV
    and ".ignoresSafeArea(edges: .top)" in NAV
    and "NativeScrollEdgeElementBridge(" not in CHATS
    and "showsNativeTopEdgeEffect" not in CHATS
    and "NativeTopBlurMask(" in CHATS
    and "onOffsetChange:" in CHATS
    and "NativeTopGlassMask" not in CHATS,
    "chat header must keep native blur without a deforming toolbar interaction",
)
require(
    "NativeChatsTopEdgeChrome" not in NAV
    and "struct NativeTopGlassMask" in NAV
    and "struct NativeFrostedHeaderMaterial" in NAV
    and "NativeTopGlassMask" not in CHATS
    and "NativeScrollEdgeElementBridge(" not in CHATS
    and "NativeTopBlurMask(" in CHATS,
    "the conversation page must keep the non-deforming blur mask",
)
require(
    "Color.clear\n                        .frame(height: L.safeTop + chatsHeaderH + chatsSearchH)"
    not in CHATS
    and "Color.clear\n                        .frame(height: L.safeTop + chatsHeaderH)"
    in CHATS
    and "private var chatsExpandedSearchBar: some View" in CHATS
    and "private var chatsPinnedSearchOverlay: some View" in CHATS
    and "chatsPinnedSearchOverlay" in CHATS
    and "chatSearchPinned" in CHATS
    and "id: \"search\",\n                kind: .search" in CHATS
    and "chatsSearchBar: some View" in CHATS
    and ".frame(height: chatsSearchH)" in CHATS
    and ".offset(y: -6)" not in CHATS
    and "NativeScrollEdgeElementBridge(" not in CHATS
    and "showsNativeTopEdgeEffect" not in CHATS
    and "NativeTopBlurMask(" in CHATS
    and "chatTopHeader\n                        .background" in CHATS,
    "the compact search must sit below the large title while scrolling "
    "pins the expanded search below the non-deforming blur mask",
)
require(
    "NativeTopGlassMask(" in CONTACTS
    and "active: contactsTopScrolled > 0" in CONTACTS
    and "base: contactsCanvas" in CONTACTS
    and "messagesStyle: true" in CONTACTS
    and "baseFrosted: true" in CONTACTS
    and "matchesBaseSurface: !usesDarkContacts" in CONTACTS
    and "materialStrength: Double(\n"
        "                                    contactsTopScrolled\n"
        "                                )" in CONTACTS
    and "washStrength: Double(\n"
        "                                    contactsTopScrolled\n"
        "                                )" in CONTACTS
    and "max(0, (y - 2) / 44)" in CONTACTS
    and "raw * 24" in CONTACTS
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
    "contacts must use the shared dark Chrome frosted scroll mask with "
    "progressive scroll-driven blur and wash while keeping the native edge "
    "bridge and light surface unchanged",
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
    and ".toolbar(.hidden, for: .navigationBar)" in CHAT
    and "ChatImmersiveEdgeMask" not in CHAT
    and "ChatTopGlassBackdrop" not in CHAT,
    "the chat page must keep the transparent Messages header and input "
    "capsule without any top or bottom page mask",
)
require(
    "NativeTopBlurMask(\n"
    "                        active: selectMode\n"
    "                            || chatHeaderBlurProgress > 0.001,\n"
    "                        progress: selectMode\n"
    "                            ? 1\n"
    "                            : CGFloat(chatHeaderBlurProgress),\n"
    "                        sameBaseVeil: false\n"
    "                    )" in CHAT
    and "tintView.alpha = nextProgress" in NAV
    and "veilView.isHidden = !sameBaseVeil" in NAV,
    "the chat-detail status-bar safe area must never receive the solid "
    "same-base tint or veil layer used by the conversation list",
)

print("native-top-masks: passed")
