#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
STORE = (ROOT / "Sources" / "PrivacySettingsStore.swift").read_text(
    encoding="utf-8"
)
VIEW = (ROOT / "Sources" / "PrivacyView.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
EN = (ROOT / "Sources" / "L10n.swift").read_text(encoding="utf-8")
RU = (ROOT / "Sources" / "L10nRussian.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment privacy state verification failed: " + message)


require(
    "enum LoadState: Equatable" in STORE
    and "case idle" in STORE
    and "case loading" in STORE
    and "case ready" in STORE
    and "case failed(String)" in STORE
    and "enum SaveKey: Equatable" in STORE
    and 'static let validMomentRanges: Set<String> = ["all", "3d", "6m"]'
    in STORE
    and "var controlsEnabled: Bool" in STORE
    and "guard controlsEnabled," in STORE
    and "let confirmed = try await API.shared.privacySettings()" in STORE
    and "let confirmed = try await API.shared.updatePrivacy(" in STORE
    and "settings = previous" in STORE
    and "settings = confirmed" in STORE
    and "loadGeneration &+= 1" in STORE
    and 'saveError = errorText(error, fallback: "保存失败，已恢复原状态")'
    in STORE,
    "privacy settings need one load/save state machine with a single in-flight "
    "mutation, validated range values, confirmed server results and atomic rollback",
)
require(
    "func privacySettings() async throws -> PrivacySettings" in API
    and "func updatePrivacy(" in API
    and 'try await patch(\n            "/api/me/privacy"' in API
    and "PrivacyEnvelope" in API
    and "settings.momentsRange = (" in API
    and "raw.momentsRange == \"3d\" || raw.momentsRange == \"6m\"" in API,
    "the API must surface privacy read/write failures instead of swallowing "
    "them and must normalize the returned moments range",
)
require(
    "@StateObject private var store = PrivacySettingsStore()" in VIEW
    and "store.loadIfNeeded()" in VIEW
    and "store.setBool(key, value: next)" in VIEW
    and 'store.setMomentsRange("3d")' in VIEW
    and 'store.setMomentsRange("6m")' in VIEW
    and 'store.setMomentsRange("all")' in VIEW
    and 'Tr("允许陌生人查看朋友圈")' in VIEW
    and ".disabled(!store.controlsEnabled)" in VIEW
    and ".disabled(store.isSaving)" in VIEW
    and "store.saveError" in VIEW
    and "API.shared.setPrivacy" not in VIEW
    and "@State private var p = PrivacySettings()" not in VIEW,
    "PrivacyView must bind every privacy control to the state machine, lock "
    "controls while saving and show rollback errors instead of fire-and-forget writes",
)
require(
    "strangerMoments: false" in SERVER
    and "momentsRange: 'all'" in SERVER
    and "if (parts[0] === 'me' && parts[1] === 'privacy' && method === 'GET')"
    in SERVER
    and "if (parts[0] === 'me' && parts[1] === 'privacy' && method === 'PATCH')"
    in SERVER
    and "next.momentsRange = (v === '3d' || v === '6m') ? v : 'all'"
    in SERVER
    and "user.privacy = next" in SERVER
    and "ok(res, { privacy: next })" in SERVER
    and "const strangerViewing = Boolean(" in SERVER
    and "if (!other || !userPrivacy(other).strangerMoments)"
    in SERVER
    and "if (strangerViewing) list = list.slice(0, 10)" in SERVER
    and "const rg = String(userPrivacy(findUser(authorId) || {}).momentsRange"
    in SERVER
    and "(rg === '3d' ? 3 : 183) * 24 * 3600 * 1000" in SERVER,
    "the server must persist the complete privacy state and enforce friends-"
    "only, stranger-last-10 and 3-day/6-month visibility from that same config",
)
for key in (
    "朋友圈可见范围",
    "最近三天",
    "最近半年",
    "正在读取隐私设置…",
    "正在保存…",
    "保存失败，已恢复原状态",
):
    require(
        f'"{key}"' in EN and f'"{key}"' in RU,
        "missing localized privacy state copy: " + key,
    )
require(
    "python3 tools/verify-moment-privacy-state.py" in WORKFLOW,
    "moment privacy state regression must run in the iOS gate",
)

print("moment-privacy-state: passed")
