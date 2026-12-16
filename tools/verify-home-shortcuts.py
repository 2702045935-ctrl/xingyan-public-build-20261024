#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PUSH = (ROOT / "Sources" / "PushCenter.swift").read_text(encoding="utf-8")
MAIN = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
WORLD = (ROOT / "Sources" / "StarWorldSystemView.swift").read_text(
    encoding="utf-8"
)
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("home shortcuts verification failed: " + message)


require(
    "enum HomeShortcutAction: String, CaseIterable" in PUSH
    and "case unread" in PUSH
    and "case scan" in PUSH
    and "case moment" in PUSH
    and "case contacts" in PUSH
    and "com.chris.chatnative.shortcut." in PUSH
    and "UIApplicationShortcutItem(" in PUSH
    and "UIApplicationShortcutIcon(type:" in PUSH
    and "UIApplication.shared.shortcutItems =" in PUSH
    and "performActionFor shortcutItem: UIApplicationShortcutItem" in PUSH
    and "launchOptions?[.shortcutItem]" in PUSH
    and "HomeShortcutCenter.refreshShortcuts()" in PUSH
    and "HomeShortcutCenter.shared.handle(type:" in PUSH
    and "if Thread.isMainThread" in PUSH
    and 'return homeShortcutCopy("未读消息", "Unread", "Непрочитанные")' in PUSH
    and 'return homeShortcutCopy("扫一扫", "Scan", "Скан")' in PUSH
    and 'return homeShortcutCopy("发动态", "Post", "Опубликовать")' in PUSH
    and 'return homeShortcutCopy("通讯录", "Contacts", "Контакты")' in PUSH,
    "home screen quick actions must use native UIApplicationShortcutItem "
    "for unread, scan, post and contacts with localized titles",
)
require(
    "static let chrisHomeShortcut" in PUSH
    and "static let chrisOpenMomentRoute" in PUSH
    and "static let chrisOpenMomentComposer" in PUSH
    and "func requestMomentComposer()" in PUSH
    and "func consumeMomentComposer() -> Bool" in PUSH
    and "DispatchQueue.main.asyncAfter(deadline: .now() + 0.55)" in PUSH,
    "cold and warm shortcut delivery must go through one route with a "
    "bounded moment-composer handoff",
)
require(
    "NotificationCenter.default.publisher(for: .chrisHomeShortcut)" in MAIN
    and "private func consumeHomeShortcutIfActive()" in MAIN
    and ".onChange(of: scenePhase)" in MAIN
    and "scenePhase == .active" in MAIN
    and "consumeHomeShortcutIfActive()" in MAIN
    and "HomeShortcutCenter.shared.consumePending()" in MAIN
    and "private func handleHomeShortcut(" in MAIN
    and ".onChange(of: lang.code)" in MAIN
    and "HomeShortcutCenter.refreshShortcuts()" in MAIN
    and "shortcutScannerPresented = true" in MAIN
    and 'fullScreenCover(isPresented: $shortcutScannerPresented)' in MAIN
    and "ScannerView { text in" in MAIN
    and "showUnreadAggregate = true" in MAIN
    and "selectTab(1)" in MAIN
    and "selectTab(3)" in MAIN
    and ".chrisOpenMomentRoute" in MAIN,
    "the main shell must consume cold/warm shortcuts, dismiss blocking "
    "surfaces, route all four actions and refresh localized items",
)
require(
    "@State private var navigationPath = NavigationPath()" in WORLD
    and "NavigationStack(path: $navigationPath)" in WORLD
    and "for: .chrisOpenMomentRoute" in WORLD
    and "navigationPath = NavigationPath()" in WORLD
    and "navigationPath.append(StarWorldRoute.moments)" in WORLD,
    "the post shortcut must reset the world navigation stack and open the "
    "native moments route",
)
require(
    "for: .chrisOpenMomentComposer" in DISCOVER
    and "HomeShortcutCenter.shared.consumeMomentComposer()" in DISCOVER
    and "openComposer()" in DISCOVER,
    "the moments page must consume the composer handoff exactly once",
)
require(
    "python3 tools/verify-home-shortcuts.py" in WORKFLOW,
    "home shortcut regression must run in the iOS gate",
)

print("home-shortcuts: passed")
