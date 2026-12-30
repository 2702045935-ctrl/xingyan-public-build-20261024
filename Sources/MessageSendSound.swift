import AudioToolbox
import AVFoundation
import Foundation
import UIKit

@MainActor
enum MessageSendSound {
    private static var soundID: SystemSoundID = 0
    private static var player: AVAudioPlayer?
    private static var lastPlayedAt = Date.distantPast

    static func play(isMuted: Bool) {
        guard !isMuted else { return }
        guard !CallCenter.shared.phase.isBusy else { return }
        let session = AVAudioSession.sharedInstance()
        guard session.outputVolume > 0.001 else { return }
        guard session.category == .ambient
                || session.category == .soloAmbient else {
            return
        }
        let now = Date()
        guard now.timeIntervalSince(lastPlayedAt) >= 0.055 else { return }
        lastPlayedAt = now

        prepareIfNeeded()
        if let player {
            player.currentTime = 0
            if player.play() { return }
        }
        if soundID != 0 {
            AudioServicesPlaySystemSound(soundID)
        }
    }

    private static func prepareIfNeeded() {
        guard let url = Bundle.main.url(
            forResource: "xingyan_message_sent",
            withExtension: "wav"
        ) else { return }
        if player == nil {
            player = try? AVAudioPlayer(contentsOf: url)
            player?.volume = 0.82
            player?.prepareToPlay()
        }
        if soundID == 0 {
            AudioServicesCreateSystemSoundID(url as CFURL, &soundID)
        }
    }
}
