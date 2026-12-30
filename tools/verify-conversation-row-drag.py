#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
LIST = (ROOT / "Sources" / "NativeChatList.swift").read_text(encoding="utf-8")
ROW = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
STORE = (ROOT / "Sources" / "ConversationRowOrderStore.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("conversation-row-drag verification failed: " + message)


require(
    "UITableViewDragDelegate" in LIST
    and "UITableViewDropDelegate" in LIST
    and "table.dragInteractionEnabled = coordinator.allowsReorder" in LIST
    and "table.dragDelegate = coordinator.allowsReorder ? coordinator : nil" in LIST
    and "table.dropDelegate = coordinator.allowsReorder ? coordinator : nil" in LIST
    and "itemsForBeginning session: UIDragSession" in LIST
    and "UIDragItem(itemProvider: provider)" in LIST
    and "dragItem.localObject = id" in LIST
    and "performDropWith coordinator: UITableViewDropCoordinator" in LIST
    and "UITableViewDropProposal(" in LIST
    and "intent: .insertAtDestinationIndexPath" in LIST
    and "coordinator.drop(" in LIST
    and "onReorder?(nextReorderable)" in LIST
    and "panGestureRecognizer" not in LIST,
    "conversation rows must use UIKit's native table drag and drop delegates "
    "with a local row payload and no custom pan-gesture swap",
)
require(
    "dragPreviewParametersForRowAt indexPath: IndexPath" in LIST
    and "cell.dragPreviewParameters()" in LIST
    and "UIBezierPath(" in ROW
    and "parameters.shadowPath = parameters.visiblePath" in ROW
    and "func dragPreviewParameters() -> UIDragPreviewParameters" in ROW,
    "the native lift must crop the whole conversation row into one rounded "
    "Messages-style card with the system shadow",
)
require(
    "allowsReorder: !StressChatWindow.isActive" in CHATS
    and "canReorderItem: { entry in" in CHATS
    and "entry.kind == .chat" in CHATS
    and "entry.chat?.pinned != true" in CHATS
    and "commitConversationRowReorder(orderedEntryIDs)" in CHATS
    and "ConversationRowOrderStore.shared.bind(userId: app.me?.id ?? \"\")" in CHATS
    and "ConversationRowOrderStore.shared\n                .resolvedOrder(" in CHATS
    and "ConversationRowOrderStore.shared.commit(" in CHATS,
    "only ordinary conversation rows participate, while pinned rows, fixed "
    "official rows and the protected list kernel keep their ownership",
)
require(
    "final class ConversationRowOrderStore" in STORE
    and '"chris.conversationRowOrder." + userId' in STORE
    and "JSONDecoder().decode(" in STORE
    and "JSONEncoder().encode(orderedChatIds)" in STORE
    and "replacesFullRegularOrder" in STORE
    and "only the slots occupied by visible chats are rewritten" in STORE
    and "hidden by that filter" in STORE,
    "manual row order must persist per account and update only the visible "
    "filter slots without disturbing hidden conversations",
)
require(
    "contextMenuConfigurationForRowAt indexPath: IndexPath" in LIST
    and "NativeChatMenuPreviewController(" in LIST
    and "python3 tools/verify-conversation-row-drag.py" in WORKFLOW,
    "native drag must coexist with the existing long-press context menu and "
    "ship with an iOS build gate",
)

print("conversation-row-drag: passed")
