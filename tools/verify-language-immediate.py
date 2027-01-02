#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
LANG = (ROOT / "Sources" / "MorePages2.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
SETTINGS = (ROOT / "Sources" / "AppleSettingsView.swift").read_text(
    encoding="utf-8"
)
LANGUAGE = (ROOT / "Sources" / "PrivacyView.swift").read_text(
    encoding="utf-8"
)
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("immediate language verification failed: " + message)


require(
    "@Published private(set) var code: String" in LANG
    and 'static let supportedCodes = ["zh", "en", "ru", "ja"]' in LANG
    and "func setLanguage(_ next: String)" in LANG
    and "guard code != normalized else { return }" in LANG
    and "objectWillChange.send()" in LANG
    and "var locale: Locale" in LANG
    and ".id(Lang.code)" not in LANG,
    "language changes must publish one normalized post-assignment update "
    "without rebuilding the app tree",
)
require(
    "@ObservedObject private var lang = LangStore.shared" in APP
    and ".environment(\\.locale, lang.locale)" in APP
    and "@ObservedObject private var lang = LangStore.shared" in SETTINGS,
    "the app root and settings container must observe language immediately",
)
require(
    'Text(Tr("切换后立即生效，当前页面会直接更新。"))' in LANGUAGE
    and "已经打开的页面会在返回时刷新" not in LANGUAGE,
    "the language page must describe immediate in-place switching",
)
require(
    '("ja", "日本語", "Japanese")' in LANGUAGE
    and 'case "ja": return "ja-JP"' in (
        ROOT / "Sources" / "FileSpeech.swift"
    ).read_text(encoding="utf-8")
    and 'static var isJapanese: Bool' in LANG
    and (ROOT / "ja.lproj" / "InfoPlist.strings").is_file(),
    "Japanese must be selectable, persisted and wired to speech locale",
)
require(
    "python3 tools/verify-language-immediate.py" in WORKFLOW,
    "immediate language switching must stay in the iOS gate",
)
require(
    "enum AppTypography" in LANG
    and (
        'Lang.code == "en" || Lang.code == "ru" || Lang.code == "ja"'
        in LANG
    )
    and "guard !AppTypography.usesWesternSystemFace else { return nil }" in CORE
    and "if !AppFontPrefs.family.isEmpty" in CORE,
    "English, Russian and Japanese must use the native system face unless "
    "the user explicitly selected a custom family",
)
require(
    "L10nEnglishSupplement.dict" in (ROOT / "Sources" / "L10n.swift").read_text(
        encoding="utf-8"
    )
    and "private static var localizedFormatters" in CORE
    and "formatter(template: \"jm\", fallback: \"HH:mm\")" in CORE
    and "static func messageTimestamp(_ date: Date)" in CORE
    and "return TimeFmt.messageTimestamp(date)" in CHAT
    and "TimeFmt.monthAbbreviated(date)" in (
        ROOT / "Sources" / "DiscoverView.swift"
    ).read_text(encoding="utf-8"),
    "English and Russian copy and date/time layout must switch together "
    "without restarting the app",
)

print("language-immediate: passed")
