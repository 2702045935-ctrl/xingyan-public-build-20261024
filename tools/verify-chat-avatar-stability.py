#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
BUBBLE = (ROOT / "Sources" / "NativeChatBubbleCell.swift").read_text(encoding="utf-8")
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
TAB = (ROOT / "Sources" / "NativeTabBar.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat avatar stability verification failed: " + message)


require(
    "avatarView.invalidate()" in SOURCE
    and "avatarView.reset()" not in SOURCE,
    "cell reuse must invalidate requests without clearing visible avatars",
)
require(
    "app.markMyAvatarPending(path: localPath)" in PROFILE
    and "chris.pendingAvatar.userId" in APP
    and "chris.pendingAvatar.path" in APP
    and "acceptedUser.avatar = pendingAvatar.path" in APP
    and "localProfileOverrides[\"avatar\"] = (pendingAvatar.path, Date())" in APP
    and "新头像已保存在本机，网络恢复后会自动同步" in PROFILE
    and "app.applyMyProfileFields([\"avatar\": previousAvatar])" not in PROFILE,
    "avatar changes must stay local-first and never revert after a slow upload",
)
require(
    "private var tilePaths" in SOURCE
    and "let pathChanged = tilePaths[index] != cacheKey" in SOURCE
    and "if pathChanged || path.isEmpty" in SOURCE
    and "private var avatarIdentity = \"\"" in SOURCE
    and "let identityChanged = avatarIdentity != chatId" in SOURCE
    and "apply(paths: shown, clearChangedImages: identityChanged)" in SOURCE
    and "clearChangedImages: false" in SOURCE
    and "if clearChangedImages {" in SOURCE
    and "completion(source)" in SOURCE
    and "await NativeAvatarTonePipeline.shared.image(" not in SOURCE
    and "imageView.isHidden = !visible" in SOURCE,
    "same-chat avatar refreshes must retain the visible frame and publish the "
    "clean cached source without tone jobs, while reused rows clear cleanly",
)
require(
    "guard let self, self.token == requestToken" in SOURCE,
    "late avatar responses must not overwrite a newer reused cell",
)
require(
    'static func stablePath(_ path: String)' in CORE
    and "ImageCacheKey.avatar(path)" in APP
    and "let cacheKey = ImageCacheKey.stablePath(path)" in SOURCE,
    "signed avatar URLs must share a stable cache key across refreshes",
)
require(
    "private static func cachedImage(path: String, maxSide: CGFloat)" in CORE
    and "_image = State(initialValue: fallback)" in CORE
    and "if loadedPath == identity { return }" in CORE,
    "RemoteImage must paint a cached avatar on its first frame without a placeholder flash",
)
require(
    "private var myAvatarPath: String" in CHAT
    and "return current.isEmpty ? app.lastAvatar : current" in CHAT
    and "Avatar(path: myAvatarPath," in CHAT
    and "let mine = myAvatarPath" in CHAT
    and "showsAvatar: true" in CHAT
    and "let isRunStart = pendingIsRunStart(p)\n        let showsAvatar = true" in CHAT,
    "every confirmed and pending bubble must keep a stable visible avatar",
)
require(
    "let senderId = (message.senderId ?? \"\")\n"
    "            .trimmingCharacters(in: .whitespacesAndNewlines)"
    in CHAT
    and "if !senderId.isEmpty {\n"
    "            return !myId.isEmpty && senderId == myId\n"
    "        }" in CHAT
    and "return outbox.contains { $0.id == clientId }" in CHAT
    and "return !(message.clientId ?? \"\").isEmpty" not in CHAT
    and "let isOwnMessage = mineFor(message)" in CHAT
    and "if isOwnMessage, !clientId.isEmpty" in CHAT
    and "mineFor($0) && normalizedClientId($0) == clientId" in CHAT
    and "let senderKey = mineFor(message)" in CHAT
    and CHAT.index("if mineFor(message) {")
        < CHAT.index("if let path = message.senderAvatar, !path.isEmpty { return path }")
    and "id: \"native-sending-video\",\n                senderId: myId" in CHAT
    and "avatarPath: myAvatarPath,\n                title: \"\"" in CHAT
    and "id: pending.id,\n            senderId: myId" in CHAT,
    "message senderId must own bubble direction and avatar identity; "
    "clientId must remain an idempotency token only",
)
require(
    "avatarView.configure(\n            paths: [model.avatarPath],\n            chatId: model.senderId" in BUBBLE
    and "avatarView.configure(\n            paths: [model.avatarPath],\n            chatId: \"\"" not in BUBBLE,
    "message bubble avatar reuse must be isolated by the real sender identity",
)
require(
    "@State private var chatTypographyRevision = 0" in CHAT
    and '"font:\\(AppFontPrefs.family):\\(Int((AppFontPrefs.scale * 100).rounded())):\\(chatTypographyRevision)"'
    in CHAT
    and ".onReceive(NotificationCenter.default.publisher(for: .chrisUIPrefsChanged))"
    in CHAT
    and "AppFontPrefs.family" in CHAT
    and ".frame(minHeight: avatarSize, alignment: .top)" in CHAT
    and CHAT.count("avatarView\n                        .fixedSize()\n                        .layoutPriority(2)") == 2
    and "bubbleColumn\n                .layoutPriority(1)" in CHAT,
    "custom admin fonts must invalidate native row heights before drawing",
)
require(
    "AnyView(chatDetailCovers)" in CHAT
    and "AnyView(chatDetailPanels)" in CHAT
    and "AnyView(chatDetailMain)" in CHAT,
    "chat view layers must erase type metadata before deep modifier chains",
)
require(
    "let key = ImageCacheKey.stablePath(value)" in TAB
    and "if let image = images[key]" in TAB
    and "ImageStore.shared.putAvatar(key, image)" in TAB
    and "ImageStore.shared.diskWrite(key, data)" in TAB
    and "scheduleRetry(key: key, value: value)" in TAB,
    "signed avatar refreshes must keep the stable image visible instead of "
    "starting a new loading state",
)

print("chat-avatar-stability: passed")
