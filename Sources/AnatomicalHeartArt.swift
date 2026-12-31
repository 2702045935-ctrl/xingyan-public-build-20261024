import SwiftUI
import UIKit

/// One shared anatomical-heart artwork for the fullscreen send effect and its
/// picker preview. The silhouette is also used as the clipping mask for the
/// living love particles that rise from the apex.
enum AnatomicalHeartArt {
    static let referenceSize = CGSize(width: 240, height: 280)

    static let image: UIImage = renderImage()
    static let cgImage: CGImage = image.cgImage
        ?? UIImage().cgImage!
    static let loveMoteImage: CGImage = renderLoveMote()

    static func path(in rect: CGRect) -> Path {
        Path(uiPath(in: rect).cgPath)
    }

    static func uiPath(in rect: CGRect) -> UIBezierPath {
        let path = UIBezierPath()
        path.move(to: point(rect, 0.50, 0.93))
        path.addCurve(
            to: point(rect, 0.11, 0.37),
            controlPoint1: point(rect, 0.37, 0.81),
            controlPoint2: point(rect, 0.11, 0.58)
        )
        path.addCurve(
            to: point(rect, 0.38, 0.17),
            controlPoint1: point(rect, 0.11, 0.20),
            controlPoint2: point(rect, 0.30, 0.11)
        )
        path.addCurve(
            to: point(rect, 0.50, 0.28),
            controlPoint1: point(rect, 0.43, 0.20),
            controlPoint2: point(rect, 0.47, 0.24)
        )
        path.addCurve(
            to: point(rect, 0.62, 0.17),
            controlPoint1: point(rect, 0.53, 0.24),
            controlPoint2: point(rect, 0.57, 0.20)
        )
        path.addCurve(
            to: point(rect, 0.89, 0.37),
            controlPoint1: point(rect, 0.70, 0.11),
            controlPoint2: point(rect, 0.89, 0.20)
        )
        path.addCurve(
            to: point(rect, 0.50, 0.93),
            controlPoint1: point(rect, 0.89, 0.58),
            controlPoint2: point(rect, 0.63, 0.81)
        )
        path.close()
        return path
    }

    private static func renderImage() -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = UIScreen.main.scale
        format.preferredRange = .extended
        return UIGraphicsImageRenderer(
            size: referenceSize,
            format: format
        ).image { renderer in
            let context = renderer.cgContext
            let rect = CGRect(origin: .zero, size: referenceSize)
            context.setAllowsAntialiasing(true)
            context.setShouldAntialias(true)
            drawBody(in: context, rect: rect)
        }
    }

    private static func drawVessels(
        in context: CGContext,
        rect: CGRect
    ) {
        let aorta = UIBezierPath()
        aorta.move(to: point(rect, 0.47, 0.26))
        aorta.addCurve(
            to: point(rect, 0.70, 0.23),
            controlPoint1: point(rect, 0.44, 0.08),
            controlPoint2: point(rect, 0.64, 0.02)
        )
        aorta.addCurve(
            to: point(rect, 0.79, 0.19),
            controlPoint1: point(rect, 0.75, 0.11),
            controlPoint2: point(rect, 0.79, 0.13)
        )
        let aorticBranches = UIBezierPath()
        aorticBranches.move(to: point(rect, 0.57, 0.07))
        aorticBranches.addLine(to: point(rect, 0.55, 0.015))
        aorticBranches.move(to: point(rect, 0.66, 0.055))
        aorticBranches.addLine(to: point(rect, 0.67, 0.008))
        aorticBranches.move(to: point(rect, 0.75, 0.11))
        aorticBranches.addLine(to: point(rect, 0.82, 0.035))

        let pulmonary = UIBezierPath()
        pulmonary.move(to: point(rect, 0.38, 0.29))
        pulmonary.addCurve(
            to: point(rect, 0.12, 0.17),
            controlPoint1: point(rect, 0.31, 0.14),
            controlPoint2: point(rect, 0.20, 0.08)
        )
        pulmonary.addCurve(
            to: point(rect, 0.19, 0.33),
            controlPoint1: point(rect, 0.08, 0.23),
            controlPoint2: point(rect, 0.12, 0.30)
        )
        let pulmonaryBranch = UIBezierPath()
        pulmonaryBranch.move(to: point(rect, 0.21, 0.12))
        pulmonaryBranch.addLine(to: point(rect, 0.18, 0.025))

        let venaCava = UIBezierPath()
        venaCava.move(to: point(rect, 0.78, 0.31))
        venaCava.addCurve(
            to: point(rect, 0.86, 0.04),
            controlPoint1: point(rect, 0.83, 0.21),
            controlPoint2: point(rect, 0.81, 0.11)
        )

        context.saveGState()
        context.setShadow(
            offset: CGSize(width: 0, height: 6),
            blur: 15,
            color: UIColor(hex: 0x710D25).withAlphaComponent(0.32).cgColor
        )
        stroke(aorta, width: rect.width * 0.088,
               color: UIColor(hex: 0xB82745), in: context)
        stroke(aorticBranches, width: rect.width * 0.046,
               color: UIColor(hex: 0xBE304D), in: context)
        stroke(pulmonary, width: rect.width * 0.070,
               color: UIColor(hex: 0xC13453), in: context)
        stroke(pulmonaryBranch, width: rect.width * 0.040,
               color: UIColor(hex: 0xBE304D), in: context)
        stroke(venaCava, width: rect.width * 0.062,
               color: UIColor(hex: 0xA62743), in: context)
        context.restoreGState()

        stroke(aorta, width: rect.width * 0.058,
               color: UIColor(hex: 0xE8536D), in: context)
        stroke(aorticBranches, width: rect.width * 0.027,
               color: UIColor(hex: 0xE85A72), in: context)
        stroke(pulmonary, width: rect.width * 0.045,
               color: UIColor(hex: 0xED6681), in: context)
        stroke(pulmonaryBranch, width: rect.width * 0.023,
               color: UIColor(hex: 0xEC617B), in: context)
        stroke(venaCava, width: rect.width * 0.039,
               color: UIColor(hex: 0xD84763), in: context)

        let highlight = UIBezierPath()
        highlight.move(to: point(rect, 0.50, 0.22))
        highlight.addCurve(
            to: point(rect, 0.69, 0.18),
            controlPoint1: point(rect, 0.51, 0.09),
            controlPoint2: point(rect, 0.63, 0.08)
        )
        stroke(highlight, width: rect.width * 0.012,
               color: UIColor.white.withAlphaComponent(0.28),
               in: context)
    }

    private static func drawBody(
        in context: CGContext,
        rect: CGRect
    ) {
        let silhouette = uiPath(in: rect)
        context.saveGState()
        context.setShadow(
            offset: CGSize(width: 0, height: 10),
            blur: 24,
            color: UIColor(hex: 0xB91E55).withAlphaComponent(0.38).cgColor
        )
        context.addPath(silhouette.cgPath)
        context.clip()
        let colors = [
            UIColor(hex: 0xFFD7E2).cgColor,
            UIColor(hex: 0xFF83A4).cgColor,
            UIColor(hex: 0xE94A78).cgColor,
            UIColor(hex: 0xA52655).cgColor
        ] as CFArray
        if let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors,
            locations: [0, 0.34, 0.72, 1]
        ) {
            context.drawLinearGradient(
                gradient,
                start: CGPoint(x: rect.width * 0.34,
                               y: rect.height * 0.16),
                end: CGPoint(x: rect.width * 0.63,
                             y: rect.height * 0.96),
                options: []
            )
        }
        context.restoreGState()

        context.saveGState()
        context.addPath(silhouette.cgPath)
        context.clip()
        let glow = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [
                UIColor.white.withAlphaComponent(0.34).cgColor,
                UIColor(hex: 0xFFD9E4).withAlphaComponent(0.22).cgColor,
                UIColor.clear.cgColor
            ] as CFArray,
            locations: [0, 0.38, 1]
        )
        if let glow {
            let center = CGPoint(x: rect.width * 0.35,
                                 y: rect.height * 0.29)
            context.drawRadialGradient(
                glow,
                startCenter: center,
                startRadius: 0,
                endCenter: center,
                endRadius: rect.width * 0.42,
                options: []
            )
        }

        let lowerShade = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [
                UIColor.clear.cgColor,
                UIColor(hex: 0x6E1238).withAlphaComponent(0.22).cgColor
            ] as CFArray,
            locations: [0, 1]
        )
        if let lowerShade {
            context.drawLinearGradient(
                lowerShade,
                start: CGPoint(x: rect.midX, y: rect.height * 0.55),
                end: CGPoint(x: rect.midX, y: rect.height),
                options: []
            )
        }

        let cleft = UIBezierPath()
        cleft.move(to: point(rect, 0.50, 0.29))
        cleft.addCurve(
            to: point(rect, 0.50, 0.69),
            controlPoint1: point(rect, 0.54, 0.42),
            controlPoint2: point(rect, 0.54, 0.56)
        )
        stroke(cleft, width: rect.width * 0.012,
               color: UIColor.white.withAlphaComponent(0.22),
               in: context)

        let highlight = UIBezierPath()
        highlight.move(to: point(rect, 0.28, 0.34))
        highlight.addCurve(
            to: point(rect, 0.42, 0.21),
            controlPoint1: point(rect, 0.30, 0.25),
            controlPoint2: point(rect, 0.35, 0.20)
        )
        stroke(highlight, width: rect.width * 0.016,
               color: UIColor.white.withAlphaComponent(0.38),
               in: context)
        context.restoreGState()

        context.addPath(silhouette.cgPath)
        context.setStrokeColor(UIColor(hex: 0xFFDFE9)
            .withAlphaComponent(0.72).cgColor)
        context.setLineWidth(rect.width * 0.012)
        context.setLineJoin(.round)
        context.strokePath()
    }

    private static func renderLoveMote() -> CGImage {
        let side: CGFloat = 28
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = UIScreen.main.scale
        let image = UIGraphicsImageRenderer(
            size: CGSize(width: side, height: side),
            format: format
        ).image { renderer in
            let context = renderer.cgContext
            let center = CGPoint(x: side / 2, y: side / 2)
            let colors = [
                UIColor.white.withAlphaComponent(0.88).cgColor,
                UIColor.white.withAlphaComponent(0.28).cgColor,
                UIColor.white.withAlphaComponent(0).cgColor
            ] as CFArray
            if let glow = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 0.42, 1]
            ) {
                context.drawRadialGradient(
                    glow,
                    startCenter: center,
                    startRadius: 0,
                    endCenter: center,
                    endRadius: side / 2,
                    options: []
                )
            }
            let heart = UIBezierPath()
            heart.move(to: CGPoint(x: 14, y: 23))
            heart.addCurve(
                to: CGPoint(x: 5.2, y: 11.2),
                controlPoint1: CGPoint(x: 9.5, y: 19.0),
                controlPoint2: CGPoint(x: 4.6, y: 14.8)
            )
            heart.addCurve(
                to: CGPoint(x: 14, y: 8.2),
                controlPoint1: CGPoint(x: 5.8, y: 6.2),
                controlPoint2: CGPoint(x: 11.4, y: 6.6)
            )
            heart.addCurve(
                to: CGPoint(x: 22.8, y: 11.2),
                controlPoint1: CGPoint(x: 16.6, y: 6.6),
                controlPoint2: CGPoint(x: 22.2, y: 6.2)
            )
            heart.addCurve(
                to: CGPoint(x: 14, y: 23),
                controlPoint1: CGPoint(x: 23.4, y: 14.8),
                controlPoint2: CGPoint(x: 18.5, y: 19.0)
            )
            heart.close()
            UIColor.white.setFill()
            heart.fill()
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
