import AVFoundation

enum SpeechVoiceCatalog {
    static var chineseVoices: [AVSpeechSynthesisVoice] {
        let preferred = Locale.preferredLanguages.first ?? "zh-CN"
        return voices(prefix: "zh", preferred: preferred)
    }

    static var currentVoices: [AVSpeechSynthesisVoice] {
        let language = NativeSpeech.localeIdentifier
        let prefix = String(language.prefix(2)).lowercased()
        return voices(prefix: prefix, preferred: language)
    }

    private static func voices(
        prefix: String,
        preferred: String
    ) -> [AVSpeechSynthesisVoice] {
        let normalized = prefix.lowercased()
        return AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.lowercased().hasPrefix(normalized) }
            .sorted { lhs, rhs in
                let leftQuality = qualityRank(lhs)
                let rightQuality = qualityRank(rhs)
                if leftQuality != rightQuality {
                    return leftQuality > rightQuality
                }
                let leftPreferred = lhs.language.caseInsensitiveCompare(preferred)
                    == .orderedSame
                let rightPreferred = rhs.language.caseInsensitiveCompare(preferred)
                    == .orderedSame
                if leftPreferred != rightPreferred {
                    return leftPreferred
                }
                if lhs.language != rhs.language {
                    return lhs.language < rhs.language
                }
                return lhs.name.localizedStandardCompare(rhs.name)
                    == .orderedAscending
            }
    }

    static func resolve(_ identifier: String) -> AVSpeechSynthesisVoice? {
        let language = NativeSpeech.localeIdentifier
        let prefix = String(language.prefix(2)).lowercased()
        if !identifier.isEmpty,
           let selected = AVSpeechSynthesisVoice(identifier: identifier),
           selected.language.lowercased().hasPrefix(prefix) {
            return selected
        }
        return currentVoices.first
            ?? AVSpeechSynthesisVoice(language: language)
            ?? chineseVoices.first
            ?? AVSpeechSynthesisVoice(language: "zh-CN")
    }

    static func qualityLabel(_ voice: AVSpeechSynthesisVoice) -> String {
        switch voice.quality {
        case .premium: return Tr("高级")
        case .enhanced: return Tr("增强")
        default: return Tr("标准")
        }
    }

    private static func qualityRank(_ voice: AVSpeechSynthesisVoice) -> Int {
        switch voice.quality {
        case .premium: return 3
        case .enhanced: return 2
        case .default: return 1
        @unknown default: return 0
        }
    }
}

final class Speaker {
    static let shared = Speaker()
    private let synth = AVSpeechSynthesizer()

    static var chosenVoice = ""

    static var chosenRate: Float = 0.5

    var isSpeaking: Bool { synth.isSpeaking }

    func speak(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
        let u = AVSpeechUtterance(string: t)

        u.voice = SpeechVoiceCatalog.resolve(Speaker.chosenVoice)
        u.rate = min(0.62, max(0.34, Speaker.chosenRate))
        u.pitchMultiplier = 0.98
        synth.speak(u)
    }

    func stop() {
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
    }
}
