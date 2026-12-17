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
    "private var readerHandle" in READER
    and "@State private var expanded = true" in READER
    and "if !expanded, !bodyText.isEmpty" in READER
    and "private var expandedReader" in READER
    and "Color(hex: 0x0C0C0E)" in READER
    and "startsWithChromeVisible: true,\n            autoHideChrome: true" in READER
    and "onChromeVisibilityChange: { chromeVisible = $0 }" in READER
    and ".opacity(chromeVisible || expanded ? 1 : 0)" in READER,
    "opening the user's own moment image must enter reading mode directly "
    "while still allowing the reader to collapse",
)
require(
    "private var topReaderMask" not in READER
    and "LinearGradient(" not in READER
    and "readerPanel(maxHeight: panelHeight)" in READER
    and "ZStack(alignment: .bottom)" in READER
    and "return ZStack(alignment: .trailing)" in READER
    and "photoPager\n\n            if chromeVisible || expanded" in READER
    and ".frame(maxWidth: .infinity, maxHeight: .infinity)" in READER,
    "the photo must keep the whole physical viewport as its base layer; "
    "reading details may float above it but must never shrink or crop it",
)
require(
    "readerPanel(maxHeight: panelHeight)" in READER
    and "height: panelHeight + L.safeBottom" in READER
    and "Color(hex: 0x0C0C0E)\n                                    .ignoresSafeArea(edges: .bottom)" in READER
    and ".overlay(alignment: .top)" in READER
    and ".frame(height: 0.5)" in READER
    and ".padding(.bottom, max(18, L.safeBottom + 4))" in READER
    and "let landscape = geo.size.width > geo.size.height" in READER
    and "landscapeReader(height: geo.size.height)" in READER
    and "private var photoPager: some View" in READER
    and "private func landscapeReader(height: CGFloat)" in READER
    and "readerPanel(\n                        maxHeight: max(160, height - 22),\n                        landscape: true\n                    )" in READER
    and ".frame(\n                        width: panelWidth,\n                        height: height + L.safeBottom," in READER
    and 'Image(systemName: "chevron.left")' in READER
    and '.rotationEffect(.degrees(-90))' in READER,
    "the reading content must occupy a safe bottom pane in portrait and "
    "a native iPad-style detail rail beside the photo in landscape",
)
require(
    "onOpenComments" in READER
    and "onOpenLikes(likes)" in READER
    and "showingLiked" in READER,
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
