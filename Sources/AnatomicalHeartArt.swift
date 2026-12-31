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
        path.move(to: point(rect, 0.44, 0.20))
        path.addCurve(
            to: point(rect, 0.20, 0.18),
            controlPoint1: point(rect, 0.39, 0.13),
            controlPoint2: point(rect, 0.27, 0.11)
        )
        path.addCurve(
            to: point(rect, 0.13, 0.44),
            controlPoint1: point(rect, 0.13, 0.25),
            controlPoint2: point(rect, 0.15, 0.35)
        )
        path.addCurve(
            to: point(rect, 0.32, 0.82),
            controlPoint1: point(rect, 0.11, 0.58),
            controlPoint2: point(rect, 0.20, 0.72)
        )
        path.addCurve(
            to: point(rect, 0.45, 0.94),
            controlPoint1: point(rect, 0.38, 0.87),
            controlPoint2: point(rect, 0.42, 0.91)
        )
        path.addCurve(
            to: point(rect, 0.59, 0.86),
            controlPoint1: point(rect, 0.49, 0.96),
            controlPoint2: point(rect, 0.54, 0.92)
        )
        path.addCurve(
            to: point(rect, 0.85, 0.52),
            controlPoint1: point(rect, 0.69, 0.78),
            controlPoint2: point(rect, 0.80, 0.66)
        )
        path.addCurve(
            to: point(rect, 0.79, 0.21),
            controlPoint1: point(rect, 0.89, 0.40),
            controlPoint2: point(rect, 0.86, 0.27)
        )
        path.addCurve(
            to: point(rect, 0.55, 0.18),
            controlPoint1: point(rect, 0.72, 0.15),
            controlPoint2: point(rect, 0.62, 0.13)
        )
        path.addCurve(
            to: point(rect, 0.44, 0.20),
            controlPoint1: point(rect, 0.51, 0.20),
            controlPoint2: point(rect, 0.47, 0.21)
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
            drawVessels(in: context, rect: rect)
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
            color: UIColor(hex: 0x7A0E29).withAlphaComponent(0.42).cgColor
        )
        context.addPath(silhouette.cgPath)
        context.clip()
        let colors = [
            UIColor(hex: 0xFF9CAA).cgColor,
            UIColor(hex: 0xF14F69).cgColor,
            UIColor(hex: 0xBC2444).cgColor,
            UIColor(hex: 0x7A102D).cgColor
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
                UIColor(hex: 0xFFC1CE).withAlphaComponent(0.16).cgColor,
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
                UIColor(hex: 0x5D0A22).withAlphaComponent(0.30).cgColor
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

        let groove = UIBezierPath()
        groove.move(to: point(rect, 0.45, 0.29))
        groove.addCurve(
            to: point(rect, 0.44, 0.86),
            controlPoint1: point(rect, 0.51, 0.48),
            controlPoint2: point(rect, 0.49, 0.69)
        )
        stroke(groove, width: rect.width * 0.020,
               color: UIColor(hex: 0x7C102C).withAlphaComponent(0.55),
               in: context)
        stroke(groove, width: rect.width * 0.007,
               color: UIColor(hex: 0xFFAEBB).withAlphaComponent(0.24),
               in: context)

        let sulcus = UIBezierPath()
        sulcus.move(to: point(rect, 0.15, 0.43))
        sulcus.addCurve(
            to: point(rect, 0.84, 0.38),
            controlPoint1: point(rect, 0.34, 0.50),
            controlPoint2: point(rect, 0.64, 0.49)
        )
        stroke(sulcus, width: rect.width * 0.018,
               color: UIColor(hex: 0x86122F).withAlphaComponent(0.52),
               in: context)

        let coronary = UIBezierPath()
        coronary.move(to: point(rect, 0.42, 0.32))
        coronary.addCurve(
            to: point(rect, 0.38, 0.72),
            controlPoint1: point(rect, 0.38, 0.43),
            controlPoint2: point(rect, 0.35, 0.57)
        )
        coronary.move(to: point(rect, 0.34, 0.50))
        coronary.addCurve(
            to: point(rect, 0.25, 0.63),
            controlPoint1: point(rect, 0.31, 0.54),
            controlPoint2: point(rect, 0.28, 0.59)
        )
        coronary.move(to: point(rect, 0.62, 0.30))
        coronary.addCurve(
            to: point(rect, 0.61, 0.70),
            controlPoint1: point(rect, 0.70, 0.44),
            controlPoint2: point(rect, 0.69, 0.59)
        )
        coronary.move(to: point(rect, 0.68, 0.47))
        coronary.addCurve(
            to: point(rect, 0.78, 0.64),
            controlPoint1: point(rect, 0.72, 0.53),
            controlPoint2: point(rect, 0.76, 0.59)
        )
        stroke(coronary, width: rect.width * 0.020,
               color: UIColor(hex: 0x85122F).withAlphaComponent(0.62),
               in: context)
        stroke(coronary, width: rect.width * 0.007,
               color: UIColor(hex: 0xFFC0CB).withAlphaComponent(0.34),
               in: context)
        context.restoreGState()

        context.addPath(silhouette.cgPath)
        context.setStrokeColor(UIColor(hex: 0x78102A)
            .withAlphaComponent(0.75).cgColor)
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
