#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VISUAL = (ROOT / "Sources" / "XingyanIdentityCard.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatMediaBubbles.swift").read_text(
    encoding="utf-8"
)
SHARE = (ROOT / "Sources" / "CardShareView.swift").read_text(
    encoding="utf-8"
)
PROFILE = (ROOT / "Sources" / "CardWechat.swift").read_text(
    encoding="utf-8"
)
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(
    encoding="utf-8"
)
NATIVE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(
    encoding="utf-8"
)
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(
    encoding="utf-8"
)
CHAT_DETAIL = (ROOT / "Sources" / "ChatDetailView.swift").read_text(
    encoding="utf-8"
)
QR = (ROOT / "Sources" / "MyQRNew.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("identity card system verification failed: " + message)


require(
    "enum XingyanIdentityVisual" in VISUAL
    and "static let width: CGFloat = ChatMessageSurface.cardWidth" in VISUAL
    and "static let radius: CGFloat = 20" in VISUAL
    and "static let innerRadius: CGFloat = 16" in VISUAL
    and "static let avatarSide: CGFloat = 64" in VISUAL
    and "static var primaryInk: Color { Color(uiColor: .label) }" in VISUAL
    and "static var secondaryInk: Color { Color(uiColor: .secondaryLabel) }"
    in VISUAL
    and "static var tertiaryInk: Color { Color(uiColor: .tertiaryLabel) }"
    in VISUAL
    and "static var hairline: Color { Color(uiColor: .separator) }" in VISUAL
    and "struct XingyanIdentityGlyph" in VISUAL
    and "struct XingyanIdentityCompactCard" in VISUAL
    and 'Text(Tr("星言身份"))' in VISUAL
    and 'var footer: String = Tr("查看名片")' in VISUAL
    and "Avatar(" in VISUAL
    and "circle: true" in VISUAL
    and "C.cardBg" in VISUAL
    and "RadialGradient" not in VISUAL
    and "struct MessageContactPortraitFrame" in VISUAL
    and "func messageContactPortraitFrame(" in VISUAL
    and "messageContactPortraitFrame(\n                    XingyanIdentityVisual.avatarSide\n                )"
    in VISUAL
    and ".strokeBorder(" in VISUAL
    and "var ambientGlow = false" in VISUAL,
    "identity cards must use one clean Apple contact-card component "
    "and one iMessage-grade portrait frame without decorative card gradients",
)
require(
    "private enum NativeUserCardMetrics" in NATIVE
    and "var isUserCard = false" in NATIVE
    and "var cardAvatarPath = \"\"" in NATIVE
    and "cardGlowLayer" not in NATIVE
    and "userCardGlowLayer" not in NATIVE
    and "NativeUserCardMetrics.avatarSide" in NATIVE
    and "NativeUserCardMetrics.height" in NATIVE
    and "loadImage(avatarPath)" in NATIVE
    and "let accent = UIColor.systemBlue" in NATIVE
    and "NativeUserCardMetrics.avatarSide / 2" in NATIVE
    and "imageView.layer.borderWidth = 0.9" in NATIVE
    and "iconView.layer.borderWidth = 0.9" in NATIVE
    and "UIColor.white.withAlphaComponent(0.26)"
    in NATIVE
    and "UIColor.white.withAlphaComponent(0.92)"
    in NATIVE
    and "cardFooter.backgroundColor = .clear" in NATIVE
    and "cardFooterSymbol.isHidden = true" in NATIVE
    and "NativeUserCardMetrics.radius" in NATIVE
    and "model.isUserCard = true" in CHAT_DETAIL
    and "model.cardAvatarPath = rawAvatar.isEmpty" in CHAT_DETAIL
    and '"avatar": user.avatarPath' in SHARE,
    "the actual sent message card must render the contact avatar, handle and "
    "footer on a clean card surface without ambient glow",
)
require(
    "final class NativeChatAvatarView: UIView" in ROW
    and "tileContainer.layer.borderWidth = 0" in ROW
    and "layer.shadowOpacity = 0" in ROW
    and "tileContainer.layer.allowsEdgeAntialiasing = true" in ROW
    and "$0.layer.minificationFilter = .trilinear" in ROW
    and "$0.layer.magnificationFilter = .trilinear" in ROW
    and "private let placeholderSurface = CAGradientLayer()" in ROW
    and "placeholderSurface.colors = dark" in ROW
    and "private func applyPhotoFinish(" in ROW
    and "imageView.layer.borderWidth = 0.4" in ROW
    and "imageView.layer.borderWidth = 0.32" in ROW
    and "private let monogramLabel = UILabel()" in ROW
    and "monogramLabel.adjustsFontSizeToFitWidth = true" in ROW
    and "baseFont.fontDescriptor.withDesign(.rounded)" in ROW
    and "private func placeholderColor(_ dark: Bool)" in ROW
    and "let placeholder = placeholderColor(dark)" in ROW
    and "let placeholderInk = dark" in ROW
    and "private func monogramText(" in ROW
    and "GroupMosaicGeometry.frames(" in ROW
    and "GroupMosaicGeometry.tileCornerRadius(" in ROW,
    "conversation avatars and group mosaics must use the iMessage circular "
    "photo surface with antialiased trilinear edges, a sub-pixel optical rim, "
    "tonal monogram surfaces and no sphere gloss or contact shadow",
)
require(
    "XingyanIdentityCompactCard(" in CHAT
    and "XingyanIdentityCompactCard(" in SHARE
    and "SharePreviewCard {\n                    XingyanIdentityCompactCard("
    not in SHARE
    and "ambientGlow: false" in CHAT
    and "var ambientGlow = false" in VISUAL
    and "private var avatarSize: CGFloat { 114 }" in PROFILE
    and "private var cardRadius: CGFloat { XDesign.Radius.sheet }" in PROFILE
    and "private var cardSurface" in PROFILE
    and "private var header" in PROFILE
    and "private var quickActions" in PROFILE
    and "private var detailsSection" in PROFILE
    and "private var socialSection" in PROFILE
    and "private var managementSection" in PROFILE
    and "private var momentsSection" in PROFILE
    and "private func quickAction(" in PROFILE
    and "private func sectionCard" in PROFILE
    and "private func infoRow(" in PROFILE
    and "messageContactPortraitFrame(avatarSize)" in PROFILE
    and "Color(uiColor: .systemBlue)" in PROFILE
    and "XDesignPressStyle" in PROFILE,
    "the detail identity surface must use the Apple contact hierarchy while "
    "chat and share cards keep the compact identity component",
)
require(
    "private var cleanIdentity" in QR
    and "private var cleanQRCard" in QR
    and "private var cleanActionList" in QR
    and "QRCanvas(" in QR
    and "OrbitIdentityMotif" not in QR
    and "RadialGradient" not in QR
    and "LinearGradient" not in QR,
    "My QR must use a quiet system-scale layout with the code as the "
    "single visual focus",
)
require(
    "PremiumGlassCard(radius: 18" not in CHAT
    and "PremiumGlassCard(radius: 20" not in SHARE
    and "RadialGradient" not in PROFILE
    and "ContactOrbitMotif" not in PROFILE
    and "legacyHeader" not in PROFILE,
    "the Apple identity detail page must stay free of legacy glow and orbit "
    "card geometry",
)
require(
    "private func identitySocialButton(" in PROFILE
    and "API.shared.statusLike(userId)" in PROFILE
    and "API.shared.feedFollow(" in PROFILE
    and "isFollowing" in PROFILE
    and "profileLikes" in PROFILE,
    "identity cards must expose real persisted like and follow actions",
)
require(
    ".frame(width: 154, height: 154)" in PROFILE
    and ".frame(width: 136, height: 136)" in PROFILE
    and 'Image(systemName: "at")' in PROFILE
    and "active ? activeTint : C.searchBg" in PROFILE
    and "in: Capsule()" in PROFILE
    and ".frame(height: 78)" in PROFILE
    and ".frame(width: 58, height: 58)" in PROFILE
    and "NativeMediaGlassSurface(\n"
        "                        shape: AnyShape(Circle()),\n"
        "                        interactive: true," in PROFILE
    and ".blur(radius: 18)" in PROFILE
    and "Color(hex: 0xD8F0FF)" in PROFILE,
    "the Xingyan identity detail page must use an iPhone Phone poster-style "
    "blurred portrait background, liquid glass avatar lens with dark "
    "underglow, neutral glass quick actions, capsule controls and editorial "
    "photo strip",
)
require(
    "private var pageBg: Color {\n"
        "        scheme == .dark\n"
        "            ? Color(hex: 0x000000)\n"
        "            : Color(uiColor: .systemGroupedBackground)" in PROFILE
    and "private var cardBg: Color {\n"
        "        scheme == .dark\n"
        "            ? Color(hex: 0x1C1C1E)\n"
        "            : Color(uiColor: .systemBackground)" in PROFILE
    and "NativeMediaGlassSurface(\n"
        "                        shape: AnyShape(Circle())," in PROFILE
    and "private var contactBackdrop: some View {" in PROFILE
    and "Avatar(\n                    path: avatarPath,\n"
        "                    size: 360," in PROFILE
    and ".blur(radius: 56)" in PROFILE
    and "Color(hex: 0x1C1C1E),\n"
        "                        Color.black.opacity(0.0)" in PROFILE
    and "Color.white.opacity(0.90)" in PROFILE
    and "RoundedRectangle(cornerRadius: cardRadius, style: .continuous)\n            .fill(cardBg)"
    in PROFILE
    and "title: Tr(isSelf ? \"个人名片\" : \"星言身份\")" in PROFILE
    and "if isSelf {" in PROFILE
    and "} else if isBot {" in PROFILE
    and "Text(name.isEmpty ? Tr(\"星言用户\") : name)" in PROFILE
    and ".nicknameStyle(.identity)" in PROFILE
    and ".font(systemTextFont(\n                    28,\n                    .bold,\n                    relativeTo: .title1\n                ))"
    not in PROFILE
    and ".font(systemTextFont(\n                    31,\n"
        "                    .semibold,\n"
        "                    relativeTo: .largeTitle\n"
        "                ))" in PROFILE
    and "private var momentsRow: some View" in PROFILE
    and "private var buttons: some View" in PROFILE,
    "self and contact identities must share the iMessage black/system-grouped "
    "background hierarchy, one real UIGlassEffect contact-avatar lens and "
    "adaptive native action set",
)
require(
    all(
        token in PROFILE
        for token in (
            "onAvatar()",
            "onMessage()",
            "onVoice()",
            "onVideo()",
            "onAICall()",
            "onMoments()",
            "onRemark()",
            "onPerm()",
            "onMore()",
            "onMenu()",
            "onApply()",
            "onAgree()",
        )
    ),
    "the redesigned self and contact pages must keep every real navigation, "
    "call, social, permission and verification action wired",
)
require(
    "var isFollowing: Bool?" in (ROOT / "Sources" / "API.swift").read_text(
        encoding="utf-8"
    )
    and "profileLikes" in (ROOT / "server" / "server.js").read_text(
        encoding="utf-8"
    ),
    "identity card actions must be backed by social state from the server",
)
require(
    "private var morePanel: some View" in CONTACTS
    and "private func contactMoreSection<Content: View>(" in CONTACTS
    and "private func contactMoreRow(" in CONTACTS
    and 'contactMoreSection(Tr("联系"))' in CONTACTS
    and 'contactMoreSection(Tr("朋友设置"))' in CONTACTS
    and 'contactMoreSection(Tr("安全与支持"))' in CONTACTS
    and 'contactMoreSection(Tr("危险操作"))' in CONTACTS
    and "sheetHeight" in CONTACTS
    and "private var contactMoreDangerInk: Color" in CONTACTS,
    "the Xingyan identity three-dot menu must open a grouped, scrollable "
    "system action sheet with identity header, clear sections and a distinct "
    "destructive treatment",
)
require(
    "python3 tools/verify-identity-card-system.py" in WORKFLOW,
    "identity card system must stay in the iOS build gate",
)

print("identity-card-system: passed")
