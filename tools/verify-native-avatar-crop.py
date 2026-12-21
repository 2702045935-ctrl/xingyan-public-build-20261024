#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PICKERS = (ROOT / "Sources" / "Pickers.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
PROFILE_EDIT = (ROOT / "Sources" / "ProfileEditNew.swift").read_text(encoding="utf-8")
ONBOARDING = (ROOT / "Sources" / "NewUserOnboardingView.swift").read_text(encoding="utf-8")
MORE = (ROOT / "Sources" / "MorePages2.swift").read_text(encoding="utf-8")
GROUP_INFO = (ROOT / "Sources" / "GroupInfoView.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("native avatar crop verification failed: " + message)


require(
    "struct NativeAvatarPicker: UIViewControllerRepresentable" in PICKERS
    and "picker.sourceType = .photoLibrary" in PICKERS
    and "picker.allowsEditing = true" in PICKERS
    and "picker.imageExportPreset = .current" in PICKERS
    and "info[.editedImage] as? UIImage" in PICKERS,
    "avatar selection must use the native photo picker crop and edited image",
)
require(
    PROFILE.count("NativeAvatarPicker") == 2
    and PROFILE_EDIT.count("NativeAvatarPicker") == 1
    and ONBOARDING.count("NativeAvatarPicker") == 1
    and GROUP_INFO.count("NativeAvatarPicker") == 1,
    "profile edit, legacy profile, onboarding and group icon editing must share the native crop flow",
)
profile_edit_page = PROFILE_EDIT.split("struct UsernameChangeSheet", 1)[0]
require(
    "List {" in profile_edit_page
    and ".listStyle(.insetGrouped)" in profile_edit_page
    and ".navigationTitle(Tr(\"编辑主页\"))" in profile_edit_page
    and "ToolbarItem(placement: .topBarTrailing)" in profile_edit_page
    and ".interactiveDismissDisabled(busy || avatarBusy)" in profile_edit_page
    and ".toolbar(.hidden, for: .navigationBar)" not in profile_edit_page
    and ".swipeBack { dismiss() }" not in profile_edit_page,
    "profile editing must use a native grouped page, toolbar and back gesture",
)
require(
    "struct AvatarCropSheet" not in MORE
    and "AvatarCropSheet(" not in PROFILE
    and "AvatarCropSheet(" not in PROFILE_EDIT,
    "the custom avatar crop surface must be removed",
)

print("native-avatar-crop: passed")
