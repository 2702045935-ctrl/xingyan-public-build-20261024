#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SETTINGS = (ROOT / "Sources" / "AppleSettingsView.swift").read_text(encoding="utf-8")
SETTINGS_MORE = (ROOT / "Sources" / "SettingsWeChat.swift").read_text(
    encoding="utf-8"
)
SUPPORT = (ROOT / "Sources" / "SupportView.swift").read_text(encoding="utf-8")
FEEDBACK = (ROOT / "Sources" / "FeedbackView.swift").read_text(encoding="utf-8")
TEEN = (ROOT / "Sources" / "TeenCare.swift").read_text(encoding="utf-8")
FONT = (ROOT / "Sources" / "FontSettings.swift").read_text(encoding="utf-8")
WALLPAPER = (ROOT / "Sources" / "ChatBackgroundSheet.swift").read_text(encoding="utf-8")
SHARE = (ROOT / "Sources" / "ShareSheet.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "ProfileEditNew.swift").read_text(encoding="utf-8")
NOTES = (ROOT / "Sources" / "FavoriteNote.swift").read_text(encoding="utf-8")
MISC = (ROOT / "Sources" / "MiscPages.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)
SETTINGS_GLYPH = SETTINGS.split(
    "private struct SettingsGlyph", 1
)[1].split("private struct SettingsSectionHeader", 1)[0]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("system settings verification failed: " + message)


require(
    'Tr("帮助与反馈")' in SETTINGS
    and "SettingsIconRow(" in SETTINGS
    and 'settingsRow(Tr("帮助与客服")' not in SETTINGS,
    "settings must expose one unified Help & Feedback destination",
)
require(
    "struct SettingsProfileSection" in SETTINGS
    and "struct SettingsMomentsToggle" in SETTINGS
    and "struct SettingsAdminSection" in SETTINGS
    and "struct SettingsAccountFooter" in SETTINGS
    and "SettingsProfileSection()" in SETTINGS
    and "SettingsMomentsToggle()" in SETTINGS
    and "SettingsAdminSection()" in SETTINGS
    and "SettingsAccountFooter()" in SETTINGS
    and "List {" in SETTINGS
    and "listStyle(.insetGrouped)" in SETTINGS,
    "the settings root must stay static while account rows refresh in isolation",
)
require(
    "private enum SettingsVisual" in SETTINGS
    and "private struct SettingsGlyph" in SETTINGS
    and "let tint: Color" in SETTINGS
    and ".fill(tint)" in SETTINGS
    and "XDesign.Radius.row" in SETTINGS
    and ".stroke(Color.white.opacity(0.14), lineWidth: 0.5)" in SETTINGS
    and "LinearGradient(" not in SETTINGS_GLYPH
    and ".shadow(" not in SETTINGS_GLYPH
    and "private struct SettingsSectionHeader" in SETTINGS
    and ".textCase(nil)" in SETTINGS,
    "settings must use one restrained flat semantic-icon and section-header "
    "language without colorful glow or gradients",
)
require(
    "static let lightCanvas = Color(hex: 0xF7F6F1)" in SETTINGS
    and "scheme == .dark ? Color(hex: 0x151517) : SettingsVisual.lightCanvas"
    in SETTINGS
    and ".toolbarBackground(settingsCanvas, for: .navigationBar)" in SETTINGS
    and ".toolbarBackground(.visible, for: .navigationBar)" in SETTINGS
    and ".environment(\\.defaultMinListRowHeight, XDesign.Hit.minimum)"
    in SETTINGS
    and "content.listSectionSpacing(12)" in SETTINGS
    and ".scrollContentBackground(.hidden)" in SETTINGS
    and ".background(settingsCanvas.ignoresSafeArea())" in SETTINGS
    and ".safeAreaInset(edge: .bottom, spacing: 0)" in SETTINGS
    and "Color.clear.frame(height: 14)" in SETTINGS
    and ".navigationBarTitleDisplayMode(.large)" in SETTINGS,
    "settings must keep the native large-title inset-grouped canvas, the "
    "brand jade-ivory top canvas without changing row surfaces, compact Apple "
    "row rhythm and bottom safe-area breathing room",
)
require(
    "private var settingsSearchBar: some View" in SETTINGS
    and "NativeMediaGlassSurface(" in SETTINGS
    and "@FocusState private var searchFocused: Bool" in SETTINGS
    and "private var searchMatches: [SettingsSearchEntry]" in SETTINGS
    and ".scrollDismissesKeyboard(.interactively)" in SETTINGS
    and ".alignmentGuide(.listRowSeparatorLeading)" in SETTINGS,
    "settings must keep an in-content native glass search surface, immediate "
    "filtered results and optical row-separator alignment",
)
require(
    "size: 56" in SETTINGS
    and 'Text("XINGYAN ID")' in SETTINGS
    and "MemberBadge(" in SETTINGS
    and "showsDisclosure: true" in SETTINGS
    and "MenuPressStyle()" in SETTINGS
    and "UIImpactFeedbackGenerator(style: .light).impactOccurred()" in SETTINGS,
    "the account identity card must keep the native press feedback, branded "
    "identity line and precise disclosure affordance",
)
require(
    "Toggle(isOn: Binding(" in SETTINGS
    and ".tint(C.green)" in SETTINGS
    and "UISelectionFeedbackGenerator().selectionChanged()" in SETTINGS,
    "moments must keep the native jelly switch and selection feedback",
)
require(
    "ScrollView {" not in SETTINGS
    and "UIVisualEffectView" not in SETTINGS
    and ".background(.regularMaterial" not in SETTINGS,
    "settings must stay on the real native list instead of a custom scroll "
    "stack or imitation material",
)
for destination in (
    "ProfileEditView()",
    "MyQRView()",
    "AccountSecurityView()",
    "SecurityAcademyView()",
    "AppearanceView()",
    "FontSettingsView()",
    "LanguageView()",
    "NotifyView()",
    "PrivacyView()",
    "SelfPermView()",
    "TeenModeView()",
    "CareModeView()",
    "ChatBackgroundSheet()",
    "VoiceChangerView()",
    "CallSettingsView()",
    "StorageView()",
    "ChatHistoryView()",
    "SupportView()",
    "DiagView()",
    "AboutView()",
    "SwitchAccountView()",
):
    require(
        destination in SETTINGS,
        "settings redesign must not drop destination " + destination,
    )
require(
    "struct MoreSettingsView" in SETTINGS_MORE
    and "List {" in SETTINGS_MORE.split("struct MoreSettingsView", 1)[1]
    and "ScrollView {" not in SETTINGS_MORE.split("struct MoreSettingsView", 1)[1]
    and ".listStyle(.insetGrouped)" in SETTINGS_MORE
    and ".background(C.meCardBg)" not in SETTINGS_MORE.split(
        "struct SettingRowLabel", 1
    )[1].split("struct SelfPermView", 1)[0],
    "secondary settings must use native grouped rows instead of eager custom stacks",
)
require(
    'Section(Tr("反馈与建议"))' in SUPPORT
    and "FeedbackView()" in SUPPORT
    and "FeedbackHistoryView()" in SUPPORT
    and ".listStyle(.insetGrouped)" in SUPPORT
    and ".searchable(" in SUPPORT,
    "Help & Feedback must combine search, support, feedback and history",
)
require(
    "Form {" in FEEDBACK
    and "Picker(Tr(\"问题类型\")" in FEEDBACK
    and "TextEditor(text: $content)" in FEEDBACK
    and "ScrollView(.horizontal" in FEEDBACK
    and "private var successList: some View" in FEEDBACK
    and "List {" in FEEDBACK
    and "CardGlassBox" not in FEEDBACK,
    "feedback must use native form, picker, editor, attachment and success states",
)
require(
    "Form {" in TEEN
    and "private func teenFeatureIcon" in TEEN
    and "HStack(alignment: .top, spacing: 14)" in TEEN
    and ".navigationTitle(Tr(\"未成年人模式\"))" in TEEN
    and "private var guardianSheet: some View {\n        NavigationStack" in TEEN
    and "CardGlassBox" not in TEEN,
    "teen mode must use native Screen Time-style grouped settings",
)
require(
    "Text(\"Aa\")" in FONT
    and "Slider(" in FONT
    and ".pickerStyle(.segmented)" in FONT
    and "Color.accentColor" in FONT
    and "List {" in FONT,
    "font settings must use the system text-size preview and controls",
)
require(
    "private var standardBody: some View {\n        Form {" in WALLPAPER
    and "backgroundPreview" in WALLPAPER
    and "wallpaperSwatch(item)" in WALLPAPER
    and "originalImage: composingSource" in WALLPAPER
    and "onPreviewPick: beginComposingPreview" in WALLPAPER,
    "chat wallpaper must use native preview, gallery and crop flow",
)
require(
    "ShareTopBar(" in SHARE
    and "ShareSectionHeader(" in SHARE
    and "ShareActionRow(" in SHARE
    and "LazyVGrid(" not in SHARE
    and "ShareSheetTheme" in SHARE
    and "ShareSheetTheme.chrome" in SHARE
    and "struct SystemShareSheet" in SHARE
    and "UIActivityViewController(activityItems: items" in SHARE,
    "share must use the quiet create-group row hierarchy with the native "
    "activity fallback",
)
require(
    "List {" in PROFILE
    and ".listStyle(.insetGrouped)" in PROFILE
    and ".scrollDismissesKeyboard(.interactively)" in PROFILE
    and "private var profileIdentityHeader: some View" in PROFILE
    and "@FocusState private var focusedInput: InputField?" in PROFILE,
    "profile editing must use a system grouped form, identity header and native focus flow",
)
require(
    'Button {\n            openFavorite(item)' in MISC
    and ".buttonStyle(.plain)" in MISC
    and "LazyVStack(alignment: .leading, spacing: 14)" in NOTES
    and ".font(.largeTitle.bold())" in NOTES
    and ".font(.body)" in NOTES
    and ".background(C.navBg)" in NOTES,
    "notes must use opaque row feedback, semantic typography and lazy detail layout",
)
require(
    "python3 tools/verify-system-settings-pages.py" in WORKFLOW,
    "system settings regression must run in the iOS gate",
)

print("system-settings-pages: passed")
