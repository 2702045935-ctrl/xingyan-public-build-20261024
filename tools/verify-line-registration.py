#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("LINE registration verification failed: " + message)


require("Color(hex: 0x06C755)" in APP, "registration must use the LINE brand green")
require(
    "registrationModeTabs\n" in APP,
    "registration must render the supported account and phone tabs",
)
require(
    ".frame(width: 72, height: 72)" in APP,
    "the registration header must use the centered LINE-style brand lockup",
)
require(
    "RoundedRectangle(cornerRadius: 14, style: .continuous)" in APP,
    "LINE-style registration fields must use soft rounded cards",
)
require(
    "registrationRequestId = UUID().uuidString" in APP
    and "requestId: registrationRequestId" in APP
    and "requirePhoneCode: Bool = false" in API
    and "requirePhoneCode: false" in APP
    and 'phone: ""' in APP
    and 'smsCode: ""' in APP
    and "accountPhoneFields" not in APP
    and "requestId: String = UUID().uuidString" in API
    and '"requestId": requestId' in API,
    "account registration must be retry-safe and independent from SMS",
)

print("line-registration: passed")
