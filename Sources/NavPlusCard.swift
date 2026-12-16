import SwiftUI
import UIKit

struct NativeNavMenuAction {
    let id: String
    let title: String
    let symbol: String
    let destructive: Bool
    let action: () -> Void

    init(id: String,
         title: String,
         symbol: String,
         destructive: Bool = false,
         action: @escaping () -> Void) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.destructive = destructive
        self.action = action
    }
}

struct NativeNavMenuButton: UIViewRepresentable {
    let title: String
    let symbol: String
    let tint: UIColor
    let items: [NativeNavMenuAction]
    var showsGlassBackground = true

    func makeUIView(context: Context) -> NativeNavMenuControl {
        let button = NativeNavMenuControl()
        button.showsMenuAsPrimaryAction = true
        button.changesSelectionAsPrimaryAction = false
        button.accessibilityLabel = title
        button.accessibilityHint = Tr("轻点打开菜单")
        return button
    }

    func updateUIView(_ button: NativeNavMenuControl, context: Context) {
        var configuration = UIButton.Configuration.plain()
        configuration.contentInsets = .zero
        configuration.image = NativeNavMenuGlyph.image(for: symbol)
        configuration.baseForegroundColor = tint
        configuration.preferredSymbolConfigurationForImage =
            UIImage.SymbolConfiguration(pointSize: 20, weight: .medium)
        button.configuration = configuration
        button.accessibilityLabel = title
        button.accessibilityHint = Tr("轻点打开菜单")
        button.setGlassBackground(showsGlassBackground)
        button.menu = UIMenu(
            title: "",
            // 使用紧凑的原生竖向菜单，贴着标题宽度收口，不拉出系统大卡右侧空白。
            preferredElementSize: .small,
            children: items.map { item in
                UIAction(
                    title: item.title,
                    image: UIImage(systemName: item.symbol),
                    identifier: UIAction.Identifier(item.id),
                    attributes: item.destructive ? [.destructive] : []
                ) { _ in
                    item.action()
                }
            }
        )
    }
}

private enum NativeNavMenuGlyph {
    static func image(for symbol: String) -> UIImage? {
        guard symbol == "line.3.horizontal" else {
            return UIImage(systemName: symbol)
        }
        let side: CGFloat = 20
        let format = UIGraphicsImageRendererFormat()
        format.scale = 0
        format.opaque = false
        return UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { _ in
            UIColor.black.setStroke()
            let path = UIBezierPath()
            path.lineWidth = 1.8
            path.lineCapStyle = .round
            for y in [5.2, 10.0, 14.8] {
                path.move(to: CGPoint(x: 2.5, y: y))
                path.addLine(to: CGPoint(x: 17.5, y: y))
            }
            path.stroke()
        }.withRenderingMode(.alwaysTemplate)
    }
}

final class NativeNavMenuControl: UIButton {
    private let glassView = UIVisualEffectView(effect: nil)
    private var wantsGlass = false

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(
                withDuration: 0.12,
                delay: 0,
                options: [.beginFromCurrentState, .allowUserInteraction]
            ) {
                self.alpha = self.isHighlighted ? 0.76 : 1
                self.transform = self.isHighlighted
                    ? CGAffineTransform(scaleX: 0.96, y: 0.96)
                    : .identity
            }
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        glassView.isUserInteractionEnabled = false
        glassView.isAccessibilityElement = false
        glassView.clipsToBounds = true
        glassView.layer.cornerCurve = .continuous
        insertSubview(glassView, at: 0)
        updateGlassEffect()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setGlassBackground(_ enabled: Bool) {
        wantsGlass = enabled
        glassView.isHidden = !enabled
        updateGlassEffect()
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        glassView.frame = bounds.insetBy(dx: 4, dy: 4)
        glassView.layer.cornerRadius = min(glassView.bounds.width,
                                           glassView.bounds.height) / 2
        sendSubviewToBack(glassView)
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.userInterfaceStyle != traitCollection.userInterfaceStyle {
            updateGlassEffect()
        }
    }

    private func updateGlassEffect() {
        guard wantsGlass else {
            glassView.effect = nil
            return
        }
        glassView.effect = nativeSystemGlassEffect(
            interactive: true,
            dark: traitCollection.userInterfaceStyle == .dark
        )
    }
}
