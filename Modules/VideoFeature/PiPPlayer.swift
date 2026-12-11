import SwiftUI
import AVFoundation
import AVKit

public final class PiPBox: NSObject, ObservableObject,
                          AVPictureInPictureControllerDelegate {

    @Published public var supported =
        AVPictureInPictureController.isPictureInPictureSupported()

    @Published public var possible = false

    @Published public var active = false

    private var pip: AVPictureInPictureController?
    private var watch: NSKeyValueObservation?
    private weak var layer: AVPlayerLayer?

    public override init() {
        super.init()
    }

    public func attach(_ layer: AVPlayerLayer) {
        guard AVPictureInPictureController.isPictureInPictureSupported() else { return }
        if self.layer === layer, pip != nil { return }
        watch?.invalidate(); watch = nil
        pip?.delegate = nil
        self.layer = layer
        let c = AVPictureInPictureController(playerLayer: layer)
        c?.delegate = self
        c?.canStartPictureInPictureAutomaticallyFromInline = true
        c?.requiresLinearPlayback = false
        pip = c
        watch = c?.observe(\.isPictureInPicturePossible, options: [.new, .initial]) { [weak self] obj, _ in
            let v = obj.isPictureInPicturePossible
            DispatchQueue.main.async { self?.possible = v }
        }
    }

    public func toggle() {
        guard let c = pip else { return }
        if c.isPictureInPictureActive { c.stopPictureInPicture(); return }
        guard c.isPictureInPicturePossible else { return }
        guard layer?.player?.currentItem?.status == .readyToPlay else { return }

        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .moviePlayback, options: [.mixWithOthers])
        try? s.setActive(true)
        c.startPictureInPicture()
    }

    public func stop() { pip?.stopPictureInPicture() }

    public func reset() {
        if let c = pip, c.isPictureInPictureActive {
            c.stopPictureInPicture()
        }
        watch?.invalidate()
        watch = nil
        pip?.delegate = nil
        pip = nil
        layer = nil
        DispatchQueue.main.async {
            self.active = false
            self.possible = false
        }
    }

    public func pictureInPictureControllerDidStartPictureInPicture(
        _ c: AVPictureInPictureController
    ) {
        DispatchQueue.main.async { self.active = true }
    }

    public func pictureInPictureControllerDidStopPictureInPicture(
        _ c: AVPictureInPictureController
    ) {
        DispatchQueue.main.async { self.active = false; self.possible = c.isPictureInPicturePossible }
    }

    public func pictureInPictureController(
        _ c: AVPictureInPictureController,
        restoreUserInterfaceForPictureInPictureStopWithCompletionHandler
        completionHandler: @escaping (Bool) -> Void
    ) {
        DispatchQueue.main.async {
            self.active = false
            completionHandler(true)
        }
    }

    public func pictureInPictureController(
        _ c: AVPictureInPictureController,
        failedToStartPictureInPictureWithError error: Error
    ) {
        DispatchQueue.main.async { self.active = false; self.possible = c.isPictureInPicturePossible }
    }
}

public final class PiPLayerUIView: UIView {
    public override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}

public struct PiPHostView: UIViewRepresentable {
    let player: AVPlayer?
    let box: PiPBox

    public init(player: AVPlayer?, box: PiPBox) {
        self.player = player
        self.box = box
    }

    public func makeUIView(context: Context) -> PiPLayerUIView {
        let v = PiPLayerUIView()
        v.backgroundColor = .black
        v.playerLayer.player = player
        v.playerLayer.videoGravity = .resizeAspect
        v.playerLayer.contentsScale = UIScreen.main.scale
        box.attach(v.playerLayer)
        return v
    }

    public func updateUIView(_ v: PiPLayerUIView, context: Context) {
        if v.playerLayer.player !== player { v.playerLayer.player = player }
        box.attach(v.playerLayer)
    }
}
