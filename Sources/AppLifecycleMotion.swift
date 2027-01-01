import UIKit

/// Adds one restrained native frosted veil while the app resigns active.
/// iOS still owns the final app-switcher zoom; no star, badge or glass card
/// sits above the blur layer.
@MainActor
final class AppBackgroundTransitionCoordinator {
    static let shared = AppBackgroundTransitionCoordinator()

    private var observers: [NSObjectProtocol] = []
    private var curtain: AppBackgroundCurtainView?

    private init() {}

    func start() {
        guard observers.isEmpty else { return }
        let center = NotificationCenter.default
        observers.append(
            center.addObserver(
                forName: UIApplication.willResignActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.show()
                }
            }
        )
        observers.append(
            center.addObserver(
                forName: UIApplication.didBecomeActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.hide()
                }
            }
        )
    }

    private func show() {
        guard curtain == nil, let window = targetWindow() else {
            return
        }
        let reduce = UIAccessibility.isReduceMotionEnabled
        let view = AppBackgroundCurtainView(frame: window.bounds)
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.alpha = 0
        window.addSubview(view)
        curtain = view
        UIView.animate(
            withDuration: reduce ? 0.01 : 0.22,
            delay: 0,
            options: [
                .beginFromCurrentState,
                .allowUserInteraction,
                .curveEaseOut
            ]
        ) {
            view.alpha = 1
        }
    }

    private func hide() {
        guard let view = curtain else { return }
        curtain = nil
        let reduce = UIAccessibility.isReduceMotionEnabled
        UIView.animate(
            withDuration: reduce ? 0.01 : 0.26,
            delay: 0,
            options: [
                .beginFromCurrentState,
                .allowUserInteraction,
                .curveEaseInOut
            ]
        ) {
            view.alpha = 0
        } completion: { _ in
            view.removeFromSuperview()
        }
    }

    private func targetWindow() -> UIWindow? {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        for scene in scenes {
            if let key = scene.windows.first(where: { $0.isKeyWindow }) {
                return key
            }
        }
        return scenes.flatMap(\.windows).first
    }
}

private final class AppBackgroundCurtainView: UIView {
    private let blur = UIVisualEffectView(
        effect: UIBlurEffect(style: .systemUltraThinMaterialDark)
    )
    private let shade = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear

        blur.frame = bounds
        blur.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(blur)

        shade.frame = bounds
        shade.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        shade.backgroundColor = UIColor.black.withAlphaComponent(0.22)
        addSubview(shade)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

}
