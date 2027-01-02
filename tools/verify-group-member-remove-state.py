#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
GROUP = (ROOT / "Sources" / "GroupInfoView.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group member removal state failed: " + message)


kick_start = GROUP.index("private func kick(_ target: User)")
kick_end = GROUP.index("private var groupInfoNativeItems", kick_start)
kick = GROUP[kick_start:kick_end]

require(
    "members.removeAll { $0.id == target.id }" in kick
    and kick.index("members.removeAll") < kick.index("API.shared.kickMember")
    and "syncState.beginOperation(\"kick:\\(target.id)\")" in kick
    and "members.insert(" in kick
    and "syncState.reduce(.members(previousCount))" in kick
    and "membersPending" in GROUP
    and "$0.hasPrefix(\"kick:\")" in GROUP,
    "member removal must be optimistic, transactional and ignore stale counts",
)
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
require(
    "func applyGroupMemberRemovalLocally(chatId: String, userId: String)" in APP
    and "updated.memberIds = before.filter { $0 != userId }" in APP
    and "openChat = updated" in APP
    and "app.applyGroupMemberRemovalLocally(" in GROUP
    and GROUP.index("app.applyGroupMemberRemovalLocally(")
    < GROUP.index(
        "app.show(Lang.isJapanese",
        GROUP.index("app.applyGroupMemberRemovalLocally("),
    )
    and "移出群聊" in kick
    and "グループから削除しました" in kick,
    "successful removal must update the shared conversation snapshot before refresh",
)

print("group-member-remove-state: passed")
