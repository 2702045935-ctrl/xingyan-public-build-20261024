import UIKit

/// Adds a restrained native blur-and-emblem veil while the app resigns
/// active. iOS still owns the final app-switcher zoom; this layer gives the
/// transition a polished close snapshot and reverses it cleanly on return.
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
        view.setEmblemScale(reduce ? 1 : 0.90)
        window.addSubview(view)
        curtain = view
        UIView.animate(
            withDuration: reduce ? 0.01 : 0.22,
            delay: 0,
            usingSpringWithDamping: 0.86,
            initialSpringVelocity: 0.18,
            options: [
                .beginFromCurrentState,
                .allowUserInteraction
            ]
        ) {
            view.alpha = 1
            view.setEmblemScale(1)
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
            view.setEmblemScale(reduce ? 1 : 1.055)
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
    private let glassCard = UIVisualEffectView(
        effect: UIBlurEffect(style: .systemThinMaterialDark)
    )
    private let emblem = UIImageView()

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

        glassCard.frame = CGRect(x: 0, y: 0, width: 96, height: 96)
        glassCard.center = CGPoint(x: bounds.midX, y: bounds.midY)
        glassCard.autoresizingMask = [
            .flexibleLeftMargin,
            .flexibleRightMargin,
            .flexibleTopMargin,
            .flexibleBottomMargin
        ]
        glassCard.clipsToBounds = true
        glassCard.layer.cornerRadius = 25
        glassCard.layer.cornerCurve = .continuous
        glassCard.layer.borderWidth = 0.7
        glassCard.layer.borderColor = UIColor.white
            .withAlphaComponent(0.14).cgColor
        addSubview(glassCard)

        emblem.image = UIImage(named: "LaunchLogo")
        emblem.frame = CGRect(x: 6, y: 6, width: 84, height: 84)
        emblem.contentMode = .scaleAspectFit
        emblem.layer.shadowColor = UIColor(
            red: 0.28,
            green: 0.86,
            blue: 0.70,
            alpha: 1
        ).cgColor
        emblem.layer.shadowOpacity = 0.26
        emblem.layer.shadowRadius = 18
        emblem.layer.shadowOffset = .zero
        glassCard.contentView.addSubview(emblem)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setEmblemScale(_ scale: CGFloat) {
        glassCard.transform = CGAffineTransform(
            scaleX: scale,
            y: scale
        )
    }
}
