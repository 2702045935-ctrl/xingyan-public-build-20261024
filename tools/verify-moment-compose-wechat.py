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
    and "Color.dyn(0xE2E2E7, 0x2A2A2A)" in VIEW,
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
    and "repeating: GridItem(.flexible(), spacing: gap), count: 3" in VIEW
    and ".aspectRatio(1, contentMode: .fit)" in VIEW
    and 'Image(systemName: "plus")' in VIEW
    and 'Text(Tr("添加"))' in VIEW
    and "private var composerMediaSection" in VIEW,
    "selected media must use a responsive square WeChat three-column grid "
    "inside the polished media card",
)
composer_grid = VIEW[
    VIEW.index("private var composerGrid"):
    VIEW.index("private var nearbyComposerRow")
]
require(
    "LinearGradient(" not in composer_grid
    and ".shadow(" not in composer_grid
    and "strokeBorder" in composer_grid,
    "the media composer must stay restrained: flat thumbnails, one quiet "
    "hairline and no sweep, glow or floating shadow decoration",
)
settings = VIEW.index("private var composerSettingsGroup")
location = VIEW.index('icon: "location"', settings)
visibility = VIEW.index('icon: visibilitySymbol', location)
remind = VIEW.index('icon: "at"', visibility)
row_surfaces = VIEW[location:VIEW.index("private var visibilityName", visibility)]
require(
    location < visibility < remind
    and ".frame(height: 50)" in row_surfaces,
    "the existing composer row layout and order must stay unchanged",
)
require(
    "earthGlyph:" not in VIEW
    and "struct PlacePickerSheet: View" in VIEW
    and "TrueMapEarthOrb()" in VIEW
    and VIEW.index("TrueMapEarthOrb()") > VIEW.index("struct PlacePickerSheet: View")
    and "MKMapSnapshotter(options: options)" in (
        ROOT / "Sources" / "TrueMapEarthOrb.swift"
    ).read_text(encoding="utf-8")
    and "longitudeDelta: 355" in (
        ROOT / "Sources" / "TrueMapEarthOrb.swift"
    ).read_text(encoding="utf-8"),
    "the location row icon must stay native while the location page adds "
    "one real MapKit-backed world globe",
)
require(
    "visibilityInlineOptions" in VIEW
    and "showVisibility.toggle()" in VIEW
    and 'visibilityOption(\n                "public"' in VIEW
    and 'visibilityOption(\n                "private"' in VIEW
    and 'visibilityOption(\n                "partial"' in VIEW
    and 'visibilityOption(\n                "exclude"' in VIEW
    and 'confirmationDialog(Tr("谁可以看")' not in VIEW
    and '? "checkmark.circle.fill" : "circle"' in VIEW
    and "private var visibilitySymbol: String" in VIEW
    and 'return "eye.slash"' in VIEW,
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
    and "private var composerCanvas: Color" in VIEW
    and "Color.dyn(0xF4F4F7, 0x09090B)" in VIEW
    and ".background(composerCanvas.ignoresSafeArea())" in VIEW
    and "NativeGlassHeaderMaterial(forcedDark: scheme == .dark)" in VIEW
    and "composerSurface\n                    .opacity(scheme == .dark ? 0.76 : 0.84)"
    in VIEW
    and "private var publishSheetHeader" in VIEW
    and 'Text(Tr("生活圈"))' in VIEW
    and "private var publishErrorBanner" in VIEW
    and "private var publishProgressCard" in VIEW
    and "private var composerWritingCard" in VIEW
    and "private var composerAssistBar" in VIEW
    and "private var composerSettingsGroup" in VIEW
    and "private func composerRowBadge" in VIEW
    and "in: RoundedRectangle(cornerRadius: 16, style: .continuous)"
    in VIEW
    and "0x007AFF" not in VIEW[settings:VIEW.index("private var canPublish")]
    and "0xFF9500" not in VIEW[settings:VIEW.index("private var canPublish")]
    and "0x5856D6" not in VIEW[settings:VIEW.index("private var canPublish")]
    and "Color.primary.opacity(scheme == .dark ? 0.055 : 0.045)"
    in VIEW
    and ".frame(maxWidth: 620)" in VIEW,
    "the composer must use one immersive, keyboard-interactive canvas with "
    "a centered responsive column, inset writing/media/settings cards, "
    "quiet neutral row badges and fixed glass chrome",
)
require(
    "python3 tools/verify-moment-compose-wechat.py" in WORKFLOW,
    "the WeChat Moments composer regression must run in the iOS gate",
)

print("moment-compose-wechat: passed")
