#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
MISC = (ROOT / "Sources" / "MiscPages.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("Apple file preview verification failed: " + message)


start = CHAT.index("struct FilePreviewSheet: View")
end = CHAT.index("private struct FileTransferProgressCard", start)
PREVIEW = CHAT[start:end]
body_start = PREVIEW.index("var body: some View")
body_end = PREVIEW.index("private var fileHero", body_start)
BODY = PREVIEW[body_start:body_end]

require(
    'Text(Tr("完成"))' in BODY
    and ".navigationTitle(displayName)" in BODY
    and "QuickLookView(url: local, title: displayName)" in BODY
    and ".environment(\\.colorScheme, scheme)" in BODY
    and ".ignoresSafeArea(edges: .bottom)" in BODY
    and "ToolbarItemGroup(placement: .navigationBarTrailing)" in BODY
    and "private var filePreviewInk: Color" in PREVIEW
    and "scheme == .dark ? .white : .black" in PREVIEW
    and ".foregroundStyle(filePreviewInk)" in BODY
    and ".tint(filePreviewInk)" in BODY
    and 'Label(Tr("快速传送到附近设备")' in BODY
    and 'Label(Tr("打印"), systemImage: "printer")' in BODY
    and 'Label(Tr("文件信息"), systemImage: "info.circle")' in BODY,
    "file preview must use Quick Look chrome, native toolbar and system actions",
)
require(
    ".safeAreaInset(edge: .bottom" not in BODY
    and "OfficeDocumentActionBar(" not in BODY
    and "defaultActionBar" not in BODY
    and ".clipShape(RoundedRectangle(cornerRadius: 24" not in BODY,
    "file preview must not wrap Quick Look in a custom card and action dock",
)
require(
    "FileTransferProgressCard(transfer: transfer)" in BODY,
    "upload progress must remain visible while previewing an outgoing file",
)
require(
    "['text', 'image', 'images', 'transfer', 'file', 'handwriting']" in SERVER
    and "private func openFavoriteFile(_ item: API.FavoriteItem)" in MISC
    and "private func isFileFavorite(_ item: API.FavoriteItem) -> Bool" in MISC
    and "if isFileFavorite(item) {\n            openFavoriteFile(item)" in MISC
    and "RemoteFilePreviewSheet(item: f)" in MISC
    and "remoteFavoriteFilePreview = RemoteFilePreviewData(" in MISC
    and "fullScreenCover(item: $favoriteFilePreview)" in MISC,
    "saved file favorites, including legacy text-kind payloads, must enter the QQ-style preview path before Quick Look",
)
require(
    "fileIdentityBadge" in BODY
    and "private var fileIdentityBadge: some View" in PREVIEW
    and "Image(systemName: fileSymbol)" in PREVIEW
    and "Text(fileExtension)" in PREVIEW
    and "Text(fileSizeText)" in PREVIEW
    and "NativeMediaGlassSurface(" in PREVIEW
    and ".allowsHitTesting(false)" in BODY,
    "the Quick Look preview must show a non-blocking native file-type badge",
)
require(
    "python3 tools/verify-file-preview-apple.py" in WORKFLOW,
    "Apple Quick Look file preview must stay in the iOS build gate",
)

print("file-preview-apple: passed")
