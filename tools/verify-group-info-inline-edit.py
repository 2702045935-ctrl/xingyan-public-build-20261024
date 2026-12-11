#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
INFO = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group inline editing verification failed: " + message)


require(
    "private enum InlineField: Hashable" in INFO
    and "@FocusState private var inlineField: InlineField?" in INFO
    and "private var groupNameInlineRow: some View" in INFO
    and "private var aliasInlineRow: some View" in INFO
    and '.focused($inlineField, equals: .groupName)' in INFO
    and '.focused($inlineField, equals: .alias)' in INFO
    and "onSubmit { saveName() }" in INFO
    and "onSubmit { saveAlias() }" in INFO,
    "group name and my alias must be edited directly in the group information row",
)
require(
    ".sheet(isPresented: $showRename)" not in INFO
    and "showRename = true" not in INFO
    and "inlineField = .alias" in INFO,
    "my alias and group name must no longer open a secondary editor page",
)
require(
    "python3 tools/verify-group-info-inline-edit.py" in WORKFLOW,
    "inline group information editing regression must run in the iOS gate",
)

print("group-info-inline-edit: passed")
