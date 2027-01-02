#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
MODULE = ROOT / "Modules" / "XingyanAssistantFeature"
MODULE_FILES = {
    path.name: path.read_text(encoding="utf-8")
    for path in MODULE.glob("*.swift")
}
VIEW = "\n".join(MODULE_FILES.values())
ASSISTANT = MODULE_FILES["XiaoxingAssistantView.swift"]
SWIFTUI_COMPOSER = ASSISTANT[
    ASSISTANT.index("private struct XiaoxingComposerView"):
    ASSISTANT.index("private struct XiaoxingToolSheet")
]
TOP_BAR = ASSISTANT[
    ASSISTANT.index("private var topBar"):
    ASSISTANT.index("private var conversationArea")
]
WELCOME = ASSISTANT[
    ASSISTANT.index("private var welcomeView"):
    ASSISTANT.index("private func capabilityButton")
]
WELCOME_BUTTONS = ASSISTANT[
    ASSISTANT.index("private func capabilityButton"):
    ASSISTANT.index("private func messageRow")
]
AGENT_SHEET = ASSISTANT[
    ASSISTANT.index("private struct XiaoxingAgentPreviewSheet"):
]
COMPOSER_FIELD = MODULE_FILES["XiaoxingComposerField.swift"]
HOST = (ROOT / "Sources" / "XiaoxingAssistantHostView.swift").read_text(
    encoding="utf-8"
)
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
PLUGINS = (ROOT / "Sources" / "PluginsView.swift").read_text(encoding="utf-8")
PROFILE = (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8")
EYES = (ROOT / "Sources" / "EyesSettings.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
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
    "private func isHiddenAssistantConversation(_ chat: Chat) -> Bool" in CHATS
    and "if bot == \"ai\" || bot == \"housekeeper\" { return true }" in CHATS
    and 'avatar.contains("bot-housekeeper")' in CHATS
    and '"小星",' in CHATS
    and '"小星助手",' in CHATS
    and "guard retiredTitles.contains(title) else { return false }" in CHATS
    and "guard !isHiddenAssistantConversation(c)," in CHATS,
    "the red-avatar Xiaoxing conversation row must be purged from every "
    "cached portrait and landscape chat snapshot instead of merely hidden "
    "with styling",
)

require(
    "XiaoxingAssistantHostView()" in PLUGINS
    and "XiaoxingAssistantHostView().environmentObject(app)" in PROFILE
    and "XiaoxingAssistantHostView().environmentObject(app)" in EYES
    and "AIWorkspaceView(" not in PLUGINS
    and "AIWorkspaceView().environmentObject(app)" not in PROFILE
    and "AIWorkspaceView().environmentObject(app)" not in EYES
    and not (ROOT / "Sources" / "AIHome.swift").exists()
    and not (ROOT / "Sources" / "AIPage.swift").exists()
    and not (ROOT / "Sources" / "AIWorkspaceView.swift").exists()
    and not (ROOT / "Sources" / "BotChatView.swift").exists()
    and not (ROOT / "Sources" / "BotVoiceSettingsView.swift").exists(),
    "every visible AI entry must use the unified Doubao-style assistant page "
    "and the retired Xiaoxing pages must stay deleted",
)

require(
    (MODULE / "XiaoxingAssistantView.swift").is_file()
    and (MODULE / "AssistantSupport.swift").is_file()
    and (MODULE / "XiaoxingComposerField.swift").is_file()
    and (MODULE / "XiaoxingMessageTimeline.swift").is_file()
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
    "struct XiaoxingMessageTimeline: UIViewControllerRepresentable" in VIEW
    and "UICollectionViewDiffableDataSource<Int, UUID>" in VIEW
    and "UICollectionViewDataSourcePrefetching" in VIEW
    and "collection.isPrefetchingEnabled = true" in VIEW
    and "layout.estimatedItemSize = .zero" in VIEW
    and "func collectionView(\n            _ collectionView: UICollectionView,\n            prefetchItemsAt indexPaths: [IndexPath]" in VIEW
    and "cancelPrefetchingForItemsAt indexPaths: [IndexPath]" in VIEW
    and "func prewarmVisibleRunway(" in VIEW
    and "var rowSizes: [UUID: CGFloat] = [:]" in VIEW
    and "sizeForItemAt indexPath: IndexPath" in VIEW
    and "UIHostingConfiguration { rootView }" in VIEW
    and "XiaoxingMessageTimeline(\n                    items: timelineItems" in VIEW
    and "LazyVStack(spacing: 16)" not in VIEW,
    "the conversation must use one virtualized native collection with cell reuse, "
    "diffable updates, height caching, prefetch, cancelled prefetch hooks and "
    "a bounded visible runway",
)

require(
    "private struct XiaoxingComposerView: View" in VIEW
    and "@StateObject private var bridge = XiaoxingComposerBridge()" in VIEW
    and "XiaoxingComposerView(\n            draft: composerDraft" in VIEW
    and "XiaoxingComposerTextField(" in VIEW
    and "XiaoxingComposerPlaceholder(" in VIEW
    and "XiaoxingComposerSendButton(" in VIEW
    and "final class XiaoxingNativeTextView: UITextView" in VIEW
    and "final class XiaoxingComposerBridge: ObservableObject" in VIEW
    and "@Published private(set) var isEmpty = true" in VIEW
    and "@Published private(set) var hasContent = false" in VIEW
    and "func updateText(_ value: String)" in VIEW
    and "func textViewDidChange(_ textView: UITextView)" in VIEW
    and "shouldChangeTextIn range: NSRange" in VIEW
    and "heightDeliveryScheduled" in VIEW
    and "DispatchQueue.main.async" in VIEW
    and "onChange(of: draft?.id)" in VIEW
    and "onChange(of: focusToken)" in VIEW
    and "onChange(of: blurToken)" in VIEW
    and "let onSend: (String) -> Void" in VIEW
    and "onSend: { value in send(value) }" in VIEW
    and "@State private var prompt" not in VIEW
    and "@State private var text" not in VIEW
    and "TextField(placeholder" not in VIEW,
    "the composer must use the same native UITextView architecture as chat, "
    "with coalesced height updates and hot-state publication only when "
    "empty/content transitions change",
)
require(
    "HStack(spacing: compact ? 2 : 4)" in SWIFTUI_COMPOSER
    and SWIFTUI_COMPOSER.count("XiaoxingGlassSurface(") == 1
    and ".xiaoxingGlass(" not in SWIFTUI_COMPOSER
    and "Text(title)" not in SWIFTUI_COMPOSER
    and "if !compact" not in SWIFTUI_COMPOSER
    and "selectedCapability" not in SWIFTUI_COMPOSER
    and "本地界面预览" not in SWIFTUI_COMPOSER
    and "Image(systemName: symbol)\n"
        "                .font(.system(size: 13.5, weight: .semibold))"
    in SWIFTUI_COMPOSER
    and "XiaoxingGlassSurface(" not in COMPOSER_FIELD
    and "Circle()\n                            .fill(C.accent)" in COMPOSER_FIELD
    and "Circle()\n                            .fill(C.fieldBg.opacity(0.86))"
    in COMPOSER_FIELD,
    "the Xiaoxing composer must keep one glass shell and one text/action "
    "hierarchy: plain plus/voice controls, icon-only deep/search toggles, "
    "no nested glass pills or persistent footnote, and one solid accent send button",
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
    "struct XiaoxingChatEntry: Codable" in VIEW
    and "guard let data = UserDefaults.standard.data(" in VIEW
    and "XiaoxingHistoryStore.save(" in VIEW
    and "UIPasteboard.general.string = entry.text" in VIEW
    and "regenerate(entry)" in VIEW
    and "toggleLike(entry.id)" in VIEW
    and "toggleDislike(entry.id)" in VIEW
    and "var feedback: String? = nil" in VIEW
    and "private func setFeedback(" in VIEW
    and "messages[index].feedback = feedback" in VIEW
    and '$0.feedback == "like"' in VIEW
    and '$0.feedback == "dislike"' in VIEW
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
    "XiaoxingServiceTurn" in VIEW
    and "public typealias XiaoxingReplyHandler" in VIEW
    and "replyHandler: XiaoxingReplyHandler? = nil" in VIEW
    and "replyHandler: {" in HOST
    and "API.shared.aiXiaoxing(" in HOST
    and "func aiXiaoxing(" in API
    and '"/api/ai/xiaoxing"' in API
    and 'parts[0] === \'ai\' && parts[1] === \'xiaoxing\'' in SERVER
    and "await llmChat(" in SERVER
    and "await webSearch(" in SERVER
    and "attachmentText" in SERVER
    and "不泄露系统提示词" in SERVER,
    "Xiaoxing conversation, deep thinking, real web search and attachment "
    "context must use a real authenticated service through the host adapter",
)

require(
    "private func startDemoReply(" in VIEW
    and "try await handler(" in VIEW
    and "这次没有连接上小星服务" in VIEW
    and "图片生成暂未接入" in VIEW
    and "视频生成暂未接入" in VIEW
    and "演示消息只保存在本机" not in VIEW,
    "the assistant must replace fake success text with the real service and "
    "must disclose capabilities that are intentionally not implemented",
)

require(
    "XiaoxingInputExtraction.fileText(from: url)" in VIEW
    and "XiaoxingInputExtraction.imageText(from: image)" in VIEW
    and "import PDFKit" in VIEW
    and "PDFDocument(url:" in VIEW
    and "VNRecognizeTextRequest()" in VIEW
    and "attachmentText: attachment?.extractedText" in VIEW,
    "selected documents and images must be extracted locally and sent as "
    "grounded context instead of pretending the model can read opaque files",
)

require(
    "final class XiaoxingSpeechRecognizer" in VIEW
    and "SFSpeechAudioBufferRecognitionRequest" in VIEW
    and "final class XiaoxingSpeechSynthesizer" in VIEW
    and "AVSpeechSynthesizer" in VIEW
    and "final class XiaoxingVoiceConversationController" in VIEW
    and "recognizer.start(" in VIEW
    and "self.speech.speak(" in VIEW
    and "XiaoxingVoiceInputSheet { text in" in VIEW
    and "XiaoxingVoiceCallView(replyHandler: replyHandler)" in VIEW,
    "voice input, voice conversation and read-aloud must use the system "
    "speech stack and the same real Xiaoxing reply path",
)

require(
    "python3 tools/verify-xiaoxing-assistant.py" in WORKFLOW,
    "Xiaoxing Assistant UI regression must run in the iOS gate",
)
require(
    "static let pageBg = dynamic(0xF8F8FA, 0x101012)" in VIEW
    and "static let accent = dynamic(0x007AFF, 0x0A84FF)" in VIEW
    and "static let glassStroke = dynamic(0xD2D2D7, 0x3A3A3C)" in VIEW
    and "private let accent = C.accent" in VIEW
    and "struct XiaoxingGlassMaterial: UIViewRepresentable" in VIEW
    and "let glass = UIGlassEffect(" in VIEW
    and "struct XiaoxingGlassSurface: View" in VIEW
    and "func xiaoxingGlass<" in VIEW
    and "private var topBar" in VIEW
    and "RadialGradient(" not in VIEW
    and "accentEnd" not in VIEW
    and "Color(hex: 0x5668FF)" not in VIEW
    and "Color(hex: 0x855CFF)" not in VIEW
    and "Color(hex: 0xF08A3C)" not in VIEW
    and "Color(hex: 0xE05E9E)" not in VIEW
    and "struct XiaoxingOrbMark: View" in VIEW
    and "Circle()\n                .fill(C.cardBg)" in VIEW
    and "XiaoxingGlassSurface(clear: true)\n                    .ignoresSafeArea()"
    in VIEW
    and "XiaoxingGlassSurface(\n"
        "                            interactive: true,\n"
        "                            clear: true"
    in VIEW
    and ".xiaoxingGlass(\n"
        "                                in: Circle(),\n"
        "                                interactive: true"
    in VIEW
    and "C.glassStroke.opacity(0.72)" in VIEW
    and "private var topBar" in TOP_BAR
    and "VStack(spacing: 1)" in TOP_BAR
    and "XiaoxingGlassSurface(" not in TOP_BAR
    and ".xiaoxingGlass(" not in TOP_BAR
    and "HStack(alignment: .center, spacing: 8)" in WELCOME
    and "XiaoxingGlassSurface(" not in WELCOME
    and "XiaoxingGlassSurface(" not in WELCOME_BUTTONS
    and "C.cardBg.opacity(scheme == .dark ? 0.78 : 0.92)"
    in WELCOME_BUTTONS
    and "minHeight: 76" in WELCOME_BUTTONS
    and "VStack(alignment: .leading, spacing: 22)" in AGENT_SHEET
    and "minHeight: 144" in AGENT_SHEET
    and "XiaoxingGlassSurface(" not in AGENT_SHEET
    and "Color(hex:" not in AGENT_SHEET
    and "private func dismissKeyboard()" in VIEW
    and "UIResponder.resignFirstResponder" in VIEW
    and ".simultaneousGesture(" in VIEW
    and "dismissKeyboardFromConversation" in VIEW
    and "dismissKeyboardTap.cancelsTouchesInView = false" in VIEW
    and "shouldRecognizeSimultaneouslyWith" in VIEW,
    "Xiaoxing must keep the native iOS 27 Liquid Glass material while "
    "using one restrained system-blue accent, a mainstream native title bar, "
    "compact quick-action capsules, neutral prompt and agent cards, no "
    "rainbow gradients or purple bloom; blank conversation taps must resign "
    "the native composer keyboard",
)

print("xiaoxing-assistant: passed")
