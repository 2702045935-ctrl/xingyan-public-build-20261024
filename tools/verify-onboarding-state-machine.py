#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "NewUserOnboardingView.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("onboarding state-machine verification failed: " + message)


require(
    "private enum NewUserOnboardingPhase: Equatable" in VIEW
    and "case needsAvatar" in VIEW
    and "case uploading" in VIEW
    and "case avatarReady(String)" in VIEW
    and "case review(String)" in VIEW
    and "case submitting(String)" in VIEW
    and "case completed" in VIEW,
    "avatar upload, review, submission, and completion must use one explicit state machine",
)
require(
    "@State private var phase: NewUserOnboardingPhase = .needsAvatar" in VIEW
    and "@State private var step" not in VIEW
    and "@State private var avatarPath" not in VIEW
    and "@State private var uploading" not in VIEW
    and "@State private var saving" not in VIEW,
    "onboarding business state must not be split across ad-hoc booleans",
)
require(
    "let generation = uploadGeneration" in VIEW
    and "guard uploadGeneration == generation else { return }" in VIEW
    and "phase = .avatarReady(path)" in VIEW
    and "phase = .review(path)" in VIEW
    and "phase = .submitting(path)" in VIEW,
    "late avatar uploads must not overwrite newer selections or phases",
)
require(
    "private var canContinue: Bool {\n        phase.canContinue\n    }" in VIEW
    and "private func advance()" in VIEW
    and "private func finish(path: String)" in VIEW,
    "the primary action must be derived from and advance one current phase",
)
finish_start = APP.index("func finishNewUserOnboarding(")
finish_end = APP.index("func login(phone:", finish_start)
finish = APP[finish_start:finish_end]
require(
    "me = updated" in finish
    and "rememberLastUser()" in finish
    and "Task {\n            await loadContacts()" in finish
    and "await loadContacts()\n        await loadChats()" not in finish,
    "the server onboarding commit must transition home immediately while data refreshes in the background",
)
require(
    "python3 tools/verify-onboarding-state-machine.py" in WORKFLOW,
    "onboarding state-machine regression must run in the iOS gate",
)

print("onboarding-state-machine: passed")
