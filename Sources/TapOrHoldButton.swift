import SwiftUI

/// A low-latency press control that distinguishes a short tap from an
/// intentional hold without wrapping UIKit's touch delivery.
struct TapOrHoldButton<Label: View>: View {
    let minimumHold: TimeInterval
    let onTap: () -> Void
    let onHold: () -> Void
    @ViewBuilder let label: () -> Label

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var startedAt: Date?
    @State private var didHold = false
    @State private var pressed = false

    init(
        minimumHold: TimeInterval = 0.34,
        onTap: @escaping () -> Void,
        onHold: @escaping () -> Void,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self.minimumHold = minimumHold
        self.onTap = onTap
        self.onHold = onHold
        self.label = label
    }

    var body: some View {
        label()
            .scaleEffect(pressed && !reduceMotion ? 0.94 : 1)
            .animation(
                reduceMotion
                    ? nil
                    : .interactiveSpring(
                        response: 0.34,
                        dampingFraction: 0.58,
                        blendDuration: 0.03
                    ),
                value: pressed
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if startedAt == nil {
                            startedAt = Date()
                            didHold = false
                            pressed = true
                            SystemHaptics.light()
                        }
                        guard !didHold, let startedAt else { return }
                        guard Date().timeIntervalSince(startedAt) >= minimumHold
                        else { return }
                        didHold = true
                        SystemHaptics.medium()
                        onHold()
                    }
                    .onEnded { _ in
                        let elapsed = startedAt.map {
                            Date().timeIntervalSince($0)
                        } ?? 0
                        let held = didHold
                        pressed = false
                        startedAt = nil
                        didHold = false
                        if !held, elapsed < minimumHold {
                            onTap()
                        }
                    }
            )
            .accessibilityElement()
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                onTap()
            }
    }
}
