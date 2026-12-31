import AVFoundation
import Combine
import Foundation
import Speech
import SwiftUI

@MainActor
final class XiaoxingSpeechRecognizer: NSObject, ObservableObject {
    @Published private(set) var listening = false
    @Published private(set) var transcript = ""
    @Published private(set) var error = ""
    @Published private(set) var level: Double = 0

    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var silenceTask: Task<Void, Never>?
    private var tapInstalled = false
    private var generation = 0
    private var onFinish: ((String) -> Void)?
    private var onFailure: ((String) -> Void)?
    private var autoFinishDelay: TimeInterval = 0

    func start(
        autoFinishDelay: TimeInterval = 0,
        onFinish: ((String) -> Void)? = nil,
        onFailure: ((String) -> Void)? = nil
    ) {
        cancel()
        generation += 1
        let token = generation
        self.autoFinishDelay = autoFinishDelay
        self.onFinish = onFinish
        self.onFailure = onFailure
        error = ""
        transcript = ""
        level = 0

        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self, token == self.generation else { return }
                guard status == .authorized else {
                    self.fail(
                        Tr("没有语音识别权限，请在系统设置中允许")
                    )
                    return
                }
                AVAudioSession.sharedInstance().requestRecordPermission {
                    allowed in
                    DispatchQueue.main.async {
                        guard token == self.generation else { return }
                        guard allowed else {
                            self.fail(
                                Tr("没有麦克风权限，请在系统设置中允许")
                            )
                            return
                        }
                        self.begin(token: token)
                    }
                }
            }
        }
    }

    private func begin(token: Int) {
        let preferred = SFSpeechRecognizer(
            locale: Locale(identifier: "zh-CN")
        )
        let current = SFSpeechRecognizer(locale: .current)
        let preferredAvailable = preferred.flatMap {
            $0.isAvailable ? $0 : nil
        }
        let currentAvailable = current.flatMap {
            $0.isAvailable ? $0 : nil
        }
        guard let recognizer = (
            preferredAvailable
                ?? currentAvailable
                ?? SFSpeechRecognizer()
        ), recognizer.isAvailable else {
            fail(Tr("系统语音识别暂时不可用"))
            return
        }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(
            .playAndRecord,
            mode: .measurement,
            options: [.defaultToSpeaker, .allowBluetooth, .duckOthers]
        )
        do {
            try session.setActive(true)
        } catch {
            fail(Tr("麦克风正被占用，请稍后再试"))
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.taskHint = .dictation
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        self.request = request

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            fail(Tr("麦克风还没有准备好，请再试一次"))
            return
        }
        if tapInstalled {
            input.removeTap(onBus: 0)
            tapInstalled = false
        }
        var lastMeterAt = Date.distantPast
        input.installTap(
            onBus: 0,
            bufferSize: 1024,
            format: format
        ) { [weak self] buffer, _ in
            request.append(buffer)
            let now = Date()
            guard now.timeIntervalSince(lastMeterAt) >= 0.055 else {
                return
            }
            lastMeterAt = now
            let sampled = Self.normalizedLevel(buffer)
            DispatchQueue.main.async {
                guard let self,
                      token == self.generation,
                      self.listening
                else { return }
                self.level = self.level * 0.34 + sampled * 0.66
            }
        }
        tapInstalled = true
        engine.prepare()
        do {
            try engine.start()
        } catch {
            releaseAudio()
            fail(Tr("麦克风打不开，请检查系统设置"))
            return
        }
        listening = true

        task = recognizer.recognitionTask(with: request) {
            [weak self] result, error in
            DispatchQueue.main.async {
                guard let self, token == self.generation else { return }
                if let result {
                    let value = result.bestTranscription.formattedString
                    self.transcript = value
                    self.scheduleSilenceFinish(token: token)
                    if result.isFinal {
                        self.finishListening()
                    }
                }
                if error != nil, self.listening {
                    if self.transcript
                        .trimmingCharacters(
                            in: .whitespacesAndNewlines
                        )
                        .isEmpty {
                        self.releaseAudio()
                        self.fail(Tr("没有听清，请再说一次"))
                    } else {
                        self.finishListening()
                    }
                }
            }
        }
    }

    func stopListening() {
        silenceTask?.cancel()
        silenceTask = nil
        releaseAudio()
    }

    func cancel() {
        generation += 1
        silenceTask?.cancel()
        silenceTask = nil
        releaseAudio()
        onFinish = nil
        onFailure = nil
        transcript = ""
        error = ""
    }

    private func finishListening() {
        guard listening else { return }
        let finalText = transcript
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let callback = onFinish
        stopListening()
        if !finalText.isEmpty {
            callback?(finalText)
        }
    }

    private func scheduleSilenceFinish(token: Int) {
        guard autoFinishDelay > 0 else { return }
        silenceTask?.cancel()
        silenceTask = Task { [weak self] in
            try? await Task.sleep(
                nanoseconds: UInt64(autoFinishDelay * 1_000_000_000)
            )
            guard !Task.isCancelled,
                  let self,
                  token == self.generation
            else { return }
            self.finishListening()
        }
    }

    private func fail(_ message: String) {
        error = message
        onFailure?(message)
    }

    private func releaseAudio() {
        if engine.isRunning {
            engine.stop()
        }
        if tapInstalled {
            engine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        listening = false
        level = 0
        try? AVAudioSession.sharedInstance().setActive(
            false,
            options: [.notifyOthersOnDeactivation]
        )
    }

    private nonisolated static func normalizedLevel(
        _ buffer: AVAudioPCMBuffer
    ) -> Double {
        guard let data = buffer.floatChannelData?[0] else { return 0 }
        let frames = Int(buffer.frameLength)
        guard frames > 0 else { return 0 }
        let stride = max(1, frames / 192)
        var energy = 0.0
        var count = 0
        var index = 0
        while index < frames {
            let sample = Double(data[index])
            energy += sample * sample
            count += 1
            index += stride
        }
        guard count > 0 else { return 0 }
        let rms = sqrt(energy / Double(count))
        let db = 20 * log10(max(rms, 0.0001))
        return min(1, max(0, (db + 52) / 42))
    }
}

@MainActor
final class XiaoxingSpeechSynthesizer:
    NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published private(set) var speaking = false

    private let synthesizer = AVSpeechSynthesizer()
    private var completion: (() -> Void)?
    private var currentUtterance: AVSpeechUtterance?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(
        _ rawText: String,
        conversation: Bool = false,
        onFinish: (() -> Void)? = nil
    ) {
        stop()
        completion = onFinish
        let clean = rawText
            .replacingOccurrences(of: "```", with: " ")
            .replacingOccurrences(of: "#", with: "")
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "*", with: "")
            .replacingOccurrences(of: "`", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else {
            let callback = completion
            completion = nil
            callback?()
            return
        }

        let session = AVAudioSession.sharedInstance()
        if conversation {
            try? session.setCategory(
                .playAndRecord,
                mode: .spokenAudio,
                options: [.defaultToSpeaker, .allowBluetooth]
            )
        } else {
            try? session.setCategory(
                .playback,
                mode: .spokenAudio,
                options: [.duckOthers]
            )
        }
        try? session.setActive(true)

        let utterance = AVSpeechUtterance(
            string: String(clean.prefix(1_600))
        )
        utterance.voice = AVSpeechSynthesisVoice(language: "zh-CN")
        utterance.rate = 0.48
        utterance.pitchMultiplier = 0.96
        utterance.volume = 1
        currentUtterance = utterance
        speaking = true
        synthesizer.speak(utterance)
    }

    func stop() {
        completion = nil
        currentUtterance = nil
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        speaking = false
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        finish(utterance)
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        finish(utterance)
    }

    private nonisolated func finish(_ utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self else { return }
            guard self.currentUtterance === utterance else { return }
            self.currentUtterance = nil
            self.speaking = false
            let callback = self.completion
            self.completion = nil
            callback?()
        }
    }
}

@MainActor
final class XiaoxingVoiceConversationController: ObservableObject {
    @Published private(set) var status = Tr("正在连接")
    @Published private(set) var heard = ""
    @Published private(set) var error = ""
    @Published private(set) var level: Double = 0
    @Published private(set) var speaking = false
    @Published private(set) var muted = false

    private let recognizer = XiaoxingSpeechRecognizer()
    private let speech = XiaoxingSpeechSynthesizer()
    private var replyHandler: XiaoxingReplyHandler?
    private var turns: [XiaoxingServiceTurn] = []
    private var replyTask: Task<Void, Never>?
    private var bindings = Set<AnyCancellable>()
    private var active = false

    init() {
        recognizer.$transcript
            .receive(on: RunLoop.main)
            .sink { [weak self] value in
                self?.heard = value
            }
            .store(in: &bindings)
        recognizer.$level
            .receive(on: RunLoop.main)
            .sink { [weak self] value in
                self?.level = value
            }
            .store(in: &bindings)
        recognizer.$error
            .receive(on: RunLoop.main)
            .sink { [weak self] value in
                self?.error = value
            }
            .store(in: &bindings)
        speech.$speaking
            .receive(on: RunLoop.main)
            .sink { [weak self] value in
                self?.speaking = value
            }
            .store(in: &bindings)
    }

    func start(handler: @escaping XiaoxingReplyHandler) {
        guard !active else { return }
        active = true
        replyHandler = handler
        turns.removeAll()
        heard = ""
        error = ""
        status = Tr("正在连接")
        startListening()
    }

    func stop() {
        active = false
        replyTask?.cancel()
        replyTask = nil
        recognizer.cancel()
        speech.stop()
        status = Tr("通话已结束")
        error = ""
    }

    func toggleMuted() {
        muted.toggle()
        if muted {
            replyTask?.cancel()
            replyTask = nil
            recognizer.cancel()
            speech.stop()
            status = Tr("已静音")
        } else if active {
            startListening()
        }
    }

    func setSpeaker(_ enabled: Bool) {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(
            .playAndRecord,
            mode: .spokenAudio,
            options: [.defaultToSpeaker, .allowBluetooth]
        )
        try? session.setActive(true)
        try? session.overrideOutputAudioPort(
            enabled ? .speaker : .none
        )
    }

    private func startListening() {
        guard active, !muted else { return }
        status = Tr("我在听")
        error = ""
        recognizer.start(
            autoFinishDelay: 1.8
        ) { [weak self] text in
            self?.submit(text)
        } onFailure: { [weak self] message in
            guard let self, self.active else { return }
            self.status = Tr("语音暂时不可用")
            self.error = message
        }
    }

    private func submit(_ text: String) {
        guard active, !text.isEmpty else { return }
        guard let handler = replyHandler else {
            error = Tr("小星服务还没有连接")
            return
        }
        turns.append(XiaoxingServiceTurn(role: "user", content: text))
        let requestTurns = Array(turns.suffix(19))
        status = Tr("小星正在思考")
        replyTask?.cancel()
        replyTask = Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let answer = try await handler(
                    requestTurns,
                    false,
                    false,
                    1,
                    nil,
                    nil,
                    nil
                )
                guard !Task.isCancelled, self.active, !self.muted else {
                    return
                }
                self.turns.append(
                    XiaoxingServiceTurn(
                        role: "assistant",
                        content: answer
                    )
                )
                self.status = Tr("小星正在回答")
                self.speech.speak(
                    answer,
                    conversation: true
                ) { [weak self] in
                    guard let self, self.active, !self.muted else { return }
                    Task { @MainActor [weak self] in
                        try? await Task.sleep(nanoseconds: 120_000_000)
                        guard !Task.isCancelled else { return }
                        self?.startListening()
                    }
                }
            } catch {
                guard !Task.isCancelled, self.active else { return }
                self.status = Tr("这次没有回答成功")
                self.error = (error as? LocalizedError)?
                    .errorDescription
                    ?? error.localizedDescription
                Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    guard !Task.isCancelled else { return }
                    if self?.muted == false {
                        self?.startListening()
                    }
                }
            }
        }
    }
}
