#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NAV_PLUS = (ROOT / "Sources" / "NavPlusCard.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat menu icon verification failed: " + message)


require(
    "NativeNavMenuButton(" in VIEW
    and 'symbol: "square.and.pencil"' in VIEW
    and "tint: chatMenuGlyphTint" in VIEW
    and "showsGlassBackground: true" in VIEW
    and "pressHighlight: chatMenuPressHighlight" in VIEW
    and "glassTint: chatMenuGlassTint" in VIEW
    and "private var chatMenuGlyphTint: UIColor" in VIEW
    and "private var chatMenuGlassTint: UIColor?" in VIEW
    and "unreadTotal > 0" in VIEW
    and "UIColor(hex: 0x0A7CFF)" in VIEW
    and "nativeUnreadTotalBadge" in VIEW
    and "pressHighlight: UIColor(hex: 0x5AC8FF)" not in VIEW
    and ".navPlusOverlay($plusMenu" not in VIEW,
    "the chats top-right action must stay neutral when read and switch to "
    "a native tinted blue glass menu with a white glyph and unread-count "
    "badge when notifications are present",
)
require(
    "struct NativeNavMenuButton: UIViewRepresentable" in NAV_PLUS
    and "final class NativeNavMenuControl: UIButton" in NAV_PLUS
    and "private final class NativeNavMenuViewController" in NAV_PLUS
    and "private final class NativeNavMenuRowButton: UIButton" in NAV_PLUS
    and "if #available(iOS 26.0, *)" in NAV_PLUS
    and "button.usesNativeMenu = !items.isEmpty" in NAV_PLUS
    and "Self.nativeMenu(items)" in NAV_PLUS
    and "return UIMenu(children: actions)" in NAV_PLUS
    and "button.showsMenuAsPrimaryAction = !items.isEmpty" in NAV_PLUS
    and "button.menu = nil" in NAV_PLUS
    and "button.showsMenuAsPrimaryAction = false" in NAV_PLUS
    and "nativeSystemGlassEffect(" in NAV_PLUS
    and "interactive: true" in NAV_PLUS
    and "glassView.layer.cornerRadius" in NAV_PLUS
    and "sendSubviewToBack(glassView)" in NAV_PLUS
    and "bringSubviewToFront(glassView)" not in NAV_PLUS
    and "rowHeight = max(\n            44," in NAV_PLUS
    and "cardWidth = min(" in NAV_PLUS
    and "anchor.maxX" in NAV_PLUS
    and "weak var sourceView: UIView?" in NAV_PLUS
    and "view.safeAreaInsets" in NAV_PLUS
    and "view.accessibilityViewIsModal = true" in NAV_PLUS
    and "override func accessibilityPerformEscape() -> Bool" in NAV_PLUS
    and "UIAccessibility.isReduceMotionEnabled" in NAV_PLUS
    and "UIAccessibility.isReduceTransparencyEnabled" in NAV_PLUS
    and ".overFullScreen" in NAV_PLUS
    and "UIImage(systemName: symbol)" in NAV_PLUS
    and "private enum NativeNavMenuGlyph" in NAV_PLUS
    and "path.lineWidth = 1.8" in NAV_PLUS
    and "CGAffineTransform(scaleX: 0.96, y: 0.96)" in NAV_PLUS
    and "var pressHighlight: UIColor? = nil" in NAV_PLUS
    and "var glassTint: UIColor? = nil" in NAV_PLUS
    and "func setGlassAppearance(enabled: Bool, tint: UIColor?)" in NAV_PLUS
    and "tint: glassTintColor" in NAV_PLUS
    and "private let pressHighlightView = UIView()" in NAV_PLUS
    and "private let pressHighlightGradient = CAGradientLayer()" in NAV_PLUS
    and "func setPressHighlight(_ color: UIColor?)" in NAV_PLUS
    and "private func pulsePressHighlight()" in NAV_PLUS
    and "CGAffineTransform(scaleX: 0.90, y: 0.90)" in NAV_PLUS
    and "UIViewPropertyAnimator" in NAV_PLUS
    and "UISpringTimingParameters" in NAV_PLUS
    and "startAnimation(\n                afterDelay:" in NAV_PLUS
    and "private func menuOriginTransform() -> CGAffineTransform" in NAV_PLUS
    and "func setMenuPresentationActive(_ active: Bool)" in NAV_PLUS
    and "setSourceMenuPresentationActive(true)" in NAV_PLUS
    and "setSourceMenuPresentationActive(false)" in NAV_PLUS
    and "self.rows.forEach { row in" in NAV_PLUS
    and "Double(index) * 0.020" in NAV_PLUS
    and "addSubview(iconView)" in NAV_PLUS
    and "addSubview(titleTextLabel)" in NAV_PLUS,
    "iOS 26 and newer must open the real system UIMenu with native Apple "
    "presentation, while older systems retain the compact glass fallback "
    "with 44pt rows, safe-area placement, accessibility, anchored spring "
    "presentation, staggered entrance and source-button rebound",
)
require(
    "static let iconInk = Color.dyn(0x3C3C43, 0xAEAEB2)" in VIEW
    and "static let utilityIconInk = Color.dyn(0x8E8E93, 0x8E8E93)" in VIEW
    and 'Image(systemName: "magnifyingglass")' in VIEW
    and ".font(.system(size: 17, weight: .semibold))" in VIEW
    and "showSearch = true" in VIEW
    and "IOS27ConversationSearchControl" not in VIEW
    and "chatsSearchBar" not in VIEW,
    "chat chrome icons must use the restrained iOS 27 icon hierarchy, with "
    "conversation search consolidated into one 17pt semibold top control",
)
require(
    'symbol: "square.and.pencil"' in VIEW
    and 'symbol: "line.3.horizontal"' not in VIEW,
    "the iOS 27 conversation page must use the native compose action",
)

print("chat-menu-icon: passed")
