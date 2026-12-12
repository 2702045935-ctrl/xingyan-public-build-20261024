import SwiftUI

struct MiniLocationEarth: View {
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: Color(hex: 0x67D8FF), location: 0),
                            .init(color: Color(hex: 0x258BC9), location: 0.46),
                            .init(color: Color(hex: 0x0D4F8B), location: 0.82),
                            .init(color: Color(hex: 0x062B52), location: 1)
                        ],
                        center: UnitPoint(x: 0.30, y: 0.23),
                        startRadius: 0,
                        endRadius: 11
                    )
                )

            MiniEarthContinents()
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0x8AD46A),
                            Color(hex: 0x3E9A5A),
                            Color(hex: 0x1C673F)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(Circle())

            MiniEarthClouds()
                .stroke(
                    Color.white.opacity(0.42),
                    style: StrokeStyle(lineWidth: 0.75, lineCap: .round)
                )
                .clipShape(Circle())

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.48),
                            Color.white.opacity(0.08),
                            .clear
                        ],
                        center: UnitPoint(x: 0.27, y: 0.20),
                        startRadius: 0,
                        endRadius: 8
                    )
                )

            Circle()
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.68),
                            Color.white.opacity(0.08),
                            Color.black.opacity(0.30)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.7
                )
        }
        .frame(width: 17, height: 17)
        .shadow(color: Color.black.opacity(0.22), radius: 2.2, y: 1)
        .offset(y: floating ? -0.75 : 0.75)
        .animation(
            reduceMotion || !surfaceMotionActive
                ? nil
                : .easeInOut(duration: 2.2)
                    .repeatForever(autoreverses: true),
            value: floating
        )
        .onAppear {
            floating = surfaceMotionActive && !reduceMotion
        }
        .onChange(of: surfaceMotionActive) { active in
            floating = active && !reduceMotion
        }
        .onChange(of: reduceMotion) { reduced in
            floating = surfaceMotionActive && !reduced
        }
        .accessibilityHidden(true)
    }
}

private struct MiniEarthContinents: Shape {
    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * x,
                    y: rect.minY + rect.height * y)
        }
        var path = Path()

        path.move(to: point(0.13, 0.26))
        path.addCurve(to: point(0.44, 0.23),
                      control1: point(0.22, 0.13),
                      control2: point(0.36, 0.15))
        path.addCurve(to: point(0.37, 0.52),
                      control1: point(0.50, 0.32),
                      control2: point(0.43, 0.43))
        path.addCurve(to: point(0.20, 0.61),
                      control1: point(0.30, 0.55),
                      control2: point(0.27, 0.65))
        path.addCurve(to: point(0.13, 0.26),
                      control1: point(0.12, 0.49),
                      control2: point(0.08, 0.34))
        path.closeSubpath()

        path.move(to: point(0.51, 0.19))
        path.addCurve(to: point(0.82, 0.36),
                      control1: point(0.64, 0.17),
                      control2: point(0.76, 0.22))
        path.addCurve(to: point(0.68, 0.59),
                      control1: point(0.87, 0.45),
                      control2: point(0.79, 0.52))
        path.addCurve(to: point(0.49, 0.46),
                      control1: point(0.60, 0.58),
                      control2: point(0.53, 0.52))
        path.addCurve(to: point(0.51, 0.19),
                      control1: point(0.44, 0.37),
                      control2: point(0.45, 0.25))
        path.closeSubpath()

        path.move(to: point(0.17, 0.68))
        path.addCurve(to: point(0.43, 0.75),
                      control1: point(0.26, 0.67),
                      control2: point(0.35, 0.69))
        path.addCurve(to: point(0.31, 0.94),
                      control1: point(0.42, 0.84),
                      control2: point(0.38, 0.91))
        path.addCurve(to: point(0.17, 0.68),
                      control1: point(0.20, 0.91),
                      control2: point(0.14, 0.80))
        path.closeSubpath()
        return path
    }
}

private struct MiniEarthClouds: Shape {
    func path(in rect: CGRect) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * x,
                    y: rect.minY + rect.height * y)
        }
        var path = Path()
        path.move(to: point(0.10, 0.43))
        path.addCurve(to: point(0.88, 0.31),
                      control1: point(0.34, 0.34),
                      control2: point(0.67, 0.46))
        path.move(to: point(0.28, 0.74))
        path.addCurve(to: point(0.78, 0.63),
                      control1: point(0.43, 0.68),
                      control2: point(0.61, 0.68))
        return path
    }
}
