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
    and "tint: UIColor(chatTopControlInk)" in VIEW
    and "showsGlassBackground: true" in VIEW
    and "pressHighlight: UIColor(hex: 0x5AC8FF)" in VIEW
    and ".navPlusOverlay($plusMenu" not in VIEW,
    "the chats top-right action must use the interactive native glass "
    "menu button with bright press feedback",
)
require(
    "struct NativeNavMenuButton: UIViewRepresentable" in NAV_PLUS
    and "final class NativeNavMenuControl: UIButton" in NAV_PLUS
    and "private final class NativeNavMenuViewController" in NAV_PLUS
    and "private final class NativeNavMenuRowButton: UIButton" in NAV_PLUS
    and "button.showsMenuAsPrimaryAction" not in NAV_PLUS
    and NAV_PLUS.count("UIMenu(") == 1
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
    and "scaleX: 0.955,\n                    y: 0.82" in NAV_PLUS
    and "var pressHighlight: UIColor? = nil" in NAV_PLUS
    and "private let pressHighlightView = UIView()" in NAV_PLUS
    and "private let pressHighlightGradient = CAGradientLayer()" in NAV_PLUS
    and "func setPressHighlight(_ color: UIColor?)" in NAV_PLUS
    and "private func pulsePressHighlight()" in NAV_PLUS
    and "CGAffineTransform(\n"
        "                    scaleX: 0.955,\n"
        "                    y: 0.82\n"
        "                ).translatedBy(x: 0, y: 0.9)" in NAV_PLUS
    and "private let pressRippleLayer = CAShapeLayer()" in NAV_PLUS
    and "withDuration: reduceMotion ? 0.16 : 0.44" in NAV_PLUS
    and "usingSpringWithDamping: reduceMotion ? 0.88 : 0.45" in NAV_PLUS
    and 'forKey: "xingyan.nav.droplet-ripple"' in NAV_PLUS
    and "struct NativeGlassHostingButton<Label: View>: UIViewRepresentable"
    in NAV_PLUS
    and "if #available(iOS 26.0, *) {\n"
        "            button.setPressHighlight(nil)\n"
        "            var configuration = UIButton.Configuration.glass()" in NAV_PLUS
    and "if #available(iOS 26.0, *), showsGlassBackground {\n"
        "            button.setPressHighlight(nil)\n"
        "            var configuration = UIButton.Configuration.glass()" in NAV_PLUS
    and "button.setGlassBackground(false)" in NAV_PLUS
    and "hostedContentView?.frame = bounds" in NAV_PLUS
    and "func contextMenuInteraction(" in NAV_PLUS
    and "configurationForMenuAtLocation location: CGPoint" in NAV_PLUS
    and "func setContextMenuActions(_ actions: [NativeNavMenuAction])"
    in NAV_PLUS
    and "cardView.transform = topTrailingTransform(\n"
        "            scale: 0.42,\n"
        "            offsetY: -10\n"
        "        )" in NAV_PLUS
    and "withDuration: 0.40" in NAV_PLUS
    and "usingSpringWithDamping: 0.72" in NAV_PLUS
    and "initialSpringVelocity: 0.38" in NAV_PLUS
    and "scale: 0.92" in NAV_PLUS
    and "private func topTrailingTransform(" in NAV_PLUS
    and "addSubview(iconView)" in NAV_PLUS
    and "addSubview(titleTextLabel)" in NAV_PLUS,
    "the conversation and contacts actions must use a compact vertical card "
    "with native glass, 44pt rows, safe-area placement, accessibility and "
    "Apple-style bright press feedback with bottom-adhered droplet squash, "
    "delayed specular recovery, low-damping release tension and one bounded "
    "surface ripple",
)
require(
    "static let iconInk = Color.dyn(0x3C3C43, 0xAEAEB2)" in VIEW
    and "static let utilityIconInk = Color.dyn(0x8E8E93, 0x8E8E93)" in VIEW
    and "Image(systemName: \"magnifyingglass\")\n                    .font(.system(size: 16, weight: .medium))" in VIEW,
    "chat chrome icons must use the restrained system-gray icon hierarchy",
)
require(
    'symbol: "square.and.pencil"' in VIEW
    and 'symbol: "line.3.horizontal"' not in VIEW,
    "the iOS 27 conversation page must use the native compose action",
)
require(
    "private struct ChatChromeIconPressStyle: ButtonStyle" in VIEW
    and "let droplet = pressed && !reduceMotion" in VIEW
    and "let response = droplet ? 0.13 : 0.44" in VIEW
    and "let damping = droplet ? 0.80 : 0.43" in VIEW
    and "x: droplet ? 0.955 : 1" in VIEW
    and "y: droplet ? 0.82 : 1" in VIEW
    and "anchor: .bottom" in VIEW
    and ".delay(droplet ? 0 : 0.035)" in VIEW,
    "the conversation avatar control must use the same bottom-adhered "
    "droplet squash, delayed glass specular recovery and under-damped "
    "liquid rebound while honoring Reduce Motion",
)

print("chat-menu-icon: passed")
