#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
APP = (ROOT / "Sources" / "App.swift").read_text(encoding="utf-8")
TOAST = (ROOT / "Sources" / "AppToastView.swift").read_text(encoding="utf-8")
BACKGROUND = (ROOT / "Sources" / "ChatBackgroundSheet.swift").read_text(encoding="utf-8")
COVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
PROFILE_NEW = (ROOT / "Sources" / "ProfileEditNew.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CONTACTS = (ROOT / "Sources" / "ContactsView.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("success toast verification failed: " + message)


require(
    "@Published var toast: AppToastNotice?" in APP
    and "toast = notice" in APP
    and "Task.sleep(\n                nanoseconds: UInt64(notice.duration * 1_000_000_000)"
    in APP,
    "success feedback must render immediately and only use a task for dismissal",
)
require(
    "struct AppToastNotice: Identifiable, Equatable" in TOAST
    and "let title: String?" in TOAST
    and "let symbol: String" in TOAST
    and "case danger" in TOAST
    and "case .danger: return Color(hex: 0xFF453A)" in TOAST
    and "case .success: return \"checkmark\"" in TOAST
    and ".fill(C.floatingSurface)" in TOAST
    and "RoundedRectangle(cornerRadius: 21" in TOAST
    and ".fill(.ultraThinMaterial)" in TOAST
    and "Capsule()" in TOAST
    and "progress = 1" in TOAST,
    "system notifications must use titled content, translucent material, "
    "icon and time rail",
)
require(
    "AppToastView(notice: notice)" in APP
    and ".animation(\n                .spring(response: 0.26, dampingFraction: 0.90)"
    in APP,
    "the toast must enter immediately with a short, restrained spring",
)
require(
    "Tr(\"聊天背景已更新\")" not in BACKGROUND
    and "Tr(\"已在本机生效，联网后自动同步\")" not in BACKGROUND
    and "Tr(\"生活圈封面已更新\")" not in COVER
    and "Tr(\"头像已更新\")" not in PROFILE
    and "Tr(\"头像已更新\")" not in PROFILE_NEW,
    "cover, avatar and wallpaper changes must rely on immediate visual feedback without success toasts",
)
for old in [
    "app.show(Tr(\"头像换好了\"))",
    "app.show(Tr(\"聊天背景换好了\"))",
    "app.show(Tr(\"封面换好了\"))",
    "app.show(Tr(\"已在本机换好，联网后自动同步\"))",
]:
    for source in [BACKGROUND, COVER, PROFILE, PROFILE_NEW]:
        require(old not in source, "legacy success copy must not remain in product flows")

require(
    "showMultiDeleteConfirm" not in CHAT
    and 'Tr("删除所选消息？")' not in CHAT
    and "onDelete: { multiDelete() }" in CHAT
    and 'app.show(Tr("已删除"))' not in CHAT,
    "ordinary message deletion must commit directly without confirmation or success toast",
)
require(
    "guard !containsConsequentialNotice(value) else { return false }" in APP
    and 'value.contains("成功")' in APP
    and '"已复制", "已保存", "已收藏", "已删除"' in APP
    and '"支付", "付款", "转账", "收款", "退款"' in APP
    and '"验证码", "实名"' in APP
    and '"正在朗读", "正在添加表情", "正在准备分享", "正在发布"' in APP
    and '"暂无置顶消息", "当前会话暂无世界内容", "收藏夹还是空的"' in APP,
    "routine acknowledgements must be silenced centrally while consequential "
    "payments, verification and failure states keep their feedback",
)
require(
    "confirmDelete" not in CONTACTS
    and "closeMore { removeFriend() }" in CONTACTS
    and 'app.show(Tr("已删除联系人"))' not in CONTACTS
    and 'Tr("删除失败，已恢复：")' in CONTACTS,
    "contact deletion must commit directly while preserving failure feedback",
)
require(
    "pendingDeleteMoment" not in COVER
    and 'Tr("删除这条朋友圈？")' not in COVER
    and 'app.show(Tr("正在删除动态…"))' not in COVER
    and 'app.show(Tr("动态已删除"))' not in COVER
    and 'app.show(Tr("评论已删除"))' not in COVER,
    "ordinary moment and comment deletion must not add confirmation or success toasts",
)
require(
    "pendingRemoveFriend" not in PROFILE
    and 'app.show(Tr("已删除联系人"))' not in PROFILE
    and "confirmClearFriends = true" in PROFILE,
    "friend removal must stay quiet while bulk friend clearing keeps its safeguard",
)

require(
    "python3 tools/verify-success-toast.py" in WORKFLOW,
    "success toast regression must run in the iOS gate",
)

require(
    "func showNotification(title: String," in APP
    and "title: cleanTitle" in APP
    and "message: cleanMessage" in APP
    and "app.showNotification(" in (
        ROOT / "Sources" / "ChatsView.swift"
    ).read_text(encoding="utf-8")
    and '"eye.slash.fill"' in (
        ROOT / "Sources" / "ChatsView.swift"
    ).read_text(encoding="utf-8")
    and '"trash.fill"' in (
        ROOT / "Sources" / "ChatsView.swift"
    ).read_text(encoding="utf-8")
    and "tone: .danger" in (
        ROOT / "Sources" / "ChatsView.swift"
    ).read_text(encoding="utf-8"),
    "hide and delete swipe results must use system-level notification cards",
)

print("success-toast: passed")
