#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
NAV = (ROOT / "Sources" / "NavGlass.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat glass performance verification failed: " + message)


require(
    "func makeCoordinator() -> Coordinator" in NAV
    and "context.coordinator.needsUpdate(" in NAV
    and "if context.coordinator.needsUpdate(" in NAV
    and "view.effect = effect" in NAV
    and "UIVisualEffectView(effect: nil)" in NAV,
    "native glass must rebuild only when its traits actually change",
)
require(
    "private var messagesChatHeader: some View" in CHAT
    and "ChatHeaderGlassGroup" not in CHAT
    and "NativeFrostedHeaderMaterial(chrome: prominent)" not in CHAT
    and "struct NativeUltraThinFrostedSurface" in NAV
    and "} else if #available(iOS 26.0, *) {" in NAV
    and "NativeMediaGlassMaterial(\n"
        "                    interactive: interactive,\n"
        "                    clear: true,\n"
        "                    tint: nil\n"
        "                )" in NAV
    and "NativeTopBlurMask(" in CHAT
    and "? 1\n                            : CGFloat(chatHeaderBlurProgress)" in CHAT
    and PANELS.count("NativeUltraThinFrostedSurface(") >= 3
    and "interactive: interactive" in PANELS
    and "adaptiveLight: true" in PANELS
    and "ChatPanelNativeGlassMaterial" in PANELS
    and "ChatEmojiPanelMaterial" in PANELS
    and "ChatPlusPanelMaterial" in PANELS,
    "the header and secondary panels may use clear glass, while the light "
    "composer selects adaptive regular glass through the same zero-rebuild "
    "native material coordinator without adding a thick fallback layer",
)
require(
    "python3 tools/verify-chat-glass-performance.py" in WORKFLOW,
    "chat glass performance regression must run in the iOS gate",
)

print("chat-glass-performance: passed")
