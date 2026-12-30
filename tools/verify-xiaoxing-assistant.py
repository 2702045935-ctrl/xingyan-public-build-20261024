#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MODULE = ROOT / "Modules" / "XingyanAssistantFeature"
MODULE_FILES = {
    path.name: path.read_text(encoding="utf-8")
    for path in MODULE.glob("*.swift")
}
VIEW = "\n".join(MODULE_FILES.values())
HOST = (ROOT / "Sources" / "XiaoxingAssistantHostView.swift").read_text(
    encoding="utf-8"
)
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
PLUGINS = (ROOT / "Sources" / "PluginsView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
EYES = (ROOT / "Sources" / "EyesSettings.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("xiaoxing assistant verification failed: " + message)


require(
    "let hasAI = items.contains { $0.action == \"ai\" }" in ME
    and "if !hasAI {\n            out.append(aiItem(group: 1))\n        }"
    in ME
    and "private func aiItem(group: Int?)" in ME
    and 'label: "小星助手"' in ME
    and 'case "ai", "service", "pay": return 1' in ME
    and 'case "ai": path.append("ai")' in ME
    and 'if key == "ai" {\n                    XiaoxingAssistantHostView()' in ME,
    "the Me page must always inject and route to Xiaoxing Assistant even "
    "when a server catalog replaces the built-in items",
)

require(
    "XiaoxingAssistantHostView()" in PLUGINS
    and "XiaoxingAssistantHostView().environmentObject(app)" in PROFILE
    and "XiaoxingAssistantHostView().environmentObject(app)" in EYES
    and "AIWorkspaceView(" not in PLUGINS
    and "AIWorkspaceView().environmentObject(app)" not in PROFILE
    and "AIWorkspaceView().environmentObject(app)" not in EYES,
    "every visible AI entry must use the unified Doubao-style assistant page",
)

require(
    (MODULE / "XiaoxingAssistantView.swift").is_file()
    and (MODULE / "AssistantSupport.swift").is_file()
    and "import XingyanAssistantFeature" in HOST
    and "public struct XiaoxingAssistantView: View" in VIEW
    and "public var body: some View" in VIEW
    and "onToast: @escaping (String) -> Void" in VIEW
    and "XiaoxingAssistantView(\n            accountId: app.me?.id ?? \"\"" in HOST
    and "onClose: { dismiss() }" in HOST
    and ".swipeBack { dismiss() }" in HOST
    and ".hidesTabBar()" in HOST
    and "AppState" not in VIEW
    and "@EnvironmentObject" not in VIEW
    and "private var topBar" in VIEW
    and "private var welcomeView" in VIEW
    and "private var sidebarOverlay" in VIEW
    and "private func conversationRow(" in VIEW
    and "private func openConversation(" in VIEW
    and "private func startNewConversation()" in VIEW
    and "private func commitCurrentConversation()" in VIEW
    and "XiaoxingHistoryStore" in VIEW,
    "the assistant must retain Doubao-style local conversation history and "
    "new-chat navigation in an isolated module behind a narrow host adapter",
)

require(
    "private struct XiaoxingComposerView: View" in VIEW
    and "@State private var text = \"\"" in VIEW
    and "XiaoxingComposerView(\n            draft: composerDraft" in VIEW
    and "onChange(of: draft?.id)" in VIEW
    and "onChange(of: focusToken)" in VIEW
    and "onChange(of: blurToken)" in VIEW
    and "let onSend: (String) -> Void" in VIEW
    and "onSend: { value in send(value) }" in VIEW
    and "@State private var prompt" not in VIEW
    and VIEW.count("TextField(") == 1,
    "the composer must own its text state so typing never invalidates the "
    "welcome page, conversation history or message list",
)

for token in (
    'id: "deep"',
    'id: "search"',
    'id: "camera"',
    'id: "image"',
    'id: "writing"',
    'id: "file"',
    'id: "translate"',
    'id: "tutor"',
    'id: "video"',
    'id: "agents"',
):
    require(token in VIEW, f"missing assistant capability: {token}")

require(
    "private var promptIdeas: [XiaoxingPromptIdea]" in VIEW
    and "深度思考" in VIEW
    and "联网搜索" in VIEW
    and "private func demoReply(" in VIEW
    and "智能体尚未接入" in VIEW
    and 'symbol: "brain.head.profile"' in VIEW
    and 'symbol: "camera.fill"' in VIEW
    and 'symbol: "doc.fill"' in VIEW
    and 'symbol: "waveform"' in VIEW
    and 'symbol: "phone.fill"' in VIEW
    and "private struct XiaoxingToolSheet: View" in VIEW
    and "private struct XiaoxingVoiceInputSheet: View" in VIEW
    and "private struct XiaoxingVoiceCallView: View" in VIEW
    and "private struct XiaoxingSettingsSheet: View" in VIEW
    and "private struct XiaoxingAgentPreviewSheet: View" in VIEW,
    "the assistant shell must expose Doubao-style capabilities, tool sheet, "
    "voice input/call preview, settings and agent discovery",
)

require(
    "private struct XiaoxingChatEntry: Codable" in VIEW
    and "guard let data = UserDefaults.standard.data(" in VIEW
    and "XiaoxingHistoryStore.save(" in VIEW
    and "UIPasteboard.general.string = entry.text" in VIEW
    and "regenerate(entry)" in VIEW
    and "toggleLike(entry.id)" in VIEW
    and "toggleDislike(entry.id)" in VIEW
    and "localImages[entryID] = image" in VIEW
    and "private func attachmentRow(" in VIEW,
    "the local conversation must persist text, support message actions and "
    "show selected media inside the user bubble",
)

require(
    "API." not in VIEW
    and "URLSession" not in VIEW
    and "Realtime." not in VIEW
    and "WebSocket" not in VIEW
    and "aiWallet" not in VIEW
    and "send(chatId:" not in VIEW,
    "the isolated assistant module must remain a local Doubao-style shell and "
    "must not call an agent, wallet, server chat or app singleton",
)

require(
    "python3 tools/verify-xiaoxing-assistant.py" in WORKFLOW,
    "Xiaoxing Assistant UI regression must run in the iOS gate",
)

print("xiaoxing-assistant: passed")
