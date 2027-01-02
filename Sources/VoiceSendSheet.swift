import SwiftUI
import UIKit
import AVFoundation

private enum VoiceSendStage: Equatable {
    case preparing
    case listening
    case confirming
    case failed
}

@MainActor
private final class VoiceSendSpeaker: NSObject, ObservableObject,
                                          AVSpeechSynthesizerDelegate {
    private let synth = AVSpeechSynthesizer()
    private var completion: (() -> Void)?

    override init() {
        super.init()
        synth.delegate = self
    }

    func speak(_ text: String, completion: @escaping () -> Void) {
        stop()
        let clean = text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty else {
            completion()
            return
        }
        self.completion = completion
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(
            .playback,
            mode: .spokenAudio,
            options: [.duckOthers]
        )
        try? session.setActive(true)
        let utterance = AVSpeechUtterance(string: clean)
        utterance.voice = SpeechVoiceCatalog.resolve("")
        utterance.rate = min(0.58, max(0.42, Speaker.chosenRate))
        utterance.pitchMultiplier = 0.98
        synth.speak(utterance)
    }

    func stop() {
        completion = nil
        if synth.isSpeaking {
            synth.stopSpeaking(at: .immediate)
        }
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
            self?.completion = nil
        }
    }

    private func finish() {
        let callback = completion
        completion = nil
        callback?()
    }
}

/// Hands-free message composition for the current conversation.
///
/// Speech is transcribed live, silence finishes the utterance, and a second
/// short listening pass accepts natural confirmations such as “发送”, “送信”
/// or “send”. Buttons remain available so the flow also works without voice
/// commands or in a noisy environment.
struct VoiceSendSheet: View {
    let chat: Chat
    let onSend: (String) -> Void
    let onEdit: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @StateObject private var dictation = Dictation()
    @StateObject private var command = Dictation()
    @StateObject private var speaker = VoiceSendSpeaker()
    @State private var stage: VoiceSendStage = .preparing
    @State private var transcript = ""
    @State private var commandText = ""
    @State private var errorText = ""
    @State private var generation = 0
    @State private var finalizeTask: Task<Void, Never>?
    @State private var readingBack = false

    private let sendCommands = [
        "发送", "发出去", "确认发送", "发吧", "发出",
        "send", "send it", "отправить", "отправь",
        "送信", "送信して", "送って"
    ]
    private let cancelCommands = [
        "取消", "不要发送", "不发送", "不发", "算了",
        "cancel", "cancel it", "отмена", "не отправляй",
        "キャンセル", "やめて", "送信しない"
    ]
    private let retryCommands = [
        "重说", "再说一遍", "重新说", "再说一次",
        "retry", "again", "повтори", "ещё раз",
        "もう一度", "やり直し"
    ]
    private let editCommands = [
        "改一下", "改文字", "编辑", "修改",
        "edit", "change", "изменить",
        "文字を編集", "修正"
    ]

    var body: some View {
        GeometryReader { proxy in
            let landscape = proxy.size.width > proxy.size.height
                && proxy.size.width >= 640
            ZStack {
                background
                if landscape {
                    landscapeLayout(proxy)
                } else {
                    portraitLayout(proxy)
                }
            }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            beginMessageListening()
        }
        .onDisappear {
            finalizeTask?.cancel()
            generation += 1
            dictation.stop()
            command.stop()
            speaker.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onChange(of: dictation.listening) { listening in
            guard !listening, stage == .listening else { return }
            scheduleFinalization()
        }
        .onChange(of: dictation.error) { value in
            guard !value.isEmpty, stage == .listening || stage == .preparing else {
                return
            }
            dictation.stop()
            errorText = UiLanguageText(value)
            stage = .failed
            SystemHaptics.warning()
        }
        .onChange(of: command.listening) { listening in
            guard !listening, stage == .confirming else { return }
            handleCommand(command.text)
        }
        .onChange(of: scenePhase) { phase in
            guard phase != .active else { return }
            let hasTranscript = !transcript.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty
            cancelEverything()
            if hasTranscript {
                stage = .confirming
            } else if stage != .failed {
                stage = .failed
                errorText = Tr("没有听清，请再说一次")
            }
        }
    }

    private var background: some View {
        ZStack {
            C.pageBg.ignoresSafeArea()
            Circle()
                .fill(C.link.opacity(0.13))
                .frame(width: 360, height: 360)
                .blur(radius: 80)
                .offset(x: 150, y: -240)
                .allowsHitTesting(false)
            Circle()
                .fill(Color(hex: 0x8A5BFF).opacity(0.09))
                .frame(width: 340, height: 340)
                .blur(radius: 90)
                .offset(x: -170, y: 250)
                .allowsHitTesting(false)
        }
    }

    private func portraitLayout(_ proxy: GeometryProxy) -> some View {
        let orb = min(148, max(110, proxy.size.width * 0.31))
        let messageHeight = min(200, max(128, proxy.size.height * 0.22))
        return VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 18)
                .padding(.top, 10)
            Spacer(minLength: 14)
            targetPill
            orbButton(diameter: orb)
                .padding(.top, min(22, proxy.size.height * 0.025))
            statusCopy
                .padding(.top, 6)
            transcriptCard
                .frame(height: messageHeight)
                .padding(.top, 18)
            Spacer(minLength: 12)
            actionArea
                .padding(.bottom, max(14, L.safeBottom * 0.45))
        }
        .padding(.horizontal, 18)
    }

    private func landscapeLayout(_ proxy: GeometryProxy) -> some View {
        let orb = min(122, max(88, proxy.size.height * 0.30))
        return HStack(spacing: 24) {
            VStack(spacing: 0) {
                HStack {
                    closeButton
                    Spacer(minLength: 0)
                    titleBlock
                    Spacer(minLength: 0)
                    Color.clear.frame(width: 42, height: 42)
                }
                targetPill
                    .padding(.top, 12)
                Spacer(minLength: 6)
                orbButton(diameter: orb)
                statusCopy
                    .padding(.top, 4)
                Spacer(minLength: 6)
            }
            .frame(width: max(260, proxy.size.width * 0.36))

            VStack(spacing: 14) {
                transcriptCard
                    .frame(maxHeight: .infinity)
                actionArea
            }
            .padding(.top, 12)
            .padding(.bottom, max(10, L.safeBottom * 0.25))
        }
        .padding(.horizontal, 24)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            closeButton
            Spacer(minLength: 4)
            titleBlock
            Spacer(minLength: 4)
            Color.clear.frame(width: 42, height: 42)
        }
    }

    private var titleBlock: some View {
        VStack(spacing: 2) {
            Text(Tr("说话发送"))
                .font(pf(18, .semibold))
                .foregroundStyle(C.label)
                .lineLimit(1)
            Text(Tr("停顿后自动识别"))
                .font(pf(11.5, .medium))
                .foregroundStyle(C.subLabel)
                .lineLimit(1)
        }
        .multilineTextAlignment(.center)
    }

    private var closeButton: some View {
        Button {
            cancelEverything()
            dismiss()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(C.label)
                .frame(width: 42, height: 42)
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        interactive: true,
                        showsEdge: true,
                        clear: false
                    )
                }
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Tr("关闭"))
    }

    private var targetPill: some View {
        HStack(spacing: 9) {
            Avatar(
                path: chat.avatar ?? "",
                size: 30,
                radius: 15,
                circle: true,
                group: chat.type == "group"
            )
            VStack(alignment: .leading, spacing: 1) {
                Text(Tr("发送给"))
                    .font(pf(10.5, .medium))
                    .foregroundStyle(C.subLabel)
                Text(chat.name)
                    .font(pf(14, .semibold))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
            }
            Image(systemName: "waveform.badge.mic")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(C.link)
                .padding(.leading, 3)
        }
        .padding(.leading, 8)
        .padding(.trailing, 12)
        .frame(height: 46)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Capsule(style: .continuous)),
                interactive: false,
                showsEdge: true,
                clear: false
            )
        }
        .clipShape(Capsule(style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func orbButton(diameter: CGFloat) -> some View {
        Button {
            tapOrb()
        } label: {
            VoiceOrb(
                level: activeLevel,
                diameter: diameter,
                listening: activeListening,
                mode: orbMode
            )
            .frame(width: diameter, height: diameter)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(orbAccessibilityLabel)
        .accessibilityHint(Tr("点击继续或停止"))
    }

    private var statusCopy: some View {
        VStack(spacing: 5) {
            Text(statusText)
                .font(pf(16, .semibold))
                .foregroundStyle(stage == .failed ? C.red : C.label)
                .multilineTextAlignment(.center)
                .lineLimit(2)
            if stage == .confirming {
                Text(readingBack
                     ? Tr("正在读回消息…")
                     : (command.listening
                        ? Tr("正在听你的语音指令…")
                        : Tr("说“发送”确认，或点发送")))
                    .font(pf(12.5, .medium))
                    .foregroundStyle(C.subLabel)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            } else if stage == .listening {
                Text(Tr("停顿后自动识别"))
                    .font(pf(12.5, .medium))
                    .foregroundStyle(C.subLabel)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .frame(maxWidth: .infinity)
        .animation(
            reduceMotion ? nil : .easeInOut(duration: 0.20),
            value: stage
        )
    }

    private var transcriptCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: stage == .confirming
                      ? "checkmark.circle.fill"
                      : "text.quote")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(
                        stage == .confirming ? C.green : C.link
                    )
                Text(Tr("听到的内容"))
                    .font(pf(12, .semibold))
                    .foregroundStyle(C.subLabel)
                Spacer(minLength: 0)
                if stage == .confirming, !transcript.isEmpty {
                    Text(Tr("语音确认"))
                        .font(pf(11, .medium))
                        .foregroundStyle(C.link)
                        .padding(.horizontal, 8)
                        .frame(height: 24)
                        .background(C.link.opacity(0.11), in: Capsule())
                }
            }

            ScrollView(showsIndicators: false) {
                Text(displayTranscript)
                    .font(pf(21, stage == .confirming ? .semibold : .medium))
                    .foregroundStyle(
                        transcript.isEmpty ? C.subLabel : C.label
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .multilineTextAlignment(.leading)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .animation(
                        reduceMotion ? nil : .easeOut(duration: 0.14),
                        value: transcript
                    )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(18)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                ),
                interactive: false,
                showsEdge: true,
                clear: false
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(
                    C.hairline.opacity(0.42),
                    lineWidth: 0.5
                )
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            transcript.isEmpty ? Tr("还没有听到内容") : transcript
        )
    }

    private var actionArea: some View {
        VStack(spacing: 10) {
            if stage == .confirming {
                confirmingActions
            } else if stage == .listening {
                listeningActions
            } else {
                retryActions
            }
        }
    }

    private var confirmingActions: some View {
        VStack(spacing: 10) {
            compactCommandHints
            primaryAction(
                title: Tr("发送"),
                symbol: "paperplane.fill"
            ) {
                sendCurrentTranscript()
            }
            HStack(spacing: 10) {
                secondaryAction(
                    title: Tr("重说"),
                    symbol: "arrow.counterclockwise"
                ) {
                    beginMessageListening()
                }
                secondaryAction(
                    title: Tr("改文字"),
                    symbol: "pencil"
                ) {
                    editCurrentTranscript()
                }
                secondaryAction(
                    title: readingBack || command.listening
                        ? Tr("插话")
                        : Tr("语音确认"),
                    symbol: readingBack || command.listening
                        ? "hand.raised.fill"
                        : "waveform"
                ) {
                    interruptOrListen()
                }
            }
        }
    }

    private var listeningActions: some View {
        VStack(spacing: 10) {
            primaryAction(
                title: Tr("停止并确认"),
                symbol: "checkmark"
            ) {
                dictation.stop()
                finalizeTranscript()
            }
            secondaryAction(
                title: Tr("取消"),
                symbol: "xmark"
            ) {
                cancelEverything()
                dismiss()
            }
        }
    }

    private var retryActions: some View {
        VStack(spacing: 10) {
            primaryAction(
                title: stage == .preparing
                    ? Tr("正在准备…")
                    : Tr("重新说"),
                symbol: "mic.fill"
            ) {
                beginMessageListening()
            }
            .disabled(stage == .preparing)
            secondaryAction(
                title: Tr("取消"),
                symbol: "xmark"
            ) {
                cancelEverything()
                dismiss()
            }
        }
    }

    private func interruptOrListen() {
        if readingBack {
            speaker.stop()
            readingBack = false
            beginCommandListening()
        } else if command.listening {
            command.stop()
        } else {
            beginCommandListening()
        }
    }

    private var compactCommandHints: some View {
        HStack(spacing: 8) {
            commandChip(Tr("“发送” — 发出消息"), tint: C.green)
            commandChip(Tr("“取消” — 不发送"), tint: C.red)
        }
    }

    private func commandChip(_ title: String, tint: Color) -> some View {
        Text(title)
            .font(pf(10.5, .semibold))
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.82)
            .padding(.horizontal, 9)
            .frame(height: 26)
            .background(tint.opacity(0.10), in: Capsule())
            .frame(maxWidth: .infinity)
    }

    private func primaryAction(
        title: String,
        symbol: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .bold))
                Text(title)
                    .font(pf(16, .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                Capsule(style: .continuous).fill(C.link)
            )
            .shadow(
                color: C.link.opacity(0.24),
                radius: 14,
                y: 6
            )
        }
        .buttonStyle(VoiceSendPressStyle())
    }

    private func secondaryAction(
        title: String,
        symbol: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .semibold))
                Text(title)
                    .font(pf(11.5, .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }
            .foregroundStyle(C.label)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                    ),
                    interactive: true,
                    showsEdge: true,
                    clear: false
                )
            }
            .clipShape(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
        }
        .buttonStyle(.plain)
    }

    private var activeListening: Bool {
        dictation.listening || command.listening
    }

    private var activeLevel: CGFloat {
        if dictation.listening {
            return CGFloat(max(0.12, dictation.level))
        }
        if command.listening {
            return CGFloat(max(0.12, command.level))
        }
        if readingBack {
            return 0.34
        }
        return 0.16
    }

    private var orbMode: VoiceOrbMode {
        switch stage {
        case .preparing:
            return .idle
        case .listening:
            return .listening
        case .confirming:
            if readingBack { return .speaking }
            return command.listening ? .listening : .transcribing
        case .failed:
            return .failed
        }
    }

    private var statusText: String {
        switch stage {
        case .preparing:
            return Tr("正在准备麦克风…")
        case .listening:
            return dictation.listening
                ? Tr("正在听，请自然说话")
                : Tr("正在识别…")
        case .confirming:
            return Tr("听懂了，确认后发送")
        case .failed:
            return errorText.isEmpty
                ? Tr("没有听清，请再说一次")
                : errorText
        }
    }

    private var displayTranscript: String {
        let text = transcript.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        if !text.isEmpty {
            return text
        }
        if stage == .failed {
            return errorText.isEmpty
                ? Tr("没有听清，请再说一次")
                : errorText
        }
        return Tr("听到的话会实时显示在这里")
    }

    private var orbAccessibilityLabel: String {
        switch stage {
        case .preparing:
            return Tr("正在准备麦克风…")
        case .listening:
            return Tr("点击停止并确认")
        case .confirming:
            if readingBack {
                return Tr("插话")
            }
            return command.listening
                ? Tr("停止聆听")
                : Tr("语音确认")
        case .failed:
            return Tr("重新说")
        }
    }

    private func beginMessageListening() {
        finalizeTask?.cancel()
        generation += 1
        let token = generation
        stage = .preparing
        readingBack = false
        speaker.stop()
        command.text = ""
        command.stop()
        dictation.text = ""
        dictation.stop()
        transcript = ""
        commandText = ""
        errorText = ""

        let contextual = [chat.name, chat.name, "星言", "Xingyan"]
        dictation.start(
            contextualStrings: contextual,
            silenceDelay: 1.65,
            mode: .measurement
        ) { value in
            guard token == generation else { return }
            transcript = value.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
            if stage == .preparing {
                stage = .listening
            }
        }
        stage = .listening
    }

    private func scheduleFinalization() {
        finalizeTask?.cancel()
        let token = generation
        finalizeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 180_000_000)
            guard !Task.isCancelled,
                  token == generation,
                  stage == .listening else { return }
            finalizeTranscript()
        }
    }

    private func finalizeTranscript() {
        finalizeTask?.cancel()
        dictation.stop()
        let clean = transcript.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty else {
            stage = .failed
            errorText = Tr("没有听清，请再说一次")
            SystemHaptics.warning()
            return
        }
        transcript = clean
        stage = .confirming
        SystemHaptics.selection()
        readingBack = true
        let token = generation
        speaker.speak(readbackText(clean)) {
            guard token == generation,
                  stage == .confirming,
                  transcript == clean else { return }
            readingBack = false
            SystemHaptics.selection()
            beginCommandListening()
        }
    }

    private func beginCommandListening() {
        guard stage == .confirming, !transcript.isEmpty else { return }
        speaker.stop()
        readingBack = false
        command.text = ""
        command.stop()
        commandText = ""
        let contextual = sendCommands
            + cancelCommands
            + retryCommands
            + editCommands
        let token = generation
        command.start(
            contextualStrings: contextual,
            silenceDelay: 1.35,
            mode: .measurement
        ) { value in
            guard token == generation, stage == .confirming else { return }
            commandText = value
        }
    }

    private func handleCommand(_ raw: String) {
        let value = raw.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !value.isEmpty else { return }
        let lower = value.lowercased()

        if cancelCommands.contains(where: {
            lower.localizedCaseInsensitiveContains($0.lowercased())
        }) {
            cancelEverything()
            dismiss()
            return
        }
        if editCommands.contains(where: {
            lower.localizedCaseInsensitiveContains($0.lowercased())
        }) {
            editCurrentTranscript()
            return
        }
        if retryCommands.contains(where: {
            lower.localizedCaseInsensitiveContains($0.lowercased())
        }) {
            beginMessageListening()
            return
        }
        if sendCommands.contains(where: {
            lower.localizedCaseInsensitiveContains($0.lowercased())
        }) {
            sendCurrentTranscript()
        }
    }

    private func tapOrb() {
        switch stage {
        case .preparing:
            beginMessageListening()
        case .listening:
            dictation.stop()
            finalizeTranscript()
        case .confirming:
            if readingBack {
                speaker.stop()
                readingBack = false
                beginCommandListening()
            } else if command.listening {
                command.stop()
            } else {
                beginCommandListening()
            }
        case .failed:
            beginMessageListening()
        }
    }

    private func sendCurrentTranscript() {
        let clean = transcript.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty else { return }
        cancelEverything()
        SystemHaptics.success()
        onSend(clean)
        dismiss()
    }

    private func editCurrentTranscript() {
        let clean = transcript.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty else { return }
        cancelEverything()
        onEdit(clean)
        dismiss()
    }

    private func cancelEverything() {
        finalizeTask?.cancel()
        finalizeTask = nil
        generation += 1
        stage = .preparing
        readingBack = false
        speaker.stop()
        commandText = ""
        command.text = ""
        dictation.text = ""
        dictation.stop()
        command.stop()
    }

    private func readbackText(_ text: String) -> String {
        let limit = 120
        let clipped = text.count > limit
            ? String(text.prefix(limit))
            : text
        let remainder = max(0, text.count - clipped.count)
        switch Lang.code {
        case "en":
            let tail = remainder > 0
                ? ". The remaining \(remainder) characters are on screen"
                : ""
            return "Sending to \(chat.name): \(clipped)\(tail). Say “Send” to send, or “Cancel.”"
        case "ru":
            let tail = remainder > 0
                ? ". Остальные \(remainder) символов на экране"
                : ""
            return "Кому \(chat.name): \(clipped)\(tail). Скажите «Отправить» или «Отмена»."
        case "ja":
            let tail = remainder > 0
                ? "。残りの\(remainder)文字は画面で確認してください"
                : ""
            return "送信先は\(chat.name)です。\(clipped)\(tail)。送信するには「送信」、やめるには「キャンセル」と言ってください。"
        default:
            let tail = remainder > 0
                ? "，其余 \(remainder) 个字在屏幕上"
                : ""
            return "发给\(chat.name)：\(clipped)\(tail)。说“发送”确认，或说“取消”。"
        }
    }
}

private struct VoiceSendPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.965 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.10), value: configuration.isPressed)
    }
}
