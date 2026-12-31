#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Sources"
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def read(name: str) -> str:
    return (SOURCE / name).read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("system handfeel verification failed: " + message)


design = read("XDesign.swift")
chats = read("ChatsView.swift")
main = read("MainTab.swift")
chat = read("ChatDetailView.swift")
tab = read("NativeTabBar.swift")
discover = read("DiscoverView.swift")
moment_feed = read("NativeMomentFeed.swift")
nav_glass = read("NavGlass.swift")
native_menu = read("NavPlusCard.swift")
native_bubble = read("NativeChatBubbleCell.swift")
app = read("App.swift")
all_sources = "\n".join(
    path.read_text(encoding="utf-8")
    for path in SOURCE.rglob("*.swift")
)

require(
    "static let press = 0.075" in design
    and "static let release = 0.20" in design
    and "enum SystemHaptics" in design
    and "selectionGenerator.prepare()" in design
    and "impactOccurred(intensity:" in design,
    "press timing and prepared haptics must stay centralized",
)
require(
    "SystemHaptics.prepare()" in app
    and "static func success()" in design
    and "static func warning()" in design
    and "static func error()" in design
    and all_sources.count("UINotificationFeedbackGenerator") == 1,
    "notification haptics must be prepared once and consumed through the shared kernel",
)
require(
    "struct XPressFeedbackModifier: ViewModifier" in design
    and "@Environment(\\.accessibilityReduceMotion) private var reduceMotion" in design
    and ".scaleEffect(pressed && !reduceMotion ? scale : 1)" in design
    and ".interactiveSpring(" in design
    and ".easeOut(duration: 0.06)" in design
    and "response: 0.34" in design
    and "dampingFraction: 0.64" in design
    and ".offset(y: pressed && !reduceMotion ? 0.45 : 0)" in design,
    "all shared press feedback must use the same accessible press/release curve",
)
require(
    design.count(".xPressFeedback(") >= 1
    and chats.count(".xPressFeedback(") >= 3
    and chat.count(".xPressFeedback(") >= 3
    and main.count(".xPressFeedback(") >= 2
    and tab.count("SystemHaptics.selection()") >= 1
    and "private struct ChatChromeIconPressStyle: ButtonStyle" in chats
    and "override var isHighlighted: Bool" in native_menu
    and "usingSpringWithDamping: reduceMotion ? 0.88 : 0.45" in native_menu
    and "UIContextMenuInteraction(" in native_menu
    and "xingyan.nav.droplet-ripple" in native_menu,
    "core navigation, menus, composer and tabs must consume the shared feedback kernel",
)
require(
    "private func openRow(_ chat: Chat) {\n        SystemHaptics.selection()" in chats,
    "conversation rows must fire one low-latency selection haptic before navigation",
)
require(
    "let purple = UIColor(hex: 0xA98BFF)" in native_bubble
    and "iconView.layer.shadowColor = purple.cgColor" in native_bubble
    and "iconView.backgroundColor = purple.withAlphaComponent(0.14)" in native_bubble
    and "Color(hex: 0xA98BFF)" in chat
    and "playing ? playingAccent" in chat,
    "voice playback must expose a distinct purple speaker state",
)
require(
    "private final class MomentTimeCompassControl: UIControl" in discover
    and "private struct MomentTimeCompass: UIViewRepresentable" in discover
    and "override func beginTracking" in discover
    and "override func continueTracking" in discover
    and "override func endTracking" in discover
    and "onSelect?(marks[index])" in discover
    and "onSelect: selectMomentTime" in discover
    and "ScrollActiveGlassMask(" in discover
    and "onVisibleMomentChange" in moment_feed
    and "applyScrollRequest" in moment_feed
    and "if let momentID = mark.momentID" in discover
    and "await loadMomentTime(mark.id)" in discover
    and ".frame(height: solid ? MomentTimeCompass.height : 0)" in discover
    and "if !landscape {\n"
        "                ScrollActiveGlassMask(\n"
        "                    base: momentsBackground,\n"
        "                    active: solid\n"
        "                )" in discover
    and ".opacity(solid ? 1 : 0)" in discover
    and "if active && !reduceTransparency" not in nav_glass
    and ".opacity(active ? 1 : 0)" in nav_glass
    and "let releaseOffset = max(0, collapseOffset - 24)" in moment_feed
    and "collapsed = lastCollapsed\n                ? offset > releaseOffset\n                : offset > collapseOffset"
    in moment_feed,
    "the moments time compass must read native scroll position and share the dock mask",
)
require(
    "python3 tools/verify-system-handfeel.py" in WORKFLOW,
    "system handfeel regressions must run in the iOS build gate",
)

print("system-handfeel: passed")
