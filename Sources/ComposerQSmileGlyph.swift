import SwiftUI

/// Compact Q-style smiley used by the composer. It deliberately avoids
/// emoji artwork and SF Symbol's rigid circle so it sits naturally beside
/// the native glass controls at small sizes.
struct ComposerQSmileGlyph: View {
    var color: Color = .primary

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(
                    color,
                    style: StrokeStyle(
                        lineWidth: 1.85,
                        lineCap: .round,
                        lineJoin: .round
                    )
                )
                .frame(width: 19.2, height: 18.8)
                .offset(y: 0.25)

            HStack(spacing: 5.5) {
                Capsule()
                    .frame(width: 2.15, height: 2.8)
                Capsule()
                    .frame(width: 2.15, height: 2.8)
            }
            .foregroundStyle(color)
            .offset(y: -1.9)

            ComposerQSmileArc()
                .stroke(
                    color,
                    style: StrokeStyle(
                        lineWidth: 1.85,
                        lineCap: .round,
                        lineJoin: .round
                    )
                )
                .frame(width: 9.4, height: 4.6)
                .offset(y: 3.35)

            HStack(spacing: 13.2) {
                Circle().frame(width: 1.35, height: 1.35)
                Circle().frame(width: 1.35, height: 1.35)
            }
            .foregroundStyle(color)
            .opacity(0.50)
            .offset(y: 1.4)
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}

private struct ComposerQSmileArc: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.30))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.30),
            control: CGPoint(x: rect.midX, y: rect.maxY + rect.height * 0.25)
        )
        return path
    }
}
