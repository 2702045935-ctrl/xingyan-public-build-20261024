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
    "photo reading surface must place the real date and time in the top mask "
    "while keeping author and original copy in the reading content",
)
require(
    "private var readerHandle" in READER
    and "@State private var expanded = true" in READER
    and "if !expanded, !bodyText.isEmpty" in READER
    and "private var expandedReader" in READER
    and "Color(hex: 0x0C0C0E)" in READER
    and "onChromeVisibilityChange: { chromeVisible = $0 }" in READER
    and ".opacity(chromeVisible || expanded ? 1 : 0)" in READER,
    "opening the user's own moment image must enter reading mode directly "
    "while still allowing the reader to collapse",
)
require(
    "private var topReaderMask" in READER
    and "Color.black.opacity(0.58)" in READER
    and ".init(color: Color(hex: 0x0C0C0E).opacity(0.86)" in READER
    and "readerPanel(maxHeight: readerHeight)" in READER,
    "the reading surface must use a top chrome mask and bottom reading mask "
    "over one continuous full-screen image",
)
require(
    "ZStack(alignment: .bottom)" in READER
    and "readerPanel(maxHeight: readerHeight)\n"
        "                    .frame(\n"
        "                        width: nil,\n"
        "                        height: readerHeight + L.safeBottom,\n"
        "                        alignment: .bottom\n"
        "                    )\n"
        "                    .padding(.bottom, -L.safeBottom)\n"
        "                    .ignoresSafeArea(edges: .bottom)" in READER
    and "topReaderMask\n"
        "                        .frame(maxHeight: .infinity, alignment: .top)" in READER
    and ".padding(.top, max(4, L.safeTop + 4))" in CORE,
    "the reading content must sit on the physical bottom edge while top "
    "time and viewer controls stay below the device safe area",
)
require(
    "onOpenComments" in READER
    and "onOpenLikes(likes)" in READER
    and "showingLiked" in READER,
    "photo reading surface must keep comments, likes and like state interactive",
)
require(
    "MomentPhotoReader(" in DISCOVER
    and "viewerMoment = moment" in DISCOVER
    and "private func closeMomentReader()" in DISCOVER
    and "onClose: closeMomentReader" in DISCOVER
    and ".swipeBack(viewerMoment == nil)" in DISCOVER
    and "moment.mine == true" in DISCOVER
    and "moment.authorId == app.me?.id" in DISCOVER,
    "reading mode must be limited to the current user's own moments while "
    "every viewer closes without dismissing the enclosing timeline",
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
