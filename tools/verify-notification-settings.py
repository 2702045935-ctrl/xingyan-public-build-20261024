#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PRIVACY = (ROOT / "Sources" / "PrivacyView.swift").read_text(encoding="utf-8")
START = PRIVACY.index("struct NotifyView: View")
END = PRIVACY.index("private func row(", START)
VIEW = PRIVACY[START:END]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("notification settings verification failed: " + message)


require(
    "List {" in VIEW
    and ".listStyle(.insetGrouped)" in VIEW
    and '.navigationTitle(Tr("通知"))' in VIEW
    and ".navigationBarTitleDisplayMode(.large)" in VIEW
    and "NavBar(" not in VIEW,
    "Notifications must use native grouped settings navigation",
)
require(
    'Text(Tr("系统"))' in VIEW
    and 'Text(Tr("通知权限"))' in VIEW
    and "UIApplication.openSettingsURLString" in VIEW
    and 'Text(Tr("提醒方式"))' in VIEW
    and 'row(Tr("接收新消息通知"), $n.on, "on")' in VIEW
    and 'row(Tr("声音"), $n.sound, "sound")' in VIEW
    and 'row(Tr("触感"), $n.vibrate, "vibrate")' in VIEW
    and 'row(Tr("显示消息预览"), $n.showDetail, "showDetail")' in VIEW,
    "the page must expose the complete Apple-style notification hierarchy",
)
require(
    'Text(Tr("专注"))' in VIEW
    and 'Toggle(Tr("免打扰"), isOn: $muteOn)' in VIEW
    and "DatePicker(Tr(\"开始\")" in VIEW
    and "DatePicker(Tr(\"结束\")" in VIEW
    and VIEW.count("displayedComponents: .hourAndMinute") == 2,
    "focus mode must offer a native schedule with compact date pickers",
)

print("notification-settings: passed")
