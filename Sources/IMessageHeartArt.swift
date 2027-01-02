import SwiftUI
import UIKit

/// Apple Messages-style glossy heart. The classic, symmetrical silhouette is
/// shared by the full-screen effect, live preview and tiny rising hearts.
enum IMessageHeartArt {
    static let referenceSize = CGSize(width: 240, height: 224)

    static let image: UIImage = renderImage()
    static let cgImage: CGImage = image.cgImage
        ?? UIImage().cgImage!
    static let loveMoteImage: CGImage = renderLoveMote()

    static func path(in rect: CGRect) -> Path {
        Path(uiPath(in: rect).cgPath)
    }

    static func uiPath(in rect: CGRect) -> UIBezierPath {
        let path = UIBezierPath()
        path.move(to: point(rect, 0.50, 0.955))
        path.addCurve(
            to: point(rect, 0.070, 0.350),
            controlPoint1: point(rect, 0.315, 0.835),
            controlPoint2: point(rect, 0.070, 0.605)
        )
        path.addCurve(
            to: point(rect, 0.315, 0.105),
            controlPoint1: point(rect, 0.070, 0.175),
            controlPoint2: point(rect, 0.185, 0.070)
        )
        path.addCurve(
            to: point(rect, 0.500, 0.258),
            controlPoint1: point(rect, 0.405, 0.100),
            controlPoint2: point(rect, 0.478, 0.165)
        )
        path.addCurve(
            to: point(rect, 0.685, 0.105),
            controlPoint1: point(rect, 0.522, 0.165),
            controlPoint2: point(rect, 0.595, 0.100)
        )
        path.addCurve(
            to: point(rect, 0.930, 0.350),
            controlPoint1: point(rect, 0.815, 0.070),
            controlPoint2: point(rect, 0.930, 0.175)
        )
        path.addCurve(
            to: point(rect, 0.500, 0.955),
            controlPoint1: point(rect, 0.930, 0.605),
            controlPoint2: point(rect, 0.685, 0.835)
        )
        path.close()
        return path
    }

    private static func renderImage() -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = 3
        format.preferredRange = .extended
        return UIGraphicsImageRenderer(
            size: referenceSize,
            format: format
        ).image { renderer in
            let context = renderer.cgContext
            let rect = CGRect(
                origin: .zero,
                size: referenceSize
            ).insetBy(dx: 4, dy: 4)
            context.setAllowsAntialiasing(true)
            context.setShouldAntialias(true)
            drawBody(in: context, rect: rect)
        }
    }

    private static func drawBody(
        in context: CGContext,
        rect: CGRect
    ) {
        let silhouette = uiPath(in: rect)

        context.saveGState()
        context.addPath(silhouette.cgPath)
        context.clip()

        let baseColors = [
            UIColor(hex: 0xFF8894).cgColor,
            UIColor(hex: 0xFF4665).cgColor,
            UIColor(hex: 0xF3184C).cgColor,
            UIColor(hex: 0xC3073B).cgColor,
            UIColor(hex: 0x790022).cgColor
        ] as CFArray
        if let base = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: baseColors,
            locations: [0, 0.22, 0.54, 0.80, 1]
        ) {
            context.drawLinearGradient(
                base,
                start: CGPoint(
                    x: rect.minX + rect.width * 0.27,
                    y: rect.minY + rect.height * 0.04
                ),
                end: CGPoint(
                    x: rect.minX + rect.width * 0.73,
                    y: rect.maxY
                ),
                options: []
            )
        }

        let volume = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [
                UIColor.white.withAlphaComponent(0.48).cgColor,
                UIColor(hex: 0xFFDCE2).withAlphaComponent(0.20).cgColor,
                UIColor.clear.cgColor
            ] as CFArray,
            locations: [0, 0.34, 1]
        )
        if let volume {
            let center = CGPoint(
                x: rect.minX + rect.width * 0.33,
                y: rect.minY + rect.height * 0.29
            )
            context.drawRadialGradient(
                volume,
                startCenter: center,
                startRadius: 0,
                endCenter: center,
                endRadius: rect.width * 0.48,
                options: []
            )
        }

        let rightLight = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [
                UIColor(hex: 0xFFB5BD).withAlphaComponent(0.28).cgColor,
                UIColor.clear.cgColor
            ] as CFArray,
            locations: [0, 1]
        )
        if let rightLight {
            let center = CGPoint(
                x: rect.minX + rect.width * 0.73,
                y: rect.minY + rect.height * 0.25
            )
            context.drawRadialGradient(
                rightLight,
                startCenter: center,
                startRadius: 0,
                endCenter: center,
                endRadius: rect.width * 0.31,
                options: []
            )
        }

        if let lowerShade = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [
                UIColor.clear.cgColor,
                UIColor(hex: 0x560017).withAlphaComponent(0.38).cgColor
            ] as CFArray,
            locations: [0, 1]
        ) {
            context.drawLinearGradient(
                lowerShade,
                start: CGPoint(
                    x: rect.midX,
                    y: rect.minY + rect.height * 0.49
                ),
                end: CGPoint(
                    x: rect.midX,
                    y: rect.maxY
                ),
                options: []
            )
        }

        let cleft = UIBezierPath()
        cleft.move(to: point(rect, 0.50, 0.255))
        cleft.addCurve(
            to: point(rect, 0.50, 0.405),
            controlPoint1: point(rect, 0.525, 0.300),
            controlPoint2: point(rect, 0.525, 0.355)
        )
        stroke(
            cleft,
            width: rect.width * 0.018,
            color: UIColor(hex: 0x680018)
                .withAlphaComponent(0.17),
            in: context
        )
        let cleftLight = UIBezierPath()
        cleftLight.move(to: point(rect, 0.50, 0.430))
        cleftLight.addCurve(
            to: point(rect, 0.50, 0.665),
            controlPoint1: point(rect, 0.525, 0.500),
            controlPoint2: point(rect, 0.525, 0.585)
        )
        stroke(
            cleftLight,
            width: rect.width * 0.012,
            color: UIColor.white.withAlphaComponent(0.075),
            in: context
        )

        let glossyArc = UIBezierPath()
        glossyArc.move(to: point(rect, 0.195, 0.430))
        glossyArc.addCurve(
            to: point(rect, 0.345, 0.180),
            controlPoint1: point(rect, 0.180, 0.270),
            controlPoint2: point(rect, 0.245, 0.195)
        )
        let gloss: [(CGFloat, CGFloat)] = [
            (0.058, 0.065),
            (0.032, 0.125),
            (0.014, 0.250),
            (0.0055, 0.520)
        ]
        for (width, alpha) in gloss {
            stroke(
                glossyArc,
                width: rect.width * width,
                color: UIColor.white.withAlphaComponent(alpha),
                in: context
            )
        }

        if let glint = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [
                UIColor.white.withAlphaComponent(0.72).cgColor,
                UIColor.white.withAlphaComponent(0.16).cgColor,
                UIColor.clear.cgColor
            ] as CFArray,
            locations: [0, 0.36, 1]
        ) {
            let center = CGPoint(
                x: rect.minX + rect.width * 0.325,
                y: rect.minY + rect.height * 0.235
            )
            context.saveGState()
            context.translateBy(x: center.x, y: center.y)
            context.scaleBy(x: 1.0, y: 0.68)
            context.drawRadialGradient(
                glint,
                startCenter: .zero,
                startRadius: 0,
                endCenter: .zero,
                endRadius: rect.width * 0.075,
                options: []
            )
            context.restoreGState()
        }

        context.restoreGState()

        context.saveGState()
        context.addPath(silhouette.cgPath)
        context.setStrokeColor(
            UIColor(hex: 0xFFCCD5)
                .withAlphaComponent(0.24).cgColor
        )
        context.setLineWidth(rect.width * 0.009)
        context.setLineJoin(.round)
        context.strokePath()
        context.restoreGState()
    }

    private static func renderLoveMote() -> CGImage {
        let side: CGFloat = 32
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = 3
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { renderer in
            let context = renderer.cgContext
            let rect = CGRect(
                x: 3,
                y: 3,
                width: 26,
                height: 26
            )
            let heart = uiPath(in: rect)
            context.addPath(heart.cgPath)
            context.clip()
            if let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [
                    UIColor.white.cgColor,
                    UIColor.white.withAlphaComponent(0.82).cgColor
                ] as CFArray,
                locations: [0, 1]
            ) {
                context.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: rect.minX, y: rect.minY),
                    end: CGPoint(x: rect.minX, y: rect.maxY),
                    options: []
                )
            }
        }
        return image.cgImage ?? UIImage().cgImage!
    }

    private static func stroke(
        _ path: UIBezierPath,
        width: CGFloat,
        color: UIColor,
        in context: CGContext
    ) {
        context.addPath(path.cgPath)
        context.setStrokeColor(color.cgColor)
        context.setLineWidth(width)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.strokePath()
    }

    private static func point(
        _ rect: CGRect,
        _ x: CGFloat,
        _ y: CGFloat
    ) -> CGPoint {
        CGPoint(
            x: rect.minX + rect.width * x,
            y: rect.minY + rect.height * y
        )
    }
}
