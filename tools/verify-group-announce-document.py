#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
INFO = (ROOT / "Sources" / "GroupInfoView.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("group announcement document verification failed: " + message)


document = INFO.split("struct GroupAnnounceView: View", 1)[1].split(
    "struct DirectChatInfoView: View", 1
)[0]
require(
    ".fullScreenCover(isPresented: $showAnnouncePage)" in CHAT
    and "GroupAnnounceView(" in CHAT
    and "announcements: groupAnnouncementHistory" in CHAT,
    "opening an announcement from chat must use the full-screen document route",
)
require(
    'Text(groupName.isEmpty ? Tr("群公告") : groupName)' in document
    and ".font(pf(25, .bold))" in document
    and "private func announcementBody(_ value: String)" in document
    and "let title = lines.count > 1" in document
    and "Text(title)" in document
    and "Text(body)" in document
    and ".font(pf(17))" in document
    and ".lineSpacing(8)" in document
    and ".frame(maxWidth: 720, alignment: .leading)" in document
    and ".textSelection(.enabled)" in document,
    "the announcement must use a quiet Notes-style title and body hierarchy",
)
require(
    "var announcements: [String] = []" in document
    and "private var announcementItems: [String]" in document
    and "announcementItems.count == 1" in document
    and "expandedSections" in document
    and 'Text(Tr("最新"))' in document
    and "announcementTitle(" in document,
    "multiple announcements must collapse with the newest item expanded",
)
require(
    'Text(Tr("全员可见"))' not in document
    and 'Text(Tr("公告内容"))' not in document
    and 'Text(Tr("群公告仅群成员可见"))' not in document,
    "the document must not regress into stacked cards or instructional chrome",
)
require(
    "python3 tools/verify-group-announce-document.py" in WORKFLOW,
    "group announcement layout regression must run in the iOS gate",
)

print("group-announce-document: passed")
