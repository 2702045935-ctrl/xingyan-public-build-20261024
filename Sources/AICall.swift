import SwiftUI
import AVFoundation
import Speech

@MainActor
final class VoiceEngine: NSObject, ObservableObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    @Published var listening = false
    @Published var heard = ""
    @Published var status = "点一下麦克风开始说话"
    @Published var level: CGFloat = 0
    @Published var outputting = false
    var aiVoice = ""

    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let synth = AVSpeechSynthesizer()
    private var onSpokenDone: (() -> Void)?
    private var cloudPlayer: AVAudioPlayer?
    private var meterTimer: Timer?
    private var meterPhase: CGFloat = 0
    private var autoStop: Task<Void, Never>?
    private var onText: ((String) -> Void)?

    override init() {
        super.init()
        synth.delegate = self
    }

    func authorize(_ done: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { st in
            DispatchQueue.main.async { done(st == .authorized) }
        }
    }

    func start(_ onText: @escaping (String) -> Void) {
        stop()
        self.onText = onText
        heard = ""
        guard let recognizer = NativeSpeech.recognizer(), recognizer.isAvailable else {
            status = "系统语音识别暂时不可用"
            return
        }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default,
                                 options: [.defaultToSpeaker, .allowBluetooth])
        try? session.setActive(true, options: [])

        let req = SFSpeechAudioBufferRecognitionRequest()
        NativeSpeech.configure(req, recognizer: recognizer, partial: true)
        request = req

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)

        guard format.sampleRate > 0, format.channelCount > 0 else {
            status = "麦克风还没准备好，再点一次"
            return
        }
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buf, _ in
            req.append(buf)
            guard let channels = buf.floatChannelData, buf.frameLength > 0 else { return }
            let count = Int(buf.frameLength)
            var sum: Float = 0
            for i in 0..<count {
                let sample = channels[0][i]
                sum += sample * sample
            }
            let rms = sqrt(sum / Float(max(1, count)))
            let raw = min(1, max(0, CGFloat(rms) * 9))
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.level = self.level * 0.58 + raw * 0.42
            }
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            status = "麦克风打不开（检查权限）"
            return
        }
        listening = true
        status = "我在听…"

        task = recognizer.recognitionTask(with: req) { [weak self] result, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let result = result {
                    self.heard = result.bestTranscription.formattedString
                    if result.isFinal { self.finishSpeaking() }
                }
                if error != nil { self.finishSpeaking() }
            }
        }

        autoStop = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 9_000_000_000)
            guard let self = self, !Task.isCancelled else { return }
            if self.listening { self.finishSpeaking() }
        }
    }

    private func finishSpeaking() {
        let text = heard.trimmingCharacters(in: .whitespacesAndNewlines)
        stop()
        if !text.isEmpty { onText?(text) }
    }

    func stop() {
        autoStop?.cancel()
        autoStop = nil
        if engine.isRunning {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        listening = false
        level = 0
    }

    func speak(_ text: String, done: @escaping () -> Void) {
        stopSpeech()
        onSpokenDone = done
        outputting = true
        let clean = text.replacingOccurrences(of: "```", with: " ")
            .replacingOccurrences(of: "#", with: "")
        let u = AVSpeechUtterance(string: String(clean.prefix(220)))
        u.voice = SpeechVoiceCatalog.resolve("")
        u.rate = 0.5
        u.pitchMultiplier = 0.96
        startSyntheticMeter()
        synth.speak(u)
    }

    func speakCloud(_ text: String, done: @escaping () -> Void) {
        stopSpeech()
        onSpokenDone = done
        outputting = true
        let requestedVoice = aiVoice
        Task {
            do {
                let result = try await API.shared.aiSpeech(String(text.prefix(500)))
                guard let data = Data(base64Encoded: result.audio), !data.isEmpty else {
                    throw APIError.message("语音数据不完整")
                }
                let session = AVAudioSession.sharedInstance()
                try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
                try? session.setActive(true)
                let player = try AVAudioPlayer(data: data)
                player.delegate = self
                player.isMeteringEnabled = true
                player.prepareToPlay()
                guard player.play() else { throw APIError.message("语音播放失败") }
                cloudPlayer = player
                startOutputMeter(player)
                _ = requestedVoice
            } catch {
                speak(text, done: done)
            }
        }
    }

    func stopSpeech() {
        cloudPlayer?.stop()
        cloudPlayer = nil
        meterTimer?.invalidate()
        meterTimer = nil
        level = 0
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
        onSpokenDone = nil
        outputting = false
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer,
                                       didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.outputting = false
            self.meterTimer?.invalidate()
            self.meterTimer = nil
            self.level = 0
            let cb = self.onSpokenDone
            self.onSpokenDone = nil
            cb?()
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.cloudPlayer = nil
            self.outputting = false
            self.meterTimer?.invalidate()
            self.meterTimer = nil
            self.level = 0
            let cb = self.onSpokenDone
            self.onSpokenDone = nil
            cb?()
        }
    }

    private func startOutputMeter(_ player: AVAudioPlayer) {
        meterTimer?.invalidate()
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.055, repeats: true) {
            [weak self, weak player] _ in
            guard let self = self, let player = player, player.isPlaying else { return }
            player.updateMeters()
            let power = player.averagePower(forChannel: 0)
            let raw = min(1, max(0, CGFloat((power + 48) / 48)))
            self.level = self.level * 0.42 + raw * 0.58
        }
    }

    private func startSyntheticMeter() {
        meterTimer?.invalidate()
        meterPhase = 0
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.075, repeats: true) {
            [weak self] _ in
            guard let self = self, self.outputting else { return }
            self.meterPhase += 0.72
            let wave = 0.32 + abs(sin(self.meterPhase)) * 0.28
            let flutter = CGFloat.random(in: 0.88...1.12)
            self.level = self.level * 0.34 + wave * flutter * 0.66
        }
    }
}
