#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
READER = (ROOT / "Sources" / "MomentPhotoReader.swift").read_text(encoding="utf-8")
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment photo reader verification failed: " + message)


require(
    "struct MomentPhotoReader: View" in READER
    and "PhotoPager(" in READER
    and "readerPanel" in READER
    and "onIndexChange" in READER,
    "moments images must open a dedicated photo reading surface",
)
require(
    "moment.author?.name" in READER
    and "private var createdAtText: String" in READER
    and "TimeFmt.yearMonthDay(date)" in READER
    and 'formatter.dateFormat = "HH:mm"' in READER
    and "Text(createdAtText)" in READER
    and "RichText.linkified(bodyText)" in READER,
    "photo reading surface must keep the real date, time, author and "
    "original copy in the reading content",
)
require(
    "private func readerHeader" in READER
    and "@State private var readerPresented = false" in READER
    and "@State private var readerExpanded = false" in READER
    and "@State private var readerDrag = CGSize.zero" in READER
    and "Color(hex: 0x0C0C0E)" in READER
    and "startsWithChromeVisible: true,\n            autoHideChrome: true" in READER
    and "onOpenDetails: { openReader() }" in READER
    and "readerEntryOverlay" not in READER
    and "onChromeVisibilityChange" not in READER,
    "personal moment photos must open cleanly with Apple Photos chrome and "
    "reader mode must stay explicitly optional",
)
require(
    "private var readerShape: RoundedRectangle" in READER
    and "private var readerSurface: some View" in READER
    and ".fill(.ultraThinMaterial)" in READER
    and "Color(hex: 0x0C0C0E).opacity(0.72)" in READER
    and "private func readerPanel(landscape: Bool)" in READER
    and "private var identityRow" in READER
    and "private var actionRow" in READER
    and "private func readerDragGesture(landscape: Bool) -> some Gesture" in READER
    and ".simultaneousGesture(readerDragGesture(landscape: landscape))" in READER
    and "Color(hex: 0x0C0C0E).ignoresSafeArea()\n                photoPager" in READER
    and ".frame(maxWidth: .infinity, maxHeight: .infinity)" in READER,
    "the reading surface must use a native translucent card without "
    "cropping or squeezing the photo",
)
require(
    "private func portraitReader(height: CGFloat)" in READER
    and "let compactHeight = min(330, max(240, height * 0.40))" in READER
    and "let expandedHeight = min(560, max(compactHeight, height * 0.72))" in READER
    and "return readerPanel(landscape: false)\n            .frame(height: panelHeight)" in READER
    and ".padding(.horizontal, 8)" in READER
    and "let landscape = geo.size.width > geo.size.height" in READER
    and "landscapeReader(height: geo.size.height)" in READER
    and "private func landscapeReader(height: CGFloat)" in READER
    and "return readerPanel(landscape: true)\n            .frame(width: panelWidth, height: panelHeight)" in READER
    and "alignment: .trailing" in READER
    and ".padding(.trailing, max(8, L.safeRight + 8))" in READER,
    "portrait reading must be a compact floating drawer and landscape "
    "reading an optional trailing overlay while the photo stays full-screen",
)
require(
    "onOpenComments" in READER
    and "onOpenLikes(likes)" in READER
    and "showingLiked" in READER
    and "var onOpenDetails: (() -> Void)? = nil" in CORE
    and 'barButton(Tr("阅读模式"), "info.circle")' in CORE
    and ".frame(maxWidth: onOpenDetails == nil ? 278 : 350)" in CORE,
    "photo reading surface must keep comments, likes and like state interactive",
)
require(
    "MomentPhotoReader(" in DISCOVER
    and DISCOVER.count("MomentPhotoReader(") == 2
    and "if mineOnly && (" in DISCOVER
    and "}, readerEnabled: mineOnly)" in DISCOVER
    and "var readerEnabled = false" in DISCOVER
    and "if readerEnabled && (" in DISCOVER
    and "viewerMoment = moment" in DISCOVER
    and "private func closeMomentReader()" in DISCOVER
    and "onClose: closeMomentReader" in DISCOVER
    and ".swipeBack(viewerMoment == nil)" in DISCOVER
    and "moment.mine == true" in DISCOVER
    and "moment.authorId == app.me?.id" in DISCOVER,
    "reading mode must appear only inside My Moments; public and grouped "
    "timelines must always use the normal photo viewer",
)
require(
    "private func closePager() {\n        onClose()\n    }" in CORE
    and "@Environment(\\.dismiss) private var dismiss" not in CORE[
        CORE.index("struct PhotoPager"):
        CORE.index("enum LoginTheme", CORE.index("struct PhotoPager"))
    ],
    "closing the photo viewer must close only the reader and never dismiss "
    "the enclosing Moments page",
)
require(
    "python3 tools/verify-moment-photo-reader.py" in WORKFLOW,
    "moment photo reader regression must run in the iOS gate",
)

print("moment-photo-reader: passed")
