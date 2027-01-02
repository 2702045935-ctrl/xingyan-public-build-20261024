import NaturalLanguage
import SwiftUI
import UIKit
import AVFoundation

#if canImport(Translation)
import Translation
#endif

enum NativeMessageTranslationLanguage: String, CaseIterable, Identifiable, Equatable {
    case chinese = "zh-Hans"
    case english = "en"
    case french = "fr"
    case japanese = "ja"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chinese: return "中文"
        case .english: return "English"
        case .french: return "Français"
        case .japanese: return "日本語"
        }
    }

    var locale: Locale.Language {
        Locale.Language(identifier: rawValue)
    }

    var serverName: String {
        switch self {
        case .chinese: return "中文"
        case .english: return "英文"
        case .french: return "法文"
        case .japanese: return "日文"
        }
    }

    static func detect(in text: String) -> NativeMessageTranslationLanguage? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        let code = recognizer.dominantLanguage?.rawValue.lowercased() ?? ""
        if code.hasPrefix("zh") { return .chinese }
        if code.hasPrefix("en") { return .english }
        if code.hasPrefix("fr") { return .french }
        if code.hasPrefix("ja") { return .japanese }
        return nil
    }
}

struct NativeMessageTranslationRequest: Identifiable, Equatable {
    let id = UUID()
    let messageID: String
    let sourceText: String
    let sourceLanguage: NativeMessageTranslationLanguage?
    let initialTarget: NativeMessageTranslationLanguage

    init(messageID: String, text: String) {
        let clean = text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let detected = NativeMessageTranslationLanguage.detect(
            in: clean
        )
        self.messageID = messageID
        self.sourceText = clean
        self.sourceLanguage = detected
        self.initialTarget = detected == .chinese
            ? .english
            : .chinese
    }
}

private enum NativeMessageTranslationState: Equatable {
    case preparing
    case translating
    case ready
    case failed(String)

    var isBusy: Bool {
        self == .preparing || self == .translating
    }
}

@MainActor
private final class TranslationSpeechController: NSObject,
                                                    ObservableObject,
                                                    AVSpeechSynthesizerDelegate {
    @Published private(set) var isSpeaking = false

    private let synth = AVSpeechSynthesizer()
    private var activeText = ""

    override init() {
        super.init()
        synth.delegate = self
    }

    func toggle(
        _ text: String,
        language: NativeMessageTranslationLanguage
    ) {
        if isSpeaking {
            stop()
        } else {
            speak(text, language: language)
        }
    }

    func speak(
        _ text: String,
        language: NativeMessageTranslationLanguage
    ) {
        stop()
        let clean = text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty else { return }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(
            .playback,
            mode: .spokenAudio,
            options: [.duckOthers]
        )
        try? session.setActive(true)
        let utterance = AVSpeechUtterance(
            string: String(clean.prefix(4_000))
        )
        utterance.voice = Self.voice(for: language)
        utterance.rate = 0.50
        utterance.pitchMultiplier = 0.98
        activeText = clean
        isSpeaking = true
        synth.speak(utterance)
    }

    func stop() {
        activeText = ""
        if synth.isSpeaking {
            synth.stopSpeaking(at: .immediate)
        }
        isSpeaking = false
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        Task { @MainActor [weak self] in
            self?.finish()
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        Task { @MainActor [weak self] in
            self?.activeText = ""
            self?.isSpeaking = false
        }
    }

    private func finish() {
        activeText = ""
        isSpeaking = false
        if !synth.isSpeaking {
            try? AVAudioSession.sharedInstance().setActive(
                false,
                options: .notifyOthersOnDeactivation
            )
        }
    }

    private static func voice(
        for language: NativeMessageTranslationLanguage
    ) -> AVSpeechSynthesisVoice? {
        let preferred: String
        let prefix: String
        switch language {
        case .chinese:
            preferred = "zh-CN"
            prefix = "zh"
        case .english:
            preferred = "en-US"
            prefix = "en"
        case .french:
            preferred = "fr-FR"
            prefix = "fr"
        case .japanese:
            preferred = "ja-JP"
            prefix = "ja"
        }
        let voices = AVSpeechSynthesisVoice.speechVoices()
            .filter {
                $0.language.lowercased().hasPrefix(prefix)
            }
            .sorted { lhs, rhs in
                let leftQuality = voiceQualityRank(lhs)
                let rightQuality = voiceQualityRank(rhs)
                if leftQuality != rightQuality {
                    return leftQuality > rightQuality
                }
                let leftPreferred = lhs.language.caseInsensitiveCompare(
                    preferred
                ) == .orderedSame
                let rightPreferred = rhs.language.caseInsensitiveCompare(
                    preferred
                ) == .orderedSame
                if leftPreferred != rightPreferred {
                    return leftPreferred
                }
                return lhs.name.localizedStandardCompare(rhs.name)
                    == .orderedAscending
            }
        return voices.first
            ?? AVSpeechSynthesisVoice(language: preferred)
    }

    private static func voiceQualityRank(
        _ voice: AVSpeechSynthesisVoice
    ) -> Int {
        switch voice.quality {
        case .premium: return 3
        case .enhanced: return 2
        case .default: return 1
        @unknown default: return 0
        }
    }
}

struct NativeMessageTranslationOverlay: View {
    let request: NativeMessageTranslationRequest
    let onClose: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { proxy in
            let panelWidth = min(
                382,
                max(286, proxy.size.width - 28)
            )
            let panelHeight = min(
                356,
                max(238, proxy.size.height - 68)
            )
            ZStack {
                Color.black.opacity(
                    scheme == .dark ? 0.28 : 0.10
                )
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)

                if #available(iOS 18.0, *) {
                    NativeMessageTranslationPanel(
                        request: request,
                        panelWidth: panelWidth,
                        panelHeight: panelHeight,
                        onClose: onClose
                    )
                } else {
                    FallbackMessageTranslationPanel(
                        request: request,
                        panelWidth: panelWidth,
                        panelHeight: panelHeight,
                        onClose: onClose
                    )
                }
            }
        }
    }
}

#if canImport(Translation)
@available(iOS 18.0, *)
private struct NativeMessageTranslationPanel: View {
    let request: NativeMessageTranslationRequest
    let panelWidth: CGFloat
    let panelHeight: CGFloat
    let onClose: () -> Void

    @State private var target: NativeMessageTranslationLanguage
    @State private var state: NativeMessageTranslationState =
        .preparing
    @State private var translatedText = ""
    @State private var configuration:
        TranslationSession.Configuration?
    @State private var runToken = 0

    init(
        request: NativeMessageTranslationRequest,
        panelWidth: CGFloat,
        panelHeight: CGFloat,
        onClose: @escaping () -> Void
    ) {
        self.request = request
        self.panelWidth = panelWidth
        self.panelHeight = panelHeight
        self.onClose = onClose
        _target = State(initialValue: request.initialTarget)
    }

    var body: some View {
        MessageTranslationCard(
            request: request,
            target: target,
            state: state,
            translatedText: translatedText,
            panelWidth: panelWidth,
            panelHeight: panelHeight,
            onSelectTarget: selectTarget,
            onReplay: {
                runToken &+= 1
            },
            onClose: onClose
        )
        .task(
            id: "\(request.id.uuidString)|\(target.rawValue)|\(runToken)"
        ) {
            await prepareConfiguration()
        }
        .translationTask(configuration) { session in
            await translate(using: session)
        }
    }

    @MainActor
    private func prepareConfiguration() async {
        translatedText = ""
        state = .preparing
        configuration = nil
        try? await Task.sleep(nanoseconds: 18_000_000)
        guard !Task.isCancelled else { return }
        if request.sourceLanguage == target {
            translatedText = request.sourceText
            state = .ready
            return
        }
        configuration = TranslationSession.Configuration(
            source: request.sourceLanguage?.locale,
            target: target.locale
        )
    }

    @MainActor
    private func translate(
        using session: TranslationSession
    ) async {
        guard request.sourceLanguage != target else {
            translatedText = request.sourceText
            state = .ready
            return
        }
        do {
            state = .preparing
            try await session.prepareTranslation()
            guard !Task.isCancelled else { return }
            state = .translating
            let response = try await session.translate(
                request.sourceText
            )
            guard !Task.isCancelled else { return }
            let output = response.targetText.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            withAnimation(
                .spring(
                    response: 0.46,
                    dampingFraction: 0.82,
                    blendDuration: 0.04
                )
            ) {
                translatedText = output
                state = .ready
            }
            SystemHaptics.success()
        } catch is CancellationError {
            return
        } catch {
            state = .failed(
                error.localizedDescription.isEmpty
                    ? Tr("系统翻译暂时不可用")
                    : error.localizedDescription
            )
        }
    }

    private func selectTarget(
        _ language: NativeMessageTranslationLanguage
    ) {
        guard language != target else { return }
        SystemHaptics.selection()
        withAnimation(
            .spring(
                response: 0.30,
                dampingFraction: 0.80,
                blendDuration: 0.04
            )
        ) {
            target = language
        }
    }
}
#endif

private struct FallbackMessageTranslationPanel: View {
    let request: NativeMessageTranslationRequest
    let panelWidth: CGFloat
    let panelHeight: CGFloat
    let onClose: () -> Void

    @State private var target: NativeMessageTranslationLanguage
    @State private var state: NativeMessageTranslationState =
        .preparing
    @State private var translatedText = ""
    @State private var runToken = 0

    init(
        request: NativeMessageTranslationRequest,
        panelWidth: CGFloat,
        panelHeight: CGFloat,
        onClose: @escaping () -> Void
    ) {
        self.request = request
        self.panelWidth = panelWidth
        self.panelHeight = panelHeight
        self.onClose = onClose
        _target = State(initialValue: request.initialTarget)
    }

    var body: some View {
        MessageTranslationCard(
            request: request,
            target: target,
            state: state,
            translatedText: translatedText,
            panelWidth: panelWidth,
            panelHeight: panelHeight,
            onSelectTarget: selectTarget,
            onReplay: {
                runToken &+= 1
            },
            onClose: onClose
        )
        .task(
            id: "\(request.id.uuidString)|\(target.rawValue)|\(runToken)"
        ) {
            await translate()
        }
    }

    @MainActor
    private func translate() async {
        translatedText = ""
        if request.sourceLanguage == target {
            translatedText = request.sourceText
            state = .ready
            return
        }
        state = .translating
        let output = await API.shared.scanTranslate(
            request.sourceText,
            to: target.serverName
        )?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !Task.isCancelled else { return }
        if output.isEmpty {
            state = .failed(Tr("翻译服务暂时不可用"))
        } else {
            withAnimation(
                .spring(
                    response: 0.46,
                    dampingFraction: 0.82,
                    blendDuration: 0.04
                )
            ) {
                translatedText = output
                state = .ready
            }
        }
    }

    private func selectTarget(
        _ language: NativeMessageTranslationLanguage
    ) {
        guard language != target else { return }
        SystemHaptics.selection()
        withAnimation(
            .spring(
                response: 0.30,
                dampingFraction: 0.80,
                blendDuration: 0.04
            )
        ) {
            target = language
        }
    }
}

private struct MessageTranslationCard: View {
    let request: NativeMessageTranslationRequest
    let target: NativeMessageTranslationLanguage
    let state: NativeMessageTranslationState
    let translatedText: String
    let panelWidth: CGFloat
    let panelHeight: CGFloat
    let onSelectTarget: (NativeMessageTranslationLanguage) -> Void
    let onReplay: () -> Void
    let onClose: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var speech = TranslationSpeechController()
    @State private var copied = false

    private var ink: Color {
        scheme == .dark ? .white : .black
    }

    private var secondaryInk: Color {
        scheme == .dark
            ? Color.white.opacity(0.60)
            : Color.black.opacity(0.52)
    }

    private var panelTint: Color {
        scheme == .dark
            ? Color(hex: 0x1B1B1E).opacity(0.84)
            : Color.white.opacity(0.82)
    }

    private var sourceLabel: String {
        request.sourceLanguage?.title ?? Tr("自动识别")
    }

    private var speechText: String {
        let output = translatedText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return output.isEmpty ? request.sourceText : output
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 10)

            languagePicker
                .padding(.horizontal, 14)
                .padding(.bottom, 12)

            Rectangle()
                .fill(Color.primary.opacity(
                    scheme == .dark ? 0.10 : 0.075
                ))
                .frame(height: 0.5)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    sourceSection
                    translationSection
                }
                .padding(.horizontal, 17)
                .padding(.vertical, 14)
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )
            }
            .frame(maxHeight: .infinity)

            footer
                .padding(.horizontal, 14)
                .padding(.top, 9)
                .padding(.bottom, 12)
        }
        .frame(width: panelWidth, height: panelHeight)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(
                        cornerRadius: 28,
                        style: .continuous
                    )
                ),
                interactive: false,
                showsEdge: true,
                clear: false,
                tint: panelTint,
                veilStrength: 0.20
            )
        }
        .clipShape(
            RoundedRectangle(
                cornerRadius: 28,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: 28,
                style: .continuous
            )
            .stroke(
                Color.white.opacity(
                    scheme == .dark ? 0.13 : 0.58
                ),
                lineWidth: 0.6
            )
        }
        .shadow(
            color: Color.black.opacity(
                scheme == .dark ? 0.30 : 0.16
            ),
            radius: 28,
            y: 14
        )
        .transition(
            .scale(scale: 0.92)
                .combined(with: .opacity)
        )
        .accessibilityElement(children: .contain)
        .onChange(of: translatedText) { _ in
            copied = false
            speech.stop()
        }
        .onChange(of: target) { _ in
            speech.stop()
        }
        .onDisappear {
            speech.stop()
        }
    }

    private var header: some View {
        HStack(spacing: 11) {
            Image(systemName: "translate")
                .font(.system(size: 17, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(ink)
                .frame(width: 36, height: 36)
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        interactive: true,
                        showsEdge: true,
                        clear: true,
                        tint: scheme == .dark
                            ? Color.white.opacity(0.10)
                            : Color.black.opacity(0.055)
                    )
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(Tr("动态翻译"))
                    .font(systemTextFont(
                        16.5,
                        .semibold,
                        relativeTo: .headline
                    ))
                    .foregroundStyle(ink)
                Text(sourceLabel + "  →  " + target.title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(secondaryInk)
                    .contentTransition(.interpolate)
            }

            Spacer(minLength: 4)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(ink.opacity(0.82))
                    .frame(width: 34, height: 34)
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(Circle()),
                            interactive: true,
                            showsEdge: true,
                            clear: true,
                            tint: nil
                        )
                    }
            }
            .buttonStyle(TranslationControlPressStyle())
            .accessibilityLabel(Tr("关闭"))
        }
    }

    private var languagePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(NativeMessageTranslationLanguage.allCases) {
                    language in
                    let selected = language == target
                    Button {
                        onSelectTarget(language)
                    } label: {
                        Text(language.title)
                            .font(.system(
                                size: language == .chinese
                                    ? 13
                                    : 12.5,
                                weight: selected ? .semibold : .medium
                            ))
                            .foregroundStyle(
                                selected
                                    ? ink
                                    : secondaryInk
                            )
                            .padding(.horizontal, 12)
                            .frame(height: 31)
                            .background {
                                if selected {
                                    NativeMediaGlassSurface(
                                        shape: AnyShape(
                                            Capsule(
                                                style: .continuous
                                            )
                                        ),
                                        interactive: true,
                                        showsEdge: true,
                                        clear: true,
                                        tint: scheme == .dark
                                            ? Color.white.opacity(0.15)
                                            : Color.black.opacity(0.075)
                                    )
                                }
                            }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(TranslationControlPressStyle())
                    .accessibilityAddTraits(
                        selected ? .isSelected : []
                    )
                }
            }
        }
    }

    private var sourceSection: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(Tr("原文"))
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.35)
                .foregroundStyle(secondaryInk)
            Text(request.sourceText)
                .font(systemTextFont(
                    15,
                    .regular,
                    relativeTo: .body
                ))
                .foregroundStyle(ink.opacity(0.74))
                .lineSpacing(3)
                .lineLimit(5)
                .textSelection(.enabled)
        }
    }

    @ViewBuilder
    private var translationSection: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Text(target.title)
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.28)
                    .foregroundStyle(secondaryInk)
                if state.isBusy {
                    ProgressView()
                        .controlSize(.mini)
                }
                Spacer(minLength: 4)
                if state == .ready, !speechText.isEmpty {
                    Button {
                        SystemHaptics.selection()
                        speech.toggle(
                            speechText,
                            language: target
                        )
                    } label: {
                        Image(systemName: speech.isSpeaking
                              ? "stop.fill"
                              : "speaker.wave.2.fill")
                            .font(.system(
                                size: 13,
                                weight: .semibold
                            ))
                            .foregroundStyle(ink)
                            .frame(width: 34, height: 31)
                            .background {
                                NativeMediaGlassSurface(
                                    shape: AnyShape(Circle()),
                                    interactive: true,
                                    showsEdge: true,
                                    clear: true,
                                    tint: scheme == .dark
                                        ? Color.white.opacity(0.12)
                                        : Color.black.opacity(0.055)
                                )
                            }
                            .contentTransition(.opacity)
                    }
                    .buttonStyle(TranslationControlPressStyle())
                    .accessibilityLabel(
                        speech.isSpeaking
                            ? Tr("停止朗读")
                            : Tr("朗读")
                    )
                }
            }

            switch state {
            case .preparing:
                translationLoading(
                    Tr("正在准备系统语言…")
                )
            case .translating:
                translationLoading(
                    Tr("正在翻译…")
                )
            case .ready:
                Text(translatedText.isEmpty
                     ? request.sourceText
                     : translatedText)
                    .font(systemTextFont(
                        17,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(ink)
                    .lineSpacing(4)
                    .textSelection(.enabled)
                    .contentTransition(.interpolate)
                    .animation(
                        reduceMotion
                        ? nil
                            : .spring(
                                response: 0.46,
                                dampingFraction: 0.82,
                                blendDuration: 0.04
                            ),
                        value: translatedText
                    )
                    .transition(.opacity)
            case .failed(let message):
                VStack(alignment: .leading, spacing: 8) {
                    Label(
                        message,
                        systemImage: "exclamationmark.circle"
                    )
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(
                        scheme == .dark
                            ? Color(hex: 0xFFB4A8)
                            : Color(hex: 0xB42318)
                    )
                    Button(Tr("重新翻译"), action: onReplay)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(ink)
                        .buttonStyle(TranslationControlPressStyle())
                }
            }
        }
    }

    private func translationLoading(
        _ title: String
    ) -> some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
            Text(title)
                .font(systemTextFont(
                    14.5,
                    .medium,
                    relativeTo: .subheadline
                ))
                .foregroundStyle(secondaryInk)
                .contentTransition(.interpolate)
        }
        .frame(minHeight: 36, alignment: .leading)
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Button(action: onReplay) {
                Label(Tr("重播"), systemImage: "arrow.clockwise")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(ink)
                    .frame(height: 36)
                    .padding(.horizontal, 12)
            }
            .buttonStyle(TranslationControlPressStyle())
            .disabled(state.isBusy)
            .opacity(state.isBusy ? 0.45 : 1)

            Spacer(minLength: 0)

            Button {
                let output = translatedText.isEmpty
                    ? request.sourceText
                    : translatedText
                UIPasteboard.general.string = output
                SystemHaptics.selection()
                withAnimation(.easeOut(duration: 0.18)) {
                    copied = true
                }
            } label: {
                Label(
                    copied ? Tr("已复制") : Tr("复制译文"),
                    systemImage: copied
                        ? "checkmark"
                        : "doc.on.doc"
                )
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(ink)
                .frame(height: 36)
                .padding(.horizontal, 12)
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(
                            Capsule(style: .continuous)
                        ),
                        interactive: true,
                        showsEdge: true,
                        clear: true,
                        tint: scheme == .dark
                            ? Color.white.opacity(0.11)
                            : Color.black.opacity(0.055)
                    )
                }
            }
            .buttonStyle(TranslationControlPressStyle())
            .disabled(state != .ready)
            .opacity(state == .ready ? 1 : 0.42)
        }
    }
}

private struct TranslationControlPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.72 : 1)
            .animation(
                .spring(
                    response: 0.24,
                    dampingFraction: 0.76
                ),
                value: configuration.isPressed
            )
    }
}
