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
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("immediate language verification failed: " + message)


require(
    "guard oldValue != code else { return }" in LANG
    and "objectWillChange.send()" in LANG
    and "var locale: Locale" in LANG,
    "language changes must publish after the new code is stored and expose a Locale",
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
    "python3 tools/verify-language-immediate.py" in WORKFLOW,
    "immediate language switching must stay in the iOS gate",
)

print("language-immediate: passed")
