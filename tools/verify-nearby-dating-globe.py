#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "NearbyPageView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("nearby dating globe verification failed: " + message)


require(
    "private struct NearbyGlobeGrid: View" in VIEW
    and "let globeSide = min(338, max(286, L.width - 32))" in VIEW
    and ".frame(width: globeSide, height: globeSide)" in VIEW
    and ".clipShape(Circle())" in VIEW
    and "NearbyGlobeGrid()" in VIEW
    and "悬浮附近" in VIEW
    and ".drawingGroup(opaque: false, colorMode: .linear)" in VIEW
    and "let visible = Array(people.prefix(12))" in VIEW
    and "private func nearbyGlobePeopleLayer(" in VIEW
    and "nearbyGlobeStandee(" in VIEW
    and "private func nearbyGlobePoint(" in VIEW
    and "maxSide: 900" in VIEW
    and "maxSide: 600" in VIEW
    and ".blur(radius: 18)" not in VIEW,
    "the map must read as a floating globe instead of a flat rectangular panel",
)
require(
    "private func nearbyFeatureCard(" in VIEW
    and "private func nearbyMatchCard(" in VIEW
    and "private var featuredPeople: [NearbyPerson]" in VIEW
    and "let limit = min(8, displayedPeopleCount)" in VIEW
    and "TabView {" in VIEW
    and ".tabViewStyle(.page(indexDisplayMode: .never))" in VIEW
    and 'Text(Tr("左右轻扫，认识下一位"))' in VIEW
    and "RemoteImage(" in VIEW
    and "cardHeight = min(470, max(360, L.width * 1.20))" in VIEW
    and "frame(height: 218)" in VIEW
    and 'Text(Tr("为你推荐"))' in VIEW
    and 'Label(Tr("看资料")' in VIEW
    and 'Text(Tr("打个招呼"))' in VIEW,
    "nearby people must use dating-style portrait cards with a clear primary action",
)
require(
    'Text(Tr("心动盲盒"))' in VIEW
    and 'Text(Tr("随机认识一位真实附近的人"))' in VIEW
    and 'UIConfig.text("nearbyTitle", "遇见附近")' in VIEW,
    "the nearby entry must use the intentional meeting and surprise hierarchy",
)
require(
    "private enum NearbyInteractionEffect: Equatable" in VIEW
    and "private struct NearbyInteractionEffectOverlay: View" in VIEW
    and "playNearbyEffect(.rose)" in VIEW
    and "playNearbyEffect(.lightning)" in VIEW
    and "NearbyInteractionEffectOverlay(" in VIEW
    and "UIAccessibility.isReduceMotionEnabled" in VIEW,
    "nearby interactions must use one-shot rose and lightning effects "
    "only on the nearby page with reduced-motion fallback",
)
require(
    "python3 tools/verify-nearby-dating-globe.py" in WORKFLOW,
    "the nearby dating and globe regression must run in the iOS gate",
)

print("nearby-dating-globe: passed")
