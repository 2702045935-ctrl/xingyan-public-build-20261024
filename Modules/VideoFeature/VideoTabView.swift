import SwiftUI

/// The video tab and the player opened from Works share one immersive reel.
/// The video tab owns the whole screen and exits through the native back
/// affordance or the leading-edge gesture.
public struct VideoTabView: View {
    var active: Bool = true
    var onExit: () -> Void = {}

    public init(active: Bool = true, onExit: @escaping () -> Void = {}) {
        self.active = active
        self.onExit = onExit
    }

    public var body: some View {
        ChannelsView(
            embedded: false,
            active: active,
            onBack: onExit
        )
    }
}
