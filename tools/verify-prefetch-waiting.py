#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
MOMENTS = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
MOMENT_ROW = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(
    encoding="utf-8"
)
INDICATOR = (ROOT / "Sources" / "PrefetchWaitingIndicator.swift").read_text(
    encoding="utf-8"
)
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("prefetch waiting verification failed: " + message)


require(
    "olderPageLoadingVisible" not in CHAT
    and "native-older" not in CHAT
    and 'Tr("正在加载更早消息…")' not in CHAT
    and "onApproachingStart: { autoLoadOlder() }" in CHAT,
    "chat history must prefetch silently without inserting a loading row",
)
require(
    "footerWaiting: loadingMore" in MOMENTS
    and "UIActivityIndicatorView(style: .medium)" in MOMENT_ROW
    and "footerSpinner.startAnimating()" in MOMENT_ROW
    and "footerSpinner.stopAnimating()" in MOMENT_ROW
    and 'Tr("正在加载…")' in MOMENTS,
    "Moments waiting must use the native UIKit indicator in the native row",
)
require(
    "ProgressView()\n"
    "                .progressViewStyle(.circular)\n"
    "                .controlSize(.small)" in INDICATOR
    and "Task.sleep(nanoseconds: 180_000_000)" in INDICATOR
    and ".animation(.easeOut(duration: 0.16), value: visible)" in INDICATOR
    and ".font(.footnote)" in INDICATOR
    and ".accessibilityHidden(!visible)" in INDICATOR,
    "prefetch waiting must use a delayed, animated native system spinner",
)
require(
    "@State private var initialLoading = false" in CONTACTS
    and "_initialLoading = State(initialValue: true)" in CONTACTS
    and "directory = snapshot\n            initialLoading = false" in CONTACTS
    and "PrefetchWaitingIndicator(\n"
    "                                        waiting: true,\n"
    "                                        label: Tr(\"正在加载联系人…\")\n"
    "                                    )" in CONTACTS,
    "contacts must show a native waiter until the off-main directory is ready",
)
require(
    "python3 tools/verify-prefetch-waiting.py" in WORKFLOW,
    "prefetch waiting regression must run in the iOS gate",
)

print("prefetch-waiting: passed")
