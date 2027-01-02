#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
SEARCH_VIEW = VIEW[
    VIEW.index("private var contactsSearchBar"):
    VIEW.index("private var funcStrip")
]
QUICK_VIEW = VIEW[
    VIEW.index("private func nativeQuickIcon"):
    VIEW.index("private func contactRow")
]
INDEX = (ROOT / "Sources" / "ContactIndex.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeStressContactList.swift").read_text(
    encoding="utf-8"
)
MENU = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
PHONE = (ROOT / "Sources" / "PhoneContactsView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("contacts WeChat verification failed: " + message)


require(
    "@Environment(\\.dynamicTypeSize) private var dynamicTypeSize" in VIEW
    and "contactsAccessibilityScale" in VIEW
    and "private var contactRowHeight: CGFloat" in VIEW
    and ".frame(height: contactRowHeight)" in VIEW
    and ".padding(.leading, L.safeLeft + 68)" in VIEW,
    "contact rows must use the adaptive 44pt avatar and compact iMessage 64pt rhythm",
)
require(
    "private func contactAvatar(_ user: User)" in VIEW
    and "Avatar(\n            path: path," in VIEW
    and "fallbackName: user.name" in VIEW
    and "private var monogram: String" in CORE
    and "return String(value.prefix(1)).uppercased()" in CORE,
    "contacts without artwork must use the shared Apple-style avatar monogram",
)
contact_row = VIEW[
    VIEW.index("private func contactRow(_ user: User)"):
    VIEW.index("private func contactAvatar(_ user: User)")
]
require(
    'Text("@" + username)' not in contact_row
    and "user.username" not in contact_row,
    "contact list rows must show the contact identity without a trailing "
    "@username secondary line",
)
require(
    "private var plusButton" in VIEW
    and "Text(C.tabText1)" in VIEW
    and "systemTextFont(\n"
        "                    30,\n"
        "                    .bold,\n"
        "                    relativeTo: .largeTitle\n"
        "                )" in VIEW
    and "NativeUltraThinFrostedSurface(" in VIEW,
    "contacts must use the latest Apple large title with a floating glass add control",
)
require(
    "tint: .white" in VIEW
    and "pressHighlight: .white" in VIEW
    and "glassTint: UIColor.dyn(0x0052D9, 0x0A62E8)" in VIEW
    and "showsGlassBackground: true" in VIEW,
    "the contacts add button must use an Apple deep-blue tinted interactive "
    "system glass circle with a white plus and white press flash",
)
require(
    "ZStack(alignment: .top)" in VIEW
    and "Color.clear\n                                    .frame(height: contactsHeaderHeight)" in VIEW
    and "contactsSearchBar\n"
        "                                    .padding(.leading, max(12, L.safeLeft + 12))\n"
        "                                    .padding(.trailing, max(12, L.safeRight + 12))" in VIEW
    and ".safeAreaInset(edge: .top, spacing: 0)" not in VIEW,
    "contacts search must participate in the native list so it scrolls into the mask",
)
require(
    SEARCH_VIEW.count("Capsule(style: .continuous)") >= 2
    and ".fill(contactsSearchFill)" in SEARCH_VIEW
    and "contactsSearchBorder" in SEARCH_VIEW
    and "Spacer(minLength: 0)" not in SEARCH_VIEW
    and ".shadow(" not in SEARCH_VIEW
    and ".overlay(alignment: .bottom)" not in SEARCH_VIEW,
    "contacts search must match the centered conversation search capsule",
)
require(
    "nativeQuickIcon(item, size: utilityIconSize)" in VIEW
    and "40 * min(1.18, contactsAccessibilityScale)" in VIEW
    and ".frame(height: utilityRowHeight)" in VIEW
    and ".padding(.leading, L.safeLeft + 69)" in VIEW,
    "contact utility rows must share the 40pt icon and 69pt text column",
)
require(
    ".background(contactsCanvas)" in VIEW
    and ".frame(height: sectionHeaderHeight)" in VIEW
    and ".overlay(alignment: .bottom) {\n                                            Rectangle()\n                                                .fill(contactsRule)" not in VIEW,
    "alphabet headers must stay close to the canvas without a heavy divider",
)
require(
    "private var usesDarkContacts: Bool" in VIEW
    and "AppCanvas.isDark(appearance: app.appearance, scheme: scheme)" in VIEW
    and "usesDarkContacts ? Color(hex: 0x101012) : C.chatsRowBg" in VIEW
    and "usesDarkContacts ? Color(hex: 0x101012) : Color(hex: 0xEEF0F4)" in VIEW
    and "usesDarkContacts ? C.label : Color(uiColor: .label)" in VIEW
    and "usesDarkContacts ? C.subLabel : Color(uiColor: .secondaryLabel)" in VIEW,
    "contacts must use the same dark row surface as conversations",
)
require(
    "NativeTopGlassMask(" in VIEW
    and "active: contactsTopScrolled > 0" in VIEW
    and "base: contactsCanvas" in VIEW
    and "messagesStyle: true" in VIEW
    and "baseFrosted: true" in VIEW
    and "matchesBaseSurface: !usesDarkContacts" in VIEW
    and "materialStrength: Double(\n"
        "                                    contactsTopScrolled\n"
        "                                )" in VIEW
    and "washStrength: Double(\n"
        "                                    contactsTopScrolled\n"
        "                                )" in VIEW
    and "let raw = min(\n"
        "                                            1,\n"
        "                                            max(0, (y - 2) / 44)\n"
        "                                        )" in VIEW
    and "raw * 24" in VIEW
    and ".rounded() / 24" in VIEW
    and "navScrolled" not in VIEW
    and "NativeTopScrollObserver(\n                                    onChange: { y in"
    in VIEW
    and "NativeTopScrollRegistry.shared.contacts = scroll" in VIEW,
    "the contacts header must use the shared frosted scroll mask with "
    "scroll-progress blur and wash strength fading in/out over the header "
    "canvas",
)
require(
    "AvatarSystemEdge" not in CORE
    and "AvatarEdgeFinish" not in CORE
    and "Color.dyn(0xD1D7DB, 0x3B4A54)" in CORE
    and "Color.dyn(0xFFFFFF, 0xAEBAC1)" in CORE
    and "if !circle, !group, level >= 4" in CORE
    and ".shadow(\n            color: size >= 56" not in CORE,
    "list avatars must use flat WhatsApp photo cropping and placeholder fills without decorative rims or shadows",
)
require(
    "private var funcStrip" in VIEW
    and "RoundedRectangle(cornerRadius: 16, style: .continuous)" not in VIEW,
    "utility contact entries must use dividers without a surrounding selection card",
)
require(
    '"newFriends", "tags", "groups", "chatOnly", "officialAccounts"' in VIEW
    and "(Tr(\"新的朋友\"), I.newFriends, Color(hex: 0x30D158), \"newFriends\")" in VIEW
    and "Color(hex: 0x7D7AFF)" in VIEW
    and "Color(hex: 0x32D583)" in VIEW
    and "Color(hex: 0x8E8E93)" in VIEW
    and "Color(hex: 0x0A84FF)" in VIEW
    and "0xFFB340" not in VIEW
    and "let gradient: LinearGradient" not in VIEW
    and "let fill: Color" in VIEW
    and "NativeMediaGlassSurface(" in QUICK_VIEW
    and "interactive: true" in QUICK_VIEW
    and "showsEdge: true" in QUICK_VIEW
    and "tint: fill" in QUICK_VIEW
    and ".fill(fill)" not in QUICK_VIEW
    and "Color.white.opacity(0.14)" not in QUICK_VIEW
    and "weight: .semibold" in QUICK_VIEW
    and "LinearGradient(" not in QUICK_VIEW
    and "RadialGradient(" not in QUICK_VIEW
    and ".shadow(" not in QUICK_VIEW,
    "all five contact utility icons must use their own semantic highlight "
    "color with the same native tinted Liquid Glass material as the add "
    "button, without simulated gradients or glow",
)
require(
    "usesDarkContacts ? Color(hex: 0x101012) : C.chatsRowBg" in VIEW
    and "usesDarkContacts ? Color(hex: 0x101012) : Color(hex: 0xEEF0F4)" in VIEW
    and "usesDarkContacts ? C.hairline.opacity(0.38) : Color.black.opacity(0.055)"
    in VIEW
    and ".tracking(0.35)" in VIEW
    and ".tracking(0.28)" in VIEW
    and "RoundedRectangle(cornerRadius: 18, style: .continuous)" in VIEW
    and ".minimumScaleFactor(0.94)" in VIEW
    and ".frame(width: 14, height: 14)" in VIEW,
    "contacts must use a refined native surface hierarchy and resilient name rhythm",
)
require(
    "enum ContactVisual" in VIEW
    and "static var accent: Color { AppSemanticColor.highlight }" in VIEW
    and "static var indexFill: Color { AppSemanticColor.highlight }" in VIEW
    and "accent ?? .systemBlue" in INDEX
    and "indexInk ?? .systemBlue" in INDEX
    and "ContactVisual.star" in VIEW,
    "contact index letters must use the native system blue accent",
)
require(
    'Text(Tr("搜索联系人"))' in SEARCH_VIEW
    and ".frame(height: searchHeight)" in SEARCH_VIEW
    and ".frame(maxWidth: .infinity)" in SEARCH_VIEW
    and "RoundedRectangle(cornerRadius: 8, style: .continuous)" not in SEARCH_VIEW,
    "contacts must use the centred WeChat search label without a heavy capsule",
)
require(
    'Tr("未找到相关联系人")' in VIEW
    and 'Tr("换个关键词试试")' in VIEW,
    "contact search must distinguish an empty result from a missing contact list",
)
require(
    "private final class NativeContactIndexControl: UIControl" in INDEX
    and "letters: Self.letters.filter(available.contains)" in INDEX
    and "override func beginTracking" in INDEX
    and "override func continueTracking" in INDEX
    and "override func endTracking" in INDEX
    and "override func cancelTracking" in INDEX
    and "UISelectionFeedbackGenerator" in INDEX
    and "nearestAvailableLetter(to: index)" in INDEX
    and "DragGesture" not in INDEX
    and "UIImpactFeedbackGenerator(style: .heavy)" not in INDEX,
    "contact index tracking must use native UIControl events with stable letter slots",
)
require(
    "indexInk ?? .systemBlue" in INDEX
    and "accent ?? .systemBlue" in INDEX
    and "activeBubble.backgroundColor = accent" in INDEX
    and "indexInk.withAlphaComponent(isAvailable ? 1 : 0.22)" in INDEX
    and "override func accessibilityIncrement" in INDEX
    and "override func accessibilityDecrement" in INDEX,
    "the native index rail must retain the restrained hierarchy and adjustable accessibility",
)
require(
    "UIConfig.num(\"ctIdxBold\", 1) > 0 ? .semibold : .regular" in INDEX
    and "? UIFont.Weight.semibold" in INDEX
    and "weight: isActive ? activeWeight : .regular" in INDEX
    and ".font(pfStyled(size: 12, weight: .regular))" in VIEW
    and ".font(pf(16, .regular))" in VIEW,
    "contacts typography must keep names and actions regular with semibold index headers",
)
require(
    "guard activeLetter != letter else { return }" in INDEX
    and INDEX.find("guard activeLetter != letter else { return }") < INDEX.find("onPick(letter)"),
    "index dragging must scroll only when the target letter actually changes",
)
require(
    "ContactAvatarPressStyle" in VIEW
    and "NativeNavMenuButton(" in VIEW
    and "navPlusOverlay" not in VIEW
    and "ContactSearchPressStyle" in VIEW
    and "buttonStyle(ContactSearchPressStyle())" in VIEW
    and "buttonStyle(MenuPressStyle())" in VIEW,
    "contact rows and controls must expose a restrained pressed state",
)
require(
    "@State private var activeContactLetter: String?" in VIEW
    and "activeContactLetter == section.letter" in VIEW
    and "? Color.white" in VIEW
    and ".fill(ContactVisual.indexFill)" in VIEW
    and ".frame(height: 24)" in VIEW
    and "showsSearch: false" in VIEW
    and "onStar: starUsers.isEmpty ? nil :" in VIEW
    and "indexActionButton(" in INDEX
    and "onStar" in INDEX
    and "onHighlight: { letter in\n                                     guard !ContactStressFixture.isActive else {" in VIEW
    and "activeContactLetter = letter" in VIEW,
    "the picked alphabet letter must turn its matching section pill solid "
    "and the native rail must keep the starred-contact shortcut without a "
    "second search glyph below the plus menu",
)
require(
    "withSystemAnimation(.easeOut(duration: 0.12))" not in VIEW
    and "jumpToContactSection(L, proxy: proxy)" in VIEW
    and "stressContactController.scroll(to: targetIndex)" in VIEW
    and "NativeStressContactList(" in VIEW
    and "collection.setContentOffset(" in NATIVE
    and "animated: animated" in NATIVE
    and "Int(section.count) * contactRowHeight" not in VIEW
    and "CGFloat(section.count) * contactRowHeight" not in VIEW,
    "virtual alphabet index jumps must use the native collection's fixed section metrics",
)
require(
    "case .accessibility1: return 1.10" in VIEW
    and "case .accessibility5: return 1.42" in VIEW
    and "64 * contactsAccessibilityScale" in VIEW
    and ".nicknameStyle(.contact)" in VIEW
    and "func nicknameStyle(_ role: NicknameRole)" in CORE,
    "contact names must follow the shared Apple nickname scale inside adaptive rows",
)
require(
    "opacity(configuration.isPressed ? 0.045 : 0)" in MENU
    and ".xPressFeedback(" in MENU
    and "scale: 0.993" in MENU
    and "opacity: 0.94" in MENU
    and "Color.gray.opacity(0.16)" not in MENU,
    "shared menu press feedback must be subtle and animated",
)
require(
    "private var phoneSearchBar" in PHONE
    and 'TextField(Tr("搜索姓名或号码"), text: $keyword)' in PHONE
    and ".frame(height: 40)" in PHONE
    and ".padding(.leading, 74)" in PHONE,
    "phone contacts must use a compact WhatsApp-style searchable list",
)
require(
    "private struct PhoneContactSection" in PHONE
    and "private var contactSections: [PhoneContactSection]" in PHONE
    and "ForEach(contactSections)" in PHONE
    and "private func phoneSectionHeader" in PHONE
    and "ContactIndexBar(" in PHONE
    and "jumpToPhoneSection(letter, proxy: proxy)" in PHONE
    and "private var phoneMatchingBar" in PHONE
    and "accent: UIColor(red: 0.145, green: 0.827, blue: 0.400, alpha: 1)" in PHONE,
    "phone contacts must follow WhatsApp's alphabet sections, native index rail "
    "and quiet matching state",
)
require(
    "private var phonePermissionCard" in PHONE
    and "private func phoneEmptyState" in PHONE
    and "private func phoneAvatarColor" in PHONE
    and 'Image(systemName: "person.crop.circle.badge.plus")' in PHONE,
    "phone contacts must keep native permission, empty and invite states",
)
require(
    "private var addFriendActions" in PROFILE
    and "private func addFriendSurface" in PROFILE
    and "private func scheduleSearch" in PROFILE
    and "showPhoneContacts" in PROFILE
    and "showShareInvite" in PROFILE
    and 'NavigationLink(value: "newFriends")' in PROFILE,
    "add-friend page must use WhatsApp-level search, actions and result states",
)
require(
    "private func cachedDirectChat() -> Chat?" in VIEW
    and "if let cached = cachedDirectChat()" in VIEW
    and "app.prepareChatForImmediatePresentation(cached)" in VIEW
    and "onOpenChat(cached)" in VIEW
    and "return app.chats.first { chat in" in VIEW
    and "(chat.type ?? \"direct\") == \"direct\"" in VIEW
    and "memberIds.contains(myId)" in VIEW
    and "memberIds.contains(u.id)" in VIEW,
    "the identity card Message action must open an already-cached direct "
    "conversation synchronously before falling back to network creation",
)

print("contacts-whatsapp: passed")
