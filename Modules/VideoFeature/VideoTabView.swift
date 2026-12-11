import SwiftUI

/// The bottom-bar video tab and the full-screen player opened from Works use
/// the same reel implementation. Embedded mode keeps the app tab bar visible;
/// presentation mode keeps the back affordance and hides the tab bar.
public struct VideoTabView: View {
    var active: Bool = true

    public init(active: Bool = true) {
        self.active = active
    }

    public var body: some View {
        ChannelsView(embedded: true, active: active)
    }
}
