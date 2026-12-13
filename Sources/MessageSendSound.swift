import AudioToolbox
import Foundation
import UIKit

@MainActor
enum MessageSendSound {
    private static var soundID: SystemSoundID = 0
    private static var loaded = false
    private static var lastPlayedAt = Date.distantPast

    static func play() {
        guard !CallCenter.shared.phase.isBusy else { return }
        let now = Date()
        guard now.timeIntervalSince(lastPlayedAt) >= 0.055 else { return }
        lastPlayedAt = now

        prepareIfNeeded()
        if soundID != 0 {
            AudioServicesPlaySystemSound(soundID)
        }
    }

    private static func prepareIfNeeded() {
        guard !loaded else { return }
        loaded = true
        guard let url = Bundle.main.url(
            forResource: "xingyan_message_sent",
            withExtension: "wav"
        ) else { return }
        AudioServicesCreateSystemSoundID(url as CFURL, &soundID)
    }
}
