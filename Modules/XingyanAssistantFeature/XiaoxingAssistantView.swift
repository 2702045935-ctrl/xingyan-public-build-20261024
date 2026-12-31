import Foundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct XiaoxingChatEntry: Codable, Identifiable, Equatable {
    let id: UUID
    var role: String
    var text: String
    var at: Date
    var capability: String?
    var attachmentTitle: String?
    var attachmentText: String? = nil
    var feedback: String? = nil
}

private struct XiaoxingConversation: Codable, Identifiable, Equatable {
    let id: UUID
    var title: String
    var messages: [XiaoxingChatEntry]
    var updatedAt: Date
}

private enum XiaoxingHistoryStore {
    private static func key(userId: String) -> String {
        "xiaoxing.assistant.history."
            + (userId.isEmpty ? "guest" : userId)
    }

    static func load(userId: String) -> [XiaoxingConversation] {
        guard let data = UserDefaults.standard.data(
            forKey: key(userId: userId)
        ),
              let list = try? JSONDecoder().decode(
                [XiaoxingConversation].self,
                from: data
              ) else {
            return []
        }
        return list
    }

    static func save(
        _ list: [XiaoxingConversation],
        userId: String
    ) {
        let trimmed = Array(
            list.sorted { $0.updatedAt > $1.updatedAt }.prefix(24)
        )
        guard let data = try? JSONEncoder().encode(trimmed) else { return }
        UserDefaults.standard.set(data, forKey: key(userId: userId))
    }
}

private struct XiaoxingCapability: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let symbol: String
    let tint: Color
}

private struct XiaoxingPromptIdea: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let symbol: String
    let prompt: String
    let capability: String?
}

private struct XiaoxingPendingAttachment {
    let id = UUID()
    let title: String
    let symbol: String
    let image: UIImage?
    var extractedText: String?

    init(
        title: String,
        symbol: String,
        image: UIImage?,
        extractedText: String? = nil
    ) {
        self.title = title
        self.symbol = symbol
        self.image = image
        self.extractedText = extractedText
    }
}

private struct XiaoxingComposerDraft: Identifiable, Equatable {
    let id = UUID()
    let text: String
}

struct XiaoxingMessageActionButton: View {
    let symbol: String
    let label: String
    var active = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(active ? Color(hex: 0x5668FF) : C.subLabel)
                .frame(width: 28, height: 28)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct XiaoxingTypingIndicator: View {
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(C.subLabel)
                    .frame(width: 5.5, height: 5.5)
                    .opacity(index == 1 ? 0.9 : (index == 2 ? 0.56 : 0.34))
            }
        }
        .frame(height: 18)
        .accessibilityLabel(Tr("小星正在准备回答"))
    }
}

struct XiaoxingOrbMark: View {
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(hex: 0x9BD4FF),
                            Color(hex: 0x526EFF),
                            Color(hex: 0x4338B9),
                            Color(hex: 0x211B6B)
                        ],
                        center: UnitPoint(x: 0.30, y: 0.22),
                        startRadius: 1,
                        endRadius: size * 0.72
                    )
                )
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.34),
                            Color.clear,
                            Color.black.opacity(0.16)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.88),
                            Color.white.opacity(0.18),
                            Color(hex: 0x8ED8FF).opacity(0.48)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(0.7, size * 0.025)
                )
                .padding(max(1, size * 0.045))
            Image(systemName: "sparkles")
                .font(.system(
                    size: size * 0.39,
                    weight: .semibold
                ))
                .foregroundStyle(.white)
                .symbolRenderingMode(.monochrome)
                .shadow(
                    color: Color(hex: 0xA8E4FF).opacity(0.54),
                    radius: size * 0.07
                )
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.58),
                            Color.clear
                        ],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: size * 0.28
                    )
                )
                .padding(size * 0.14)
                .blendMode(.screen)
        }
        .frame(width: size, height: size)
        .shadow(
            color: Color(hex: 0x3548D8).opacity(0.22),
            radius: size * 0.16,
            y: size * 0.055
        )
        .accessibilityHidden(true)
    }
}

public struct XiaoxingAssistantView: View {
    private let accountId: String
    private let onClose: () -> Void
    private let onToast: (String) -> Void
    private let replyHandler: XiaoxingReplyHandler?

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @AppStorage("xiaoxing.replyStyle") private var replyStyle = 1

    @State private var conversations: [XiaoxingConversation] = []
    @State private var currentConversationID: UUID?
    @State private var messages: [XiaoxingChatEntry] = []
    @State private var composerDraft: XiaoxingComposerDraft?
    @State private var composerClearToken = UUID()
    @State private var composerFocusToken = UUID()
    @State private var composerBlurToken = UUID()
    @State private var pendingAttachment: XiaoxingPendingAttachment?
    @State private var fileReadTask: Task<Void, Never>?
    @State private var imageReadTask: Task<Void, Never>?
    @State private var selectedCapability: String?
    @State private var deepThinking = false
    @State private var webSearch = false
    @State private var waitingReply = false
    @State private var replyTask: Task<Void, Never>?
    @State private var likedMessageIDs: Set<UUID> = []
    @State private var dislikedMessageIDs: Set<UUID> = []
    @State private var localImages: [UUID: UIImage] = [:]
    @State private var timelineScrollToken = UUID()
    @State private var showSidebar = false
    @State private var showTools = false
    @State private var showCamera = false
    @State private var showPhotos = false
    @State private var showFiles = false
    @State private var showVoiceInput = false
    @State private var showVoiceCall = false
    @State private var showSettings = false
    @State private var showAgents = false
    @State private var shareText = ""
    @State private var showShare = false
    @State private var serviceStatus = Tr("准备就绪")
    @State private var serviceConnected = false
    @StateObject private var speech = XiaoxingSpeechSynthesizer()

    private let accent = Color(hex: 0x5668FF)
    private let accentEnd = Color(hex: 0x855CFF)

    public init(
        accountId: String,
        onClose: @escaping () -> Void,
        onToast: @escaping (String) -> Void = { _ in },
        replyHandler: XiaoxingReplyHandler? = nil
    ) {
        self.accountId = accountId
        self.onClose = onClose
        self.onToast = onToast
        self.replyHandler = replyHandler
    }

    private var myId: String { accountId }
    private var compactComposer: Bool {
        L.width < 350
    }

    private var capabilities: [XiaoxingCapability] {
        [
            XiaoxingCapability(
                id: "deep",
                title: Tr("深度思考"),
                subtitle: Tr("拆解复杂问题"),
                symbol: "brain.head.profile",
                tint: Color(hex: 0x5A6BFF)
            ),
            XiaoxingCapability(
                id: "search",
                title: Tr("AI 搜索"),
                subtitle: Tr("查找最新信息"),
                symbol: "magnifyingglass",
                tint: Color(hex: 0x2E9BFF)
            ),
            XiaoxingCapability(
                id: "camera",
                title: Tr("拍照识字"),
                subtitle: Tr("识别图中文字"),
                symbol: "camera.fill",
                tint: Color(hex: 0xF08A3C)
            ),
            XiaoxingCapability(
                id: "image",
                title: Tr("图片生成"),
                subtitle: Tr("暂未接入"),
                symbol: "photo.on.rectangle.angled",
                tint: Color(hex: 0xE05E9E)
            ),
            XiaoxingCapability(
                id: "writing",
                title: Tr("帮我写作"),
                subtitle: Tr("文案、总结、改写"),
                symbol: "square.and.pencil",
                tint: Color(hex: 0x2DAF7E)
            ),
            XiaoxingCapability(
                id: "file",
                title: Tr("文件阅读"),
                subtitle: Tr("提炼文档重点"),
                symbol: "doc.text.fill",
                tint: Color(hex: 0x5475D9)
            ),
            XiaoxingCapability(
                id: "translate",
                title: Tr("翻译"),
                subtitle: Tr("自然准确表达"),
                symbol: "character.book.closed.fill",
                tint: Color(hex: 0x0E9AA7)
            ),
            XiaoxingCapability(
                id: "tutor",
                title: Tr("学习辅导"),
                subtitle: Tr("讲清知识点"),
                symbol: "graduationcap.fill",
                tint: Color(hex: 0xE2A12E)
            ),
            XiaoxingCapability(
                id: "video",
                title: Tr("视频生成"),
                subtitle: Tr("暂未接入"),
                symbol: "play.rectangle.fill",
                tint: Color(hex: 0x755CE8)
            ),
            XiaoxingCapability(
                id: "agents",
                title: Tr("智能体"),
                subtitle: Tr("更多专业助手"),
                symbol: "person.2.fill",
                tint: Color(hex: 0x5A6BFF)
            )
        ]
    }

    private var promptIdeas: [XiaoxingPromptIdea] {
        [
            XiaoxingPromptIdea(
                id: "write",
                title: Tr("写一段自我介绍"),
                subtitle: Tr("简洁、自然、有记忆点"),
                symbol: "pencil.line",
                prompt: Tr("帮我写一段简洁自然、有记忆点的自我介绍"),
                capability: Tr("帮我写作")
            ),
            XiaoxingPromptIdea(
                id: "summary",
                title: Tr("总结成三个重点"),
                subtitle: Tr("把长内容变清楚"),
                symbol: "list.bullet.rectangle",
                prompt: Tr("请把一段复杂内容总结成三个重点"),
                capability: Tr("深度思考")
            ),
            XiaoxingPromptIdea(
                id: "learn",
                title: Tr("讲清一个概念"),
                subtitle: Tr("少一点术语，多一点例子"),
                symbol: "book.pages.fill",
                prompt: Tr("请用一个生活中的例子讲清楚一个复杂概念"),
                capability: Tr("学习辅导")
            ),
            XiaoxingPromptIdea(
                id: "plan",
                title: Tr("做一份计划"),
                subtitle: Tr("目标清楚，步骤可执行"),
                symbol: "checklist",
                prompt: Tr("帮我为周末安排一份轻松、可执行的计划"),
                capability: Tr("深度思考")
            )
        ]
    }

    private var pageBackground: some View {
        ZStack {
            C.pageBg
            LinearGradient(
                colors: [
                    Color(hex: 0x8EABFF).opacity(
                        scheme == .dark ? 0.10 : 0.16
                    ),
                    Color(hex: 0x9A8DFF).opacity(
                        scheme == .dark ? 0.07 : 0.10
                    ),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [
                    Color(hex: 0x6C8CFF).opacity(
                        scheme == .dark ? 0.16 : 0.20
                    ),
                    Color.clear
                ],
                center: .top,
                startRadius: 0,
                endRadius: min(310, L.width * 0.76)
            )
            .frame(height: min(380, L.height * 0.48))
            .frame(maxHeight: .infinity, alignment: .top)
            RadialGradient(
                colors: [
                    Color(hex: 0xA0C8FF).opacity(
                        scheme == .dark ? 0.07 : 0.12
                    ),
                    Color.clear
                ],
                center: .bottomTrailing,
                startRadius: 0,
                endRadius: min(300, L.width * 0.72)
            )
            .frame(height: min(360, L.height * 0.46))
            .frame(maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }

    public var body: some View {
        ZStack {
            pageBackground

            VStack(spacing: 0) {
                topBar
                conversationArea
                composer
            }

            if showSidebar {
                sidebarOverlay
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            loadHistory()
        }
        .onDisappear {
            replyTask?.cancel()
            replyTask = nil
            fileReadTask?.cancel()
            fileReadTask = nil
            imageReadTask?.cancel()
            imageReadTask = nil
            waitingReply = false
            speech.stop()
            commitCurrentConversation()
        }
        .onChange(of: myId) { _ in
            replyTask?.cancel()
            replyTask = nil
            waitingReply = false
            messages = []
            localImages.removeAll()
            currentConversationID = nil
            composerClearToken = UUID()
            pendingAttachment = nil
            fileReadTask?.cancel()
            imageReadTask?.cancel()
            serviceStatus = Tr("准备就绪")
            serviceConnected = false
            timelineScrollToken = UUID()
            loadHistory()
        }
        .sheet(isPresented: $showTools) {
            XiaoxingToolSheet(
                onCamera: { showCamera = true },
                onPhotos: { showPhotos = true },
                onFiles: { showFiles = true },
                onVoiceInput: { showVoiceInput = true },
                onVoiceCall: { showVoiceCall = true },
                onAgents: { showAgents = true }
            )
        }
        .sheet(isPresented: $showCamera) {
            CameraPicker { image in
                acceptImage(
                    image,
                    title: Tr("拍摄的图片"),
                    symbol: "camera.fill"
                )
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showPhotos) {
            PhotoPicker { image in
                acceptImage(
                    image,
                    title: Tr("相册图片"),
                    symbol: "photo.fill"
                )
            }
        }
        .fileImporter(
            isPresented: $showFiles,
            allowedContentTypes: [.item],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                readFile(url)
            case .failure:
                onToast(Tr("没有选中文件"))
            }
        }
        .sheet(isPresented: $showVoiceInput) {
            XiaoxingVoiceInputSheet { text in
                composerDraft = XiaoxingComposerDraft(text: text)
                composerFocusToken = UUID()
            }
                .presentationDetents([.height(330)])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showVoiceCall) {
            XiaoxingVoiceCallView(replyHandler: replyHandler)
        }
        .sheet(isPresented: $showSettings) {
            XiaoxingSettingsSheet(
                deepThinking: $deepThinking,
                webSearch: $webSearch,
                replyStyle: $replyStyle
            ) {
                clearAllHistory()
            }
        }
        .sheet(isPresented: $showAgents) {
            XiaoxingAgentPreviewSheet()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showShare) {
            ShareSheet(items: [shareText])
        }
    }

    private func acceptImage(
        _ image: UIImage,
        title: String,
        symbol: String
    ) {
        imageReadTask?.cancel()
        let attachment = XiaoxingPendingAttachment(
            title: title,
            symbol: symbol,
            image: image
        )
        pendingAttachment = attachment
        imageReadTask = Task { @MainActor in
            let text = await Task.detached(priority: .userInitiated) {
                XiaoxingInputExtraction.imageText(from: image)
            }.value
            guard !Task.isCancelled,
                  pendingAttachment?.id == attachment.id
            else { return }
            pendingAttachment?.extractedText = text
            imageReadTask = nil
            if let text, !text.isEmpty {
                onToast(
                    Tr("已识别图片文字") + " · \(text.count) "
                        + Tr("字")
                )
            }
        }
    }

    private func readFile(_ url: URL) {
        fileReadTask?.cancel()
        let title = url.lastPathComponent
        let attachment = XiaoxingPendingAttachment(
            title: title,
            symbol: "doc.fill",
            image: nil
        )
        pendingAttachment = attachment
        fileReadTask = Task { @MainActor in
            let text = await Task.detached(priority: .userInitiated) {
                XiaoxingInputExtraction.fileText(from: url)
            }.value
            guard !Task.isCancelled,
                  pendingAttachment?.id == attachment.id
            else { return }
            pendingAttachment?.extractedText = text
            fileReadTask = nil
            if let text, !text.isEmpty {
                onToast(
                    Tr("已读取文件") + " · \(text.count) "
                        + Tr("字")
                )
            } else {
                onToast(Tr("文件已添加，未能提取正文"))
            }
        }
    }

    private var topBar: some View {
        ZStack {
            HStack(spacing: 8) {
                XiaoxingOrbMark(size: 28)

                VStack(alignment: .leading, spacing: 1) {
                    Text(Tr("小星助手"))
                        .font(systemTextFont(
                            16,
                            .semibold,
                            relativeTo: .headline
                        ))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(
                                serviceConnected
                                    ? Color(hex: 0x34C98A)
                                    : (serviceStatus == Tr("连接异常")
                                       ? Color(hex: 0xFF6B62)
                                    : Color(hex: 0xAEB4BF))
                            )
                            .frame(width: 5.5, height: 5.5)
                        Text(Tr(serviceStatus))
                            .font(systemTextFont(
                                10.5,
                                .medium,
                                relativeTo: .caption2
                            ))
                            .foregroundStyle(C.subLabel)
                            .lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            .frame(maxWidth: min(176, max(130, L.width - 154)))
            .background {
                XiaoxingGlassSurface(
                    interactive: true,
                    clear: true,
                    tint: UIColor(accent).withAlphaComponent(0.10)
                )
            }
            .clipShape(Capsule(style: .continuous))
            .overlay {
                Capsule(style: .continuous)
                    .stroke(
                        Color.white.opacity(
                            scheme == .dark ? 0.16 : 0.64
                        ),
                        lineWidth: 0.55
                    )
            }
            .accessibilityElement(children: .combine)

            HStack(spacing: 2) {
                Button {
                    onClose()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(C.label)
                        .frame(width: 42, height: 42)
                        .contentShape(Circle())
                        .xiaoxingGlass(
                            in: Circle(),
                            interactive: true
                        )
                }
                .buttonStyle(XDesignPressStyle(scale: 0.94))
                .accessibilityLabel(Tr("返回"))

                Spacer(minLength: 0)

                Button {
                    toggleSidebar()
                } label: {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(C.label)
                        .frame(width: 42, height: 42)
                        .contentShape(Circle())
                        .xiaoxingGlass(
                            in: Circle(),
                            interactive: true
                        )
                }
                .buttonStyle(XDesignPressStyle(scale: 0.94))
                .accessibilityLabel(Tr("历史对话"))

                Button {
                    startNewConversation()
                } label: {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 15.5, weight: .semibold))
                        .foregroundStyle(C.label)
                        .frame(width: 42, height: 42)
                        .contentShape(Circle())
                        .xiaoxingGlass(
                            in: Circle(),
                            interactive: true
                        )
                }
                .buttonStyle(XDesignPressStyle(scale: 0.94))
                .accessibilityLabel(Tr("新对话"))
            }
            .padding(.horizontal, 8)
        }
        .frame(height: 50)
    }

    private var conversationArea: some View {
        Group {
            if messages.isEmpty, !waitingReply {
                ScrollView(showsIndicators: false) {
                    welcomeView
                }
                .scrollDismissesKeyboard(.interactively)
            } else {
                XiaoxingMessageTimeline(
                    items: timelineItems,
                    localImages: localImages,
                    liked: likedMessageIDs,
                    disliked: dislikedMessageIDs,
                    dark: scheme == .dark,
                    scrollToBottomToken: timelineScrollToken,
                    onCopy: copyMessage,
                    onRegenerate: regenerateMessage,
                    onLike: toggleLike,
                    onDislike: toggleDislike,
                    onRead: { id in
                        guard let entry = messages.first(where: {
                            $0.id == id
                        }) else { return }
                        speech.speak(entry.text)
                        UIImpactFeedbackGenerator(
                            style: .light
                        ).impactOccurred()
                        onToast(Tr("正在朗读"))
                    },
                    onShare: shareMessage
                )
            }
        }
    }

    private var timelineItems: [XiaoxingTimelineItem] {
        var items = messages.map {
            XiaoxingTimelineItem(
                id: $0.id,
                entry: $0,
                isTyping: false
            )
        }
        if waitingReply {
            items.append(
                XiaoxingTimelineItem(
                    id: XiaoxingTimelineItem.typingID,
                    entry: nil,
                    isTyping: true
                )
            )
        }
        return items
    }

    private var welcomeView: some View {
        VStack(spacing: 0) {
            ZStack {
                XiaoxingGlassSurface(
                    interactive: true,
                    clear: true,
                    tint: UIColor(accent).withAlphaComponent(0.12)
                )
                Circle()
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(
                                    scheme == .dark ? 0.20 : 0.72
                                ),
                                Color.white.opacity(0.06)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.7
                    )
                XiaoxingOrbMark(size: 66)
            }
            .frame(width: 104, height: 104)
            .clipShape(Circle())
            .shadow(
                color: accent.opacity(
                    scheme == .dark ? 0.22 : 0.14
                ),
                radius: 18,
                y: 10
            )

            Text(Tr("Hi，我是小星"))
                .font(systemTextFont(
                    28,
                    .semibold,
                    relativeTo: .title2
                ))
                .foregroundStyle(C.label)
                .padding(.top, 14)

            Text(Tr("今天想聊点什么？"))
                .font(systemTextFont(
                    15,
                    .regular,
                    relativeTo: .body
                ))
                .foregroundStyle(C.subLabel)
                .padding(.top, 5)

            VStack(alignment: .leading, spacing: 11) {
                Text(Tr("常用能力"))
                    .font(systemTextFont(
                        13,
                        .semibold,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(C.subLabel)
                    .padding(.horizontal, 4)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(capabilities) { capability in
                            capabilityButton(capability)
                        }
                    }
                    .padding(.horizontal, 2)
                    .padding(.bottom, 2)
                }
            }
            .padding(.top, 28)

            VStack(alignment: .leading, spacing: 11) {
                Text(Tr("试试这样问我"))
                    .font(systemTextFont(
                        13,
                        .semibold,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(C.subLabel)
                    .padding(.horizontal, 4)

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10)
                    ],
                    spacing: 10
                ) {
                    ForEach(promptIdeas) { idea in
                        promptIdeaButton(idea)
                    }
                }
            }
            .padding(.top, 23)
        }
        .padding(.horizontal, 16)
        .padding(.top, max(22, L.height * 0.055))
        .padding(.bottom, 18)
    }

    private func capabilityButton(
        _ capability: XiaoxingCapability
    ) -> some View {
        Button {
            handleCapability(capability)
        } label: {
            VStack(spacing: 6) {
                Image(systemName: capability.symbol)
                    .font(.system(size: 19, weight: .semibold))
                    .symbolRenderingMode(.monochrome)
                    .foregroundStyle(capability.tint)
                    .frame(width: 48, height: 48)
                    .background {
                        XiaoxingGlassSurface(
                            interactive: true,
                            tint: UIColor(capability.tint)
                        )
                        .clipShape(
                            RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                            )
                        )
                    }
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                        )
                        .stroke(
                            capability.tint.opacity(0.16),
                            lineWidth: 0.55
                        )
                    }
                Text(capability.title)
                    .font(systemTextFont(
                        11.5,
                        .medium,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .frame(width: 70)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.96))
        .accessibilityLabel(
            capability.title + "，" + capability.subtitle
        )
    }

    private func promptIdeaButton(
        _ idea: XiaoxingPromptIdea
    ) -> some View {
        Button {
            composerBlurToken = UUID()
            send(idea.prompt, capability: idea.capability)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: idea.symbol)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(accent)
                Text(idea.title)
                    .font(systemTextFont(
                        13.5,
                        .semibold,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
                Text(idea.subtitle)
                    .font(systemTextFont(
                        11.5,
                        .regular,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
            }
            .padding(12)
            .frame(
                maxWidth: .infinity,
                minHeight: 86,
                alignment: .topLeading
            )
            .background(
                XiaoxingGlassSurface(
                    interactive: true,
                    clear: true,
                    tint: UIColor(accent)
                )
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 18,
                        style: .continuous
                    )
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: 18,
                    style: .continuous
                )
                .stroke(
                    C.hairline.opacity(scheme == .dark ? 0.62 : 0.76),
                    lineWidth: 0.55
                )
            }
        }
        .buttonStyle(XDesignPressStyle(scale: 0.98))
        .accessibilityLabel(idea.title + "，" + idea.subtitle)
    }

    private func messageRow(
        _ entry: XiaoxingChatEntry
    ) -> some View {
        Group {
            if entry.role == "user" {
                HStack(alignment: .top, spacing: 0) {
                    Spacer(minLength: 44)
                    userMessage(entry)
                }
            } else {
                HStack(alignment: .top, spacing: 8) {
                    XiaoxingOrbMark(size: 30)
                    assistantMessage(entry)
                    Spacer(minLength: 20)
                }
            }
        }
    }

    private func userMessage(
        _ entry: XiaoxingChatEntry
    ) -> some View {
        VStack(alignment: .trailing, spacing: 5) {
            VStack(alignment: .trailing, spacing: 7) {
                if let attachment = entry.attachmentTitle {
                    if let image = localImages[entry.id] {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(
                                width: min(
                                    210,
                                    max(160, L.width - 170)
                                ),
                                height: 142
                            )
                            .clipShape(
                                RoundedRectangle(
                                    cornerRadius: 15,
                                    style: .continuous
                                )
                            )
                            .overlay {
                                RoundedRectangle(
                                    cornerRadius: 15,
                                    style: .continuous
                                )
                                .stroke(
                                    Color.white.opacity(0.30),
                                    lineWidth: 0.6
                                )
                            }
                    } else {
                        HStack(spacing: 6) {
                            Image(systemName: "paperclip")
                                .font(.system(size: 11, weight: .semibold))
                            Text(attachment)
                                .font(systemTextFont(
                                    12,
                                    .medium,
                                    relativeTo: .caption1
                                ))
                                .lineLimit(1)
                        }
                        .foregroundStyle(.white.opacity(0.92))
                        .padding(.horizontal, 9)
                        .frame(height: 26)
                        .background(
                            Color.white.opacity(0.16),
                            in: Capsule()
                        )
                    }
                }
                Text(entry.text)
                    .font(systemTextFont(
                        16,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.trailing)
                    .textSelection(.enabled)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background {
                ZStack {
                    XiaoxingGlassSurface(
                        interactive: false,
                        clear: true,
                        tint: UIColor(accent).withAlphaComponent(
                            scheme == .dark ? 0.32 : 0.24
                        )
                    )
                    LinearGradient(
                        colors: [
                            accent.opacity(0.84),
                            accentEnd.opacity(0.74)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: 20,
                    bottomLeadingRadius: 20,
                    bottomTrailingRadius: 6,
                    topTrailingRadius: 20,
                    style: .continuous
                )
            )
            .overlay {
                UnevenRoundedRectangle(
                    topLeadingRadius: 20,
                    bottomLeadingRadius: 20,
                    bottomTrailingRadius: 6,
                    topTrailingRadius: 20,
                    style: .continuous
                )
                .stroke(
                    Color.white.opacity(
                        scheme == .dark ? 0.20 : 0.34
                    ),
                    lineWidth: 0.65
                )
            }

            Text(Self.shortTime(entry.at))
                .font(.system(size: 10.5, weight: .regular))
                .foregroundStyle(C.subLabel.opacity(0.72))
        }
    }

    private func assistantMessage(
        _ entry: XiaoxingChatEntry
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let capability = entry.capability,
               !capability.isEmpty {
                HStack(spacing: 5) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 9, weight: .semibold))
                    Text(capability)
                        .font(.system(size: 10.5, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(accent)
                .padding(.horizontal, 8)
                .frame(height: 23)
                .background(
                    accent.opacity(scheme == .dark ? 0.16 : 0.08),
                    in: Capsule()
                )
            }

            if let attachment = entry.attachmentTitle {
                HStack(spacing: 6) {
                    Image(systemName: "paperclip")
                    Text(attachment)
                        .lineLimit(1)
                }
                .font(systemTextFont(
                    12,
                    .medium,
                    relativeTo: .caption1
                ))
                .foregroundStyle(C.subLabel)
                .padding(.horizontal, 10)
                .frame(height: 28)
                .background(C.fieldBg, in: Capsule())
            }

            Text(entry.text)
                .font(systemTextFont(
                    16,
                    .regular,
                    relativeTo: .body
                ))
                .foregroundStyle(C.label)
                .lineSpacing(3)
                .textSelection(.enabled)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background {
                    ZStack {
                        XiaoxingGlassSurface(
                            interactive: false,
                            clear: true,
                            tint: UIColor(
                                red: 0.68,
                                green: 0.76,
                                blue: 1.0,
                                alpha: scheme == .dark ? 0.12 : 0.08
                            )
                        )
                        C.cardBg.opacity(
                            scheme == .dark ? 0.56 : 0.66
                        )
                    }
                }
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: 6,
                        bottomLeadingRadius: 20,
                        bottomTrailingRadius: 20,
                        topTrailingRadius: 20,
                        style: .continuous
                    )
                )
                .overlay {
                    UnevenRoundedRectangle(
                        topLeadingRadius: 6,
                        bottomLeadingRadius: 20,
                        bottomTrailingRadius: 20,
                        topTrailingRadius: 20,
                        style: .continuous
                    )
                    .stroke(
                        Color.white.opacity(
                            scheme == .dark ? 0.14 : 0.56
                        ),
                        lineWidth: 0.55
                    )
                }

            HStack(spacing: 0) {
                XiaoxingMessageActionButton(
                    symbol: "doc.on.doc",
                    label: Tr("复制")
                ) {
                    UIPasteboard.general.string = entry.text
                    onToast(Tr("已复制"))
                }
                XiaoxingMessageActionButton(
                    symbol: "arrow.clockwise",
                    label: Tr("重新生成")
                ) {
                    regenerate(entry)
                }
                XiaoxingMessageActionButton(
                    symbol: likedMessageIDs.contains(entry.id)
                        ? "hand.thumbsup.fill"
                        : "hand.thumbsup",
                    label: Tr("有帮助"),
                    active: likedMessageIDs.contains(entry.id)
                ) {
                    toggleLike(entry.id)
                }
                XiaoxingMessageActionButton(
                    symbol: dislikedMessageIDs.contains(entry.id)
                        ? "hand.thumbsdown.fill"
                        : "hand.thumbsdown",
                    label: Tr("还需改进"),
                    active: dislikedMessageIDs.contains(entry.id)
                ) {
                    toggleDislike(entry.id)
                }
                XiaoxingMessageActionButton(
                    symbol: "speaker.wave.2",
                    label: Tr("朗读")
                ) {
                    speech.speak(entry.text)
                    onToast(Tr("正在朗读"))
                }
                XiaoxingMessageActionButton(
                    symbol: "square.and.arrow.up",
                    label: Tr("分享")
                ) {
                    shareText = entry.text
                    showShare = true
                }
            }
            .padding(.leading, 2)
        }
    }

    private var typingRow: some View {
        HStack(spacing: 8) {
            XiaoxingOrbMark(size: 30)
            HStack(spacing: 8) {
                XiaoxingTypingIndicator()
                Text(Tr("小星正在准备"))
                    .font(systemTextFont(
                        12.5,
                        .regular,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(C.subLabel)
            }
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background {
                XiaoxingGlassSurface(
                    interactive: false,
                    clear: true
                )
            }
            .clipShape(Capsule(style: .continuous))
            .overlay {
                Capsule(style: .continuous)
                    .stroke(
                        C.hairline.opacity(0.7),
                        lineWidth: 0.55
                    )
            }
            Spacer(minLength: 0)
        }
    }

    private var composer: some View {
        XiaoxingComposerView(
            draft: composerDraft,
            clearToken: composerClearToken,
            focusToken: composerFocusToken,
            blurToken: composerBlurToken,
            pendingAttachment: pendingAttachment,
            selectedCapability: selectedCapability,
            deepThinking: deepThinking,
            webSearch: webSearch,
            waitingReply: waitingReply,
            compact: compactComposer,
            onToggleDeepThinking: toggleDeepThinking,
            onToggleWebSearch: toggleWebSearch,
            onOpenTools: { showTools = true },
            onOpenVoice: { showVoiceInput = true },
            onSend: { value in send(value) },
            onStop: stopGenerating,
            onRemoveAttachment: { pendingAttachment = nil }
        )
    }

    private var sidebarOverlay: some View {
        ZStack(alignment: .leading) {
            Color.black.opacity(0.22)
                .ignoresSafeArea()
                .transition(.opacity)
                .onTapGesture {
                    toggleSidebar(false)
                }

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    XiaoxingOrbMark(size: 34)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(Tr("小星助手"))
                            .font(systemTextFont(
                                17,
                                .semibold,
                                relativeTo: .headline
                            ))
                            .foregroundStyle(C.label)
                        Text(Tr("对话记录"))
                            .font(.system(size: 11))
                            .foregroundStyle(C.subLabel)
                    }
                    Spacer(minLength: 0)
                    Button {
                        toggleSidebar(false)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(C.label)
                            .frame(width: 36, height: 36)
                            .xiaoxingGlass(
                                in: Circle(),
                                interactive: true
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("关闭"))
                }
                .padding(.horizontal, 16)
                .padding(.top, L.safeTop + 10)
                .padding(.bottom, 14)

                Button {
                    startNewConversation()
                    toggleSidebar(false)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 14, weight: .semibold))
                        Text(Tr("新对话"))
                            .font(systemTextFont(
                                14.5,
                                .semibold,
                                relativeTo: .body
                            ))
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(accent)
                    .padding(.horizontal, 13)
                    .frame(height: 46)
                    .background {
                        ZStack {
                            XiaoxingGlassSurface(
                                interactive: true,
                                clear: true,
                                tint: UIColor(accent).withAlphaComponent(
                                    scheme == .dark ? 0.18 : 0.10
                                )
                            )
                            accent.opacity(
                                scheme == .dark ? 0.12 : 0.06
                            )
                        }
                    }
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 15,
                            style: .continuous
                        )
                    )
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 15,
                            style: .continuous
                        )
                        .stroke(accent.opacity(0.22), lineWidth: 0.55)
                    }
                }
                .buttonStyle(XDesignPressStyle(scale: 0.98))
                .padding(.horizontal, 14)

                HStack {
                    Text(Tr("最近对话"))
                        .font(systemTextFont(
                            12.5,
                            .semibold,
                            relativeTo: .footnote
                        ))
                        .foregroundStyle(C.subLabel)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)
                .padding(.bottom, 8)

                if conversations.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 22, weight: .regular))
                            .foregroundStyle(C.subLabel.opacity(0.62))
                        Text(Tr("还没有本地对话"))
                            .font(systemTextFont(
                                13.5,
                                .medium,
                                relativeTo: .subheadline
                            ))
                            .foregroundStyle(C.label)
                        Text(Tr("开始聊天后会自动保存在这里"))
                            .font(.system(size: 11.5))
                            .foregroundStyle(C.subLabel)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 50)
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 4) {
                            ForEach(conversations) { conversation in
                                conversationRow(conversation)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.bottom, 12)
                    }
                }

                Spacer(minLength: 0)

                VStack(spacing: 0) {
                    HairLine()
                        .padding(.horizontal, 14)
                    sidebarAction(
                        title: Tr("智能体广场"),
                        symbol: "person.2.fill"
                    ) {
                        toggleSidebar(false)
                        DispatchQueue.main.asyncAfter(
                            deadline: .now() + 0.22
                        ) {
                            showAgents = true
                        }
                    }
                    sidebarAction(
                        title: Tr("对话设置"),
                        symbol: "gearshape.fill"
                    ) {
                        toggleSidebar(false)
                        DispatchQueue.main.asyncAfter(
                            deadline: .now() + 0.22
                        ) {
                            showSettings = true
                        }
                    }
                }
                .padding(.bottom, max(8, L.safeBottom))
            }
            .frame(
                width: min(310, max(272, L.width * 0.78)),
                alignment: .leading
            )
            .frame(maxHeight: .infinity)
            .background {
                XiaoxingGlassSurface(clear: true)
                    .ignoresSafeArea()
            }
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: 0,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 30,
                    topTrailingRadius: 30,
                    style: .continuous
                )
            )
            .overlay(alignment: .trailing) {
                Rectangle()
                    .fill(Color.white.opacity(0.20))
                    .frame(width: 0.5)
            }
            .shadow(
                color: Color.black.opacity(0.12),
                radius: 18,
                x: 6
            )
            .transition(.move(edge: .leading))
        }
        .zIndex(10)
    }

    private func conversationRow(
        _ conversation: XiaoxingConversation
    ) -> some View {
        let selected = conversation.id == currentConversationID
        return HStack(spacing: 8) {
            Button {
                openConversation(conversation)
                toggleSidebar(false)
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: "bubble.left.fill")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(selected ? accent : C.subLabel)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(conversation.title)
                            .font(systemTextFont(
                                14,
                                .medium,
                                relativeTo: .body
                            ))
                            .foregroundStyle(C.label)
                            .lineLimit(1)
                        Text(Self.historyTime(conversation.updatedAt))
                            .font(.system(size: 10.5))
                            .foregroundStyle(C.subLabel)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
                .frame(height: 52)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Menu {
                Button(role: .destructive) {
                    deleteConversation(conversation.id)
                } label: {
                    Label(Tr("删除"), systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(C.subLabel)
                    .frame(width: 30, height: 44)
                    .contentShape(Rectangle())
            }
        }
        .padding(.trailing, 3)
        .background(
            selected
                ? accent.opacity(scheme == .dark ? 0.16 : 0.085)
                : Color.clear,
            in: RoundedRectangle(
                cornerRadius: 14,
                style: .continuous
            )
        )
        .contextMenu {
            Button(role: .destructive) {
                deleteConversation(conversation.id)
            } label: {
                Label(Tr("删除对话"), systemImage: "trash")
            }
        }
    }

    private func sidebarAction(
        title: String,
        symbol: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(C.subLabel)
                    .frame(width: 28)
                Text(title)
                    .font(systemTextFont(
                        14.5,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(C.label)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.68))
            }
            .padding(.horizontal, 16)
            .frame(height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func toggleSidebar(_ value: Bool? = nil) {
        let next = value ?? !showSidebar
        withAnimation(
            reduceMotion ? nil : .easeOut(duration: 0.20)
        ) {
            showSidebar = next
        }
        if next {
            composerBlurToken = UUID()
        }
    }

    private func loadHistory() {
        conversations = XiaoxingHistoryStore.load(userId: myId)
    }

    private func commitCurrentConversation() {
        guard !messages.isEmpty else { return }
        if currentConversationID == nil {
            currentConversationID = UUID()
        }
        guard let id = currentConversationID else { return }
        let userText = messages.first(where: { $0.role == "user" })?.text
            ?? Tr("新对话")
        let title = String(
            userText
                .replacingOccurrences(of: "\n", with: " ")
                .prefix(18)
        )
        let conversation = XiaoxingConversation(
            id: id,
            title: title.isEmpty ? Tr("新对话") : title,
            messages: messages,
            updatedAt: Date()
        )
        conversations.removeAll { $0.id == id }
        conversations.insert(conversation, at: 0)
        conversations = Array(conversations.prefix(24))
        XiaoxingHistoryStore.save(conversations, userId: myId)
    }

    private func startNewConversation() {
        UISelectionFeedbackGenerator().selectionChanged()
        commitCurrentConversation()
        replyTask?.cancel()
        replyTask = nil
        speech.stop()
        waitingReply = false
        currentConversationID = nil
        messages = []
        localImages.removeAll()
        composerClearToken = UUID()
        timelineScrollToken = UUID()
        pendingAttachment = nil
        fileReadTask?.cancel()
        fileReadTask = nil
        imageReadTask?.cancel()
        imageReadTask = nil
        selectedCapability = nil
        deepThinking = false
        webSearch = false
        likedMessageIDs.removeAll()
        dislikedMessageIDs.removeAll()
    }

    private func openConversation(
        _ conversation: XiaoxingConversation
    ) {
        commitCurrentConversation()
        replyTask?.cancel()
        replyTask = nil
        speech.stop()
        waitingReply = false
        currentConversationID = conversation.id
        messages = conversation.messages
        likedMessageIDs = Set(
            conversation.messages.compactMap {
                $0.feedback == "like" ? $0.id : nil
            }
        )
        dislikedMessageIDs = Set(
            conversation.messages.compactMap {
                $0.feedback == "dislike" ? $0.id : nil
            }
        )
        composerClearToken = UUID()
        pendingAttachment = nil
        fileReadTask?.cancel()
        fileReadTask = nil
        imageReadTask?.cancel()
        imageReadTask = nil
        selectedCapability = nil
        localImages.removeAll()
        timelineScrollToken = UUID()
    }

    private func deleteConversation(_ id: UUID) {
        conversations.removeAll { $0.id == id }
        XiaoxingHistoryStore.save(conversations, userId: myId)
        if currentConversationID == id {
            currentConversationID = nil
            messages = []
            localImages.removeAll()
            waitingReply = false
            replyTask?.cancel()
            replyTask = nil
            composerClearToken = UUID()
            timelineScrollToken = UUID()
        }
    }

    private func clearAllHistory() {
        replyTask?.cancel()
        replyTask = nil
        speech.stop()
        waitingReply = false
        conversations = []
        currentConversationID = nil
        messages = []
        localImages.removeAll()
        composerClearToken = UUID()
        timelineScrollToken = UUID()
        XiaoxingHistoryStore.save([], userId: myId)
        onToast(Tr("本地对话已清空"))
    }

    private func handleCapability(
        _ capability: XiaoxingCapability
    ) {
        UISelectionFeedbackGenerator().selectionChanged()
        switch capability.id {
        case "deep":
            toggleDeepThinking()
            composerFocusToken = UUID()
        case "search":
            toggleWebSearch()
            composerFocusToken = UUID()
        case "camera":
            showCamera = true
        case "image":
            onToast(Tr("图片生成暂未接入"))
        case "writing":
            selectedCapability = Tr("帮我写作")
            composerDraft = XiaoxingComposerDraft(
                text: Tr("帮我写一段") + " "
            )
        case "file":
            showFiles = true
        case "translate":
            selectedCapability = Tr("翻译")
            composerDraft = XiaoxingComposerDraft(
                text: Tr("帮我翻译：") + " "
            )
        case "tutor":
            selectedCapability = Tr("学习辅导")
            composerDraft = XiaoxingComposerDraft(
                text: Tr("请用一个例子讲清楚") + " "
            )
        case "video":
            onToast(Tr("视频生成暂未接入"))
        case "agents":
            showAgents = true
        default:
            composerFocusToken = UUID()
        }
    }

    private func toggleDeepThinking() {
        deepThinking.toggle()
        if deepThinking {
            selectedCapability = Tr("深度思考")
        } else if selectedCapability == Tr("深度思考") {
            selectedCapability = nil
        }
    }

    private func toggleWebSearch() {
        webSearch.toggle()
        if webSearch {
            selectedCapability = Tr("AI 搜索")
        } else if selectedCapability == Tr("AI 搜索") {
            selectedCapability = nil
        }
    }

    private func send(
        _ rawText: String,
        capability overrideCapability: String? = nil
    ) {
        guard !waitingReply else { return }
        if fileReadTask != nil || imageReadTask != nil {
            onToast(Tr("正在读取内容，请稍候"))
            return
        }
        let content = rawText
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let attachment = pendingAttachment
        guard !content.isEmpty || attachment != nil else { return }
        let capability = overrideCapability ?? selectedCapability
        let visibleText = content.isEmpty
            ? Tr("请看看这个内容")
            : content

        if currentConversationID == nil {
            currentConversationID = UUID()
        }
        let entryID = UUID()
        withAnimation(
            reduceMotion ? nil : .easeOut(duration: 0.16)
        ) {
            messages.append(
                XiaoxingChatEntry(
                    id: entryID,
                    role: "user",
                    text: visibleText,
                    at: Date(),
                    capability: nil,
                    attachmentTitle: attachment?.title,
                    attachmentText: attachment?.extractedText
                )
            )
        }
        if let image = attachment?.image {
            localImages[entryID] = image
        }
        timelineScrollToken = UUID()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        pendingAttachment = nil
        selectedCapability = nil
        commitCurrentConversation()
        startDemoReply(
            to: visibleText,
            capability: capability,
            attachmentTitle: attachment?.title,
            attachmentText: attachment?.extractedText
        )
    }

    private func startDemoReply(
        to text: String,
        capability: String?,
        attachmentTitle: String?,
        attachmentText: String?
    ) {
        replyTask?.cancel()
        waitingReply = true
        let deep = deepThinking
        let search = webSearch
        let style = replyStyle
        let capabilityLabel = replyCapabilityLabel(
            deepThinking: deep,
            webSearch: search,
            selected: capability
        )
        let recentMessages = Array(messages.suffix(19))
        let currentUserID = recentMessages.last(where: {
            $0.role == "user"
        })?.id
        let turns = recentMessages.map { entry in
            var content = entry.text
            if entry.id != currentUserID,
               let attachmentText = entry.attachmentText,
               !attachmentText.isEmpty {
                content += "\n\n"
                    + Tr("附件正文：")
                    + "\n"
                    + attachmentText
            }
            return XiaoxingServiceTurn(
                role: entry.role == "assistant" ? "assistant" : "user",
                content: content
            )
        }
        let handler = replyHandler
        let localReply = demoReply(
            for: text,
            capability: capability,
            attachmentTitle: attachmentTitle,
            deepThinking: deep,
            webSearch: search,
            style: style
        )
        replyTask = Task { @MainActor in
            let answer: String
            if let handler {
                serviceStatus = Tr("连接中")
                serviceConnected = false
                do {
                    answer = try await handler(
                        turns,
                        deep,
                        search,
                        style,
                        capability,
                        attachmentTitle,
                        attachmentText
                    )
                    guard !Task.isCancelled else { return }
                    serviceStatus = Tr("在线")
                    serviceConnected = true
                } catch {
                    guard !Task.isCancelled else { return }
                    serviceStatus = Tr("连接异常")
                    serviceConnected = false
                    let reason = (error as? LocalizedError)?
                        .errorDescription
                        ?? error.localizedDescription
                    answer = Tr("这次没有连接上小星服务")
                        + "\n\n"
                        + reason
                        + "\n\n"
                        + Tr("请检查网络后点“重新生成”。")
                }
            } else {
                try? await Task.sleep(nanoseconds: 420_000_000)
                guard !Task.isCancelled else { return }
                serviceStatus = Tr("本地预览")
                serviceConnected = false
                answer = localReply
            }
            withAnimation(
                reduceMotion ? nil : .easeOut(duration: 0.18)
            ) {
                messages.append(
                    XiaoxingChatEntry(
                        id: UUID(),
                        role: "assistant",
                        text: answer,
                        at: Date(),
                        capability: capabilityLabel,
                        attachmentTitle: nil
                    )
                )
            }
            waitingReply = false
            commitCurrentConversation()
            if serviceConnected {
                SystemHaptics.soft()
            }
        }
    }

    private func stopGenerating() {
        replyTask?.cancel()
        replyTask = nil
        waitingReply = false
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func regenerate(_ entry: XiaoxingChatEntry) {
        guard entry.role == "assistant",
              let index = messages.firstIndex(where: { $0.id == entry.id })
        else { return }
        let sourceText = messages[..<index]
            .last(where: { $0.role == "user" })?.text
            ?? Tr("继续")
        let sourceEntry = messages[..<index]
            .last(where: { $0.role == "user" })
        messages.remove(at: index)
        commitCurrentConversation()
        startDemoReply(
            to: sourceText,
            capability: entry.capability,
            attachmentTitle: sourceEntry?.attachmentTitle,
            attachmentText: sourceEntry?.attachmentText
        )
    }

    private func copyMessage(_ id: UUID) {
        guard let entry = messages.first(where: { $0.id == id }) else {
            return
        }
        UIPasteboard.general.string = entry.text
        onToast(Tr("已复制"))
    }

    private func regenerateMessage(_ id: UUID) {
        guard let entry = messages.first(where: { $0.id == id }) else {
            return
        }
        regenerate(entry)
        timelineScrollToken = UUID()
    }

    private func shareMessage(_ id: UUID) {
        guard let entry = messages.first(where: { $0.id == id }) else {
            return
        }
        shareText = entry.text
        showShare = true
    }

    private func toggleLike(_ id: UUID) {
        let next = likedMessageIDs.contains(id) ? nil : "like"
        setFeedback(next, for: id)
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func toggleDislike(_ id: UUID) {
        let next = dislikedMessageIDs.contains(id) ? nil : "dislike"
        setFeedback(next, for: id)
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func setFeedback(
        _ feedback: String?,
        for id: UUID
    ) {
        guard let index = messages.firstIndex(where: {
            $0.id == id && $0.role == "assistant"
        }) else { return }
        messages[index].feedback = feedback
        if feedback == "like" {
            likedMessageIDs.insert(id)
            dislikedMessageIDs.remove(id)
        } else if feedback == "dislike" {
            dislikedMessageIDs.insert(id)
            likedMessageIDs.remove(id)
        } else {
            likedMessageIDs.remove(id)
            dislikedMessageIDs.remove(id)
        }
        commitCurrentConversation()
    }

    private func demoReply(
        for text: String,
        capability: String?,
        attachmentTitle: String?,
        deepThinking: Bool,
        webSearch: Bool,
        style: Int
    ) -> String {
        var lines: [String] = []
        let normalized = text.lowercased()
        let selected = capability ?? ""
        if deepThinking {
            lines.append(
                Tr("已开启深度思考：我先按“目标、关键点、执行顺序”拆开回答。")
            )
        }
        if webSearch {
            lines.append(
                Tr("已选择联网搜索：正式联网后会补充来源、时间和交叉验证结果。")
            )
        }
        if let attachmentTitle, !attachmentTitle.isEmpty {
            lines.append(
                Tr("已收到附件")
                    + "：\(attachmentTitle)。"
                    + Tr("我会优先提取概览、关键信息、风险点和下一步。")
            )
        }
        if let capability, !capability.isEmpty {
            lines.append(
                Tr("当前方向") + "：\(capability)。"
            )
        }

        var body: [String]
        if selected.contains("写作")
            || normalized.contains("写")
            || normalized.contains("文案")
            || normalized.contains("介绍") {
            body = [
                Tr("先说结论：好的文本不是堆信息，而是让对方更快记住你。"),
                "",
                Tr("建议按这个结构展开："),
                Tr("1. 开场：用一句话说明你是谁、正在做什么。"),
                Tr("2. 核心：保留两到三个最有辨识度的特点或经历。"),
                Tr("3. 收束：说明你希望对方记住什么，或下一步可以聊什么。"),
                "",
                Tr("表达上尽量少用形容词，多放具体场景和结果，读起来会更自然。")
            ]
        } else if selected.contains("学习")
            || normalized.contains("概念")
            || normalized.contains("学习") {
            body = [
                Tr("先用一句话定义：它是在什么场景下，用什么办法，解决什么问题。"),
                "",
                Tr("可以分三步理解："),
                Tr("1. 它解决的真实问题是什么。"),
                Tr("2. 它的核心结构或运行方式是什么。"),
                Tr("3. 放到一个生活例子里，它会发生什么。"),
                "",
                Tr("最后再记一个边界：它在什么情况下不适用。这样比只背定义更牢。")
            ]
        } else if selected.contains("翻译")
            || normalized.contains("翻译") {
            body = [
                Tr("翻译前最好先确认三件事：使用场景、对象身份、希望的语气。"),
                "",
                Tr("我会按三层处理："),
                Tr("1. 先保证原意、数字和专有名词准确。"),
                Tr("2. 再调整语序，让目标语言像自然表达而不是逐字替换。"),
                Tr("3. 最后按正式、日常或简洁风格给出可选版本。"),
                "",
                Tr("把原文贴过来，并告诉我用于聊天、邮件还是公开表达即可。")
            ]
        } else if normalized.contains("计划")
            || normalized.contains("安排")
            || normalized.contains("怎么开始") {
            body = [
                Tr("先把目标写成一句可检查的话，再把大目标拆成三个阶段："),
                "",
                Tr("1. 准备：确认时间、资源、限制和最重要的结果。"),
                Tr("2. 执行：每次只推进一个最小步骤，完成后再进入下一步。"),
                Tr("3. 复盘：检查哪里卡住，下一轮只改最关键的一个问题。"),
                "",
                Tr("这样安排会比一次性列很多任务更容易执行，也不容易中途放弃。")
            ]
        } else if attachmentTitle != nil {
            body = [
                Tr("针对这份内容，我建议按四层来读："),
                "",
                Tr("1. 概览：它主要讨论什么，结论倾向哪一边。"),
                Tr("2. 关键信息：数字、时间、人物、条件和限制。"),
                Tr("3. 风险点：缺失信息、前后矛盾或需要核实的地方。"),
                Tr("4. 下一步：可以直接执行的动作，以及还需要谁确认。"),
                "",
                Tr("正式解析能力接入后，我会把原文依据和结论分开标注，避免误读。")
            ]
        } else {
            body = [
                Tr("我先给你一个完整但不过度展开的回答："),
                "",
                Tr("1. 核心判断：先抓住问题里最关键的限制，不要同时优化所有目标。"),
                Tr("2. 推荐做法：从一个能立刻验证的小步骤开始，再根据结果调整。"),
                Tr("3. 常见误区：只追求表面热闹，忽略稳定性、层级或真实体验。"),
                "",
                Tr("你如果补充目标、对象和限制条件，我还能把方案继续收紧。")
            ]
        }

        if style == 2 {
            body.append("")
            body.append(
                Tr("再补充一个更完整的视角：把“现在要做什么”和“以后怎么维护”分开考虑。前者决定能不能完成，后者决定能不能长期保持质量。")
            )
            body.append(
                Tr("如果你给我一个具体例子，我可以按同样的结构继续展开，并给出更细的步骤。")
            )
        } else if style == 0 {
            body = Array(body.prefix(4))
            body.append(Tr("需要的话，我可以继续展开成更细的步骤。"))
        } else {
            body.append("")
            body.append(
                Tr("如果你愿意，可以继续告诉我使用场景或你最在意的一点，我会沿着这个方向细化。")
            )
        }
        lines.append(contentsOf: body)
        lines.append(
            Tr("小星助手目前是本地界面预览，智能体尚未接入；你的问题已经保留在当前对话里。")
        )
        return lines.joined(separator: "\n")
    }

    private func replyCapabilityLabel(
        deepThinking: Bool,
        webSearch: Bool,
        selected: String?
    ) -> String? {
        var items: [String] = []
        if deepThinking { items.append(Tr("深度思考")) }
        if webSearch { items.append(Tr("联网搜索")) }
        if let selected, !selected.isEmpty {
            for part in selected.components(separatedBy: " · ")
            where !part.isEmpty && !items.contains(part) {
                items.append(part)
            }
        }
        return items.isEmpty ? nil : items.joined(separator: " · ")
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
            if reduceMotion {
                proxy.scrollTo("xiaoxing-bottom", anchor: .bottom)
            } else {
                withAnimation(.easeOut(duration: 0.18)) {
                    proxy.scrollTo("xiaoxing-bottom", anchor: .bottom)
                }
            }
        }
    }

    private static let clockFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let monthDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateFormat = "M月d日"
        return formatter
    }()

    private static let fullDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateFormat = "yyyy/M/d"
        return formatter
    }()

    private static func shortTime(_ date: Date) -> String {
        clockFormatter.string(from: date)
    }

    private static func historyTime(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return clockFormatter.string(from: date)
        } else if calendar.isDate(
            date,
            equalTo: Date(),
            toGranularity: .year
        ) {
            return monthDayFormatter.string(from: date)
        } else {
            return fullDateFormatter.string(from: date)
        }
    }
}

private struct XiaoxingComposerView: View {
    @Environment(\.colorScheme) private var scheme

    @StateObject private var bridge = XiaoxingComposerBridge()
    @State private var inputHeight: CGFloat = 26

    let draft: XiaoxingComposerDraft?
    let clearToken: UUID
    let focusToken: UUID
    let blurToken: UUID
    let pendingAttachment: XiaoxingPendingAttachment?
    let selectedCapability: String?
    let deepThinking: Bool
    let webSearch: Bool
    let waitingReply: Bool
    let compact: Bool
    let onToggleDeepThinking: () -> Void
    let onToggleWebSearch: () -> Void
    let onOpenTools: () -> Void
    let onOpenVoice: () -> Void
    let onSend: (String) -> Void
    let onStop: () -> Void
    let onRemoveAttachment: () -> Void

    private let accent = Color(hex: 0x5668FF)
    private let inputTint = UIColor(
        red: 0x56 / 255,
        green: 0x68 / 255,
        blue: 1,
        alpha: 1
    )

    private var inputFont: UIFont {
        let preferred: CGFloat = 16
        let scaled = UIFontMetrics(forTextStyle: .body).scaledValue(
            for: preferred
        )
        return .systemFont(ofSize: scaled.rounded(), weight: .regular)
    }

    private var inputMinHeight: CGFloat {
        ceil(inputFont.lineHeight) + 2
    }

    private var placeholder: String {
        if let selectedCapability {
            return Tr("向小星提问") + " · " + selectedCapability
        }
        return Tr("发消息或输入你想问的…")
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 9) {
                if let attachment = pendingAttachment {
                    attachmentRow(attachment)
                }

                ZStack(alignment: .topLeading) {
                    XiaoxingComposerPlaceholder(
                        bridge: bridge,
                        text: placeholder
                    )
                    XiaoxingComposerTextField(
                        bridge: bridge,
                        font: inputFont,
                        tintColor: inputTint,
                        textColor: UIColor(C.label),
                        minHeight: inputMinHeight,
                        maxHeight: 112,
                        onHeightChange: { next in
                            if abs(next - inputHeight) > 0.5 {
                                inputHeight = next
                            }
                        },
                        onSubmit: submit
                    )
                    .frame(height: inputHeight)
                }
                .padding(.horizontal, 2)
                .frame(minHeight: inputMinHeight)

                HStack(spacing: 6) {
                    Button {
                        bridge.blur()
                        onOpenTools()
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(C.label)
                            .frame(width: 34, height: 34)
                            .xiaoxingGlass(
                                in: Circle(),
                                interactive: true
                            )
                    }
                    .buttonStyle(XDesignPressStyle(scale: 0.94))
                    .accessibilityLabel(Tr("添加内容"))

                    toggle(
                        title: Tr("深度思考"),
                        symbol: "brain.head.profile",
                        active: deepThinking,
                        action: onToggleDeepThinking
                    )

                    toggle(
                        title: Tr("联网搜索"),
                        symbol: "globe",
                        active: webSearch,
                        action: onToggleWebSearch
                    )

                    Spacer(minLength: 0)

                    Button {
                        bridge.blur()
                        onOpenVoice()
                    } label: {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(C.label)
                            .frame(width: 34, height: 34)
                            .xiaoxingGlass(
                                in: Circle(),
                                interactive: true
                            )
                    }
                    .buttonStyle(XDesignPressStyle(scale: 0.94))
                    .accessibilityLabel(Tr("语音输入"))

                    XiaoxingComposerSendButton(
                        bridge: bridge,
                        waitingReply: waitingReply,
                        hasAttachment: pendingAttachment != nil,
                        onStop: onStop,
                        onSend: submit
                    )
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background {
                XiaoxingGlassSurface(
                    tint: UIColor(accent).withAlphaComponent(0.18)
                )
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 28,
                        style: .continuous
                    )
                )
            }
            .overlay {
                RoundedRectangle(
                    cornerRadius: 28,
                    style: .continuous
                )
                .stroke(
                    Color.white.opacity(
                        scheme == .dark ? 0.16 : 0.64
                    ),
                    lineWidth: 0.55
                )
            }
            .overlay(alignment: .top) {
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(
                                    scheme == .dark ? 0.16 : 0.48
                                ),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 128, height: 10)
                    .offset(y: 3)
                    .allowsHitTesting(false)
            }
            .shadow(
                color: accent.opacity(
                    scheme == .dark ? 0.18 : 0.12
                ),
                radius: 18,
                y: 8
            )
            .padding(.horizontal, 12)
            .padding(.top, 6)
            .padding(.bottom, 10)

            Text(Tr("本地界面预览 · 暂未接入智能体"))
                .font(.system(size: 10.5, weight: .regular))
                .foregroundStyle(C.subLabel.opacity(0.78))
                .padding(.horizontal, 10)
                .frame(height: 22)
                .xiaoxingGlass(
                    in: Capsule(style: .continuous),
                    clear: true
                )
                .padding(.bottom, 7)
        }
        .background {
            LinearGradient(
                colors: [
                    C.pageBg.opacity(0),
                    C.pageBg.opacity(0.90),
                    C.pageBg
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        }
        .onChange(of: draft?.id) { _ in
            guard let draft else { return }
            bridge.setText(draft.text, focus: true)
        }
        .onChange(of: clearToken) { _ in
            bridge.setText("", focus: false)
        }
        .onChange(of: focusToken) { _ in
            bridge.focus()
        }
        .onChange(of: blurToken) { _ in
            bridge.blur()
        }
    }

    private func submit() {
        guard !waitingReply else { return }
        let value = bridge.text
        let trimmed = value.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !trimmed.isEmpty || pendingAttachment != nil else { return }
        bridge.setText("", focus: true)
        onSend(value)
    }

    private func toggle(
        title: String,
        symbol: String,
        active: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 10.5, weight: .semibold))
                if !compact {
                    Text(title)
                        .font(.system(size: 11.5, weight: .semibold))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(active ? accent : C.subLabel)
            .padding(.horizontal, compact ? 7 : 9)
            .frame(height: 32)
            .background(
                active
                    ? accent.opacity(scheme == .dark ? 0.18 : 0.10)
                    : Color.clear,
                in: Capsule(style: .continuous)
            )
            .overlay {
                Capsule(style: .continuous)
                    .stroke(
                        active
                            ? accent.opacity(0.36)
                            : C.hairline.opacity(0.76),
                        lineWidth: 0.55
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private func attachmentRow(
        _ attachment: XiaoxingPendingAttachment
    ) -> some View {
        HStack(spacing: 8) {
            Group {
                if let image = attachment.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: attachment.symbol)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(accent)
                }
            }
            .frame(width: 34, height: 34)
            .clipShape(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
            )
            .background(
                C.fieldBg,
                in: RoundedRectangle(cornerRadius: 9, style: .continuous)
            )

            Text(attachment.title)
                .font(systemTextFont(
                    12.5,
                    .medium,
                    relativeTo: .footnote
                ))
                .foregroundStyle(C.label)
                .lineLimit(1)

            Spacer(minLength: 0)

            Button(action: onRemoveAttachment) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(C.subLabel)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("移除附件"))
        }
        .padding(.leading, 5)
        .padding(.trailing, 4)
        .frame(height: 44)
        .background(
            C.fieldBg.opacity(0.74),
            in: RoundedRectangle(
                cornerRadius: 14,
                style: .continuous
            )
        )
    }
}

private struct XiaoxingToolSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onCamera: () -> Void
    let onPhotos: () -> Void
    let onFiles: () -> Void
    let onVoiceInput: () -> Void
    let onVoiceCall: () -> Void
    let onAgents: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    tool(
                        title: Tr("拍照"),
                        subtitle: Tr("识别图片文字"),
                        symbol: "camera.fill",
                        tint: Color(hex: 0xF08A3C)
                    ) { dismissThen(onCamera) }
                    tool(
                        title: Tr("相册"),
                        subtitle: Tr("选择有文字的图片"),
                        symbol: "photo.on.rectangle",
                        tint: Color(hex: 0x3C9BFF)
                    ) { dismissThen(onPhotos) }
                    tool(
                        title: Tr("文件"),
                        subtitle: Tr("添加文档内容"),
                        symbol: "doc.fill",
                        tint: Color(hex: 0x5668FF)
                    ) { dismissThen(onFiles) }
                    tool(
                        title: Tr("语音输入"),
                        subtitle: Tr("声音转文字"),
                        symbol: "waveform",
                        tint: Color(hex: 0x2DAF7E)
                    ) { dismissThen(onVoiceInput) }
                    tool(
                        title: Tr("语音通话"),
                        subtitle: Tr("和小星通话"),
                        symbol: "phone.fill",
                        tint: Color(hex: 0x855CFF)
                    ) { dismissThen(onVoiceCall) }
                    tool(
                        title: Tr("智能体"),
                        subtitle: Tr("更多专业助手"),
                        symbol: "person.2.fill",
                        tint: Color(hex: 0xE05E9E)
                    ) { dismissThen(onAgents) }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 18)
            }
            .navigationTitle(Tr("添加内容"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(Tr("完成")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.height(388)])
        .presentationDragIndicator(.visible)
    }

    private func tool(
        title: String,
        subtitle: String,
        symbol: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 42, height: 42)
                    .background {
                        XiaoxingGlassSurface(
                            interactive: true,
                            tint: UIColor(tint)
                        )
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 13,
                                style: .continuous
                            )
                        )
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(systemTextFont(
                            14,
                            .semibold,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: 68)
            .background {
                XiaoxingGlassSurface(
                    interactive: true,
                    clear: true,
                    tint: UIColor(tint)
                )
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 17,
                        style: .continuous
                    )
                )
            }
            .overlay {
                RoundedRectangle(
                    cornerRadius: 17,
                    style: .continuous
                )
                .stroke(Color.white.opacity(0.46), lineWidth: 0.55)
            }
        }
        .buttonStyle(XDesignPressStyle(scale: 0.97))
    }

    private func dismissThen(_ action: @escaping () -> Void) {
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            action()
        }
    }
}

private struct XiaoxingVoiceInputSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var recognizer = XiaoxingSpeechRecognizer()
    let onUse: (String) -> Void

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text(Tr("语音输入"))
                    .font(systemTextFont(
                        17,
                        .semibold,
                        relativeTo: .headline
                    ))
                    .foregroundStyle(C.label)
                Spacer(minLength: 0)
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(C.label)
                        .frame(width: 34, height: 34)
                        .background(C.fieldBg, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 8)

            Spacer(minLength: 0)

            ZStack {
                Circle()
                    .stroke(
                        Color(hex: 0x5B73FF).opacity(0.16),
                        lineWidth: 12
                    )
                    .frame(width: 118, height: 118)
                    .scaleEffect(
                        recognizer.listening && !reduceMotion
                            ? 1.04 + CGFloat(recognizer.level) * 0.12
                            : 1
                    )
                    .opacity(
                        recognizer.listening
                            ? 0.62 + recognizer.level * 0.34
                            : 0.48
                    )
                    .animation(
                        reduceMotion
                            ? nil
                            : .easeOut(duration: 0.14),
                        value: recognizer.level
                    )
                XiaoxingOrbMark(size: 72)
            }

            VStack(spacing: 5) {
                Text(
                    recognizer.listening
                        ? Tr("正在听…")
                        : (recognizer.transcript.isEmpty
                           ? Tr("轻点开始")
                           : Tr("识别完成"))
                )
                    .font(systemTextFont(
                        17,
                        .semibold,
                        relativeTo: .headline
                    ))
                    .foregroundStyle(C.label)
                Text(
                    recognizer.transcript.isEmpty
                        ? (recognizer.error.isEmpty
                           ? Tr("使用系统语音识别，实时转成文字")
                           : recognizer.error)
                        : recognizer.transcript
                )
                    .font(.system(size: 12.5))
                    .foregroundStyle(
                        recognizer.error.isEmpty
                            ? C.subLabel
                            : Color(hex: 0xFF6B62)
                    )
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .padding(.horizontal, 8)
            }

            Spacer(minLength: 0)

            Button {
                let spoken = recognizer.transcript
                    .trimmingCharacters(
                        in: .whitespacesAndNewlines
                    )
                if recognizer.listening {
                    recognizer.stopListening()
                } else if spoken.isEmpty {
                    recognizer.start()
                } else {
                    onUse(spoken)
                    dismiss()
                }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                Text(
                    recognizer.listening
                        ? Tr("停止并保留文字")
                        : (recognizer.transcript.isEmpty
                           ? Tr("开始说话")
                           : Tr("使用文字"))
                )
                    .font(systemTextFont(
                        15,
                        .semibold,
                        relativeTo: .body
                    ))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(
                        LinearGradient(
                            colors: [
                                Color(hex: 0x5B73FF),
                                Color(hex: 0x855CFF)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: Capsule(style: .continuous)
                    )
            }
            .buttonStyle(XDesignPressStyle(scale: 0.98))
            .padding(.bottom, 8)
        }
        .padding(.horizontal, 20)
        .background(C.pageBg)
        .onDisappear {
            recognizer.cancel()
        }
    }
}

private struct XiaoxingVoiceCallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let replyHandler: XiaoxingReplyHandler?
    @StateObject private var conversation =
        XiaoxingVoiceConversationController()
    @State private var speaker = true
    @State private var pulsing = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: 0x151A2E),
                    Color(hex: 0x17131F),
                    Color(hex: 0x101116)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(hex: 0x6C60FF).opacity(0.22))
                .frame(width: 300, height: 300)
                .blur(radius: 30)
                .offset(y: -150)

            VStack(spacing: 0) {
                Text(Tr("小星 · 语音通话"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.64))
                    .padding(.top, L.safeTop + 18)

                Spacer(minLength: 20)

                ZStack {
                    Circle()
                        .stroke(
                            Color.white.opacity(0.12),
                            lineWidth: 18
                        )
                        .frame(width: 156, height: 156)
                        .scaleEffect(pulsing && !reduceMotion ? 1.10 : 1)
                        .opacity(pulsing ? 0.46 : 0.88)
                        .animation(
                            reduceMotion
                                ? nil
                                : .easeInOut(duration: 1.25)
                                    .repeatForever(autoreverses: true),
                            value: pulsing
                        )
                    XiaoxingOrbMark(size: 104)
                }

                Text(Tr("小星"))
                    .font(.system(size: 27, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.top, 24)

                Text(Tr(conversation.status))
                    .font(.system(size: 13.5))
                    .foregroundStyle(.white.opacity(0.62))
                    .padding(.top, 7)

                if !conversation.heard.isEmpty {
                    Text(conversation.heard)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.white.opacity(0.78))
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .padding(.horizontal, 18)
                        .padding(.top, 10)
                }

                Spacer(minLength: 20)

                HStack(spacing: 28) {
                    callControl(
                        symbol: conversation.muted
                            ? "mic.slash.fill"
                            : "mic.fill",
                        title: conversation.muted
                            ? Tr("已静音")
                            : Tr("静音"),
                        active: conversation.muted
                    ) {
                        conversation.toggleMuted()
                    }
                    callControl(
                        symbol: speaker
                            ? "speaker.wave.2.fill"
                            : "speaker.slash.fill",
                        title: Tr("扬声器"),
                        active: speaker
                    ) {
                        speaker.toggle()
                        conversation.setSpeaker(speaker)
                    }
                    callControl(
                        symbol: "phone.down.fill",
                        title: Tr("挂断"),
                        active: false,
                        destructive: true
                    ) {
                        conversation.stop()
                        dismiss()
                    }
                }

                Text(
                    conversation.error.isEmpty
                        ? (replyHandler == nil
                           ? Tr("小星服务尚未连接")
                           : Tr("说完稍等片刻，小星会直接回答"))
                        : conversation.error
                )
                    .font(.system(size: 11.5))
                    .foregroundStyle(
                        conversation.error.isEmpty
                            ? Color.white.opacity(0.44)
                            : Color(hex: 0xFFB4AE)
                    )
                    .padding(.top, 26)
                    .padding(.bottom, max(26, L.safeBottom + 12))
            }
            .padding(.horizontal, 22)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            pulsing = true
            if let replyHandler {
                conversation.start(handler: replyHandler)
            }
        }
        .onDisappear {
            conversation.stop()
        }
    }

    private func callControl(
        symbol: String,
        title: String,
        active: Bool,
        destructive: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(
                        destructive
                            ? Color.white
                            : (active
                                ? Color.white
                                : Color.white.opacity(0.72))
                    )
                    .frame(width: 62, height: 62)
                    .background(
                        destructive
                            ? Color(hex: 0xFF453A)
                            : Color.white.opacity(active ? 0.18 : 0.09),
                        in: Circle()
                    )
                    .overlay {
                        Circle()
                            .stroke(
                                Color.white.opacity(0.12),
                                lineWidth: 0.6
                            )
                    }
                Text(title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.68))
            }
        }
        .buttonStyle(XDesignPressStyle(scale: 0.94))
    }
}

private struct XiaoxingSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var deepThinking: Bool
    @Binding var webSearch: Bool
    @Binding var replyStyle: Int
    let onClearHistory: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle(isOn: $deepThinking) {
                        Label(Tr("深度思考"), systemImage: "brain.head.profile")
                    }
                    Toggle(isOn: $webSearch) {
                        Label(Tr("联网搜索"), systemImage: "globe")
                    }
                } header: {
                    Text(Tr("回答偏好"))
                } footer: {
                    Text(Tr("这些偏好会直接用于小星的真实回答。"))
                }

                Section(Tr("回复风格")) {
                    Picker(Tr("回复风格"), selection: $replyStyle) {
                        Text(Tr("简洁")).tag(0)
                        Text(Tr("平衡")).tag(1)
                        Text(Tr("详细")).tag(2)
                    }
                    .pickerStyle(.segmented)
                }

                Section(Tr("语音")) {
                    HStack {
                        Text(Tr("音色"))
                        Spacer(minLength: 0)
                        Text(Tr("系统朗读"))
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text(Tr("语音通话"))
                        Spacer(minLength: 0)
                        Text(Tr("系统语音"))
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button(role: .destructive) {
                        onClearHistory()
                        dismiss()
                } label: {
                        Label(Tr("清空本机对话"), systemImage: "trash")
                    }
                } footer: {
                    Text(Tr("对话记录保存在本机；发送消息时会调用小星服务。"))
                }
            }
            .navigationTitle(Tr("对话设置"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(Tr("完成")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

private struct XiaoxingAgentPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let agents: [(String, String, String, Color)] = [
        ("写作搭子", "文案、改写与提纲", "square.and.pencil", Color(hex: 0x2DAF7E)),
        ("翻译官", "多语言自然表达", "character.book.closed", Color(hex: 0x0E9AA7)),
        ("学习伙伴", "讲概念与出练习", "graduationcap.fill", Color(hex: 0xE2A12E)),
        ("编程助手", "代码、调试与方案", "chevron.left.forwardslash.chevron.right", Color(hex: 0x5668FF)),
        ("旅行规划", "路线、预算与清单", "map.fill", Color(hex: 0x3C9BFF)),
        ("灵感导演", "脚本、分镜与创意", "video.fill", Color(hex: 0x855CFF))
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 11) {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(Color(hex: 0x5668FF))
                            .frame(width: 46, height: 46)
                            .background(
                                Color(hex: 0x5668FF).opacity(0.11),
                                in: RoundedRectangle(
                                    cornerRadius: 14,
                                    style: .continuous
                                )
                            )
                        VStack(alignment: .leading, spacing: 3) {
                            Text(Tr("智能体广场"))
                                .font(systemTextFont(
                                    20,
                                    .semibold,
                                    relativeTo: .title3
                                ))
                                .foregroundStyle(C.label)
                            Text(Tr("先完成入口与版式，接入模型后即可直接对话"))
                                .font(.system(size: 12.5))
                                .foregroundStyle(C.subLabel)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 11),
                            GridItem(.flexible(), spacing: 11)
                        ],
                        spacing: 11
                    ) {
                        ForEach(Array(agents.enumerated()), id: \.offset) {
                            _, agent in
                            VStack(alignment: .leading, spacing: 9) {
                                HStack {
                                    Image(systemName: agent.2)
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(agent.3)
                                        .frame(width: 42, height: 42)
                                        .background(
                                            agent.3.opacity(0.12),
                                            in: RoundedRectangle(
                                                cornerRadius: 13,
                                                style: .continuous
                                            )
                                        )
                                    Spacer(minLength: 0)
                                    Text(Tr("待接入"))
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(C.subLabel)
                                        .padding(.horizontal, 7)
                                        .frame(height: 21)
                                        .background(C.fieldBg, in: Capsule())
                                }
                                Text(Tr(agent.0))
                                    .font(systemTextFont(
                                        15,
                                        .semibold,
                                        relativeTo: .headline
                                    ))
                                    .foregroundStyle(C.label)
                                Text(Tr(agent.1))
                                    .font(.system(size: 12))
                                    .foregroundStyle(C.subLabel)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(12)
                            .frame(
                                maxWidth: .infinity,
                                minHeight: 132,
                                alignment: .topLeading
                            )
                            .background(
                                C.cardBg,
                                in: RoundedRectangle(
                                    cornerRadius: 18,
                                    style: .continuous
                                )
                            )
                            .overlay {
                                RoundedRectangle(
                                    cornerRadius: 18,
                                    style: .continuous
                                )
                                .stroke(
                                    C.hairline.opacity(0.72),
                                    lineWidth: 0.55
                                )
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(C.pageBg)
            .navigationTitle(Tr("智能体"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(Tr("完成")) {
                        dismiss()
                    }
                }
            }
        }
    }
}
