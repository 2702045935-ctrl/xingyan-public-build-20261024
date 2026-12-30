import SwiftUI

enum OrbitTheme {
    static var canvas: Color { C.pageBg }
    static var raised: Color { C.cardBg }
    static var field: Color { C.searchBg }
    static var fieldRaised: Color { C.fieldBg }
    static var ink: Color { C.label }
    static var secondary: Color { C.subLabel }
    static var tertiary: Color { C.time }
    static var divider: Color { C.hairline }
    static let jade = Color.dyn(0x24C77F, 0x3AD48C)
    static let jadeDeep = Color.dyn(0x177D55, 0x52E09B)
    static let jadeHighlight = Color.dyn(0x0A8F6A, 0x42D49D)
    static let jadeSoft = Color.dyn(0xDDF8EB, 0x123A2A)
    static let gold = Color.dyn(0xC18A32, 0xE3B464)

    static let card = RoundedRectangle(
        cornerRadius: XDesign.Radius.card,
        style: .continuous
    )
    static let control = RoundedRectangle(
        cornerRadius: XDesign.Radius.card,
        style: .continuous
    )

    static func cardBackground(_ fill: Color = raised) -> some View {
        card
            .fill(fill)
            .overlay(card.stroke(divider, lineWidth: XDesign.Stroke.hairline))
    }
}

/// Shared semantic colors for account, drawer and settings surfaces.
/// Brand/current/online actions use jade; destructive and expired states use
/// the app danger red. Surfaces and text stay on the global neutral ladder.
enum AppSemanticColor {
    static var accent: Color { OrbitTheme.jade }
    static var accentDeep: Color { OrbitTheme.jadeDeep }
    static var highlight: Color { OrbitTheme.jadeHighlight }
    static var accentSoft: Color { OrbitTheme.jadeSoft }
    static var positive: Color { OrbitTheme.jade }
    static var warning: Color { OrbitTheme.gold }
    static var danger: Color { C.red }
    static var primaryText: Color { OrbitTheme.ink }
    static var secondaryText: Color { OrbitTheme.secondary }
    static var tertiaryText: Color { OrbitTheme.tertiary }
    static var divider: Color { OrbitTheme.divider }
    static var canvas: Color { OrbitTheme.canvas }
    static var surface: Color { OrbitTheme.raised }
    static var field: Color { OrbitTheme.field }
}

struct OrbitSectionLabel: View {
    let text: String
    var count: Int? = nil

    var body: some View {
        HStack(spacing: 8) {
            Text(text)
                .font(XDesign.font(.sectionTitle))
                .foregroundStyle(OrbitTheme.secondary)
                .tracking(0.6)
            if let count {
                Text("\(count)")
                    .font(XDesign.font(.caption))
                    .foregroundStyle(OrbitTheme.jade)
                    .padding(.horizontal, 6)
                    .frame(height: 18)
                    .background(Capsule().fill(OrbitTheme.jadeSoft))
            }
            Spacer(minLength: 0)
        }
    }
}

struct OrbitUnreadBadge: View {
    let count: Int
    var muted = false

    var body: some View {
        Text(UnreadBadgeText.value(count))
            .font(pfExact(11.5, .semibold))
            .foregroundStyle(.white.opacity(muted ? 0.78 : 1))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, count > 9 ? 5.5 : 0)
            .frame(
                minWidth: ChatBadgeMetrics.minSide,
                minHeight: ChatBadgeMetrics.minSide
            )
            .background(Capsule().fill(ChatNotificationVisual.gradient))
            .overlay(
                Capsule().stroke(
                    OrbitTheme.raised,
                    lineWidth: ChatBadgeMetrics.ring
                )
            )
            .opacity(muted ? 0.68 : 1)
    }
}
