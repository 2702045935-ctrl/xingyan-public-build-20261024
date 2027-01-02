import AVFoundation
import NaturalLanguage

enum SpeechVoiceCatalog {
    private static let automaticLock = NSLock()
    private static var automaticVoiceCache:
        [String: AVSpeechSynthesisVoice] = [:]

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

    /// Long-press read-aloud ignores the manually chosen voice and follows the
    /// message's dominant language. NaturalLanguage handles the broad language
    /// set; Unicode-script fallbacks cover very short messages and devices
    /// where the recognizer returns `und`.
    static func automaticVoice(
        for text: String
    ) -> AVSpeechSynthesisVoice? {
        let language = detectedLanguage(in: text)
        automaticLock.lock()
        if let cached = automaticVoiceCache[language] {
            automaticLock.unlock()
            return cached
        }
        automaticLock.unlock()

        let resolved = bestVoice(for: language)
            ?? AVSpeechSynthesisVoice(language: language)
            ?? currentVoices.first
            ?? chineseVoices.first
            ?? AVSpeechSynthesisVoice(language: "zh-CN")
        if let resolved {
            automaticLock.lock()
            automaticVoiceCache[language] = resolved
            automaticLock.unlock()
        }
        return resolved
    }

    static func detectedLanguage(in text: String) -> String {
        let clean = text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !clean.isEmpty else {
            return String(
                Locale.preferredLanguages.first?.prefix(2) ?? "en"
            )
        }
        if let raw = NLLanguageRecognizer.dominantLanguage(
            for: clean
        )?.rawValue.lowercased(), raw != "und" {
            switch raw {
            case "zh", "zh-hans", "zh-hant":
                let preferred = Locale.preferredLanguages.first ?? ""
                if preferred.lowercased().hasPrefix("zh") {
                    return preferred
                }
                return raw == "zh-hant" ? "zh-TW" : "zh-CN"
            case "iw": return "he-IL"
            case "in": return "id-ID"
            case "no": return "nb-NO"
            case "jp": return "ja-JP"
            case "kr": return "ko-KR"
            default: return raw
            }
        }
        return scriptFallbackLanguage(in: clean)
    }

    private static func scriptFallbackLanguage(
        in text: String
    ) -> String {
        var hiragana = 0
        var katakana = 0
        var hangul = 0
        var han = 0
        var cyrillic = 0
        var arabic = 0
        var devanagari = 0
        var thai = 0
        var hebrew = 0
        for scalar in text.unicodeScalars.prefix(1_024) {
            let value = scalar.value
            switch value {
            case 0x3040...0x309F: hiragana += 1
            case 0x30A0...0x30FF: katakana += 1
            case 0xAC00...0xD7AF: hangul += 1
            case 0x4E00...0x9FFF: han += 1
            case 0x0400...0x04FF: cyrillic += 1
            case 0x0600...0x06FF: arabic += 1
            case 0x0900...0x097F: devanagari += 1
            case 0x0E00...0x0E7F: thai += 1
            case 0x0590...0x05FF: hebrew += 1
            default: break
            }
        }
        if hiragana + katakana > 0 { return "ja-JP" }
        if hangul > 0 { return "ko-KR" }
        if arabic > 0 { return "ar-SA" }
        if hebrew > 0 { return "he-IL" }
        if devanagari > 0 { return "hi-IN" }
        if thai > 0 { return "th-TH" }
        if cyrillic > 0 { return "ru-RU" }
        if han > 0 {
            let preferred = Locale.preferredLanguages.first ?? ""
            if preferred.hasPrefix("ja") { return "ja-JP" }
            if preferred.hasPrefix("zh") { return preferred }
            return "zh-CN"
        }
        return Locale.preferredLanguages.first ?? "en-US"
    }

    private static func bestVoice(
        for language: String
    ) -> AVSpeechSynthesisVoice? {
        let normalized = language.lowercased()
        let base = String(normalized.split(separator: "-").first ?? "")
        let all = AVSpeechSynthesisVoice.speechVoices()
        let exact = all.filter {
            $0.language.lowercased() == normalized
        }
        let family = exact.isEmpty
            ? all.filter {
                let candidate = $0.language.lowercased()
                return candidate == base
                    || candidate.hasPrefix(base + "-")
            }
            : exact
        return family.sorted { lhs, rhs in
            let leftQuality = qualityRank(lhs)
            let rightQuality = qualityRank(rhs)
            if leftQuality != rightQuality {
                return leftQuality > rightQuality
            }
            let leftExact = lhs.language.caseInsensitiveCompare(
                normalized
            ) == .orderedSame
            let rightExact = rhs.language.caseInsensitiveCompare(
                normalized
            ) == .orderedSame
            if leftExact != rightExact { return leftExact }
            return lhs.name.localizedStandardCompare(rhs.name)
                == .orderedAscending
        }.first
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

    func speakAutomatically(_ text: String) {
        let t = text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !t.isEmpty else { return }
        if synth.isSpeaking {
            synth.stopSpeaking(at: .immediate)
        }
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(
            .playback,
            mode: .spokenAudio,
            options: [.duckOthers]
        )
        try? session.setActive(true)
        let utterance = AVSpeechUtterance(
            string: String(t.prefix(4_000))
        )
        utterance.voice = SpeechVoiceCatalog.automaticVoice(
            for: t
        )
        utterance.rate = min(
            0.62,
            max(0.34, Speaker.chosenRate)
        )
        utterance.pitchMultiplier = 0.98
        synth.speak(utterance)
    }

    func stop() {
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
    }
}
