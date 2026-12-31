import SwiftUI
import UIKit

/// Shared visual and interaction tokens. Product surfaces should compose from
/// these values instead of introducing page-specific spacing, radii or motion.
enum XDesign {
    enum Space {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 20
        static let xl: CGFloat = 24
    }

    enum Radius {
        static let row: CGFloat = 8
        static let card: CGFloat = 12
        static let media: CGFloat = 18
        static let sheet: CGFloat = 20
    }

    enum Hit {
        static let minimum: CGFloat = 44
        static let compact: CGFloat = 36
    }

    enum Motion {
        static let press = 0.075
        static let release = 0.20
        static let control = 0.18
        static let page = 0.28
    }

    enum Stroke {
        static let hairline: CGFloat = 0.5
    }

    enum Layout {
        static let pageInset = Space.md
        static let conversationRow: CGFloat = 74
        static let contactRow: CGFloat = 56
        static let compactBar: CGFloat = 44
        static let plusTile: CGFloat = 48
        static let dockCompactInset: CGFloat = 22
        static let dockRegularInset: CGFloat = 26
        static let dockLargeInset: CGFloat = 28
        static let dockWideInset: CGFloat = 30
        static let dockSafeAreaGap: CGFloat = 14
        static let dockVisualHeight: CGFloat = 49
        static let dockCornerRadius: CGFloat = 25

        static func dockInset(for referenceWidth: CGFloat) -> CGFloat {
            switch referenceWidth {
            case ..<380:
                return dockCompactInset
            case ..<398:
                return dockRegularInset
            case ..<426:
                return dockLargeInset
            default:
                return dockWideInset
            }
        }
    }

    enum Surface {
        static var canvas: Color { C.pageBg }
        static var raised: Color { C.cardBg }
        static var field: Color { C.searchBg }
        static var ink: Color { C.label }
        static var secondaryInk: Color { C.subLabel }
        static var tertiaryInk: Color { C.time }
        static var divider: Color { C.hairline }
    }

    enum TextRole {
        case pageTitle
        case sectionTitle
        case rowTitle
        case body
        case secondary
        case meta
        case caption
        case tab

        var size: CGFloat {
            switch self {
            case .pageTitle: return 17
            case .sectionTitle: return 13
            case .rowTitle: return 17
            case .body: return 16
            case .secondary: return 13
            case .meta: return 12
            case .caption: return 11
            case .tab: return 10
            }
        }

        var weight: Font.Weight {
            switch self {
            case .pageTitle, .sectionTitle: return .semibold
            case .rowTitle: return .medium
            default: return .regular
            }
        }

        var uiStyle: UIFont.TextStyle {
            switch self {
            case .pageTitle, .rowTitle: return .headline
            case .sectionTitle: return .subheadline
            case .body: return .body
            case .secondary: return .subheadline
            case .meta: return .footnote
            case .caption, .tab: return .caption2
            }
        }
    }

    static func font(_ role: TextRole) -> Font {
        systemTextFont(role.size, role.weight, relativeTo: role.uiStyle)
    }

    static func uiFont(_ role: TextRole) -> UIFont {
        let preferred = max(9, role.size * fontScale * CareMode.scale)
        let metrics = UIFontMetrics(forTextStyle: role.uiStyle)
        if !AppFontPrefs.family.isEmpty,
           let name = pfName(role.weight),
           let font = UIFont(name: name, size: preferred) {
            return metrics.scaledFont(
                for: font,
                maximumPointSize: preferred * 1.35
            )
        }
        return metrics.scaledFont(
            for: .systemFont(
                ofSize: preferred,
                weight: role.weight == .semibold ? .semibold
                    : (role.weight == .medium ? .medium : .regular)
            ),
            maximumPointSize: preferred * 1.35
        )
    }
}

enum SystemHaptics {
    private static let selectionGenerator = UISelectionFeedbackGenerator()
    private static let softGenerator = UIImpactFeedbackGenerator(style: .soft)
    private static let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private static let mediumGenerator = UIImpactFeedbackGenerator(style: .medium)
    private static let notificationGenerator = UINotificationFeedbackGenerator()

    static func prepare() {
        selectionGenerator.prepare()
        softGenerator.prepare()
        lightGenerator.prepare()
        mediumGenerator.prepare()
        notificationGenerator.prepare()
    }

    static func selection() {
        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
    }

    static func soft() {
        softGenerator.impactOccurred(intensity: 0.72)
        softGenerator.prepare()
    }

    static func light() {
        lightGenerator.impactOccurred(intensity: 0.78)
        lightGenerator.prepare()
    }

    static func medium() {
        mediumGenerator.impactOccurred(intensity: 0.84)
        mediumGenerator.prepare()
    }

    static func success() {
        notificationGenerator.notificationOccurred(.success)
        notificationGenerator.prepare()
    }

    static func warning() {
        notificationGenerator.notificationOccurred(.warning)
        notificationGenerator.prepare()
    }

    static func error() {
        notificationGenerator.notificationOccurred(.error)
        notificationGenerator.prepare()
    }
}

private struct XPressFeedbackModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    let pressed: Bool
    let scale: CGFloat
    let opacity: Double

    private var animation: Animation? {
        guard !reduceMotion else { return nil }
        return pressed
            ? .easeOut(duration: 0.06)
            : .interactiveSpring(
                response: 0.34,
                dampingFraction: 0.64,
                blendDuration: 0.03
            )
    }

    func body(content: Content) -> some View {
        content
            .opacity(pressed ? 0.72 : 1)
            .brightness(
                pressed
                    ? (colorScheme == .dark ? 0.11 : 0.055)
                    : 0
            )
            .saturation(pressed ? 1.08 : 1)
            .scaleEffect(pressed && !reduceMotion ? scale : 1)
            .offset(y: pressed && !reduceMotion ? 0.45 : 0)
            .animation(animation, value: pressed)
    }
}

private struct XHitExpansionModifier: ViewModifier {
    let amount: CGFloat

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .padding(amount)
            .contentShape(Rectangle())
            .padding(-amount)
    }
}

extension View {
    func xPressFeedback(
        _ pressed: Bool,
        scale: CGFloat = 0.97,
        opacity: Double = 0.82
    ) -> some View {
        modifier(
            XPressFeedbackModifier(
                pressed: pressed,
                scale: scale,
                opacity: opacity
            )
        )
    }

    func xHitExpansion(_ amount: CGFloat = 5) -> some View {
        modifier(XHitExpansionModifier(amount: amount))
    }
}

struct XDesignPressStyle: ButtonStyle {
    var scale: CGFloat = 0.98

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .xPressFeedback(
                configuration.isPressed,
                scale: scale,
                opacity: 0.78
            )
    }
}
