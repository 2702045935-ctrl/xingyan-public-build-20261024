#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PAGE = (ROOT / "Sources" / "SearchPage.swift").read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(
    encoding="utf-8"
)
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("full contact search verification failed: " + message)


require(
    "user.remark ?? \"\"" in PAGE
    and "user.username ?? \"\"" in PAGE
    and "user.phone ?? \"\"" in PAGE
    and "searchPinyinVariants" in PAGE
    and "searchPinyinVariants(value)" in PAGE
    and "let initials = words.compactMap"
    and "private func searchTextContains" in PAGE
    and "remotePeople" in PAGE,
    "search must precisely match contact fields, full pinyin and initials locally",
)
require(
    "var contactsOnly: Bool = false" in PAGE
    and "contactsOnly: true" in CONTACTS
    and 'contactsOnly ? "people" : scope' in PAGE
    and "guard !contactsOnly else { return [] }" in PAGE
    and "for (index, user) in sourceContacts.enumerated()" in PAGE
    and "private struct SearchLocalIndex" in PAGE
    and "private static let resultLimit = 30" in PAGE
    and "Task.detached(priority: .userInitiated)" in PAGE
    and "localSearchResults = next" in PAGE
    and "if contactsOnly {\n            remote = nil" in PAGE
    and 'Tr(contactsOnly ? "搜索联系人" : "搜索人、消息与官方工具")'
    in PAGE,
    "the contacts search entry must query only a prebuilt local index "
    "off the main thread and never call the remote search path",
)
require(
    "private final class SearchWorkToken: @unchecked Sendable" in PAGE
    and "private static let empty = SearchLocalIndex(" in PAGE
    and "isCancelled: () -> Bool = { false }" in PAGE
    and "if index & 31 == 0, isCancelled() { return .empty }" in PAGE
    and "localIndexToken.cancel()" in PAGE
    and "localSearchToken.cancel()" in PAGE
    and "isCancelled: { token.isCancelled }" in PAGE
    and "private func scheduleInitialFocus()" in PAGE
    and "try? await Task.sleep(nanoseconds: 180_000_000)" in PAGE
    and "focusTask?.cancel()" in PAGE
    and "if Task.isCancelled || token.isCancelled { return }" in PAGE,
    "search index and query work must be cooperatively cancellable, "
    "disappear must cancel pending focus/work, and the initial keyboard "
    "focus must wait until the search transition completes",
)
require(
    "private var contactFilterBar: some View" in PAGE
    and "@State private var selectedContactTag = \"\"" in PAGE
    and "@State private var selectedContactSource = \"\"" in PAGE
    and "ContactAddedWindow" in PAGE
    and "ContactRecentChatWindow" in PAGE
    and "private func contactRecentChatDates() -> [String: Date]" in PAGE
    and "private func loadContactFilterOptions() async" in PAGE
    and "private func contactRecentChatLabel(_ date: Date?) -> String" in PAGE
    and "contactRecentDates = contactRecentChatDates()" in PAGE
    and "contactsOnly ? Color.dyn(0xF2F2F7, 0x151517) : C.pageBg" in PAGE
    and 'title: Tr("标签")' in PAGE
    and 'title: Tr("来源")' in PAGE
    and 'title: Tr("添加时间")' in PAGE
    and 'title: Tr("最近聊天")' in PAGE,
    "contacts-only search must expose tag, source, added and recent-chat filters",
)
require(
    "private var searchVoiceDock: some View" in PAGE
    and "let idleWidth = min(178, max(156, L.width * 0.44))" in PAGE
    and "let listeningWidth = min(226, max(190, L.width * 0.55))" in PAGE
    and ".frame(width: capsuleWidth, height: 46)" in PAGE
    and "SearchVoiceHalfArcShape()" in PAGE
    and ".trim(from: 0, to: arcProgress)" in PAGE
    and "Circle().fill(xhsField.opacity(0.96))" in PAGE
    and "HStack(spacing: 0)" in PAGE
    and 'Text(Tr("语音搜索"))' not in PAGE
    and "private var holdToTalkGesture: some Gesture" in PAGE
    and '? Tr("松开取消")' in PAGE
    and "dictation.start { value in" in PAGE
    and "dictation.stop()" in PAGE
    and "let shouldCancel = lift >= 64" in PAGE
    and ".safeAreaInset(edge: .bottom, spacing: 0)" in PAGE,
    "the search keyboard must expose one compact centered hold-to-talk capsule "
    "with half-arc voice feedback and a quiet keyboard switch",
)
search_body = PAGE[
    PAGE.index("private var xhsSearchBody"):
    PAGE.index("private var xhsSearchHeader")
]
voice_dock = PAGE[
    PAGE.index("private var searchVoiceDock"):
    PAGE.index("private var holdToTalkGesture", PAGE.index("private var searchVoiceDock"))
]
require(
    "keyboardWillShowNotification" in search_body
    and "keyboardWillChangeFrameNotification" not in search_body
    and "interactive: false" in voice_dock,
    "search presentation must settle focus before publishing one keyboard "
    "height and must not animate interactive Liquid Glass during the "
    "keyboard transition",
)
header = PAGE[
    PAGE.index("private var xhsSearchHeader"):
    PAGE.index("private var searchVoiceDock")
]
require(
    ".frame(width: 44, height: 44)" in header
    and ".contentShape(Rectangle())" in header
    and '.accessibilityLabel(Tr("返回"))' in header
    and ".frame(minWidth: 44, minHeight: 44)" in header
    and '.accessibilityLabel(Tr("取消"))' in header
    and ".allowsHitTesting(\n"
        "                    voiceBall && kbHeight > 1 && !inputMethodChanging\n"
        "                )" in PAGE,
    "search back and cancel controls must expose full 44pt hit targets and "
    "the hidden voice overlay must not intercept taps during input switches",
)
require(
    "@State private var historyExpanded = false" in PAGE
    and "let visibleHistory = historyExpanded" in PAGE
    and "Array(history.prefix(8))" in PAGE
    and 'Text(historyExpanded ? Tr("收起") : Tr("展开"))' in PAGE
    and "ForEach(visibleHistory, id: \\.self)" in PAGE,
    "recent search history must collapse by default and expose an "
    "animated expand/collapse control",
)
require(
    "const friendSet = new Set(friendIds(me.id));" in SERVER
    and "db.users" in SERVER
    and "realNickname: u.nickname || ''" in SERVER
    and "remark," in SERVER
    and "phone," in SERVER
    and "(row) => [row.name, row.realNickname, row.remark," in SERVER,
    "server people search must rank all visible accounts instead of only friends",
)
require(
    "python3 tools/verify-search-contacts-full.py" in WORKFLOW,
    "full contact search regression must stay in the iOS gate",
)

print("search-contacts-full: passed")
