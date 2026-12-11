#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
LEGAL = (ROOT / "Sources" / "LegalDocumentsNative.swift").read_text(
    encoding="utf-8"
)
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
LOGIN = (ROOT / "Sources" / "HarmonyLoginView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("native legal verification failed: " + message)


require(
    LEGAL.count("NativeLegalSection(") >= 38
    and "十三、联系我们" in LEGAL
    and "星言未成年人个人信息保护规则" in LEGAL
    and "static func document(kind: Int)" in LEGAL,
    "all complete legal sections must be available natively",
)
require(
    "NativeLegalDocuments.document(kind: kind)" in APP
    and "document.sections" in APP
    and "terms://2" in APP
    and "terms://2" in LOGIN,
    "login and legal reader must expose all three complete legal documents",
)
require(
    "python3 tools/verify-legal-native.py" in WORKFLOW,
    "native legal completeness must run in the iOS gate",
)

print("legal-native: passed")
