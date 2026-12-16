#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PANELS = (ROOT / "Sources" / "Panels.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("mention drawer verification failed: " + message)


require(
    "struct MentionDrawerSheet: View" in PANELS
    and "MentionPanel(" in PANELS
    and "ChatPanelNativeGlassMaterial()" in PANELS
    and "MentionDrawerPresentationModifier" in PANELS
    and ".presentationDetents([.fraction(0.52), .large])" in PANELS
    and ".presentationDragIndicator(.visible)" in PANELS
    and ".presentationBackground(Color.clear)" in PANELS
    and ".presentationBackgroundInteraction(" in PANELS
    and ".frame(maxWidth: .infinity, maxHeight: .infinity)" in PANELS,
    "mentions must be a draggable native drawer that preserves the original glass material",
)
require(
    "@State private var showMentionDrawer = false" in CHAT
    and "isPresented: $showMentionDrawer" in CHAT
    and "MentionDrawerSheet(" in CHAT
    and "showMentionDrawer = true" in CHAT
    and "showMentionDrawer = false" in CHAT
    and "panel = .mention" not in CHAT
    and "case .mention:" not in CHAT,
    "typing @ must open the native mention drawer instead of the inline composer panel",
)
require(
    "python3 tools/verify-mention-drawer.py" in WORKFLOW,
    "mention drawer regression must run in the iOS gate",
)

print("mention-drawer: passed")
