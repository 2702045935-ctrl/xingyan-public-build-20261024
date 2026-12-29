import SwiftUI

/// Compact, original little-ghost grimace used by the composer. It avoids
/// emoji artwork and the rigid system smiley while remaining legible at 20pt.
struct ComposerQSmileGlyph: View {
    var color: Color = .primary

    var body: some View {
        ZStack {
            ComposerGhostOutline()
                .stroke(
                    color,
                    style: StrokeStyle(
                        lineWidth: 1.72,
                        lineCap: .round,
                        lineJoin: .round
                    )
                )
                .frame(width: 18.4, height: 18.8)
                .offset(y: 0.25)

            HStack(alignment: .center, spacing: 5.2) {
                Capsule()
                    .frame(width: 2.05, height: 2.8)
                    .rotationEffect(.degrees(-9))
                ComposerGhostWink()
                    .stroke(
                        color,
                        style: StrokeStyle(
                            lineWidth: 1.55,
                            lineCap: .round,
                            lineJoin: .round
                        )
                    )
                    .frame(width: 3.4, height: 2.1)
            }
            .foregroundStyle(color)
            .offset(y: -2.2)

            ComposerGhostGrimace()
                .stroke(
                    color,
                    style: StrokeStyle(
                        lineWidth: 1.62,
                        lineCap: .round,
                        lineJoin: .round
                    )
                )
                .frame(width: 6.5, height: 3.0)
                .offset(y: 1.75)

            Capsule(style: .continuous)
                .fill(color.opacity(0.96))
                .frame(width: 2.25, height: 2.65)
                .rotationEffect(.degrees(18))
                .offset(x: 1.75, y: 3.45)
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}

/// Five native rounded bars for the composer voice control.
struct ComposerFiveBarMicGlyph: View {
    var color: Color = .primary
    private let heights: [CGFloat] = [7.5, 12.5, 18.5, 13, 8]
    private let widths: [CGFloat] = [2.25, 2.45, 2.75, 2.45, 2.25]
    private let opacities: [Double] = [0.72, 0.88, 1.0, 0.90, 0.76]

    var body: some View {
        HStack(alignment: .center, spacing: 2.55) {
            ForEach(Array(heights.enumerated()), id: \.offset) {
                index, height in
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                color.opacity(opacities[index]),
                                color.opacity(opacities[index] * 0.78)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(
                        width: widths[index],
                        height: height
                    )
                    .shadow(
                        color: color.opacity(
                            index == 2 ? 0.22 : 0.08
                        ),
                        radius: index == 2 ? 1.8 : 0.8
                    )
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}

private struct ComposerGhostOutline: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let top = rect.minY + rect.height * 0.43
        let left = rect.minX + rect.width * 0.10
        let right = rect.maxX - rect.width * 0.10
        let bottom = rect.maxY - rect.height * 0.08
        path.move(to: CGPoint(x: left, y: bottom))
        path.addLine(to: CGPoint(x: left, y: top))
        path.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.06),
            control: CGPoint(x: left, y: rect.minY + rect.height * 0.08)
        )
        path.addQuadCurve(
            to: CGPoint(x: right, y: top),
            control: CGPoint(x: right, y: rect.minY + rect.height * 0.08)
        )
        path.addLine(to: CGPoint(x: right, y: bottom))
        path.addQuadCurve(
            to: CGPoint(x: rect.midX + rect.width * 0.18, y: bottom),
            control: CGPoint(x: right - rect.width * 0.10, y: bottom + 2.1)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.midX - rect.width * 0.18, y: bottom),
            control: CGPoint(x: rect.midX, y: bottom - 2.1)
        )
        path.addQuadCurve(
            to: CGPoint(x: left, y: bottom),
            control: CGPoint(x: left + rect.width * 0.10, y: bottom + 2.1)
        )
        path.closeSubpath()
        return path
    }
}

private struct ComposerGhostWink: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY),
            control: CGPoint(x: rect.midX, y: rect.maxY)
        )
        return path
    }
}

private struct ComposerGhostGrimace: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.15))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.15),
            control: CGPoint(x: rect.midX, y: rect.maxY)
        )
        return path
    }
}
