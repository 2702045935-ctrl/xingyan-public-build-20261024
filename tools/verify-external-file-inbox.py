#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "ExternalFileInbox.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("external file inbox verification failed: " + message)


require(
    'NavBar(title: Tr("文件收件箱"),' in VIEW
    and "floating: false" in VIEW
    and "titleGlass: false" in VIEW
    and "rightGlass: false" in VIEW
    and 'Text(Tr("取消"))' in VIEW
    and "ShareSheetTheme.pageBackdrop(scheme)" in VIEW
    and "ShareSheetTheme.chrome(scheme)" in VIEW
    and "ShareSheetTheme.card(scheme)" in VIEW
    and "StarRouteBackdrop()" not in VIEW
    and "private var fileHero" not in VIEW
    and "LinearGradient(" not in VIEW
    and "private var fileTypeSummary: String" in VIEW
    and "private var fileStrip: some View" in VIEW
    and "private func fileTile(_ item: ExternalFileItem)" in VIEW
    and ".lineLimit(2)" in VIEW
    and "Text(look.badge.uppercased())" in VIEW
    and "sectionDivider(inset: 68)" in VIEW,
    "the file inbox must use a quiet WeChat-style grouped header, flat file "
    "rows with full names, type, size and one clear preview affordance",
)
require(
    "private var actionRail: some View" in VIEW
    and "private func actionRow(" in VIEW
    and 'Tr("打开预览")' in VIEW
    and 'Tr("转发给朋友")' in VIEW
    and 'Tr("收藏")' in VIEW
    and 'Tr("更多")' in VIEW
    and 'Label(Tr("系统分享")' in VIEW
    and 'Label(Tr("面对面快传")' in VIEW
    and "sectionDivider(inset: 54)" in VIEW
    and ".disabled(favoriteBusy || sending)" in VIEW,
    "the file inbox must keep functional primary actions, secondary menu and "
    "quiet grouped action rows",
)
require(
    "private var recipientSearchField: some View" in VIEW
    and "private func recipientRow(" in VIEW
    and "private var recipientResults: some View" in VIEW
    and "InboxGroupRowShape(" in VIEW
    and "UIBezierPath(" in VIEW
    and "SelectionCheck(" in VIEW
    and "ShareSheetTheme.wechatGreen" in VIEW
    and "private var sendDock: some View" in VIEW
    and ".safeAreaInset(edge: .bottom)" in VIEW
    and ".ultraThinMaterial" not in VIEW
    and "ShareSheetTheme.chrome(scheme)\n                .ignoresSafeArea(edges: .bottom)" in VIEW,
    "recipient search, lazy grouped target rows, selection state and the "
    "bottom send dock must follow a quiet native WeChat hierarchy",
)
require(
    "FilePreviewSheet(name: f.name, local: f.local)" in VIEW
    and "ShareSheet(items: inbox.files.map(\\.local))" in VIEW
    and "FaceToFaceFileSheet(" in VIEW
    and "API.shared.send(chatId: chat.id, kind: \"file\"" in VIEW,
    "preview, share, nearby transfer and original-format sending must remain "
    "connected",
)
require(
    "FileUploadUX.batchUploading" in VIEW
    and "FileUploadProgressBar(progress: transferFraction" in VIEW
    and "API.shared.uploadBinaryFile(" in VIEW,
    "the restyled inbox must keep real batch upload and progress behavior",
)
require(
    "python3 tools/verify-external-file-inbox.py" in WORKFLOW,
    "external file inbox regression must run in the iOS gate",
)

print("external-file-inbox: passed")
