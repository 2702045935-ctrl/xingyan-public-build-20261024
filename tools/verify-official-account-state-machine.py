#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
STATE = (ROOT / "Sources" / "OfficialAccountState.swift").read_text(
    encoding="utf-8"
)
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
OFFICIAL = (ROOT / "Sources" / "OfficialAccounts.swift").read_text(
    encoding="utf-8"
)
SEARCH = (ROOT / "Sources" / "SearchPage.swift").read_text(encoding="utf-8")
ACADEMY = (ROOT / "Sources" / "PlatformAcademy.swift").read_text(
    encoding="utf-8"
)
MARK = (ROOT / "Sources" / "OfficialMark.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("official account state-machine verification failed: " + message)


for token in (
    "case systemTeam",
    "case announcements",
    "case pay",
    "case weather",
    "case service",
    "case subscription",
    "case digest",
    "case bot",
):
    require(token in STATE, "official account kind is missing: " + token)
for token in (
    "case chat(String)",
    "case announcements",
    "case pay",
    "case weather",
    "case officialAccount(String)",
    "case officialList",
):
    require(token in STATE, "official account destination is missing: " + token)
require(
    "struct OfficialAccountState: Identifiable, Equatable" in STATE
    and "struct OfficialAccountLifecycle: Equatable" in STATE
    and "case follow(OfficialAccountDelivery)" in STATE
    and "case unfollow" in STATE
    and "case receive(Int)" in STATE
    and "case readAll" in STATE
    and "case hideConversation" in STATE
    and "(kind == .service || kind == .subscription)" in STATE
    and "static func chat(_ chat: Chat) -> OfficialAccountState?" in STATE
    and "chat.sysTeam == true" in STATE
    and "chat.oaDigest == true" in STATE
    and "struct OfficialAccountMachine: Equatable" in STATE
    and "final class OfficialAccountStore: ObservableObject" in STATE
    and "@Published private(set) var accounts: [String: OfficialAccountState]" in STATE
    and "func shouldShowInConversation(_ chat: Chat) -> Bool" in STATE
    and "var builtInPinnedVisible: Bool" in STATE
    and "func setBuiltInPinnedVisible(_ visible: Bool)" in STATE
    and "private var scopedAccounts: [String: OfficialAccountState]" in STATE
    and "func activateAccountScope(_ rawScope: String? = nil)" in STATE
    and "UserDefaults.standard.set(" in STATE
    and "forKey: builtInVisibilityKey(id, scope: accountScope)" in STATE
    and "stored.lifecycle.delivery == .direct" in STATE
    and "var digestAccounts: [OfficialAccountState]" in STATE
    and "Task.sleep(nanoseconds: 250_000_000)" in STATE
    and "func updateSubscription(accountId: String" in STATE
    and "current?.lifecycle.send(.readAll)" in STATE,
    "all official account identities and actions must share one state and reducer",
)
require(
    "@ObservedObject private var officialAccounts = OfficialAccountStore.shared"
    in CHATS
    and "let source = stableOfficialConversationRows(activeChatSource)" in CHATS
    and "private func stableOfficialConversationRows(_ chats: [Chat]) -> [Chat]" in CHATS
    and "chat.stableOfficialIdentity" in CHATS
    and "private func openOfficial(_ account: OfficialAccountState)" in CHATS
    and "OfficialAccountState.chat(chat)" in CHATS
    and "officialAccounts.shouldShowInConversation(c)" in CHATS
    and "private var digestConversationRow: some View" in CHATS
    and "OfficialNoticeCenterView.activeNoticeCount" in CHATS
    and "officialRowDisplayName(for: displayTitle)" in CHATS
    and r'"\(base)（\(count)条）"' in CHATS
    and "officialAccounts.activateAccountScope(" in CHATS
    and "officialAccounts.refreshIfNeeded(force: true)" in CHATS
    and "openOfficial(.announcements(" in CHATS
    and "openOfficial(.pay(" in CHATS
    and "openOfficial(.weather(" in CHATS,
    "conversation-list official entries must route through the unified state machine",
)
require(
    "@ObservedObject private var officialAccounts = OfficialAccountStore.shared"
    in OFFICIAL
    and "openOfficial(.account(a))" in OFFICIAL
    and "officialAccounts.directory(for: app.chats)" in OFFICIAL
    and "openOfficial(state)" in OFFICIAL
    and "case .announcements:" in OFFICIAL,
    "official-account list entries must use the same state machine",
)
require(
    OFFICIAL.count('fallbackIcon: "megaphone.fill"') >= 6
    and SEARCH.count('fallbackIcon: "megaphone.fill"') >= 2
    and 'fallbackIcon: "megaphone.fill"' in ACADEMY
    and "var fallbackIcon = \"person.fill\"" in (
        ROOT / "Sources" / "Core.swift"
    ).read_text(encoding="utf-8"),
    "official account avatars must retain a visible identity fallback "
    "across directory, search and announcement pages",
)
require(
    "officialAccounts.sync(list.map(OfficialAccountState.account))" in OFFICIAL,
    "server follow state must be merged into the shared lifecycle",
)
require(
    OFFICIAL.count("OfficialAccountStore.shared.updateSubscription(") >= 2,
    "both account and article subscription toggles must update the unified lifecycle",
)
require(
    "OfficialAccountState.chat(self)?.verified == true" in MARK,
    "official verification must derive from the unified state",
)
require(
    "python3 tools/verify-official-account-state-machine.py" in WORKFLOW,
    "official account state-machine regression must run in the iOS gate",
)

print("official-account-state-machine: passed")
