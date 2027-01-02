#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE_FILES = {
    path.relative_to(ROOT).as_posix(): path.read_text(encoding="utf-8")
    for root in (ROOT / "Sources", ROOT / "Modules")
    for path in sorted(root.rglob("*.swift"))
}
SOURCES = "\n".join(SOURCE_FILES.values())
MUSIC = SOURCE_FILES["Modules/MusicFeature/MusicShare.swift"]
CHAT = SOURCE_FILES["Sources/ChatDetailView.swift"]
CHATS = SOURCE_FILES["Sources/ChatsView.swift"]
SEARCH = SOURCE_FILES["Sources/SearchPage.swift"]
HANDWRITING = SOURCE_FILES["Sources/MessageHandwriting.swift"]
NAV = SOURCE_FILES["Sources/NavGlass.swift"]
PANELS = SOURCE_FILES["Sources/Panels.swift"]
THEMES = SOURCE_FILES["Sources/ChatThemes.swift"]
NATIVE_BUBBLE = SOURCE_FILES["Sources/NativeChatBubbleCell.swift"]
COMPOSER = SOURCE_FILES["Sources/ChatComposerField.swift"]
PHOTO_EDITOR = SOURCE_FILES["Sources/PhotoEditor.swift"]
MUSIC_SUPPORT = SOURCE_FILES["Modules/MusicFeature/MusicFeatureSupport.swift"]
VIDEO_SUPPORT = SOURCE_FILES["Modules/VideoFeature/VideoFeatureSupport.swift"]
ASSISTANT_SUPPORT = SOURCE_FILES[
    "Modules/XingyanAssistantFeature/AssistantSupport.swift"
]
TAB = SOURCE_FILES["Sources/NativeTabBar.swift"]
ICONS = SOURCE_FILES["Sources/Icons.swift"]
MALL = SOURCE_FILES["Sources/MallNative.swift"]
DISCOVER = SOURCE_FILES["Sources/DiscoverView.swift"]
WORLD = SOURCE_FILES["Sources/StarWorldSystemView.swift"]
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("glass architecture verification failed: " + message)


require(
    ".glassEffect(" not in SOURCES,
    "SwiftUI convenience glass must not bypass the native glass kernel",
)
require(
    SOURCES.count("UIGlassEffect(") == 4
    and "if liquid, #available(iOS 26.0, *)" in NAV
    and "let glass = UIGlassEffect(style: clear ? .clear : .regular)" in NAV
    and "glass.isInteractive = interactive" in NAV
    and "glass.tintColor = tint" in NAV
    and "UIGlassEffect(" in MUSIC_SUPPORT
    and "UIGlassEffect(" in VIDEO_SUPPORT
    and "UIGlassEffect(" in ASSISTANT_SUPPORT
    and "struct XiaoxingGlassMaterial" in ASSISTANT_SUPPORT
    and "struct XiaoxingGlassSurface" in ASSISTANT_SUPPORT
    and "struct NativeMediaGlassMaterial" in NAV
    and "UIBlurEffect(style: dark" in NAV
    and "var clear = false" in NAV
    and "var liquid = true" in NAV
    and "struct NativeMediaGlassSurface" in NAV
    and "NativeMediaGlassSurface(" in CHAT
    and "NativeMediaGlassSurface(" in MUSIC,
    "system Liquid Glass must stay centralized inside the host, music, "
    "video or assistant native effect kernel, defaulting to UIGlassEffect "
    "on iOS 26 with UIBlurEffect fallback",
)
require(
    "liquid: true" in MALL
    and "liquid: true" in DISCOVER
    and "liquid: true" in CHAT
    and "liquid: true" in NATIVE_BUBBLE
    and "liquid: true" in PHOTO_EDITOR
    and "liquid: true" in WORLD
    and "chatsSearchBar" not in CHATS
    and "landscapeFloatingSearch" not in CHATS
    and CHATS.count("NativeMediaGlassSurface(") == 0
    and CHATS.count("liquid: true") == 0
    and CHATS.count("IOS27ConversationSearchControl(") == 0
    and "NativeUltraThinFrostedSurface(" in CHATS
    and SEARCH.count("NativeMediaGlassSurface(") == 2
    and SEARCH.count("liquid: true") == 1
    and HANDWRITING.count("NativeMediaGlassSurface(") == 3
    and HANDWRITING.count("liquid: true") == 3
    and "NativeMediaGlassSurface(\n"
        "                                        shape: AnyShape(\n"
        "                                            Capsule(\n"
        "                                                style: .continuous\n"
        "                                            )\n"
        "                                        )," in CHAT
    and "tint: chatUnreadJumpCount > 0" in CHAT
    and "liquid: true" in CHAT
    and SOURCES.count("liquid: true") == 12
    and "NativeUltraThinFrostedSurface(" in PANELS,
    "only the mall capsule, Moments publish, clear chat bubbles, the "
    "single chat-jump capsule, the iOS 27 Photos editor tray, the "
    "landscape World split handle and the vector handwriting replay chrome "
    "may opt into Liquid Glass; conversation search stays one restrained "
    "top wrapper icon and other chat chrome keeps its shared glass wrapper",
)
require(
    "struct NativeFrostedHeaderMaterial" in NAV
    and "UIBlurEffect(style: scheme == .dark" in NAV
    and "UIVisualEffectView" in NAV
    and "NativeTopGlassMask" in NAV
    and "NativeTopGlassMask" not in CHAT
    and "NativeScrollEdgeElementBridge" not in CHAT
    and "private var messagesChatHeader: some View" in CHAT
    and "ChatHeaderGlassGroup" not in CHAT,
    "chat chrome must use direct Messages controls while scroll pages retain "
    "the shared native frost",
)
require(
    "struct GlassBackground<S: Shape>: View" in ICONS
    and "NativeMediaGlassSurface(" in ICONS
    and "AnyShape(shape)" in ICONS
    and "private var fallbackGlass" not in ICONS
    and "private var suppressedDarkGlass" not in ICONS
    and "private var reducedTransparencySurface" not in ICONS
    and "AngularGradient(" not in ICONS,
    "legacy glass call sites must delegate to the one native material kernel "
    "instead of stacking simulated gradients and highlights",
)
require(
    "overrideUserInterfaceStyle = scheme == .dark ? .dark : .light"
    in NAV + CHAT,
    "native glass and frost must resolve explicit light and dark traits",
)
require(
    "NativeUltraThinFrostedSurface(" in PANELS
    and "interactive: interactive" in PANELS
    and "adaptiveLight: true" in PANELS
    and "NativeTopBlurMask(" in CHAT
    and "? 1\n                            : CGFloat(chatHeaderBlurProgress)" in CHAT
    and "Color.black.opacity(interactive ? 0.34 : 0.28)" in NAV
    and "NativeFrostedHeaderMaterial(chrome: prominent)" not in CHAT
    and "ChatHeaderGlassGroup" not in CHAT
    and "Color.black.opacity(0.32)" in CHAT
    and "Color.black.opacity(0.36)" in COMPOSER
    and "Color.black.opacity(0.30)" in COMPOSER,
    "chat composer, panels and header must keep restrained contrast on the "
    "shared native iOS 27 glass material without extra opaque tints",
)
require(
    "C.floatingSurface" in SOURCES
    and "C.controlSurface" in SOURCES
    and 'UIConfig.fixedDark("floatingSurface"' in SOURCES
    and 'UIConfig.fixedDark("controlSurface"' in SOURCES,
    "solid floating and control surfaces must remain available outside glass",
)
require(
    "struct NativeTabDockGlassSurface: View" in TAB
    and ".fill(.ultraThinMaterial)" in TAB
    and "NativeTabDockGlassSurface(surface: surface)" in TAB
    and "TabGlassBackdrop" not in TAB,
    "the bottom dock must use one shared native material source",
)
require(
    "python3 tools/verify-no-glass.py" in WORKFLOW,
    "the glass architecture regression must run in the iOS gate",
)

print("glass-architecture: passed")
