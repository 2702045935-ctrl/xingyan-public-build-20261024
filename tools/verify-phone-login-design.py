#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
LOGIN = (ROOT / "Sources" / "HarmonyLoginView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("phone login design verification failed: " + message)


phone = APP[
    APP.index("struct PhoneLoginView: View"):
    APP.index("private struct PhoneLoginPressStyle: ButtonStyle")
]
country = APP[
    APP.index("struct CountryPickerView: View"):
    APP.index("struct PhoneLoginView: View")
]

require(
    APP.count(".init(id:") >= 45
    and "var indexKey: String" in APP
    and 'Locale(identifier: "en_US")' in APP,
    "the country selector must carry a broad dialling-code catalog and "
    "stable alphabetical sections",
)
require(
    "ScrollViewReader { proxy in" in country
    and "private func indexRail(" in country
    and "proxy.scrollTo(letter, anchor: .top)" in country
    and "activeSection == letter" in country
    and "DragGesture(minimumDistance: 0, coordinateSpace: .local)" in country
    and "lastRailIndex = index" in country
    and ".frame(width: 34, height: rowHeight)" in country
    and ".contentShape(Rectangle())" in country
    and "? CheckmarkVisual.blue" in country
    and "? : C.subLabel" not in country,
    "the country picker must expose a blue-highlighted letter index",
)
require(
    "var onSwitchToPassword: (() -> Void)? = nil" in phone
    and "private var phoneHeader: some View" in phone
    and "private var phoneForm: some View" in phone
    and 'TextField(Tr("请输入手机号")' in phone
    and 'TextField(Tr("请输入验证码")' in phone
    and ".frame(height: 44)" in phone
    and "Capsule(style: .continuous)" in phone
    and "private func switchToPassword()" in phone
    and 'Text(Tr("账号密码登录"))' in phone,
    "the phone login page must follow the borderless form, 44pt action "
    "capsule and inline account/password switch design",
)
require(
    "PhoneLoginView {" in LOGIN
    and "inlinePassword = true" in LOGIN
    and "private struct PhoneLoginPressStyle: ButtonStyle" in APP
    and "scaleEffect(configuration.isPressed" not in APP[
        APP.index("private struct PhoneLoginPressStyle: ButtonStyle"):
    ],
    "phone login must switch in place and use non-squashing press feedback",
)
require(
    "python3 tools/verify-phone-login-design.py" in WORKFLOW,
    "phone-login design regression must run in the iOS gate",
)

print("phone-login-design: passed")
