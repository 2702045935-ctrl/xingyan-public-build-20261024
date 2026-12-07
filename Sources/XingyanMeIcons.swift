import SwiftUI

/// Xingyan's own 24-unit icon family for the Me page. One rounded stroke
/// family and one orbital node keep every semantic glyph in the same system.
struct XingyanMeGlyph: View {
    enum Kind {
        case pay
        case service
        case saved
        case moments
        case works
        case wallet
        case member
        case security
        case storage
        case settings
        case shop
        case nearby
        case profile
        case miniApps
        case people
        case smile
        case generic
    }

    let kind: Kind

    init(action: String?, symbol: String) {
        let action = (action ?? "").lowercased()
        let symbol = symbol.lowercased()
        switch action {
        case "pay", "paycode", "balance", "bills", "paypassword", "payscore":
            kind = .pay
        case "service", "help":
            kind = .service
        case "favorites":
            kind = .saved
        case "moments", "officialaccounts", "feed":
            kind = .moments
        case "works", "channels":
            kind = .works
        case "cards", "wallet", "banks":
            kind = .wallet
        case "member", "growth", "level":
            kind = .member
        case "security", "identity", "status":
            kind = .security
        case "storage":
            kind = .storage
        case "settings", "plugins":
            kind = .settings
        case "shop", "mall":
            kind = .shop
        case "nearby", "live", "shake":
            kind = .nearby
        case "profile", "newfriends", "tags":
            kind = .profile
        case "miniapps", "miniapp", "games":
            kind = .miniApps
        case "groups", "chatonly", "official":
            kind = .people
        default:
            if symbol.contains("gear") { kind = .settings }
            else if symbol.contains("face") { kind = .smile }
            else if symbol.contains("person.2") || symbol.contains("person.3") {
                kind = .people
            } else { kind = .generic }
        }
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 24
            let main = StrokeStyle(
                lineWidth: 1.55 * scale,
                lineCap: .round,
                lineJoin: .round
            )
            let fine = StrokeStyle(
                lineWidth: 1.25 * scale,
                lineCap: .round,
                lineJoin: .round
            )
            let ink = Color.white

            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: x * scale, y: y * scale)
            }

            func rect(_ x: CGFloat, _ y: CGFloat,
                      _ width: CGFloat, _ height: CGFloat) -> CGRect {
                CGRect(
                    x: x * scale,
                    y: y * scale,
                    width: width * scale,
                    height: height * scale
                )
            }

            func line(_ points: [CGPoint],
                      style: StrokeStyle = main) {
                var path = Path()
                guard let first = points.first else { return }
                path.move(to: first)
                for next in points.dropFirst() { path.addLine(to: next) }
                context.stroke(path, with: .color(ink), style: style)
            }

            switch kind {
            case .pay:
                context.stroke(
                    Path(roundedRect: rect(3, 6, 18, 12), cornerRadius: 3 * scale),
                    with: .color(ink),
                    style: main
                )
                line([point(7.7, 9.4), point(11, 12.5), point(14.3, 9.4)])
                line([point(11, 12.5), point(11, 16.1)])
                line([point(8.6, 13.1), point(13.4, 13.1)], style: fine)
                line([point(8.6, 14.7), point(13.4, 14.7)], style: fine)
            case .service:
                var arc = Path()
                arc.addArc(
                    center: point(12, 12.5),
                    radius: 7.2 * scale,
                    startAngle: .degrees(190),
                    endAngle: .degrees(350),
                    clockwise: false
                )
                context.stroke(arc, with: .color(ink), style: main)
                context.fill(
                    Path(roundedRect: rect(3.4, 12.2, 3.5, 5.1),
                         cornerRadius: 1.4 * scale),
                    with: .color(ink)
                )
                context.fill(
                    Path(roundedRect: rect(17.1, 12.2, 3.5, 5.1),
                         cornerRadius: 1.4 * scale),
                    with: .color(ink)
                )
            case .saved:
                star(context: &context, center: point(12, 12.3),
                     outer: 8.1 * scale, ink: ink, style: main)
            case .moments:
                var ring = Path()
                ring.addEllipse(in: rect(3.2, 3.2, 17.6, 17.6))
                context.stroke(ring, with: .color(ink), style: main)
                line([
                    point(5.4, 16.8), point(9.2, 12.6),
                    point(12.0, 15.0), point(14.7, 11.7), point(18.5, 16.8)
                ])
                context.fill(
                    Path(ellipseIn: rect(14.2, 6.1, 2.8, 2.8)),
                    with: .color(ink)
                )
            case .works:
                context.stroke(
                    Path(roundedRect: rect(3.2, 5.4, 17.6, 13.2),
                         cornerRadius: 3.2 * scale),
                    with: .color(ink),
                    style: main
                )
                var play = Path()
                play.move(to: point(9.5, 8.7))
                play.addLine(to: point(9.5, 15.3))
                play.addLine(to: point(15.3, 12))
                play.closeSubpath()
                context.fill(play, with: .color(ink))
            case .wallet:
                context.stroke(
                    Path(roundedRect: rect(3.2, 6, 17.6, 12),
                         cornerRadius: 3 * scale),
                    with: .color(ink),
                    style: main
                )
                line([point(3.4, 9.2), point(20.6, 9.2)], style: fine)
                context.fill(
                    Path(roundedRect: rect(13.8, 11.2, 6.8, 4.2),
                         cornerRadius: 1.5 * scale),
                    with: .color(ink)
                )
            case .member:
                var crown = Path()
                crown.move(to: point(3.8, 17.5))
                crown.addLine(to: point(5.2, 7.7))
                crown.addLine(to: point(9.1, 11.4))
                crown.addLine(to: point(12, 6.4))
                crown.addLine(to: point(14.9, 11.4))
                crown.addLine(to: point(18.8, 7.7))
                crown.addLine(to: point(20.2, 17.5))
                crown.closeSubpath()
                context.fill(crown, with: .color(ink))
            case .security:
                var shield = Path()
                shield.move(to: point(12, 3.2))
                shield.addLine(to: point(19.2, 6.1))
                shield.addLine(to: point(18.2, 14.7))
                shield.addLine(to: point(12, 20.8))
                shield.addLine(to: point(5.8, 14.7))
                shield.addLine(to: point(4.8, 6.1))
                shield.closeSubpath()
                context.stroke(shield, with: .color(ink), style: main)
                line([point(8.0, 12.0), point(10.8, 15.0), point(16.5, 8.8)])
            case .storage:
                context.stroke(
                    Path(roundedRect: rect(3.2, 5.8, 17.6, 12.4),
                         cornerRadius: 3 * scale),
                    with: .color(ink),
                    style: main
                )
                line([point(3.5, 14.2), point(20.5, 14.2)], style: fine)
                context.fill(
                    Path(ellipseIn: rect(6.2, 16.0, 1.8, 1.8)),
                    with: .color(ink)
                )
                context.fill(
                    Path(ellipseIn: rect(16.0, 16.0, 1.8, 1.8)),
                    with: .color(ink)
                )
            case .settings:
                var ring = Path()
                ring.addEllipse(in: rect(4.1, 4.1, 15.8, 15.8))
                context.stroke(ring, with: .color(ink), style: main)
                for index in 0..<8 {
                    let angle = CGFloat(index) * .pi / 4
                    let inner = point(
                        12 + cos(angle) * 8.6,
                        12 + sin(angle) * 8.6
                    )
                    let outer = point(
                        12 + cos(angle) * 10.4,
                        12 + sin(angle) * 10.4
                    )
                    line([inner, outer], style: fine)
                }
                context.fill(
                    Path(ellipseIn: rect(9.6, 9.6, 4.8, 4.8)),
                    with: .color(ink)
                )
            case .shop:
                context.stroke(
                    Path(roundedRect: rect(5.1, 7.2, 13.8, 13.1),
                         cornerRadius: 2.8 * scale),
                    with: .color(ink),
                    style: main
                )
                var handle = Path()
                handle.addArc(
                    center: point(12, 8.0),
                    radius: 3.4 * scale,
                    startAngle: .degrees(180),
                    endAngle: .degrees(360),
                    clockwise: false
                )
                context.stroke(handle, with: .color(ink), style: main)
            case .nearby:
                var pin = Path()
                pin.move(to: point(12, 20.7))
                pin.addCurve(
                    to: point(5.1, 9.9),
                    control1: point(9.6, 17.3),
                    control2: point(5.1, 13.6)
                )
                pin.addCurve(
                    to: point(18.9, 9.9),
                    control1: point(5.1, 3.7),
                    control2: point(18.9, 3.7)
                )
                pin.addCurve(
                    to: point(12, 20.7),
                    control1: point(18.9, 13.6),
                    control2: point(14.4, 17.3)
                )
                context.stroke(pin, with: .color(ink), style: main)
                context.fill(
                    Path(ellipseIn: rect(9.4, 7.1, 5.2, 5.2)),
                    with: .color(ink)
                )
            case .profile:
                var orbit = Path()
                orbit.addEllipse(in: rect(3.1, 3.1, 17.8, 17.8))
                context.stroke(orbit, with: .color(ink), style: fine)
                context.fill(
                    Path(ellipseIn: rect(8.8, 5.2, 6.4, 6.4)),
                    with: .color(ink)
                )
                var shoulders = Path()
                shoulders.move(to: point(5.9, 19.5))
                shoulders.addCurve(
                    to: point(18.1, 19.5),
                    control1: point(7.0, 13.7),
                    control2: point(17.0, 13.7)
                )
                context.stroke(shoulders, with: .color(ink), style: main)
            case .miniApps:
                for (x, y, w, h) in [
                    (3.7, 3.7, 7.2, 7.2),
                    (13.1, 3.7, 7.2, 7.2),
                    (3.7, 13.1, 7.2, 7.2),
                    (13.1, 13.1, 7.2, 7.2)
                ] {
                    context.stroke(
                        Path(roundedRect: rect(x, y, w, h),
                             cornerRadius: 2.1 * scale),
                        with: .color(ink),
                        style: main
                    )
                }
            case .people:
                context.fill(
                    Path(ellipseIn: rect(5.7, 4.5, 6.1, 6.1)),
                    with: .color(ink)
                )
                context.fill(
                    Path(ellipseIn: rect(13.4, 5.8, 5.2, 5.2)),
                    with: .color(ink)
                )
                var front = Path()
                front.move(to: point(3.7, 19.7))
                front.addCurve(
                    to: point(14.2, 19.7),
                    control1: point(4.9, 13.7),
                    control2: point(13.0, 13.7)
                )
                context.stroke(front, with: .color(ink), style: main)
                var back = Path()
                back.move(to: point(13.5, 18.9))
                back.addCurve(
                    to: point(20.5, 18.4),
                    control1: point(15.2, 14.8),
                    control2: point(19.5, 14.9)
                )
                context.stroke(back, with: .color(ink), style: fine)
            case .smile:
                var face = Path()
                face.addEllipse(in: rect(3.4, 3.4, 17.2, 17.2))
                context.stroke(face, with: .color(ink), style: main)
                context.fill(
                    Path(ellipseIn: rect(8.1, 8.3, 1.8, 1.8)),
                    with: .color(ink)
                )
                context.fill(
                    Path(ellipseIn: rect(14.1, 8.3, 1.8, 1.8)),
                    with: .color(ink)
                )
                var smile = Path()
                smile.addArc(
                    center: point(12, 12.2),
                    radius: 4.6 * scale,
                    startAngle: .degrees(25),
                    endAngle: .degrees(155),
                    clockwise: false
                )
                context.stroke(smile, with: .color(ink), style: main)
            case .generic:
                var orbit = Path()
                orbit.addEllipse(in: rect(3.2, 3.2, 17.6, 17.6))
                context.stroke(orbit, with: .color(ink), style: main)
                context.fill(
                    Path(ellipseIn: rect(9.3, 9.3, 5.4, 5.4)),
                    with: .color(ink)
                )
                line([point(12, 3.2), point(12, 20.8)], style: fine)
            }

            context.fill(
                Path(ellipseIn: rect(20.0, 3.4, 1.7, 1.7)),
                with: .color(ink.opacity(0.92))
            )
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func star(context: inout GraphicsContext,
                      center: CGPoint,
                      outer: CGFloat,
                      ink: Color,
                      style: StrokeStyle) {
        var path = Path()
        for index in 0..<10 {
            let angle = -CGFloat.pi / 2 + CGFloat(index) * .pi / 5
            let radius = index.isMultiple(of: 2) ? outer : outer * 0.46
            let point = CGPoint(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )
            if index == 0 { path.move(to: point) }
            else { path.addLine(to: point) }
        }
        path.closeSubpath()
        context.stroke(path, with: .color(ink), style: style)
    }
}
