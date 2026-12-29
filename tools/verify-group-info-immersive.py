#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
TOOLS = (ROOT / "Sources" / "GroupToolsView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group info immersive verification failed: " + message)


require(
    'id: "hero"' in GROUP
    and GROUP.index('id: "hero"') < GROUP.index('id: "settings-title"')
    and "private var groupImmersiveHero: some View" in GROUP
    and "headCard\n                .padding(.horizontal, ChatInfoLayout.contentInset)" in GROUP
    and "memberCard" in GROUP
    and 'Text(Tr("群成员")' in GROUP,
    "group members must live in the first immersive hero before settings",
)
require(
    "ChatInfoLayout.cardRadius" in GROUP
    and "private var headCard: some View" in GROUP
    and "ChatInfoLayout.heroAvatarSize" in GROUP
    and "ChatInfoLayout.heroAvatarRadius" in GROUP
    and "systemTextFont(" in GROUP
    and "relativeTo: .title3" in GROUP
    and ".background(Color.clear)" in GROUP,
    "the hero must use the shared system card and avatar geometry without "
    "an inner member card",
)
require(
    "python3 tools/verify-group-info-immersive.py" in WORKFLOW,
    "the immersive group information regression must run in the iOS gate",
)
require(
    "private var groupToolsGrid" in GROUP
    and "ForEach(GroupToolKind.allCases)" in GROUP
    and "activeGroupTool = tool" in GROUP
    and "GroupToolScreen(" in GROUP
    and "enum GroupToolKind: String, CaseIterable" in TOOLS,
    "group info must expose the complete native group-tool grid and route "
    "every tool through the shared screen",
)
require(
    TOOLS.count("case ") >= 8
    and "case loading" in TOOLS
    and "case ready" in TOOLS
    and "case submitting(String)" in TOOLS
    and "case failed(String)" in TOOLS
    and "guard case .ready = phase else" in TOOLS
    and "try await API.shared.send" in TOOLS
    and "try persist(next)" in TOOLS
    and "state = next" in TOOLS
    and "processedEvents" in TOOLS,
    "group tools must use one guarded state machine, persist only after a "
    "successful send, and process group wire events idempotently",
)
require(
    "PhotosUI.PhotosPicker(" in TOOLS
    and "SwiftUI.PhotosPicker(" not in TOOLS,
    "the group album must use the PhotosUI picker rather than the app's "
    "custom PhotosPicker wrapper",
)

print("group-info-immersive: passed")
