import SwiftUI
import UIKit
import Vision
import CoreImage

struct DepthHeroCover: View {
    let path: String
    let height: CGFloat

    var body: some View {
        DepthHeroCoverView(path: path, height: height)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipped()
            .accessibilityHidden(true)
    }
}

private struct DepthHeroCoverView: UIViewRepresentable {
    let path: String
    let height: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeUIView(context: Context) -> DepthHeroCanvasView {
        DepthHeroCanvasView()
    }

    func updateUIView(_ view: DepthHeroCanvasView, context: Context) {
        view.setImage(path: path, animated: !reduceMotion)
    }
}

private final class DepthHeroCanvasView: UIView {
    private let gradient = CAGradientLayer()
    private let background = UIImageView()
    private let backgroundBlur = UIVisualEffectView(
        effect: UIBlurEffect(style: .systemUltraThinMaterialDark)
    )
    private let darkWash = CAGradientLayer()
    private let contactShadow = UIImageView()
    private let foreground = UIImageView()
    private let topMask = CAGradientLayer()
    private let bottomMask = CAGradientLayer()
    private var currentPath = ""
    private var loadTask: Task<Void, Never>?
    private var reduceMotion = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        backgroundColor = UIColor(hex: 0x151517)

        gradient.colors = [
            UIColor(hex: 0x303745).cgColor,
            UIColor(hex: 0x151517).cgColor
        ]
        gradient.startPoint = CGPoint(x: 0.12, y: 0)
        gradient.endPoint = CGPoint(x: 0.86, y: 1)
        layer.addSublayer(gradient)

        background.contentMode = .scaleAspectFill
        background.clipsToBounds = true
        addSubview(background)

        backgroundBlur.alpha = 0.26
        backgroundBlur.isUserInteractionEnabled = false
        addSubview(backgroundBlur)

        darkWash.colors = [
            UIColor.clear.cgColor,
            UIColor.black.withAlphaComponent(0.18).cgColor,
            UIColor.black.withAlphaComponent(0.62).cgColor
        ]
        darkWash.locations = [0, 0.58, 1]
        layer.addSublayer(darkWash)

        contactShadow.contentMode = .scaleAspectFit
        contactShadow.tintColor = UIColor.black.withAlphaComponent(0.46)
        contactShadow.alpha = 0
        contactShadow.layer.shadowColor = UIColor.black.cgColor
        contactShadow.layer.shadowOpacity = 0.42
        contactShadow.layer.shadowRadius = 13
        contactShadow.layer.shadowOffset = CGSize(width: 0, height: 8)
        addSubview(contactShadow)

        foreground.contentMode = .scaleAspectFit
        foreground.clipsToBounds = true
        foreground.alpha = 0
        foreground.layer.shadowColor = UIColor.black.cgColor
        foreground.layer.shadowOpacity = 0.30
        foreground.layer.shadowRadius = 10
        foreground.layer.shadowOffset = CGSize(width: 0, height: 6)
        addSubview(foreground)

        topMask.colors = [
            UIColor.black.withAlphaComponent(0.38).cgColor,
            UIColor.clear.cgColor
        ]
        layer.addSublayer(topMask)

        bottomMask.colors = [
            UIColor.clear.cgColor,
            UIColor.black.withAlphaComponent(0.72).cgColor
        ]
        layer.addSublayer(bottomMask)

        installMotionEffects()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradient.frame = bounds
        darkWash.frame = bounds
        topMask.frame = CGRect(x: 0, y: 0,
                               width: bounds.width,
                               height: min(108, bounds.height * 0.42))
        bottomMask.frame = CGRect(x: 0, y: bounds.height * 0.50,
                                  width: bounds.width,
                                  height: bounds.height * 0.50)

        let bleed: CGFloat = 14
        background.frame = bounds.insetBy(dx: -bleed, dy: -bleed)
        backgroundBlur.frame = bounds

        let subject = bounds.insetBy(dx: 4, dy: 2)
        foreground.frame = subject
        foreground.transform = CGAffineTransform(
            scaleX: 1.035,
            y: 1.035
        ).translatedBy(x: 0, y: -2)

        contactShadow.frame = CGRect(
            x: bounds.width * 0.12,
            y: bounds.height * 0.62,
            width: bounds.width * 0.76,
            height: bounds.height * 0.24
        )
        contactShadow.transform = CGAffineTransform(scaleX: 1.0, y: 0.34)
        CATransaction.commit()
    }

    func setImage(path: String, animated: Bool) {
        let normalized = path.trimmingCharacters(in: .whitespacesAndNewlines)
        reduceMotion = !animated
        updateMotionEffects()
        guard normalized != currentPath else { return }
        currentPath = normalized
        loadTask?.cancel()
        loadTask = nil
        background.image = nil
        backgroundBlur.alpha = 0.26
        foreground.image = nil
        foreground.alpha = 0
        contactShadow.image = nil
        contactShadow.alpha = 0
        guard !normalized.isEmpty else { return }

        let generation = currentPath
        loadTask = Task { @MainActor [weak self] in
            let original = await DepthSubjectRenderer.load(path: normalized)
            guard let self, !Task.isCancelled,
                  generation == currentPath, let original else { return }
            background.image = original
            foreground.image = original
            foreground.alpha = 0
            let subject = await DepthSubjectRenderer.subject(path: normalized,
                                                             image: original)
            guard !Task.isCancelled,
                  generation == currentPath else { return }
            guard let subject else {
                foreground.alpha = 1
                contactShadow.alpha = 0
                return
            }
            foreground.image = subject
            contactShadow.image = subject.withRenderingMode(.alwaysTemplate)
            UIView.animate(
                withDuration: reduceMotion ? 0.12 : 0.34,
                delay: 0,
                options: [.curveEaseOut, .beginFromCurrentState]
            ) {
                self.foreground.alpha = 1
                self.contactShadow.alpha = 0.60
            }
        }
    }

    private func installMotionEffects() {
        [background, foreground, contactShadow].forEach { view in
            view.motionEffects.forEach { view.removeMotionEffect($0) }
        }
        guard !reduceMotion, !UIAccessibility.isReduceMotionEnabled else {
            return
        }
        addMotion(to: background, horizontal: 3.5, vertical: 2.2)
        addMotion(to: foreground, horizontal: 7.5, vertical: 4.8)
        addMotion(to: contactShadow, horizontal: 2.2, vertical: 1.4)
    }

    private func addMotion(to view: UIView,
                           horizontal: CGFloat,
                           vertical: CGFloat) {
        let x = UIInterpolatingMotionEffect(
            keyPath: "center.x",
            type: .tiltAlongHorizontalAxis
        )
        x.minimumRelativeValue = -horizontal
        x.maximumRelativeValue = horizontal
        let y = UIInterpolatingMotionEffect(
            keyPath: "center.y",
            type: .tiltAlongVerticalAxis
        )
        y.minimumRelativeValue = -vertical
        y.maximumRelativeValue = vertical
        let group = UIMotionEffectGroup()
        group.motionEffects = [x, y]
        view.addMotionEffect(group)
    }

    private func updateMotionEffects() {
        installMotionEffects()
    }
}

private enum DepthSubjectRenderer {
    private static let context = CIContext(options: [
        .cacheIntermediates: false,
        .useSoftwareRenderer: false
    ])
    private static let cache = NSCache<NSString, UIImage>()
    private static let lock = NSLock()
    private static var inFlight: [String: Task<UIImage?, Never>] = [:]

    static func load(path: String) async -> UIImage? {
        await withCheckedContinuation { continuation in
            NativeMomentImageStore.shared.load(path: path, maxSide: 1600) {
                continuation.resume(returning: $0)
            }
        }
    }

    static func subject(path: String, image: UIImage) async -> UIImage? {
        if let hit = cache.object(forKey: path as NSString) { return hit }
        lock.lock()
        if let existing = inFlight[path] {
            lock.unlock()
            return await existing.value
        }
        let task = Task.detached(priority: .userInitiated) {
            makeSubject(image)
        }
        inFlight[path] = task
        lock.unlock()
        let output = await task.value
        lock.lock()
        inFlight.removeValue(forKey: path)
        lock.unlock()
        if let output {
            cache.setObject(output, forKey: path as NSString)
        }
        return output
    }

    private static func makeSubject(_ source: UIImage) -> UIImage? {
        guard #available(iOS 17.0, *), let cg = source.cgImage else {
            return nil
        }
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        guard (try? handler.perform([request])) != nil,
              let result = request.results?.first,
              !result.allInstances.isEmpty,
              let mask = try? result.generateScaledMaskForImage(
                forInstances: result.allInstances,
                from: handler
              ),
              let blend = CIFilter(name: "CIBlendWithMask") else {
            return nil
        }
        let base = CIImage(cgImage: cg)
        blend.setValue(base, forKey: kCIInputImageKey)
        blend.setValue(
            CIImage(color: CIColor.clear).cropped(to: base.extent),
            forKey: kCIInputBackgroundImageKey
        )
        blend.setValue(CIImage(cvPixelBuffer: mask),
                       forKey: kCIInputMaskImageKey)
        guard let output = blend.outputImage,
              let rendered = context.createCGImage(output, from: base.extent) else {
            return nil
        }
        return UIImage(cgImage: rendered,
                       scale: source.scale,
                       orientation: source.imageOrientation)
    }
}
