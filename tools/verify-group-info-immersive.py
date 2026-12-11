#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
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
    and "headCard\n                .padding(.horizontal, 16)" in GROUP
    and "memberCard" in GROUP
    and 'Text(Tr("群成员")' in GROUP,
    "group members must live in the first immersive hero before settings",
)
require(
    "RoundedRectangle(cornerRadius: 24, style: .continuous)" in GROUP
    and "private var headCard: some View" in GROUP
    and "size: 72" in GROUP
    and "radius: 22" in GROUP
    and ".font(pf(21, .semibold))" in GROUP
    and ".background(Color.clear)" in GROUP,
    "the hero must use one large identity surface without an inner member card",
)
require(
    "python3 tools/verify-group-info-immersive.py" in WORKFLOW,
    "the immersive group information regression must run in the iOS gate",
)

print("group-info-immersive: passed")
