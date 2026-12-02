#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "Sources" / "LoginDevicesView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("login-device settings verification failed: " + message)


require(
    "NavBar(" not in SOURCE
    and ".navigationTitle(Tr(\"登录设备管理\"))" in SOURCE
    and ".navigationBarTitleDisplayMode(.inline)" in SOURCE
    and ".listStyle(.insetGrouped)" in SOURCE
    and ".toolbar(.hidden, for: .navigationBar)" not in SOURCE,
    "login devices must use native navigation and a grouped system list",
)
require(
    'Text(Tr("当前设备"))' in SOURCE
    and 'Text(Tr("最近登录"))' in SOURCE
    and 'Text(Tr("历史设备"))' in SOURCE
    and "deviceRow(device)" in SOURCE
    and ".swipeActions" in SOURCE
    and 'Label(Tr("移除"), systemImage: "trash")' in SOURCE
    and "API.shared.removeDevice(id: d.id)" in SOURCE,
    "devices must be grouped with native row actions and preserve removal",
)
require(
    ".navigationTitle(Tr(\"常见问题\"))" in SOURCE
    and "List {" in SOURCE
    and "发现陌生设备时" in SOURCE
    and "python3 tools/verify-login-devices-native.py" in WORKFLOW,
    "device help must stay native and covered by the iOS verification gate",
)

print("login-devices-native: passed")
