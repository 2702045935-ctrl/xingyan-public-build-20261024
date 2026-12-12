#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment compose verification failed: " + message)


require(
    'Text(Tr("取消"))' in VIEW
    and 'Text(uploading ? Tr("发动态中…") : Tr("发动态"))' in VIEW
    and 'NavBar(title: Tr("发表")' not in VIEW,
    "Moments publishing must use the compact WeChat cancel/publish header",
)
require(
    "? Color.black.opacity(0.88)" in VIEW
    and "? Color(hex: 0xFFD60A)" in VIEW
    and ".frame(minWidth: 76, minHeight: 34)" in VIEW
    and "Capsule(style: .continuous)" in VIEW,
    "the enabled Post Update button must use a high-visibility yellow capsule "
    "with readable dark text",
)
require(
    "private var composerSurface: Color" in VIEW
    and "Color.dyn(0xFFFFFF, 0x111111)" in VIEW
    and "private var composerRule: Color" in VIEW
    and "Color.dyn(0xE7E7E7, 0x2A2A2A)" in VIEW,
    "the composer must share one flat light/dark writing surface",
)
require(
    'Text(Tr("这一刻的想法…"))' in VIEW
    and "TextEditor(text: $draft)" in VIEW
    and ".frame(minHeight: 104)" in VIEW
    and ".scrollContentBackground(.hidden)" in VIEW,
    "the caption area must be the first-class edge-to-edge writing surface",
)
require(
    "let gap: CGFloat = 6" in VIEW
    and "repeating: GridItem(.fixed(side), spacing: gap), count: 3" in VIEW
    and 'Image(systemName: "plus")' in VIEW
    and "let side = (L.width - 32 - gap * 2) / 3" in VIEW,
    "selected media must use the compact WeChat three-column grid",
)
location = VIEW.index('composerRow(icon: "location"')
visibility = VIEW.index('composerRow(icon: "eye"', location)
remind = VIEW.index('composerRow(icon: "at"', visibility)
row_surfaces = VIEW[location:VIEW.index("private var visibilityName", visibility)]
require(
    location < visibility < remind
    and ".frame(height: 50)" in row_surfaces,
    "the existing composer row layout and order must stay unchanged",
)
require(
    "earthGlyph: true" in VIEW
    and "MiniLocationEarth()" in VIEW
    and "struct MiniLocationEarth: View" in (
        ROOT / "Sources" / "MiniLocationEarth.swift"
    ).read_text(encoding="utf-8")
    and "private struct MiniEarthContinents: Shape" in (
        ROOT / "Sources" / "MiniLocationEarth.swift"
    ).read_text(encoding="utf-8")
    and "private struct MiniEarthClouds: Shape" in (
        ROOT / "Sources" / "MiniLocationEarth.swift"
    ).read_text(encoding="utf-8"),
    "the location row must use a tiny real textured Earth with continents "
    "and cloud bands instead of a generic map pin",
)
require(
    "visibilityInlineOptions" in VIEW
    and "showVisibility.toggle()" in VIEW
    and 'visibilityOption(\n                "public"' in VIEW
    and 'visibilityOption(\n                "private"' in VIEW
    and 'visibilityOption(\n                "partial"' in VIEW
    and 'visibilityOption(\n                "exclude"' in VIEW
    and 'confirmationDialog(Tr("谁可以看")' not in VIEW
    and '? "checkmark.circle.fill" : "circle"' in VIEW,
    "visibility must expand in place under the current composer row "
    "instead of opening another page or dialog",
)
require(
    "ProgressView(value: publishProgress)" in VIEW
    and ".progressViewStyle(.linear)" in VIEW
    and 'Text("\\(Int(min(1, max(0, publishProgress)) * 100))%")' in VIEW,
    "publishing progress must stay visible without becoming a card",
)
require(
    ".fullScreenCover(isPresented: $posting)" in VIEW
    and ".scrollDismissesKeyboard(.interactively)" in VIEW
    and ".background(composerSurface.ignoresSafeArea())" in VIEW
    and "NativeGlassHeaderMaterial(forcedDark: scheme == .dark)" in VIEW
    and "composerSurface\n                        .opacity(scheme == .dark ? 0.76 : 0.84)"
    in VIEW,
    "the composer must use one immersive, keyboard-interactive canvas",
)
require(
    "python3 tools/verify-moment-compose-wechat.py" in WORKFLOW,
    "the WeChat Moments composer regression must run in the iOS gate",
)

print("moment-compose-wechat: passed")
