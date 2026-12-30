#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
EDIT = (ROOT / "Sources" / "ProfileEditNew.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("profile fast-preview verification failed: " + message)


apply = PROFILE.index('app.markMyAvatarPending(path: localPath)')
idle = PROFILE.index("busy = false", apply)
network = PROFILE.index("Task {", apply)
require(
    "let localPath = stageLocalAvatarPreview(image)"
    in PROFILE
    and 'app.markMyAvatarPending(path: localPath)' in PROFILE
    and idle < network,
    "legacy profile must clear busy immediately after the local avatar appears",
)
require(
    "let retryDelays: [UInt64] = [3, 10, 30]" in PROFILE
    and "let url = try await API.shared.uploadAvatar(image)" in PROFILE
    and "guard let updated = try await API.shared.updateMyAvatar(url)" in PROFILE
    and "app.confirmMyAvatar(url)" in PROFILE
    and "app.schedulePendingMyAvatarSync()" in PROFILE
    and "新头像已保存在本机，网络恢复后会自动同步" in PROFILE,
    "avatar upload must retry and keep the confirmed local-first preview visible",
)
require(
    "private var confirmedAvatar:" in APP
    and "func confirmMyAvatar(_ url: String)" in APP
    and "Date() < confirmedAvatar.until" in APP
    and "acceptedUser.avatar = confirmedAvatar.path" in APP
    and "confirmMyAvatar(url)" in APP
    and "case .localPending(_, let local, _):" in EDIT
    and "avatarState = .idle(value)" in EDIT,
    "confirmed avatar commits must outrank delayed stale profile reads",
)

require(
    "private enum AvatarMutationState" in EDIT
    and "private struct ProfileEditState: Equatable" in EDIT
    and "case loading" in EDIT
    and "case saving(Set<String>)" in EDIT
    and "mutating func beginSave(_ fields: Set<String>) -> Int" in EDIT
    and "mutating func finishSave(" in EDIT
    and "mutating func failSave(" in EDIT
    and "saveGeneration" in EDIT
    and "case localPending(" in EDIT
    and "let localPath = stageLocalAvatarPreview(image)" in EDIT
    and "avatarState = .localPending(" in EDIT
    and "app.markMyAvatarPending(path: localPath)" in EDIT
    and "app.schedulePendingMyAvatarSync()" in EDIT
    and "case .uploading, .confirming:" in EDIT
    and "case .localPending(_, let local, _):" in EDIT
    and 'app.applyMyProfileFields(["avatar": previous])' not in EDIT
    and ".disabled(busy || avatarBusy || !hasChanges)" in EDIT
    and "private var hasChanges: Bool" in EDIT
    and "guard !avatarBusy else { return }" in EDIT,
    "profile editing must serialize avatar and field mutations through one page state machine",
)
require(
    "func stageLocalAvatarPreview(_ image: UIImage) -> String" in (
        ROOT / "Sources" / "Core.swift"
    ).read_text(encoding="utf-8")
    and "LocalStore.keep(path, data: data)" in (
        ROOT / "Sources" / "Core.swift"
    ).read_text(encoding="utf-8")
    and "func schedulePendingMyAvatarSync()" in APP
    and "private func syncPendingMyAvatarOnce(expectedPath: String) async -> Bool" in APP
    and "LocalStore.read(expectedPath)" in APP
    and "pendingAvatar?.path == expectedPath" in APP
    and "await refreshMyProfile()" in APP
    and "schedulePendingMyAvatarSync()" in APP,
    "avatar changes must persist the picked image locally, keep the UI "
    "non-blocking, and retry by path without stale uploads overwriting newer picks",
)

require(
    "var changed = false" in APP
    and "guard changed else { return }" in APP
    and APP.index("guard changed else { return }")
    < APP.index("self.me = me\n        rememberLastUser()", APP.index("func applyMyProfileFields")),
    "unchanged profile fields must not rebuild the whole app state",
)
require(
    "python3 tools/verify-profile-fast-preview.py" in WORKFLOW,
    "profile first-frame responsiveness must run in the iOS gate",
)
require(
    "private func hydrateAvatarOnAppear()" in EDIT
    and "avatarState = .idle(app.me?.avatarPath ?? \"\")"
        in EDIT[
            EDIT.index("private func hydrateAvatarOnAppear()"):
            EDIT.index("private func saveNow", EDIT.index("private func hydrateAvatarOnAppear()"))
        ]
    and ".onAppear {\n            hydrateAvatarOnAppear()" in EDIT,
    "avatar picker lifecycle changes must not cancel in-flight uploads",
)
require(
    "func updateMeChecked(_ fields: [String: Any]) async throws -> User?" in (
        ROOT / "Sources" / "API.swift"
    ).read_text(encoding="utf-8")
    and "for attempt in 0..<3" in (
        ROOT / "Sources" / "API.swift"
    ).read_text(encoding="utf-8")
    and "throw lastError" in (
        ROOT / "Sources" / "API.swift"
    ).read_text(encoding="utf-8"),
    "profile mutations must confirm idempotently before surfacing failure",
)

print("profile-fast-preview: passed")
