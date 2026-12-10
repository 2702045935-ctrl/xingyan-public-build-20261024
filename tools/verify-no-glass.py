#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE_FILES = {
    path.name: path.read_text(encoding="utf-8")
    for path in sorted((ROOT / "Sources").glob("*.swift"))
}
SOURCES = "\n".join(SOURCE_FILES.values())
SOURCES_OUTSIDE_MUSIC = "\n".join(
    text for name, text in SOURCE_FILES.items() if name != "MusicShare.swift"
)
MUSIC = SOURCE_FILES["MusicShare.swift"]
CHAT_DETAIL = SOURCE_FILES["ChatDetailView.swift"]
FLOATING_PIP = SOURCE_FILES["FloatingChatPiP.swift"]
LOGIN = SOURCE_FILES["HarmonyLoginView.swift"]
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("no-glass verification failed: " + message)


for token in (
    ".thinMaterial",
    ".glassEffect(",
):
    require(token not in SOURCES_OUTSIDE_MUSIC,
            "glass API remains outside the approved music player: " + token)

require(
    CHAT_DETAIL.count(".ultraThinMaterial") == 3
    and FLOATING_PIP.count(".ultraThinMaterial") == 1
    and LOGIN.count(".regularMaterial") == 1
    and all(
        text.count(".regularMaterial") == 0
        for name, text in SOURCE_FILES.items()
        if name not in {"HarmonyLoginView.swift"}
    ),
    "chat, floating chat and login may use only their frozen system material surfaces",
)

require(
    MUSIC.count(".ultraThinMaterial") == 4
    and ".thinMaterial" not in MUSIC.replace(".ultraThinMaterial", "")
    and ".regularMaterial" not in MUSIC
    and ".glassEffect(" not in MUSIC,
    "the music player may use only the approved glass lyric/presence surfaces",
)

NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
frosted = NAV.split("struct NativeFrostedHeaderMaterial", 1)[1].split(
    "#endif", 1
)[0]
require(
    "UIBlurEffect(style: scheme == .dark" in frosted
    and "UIVisualEffectView" in frosted
    and "UIBlurEffect" not in frosted.replace(
        "UIBlurEffect(style: scheme == .dark", ""
    ),
    "native system material is allowed only for the scroll-edge mask",
)
require(
    SOURCES.count("UIGlassEffect(") == 1
    and "struct NativeMediaGlassMaterial" in NAV
    and "UIGlassEffect(style: clear ? .clear : .regular)" in NAV
    and "var clear = false" in NAV
    and "struct NativeMediaGlassSurface" in NAV
    and "NativeMediaGlassSurface(" in CHAT,
    "approved native glass must stay centralized in the reusable system surface",
)
require(
    "private struct NativeChatFrostedEdgeMaterial" not in CHAT
    and "NativeTopGlassMask" not in CHAT
    and "NativeScrollEdgeElementBridge" not in CHAT
    and "NativeFrostedHeaderMaterial()" in NAV
    and "glass.isInteractive = interactive" in NAV,
    "chat must have no page mask while other pages keep the shared native frost",
)
require(
    (NAV + CHAT).count(
        "overrideUserInterfaceStyle = scheme == .dark ? .dark : .light"
    ) >= 2,
    "native glass and frost must explicitly resolve different light and dark traits",
)

require(
    "C.floatingSurface" in SOURCES
    and "C.controlSurface" in SOURCES
    and "UIConfig.fixedDark(\"floatingSurface\"" in SOURCES
    and "UIConfig.fixedDark(\"controlSurface\"" in SOURCES,
    "solid floating and control surfaces must remain outside the system dock mask",
)
TAB = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")
require(
    "appearance.configureWithDefaultBackground()" in TAB
    and "appearance.backgroundEffect = UIBlurEffect(" in TAB
    and "style: .systemChromeMaterial" in TAB
    and "withAlphaComponent(0.88)" in TAB
    and "bar.isOpaque = false" in TAB
    and "bar.isTranslucent = true" in TAB
    and "bar.backgroundColor = .clear" in TAB
    and "appearance.configureWithOpaqueBackground()" not in TAB
    and "FloatingNativeTabBar" not in TAB,
    "the dock must use the native system mask without an extra opaque layer",
)
require(
    "python3 tools/verify-no-glass.py" in WORKFLOW,
    "the no-glass regression must run in the iOS gate",
)

print("no-glass: passed")
