import CoreGraphics
import UIKit

/// Original first-page artwork. The Unicode glyph is only used as a lookup
/// key; every shape below is drawn locally with Core Graphics.
///
/// The visual language is deliberately sharper than a stock emoji pack:
/// sculpted silhouettes, decisive brows, restrained lacquer shading and a
/// warm ink contour. It contains no product logo or brand mark.
enum ClassicEmojiOriginalRenderer {
    static func image(
        for glyph: String,
        side: CGFloat,
        scale: CGFloat
    ) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = scale
        let canvas = CGSize(width: side, height: side)
        return UIGraphicsImageRenderer(size: canvas, format: format).image {
            renderer in
            let context = renderer.cgContext
            context.scaleBy(x: side / 100, y: side / 100)
            context.setShouldAntialias(true)
            context.interpolationQuality = .high
            draw(glyph, in: context)
        }
    }

    private static func draw(_ glyph: String, in c: CGContext) {
        if let face = faceSpec(for: glyph) {
            drawFace(face, in: c)
            return
        }

        switch glyph {
        case "💪": drawFlexedArm(c)
        case "💀": drawSkull(c)
        case "🔨": drawHammer(c)
        case "👋": drawWavingHand(c)
        case "👏": drawClappingHands(c)
        case "🔪": drawKitchenKnife(c)
        case "🍉": drawWatermelon(c)
        case "🍺": drawBeer(c)
        case "🏀": drawBasketball(c)
        case "🏓": drawPingPong(c)
        case "☕": drawCoffee(c)
        case "🍚": drawRiceBowl(c)
        case "🐷": drawPig(c)
        case "🌹": drawRose(c, wilted: false)
        case "🥀": drawRose(c, wilted: true)
        case "❤": drawHeartArt(c, broken: false)
        case "💔": drawHeartArt(c, broken: true)
        case "🎂": drawCake(c)
        case "⚡": drawLightning(c)
        case "💣": drawBomb(c)
        case "🗡": drawDagger(c)
        case "⚽": drawSoccerBall(c)
        case "🐞": drawLadybug(c)
        case "💩": drawPoop(c)
        case "🌙": drawMoon(c)
        case "☀": drawSun(c)
        case "🎁": drawGift(c)
        case "👍": drawThumb(c, down: false)
        case "👎": drawThumb(c, down: true)
        case "🤝": drawHandshake(c)
        case "✌": drawVictoryHand(c)
        case "🙏": drawPrayingHands(c)
        case "👊": drawFist(c, raised: false)
        case "✊": drawFist(c, raised: true)
        case "🙅": drawNoGesture(c)
        case "👌": drawOkayHand(c)
        case "💑": drawCouple(c)
        case "🕺": drawDancer(c)
        case "🌀": drawSpiral(c)
        case "🙇": drawBowingPerson(c)
        case "🔄": drawRefreshArrows(c)
        case "🏃": drawRunner(c)
        case "🍙": drawRiceBall(c)
        case "☯": drawYinYang(c)
        case "👀": drawEyes(c)
        case "🛌": drawSleepingPerson(c)
        case "💯": drawHundred(c)
        case "🎉": drawPartyPopper(c)
        case "🎆": drawFireworks(c)
        case "🫶": drawHeartHands(c)
        case "👻": drawGhost(c)
        case "🍋": drawLemon(c)
        case "🥬": drawGreens(c)
        case "🐶": drawDog(c)
        default:
            drawOriginalFallback(glyph, in: c)
        }
    }

    // MARK: - Face system

    private enum FaceEye {
        case dot
        case wide
        case happy
        case closed
        case wink
        case heart
        case side
        case squeeze
        case cross
        case sad
        case star
        case small
        case shades
    }

    private enum FaceMouth {
        case smile
        case frown
        case openSmile
        case tongue
        case openFrown
        case flat
        case wavy
        case gasp
        case grit
        case drool
        case kiss
        case tinyO
        case sleep
        case smirk
        case sob
        case scream
        case curse
        case yawn
        case none
    }

    private enum FaceBrow {
        case none
        case raised
        case worried
        case angry
        case oneRaised
        case smug
    }

    private enum FaceExtra: Hashable {
        case sweat
        case tears
        case laughTears
        case zzz
        case zipper
        case tissue
        case exhale
        case melt
        case ice
        case steam
        case nerdGlasses
    }

    private enum FaceOverlay {
        case none
        case coverMouth
        case chinHand
        case hushFinger
        case facepalm
        case hug
        case shrug
        case salute
    }

    private struct FaceDescriptor {
        let eyes: FaceEye
        let mouth: FaceMouth
        let brows: FaceBrow
        let extras: [FaceExtra]
        let overlay: FaceOverlay
        let tilt: CGFloat
        let blush: Bool
        let cold: Bool

        init(
            _ eyes: FaceEye,
            _ mouth: FaceMouth,
            brows: FaceBrow = .none,
            extras: [FaceExtra] = [],
            overlay: FaceOverlay = .none,
            tilt: CGFloat = 0,
            blush: Bool = true,
            cold: Bool = false
        ) {
            self.eyes = eyes
            self.mouth = mouth
            self.brows = brows
            self.extras = extras
            self.overlay = overlay
            self.tilt = tilt
            self.blush = blush
            self.cold = cold
        }
    }

    private static func faceSpec(for glyph: String) -> FaceDescriptor? {
        switch glyph {
        case "🙂": return FaceDescriptor(.dot, .smile)
        case "😕": return FaceDescriptor(.dot, .frown, brows: .worried)
        case "😍": return FaceDescriptor(.heart, .openSmile)
        case "😳": return FaceDescriptor(.wide, .tinyO, brows: .raised)
        case "😏": return FaceDescriptor(.side, .smirk, tilt: -3)
        case "😢": return FaceDescriptor(.dot, .openFrown, brows: .worried,
                                       extras: [.tears])
        case "☺": return FaceDescriptor(.happy, .smile)
        case "🤐": return FaceDescriptor(.dot, .none, extras: [.zipper])
        case "😴": return FaceDescriptor(.closed, .sleep, extras: [.zzz],
                                       blush: false)
        case "😭": return FaceDescriptor(.squeeze, .sob, brows: .worried,
                                       extras: [.tears])
        case "😅": return FaceDescriptor(.dot, .openSmile, extras: [.sweat])
        case "😡": return FaceDescriptor(.dot, .grit, brows: .angry,
                                       extras: [.steam], blush: false)
        case "😛": return FaceDescriptor(.wink, .tongue)
        case "😁": return FaceDescriptor(.happy, .openSmile)
        case "😲": return FaceDescriptor(.wide, .gasp, brows: .raised)
        case "😔": return FaceDescriptor(.dot, .frown, brows: .worried)
        case "😎": return FaceDescriptor(.shades, .smirk)
        case "😰": return FaceDescriptor(.wide, .grit, brows: .worried,
                                       extras: [.sweat], cold: true)
        case "😫": return FaceDescriptor(.squeeze, .openFrown,
                                       brows: .worried, extras: [.sweat])
        case "🤢": return FaceDescriptor(.squeeze, .wavy, blush: false)
        case "🤭": return FaceDescriptor(.dot, .smile,
                                       overlay: .coverMouth)
        case "😊": return FaceDescriptor(.happy, .smile)
        case "🙄": return FaceDescriptor(.side, .flat)
        case "😤": return FaceDescriptor(.dot, .grit, brows: .angry,
                                       extras: [.steam], blush: false)
        case "🤤": return FaceDescriptor(.dot, .drool)
        case "😪": return FaceDescriptor(.closed, .tinyO, extras: [.sweat])
        case "😱": return FaceDescriptor(.wide, .scream, brows: .worried,
                                       blush: false)
        case "😃": return FaceDescriptor(.happy, .openSmile)
        case "🤬": return FaceDescriptor(.squeeze, .curse, brows: .angry,
                                       extras: [.steam], blush: false)
        case "🤔": return FaceDescriptor(.side, .flat, brows: .oneRaised,
                                       overlay: .chinHand)
        case "🤫": return FaceDescriptor(.dot, .tinyO,
                                       overlay: .hushFinger)
        case "😵": return FaceDescriptor(.cross, .tinyO, blush: false)
        case "😩": return FaceDescriptor(.squeeze, .openFrown,
                                       brows: .worried)
        case "😞": return FaceDescriptor(.dot, .frown, brows: .worried)
        case "😓": return FaceDescriptor(.closed, .frown, brows: .worried,
                                       extras: [.sweat])
        case "🤧": return FaceDescriptor(.closed, .gasp, brows: .worried,
                                       extras: [.tissue])
        case "🥱": return FaceDescriptor(.closed, .yawn, brows: .raised,
                                       blush: false)
        case "😒": return FaceDescriptor(.side, .flat, brows: .oneRaised)
        case "🥺": return FaceDescriptor(.sad, .frown, brows: .worried)
        case "😘": return FaceDescriptor(.wink, .kiss)
        case "😨": return FaceDescriptor(.wide, .gasp, brows: .worried,
                                       cold: true)
        case "🤗": return FaceDescriptor(.happy, .smile, overlay: .hug)
        case "😉": return FaceDescriptor(.wink, .smile)
        case "🥰": return FaceDescriptor(.heart, .smile)
        case "🤓": return FaceDescriptor(.dot, .smile, extras: [.nerdGlasses])
        case "🙁": return FaceDescriptor(.dot, .frown, brows: .worried)
        case "😆": return FaceDescriptor(.happy, .openSmile)
        case "😮‍💨": return FaceDescriptor(.small, .tinyO, brows: .raised,
                                         extras: [.exhale], blush: false)
        case "🫠": return FaceDescriptor(.happy, .wavy, extras: [.melt])
        case "😑": return FaceDescriptor(.small, .flat, blush: false)
        case "😮": return FaceDescriptor(.wide, .tinyO, brows: .raised)
        case "😖": return FaceDescriptor(.squeeze, .grit, brows: .worried)
        case "🤨": return FaceDescriptor(.side, .flat, brows: .oneRaised)
        case "😂": return FaceDescriptor(.happy, .openSmile,
                                       extras: [.laughTears])
        case "😣": return FaceDescriptor(.squeeze, .grit, brows: .worried)
        case "😄": return FaceDescriptor(.happy, .openSmile)
        case "🥶": return FaceDescriptor(.dot, .grit, brows: .worried,
                                       extras: [.ice], cold: true)
        case "🤩": return FaceDescriptor(.star, .openSmile)
        case "🤦": return FaceDescriptor(.squeeze, .flat, brows: .worried,
                                       overlay: .facepalm)
        case "🤷": return FaceDescriptor(.dot, .flat, brows: .raised,
                                       overlay: .shrug)
        case "🫡": return FaceDescriptor(.dot, .smile, overlay: .salute)
        default: return nil
        }
    }

    private static func drawFace(
        _ descriptor: FaceDescriptor,
        in c: CGContext
    ) {
        c.saveGState()
        if descriptor.tilt != 0 {
            c.translateBy(x: 50, y: 50)
            c.rotate(by: descriptor.tilt * .pi / 180)
            c.translateBy(x: -50, y: -50)
        }

        if descriptor.overlay == .shrug {
            drawShrugBody(in: c)
        }

        let face = XYE.facePath()
        XYE.paint(
            face,
            descriptor.cold ? XYE.iceTop : XYE.faceTop,
            descriptor.cold ? XYE.iceBottom : XYE.faceBottom,
            c: c,
            shadow: 0.20
        )
        XYE.stroke(face, color: descriptor.cold ? XYE.iceInk : XYE.faceInk,
                   width: 1.35, in: c)

        c.saveGState()
        face.addClip()
        XYE.radialGlow(
            center: CGPoint(x: 34, y: 27),
            radius: 38,
            color: UIColor.white,
            alpha: descriptor.cold ? 0.36 : 0.30,
            in: c
        )
        let lowerShade = UIBezierPath(
            rect: CGRect(x: 12, y: 72, width: 76, height: 24)
        )
        XYE.paint(
            lowerShade,
            UIColor.clear,
            (descriptor.cold ? XYE.iceInk : XYE.faceInk)
                .withAlphaComponent(0.14),
            c: c,
            shadow: 0
        )
        c.restoreGState()

        if descriptor.blush {
            let blush = descriptor.cold
                ? XYE.cyan.withAlphaComponent(0.34)
                : XYE.blush.withAlphaComponent(0.43)
            XYE.fill(
                UIBezierPath(ovalIn: CGRect(x: 19, y: 59, width: 15, height: 7)),
                color: blush,
                in: c
            )
            XYE.fill(
                UIBezierPath(ovalIn: CGRect(x: 66, y: 59, width: 15, height: 7)),
                color: blush,
                in: c
            )
        }

        drawBrows(descriptor.brows, in: c)
        drawEyes(descriptor.eyes, in: c)
        drawMouth(descriptor.mouth, in: c)
        for extra in descriptor.extras {
            drawFaceExtra(extra, in: c)
        }
        drawFaceOverlay(descriptor.overlay, in: c)
        c.restoreGState()
    }

    private static func drawBrows(_ kind: FaceBrow, in c: CGContext) {
        switch kind {
        case .none:
            return
        case .raised:
            XYE.strokeArc(
                center: CGPoint(x: 33, y: 39),
                radius: 8,
                start: 205,
                end: 335,
                color: XYE.ink,
                width: 2.5,
                in: c
            )
            XYE.strokeArc(
                center: CGPoint(x: 67, y: 39),
                radius: 8,
                start: 205,
                end: 335,
                color: XYE.ink,
                width: 2.5,
                in: c
            )
        case .worried:
            XYE.line(CGPoint(x: 24, y: 38), to: CGPoint(x: 39, y: 34),
                     color: XYE.ink, width: 2.7, in: c)
            XYE.line(CGPoint(x: 61, y: 34), to: CGPoint(x: 76, y: 38),
                     color: XYE.ink, width: 2.7, in: c)
        case .angry:
            XYE.line(CGPoint(x: 24, y: 33), to: CGPoint(x: 41, y: 40),
                     color: XYE.ink, width: 3.1, in: c)
            XYE.line(CGPoint(x: 59, y: 40), to: CGPoint(x: 76, y: 33),
                     color: XYE.ink, width: 3.1, in: c)
        case .oneRaised:
            XYE.line(CGPoint(x: 25, y: 38), to: CGPoint(x: 40, y: 38),
                     color: XYE.ink, width: 2.5, in: c)
            XYE.line(CGPoint(x: 60, y: 35), to: CGPoint(x: 75, y: 32),
                     color: XYE.ink, width: 2.5, in: c)
        case .smug:
            XYE.line(CGPoint(x: 25, y: 37), to: CGPoint(x: 40, y: 38),
                     color: XYE.ink, width: 2.4, in: c)
            XYE.line(CGPoint(x: 61, y: 33), to: CGPoint(x: 76, y: 35),
                     color: XYE.ink, width: 2.4, in: c)
        }
    }

    private static func drawEyes(_ kind: FaceEye, in c: CGContext) {
        switch kind {
        case .dot:
            drawInkEye(x: 33, y: 49, width: 7.2, height: 9.2, in: c)
            drawInkEye(x: 67, y: 49, width: 7.2, height: 9.2, in: c)
        case .small:
            XYE.fill(
                UIBezierPath(ovalIn: CGRect(x: 29, y: 47, width: 7, height: 7)),
                color: XYE.ink,
                in: c
            )
            XYE.fill(
                UIBezierPath(ovalIn: CGRect(x: 64, y: 47, width: 7, height: 7)),
                color: XYE.ink,
                in: c
            )
        case .wide:
            drawWhiteEye(x: 33, y: 48, in: c)
            drawWhiteEye(x: 67, y: 48, in: c)
        case .happy:
            XYE.strokeArc(
                center: CGPoint(x: 33, y: 49),
                radius: 8,
                start: 205,
                end: 335,
                color: XYE.ink,
                width: 3.5,
                in: c
            )
            XYE.strokeArc(
                center: CGPoint(x: 67, y: 49),
                radius: 8,
                start: 205,
                end: 335,
                color: XYE.ink,
                width: 3.5,
                in: c
            )
        case .closed:
            XYE.strokeArc(
                center: CGPoint(x: 33, y: 45),
                radius: 8,
                start: 25,
                end: 155,
                color: XYE.ink,
                width: 3.2,
                in: c
            )
            XYE.strokeArc(
                center: CGPoint(x: 67, y: 45),
                radius: 8,
                start: 25,
                end: 155,
                color: XYE.ink,
                width: 3.2,
                in: c
            )
        case .wink:
            XYE.strokeArc(
                center: CGPoint(x: 33, y: 49),
                radius: 8,
                start: 205,
                end: 335,
                color: XYE.ink,
                width: 3.5,
                in: c
            )
            drawInkEye(x: 67, y: 49, width: 7.2, height: 9.2, in: c)
        case .heart:
            XYE.paint(
                XYE.heart(center: CGPoint(x: 33, y: 49), size: 17),
                XYE.coralLight,
                XYE.coral,
                c: c,
                shadow: 0.14
            )
            XYE.paint(
                XYE.heart(center: CGPoint(x: 67, y: 49), size: 17),
                XYE.coralLight,
                XYE.coral,
                c: c,
                shadow: 0.14
            )
            XYE.circle(x: 28, y: 43, diameter: 3.2,
                       color: UIColor.white.withAlphaComponent(0.72), in: c)
            XYE.circle(x: 62, y: 43, diameter: 3.2,
                       color: UIColor.white.withAlphaComponent(0.72), in: c)
        case .side:
            XYE.fill(
                UIBezierPath(roundedRect: CGRect(x: 24, y: 42, width: 18, height: 16),
                             cornerRadius: 8),
                color: UIColor.white.withAlphaComponent(0.92),
                in: c
            )
            XYE.fill(
                UIBezierPath(roundedRect: CGRect(x: 58, y: 42, width: 18, height: 16),
                             cornerRadius: 8),
                color: UIColor.white.withAlphaComponent(0.92),
                in: c
            )
            XYE.stroke(
                UIBezierPath(roundedRect: CGRect(x: 24, y: 42, width: 18, height: 16),
                             cornerRadius: 8),
                color: XYE.faceInk.withAlphaComponent(0.62), width: 1.2, in: c
            )
            XYE.stroke(
                UIBezierPath(roundedRect: CGRect(x: 58, y: 42, width: 18, height: 16),
                             cornerRadius: 8),
                color: XYE.faceInk.withAlphaComponent(0.62), width: 1.2, in: c
            )
            XYE.circle(x: 34, y: 44, diameter: 8.5, color: XYE.ink, in: c)
            XYE.circle(x: 68, y: 44, diameter: 8.5, color: XYE.ink, in: c)
            XYE.circle(x: 36.8, y: 46, diameter: 2.4,
                       color: UIColor.white.withAlphaComponent(0.8), in: c)
            XYE.circle(x: 70.8, y: 46, diameter: 2.4,
                       color: UIColor.white.withAlphaComponent(0.8), in: c)
        case .squeeze:
            XYE.line(CGPoint(x: 26, y: 43), to: CGPoint(x: 39, y: 49),
                     color: XYE.ink, width: 3.4, in: c)
            XYE.line(CGPoint(x: 39, y: 49), to: CGPoint(x: 26, y: 55),
                     color: XYE.ink, width: 3.4, in: c)
            XYE.line(CGPoint(x: 74, y: 43), to: CGPoint(x: 61, y: 49),
                     color: XYE.ink, width: 3.4, in: c)
            XYE.line(CGPoint(x: 61, y: 49), to: CGPoint(x: 74, y: 55),
                     color: XYE.ink, width: 3.4, in: c)
        case .cross:
            XYE.line(CGPoint(x: 27, y: 43), to: CGPoint(x: 39, y: 55),
                     color: XYE.ink, width: 3.3, in: c)
            XYE.line(CGPoint(x: 39, y: 43), to: CGPoint(x: 27, y: 55),
                     color: XYE.ink, width: 3.3, in: c)
            XYE.line(CGPoint(x: 61, y: 43), to: CGPoint(x: 73, y: 55),
                     color: XYE.ink, width: 3.3, in: c)
            XYE.line(CGPoint(x: 73, y: 43), to: CGPoint(x: 61, y: 55),
                     color: XYE.ink, width: 3.3, in: c)
        case .sad:
            drawWhiteEye(x: 33, y: 48, width: 16, height: 18, in: c)
            drawWhiteEye(x: 67, y: 48, width: 16, height: 18, in: c)
            XYE.circle(x: 30, y: 44, diameter: 3.1,
                       color: UIColor.white.withAlphaComponent(0.9), in: c)
            XYE.circle(x: 64, y: 44, diameter: 3.1,
                       color: UIColor.white.withAlphaComponent(0.9), in: c)
        case .star:
            XYE.paint(
                XYE.star(center: CGPoint(x: 33, y: 49), outer: 11, inner: 4.8),
                XYE.goldLight,
                XYE.gold,
                c: c,
                shadow: 0.12
            )
            XYE.paint(
                XYE.star(center: CGPoint(x: 67, y: 49), outer: 11, inner: 4.8),
                XYE.goldLight,
                XYE.gold,
                c: c,
                shadow: 0.12
            )
            XYE.circle(x: 29, y: 44, diameter: 3.5,
                       color: UIColor.white.withAlphaComponent(0.86), in: c)
            XYE.circle(x: 63, y: 44, diameter: 3.5,
                       color: UIColor.white.withAlphaComponent(0.86), in: c)
        case .shades:
            let left = UIBezierPath(
                roundedRect: CGRect(x: 17, y: 39, width: 31, height: 20),
                cornerRadius: 7
            )
            let right = UIBezierPath(
                roundedRect: CGRect(x: 52, y: 39, width: 31, height: 20),
                cornerRadius: 7
            )
            XYE.paint(left, XYE.ink, XYE.inkDeep, c: c, shadow: 0.20)
            XYE.paint(right, XYE.ink, XYE.inkDeep, c: c, shadow: 0.20)
            XYE.line(CGPoint(x: 47, y: 44), to: CGPoint(x: 53, y: 44),
                     color: XYE.ink, width: 3.2, in: c)
            XYE.line(CGPoint(x: 20, y: 43), to: CGPoint(x: 31, y: 43),
                     color: UIColor.white.withAlphaComponent(0.42),
                     width: 2.2, in: c)
            XYE.line(CGPoint(x: 55, y: 43), to: CGPoint(x: 66, y: 43),
                     color: UIColor.white.withAlphaComponent(0.42),
                     width: 2.2, in: c)
        }
    }

    private static func drawInkEye(
        x: CGFloat,
        y: CGFloat,
        width: CGFloat,
        height: CGFloat,
        in c: CGContext
    ) {
        let rect = CGRect(
            x: x - width / 2,
            y: y - height / 2,
            width: width,
            height: height
        )
        XYE.fill(UIBezierPath(ovalIn: rect), color: XYE.ink, in: c)
        XYE.circle(
            x: x - width * 0.18,
            y: y - height * 0.22,
            diameter: width * 0.31,
            color: UIColor.white.withAlphaComponent(0.82),
            in: c
        )
    }

    private static func drawWhiteEye(
        x: CGFloat,
        y: CGFloat,
        width: CGFloat = 15,
        height: CGFloat = 17,
        in c: CGContext
    ) {
        let eye = UIBezierPath(
            roundedRect: CGRect(
                x: x - width / 2,
                y: y - height / 2,
                width: width,
                height: height
            ),
            cornerRadius: width * 0.46
        )
        XYE.fill(eye, color: UIColor.white.withAlphaComponent(0.96), in: c)
        XYE.stroke(eye, color: XYE.faceInk.withAlphaComponent(0.65),
                   width: 1.25, in: c)
        XYE.fill(
            UIBezierPath(ovalIn: CGRect(
                x: x - 4.2,
                y: y - 5.1,
                width: 8.4,
                height: 10.2
            )),
            color: XYE.ink,
            in: c
        )
        XYE.circle(x: x - 1.8, y: y - 3.1, diameter: 2.6,
                   color: UIColor.white.withAlphaComponent(0.86), in: c)
    }

    private static func drawMouth(_ kind: FaceMouth, in c: CGContext) {
        switch kind {
        case .smile:
            XYE.strokeCubic(
                start: CGPoint(x: 35, y: 67),
                control1: CGPoint(x: 42, y: 80),
                control2: CGPoint(x: 58, y: 80),
                end: CGPoint(x: 65, y: 67),
                color: XYE.ink,
                width: 4.0,
                in: c
            )
        case .frown:
            XYE.strokeCubic(
                start: CGPoint(x: 36, y: 74),
                control1: CGPoint(x: 43, y: 62),
                control2: CGPoint(x: 57, y: 62),
                end: CGPoint(x: 64, y: 74),
                color: XYE.ink,
                width: 3.8,
                in: c
            )
        case .openSmile:
            let mouth = UIBezierPath()
            mouth.move(to: CGPoint(x: 30, y: 64))
            mouth.addCurve(
                to: CGPoint(x: 50, y: 82),
                controlPoint1: CGPoint(x: 34, y: 74),
                controlPoint2: CGPoint(x: 43, y: 82)
            )
            mouth.addCurve(
                to: CGPoint(x: 70, y: 64),
                controlPoint1: CGPoint(x: 57, y: 82),
                controlPoint2: CGPoint(x: 66, y: 74)
            )
            mouth.addQuadCurve(to: CGPoint(x: 30, y: 64),
                               controlPoint: CGPoint(x: 50, y: 67))
            mouth.close()
            XYE.paint(mouth, XYE.mouthDeep, XYE.mouthRed, c: c, shadow: 0.10)
            c.saveGState()
            mouth.addClip()
            let tongue = UIBezierPath(
                ovalIn: CGRect(x: 39, y: 72, width: 22, height: 15)
            )
            XYE.fill(tongue, color: XYE.coral, in: c)
            XYE.fill(
                UIBezierPath(rect: CGRect(x: 31, y: 63, width: 38, height: 4)),
                color: UIColor.white.withAlphaComponent(0.88),
                in: c
            )
            c.restoreGState()
        case .tongue:
            XYE.strokeCubic(
                start: CGPoint(x: 34, y: 67),
                control1: CGPoint(x: 41, y: 77),
                control2: CGPoint(x: 58, y: 77),
                end: CGPoint(x: 66, y: 67),
                color: XYE.ink,
                width: 3.7,
                in: c
            )
            let tongue = UIBezierPath(
                roundedRect: CGRect(x: 44, y: 69, width: 14, height: 18),
                cornerRadius: 7
            )
            XYE.paint(tongue, XYE.coralLight, XYE.coral, c: c, shadow: 0.10)
            XYE.stroke(tongue, color: XYE.mouthDeep.withAlphaComponent(0.62),
                       width: 1.2, in: c)
        case .openFrown:
            let mouth = UIBezierPath(
                roundedRect: CGRect(x: 38, y: 67, width: 24, height: 15),
                cornerRadius: 8
            )
            XYE.paint(mouth, XYE.mouthDeep, XYE.mouthRed, c: c, shadow: 0.10)
            XYE.fill(
                UIBezierPath(ovalIn: CGRect(x: 44, y: 75, width: 12, height: 7)),
                color: XYE.coral,
                in: c
            )
        case .flat:
            XYE.line(CGPoint(x: 39, y: 70), to: CGPoint(x: 61, y: 70),
                     color: XYE.ink, width: 4.0, in: c)
        case .wavy:
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 34, y: 70))
            path.addCurve(
                to: CGPoint(x: 47, y: 70),
                controlPoint1: CGPoint(x: 38, y: 64),
                controlPoint2: CGPoint(x: 43, y: 76)
            )
            path.addCurve(
                to: CGPoint(x: 60, y: 70),
                controlPoint1: CGPoint(x: 51, y: 64),
                controlPoint2: CGPoint(x: 56, y: 76)
            )
            path.addCurve(
                to: CGPoint(x: 68, y: 69),
                controlPoint1: CGPoint(x: 63, y: 67),
                controlPoint2: CGPoint(x: 67, y: 66)
            )
            XYE.stroke(path, color: XYE.ink, width: 3.7, in: c)
        case .gasp:
            let mouth = UIBezierPath(
                ovalIn: CGRect(x: 43, y: 61, width: 14, height: 20)
            )
            XYE.paint(mouth, XYE.mouthDeep, XYE.mouthRed, c: c, shadow: 0.10)
            XYE.fill(
                UIBezierPath(ovalIn: CGRect(x: 46, y: 73, width: 8, height: 5)),
                color: XYE.coral,
                in: c
            )
        case .grit:
            let mouth = UIBezierPath(
                roundedRect: CGRect(x: 33, y: 65, width: 34, height: 12),
                cornerRadius: 4
            )
            XYE.fill(mouth, color: XYE.mouthDeep, in: c)
            XYE.fill(
                UIBezierPath(roundedRect: CGRect(x: 35, y: 67, width: 30, height: 4),
                             cornerRadius: 2),
                color: UIColor.white.withAlphaComponent(0.94),
                in: c
            )
            XYE.line(CGPoint(x: 43, y: 67), to: CGPoint(x: 43, y: 75),
                     color: XYE.mouthDeep.withAlphaComponent(0.42),
                     width: 1.1, in: c)
            XYE.line(CGPoint(x: 50, y: 67), to: CGPoint(x: 50, y: 76),
                     color: XYE.mouthDeep.withAlphaComponent(0.42),
                     width: 1.1, in: c)
            XYE.line(CGPoint(x: 57, y: 67), to: CGPoint(x: 57, y: 75),
                     color: XYE.mouthDeep.withAlphaComponent(0.42),
                     width: 1.1, in: c)
        case .drool:
            XYE.strokeCubic(
                start: CGPoint(x: 35, y: 67),
                control1: CGPoint(x: 42, y: 78),
                control2: CGPoint(x: 57, y: 78),
                end: CGPoint(x: 64, y: 67),
                color: XYE.ink,
                width: 3.8,
                in: c
            )
            drawDroplet(at: CGPoint(x: 63, y: 75), scale: 0.72,
                        color: XYE.cyan, in: c)
        case .kiss:
            XYE.strokeArc(
                center: CGPoint(x: 49, y: 69),
                radius: 7,
                start: 195,
                end: 350,
                color: XYE.ink,
                width: 3.4,
                in: c
            )
            XYE.strokeArc(
                center: CGPoint(x: 54, y: 69),
                radius: 7,
                start: 190,
                end: 345,
                color: XYE.ink,
                width: 3.4,
                in: c
            )
        case .tinyO:
            let mouth = UIBezierPath(
                ovalIn: CGRect(x: 45, y: 67, width: 10, height: 10)
            )
            XYE.fill(mouth, color: XYE.mouthDeep, in: c)
        case .sleep:
            XYE.strokeArc(
                center: CGPoint(x: 50, y: 68),
                radius: 3.7,
                start: 0,
                end: 360,
                color: XYE.ink,
                width: 2.3,
                in: c
            )
        case .smirk:
            let mouth = UIBezierPath()
            mouth.move(to: CGPoint(x: 36, y: 70))
            mouth.addCurve(
                to: CGPoint(x: 64, y: 65),
                controlPoint1: CGPoint(x: 43, y: 75),
                controlPoint2: CGPoint(x: 57, y: 74)
            )
            mouth.addCurve(
                to: CGPoint(x: 68, y: 62),
                controlPoint1: CGPoint(x: 66, y: 64),
                controlPoint2: CGPoint(x: 68, y: 63)
            )
            XYE.stroke(mouth, color: XYE.ink, width: 4.1, in: c)
        case .sob:
            let mouth = UIBezierPath()
            mouth.move(to: CGPoint(x: 34, y: 68))
            mouth.addQuadCurve(to: CGPoint(x: 50, y: 60),
                               controlPoint: CGPoint(x: 41, y: 58))
            mouth.addQuadCurve(to: CGPoint(x: 66, y: 68),
                               controlPoint: CGPoint(x: 59, y: 58))
            mouth.addCurve(
                to: CGPoint(x: 50, y: 82),
                controlPoint1: CGPoint(x: 62, y: 80),
                controlPoint2: CGPoint(x: 55, y: 82)
            )
            mouth.addCurve(
                to: CGPoint(x: 34, y: 68),
                controlPoint1: CGPoint(x: 45, y: 82),
                controlPoint2: CGPoint(x: 38, y: 80)
            )
            mouth.close()
            XYE.paint(mouth, XYE.mouthDeep, XYE.mouthRed, c: c, shadow: 0.10)
            XYE.fill(
                UIBezierPath(ovalIn: CGRect(x: 43, y: 74, width: 14, height: 7)),
                color: XYE.coral,
                in: c
            )
        case .scream:
            let mouth = UIBezierPath(
                roundedRect: CGRect(x: 40, y: 60, width: 20, height: 26),
                cornerRadius: 10
            )
            XYE.paint(mouth, XYE.mouthDeep, XYE.mouthRed, c: c, shadow: 0.10)
            XYE.fill(
                UIBezierPath(ovalIn: CGRect(x: 44, y: 75, width: 12, height: 7)),
                color: XYE.coral,
                in: c
            )
        case .curse:
            let mouth = UIBezierPath(
                roundedRect: CGRect(x: 31, y: 64, width: 38, height: 14),
                cornerRadius: 3
            )
            XYE.fill(mouth, color: XYE.mouthDeep, in: c)
            XYE.fill(
                UIBezierPath(rect: CGRect(x: 34, y: 67, width: 32, height: 4)),
                color: UIColor.white.withAlphaComponent(0.94),
                in: c
            )
            for x in stride(from: CGFloat(39), through: CGFloat(62), by: 7.5) {
                XYE.line(CGPoint(x: x, y: 67), to: CGPoint(x: x, y: 76),
                         color: XYE.mouthDeep.withAlphaComponent(0.45),
                         width: 1.1, in: c)
            }
        case .yawn:
            let mouth = UIBezierPath(
                ovalIn: CGRect(x: 41, y: 63, width: 18, height: 20)
            )
            XYE.paint(mouth, XYE.mouthDeep, XYE.mouthRed, c: c, shadow: 0.12)
            XYE.fill(
                UIBezierPath(ovalIn: CGRect(x: 45, y: 74, width: 10, height: 6)),
                color: XYE.coral,
                in: c
            )
        case .none:
            return
        }
    }

    private static func drawFaceExtra(_ extra: FaceExtra, in c: CGContext) {
        switch extra {
        case .sweat:
            drawDroplet(at: CGPoint(x: 80, y: 31), scale: 1.0,
                        color: XYE.cyan, in: c)
        case .tears:
            drawDroplet(at: CGPoint(x: 31, y: 63), scale: 0.72,
                        color: XYE.cyan, in: c)
            drawDroplet(at: CGPoint(x: 69, y: 63), scale: 0.72,
                        color: XYE.cyan, in: c)
            drawDroplet(at: CGPoint(x: 24, y: 76), scale: 0.58,
                        color: XYE.cyan, in: c)
            drawDroplet(at: CGPoint(x: 76, y: 76), scale: 0.58,
                        color: XYE.cyan, in: c)
        case .laughTears:
            drawDroplet(at: CGPoint(x: 21, y: 57), scale: 0.85,
                        color: XYE.cyan, in: c)
            drawDroplet(at: CGPoint(x: 79, y: 57), scale: 0.85,
                        color: XYE.cyan, in: c)
        case .zzz:
            drawZ(at: CGPoint(x: 73, y: 22), size: 11, in: c)
            drawZ(at: CGPoint(x: 82, y: 12), size: 7, in: c)
        case .zipper:
            XYE.line(CGPoint(x: 32, y: 69), to: CGPoint(x: 68, y: 69),
                     color: XYE.inkDeep.withAlphaComponent(0.72),
                     width: 3.0, in: c)
            for x in stride(from: CGFloat(35), through: CGFloat(63), by: 5.3) {
                XYE.line(CGPoint(x: x, y: 66), to: CGPoint(x: x, y: 72),
                         color: XYE.metalLight, width: 1.5, in: c)
            }
            XYE.fill(
                UIBezierPath(roundedRect: CGRect(x: 66, y: 64, width: 9, height: 10),
                             cornerRadius: 3),
                color: XYE.metalLight,
                in: c
            )
        case .tissue:
            let tissue = UIBezierPath()
            tissue.move(to: CGPoint(x: 23, y: 64))
            tissue.addCurve(
                to: CGPoint(x: 42, y: 72),
                controlPoint1: CGPoint(x: 29, y: 55),
                controlPoint2: CGPoint(x: 39, y: 59)
            )
            tissue.addCurve(
                to: CGPoint(x: 69, y: 64),
                controlPoint1: CGPoint(x: 47, y: 78),
                controlPoint2: CGPoint(x: 61, y: 75)
            )
            tissue.addCurve(
                to: CGPoint(x: 76, y: 79),
                controlPoint1: CGPoint(x: 72, y: 69),
                controlPoint2: CGPoint(x: 78, y: 72)
            )
            tissue.addQuadCurve(to: CGPoint(x: 24, y: 79),
                                controlPoint: CGPoint(x: 50, y: 86))
            tissue.close()
            XYE.paint(tissue, UIColor.white, XYE.cloudBlue, c: c, shadow: 0.16)
            XYE.stroke(tissue, color: XYE.cloudBlue.darkened(0.18),
                       width: 1.0, in: c)
        case .exhale:
            let cloud = UIBezierPath()
            cloud.move(to: CGPoint(x: 63, y: 64))
            cloud.addCurve(
                to: CGPoint(x: 84, y: 60),
                controlPoint1: CGPoint(x: 68, y: 55),
                controlPoint2: CGPoint(x: 80, y: 53)
            )
            cloud.addCurve(
                to: CGPoint(x: 91, y: 69),
                controlPoint1: CGPoint(x: 90, y: 61),
                controlPoint2: CGPoint(x: 94, y: 67)
            )
            cloud.addCurve(
                to: CGPoint(x: 79, y: 76),
                controlPoint1: CGPoint(x: 92, y: 76),
                controlPoint2: CGPoint(x: 84, y: 78)
            )
            cloud.addCurve(
                to: CGPoint(x: 63, y: 71),
                controlPoint1: CGPoint(x: 73, y: 78),
                controlPoint2: CGPoint(x: 65, y: 76)
            )
            XYE.fill(cloud, color: UIColor.white.withAlphaComponent(0.82), in: c)
            XYE.stroke(cloud, color: XYE.cloudBlue.withAlphaComponent(0.65),
                       width: 1.0, in: c)
        case .melt:
            let drip = UIBezierPath()
            drip.move(to: CGPoint(x: 24, y: 78))
            drip.addCurve(
                to: CGPoint(x: 37, y: 88),
                controlPoint1: CGPoint(x: 27, y: 88),
                controlPoint2: CGPoint(x: 33, y: 92)
            )
            drip.addCurve(
                to: CGPoint(x: 49, y: 79),
                controlPoint1: CGPoint(x: 43, y: 92),
                controlPoint2: CGPoint(x: 45, y: 84)
            )
            drip.addCurve(
                to: CGPoint(x: 63, y: 91),
                controlPoint1: CGPoint(x: 51, y: 88),
                controlPoint2: CGPoint(x: 58, y: 96)
            )
            drip.addCurve(
                to: CGPoint(x: 77, y: 78),
                controlPoint1: CGPoint(x: 71, y: 95),
                controlPoint2: CGPoint(x: 72, y: 83)
            )
            drip.addLine(to: CGPoint(x: 78, y: 72))
            drip.addLine(to: CGPoint(x: 22, y: 72))
            drip.close()
            XYE.paint(drip, XYE.faceTop, XYE.faceBottom, c: c, shadow: 0.16)
        case .ice:
            XYE.line(CGPoint(x: 15, y: 27), to: CGPoint(x: 21, y: 20),
                     color: XYE.iceInk.withAlphaComponent(0.65),
                     width: 2.2, in: c)
            XYE.line(CGPoint(x: 17, y: 22), to: CGPoint(x: 21, y: 25),
                     color: XYE.iceInk.withAlphaComponent(0.65),
                     width: 2.0, in: c)
            XYE.line(CGPoint(x: 79, y: 78), to: CGPoint(x: 88, y: 84),
                     color: XYE.iceInk.withAlphaComponent(0.55),
                     width: 2.0, in: c)
            XYE.line(CGPoint(x: 82, y: 86), to: CGPoint(x: 86, y: 77),
                     color: XYE.iceInk.withAlphaComponent(0.55),
                     width: 2.0, in: c)
        case .steam:
            XYE.strokeArc(
                center: CGPoint(x: 78, y: 24),
                radius: 7,
                start: 335,
                end: 80,
                color: XYE.ink.withAlphaComponent(0.55),
                width: 2.2,
                in: c
            )
            XYE.strokeArc(
                center: CGPoint(x: 87, y: 32),
                radius: 6,
                start: 315,
                end: 75,
                color: XYE.ink.withAlphaComponent(0.45),
                width: 2.0,
                in: c
            )
        case .nerdGlasses:
            let leftLens = XYE.rounded(
                CGRect(x: 20, y: 41, width: 26, height: 20),
                7
            )
            let rightLens = XYE.rounded(
                CGRect(x: 54, y: 41, width: 26, height: 20),
                7
            )
            XYE.stroke(leftLens, color: XYE.inkDeep, width: 2.8, in: c)
            XYE.stroke(rightLens, color: XYE.inkDeep, width: 2.8, in: c)
            XYE.line(CGPoint(x: 46, y: 48), to: CGPoint(x: 54, y: 48),
                     color: XYE.inkDeep, width: 2.8, in: c)
            XYE.line(CGPoint(x: 14, y: 48), to: CGPoint(x: 20, y: 48),
                     color: XYE.inkDeep, width: 2.4, in: c)
            XYE.line(CGPoint(x: 80, y: 48), to: CGPoint(x: 86, y: 48),
                     color: XYE.inkDeep, width: 2.4, in: c)
        }
    }

    private static func drawFaceOverlay(
        _ overlay: FaceOverlay,
        in c: CGContext
    ) {
        switch overlay {
        case .none:
            return
        case .coverMouth:
            let hand = UIBezierPath(
                roundedRect: CGRect(x: 54, y: 57, width: 28, height: 22),
                cornerRadius: 10
            )
            XYE.paint(hand, XYE.handTop, XYE.handBottom, c: c, shadow: 0.16)
            XYE.line(CGPoint(x: 60, y: 61), to: CGPoint(x: 60, y: 73),
                     color: XYE.handInk.withAlphaComponent(0.48),
                     width: 1.6, in: c)
            XYE.line(CGPoint(x: 66, y: 60), to: CGPoint(x: 66, y: 74),
                     color: XYE.handInk.withAlphaComponent(0.48),
                     width: 1.6, in: c)
            XYE.line(CGPoint(x: 72, y: 61), to: CGPoint(x: 72, y: 73),
                     color: XYE.handInk.withAlphaComponent(0.48),
                     width: 1.6, in: c)
        case .chinHand:
            let hand = UIBezierPath()
            hand.move(to: CGPoint(x: 65, y: 84))
            hand.addCurve(
                to: CGPoint(x: 60, y: 67),
                controlPoint1: CGPoint(x: 63, y: 78),
                controlPoint2: CGPoint(x: 59, y: 72)
            )
            hand.addCurve(
                to: CGPoint(x: 68, y: 64),
                controlPoint1: CGPoint(x: 61, y: 61),
                controlPoint2: CGPoint(x: 67, y: 60)
            )
            hand.addCurve(
                to: CGPoint(x: 80, y: 84),
                controlPoint1: CGPoint(x: 75, y: 70),
                controlPoint2: CGPoint(x: 79, y: 76)
            )
            hand.close()
            XYE.paint(hand, XYE.handTop, XYE.handBottom, c: c, shadow: 0.15)
        case .hushFinger:
            let finger = UIBezierPath(
                roundedRect: CGRect(x: 45, y: 60, width: 10, height: 30),
                cornerRadius: 5
            )
            XYE.paint(finger, XYE.handTop, XYE.handBottom, c: c, shadow: 0.15)
            let palm = UIBezierPath(
                roundedRect: CGRect(x: 50, y: 78, width: 24, height: 16),
                cornerRadius: 8
            )
            XYE.paint(palm, XYE.handTop, XYE.handBottom, c: c, shadow: 0.12)
        case .facepalm:
            let arm = UIBezierPath(
                roundedRect: CGRect(x: 50, y: 73, width: 34, height: 15),
                cornerRadius: 7
            )
            XYE.paint(arm, XYE.handTop, XYE.handBottom, c: c, shadow: 0.15)
            let palm = UIBezierPath()
            palm.move(to: CGPoint(x: 53, y: 76))
            palm.addCurve(
                to: CGPoint(x: 56, y: 34),
                controlPoint1: CGPoint(x: 51, y: 57),
                controlPoint2: CGPoint(x: 52, y: 42)
            )
            palm.addCurve(
                to: CGPoint(x: 72, y: 27),
                controlPoint1: CGPoint(x: 61, y: 27),
                controlPoint2: CGPoint(x: 68, y: 24)
            )
            palm.addCurve(
                to: CGPoint(x: 79, y: 75),
                controlPoint1: CGPoint(x: 81, y: 39),
                controlPoint2: CGPoint(x: 83, y: 59)
            )
            palm.close()
            XYE.paint(palm, XYE.handTop, XYE.handBottom, c: c, shadow: 0.16)
            for x in stride(from: CGFloat(60), through: CGFloat(74), by: 5) {
                XYE.line(CGPoint(x: x, y: 34), to: CGPoint(x: x - 2, y: 68),
                         color: XYE.handInk.withAlphaComponent(0.38),
                         width: 1.4, in: c)
            }
        case .hug:
            drawHugHands(in: c)
        case .shrug:
            drawShrugHands(in: c)
        case .salute:
            let arm = UIBezierPath(
                roundedRect: CGRect(x: 64, y: 56, width: 29, height: 15),
                cornerRadius: 7
            )
            XYE.paint(arm, XYE.handTop, XYE.handBottom, c: c, shadow: 0.15)
            let hand = UIBezierPath(
                roundedRect: CGRect(x: 60, y: 29, width: 28, height: 14),
                cornerRadius: 7
            )
            XYE.paint(hand, XYE.handTop, XYE.handBottom, c: c, shadow: 0.14)
            XYE.line(CGPoint(x: 67, y: 33), to: CGPoint(x: 70, y: 43),
                     color: XYE.handInk.withAlphaComponent(0.46),
                     width: 1.5, in: c)
        }
    }

    // MARK: - Face body helpers

    private static func drawShrugBody(in c: CGContext) {
        let body = UIBezierPath()
        body.move(to: CGPoint(x: 24, y: 88))
        body.addCurve(
            to: CGPoint(x: 38, y: 75),
            controlPoint1: CGPoint(x: 25, y: 81),
            controlPoint2: CGPoint(x: 31, y: 77)
        )
        body.addLine(to: CGPoint(x: 62, y: 75))
        body.addCurve(
            to: CGPoint(x: 76, y: 88),
            controlPoint1: CGPoint(x: 69, y: 77),
            controlPoint2: CGPoint(x: 75, y: 81)
        )
        XYE.paint(body, XYE.indigoLight, XYE.indigo, c: c, shadow: 0.13)

        let leftArm = UIBezierPath()
        leftArm.move(to: CGPoint(x: 29, y: 80))
        leftArm.addLine(to: CGPoint(x: 12, y: 67))
        leftArm.addLine(to: CGPoint(x: 18, y: 57))
        leftArm.addLine(to: CGPoint(x: 36, y: 72))
        leftArm.close()
        XYE.paint(leftArm, XYE.handTop, XYE.handBottom, c: c, shadow: 0.14)

        let rightArm = UIBezierPath()
        rightArm.move(to: CGPoint(x: 71, y: 80))
        rightArm.addLine(to: CGPoint(x: 88, y: 67))
        rightArm.addLine(to: CGPoint(x: 82, y: 57))
        rightArm.addLine(to: CGPoint(x: 64, y: 72))
        rightArm.close()
        XYE.paint(rightArm, XYE.handTop, XYE.handBottom, c: c, shadow: 0.14)
    }

    private static func drawShrugHands(in c: CGContext) {
        let left = UIBezierPath(
            roundedRect: CGRect(x: 6, y: 50, width: 20, height: 19),
            cornerRadius: 8
        )
        let right = UIBezierPath(
            roundedRect: CGRect(x: 74, y: 50, width: 20, height: 19),
            cornerRadius: 8
        )
        XYE.paint(left, XYE.handTop, XYE.handBottom, c: c, shadow: 0.14)
        XYE.paint(right, XYE.handTop, XYE.handBottom, c: c, shadow: 0.14)
    }

    private static func drawHugHands(in c: CGContext) {
        let left = UIBezierPath()
        left.move(to: CGPoint(x: 25, y: 71))
        left.addCurve(
            to: CGPoint(x: 10, y: 83),
            controlPoint1: CGPoint(x: 19, y: 73),
            controlPoint2: CGPoint(x: 14, y: 77)
        )
        left.addCurve(
            to: CGPoint(x: 18, y: 93),
            controlPoint1: CGPoint(x: 8, y: 89),
            controlPoint2: CGPoint(x: 11, y: 94)
        )
        left.addLine(to: CGPoint(x: 38, y: 84))
        left.close()
        let right = UIBezierPath()
        right.move(to: CGPoint(x: 75, y: 71))
        right.addCurve(
            to: CGPoint(x: 90, y: 83),
            controlPoint1: CGPoint(x: 81, y: 73),
            controlPoint2: CGPoint(x: 86, y: 77)
        )
        right.addCurve(
            to: CGPoint(x: 82, y: 93),
            controlPoint1: CGPoint(x: 92, y: 89),
            controlPoint2: CGPoint(x: 89, y: 94)
        )
        right.addLine(to: CGPoint(x: 62, y: 84))
        right.close()
        XYE.paint(left, XYE.handTop, XYE.handBottom, c: c, shadow: 0.16)
        XYE.paint(right, XYE.handTop, XYE.handBottom, c: c, shadow: 0.16)
    }

    // MARK: - Hands, people and gestures

    private static func drawFlexedArm(_ c: CGContext) {
        let arm = UIBezierPath()
        arm.move(to: CGPoint(x: 22, y: 82))
        arm.addCurve(
            to: CGPoint(x: 20, y: 57),
            controlPoint1: CGPoint(x: 18, y: 77),
            controlPoint2: CGPoint(x: 14, y: 65)
        )
        arm.addCurve(
            to: CGPoint(x: 34, y: 42),
            controlPoint1: CGPoint(x: 21, y: 48),
            controlPoint2: CGPoint(x: 27, y: 43)
        )
        arm.addCurve(
            to: CGPoint(x: 62, y: 25),
            controlPoint1: CGPoint(x: 45, y: 39),
            controlPoint2: CGPoint(x: 56, y: 35)
        )
        arm.addCurve(
            to: CGPoint(x: 73, y: 40),
            controlPoint1: CGPoint(x: 68, y: 26),
            controlPoint2: CGPoint(x: 73, y: 32)
        )
        arm.addCurve(
            to: CGPoint(x: 54, y: 55),
            controlPoint1: CGPoint(x: 68, y: 48),
            controlPoint2: CGPoint(x: 61, y: 52)
        )
        arm.addCurve(
            to: CGPoint(x: 43, y: 75),
            controlPoint1: CGPoint(x: 48, y: 60),
            controlPoint2: CGPoint(x: 44, y: 66)
        )
        arm.addCurve(
            to: CGPoint(x: 42, y: 87),
            controlPoint1: CGPoint(x: 43, y: 79),
            controlPoint2: CGPoint(x: 43, y: 84)
        )
        arm.addLine(to: CGPoint(x: 22, y: 82))
        arm.close()
        XYE.paint(arm, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        XYE.stroke(arm, color: XYE.handInk.withAlphaComponent(0.62),
                   width: 1.3, in: c)

        let fist = UIBezierPath()
        fist.move(to: CGPoint(x: 55, y: 29))
        fist.addLine(to: CGPoint(x: 69, y: 18))
        fist.addCurve(
            to: CGPoint(x: 81, y: 31),
            controlPoint1: CGPoint(x: 75, y: 17),
            controlPoint2: CGPoint(x: 81, y: 23)
        )
        fist.addLine(to: CGPoint(x: 70, y: 43))
        fist.addCurve(
            to: CGPoint(x: 55, y: 29),
            controlPoint1: CGPoint(x: 66, y: 41),
            controlPoint2: CGPoint(x: 60, y: 35)
        )
        fist.close()
        XYE.paint(fist, XYE.handLight, XYE.handTop, c: c, shadow: 0.14)
        XYE.line(CGPoint(x: 64, y: 25), to: CGPoint(x: 73, y: 34),
                 color: XYE.handInk.withAlphaComponent(0.48),
                 width: 1.5, in: c)
    }

    private static func drawSkull(_ c: CGContext) {
        let cranium = UIBezierPath()
        cranium.move(to: CGPoint(x: 20, y: 47))
        cranium.addCurve(
            to: CGPoint(x: 31, y: 14),
            controlPoint1: CGPoint(x: 19, y: 29),
            controlPoint2: CGPoint(x: 23, y: 19)
        )
        cranium.addLine(to: CGPoint(x: 69, y: 14))
        cranium.addCurve(
            to: CGPoint(x: 80, y: 47),
            controlPoint1: CGPoint(x: 77, y: 19),
            controlPoint2: CGPoint(x: 81, y: 29)
        )
        cranium.addCurve(
            to: CGPoint(x: 68, y: 63),
            controlPoint1: CGPoint(x: 78, y: 56),
            controlPoint2: CGPoint(x: 72, y: 60)
        )
        cranium.addLine(to: CGPoint(x: 66, y: 82))
        cranium.addLine(to: CGPoint(x: 34, y: 82))
        cranium.addLine(to: CGPoint(x: 32, y: 63))
        cranium.addCurve(
            to: CGPoint(x: 20, y: 47),
            controlPoint1: CGPoint(x: 28, y: 60),
            controlPoint2: CGPoint(x: 22, y: 56)
        )
        cranium.close()
        XYE.paint(cranium, XYE.boneLight, XYE.bone, c: c, shadow: 0.20)
        XYE.stroke(cranium, color: XYE.boneInk, width: 1.3, in: c)

        let leftSocket = XYE.slantedSocket(mirrored: false)
        let rightSocket = XYE.slantedSocket(mirrored: true)
        XYE.fill(leftSocket, color: XYE.inkDeep, in: c)
        XYE.fill(rightSocket, color: XYE.inkDeep, in: c)
        XYE.fill(
            XYE.heart(center: CGPoint(x: 50, y: 50), size: 8),
            color: XYE.inkDeep,
            in: c
        )
        XYE.fill(
            UIBezierPath(roundedRect: CGRect(x: 36, y: 68, width: 28, height: 14),
                         cornerRadius: 3),
            color: XYE.boneLight,
            in: c
        )
        for x in stride(from: CGFloat(41), through: CGFloat(59), by: 6) {
            XYE.line(CGPoint(x: x, y: 68), to: CGPoint(x: x, y: 82),
                     color: XYE.boneInk.withAlphaComponent(0.72),
                     width: 1.5, in: c)
        }
    }

    private static func drawHammer(_ c: CGContext) {
        let handle = UIBezierPath()
        handle.move(to: CGPoint(x: 36, y: 88))
        handle.addLine(to: CGPoint(x: 57, y: 36))
        handle.addLine(to: CGPoint(x: 66, y: 40))
        handle.addLine(to: CGPoint(x: 45, y: 92))
        handle.close()
        XYE.paint(handle, XYE.woodLight, XYE.wood, c: c, shadow: 0.18)
        XYE.stroke(handle, color: XYE.woodInk, width: 1.3, in: c)

        c.saveGState()
        c.translateBy(x: 51, y: 31)
        c.rotate(by: -0.20)
        let head = UIBezierPath(
            roundedRect: CGRect(x: -31, y: -16, width: 64, height: 31),
            cornerRadius: 7
        )
        XYE.paint(head, XYE.metalLight, XYE.metal, c: c, shadow: 0.22)
        XYE.stroke(head, color: XYE.metalInk, width: 1.4, in: c)
        XYE.fill(
            UIBezierPath(roundedRect: CGRect(x: -27, y: -13, width: 54, height: 6),
                         cornerRadius: 3),
            color: UIColor.white.withAlphaComponent(0.58),
            in: c
        )
        XYE.line(CGPoint(x: -8, y: -13), to: CGPoint(x: -8, y: 12),
                 color: XYE.metalInk.withAlphaComponent(0.55),
                 width: 1.6, in: c)
        c.restoreGState()
    }

    private static func drawWavingHand(_ c: CGContext) {
        c.saveGState()
        c.translateBy(x: 49, y: 50)
        c.rotate(by: 0.16)
        c.translateBy(x: -49, y: -50)
        let palm = UIBezierPath()
        palm.move(to: CGPoint(x: 32, y: 89))
        palm.addLine(to: CGPoint(x: 37, y: 66))
        palm.addLine(to: CGPoint(x: 23, y: 46))
        palm.addLine(to: CGPoint(x: 31, y: 39))
        palm.addLine(to: CGPoint(x: 43, y: 55))
        palm.addLine(to: CGPoint(x: 38, y: 20))
        palm.addCurve(
            to: CGPoint(x: 49, y: 17),
            controlPoint1: CGPoint(x: 40, y: 15),
            controlPoint2: CGPoint(x: 47, y: 14)
        )
        palm.addLine(to: CGPoint(x: 54, y: 48))
        palm.addLine(to: CGPoint(x: 56, y: 13))
        palm.addCurve(
            to: CGPoint(x: 67, y: 14),
            controlPoint1: CGPoint(x: 59, y: 10),
            controlPoint2: CGPoint(x: 67, y: 10)
        )
        palm.addLine(to: CGPoint(x: 66, y: 50))
        palm.addLine(to: CGPoint(x: 72, y: 20))
        palm.addCurve(
            to: CGPoint(x: 82, y: 24),
            controlPoint1: CGPoint(x: 77, y: 17),
            controlPoint2: CGPoint(x: 83, y: 20)
        )
        palm.addLine(to: CGPoint(x: 77, y: 57))
        palm.addLine(to: CGPoint(x: 83, y: 37))
        palm.addCurve(
            to: CGPoint(x: 91, y: 42),
            controlPoint1: CGPoint(x: 87, y: 34),
            controlPoint2: CGPoint(x: 92, y: 38)
        )
        palm.addCurve(
            to: CGPoint(x: 76, y: 80),
            controlPoint1: CGPoint(x: 88, y: 59),
            controlPoint2: CGPoint(x: 85, y: 72)
        )
        palm.addLine(to: CGPoint(x: 68, y: 90))
        palm.close()
        XYE.paint(palm, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        XYE.stroke(palm, color: XYE.handInk.withAlphaComponent(0.62),
                   width: 1.3, in: c)
        c.restoreGState()

        XYE.strokeArc(
            center: CGPoint(x: 21, y: 24),
            radius: 10,
            start: 195,
            end: 258,
            color: XYE.coral.withAlphaComponent(0.62),
            width: 2.5,
            in: c
        )
        XYE.strokeArc(
            center: CGPoint(x: 83, y: 26),
            radius: 10,
            start: 282,
            end: 345,
            color: XYE.coral.withAlphaComponent(0.62),
            width: 2.5,
            in: c
        )
    }

    private static func drawClappingHands(_ c: CGContext) {
        c.saveGState()
        c.translateBy(x: 43, y: 57)
        c.rotate(by: -0.28)
        let left = UIBezierPath(
            roundedRect: CGRect(x: -20, y: -33, width: 38, height: 70),
            cornerRadius: 16
        )
        XYE.paint(left, XYE.handTop, XYE.handBottom, c: c, shadow: 0.17)
        XYE.line(CGPoint(x: -4, y: -27), to: CGPoint(x: -2, y: 22),
                 color: XYE.handInk.withAlphaComponent(0.44),
                 width: 1.5, in: c)
        c.restoreGState()
        c.saveGState()
        c.translateBy(x: 59, y: 47)
        c.rotate(by: 0.34)
        let right = UIBezierPath(
            roundedRect: CGRect(x: -19, y: -32, width: 38, height: 68),
            cornerRadius: 16
        )
        XYE.paint(right, XYE.handLight, XYE.handTop, c: c, shadow: 0.17)
        XYE.line(CGPoint(x: 4, y: -25), to: CGPoint(x: 1, y: 21),
                 color: XYE.handInk.withAlphaComponent(0.44),
                 width: 1.5, in: c)
        c.restoreGState()
        XYE.line(CGPoint(x: 49, y: 16), to: CGPoint(x: 55, y: 7),
                 color: XYE.coral, width: 2.5, in: c)
        XYE.line(CGPoint(x: 66, y: 19), to: CGPoint(x: 76, y: 12),
                 color: XYE.coral, width: 2.5, in: c)
        XYE.line(CGPoint(x: 31, y: 20), to: CGPoint(x: 22, y: 13),
                 color: XYE.coral, width: 2.5, in: c)
    }

    private static func drawKitchenKnife(_ c: CGContext) {
        c.saveGState()
        c.translateBy(x: 50, y: 50)
        c.rotate(by: -0.72)
        let handle = UIBezierPath(
            roundedRect: CGRect(x: -8, y: 14, width: 16, height: 35),
            cornerRadius: 6
        )
        XYE.paint(handle, XYE.inkDeep, XYE.ink, c: c, shadow: 0.18)
        XYE.circle(x: -2, y: 25, diameter: 4, color: XYE.gold, in: c)
        let blade = UIBezierPath()
        blade.move(to: CGPoint(x: -13, y: 17))
        blade.addCurve(
            to: CGPoint(x: -12, y: -39),
            controlPoint1: CGPoint(x: -20, y: 2),
            controlPoint2: CGPoint(x: -19, y: -24)
        )
        blade.addLine(to: CGPoint(x: 9, y: -45))
        blade.addLine(to: CGPoint(x: 15, y: 17))
        blade.close()
        XYE.paint(blade, XYE.metalLight, XYE.metal, c: c, shadow: 0.22)
        XYE.stroke(blade, color: XYE.metalInk, width: 1.3, in: c)
        XYE.line(CGPoint(x: 6, y: -39), to: CGPoint(x: 11, y: 13),
                 color: UIColor.white.withAlphaComponent(0.72),
                 width: 2.2, in: c)
        c.restoreGState()
    }

    private static func drawWatermelon(_ c: CGContext) {
        let rind = UIBezierPath()
        rind.move(to: CGPoint(x: 10, y: 65))
        rind.addCurve(
            to: CGPoint(x: 90, y: 65),
            controlPoint1: CGPoint(x: 35, y: 17),
            controlPoint2: CGPoint(x: 67, y: 17)
        )
        rind.addLine(to: CGPoint(x: 90, y: 70))
        rind.addCurve(
            to: CGPoint(x: 10, y: 70),
            controlPoint1: CGPoint(x: 66, y: 31),
            controlPoint2: CGPoint(x: 34, y: 31)
        )
        rind.close()
        XYE.paint(rind, XYE.greenLight, XYE.green, c: c, shadow: 0.18)

        let flesh = UIBezierPath()
        flesh.move(to: CGPoint(x: 18, y: 65))
        flesh.addCurve(
            to: CGPoint(x: 82, y: 65),
            controlPoint1: CGPoint(x: 38, y: 27),
            controlPoint2: CGPoint(x: 63, y: 27)
        )
        flesh.addCurve(
            to: CGPoint(x: 18, y: 65),
            controlPoint1: CGPoint(x: 62, y: 38),
            controlPoint2: CGPoint(x: 39, y: 38)
        )
        flesh.close()
        XYE.paint(flesh, XYE.coralLight, XYE.coral, c: c, shadow: 0.12)
        for point in [
            CGPoint(x: 37, y: 54),
            CGPoint(x: 48, y: 45),
            CGPoint(x: 60, y: 55),
            CGPoint(x: 49, y: 61)
        ] {
            let seed = XYE.oval(
                CGRect(x: point.x - 1.6, y: point.y - 2.8,
                       width: 3.2, height: 5.6)
            )
            XYE.fill(seed, color: XYE.ink, in: c)
        }
    }

    private static func drawBeer(_ c: CGContext) {
        let handle = UIBezierPath()
        handle.move(to: CGPoint(x: 68, y: 37))
        handle.addCurve(
            to: CGPoint(x: 80, y: 55),
            controlPoint1: CGPoint(x: 86, y: 34),
            controlPoint2: CGPoint(x: 90, y: 48)
        )
        handle.addCurve(
            to: CGPoint(x: 69, y: 70),
            controlPoint1: CGPoint(x: 86, y: 67),
            controlPoint2: CGPoint(x: 79, y: 73)
        )
        XYE.stroke(handle, color: XYE.gold, width: 7.0, in: c)
        XYE.stroke(handle, color: XYE.goldLight, width: 2.6, in: c)
        let mug = UIBezierPath(
            roundedRect: CGRect(x: 21, y: 32, width: 52, height: 57),
            cornerRadius: 8
        )
        XYE.paint(mug, XYE.goldLight, XYE.gold, c: c, shadow: 0.19)
        XYE.stroke(mug, color: XYE.woodInk.withAlphaComponent(0.65),
                   width: 1.4, in: c)
        for y in [45, 59, 73] {
            XYE.line(CGPoint(x: 29, y: CGFloat(y)),
                     to: CGPoint(x: 65, y: CGFloat(y)),
                     color: UIColor.white.withAlphaComponent(0.26),
                     width: 2.0, in: c)
        }
        let foam = UIBezierPath()
        foam.move(to: CGPoint(x: 17, y: 37))
        foam.addCurve(
            to: CGPoint(x: 31, y: 20),
            controlPoint1: CGPoint(x: 17, y: 28),
            controlPoint2: CGPoint(x: 22, y: 22)
        )
        foam.addCurve(
            to: CGPoint(x: 50, y: 24),
            controlPoint1: CGPoint(x: 38, y: 14),
            controlPoint2: CGPoint(x: 47, y: 16)
        )
        foam.addCurve(
            to: CGPoint(x: 67, y: 20),
            controlPoint1: CGPoint(x: 58, y: 17),
            controlPoint2: CGPoint(x: 66, y: 14)
        )
        foam.addCurve(
            to: CGPoint(x: 82, y: 36),
            controlPoint1: CGPoint(x: 78, y: 24),
            controlPoint2: CGPoint(x: 83, y: 29)
        )
        foam.addCurve(
            to: CGPoint(x: 17, y: 37),
            controlPoint1: CGPoint(x: 46, y: 47),
            controlPoint2: CGPoint(x: 25, y: 46)
        )
        foam.close()
        XYE.paint(foam, UIColor.white, XYE.cream, c: c, shadow: 0.13)
        drawDroplet(at: CGPoint(x: 82, y: 22), scale: 0.58,
                    color: XYE.goldLight, in: c)
    }

    private static func drawBasketball(_ c: CGContext) {
        let ball = UIBezierPath(ovalIn: CGRect(x: 12, y: 12, width: 76, height: 76))
        XYE.paint(ball, XYE.orangeLight, XYE.orange, c: c, shadow: 0.22)
        XYE.stroke(ball, color: XYE.woodInk.withAlphaComponent(0.78),
                   width: 2.3, in: c)
        c.saveGState()
        ball.addClip()
        XYE.line(CGPoint(x: 50, y: 8), to: CGPoint(x: 50, y: 92),
                 color: XYE.woodInk, width: 2.4, in: c)
        XYE.line(CGPoint(x: 8, y: 50), to: CGPoint(x: 92, y: 50),
                 color: XYE.woodInk, width: 2.4, in: c)
        XYE.strokeArc(
            center: CGPoint(x: 11, y: 50),
            radius: 32,
            start: 285,
            end: 75,
            color: XYE.woodInk,
            width: 2.4,
            in: c
        )
        XYE.strokeArc(
            center: CGPoint(x: 89, y: 50),
            radius: 32,
            start: 105,
            end: 255,
            color: XYE.woodInk,
            width: 2.4,
            in: c
        )
        c.restoreGState()
        c.saveGState()
        ball.addClip()
        XYE.radialGlow(center: CGPoint(x: 33, y: 30), radius: 28,
                       color: UIColor.white, alpha: 0.34, in: c)
        c.restoreGState()
    }

    private static func drawPingPong(_ c: CGContext) {
        c.saveGState()
        c.translateBy(x: 41, y: 55)
        c.rotate(by: -0.52)
        let paddle = UIBezierPath(
            ovalIn: CGRect(x: -27, y: -36, width: 54, height: 59)
        )
        XYE.paint(paddle, XYE.coralLight, XYE.coral, c: c, shadow: 0.20)
        XYE.stroke(paddle, color: XYE.mouthDeep.withAlphaComponent(0.64),
                   width: 1.5, in: c)
        let handle = UIBezierPath(
            roundedRect: CGRect(x: -8, y: 18, width: 16, height: 37),
            cornerRadius: 7
        )
        XYE.paint(handle, XYE.woodLight, XYE.wood, c: c, shadow: 0.16)
        c.restoreGState()
        let ball = UIBezierPath(ovalIn: CGRect(x: 66, y: 18, width: 20, height: 20))
        XYE.paint(ball, UIColor.white, XYE.cream, c: c, shadow: 0.18)
        XYE.stroke(ball, color: XYE.woodInk.withAlphaComponent(0.35),
                   width: 1.1, in: c)
    }

    private static func drawCoffee(_ c: CGContext) {
        let saucer = UIBezierPath(
            ovalIn: CGRect(x: 13, y: 72, width: 74, height: 14)
        )
        XYE.paint(saucer, UIColor.white, XYE.cloudBlue, c: c, shadow: 0.14)
        let handle = UIBezierPath()
        handle.move(to: CGPoint(x: 70, y: 42))
        handle.addCurve(
            to: CGPoint(x: 78, y: 58),
            controlPoint1: CGPoint(x: 89, y: 38),
            controlPoint2: CGPoint(x: 90, y: 56)
        )
        handle.addCurve(
            to: CGPoint(x: 70, y: 65),
            controlPoint1: CGPoint(x: 78, y: 64),
            controlPoint2: CGPoint(x: 75, y: 67)
        )
        XYE.stroke(handle, color: XYE.cloudBlue.darkened(0.12),
                   width: 6.4, in: c)
        let cup = UIBezierPath()
        cup.move(to: CGPoint(x: 18, y: 36))
        cup.addLine(to: CGPoint(x: 75, y: 36))
        cup.addCurve(
            to: CGPoint(x: 63, y: 76),
            controlPoint1: CGPoint(x: 75, y: 59),
            controlPoint2: CGPoint(x: 70, y: 72)
        )
        cup.addLine(to: CGPoint(x: 31, y: 76))
        cup.addCurve(
            to: CGPoint(x: 18, y: 36),
            controlPoint1: CGPoint(x: 24, y: 72),
            controlPoint2: CGPoint(x: 18, y: 59)
        )
        cup.close()
        XYE.paint(cup, UIColor.white, XYE.cloudBlue, c: c, shadow: 0.20)
        let coffee = UIBezierPath(ovalIn: CGRect(x: 23, y: 32, width: 47, height: 12))
        XYE.paint(coffee, XYE.wood, XYE.inkDeep, c: c, shadow: 0)
        XYE.line(CGPoint(x: 36, y: 25),
                 to: CGPoint(x: 32, y: 13),
                 color: XYE.cloudBlue.darkened(0.18),
                 width: 2.6, in: c)
        XYE.line(CGPoint(x: 51, y: 24),
                 to: CGPoint(x: 56, y: 10),
                 color: XYE.cloudBlue.darkened(0.18),
                 width: 2.6, in: c)
    }

    private static func drawRiceBowl(_ c: CGContext) {
        let rice = UIBezierPath()
        rice.move(to: CGPoint(x: 23, y: 47))
        rice.addCurve(
            to: CGPoint(x: 34, y: 25),
            controlPoint1: CGPoint(x: 21, y: 36),
            controlPoint2: CGPoint(x: 27, y: 28)
        )
        rice.addCurve(
            to: CGPoint(x: 55, y: 20),
            controlPoint1: CGPoint(x: 40, y: 16),
            controlPoint2: CGPoint(x: 49, y: 15)
        )
        rice.addCurve(
            to: CGPoint(x: 78, y: 46),
            controlPoint1: CGPoint(x: 68, y: 20),
            controlPoint2: CGPoint(x: 79, y: 31)
        )
        rice.close()
        XYE.paint(rice, UIColor.white, XYE.cream, c: c, shadow: 0.13)
        for x in [34, 45, 57, 68] {
            XYE.strokeArc(
                center: CGPoint(x: CGFloat(x), y: 39),
                radius: 4.2,
                start: 190,
                end: 345,
                color: XYE.cloudBlue.withAlphaComponent(0.55),
                width: 1.4,
                in: c
            )
        }
        let bowl = UIBezierPath()
        bowl.move(to: CGPoint(x: 15, y: 45))
        bowl.addLine(to: CGPoint(x: 85, y: 45))
        bowl.addCurve(
            to: CGPoint(x: 64, y: 82),
            controlPoint1: CGPoint(x: 84, y: 67),
            controlPoint2: CGPoint(x: 76, y: 79)
        )
        bowl.addLine(to: CGPoint(x: 36, y: 82))
        bowl.addCurve(
            to: CGPoint(x: 15, y: 45),
            controlPoint1: CGPoint(x: 24, y: 79),
            controlPoint2: CGPoint(x: 16, y: 67)
        )
        bowl.close()
        XYE.paint(bowl, XYE.skyLight, XYE.sky, c: c, shadow: 0.20)
        XYE.stroke(bowl, color: XYE.indigo.withAlphaComponent(0.62),
                   width: 1.3, in: c)
        XYE.line(CGPoint(x: 16, y: 52), to: CGPoint(x: 84, y: 52),
                 color: UIColor.white.withAlphaComponent(0.58),
                 width: 2.2, in: c)
    }

    private static func drawPig(_ c: CGContext) {
        let leftEar = UIBezierPath()
        leftEar.move(to: CGPoint(x: 20, y: 37))
        leftEar.addLine(to: CGPoint(x: 16, y: 14))
        leftEar.addLine(to: CGPoint(x: 37, y: 27))
        leftEar.close()
        let rightEar = UIBezierPath()
        rightEar.move(to: CGPoint(x: 80, y: 37))
        rightEar.addLine(to: CGPoint(x: 84, y: 14))
        rightEar.addLine(to: CGPoint(x: 63, y: 27))
        rightEar.close()
        XYE.paint(leftEar, XYE.pinkLight, XYE.pink, c: c, shadow: 0.16)
        XYE.paint(rightEar, XYE.pinkLight, XYE.pink, c: c, shadow: 0.16)
        let head = XYE.facePath()
        XYE.paint(head, XYE.pinkLight, XYE.pink, c: c, shadow: 0.20)
        XYE.stroke(head, color: XYE.pinkInk, width: 1.3, in: c)
        XYE.circle(x: 31, y: 46, diameter: 7, color: XYE.ink, in: c)
        XYE.circle(x: 62, y: 46, diameter: 7, color: XYE.ink, in: c)
        let snout = UIBezierPath(
            roundedRect: CGRect(x: 34, y: 55, width: 32, height: 23),
            cornerRadius: 11
        )
        XYE.paint(snout, XYE.pink, XYE.coralLight, c: c, shadow: 0.13)
        XYE.circle(x: 41, y: 63, diameter: 6, color: XYE.pinkInk, in: c)
        XYE.circle(x: 53, y: 63, diameter: 6, color: XYE.pinkInk, in: c)
    }

    private static func drawRose(_ c: CGContext, wilted: Bool) {
        let stem = UIBezierPath()
        stem.move(to: CGPoint(x: wilted ? 61 : 50, y: 86))
        stem.addCurve(
            to: CGPoint(x: wilted ? 73 : 51, y: 43),
            controlPoint1: CGPoint(x: 53, y: 72),
            controlPoint2: CGPoint(x: 54, y: 55)
        )
        XYE.stroke(stem, color: XYE.green, width: 4.2, in: c)
        XYE.stroke(stem, color: XYE.greenLight, width: 1.5, in: c)

        let leaf = UIBezierPath()
        leaf.move(to: CGPoint(x: 51, y: 70))
        leaf.addCurve(
            to: CGPoint(x: 75, y: 62),
            controlPoint1: CGPoint(x: 58, y: 63),
            controlPoint2: CGPoint(x: 67, y: 58)
        )
        leaf.addCurve(
            to: CGPoint(x: 51, y: 70),
            controlPoint1: CGPoint(x: 68, y: 72),
            controlPoint2: CGPoint(x: 59, y: 73)
        )
        leaf.close()
        XYE.paint(leaf, XYE.greenLight, XYE.green, c: c, shadow: 0.12)

        c.saveGState()
        if wilted {
            c.translateBy(x: 54, y: 39)
            c.rotate(by: 0.46)
            c.translateBy(x: -54, y: -39)
        }
        let bloom = UIBezierPath()
        bloom.move(to: CGPoint(x: 33, y: 42))
        bloom.addCurve(
            to: CGPoint(x: 43, y: 16),
            controlPoint1: CGPoint(x: 23, y: 30),
            controlPoint2: CGPoint(x: 31, y: 18)
        )
        bloom.addCurve(
            to: CGPoint(x: 70, y: 20),
            controlPoint1: CGPoint(x: 51, y: 8),
            controlPoint2: CGPoint(x: 65, y: 10)
        )
        bloom.addCurve(
            to: CGPoint(x: 78, y: 44),
            controlPoint1: CGPoint(x: 80, y: 27),
            controlPoint2: CGPoint(x: 84, y: 37)
        )
        bloom.addCurve(
            to: CGPoint(x: 55, y: 60),
            controlPoint1: CGPoint(x: 75, y: 55),
            controlPoint2: CGPoint(x: 66, y: 61)
        )
        bloom.addCurve(
            to: CGPoint(x: 33, y: 42),
            controlPoint1: CGPoint(x: 44, y: 60),
            controlPoint2: CGPoint(x: 34, y: 54)
        )
        bloom.close()
        XYE.paint(bloom, XYE.coralLight, XYE.coral, c: c, shadow: 0.20)
        XYE.stroke(bloom, color: XYE.mouthDeep.withAlphaComponent(0.56),
                   width: 1.2, in: c)
        let inner = UIBezierPath()
        inner.move(to: CGPoint(x: 43, y: 39))
        inner.addCurve(
            to: CGPoint(x: 53, y: 26),
            controlPoint1: CGPoint(x: 37, y: 33),
            controlPoint2: CGPoint(x: 44, y: 26)
        )
        inner.addCurve(
            to: CGPoint(x: 66, y: 41),
            controlPoint1: CGPoint(x: 63, y: 25),
            controlPoint2: CGPoint(x: 70, y: 34)
        )
        inner.addCurve(
            to: CGPoint(x: 53, y: 49),
            controlPoint1: CGPoint(x: 65, y: 48),
            controlPoint2: CGPoint(x: 58, y: 52)
        )
        inner.addCurve(
            to: CGPoint(x: 43, y: 39),
            controlPoint1: CGPoint(x: 47, y: 47),
            controlPoint2: CGPoint(x: 43, y: 44)
        )
        XYE.stroke(inner, color: XYE.cream, width: 2.0, in: c)
        c.restoreGState()
    }

    private static func drawHeartArt(_ c: CGContext, broken: Bool) {
        let heart = XYE.heart(center: CGPoint(x: 50, y: 50), size: 82)
        XYE.paint(heart, XYE.coralLight, XYE.coral, c: c, shadow: 0.24)
        XYE.stroke(heart, color: XYE.coralDeep.withAlphaComponent(0.88),
                   width: 1.6, in: c)
        if broken {
            c.saveGState()
            heart.addClip()
            XYE.line(CGPoint(x: 52, y: 8), to: CGPoint(x: 44, y: 30),
                     color: XYE.cream, width: 5.0, in: c)
            XYE.line(CGPoint(x: 44, y: 30), to: CGPoint(x: 57, y: 45),
                     color: XYE.cream, width: 5.0, in: c)
            XYE.line(CGPoint(x: 57, y: 45), to: CGPoint(x: 45, y: 61),
                     color: XYE.cream, width: 5.0, in: c)
            XYE.line(CGPoint(x: 45, y: 61), to: CGPoint(x: 56, y: 79),
                     color: XYE.cream, width: 5.0, in: c)
            XYE.line(CGPoint(x: 51, y: 23), to: CGPoint(x: 62, y: 24),
                     color: XYE.coralDeep, width: 1.6, in: c)
            c.restoreGState()
        }
    }

    private static func drawCake(_ c: CGContext) {
        let plate = UIBezierPath(
            ovalIn: CGRect(x: 11, y: 78, width: 78, height: 12)
        )
        XYE.paint(plate, UIColor.white, XYE.cloudBlue, c: c, shadow: 0.15)

        let lower = UIBezierPath(
            roundedRect: CGRect(x: 17, y: 57, width: 66, height: 27),
            cornerRadius: 6
        )
        XYE.paint(lower, XYE.cream, XYE.goldLight, c: c, shadow: 0.18)
        XYE.stroke(lower, color: XYE.woodInk.withAlphaComponent(0.48),
                   width: 1.2, in: c)
        let upper = UIBezierPath(
            roundedRect: CGRect(x: 25, y: 39, width: 50, height: 23),
            cornerRadius: 6
        )
        XYE.paint(upper, XYE.pinkLight, XYE.pink, c: c, shadow: 0.16)
        XYE.stroke(upper, color: XYE.pinkInk.withAlphaComponent(0.6),
                   width: 1.2, in: c)

        let icing = UIBezierPath()
        icing.move(to: CGPoint(x: 20, y: 61))
        icing.addCurve(
            to: CGPoint(x: 36, y: 64),
            controlPoint1: CGPoint(x: 25, y: 54),
            controlPoint2: CGPoint(x: 31, y: 70)
        )
        icing.addCurve(
            to: CGPoint(x: 51, y: 61),
            controlPoint1: CGPoint(x: 42, y: 55),
            controlPoint2: CGPoint(x: 46, y: 68)
        )
        icing.addCurve(
            to: CGPoint(x: 67, y: 64),
            controlPoint1: CGPoint(x: 57, y: 54),
            controlPoint2: CGPoint(x: 62, y: 69)
        )
        icing.addCurve(
            to: CGPoint(x: 80, y: 61),
            controlPoint1: CGPoint(x: 73, y: 56),
            controlPoint2: CGPoint(x: 77, y: 66)
        )
        XYE.stroke(icing, color: UIColor.white.withAlphaComponent(0.92),
                   width: 6.0, in: c)
        for x in [37, 50, 63] {
            XYE.line(CGPoint(x: CGFloat(x), y: 40),
                     to: CGPoint(x: CGFloat(x), y: 25),
                     color: XYE.sky, width: 4.0, in: c)
            let flame = UIBezierPath()
            flame.move(to: CGPoint(x: CGFloat(x), y: 11))
            flame.addCurve(
                to: CGPoint(x: CGFloat(x + 6), y: 24),
                controlPoint1: CGPoint(x: CGFloat(x + 3), y: 14),
                controlPoint2: CGPoint(x: CGFloat(x + 7), y: 19)
            )
            flame.addCurve(
                to: CGPoint(x: CGFloat(x), y: 23),
                controlPoint1: CGPoint(x: CGFloat(x + 2), y: 27),
                controlPoint2: CGPoint(x: CGFloat(x - 4), y: 25)
            )
            flame.addCurve(
                to: CGPoint(x: CGFloat(x), y: 11),
                controlPoint1: CGPoint(x: CGFloat(x - 2), y: 19),
                controlPoint2: CGPoint(x: CGFloat(x - 3), y: 15)
            )
            XYE.paint(flame, XYE.goldLight, XYE.orange, c: c, shadow: 0.10)
        }
    }

    private static func drawLightning(_ c: CGContext) {
        let bolt = UIBezierPath()
        bolt.move(to: CGPoint(x: 58, y: 7))
        bolt.addLine(to: CGPoint(x: 21, y: 53))
        bolt.addLine(to: CGPoint(x: 45, y: 53))
        bolt.addLine(to: CGPoint(x: 35, y: 93))
        bolt.addLine(to: CGPoint(x: 80, y: 41))
        bolt.addLine(to: CGPoint(x: 56, y: 41))
        bolt.close()
        XYE.paint(bolt, XYE.goldLight, XYE.orange, c: c, shadow: 0.24)
        XYE.stroke(bolt, color: XYE.woodInk.withAlphaComponent(0.72),
                   width: 1.5, in: c)
        XYE.line(CGPoint(x: 54, y: 15), to: CGPoint(x: 29, y: 48),
                 color: UIColor.white.withAlphaComponent(0.56),
                 width: 2.6, in: c)
    }

    private static func drawBomb(_ c: CGContext) {
        let fuse = UIBezierPath()
        fuse.move(to: CGPoint(x: 62, y: 34))
        fuse.addCurve(
            to: CGPoint(x: 79, y: 18),
            controlPoint1: CGPoint(x: 68, y: 28),
            controlPoint2: CGPoint(x: 69, y: 17)
        )
        XYE.stroke(fuse, color: XYE.wood, width: 4.0, in: c)
        let spark = XYE.star(center: CGPoint(x: 82, y: 17),
                             outer: 13, inner: 5.2, points: 7)
        XYE.paint(spark, XYE.goldLight, XYE.orange,
                  c: c, shadow: 0.10)
        let body = UIBezierPath(
            ovalIn: CGRect(x: 14, y: 29, width: 68, height: 65)
        )
        XYE.paint(body, XYE.ink, XYE.inkDeep, c: c, shadow: 0.28)
        XYE.stroke(body, color: XYE.inkDeep, width: 1.4, in: c)
        XYE.strokeArc(
            center: CGPoint(x: 50, y: 61),
            radius: 25,
            start: 204,
            end: 274,
            color: UIColor.white.withAlphaComponent(0.42),
            width: 3.0,
            in: c
        )
        let cap = UIBezierPath(
            roundedRect: CGRect(x: 50, y: 27, width: 17, height: 12),
            cornerRadius: 4
        )
        XYE.paint(cap, XYE.metalLight, XYE.metal, c: c, shadow: 0.17)
    }

    private static func drawDagger(_ c: CGContext) {
        c.saveGState()
        c.translateBy(x: 50, y: 50)
        c.rotate(by: 0.72)
        let blade = UIBezierPath()
        blade.move(to: CGPoint(x: 0, y: -47))
        blade.addLine(to: CGPoint(x: 11, y: -25))
        blade.addLine(to: CGPoint(x: 8, y: 17))
        blade.addLine(to: CGPoint(x: -8, y: 17))
        blade.addLine(to: CGPoint(x: -11, y: -25))
        blade.close()
        XYE.paint(blade, XYE.metalLight, XYE.metal, c: c, shadow: 0.24)
        XYE.stroke(blade, color: XYE.metalInk, width: 1.4, in: c)
        XYE.line(CGPoint(x: 0, y: -42), to: CGPoint(x: 0, y: 13),
                 color: UIColor.white.withAlphaComponent(0.72),
                 width: 2.0, in: c)
        let guardPath = UIBezierPath(
            roundedRect: CGRect(x: -24, y: 15, width: 48, height: 11),
            cornerRadius: 5
        )
        XYE.paint(guardPath, XYE.goldLight, XYE.gold, c: c, shadow: 0.18)
        let grip = UIBezierPath(
            roundedRect: CGRect(x: -7, y: 25, width: 14, height: 25),
            cornerRadius: 5
        )
        XYE.paint(grip, XYE.coral, XYE.coralDeep, c: c, shadow: 0.16)
        let pommel = UIBezierPath(
            ovalIn: CGRect(x: -10, y: 45, width: 20, height: 10)
        )
        XYE.paint(pommel, XYE.goldLight, XYE.gold, c: c, shadow: 0.12)
        c.restoreGState()
    }

    private static func drawSoccerBall(_ c: CGContext) {
        let ball = UIBezierPath(ovalIn: CGRect(x: 10, y: 10, width: 80, height: 80))
        XYE.paint(ball, UIColor.white, XYE.cloudBlue, c: c, shadow: 0.22)
        XYE.stroke(ball, color: XYE.ink.withAlphaComponent(0.75),
                   width: 1.8, in: c)
        let center = XYE.polygon(
            center: CGPoint(x: 50, y: 50),
            radius: 16,
            sides: 5,
            rotation: -.pi / 2
        )
        XYE.fill(center, color: XYE.ink, in: c)
        for angle in stride(from: 0.0, to: 360.0, by: 72.0) {
            let rad = (angle - 90) * .pi / 180
            let p1 = CGPoint(
                x: 50 + cos(CGFloat(rad)) * 20,
                y: 50 + sin(CGFloat(rad)) * 20
            )
            let p2 = CGPoint(
                x: 50 + cos(CGFloat(rad)) * 35,
                y: 50 + sin(CGFloat(rad)) * 35
            )
            XYE.line(p1, to: p2, color: XYE.ink, width: 2.1, in: c)
            let patch = XYE.polygon(
                center: p2,
                radius: 8,
                sides: 5,
                rotation: CGFloat(rad)
            )
            XYE.fill(patch, color: XYE.ink, in: c)
        }
        c.saveGState()
        ball.addClip()
        XYE.radialGlow(center: CGPoint(x: 34, y: 29), radius: 26,
                       color: UIColor.white, alpha: 0.42, in: c)
        c.restoreGState()
    }

    private static func drawLadybug(_ c: CGContext) {
        let leftLegs = UIBezierPath()
        leftLegs.move(to: CGPoint(x: 29, y: 35))
        leftLegs.addLine(to: CGPoint(x: 16, y: 25))
        leftLegs.move(to: CGPoint(x: 26, y: 49))
        leftLegs.addLine(to: CGPoint(x: 11, y: 49))
        leftLegs.move(to: CGPoint(x: 29, y: 64))
        leftLegs.addLine(to: CGPoint(x: 16, y: 75))
        XYE.stroke(leftLegs, color: XYE.inkDeep, width: 3.0, in: c)
        let rightLegs = UIBezierPath()
        rightLegs.move(to: CGPoint(x: 71, y: 35))
        rightLegs.addLine(to: CGPoint(x: 84, y: 25))
        rightLegs.move(to: CGPoint(x: 74, y: 49))
        rightLegs.addLine(to: CGPoint(x: 89, y: 49))
        rightLegs.move(to: CGPoint(x: 71, y: 64))
        rightLegs.addLine(to: CGPoint(x: 84, y: 75))
        XYE.stroke(rightLegs, color: XYE.inkDeep, width: 3.0, in: c)
        let head = UIBezierPath(
            ovalIn: CGRect(x: 31, y: 12, width: 38, height: 33)
        )
        XYE.paint(head, XYE.ink, XYE.inkDeep, c: c, shadow: 0.16)
        XYE.line(CGPoint(x: 40, y: 18), to: CGPoint(x: 31, y: 9),
                 color: XYE.inkDeep, width: 3.0, in: c)
        XYE.line(CGPoint(x: 60, y: 18), to: CGPoint(x: 69, y: 9),
                 color: XYE.inkDeep, width: 3.0, in: c)
        XYE.circle(x: 40, y: 25, diameter: 5, color: UIColor.white, in: c)
        XYE.circle(x: 55, y: 25, diameter: 5, color: UIColor.white, in: c)
        let shell = UIBezierPath(
            ovalIn: CGRect(x: 18, y: 30, width: 64, height: 58)
        )
        XYE.paint(shell, XYE.coralLight, XYE.coral, c: c, shadow: 0.20)
        XYE.stroke(shell, color: XYE.coralDeep, width: 1.5, in: c)
        XYE.line(CGPoint(x: 50, y: 31), to: CGPoint(x: 50, y: 87),
                 color: XYE.inkDeep, width: 2.7, in: c)
        for point in [
            CGPoint(x: 32, y: 44),
            CGPoint(x: 67, y: 44),
            CGPoint(x: 34, y: 65),
            CGPoint(x: 66, y: 65),
            CGPoint(x: 50, y: 56)
        ] {
            XYE.circle(x: point.x - 4, y: point.y - 4, diameter: 8,
                       color: XYE.inkDeep, in: c)
        }
    }

    private static func drawPoop(_ c: CGContext) {
        let base = UIBezierPath()
        base.move(to: CGPoint(x: 13, y: 83))
        base.addCurve(
            to: CGPoint(x: 37, y: 57),
            controlPoint1: CGPoint(x: 12, y: 70),
            controlPoint2: CGPoint(x: 24, y: 61)
        )
        base.addCurve(
            to: CGPoint(x: 63, y: 58),
            controlPoint1: CGPoint(x: 45, y: 50),
            controlPoint2: CGPoint(x: 57, y: 51)
        )
        base.addCurve(
            to: CGPoint(x: 89, y: 83),
            controlPoint1: CGPoint(x: 77, y: 65),
            controlPoint2: CGPoint(x: 88, y: 72)
        )
        base.addCurve(
            to: CGPoint(x: 13, y: 83),
            controlPoint1: CGPoint(x: 88, y: 93),
            controlPoint2: CGPoint(x: 16, y: 93)
        )
        XYE.paint(base, XYE.woodLight, XYE.wood, c: c, shadow: 0.22)

        let middle = UIBezierPath()
        middle.move(to: CGPoint(x: 23, y: 61))
        middle.addCurve(
            to: CGPoint(x: 42, y: 38),
            controlPoint1: CGPoint(x: 21, y: 50),
            controlPoint2: CGPoint(x: 31, y: 42)
        )
        middle.addCurve(
            to: CGPoint(x: 76, y: 61),
            controlPoint1: CGPoint(x: 56, y: 34),
            controlPoint2: CGPoint(x: 74, y: 47)
        )
        middle.addCurve(
            to: CGPoint(x: 23, y: 61),
            controlPoint1: CGPoint(x: 74, y: 70),
            controlPoint2: CGPoint(x: 27, y: 70)
        )
        XYE.paint(middle, XYE.woodLight, XYE.wood, c: c, shadow: 0.14)

        let top = UIBezierPath()
        top.move(to: CGPoint(x: 34, y: 40))
        top.addCurve(
            to: CGPoint(x: 50, y: 18),
            controlPoint1: CGPoint(x: 32, y: 28),
            controlPoint2: CGPoint(x: 40, y: 19)
        )
        top.addCurve(
            to: CGPoint(x: 68, y: 40),
            controlPoint1: CGPoint(x: 63, y: 16),
            controlPoint2: CGPoint(x: 70, y: 28)
        )
        top.addCurve(
            to: CGPoint(x: 34, y: 40),
            controlPoint1: CGPoint(x: 68, y: 48),
            controlPoint2: CGPoint(x: 35, y: 48)
        )
        XYE.paint(top, XYE.woodLight, XYE.wood, c: c, shadow: 0.13)

        XYE.circle(x: 37, y: 35, diameter: 5.5, color: XYE.ink, in: c)
        XYE.circle(x: 57, y: 35, diameter: 5.5, color: XYE.ink, in: c)
        XYE.strokeArc(
            center: CGPoint(x: 49, y: 39),
            radius: 9,
            start: 20,
            end: 160,
            color: XYE.ink,
            width: 2.6,
            in: c
        )
    }

    private static func drawMoon(_ c: CGContext) {
        c.saveGState()
        let moon = UIBezierPath()
        moon.move(to: CGPoint(x: 68, y: 12))
        moon.addCurve(
            to: CGPoint(x: 28, y: 78),
            controlPoint1: CGPoint(x: 46, y: 15),
            controlPoint2: CGPoint(x: 23, y: 46)
        )
        moon.addCurve(
            to: CGPoint(x: 75, y: 82),
            controlPoint1: CGPoint(x: 44, y: 90),
            controlPoint2: CGPoint(x: 64, y: 91)
        )
        moon.addCurve(
            to: CGPoint(x: 53, y: 63),
            controlPoint1: CGPoint(x: 65, y: 75),
            controlPoint2: CGPoint(x: 57, y: 69)
        )
        moon.addCurve(
            to: CGPoint(x: 68, y: 12),
            controlPoint1: CGPoint(x: 47, y: 43),
            controlPoint2: CGPoint(x: 55, y: 22)
        )
        moon.close()
        XYE.paint(moon, XYE.goldLight, XYE.gold, c: c, shadow: 0.22)
        XYE.stroke(moon, color: XYE.woodInk.withAlphaComponent(0.62),
                   width: 1.4, in: c)
        c.restoreGState()
        XYE.circle(x: 27, y: 24, diameter: 4.5, color: XYE.goldLight, in: c)
        let star = XYE.star(center: CGPoint(x: 76, y: 28),
                            outer: 9, inner: 3.6, points: 4)
        XYE.fill(star, color: XYE.goldLight, in: c)
    }

    private static func drawSun(_ c: CGContext) {
        for index in 0..<10 {
            let angle = CGFloat(index) * .pi / 5 - .pi / 2
            let inner = CGPoint(
                x: 50 + cos(angle) * 29,
                y: 50 + sin(angle) * 29
            )
            let outer = CGPoint(
                x: 50 + cos(angle) * (index.isMultiple(of: 2) ? 44 : 39),
                y: 50 + sin(angle) * (index.isMultiple(of: 2) ? 44 : 39)
            )
            XYE.line(inner, to: outer, color: XYE.gold,
                     width: index.isMultiple(of: 2) ? 6.0 : 4.2, in: c)
        }
        let core = UIBezierPath(ovalIn: CGRect(x: 22, y: 22, width: 56, height: 56))
        XYE.paint(core, XYE.goldLight, XYE.orange, c: c, shadow: 0.20)
        XYE.stroke(core, color: XYE.woodInk.withAlphaComponent(0.62),
                   width: 1.4, in: c)
    }

    private static func drawGift(_ c: CGContext) {
        let box = UIBezierPath(
            roundedRect: CGRect(x: 17, y: 43, width: 66, height: 44),
            cornerRadius: 6
        )
        XYE.paint(box, XYE.coralLight, XYE.coral, c: c, shadow: 0.21)
        XYE.stroke(box, color: XYE.coralDeep, width: 1.3, in: c)
        let lid = UIBezierPath(
            roundedRect: CGRect(x: 11, y: 32, width: 78, height: 17),
            cornerRadius: 6
        )
        XYE.paint(lid, XYE.coralLight, XYE.coral, c: c, shadow: 0.17)
        XYE.fill(
            UIBezierPath(rect: CGRect(x: 44, y: 32, width: 12, height: 55)),
            color: XYE.goldLight,
            in: c
        )
        let leftBow = UIBezierPath()
        leftBow.move(to: CGPoint(x: 49, y: 32))
        leftBow.addCurve(
            to: CGPoint(x: 24, y: 20),
            controlPoint1: CGPoint(x: 41, y: 12),
            controlPoint2: CGPoint(x: 25, y: 11)
        )
        leftBow.addCurve(
            to: CGPoint(x: 49, y: 32),
            controlPoint1: CGPoint(x: 23, y: 31),
            controlPoint2: CGPoint(x: 38, y: 36)
        )
        leftBow.close()
        let rightBow = UIBezierPath()
        rightBow.move(to: CGPoint(x: 51, y: 32))
        rightBow.addCurve(
            to: CGPoint(x: 76, y: 20),
            controlPoint1: CGPoint(x: 59, y: 12),
            controlPoint2: CGPoint(x: 75, y: 11)
        )
        rightBow.addCurve(
            to: CGPoint(x: 51, y: 32),
            controlPoint1: CGPoint(x: 77, y: 31),
            controlPoint2: CGPoint(x: 62, y: 36)
        )
        rightBow.close()
        XYE.paint(leftBow, XYE.goldLight, XYE.gold, c: c, shadow: 0.13)
        XYE.paint(rightBow, XYE.goldLight, XYE.gold, c: c, shadow: 0.13)
    }

    private static func drawThumb(_ c: CGContext, down: Bool) {
        c.saveGState()
        if down {
            c.translateBy(x: 50, y: 50)
            c.scaleBy(x: 1, y: -1)
            c.translateBy(x: -50, y: -50)
        }
        let wrist = UIBezierPath(
            roundedRect: CGRect(x: 19, y: 63, width: 25, height: 27),
            cornerRadius: 7
        )
        XYE.paint(wrist, XYE.indigoLight, XYE.indigo, c: c, shadow: 0.16)
        let thumb = UIBezierPath()
        thumb.move(to: CGPoint(x: 42, y: 63))
        thumb.addCurve(
            to: CGPoint(x: 45, y: 15),
            controlPoint1: CGPoint(x: 38, y: 49),
            controlPoint2: CGPoint(x: 38, y: 20)
        )
        thumb.addCurve(
            to: CGPoint(x: 61, y: 19),
            controlPoint1: CGPoint(x: 50, y: 8),
            controlPoint2: CGPoint(x: 59, y: 10)
        )
        thumb.addCurve(
            to: CGPoint(x: 58, y: 42),
            controlPoint1: CGPoint(x: 63, y: 29),
            controlPoint2: CGPoint(x: 61, y: 35)
        )
        thumb.addLine(to: CGPoint(x: 78, y: 42))
        thumb.addCurve(
            to: CGPoint(x: 84, y: 58),
            controlPoint1: CGPoint(x: 86, y: 42),
            controlPoint2: CGPoint(x: 88, y: 52)
        )
        thumb.addLine(to: CGPoint(x: 76, y: 81))
        thumb.addCurve(
            to: CGPoint(x: 59, y: 88),
            controlPoint1: CGPoint(x: 73, y: 89),
            controlPoint2: CGPoint(x: 66, y: 90)
        )
        thumb.addLine(to: CGPoint(x: 42, y: 83))
        thumb.close()
        XYE.paint(thumb, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        XYE.stroke(thumb, color: XYE.handInk.withAlphaComponent(0.62),
                   width: 1.3, in: c)
        for y in [54, 63, 72] {
            XYE.line(CGPoint(x: 60, y: CGFloat(y)),
                     to: CGPoint(x: 77, y: CGFloat(y - 2)),
                     color: XYE.handInk.withAlphaComponent(0.38),
                     width: 1.4, in: c)
        }
        c.restoreGState()
    }

    private static func drawHandshake(_ c: CGContext) {
        let leftArm = UIBezierPath()
        leftArm.move(to: CGPoint(x: 8, y: 60))
        leftArm.addLine(to: CGPoint(x: 35, y: 40))
        leftArm.addLine(to: CGPoint(x: 55, y: 55))
        leftArm.addLine(to: CGPoint(x: 45, y: 83))
        leftArm.addLine(to: CGPoint(x: 20, y: 76))
        leftArm.close()
        XYE.paint(leftArm, XYE.handTop, XYE.handBottom, c: c, shadow: 0.17)
        let rightArm = UIBezierPath()
        rightArm.move(to: CGPoint(x: 92, y: 60))
        rightArm.addLine(to: CGPoint(x: 65, y: 40))
        rightArm.addLine(to: CGPoint(x: 45, y: 55))
        rightArm.addLine(to: CGPoint(x: 55, y: 83))
        rightArm.addLine(to: CGPoint(x: 80, y: 76))
        rightArm.close()
        XYE.paint(rightArm, XYE.handLight, XYE.handTop, c: c, shadow: 0.17)
        let clasp = UIBezierPath(
            roundedRect: CGRect(x: 30, y: 42, width: 40, height: 36),
            cornerRadius: 15
        )
        XYE.paint(clasp, XYE.handTop, XYE.handBottom, c: c, shadow: 0.15)
        XYE.stroke(clasp, color: XYE.handInk.withAlphaComponent(0.56),
                   width: 1.3, in: c)
        XYE.line(CGPoint(x: 35, y: 56), to: CGPoint(x: 65, y: 56),
                 color: XYE.handInk.withAlphaComponent(0.42),
                 width: 1.7, in: c)
        XYE.line(CGPoint(x: 37, y: 65), to: CGPoint(x: 62, y: 65),
                 color: XYE.handInk.withAlphaComponent(0.36),
                 width: 1.7, in: c)
    }

    private static func drawVictoryHand(_ c: CGContext) {
        let palm = UIBezierPath()
        palm.move(to: CGPoint(x: 32, y: 89))
        palm.addLine(to: CGPoint(x: 30, y: 56))
        palm.addLine(to: CGPoint(x: 22, y: 21))
        palm.addCurve(
            to: CGPoint(x: 36, y: 17),
            controlPoint1: CGPoint(x: 24, y: 13),
            controlPoint2: CGPoint(x: 33, y: 12)
        )
        palm.addLine(to: CGPoint(x: 49, y: 53))
        palm.addLine(to: CGPoint(x: 58, y: 15))
        palm.addCurve(
            to: CGPoint(x: 72, y: 19),
            controlPoint1: CGPoint(x: 62, y: 10),
            controlPoint2: CGPoint(x: 70, y: 12)
        )
        palm.addLine(to: CGPoint(x: 63, y: 58))
        palm.addLine(to: CGPoint(x: 78, y: 45))
        palm.addCurve(
            to: CGPoint(x: 84, y: 53),
            controlPoint1: CGPoint(x: 84, y: 43),
            controlPoint2: CGPoint(x: 88, y: 48)
        )
        palm.addCurve(
            to: CGPoint(x: 69, y: 86),
            controlPoint1: CGPoint(x: 79, y: 65),
            controlPoint2: CGPoint(x: 76, y: 77)
        )
        palm.close()
        XYE.paint(palm, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        XYE.stroke(palm, color: XYE.handInk.withAlphaComponent(0.62),
                   width: 1.3, in: c)
        XYE.strokeArc(
            center: CGPoint(x: 50, y: 45),
            radius: 9,
            start: 20,
            end: 160,
            color: XYE.handInk.withAlphaComponent(0.36),
            width: 1.6,
            in: c
        )
    }

    private static func drawPrayingHands(_ c: CGContext) {
        let left = UIBezierPath()
        left.move(to: CGPoint(x: 50, y: 10))
        left.addCurve(
            to: CGPoint(x: 23, y: 67),
            controlPoint1: CGPoint(x: 36, y: 26),
            controlPoint2: CGPoint(x: 26, y: 51)
        )
        left.addCurve(
            to: CGPoint(x: 45, y: 87),
            controlPoint1: CGPoint(x: 19, y: 83),
            controlPoint2: CGPoint(x: 35, y: 91)
        )
        left.addLine(to: CGPoint(x: 52, y: 54))
        left.close()
        XYE.paint(left, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        let right = UIBezierPath()
        right.move(to: CGPoint(x: 50, y: 10))
        right.addCurve(
            to: CGPoint(x: 77, y: 67),
            controlPoint1: CGPoint(x: 64, y: 26),
            controlPoint2: CGPoint(x: 74, y: 51)
        )
        right.addCurve(
            to: CGPoint(x: 55, y: 87),
            controlPoint1: CGPoint(x: 81, y: 83),
            controlPoint2: CGPoint(x: 65, y: 91)
        )
        right.addLine(to: CGPoint(x: 48, y: 54))
        right.close()
        XYE.paint(right, XYE.handLight, XYE.handTop, c: c, shadow: 0.18)
        XYE.line(CGPoint(x: 50, y: 13), to: CGPoint(x: 50, y: 56),
                 color: XYE.handInk.withAlphaComponent(0.64),
                 width: 1.3, in: c)
    }

    private static func drawFist(_ c: CGContext, raised: Bool) {
        if raised {
            let wrist = UIBezierPath(
                roundedRect: CGRect(x: 32, y: 66, width: 36, height: 27),
                cornerRadius: 9
            )
            XYE.paint(wrist, XYE.indigoLight, XYE.indigo, c: c, shadow: 0.16)
        } else {
            let wrist = UIBezierPath(
                roundedRect: CGRect(x: 30, y: 65, width: 40, height: 28),
                cornerRadius: 9
            )
            XYE.paint(wrist, XYE.handTop, XYE.handBottom, c: c, shadow: 0.15)
        }
        let fist = UIBezierPath()
        fist.move(to: CGPoint(x: 23, y: 43))
        fist.addLine(to: CGPoint(x: 21, y: 28))
        fist.addCurve(
            to: CGPoint(x: 36, y: 26),
            controlPoint1: CGPoint(x: 24, y: 22),
            controlPoint2: CGPoint(x: 33, y: 21)
        )
        fist.addCurve(
            to: CGPoint(x: 50, y: 22),
            controlPoint1: CGPoint(x: 39, y: 19),
            controlPoint2: CGPoint(x: 47, y: 17)
        )
        fist.addCurve(
            to: CGPoint(x: 64, y: 26),
            controlPoint1: CGPoint(x: 54, y: 17),
            controlPoint2: CGPoint(x: 62, y: 19)
        )
        fist.addCurve(
            to: CGPoint(x: 79, y: 30),
            controlPoint1: CGPoint(x: 68, y: 22),
            controlPoint2: CGPoint(x: 78, y: 23)
        )
        fist.addLine(to: CGPoint(x: 78, y: 56))
        fist.addCurve(
            to: CGPoint(x: 67, y: 73),
            controlPoint1: CGPoint(x: 78, y: 65),
            controlPoint2: CGPoint(x: 73, y: 71)
        )
        fist.addLine(to: CGPoint(x: 35, y: 73))
        fist.addCurve(
            to: CGPoint(x: 23, y: 43),
            controlPoint1: CGPoint(x: 25, y: 68),
            controlPoint2: CGPoint(x: 22, y: 55)
        )
        fist.close()
        XYE.paint(fist, XYE.handTop, XYE.handBottom, c: c, shadow: 0.20)
        XYE.stroke(fist, color: XYE.handInk.withAlphaComponent(0.62),
                   width: 1.3, in: c)
        for x in stride(from: CGFloat(35), through: CGFloat(65), by: 10) {
            XYE.line(CGPoint(x: x, y: 29), to: CGPoint(x: x, y: 48),
                     color: XYE.handInk.withAlphaComponent(0.43),
                     width: 1.5, in: c)
        }
    }

    private static func drawNoGesture(_ c: CGContext) {
        let body = UIBezierPath()
        body.move(to: CGPoint(x: 34, y: 86))
        body.addLine(to: CGPoint(x: 38, y: 60))
        body.addLine(to: CGPoint(x: 62, y: 60))
        body.addLine(to: CGPoint(x: 66, y: 86))
        body.close()
        XYE.paint(body, XYE.indigoLight, XYE.indigo, c: c, shadow: 0.16)
        let head = UIBezierPath(ovalIn: CGRect(x: 32, y: 15, width: 36, height: 41))
        XYE.paint(head, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        XYE.line(CGPoint(x: 25, y: 66), to: CGPoint(x: 75, y: 92),
                 color: XYE.coral, width: 8.0, in: c)
        XYE.line(CGPoint(x: 75, y: 66), to: CGPoint(x: 25, y: 92),
                 color: XYE.coral, width: 8.0, in: c)
        XYE.line(CGPoint(x: 24, y: 64), to: CGPoint(x: 74, y: 90),
                 color: XYE.coralLight, width: 2.2, in: c)
    }

    private static func drawOkayHand(_ c: CGContext) {
        let ring = UIBezierPath(
            ovalIn: CGRect(x: 20, y: 20, width: 35, height: 35)
        )
        XYE.stroke(ring, color: XYE.handBottom, width: 11.0, in: c)
        XYE.stroke(ring, color: XYE.handTop, width: 6.8, in: c)
        let fingers = UIBezierPath()
        fingers.move(to: CGPoint(x: 49, y: 34))
        fingers.addLine(to: CGPoint(x: 69, y: 12))
        fingers.move(to: CGPoint(x: 57, y: 42))
        fingers.addLine(to: CGPoint(x: 81, y: 22))
        fingers.move(to: CGPoint(x: 64, y: 51))
        fingers.addLine(to: CGPoint(x: 88, y: 38))
        XYE.stroke(fingers, color: XYE.handBottom, width: 11.0, in: c)
        XYE.stroke(fingers, color: XYE.handTop, width: 6.8, in: c)
        let palm = UIBezierPath()
        palm.move(to: CGPoint(x: 45, y: 41))
        palm.addCurve(
            to: CGPoint(x: 66, y: 83),
            controlPoint1: CGPoint(x: 55, y: 47),
            controlPoint2: CGPoint(x: 65, y: 61)
        )
        palm.addLine(to: CGPoint(x: 46, y: 89))
        palm.addCurve(
            to: CGPoint(x: 31, y: 54),
            controlPoint1: CGPoint(x: 39, y: 76),
            controlPoint2: CGPoint(x: 35, y: 65)
        )
        palm.close()
        XYE.paint(palm, XYE.handTop, XYE.handBottom, c: c, shadow: 0.15)
    }

    private static func drawCouple(_ c: CGContext) {
        let leftBody = UIBezierPath(
            roundedRect: CGRect(x: 11, y: 62, width: 39, height: 29),
            cornerRadius: 13
        )
        let rightBody = UIBezierPath(
            roundedRect: CGRect(x: 50, y: 62, width: 39, height: 29),
            cornerRadius: 13
        )
        XYE.paint(leftBody, XYE.skyLight, XYE.sky, c: c, shadow: 0.15)
        XYE.paint(rightBody, XYE.coralLight, XYE.coral, c: c, shadow: 0.15)
        let leftHead = UIBezierPath(ovalIn: CGRect(x: 17, y: 21, width: 34, height: 43))
        let rightHead = UIBezierPath(ovalIn: CGRect(x: 49, y: 21, width: 34, height: 43))
        XYE.paint(leftHead, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        XYE.paint(rightHead, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        XYE.strokeArc(center: CGPoint(x: 34, y: 44), radius: 6,
                      start: 205, end: 335, color: XYE.ink, width: 2.5, in: c)
        XYE.strokeArc(center: CGPoint(x: 66, y: 44), radius: 6,
                      start: 205, end: 335, color: XYE.ink, width: 2.5, in: c)
        let heart = XYE.heart(center: CGPoint(x: 50, y: 14), size: 22)
        XYE.paint(heart, XYE.coralLight, XYE.coral, c: c, shadow: 0.12)
    }

    private static func drawDancer(_ c: CGContext) {
        c.saveGState()
        c.translateBy(x: 50, y: 50)
        c.rotate(by: -0.12)
        c.translateBy(x: -50, y: -50)
        let leftLeg = UIBezierPath()
        leftLeg.move(to: CGPoint(x: 42, y: 58))
        leftLeg.addLine(to: CGPoint(x: 26, y: 87))
        leftLeg.addLine(to: CGPoint(x: 36, y: 92))
        leftLeg.addLine(to: CGPoint(x: 53, y: 62))
        leftLeg.close()
        let rightLeg = UIBezierPath()
        rightLeg.move(to: CGPoint(x: 55, y: 58))
        rightLeg.addLine(to: CGPoint(x: 73, y: 84))
        rightLeg.addLine(to: CGPoint(x: 82, y: 77))
        rightLeg.addLine(to: CGPoint(x: 66, y: 52))
        rightLeg.close()
        XYE.paint(leftLeg, XYE.indigoLight, XYE.indigo, c: c, shadow: 0.14)
        XYE.paint(rightLeg, XYE.indigoLight, XYE.indigo, c: c, shadow: 0.14)
        let torso = UIBezierPath()
        torso.move(to: CGPoint(x: 40, y: 45))
        torso.addLine(to: CGPoint(x: 63, y: 49))
        torso.addLine(to: CGPoint(x: 57, y: 71))
        torso.addLine(to: CGPoint(x: 35, y: 64))
        torso.close()
        XYE.paint(torso, XYE.coralLight, XYE.coral, c: c, shadow: 0.18)
        let arms = UIBezierPath()
        arms.move(to: CGPoint(x: 41, y: 47))
        arms.addLine(to: CGPoint(x: 16, y: 33))
        arms.move(to: CGPoint(x: 61, y: 49))
        arms.addLine(to: CGPoint(x: 84, y: 24))
        XYE.stroke(arms, color: XYE.handBottom, width: 11, in: c)
        XYE.stroke(arms, color: XYE.handTop, width: 7, in: c)
        let head = UIBezierPath(ovalIn: CGRect(x: 37, y: 13, width: 29, height: 34))
        XYE.paint(head, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        XYE.line(CGPoint(x: 41, y: 16), to: CGPoint(x: 62, y: 20),
                 color: XYE.ink, width: 7, in: c)
        c.restoreGState()
    }

    private static func drawSpiral(_ c: CGContext) {
        let path = UIBezierPath()
        var first = true
        for index in 0...52 {
            let progress = CGFloat(index) / 52
            let angle = progress * .pi * 5.4
            let radius = 4 + progress * 36
            let point = CGPoint(
                x: 50 + cos(angle) * radius,
                y: 50 + sin(angle) * radius
            )
            if first {
                path.move(to: point)
                first = false
            } else {
                path.addLine(to: point)
            }
        }
        XYE.stroke(path, color: XYE.indigo.withAlphaComponent(0.40),
                   width: 10.0, in: c)
        XYE.stroke(path, color: XYE.sky, width: 6.0, in: c)
        XYE.circle(x: 45, y: 45, diameter: 10,
                   color: UIColor.white.withAlphaComponent(0.76), in: c)
    }

    private static func drawBowingPerson(_ c: CGContext) {
        let body = UIBezierPath()
        body.move(to: CGPoint(x: 32, y: 88))
        body.addCurve(
            to: CGPoint(x: 39, y: 59),
            controlPoint1: CGPoint(x: 30, y: 77),
            controlPoint2: CGPoint(x: 33, y: 67)
        )
        body.addCurve(
            to: CGPoint(x: 67, y: 63),
            controlPoint1: CGPoint(x: 48, y: 54),
            controlPoint2: CGPoint(x: 59, y: 54)
        )
        body.addLine(to: CGPoint(x: 72, y: 88))
        body.close()
        XYE.paint(body, XYE.indigoLight, XYE.indigo, c: c, shadow: 0.18)
        let head = UIBezierPath(ovalIn: CGRect(x: 44, y: 31, width: 35, height: 34))
        XYE.paint(head, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        XYE.line(CGPoint(x: 45, y: 39), to: CGPoint(x: 74, y: 38),
                 color: XYE.ink, width: 7, in: c)
        let arms = UIBezierPath()
        arms.move(to: CGPoint(x: 41, y: 58))
        arms.addLine(to: CGPoint(x: 20, y: 77))
        XYE.stroke(arms, color: XYE.handBottom, width: 10, in: c)
        XYE.stroke(arms, color: XYE.handTop, width: 6.5, in: c)
        XYE.line(CGPoint(x: 13, y: 83), to: CGPoint(x: 30, y: 83),
                 color: XYE.indigo, width: 5, in: c)
    }

    private static func drawRefreshArrows(_ c: CGContext) {
        XYE.strokeArc(center: CGPoint(x: 50, y: 50), radius: 28,
                      start: 210, end: 335, color: XYE.sky, width: 8, in: c)
        XYE.strokeArc(center: CGPoint(x: 50, y: 50), radius: 28,
                      start: 30, end: 155, color: XYE.sky, width: 8, in: c)
        let topArrow = XYE.polygon(
            center: CGPoint(x: 73, y: 33),
            radius: 11,
            sides: 3,
            rotation: 0.30
        )
        let bottomArrow = XYE.polygon(
            center: CGPoint(x: 27, y: 67),
            radius: 11,
            sides: 3,
            rotation: .pi + 0.30
        )
        XYE.fill(topArrow, color: XYE.sky, in: c)
        XYE.fill(bottomArrow, color: XYE.sky, in: c)
    }

    private static func drawRunner(_ c: CGContext) {
        XYE.line(CGPoint(x: 8, y: 34), to: CGPoint(x: 28, y: 34),
                 color: XYE.sky.withAlphaComponent(0.56), width: 3, in: c)
        XYE.line(CGPoint(x: 5, y: 48), to: CGPoint(x: 22, y: 48),
                 color: XYE.sky.withAlphaComponent(0.45), width: 3, in: c)
        let limbs = UIBezierPath()
        limbs.move(to: CGPoint(x: 55, y: 47))
        limbs.addLine(to: CGPoint(x: 27, y: 28))
        limbs.move(to: CGPoint(x: 56, y: 48))
        limbs.addLine(to: CGPoint(x: 86, y: 40))
        limbs.move(to: CGPoint(x: 46, y: 65))
        limbs.addLine(to: CGPoint(x: 19, y: 81))
        limbs.move(to: CGPoint(x: 51, y: 68))
        limbs.addLine(to: CGPoint(x: 76, y: 90))
        XYE.stroke(limbs, color: XYE.indigo, width: 11, in: c)
        XYE.stroke(limbs, color: XYE.indigoLight, width: 7, in: c)
        let torso = UIBezierPath()
        torso.move(to: CGPoint(x: 43, y: 40))
        torso.addLine(to: CGPoint(x: 62, y: 46))
        torso.addLine(to: CGPoint(x: 53, y: 72))
        torso.addLine(to: CGPoint(x: 37, y: 63))
        torso.close()
        XYE.paint(torso, XYE.coralLight, XYE.coral, c: c, shadow: 0.18)
        let head = UIBezierPath(ovalIn: CGRect(x: 45, y: 10, width: 30, height: 34))
        XYE.paint(head, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        XYE.line(CGPoint(x: 51, y: 14), to: CGPoint(x: 72, y: 18),
                 color: XYE.ink, width: 7, in: c)
    }

    private static func drawRiceBall(_ c: CGContext) {
        let rice = UIBezierPath()
        rice.move(to: CGPoint(x: 50, y: 12))
        rice.addCurve(
            to: CGPoint(x: 88, y: 78),
            controlPoint1: CGPoint(x: 59, y: 26),
            controlPoint2: CGPoint(x: 76, y: 57)
        )
        rice.addCurve(
            to: CGPoint(x: 12, y: 78),
            controlPoint1: CGPoint(x: 85, y: 93),
            controlPoint2: CGPoint(x: 17, y: 94)
        )
        rice.addCurve(
            to: CGPoint(x: 50, y: 12),
            controlPoint1: CGPoint(x: 25, y: 55),
            controlPoint2: CGPoint(x: 41, y: 25)
        )
        rice.close()
        XYE.paint(rice, UIColor.white, XYE.cream, c: c, shadow: 0.21)
        XYE.stroke(rice, color: XYE.woodInk.withAlphaComponent(0.44),
                   width: 1.3, in: c)
        let seaweed = UIBezierPath(
            roundedRect: CGRect(x: 35, y: 59, width: 30, height: 29),
            cornerRadius: 5
        )
        XYE.paint(seaweed, XYE.green, XYE.greenDeep, c: c, shadow: 0.13)
        XYE.circle(x: 40, y: 33, diameter: 3.5,
                   color: XYE.cloudBlue.withAlphaComponent(0.66), in: c)
        XYE.circle(x: 61, y: 29, diameter: 3.2,
                   color: XYE.cloudBlue.withAlphaComponent(0.66), in: c)
    }

    private static func drawYinYang(_ c: CGContext) {
        let outer = UIBezierPath(ovalIn: CGRect(x: 11, y: 11, width: 78, height: 78))
        XYE.paint(outer, XYE.ink, XYE.inkDeep, c: c, shadow: 0.22)
        c.saveGState()
        outer.addClip()
        let lightHalf = UIBezierPath()
        lightHalf.move(to: CGPoint(x: 50, y: 11))
        lightHalf.addCurve(
            to: CGPoint(x: 50, y: 89),
            controlPoint1: CGPoint(x: 82, y: 27),
            controlPoint2: CGPoint(x: 82, y: 73)
        )
        lightHalf.addCurve(
            to: CGPoint(x: 50, y: 50),
            controlPoint1: CGPoint(x: 28, y: 76),
            controlPoint2: CGPoint(x: 28, y: 58)
        )
        lightHalf.addCurve(
            to: CGPoint(x: 50, y: 11),
            controlPoint1: CGPoint(x: 72, y: 42),
            controlPoint2: CGPoint(x: 72, y: 22)
        )
        lightHalf.close()
        XYE.fill(lightHalf, color: XYE.cream, in: c)
        XYE.circle(x: 44, y: 34, diameter: 12, color: XYE.cream, in: c)
        XYE.circle(x: 44, y: 66, diameter: 12, color: XYE.ink, in: c)
        c.restoreGState()
        XYE.stroke(outer, color: XYE.cream, width: 3.0, in: c)
    }

    private static func drawEyes(_ c: CGContext) {
        let left = UIBezierPath(
            roundedRect: CGRect(x: 8, y: 27, width: 38, height: 44),
            cornerRadius: 19
        )
        let right = UIBezierPath(
            roundedRect: CGRect(x: 54, y: 27, width: 38, height: 44),
            cornerRadius: 19
        )
        XYE.paint(left, UIColor.white, XYE.cream, c: c, shadow: 0.18)
        XYE.paint(right, UIColor.white, XYE.cream, c: c, shadow: 0.18)
        XYE.fill(
            UIBezierPath(ovalIn: CGRect(x: 20, y: 36, width: 20, height: 27)),
            color: XYE.ink,
            in: c
        )
        XYE.fill(
            UIBezierPath(ovalIn: CGRect(x: 60, y: 36, width: 20, height: 27)),
            color: XYE.ink,
            in: c
        )
        XYE.circle(x: 23, y: 39, diameter: 6,
                   color: UIColor.white.withAlphaComponent(0.86), in: c)
        XYE.circle(x: 63, y: 39, diameter: 6,
                   color: UIColor.white.withAlphaComponent(0.86), in: c)
    }

    private static func drawSleepingPerson(_ c: CGContext) {
        let bed = UIBezierPath(
            roundedRect: CGRect(x: 8, y: 63, width: 84, height: 20),
            cornerRadius: 7
        )
        XYE.paint(bed, XYE.indigoLight, XYE.indigo, c: c, shadow: 0.18)
        let pillow = UIBezierPath(
            roundedRect: CGRect(x: 13, y: 43, width: 32, height: 25),
            cornerRadius: 11
        )
        XYE.paint(pillow, UIColor.white, XYE.cream, c: c, shadow: 0.13)
        let head = UIBezierPath(ovalIn: CGRect(x: 21, y: 28, width: 31, height: 31))
        XYE.paint(head, XYE.handTop, XYE.handBottom, c: c, shadow: 0.16)
        let blanket = UIBezierPath()
        blanket.move(to: CGPoint(x: 44, y: 47))
        blanket.addCurve(
            to: CGPoint(x: 90, y: 67),
            controlPoint1: CGPoint(x: 58, y: 43),
            controlPoint2: CGPoint(x: 76, y: 50)
        )
        blanket.addLine(to: CGPoint(x: 90, y: 79))
        blanket.addLine(to: CGPoint(x: 40, y: 79))
        blanket.close()
        XYE.paint(blanket, XYE.skyLight, XYE.sky, c: c, shadow: 0.14)
        drawZ(at: CGPoint(x: 68, y: 18), size: 11, in: c)
        drawZ(at: CGPoint(x: 80, y: 12), size: 7, in: c)
    }

    private static func drawHundred(_ c: CGContext) {
        let underline = UIBezierPath()
        underline.move(to: CGPoint(x: 16, y: 78))
        underline.addLine(to: CGPoint(x: 84, y: 78))
        XYE.stroke(underline, color: XYE.coral, width: 8, in: c)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.monospacedDigitSystemFont(ofSize: 38, weight: .heavy),
            .foregroundColor: XYE.coralDeep
        ]
        let text = "100" as NSString
        let size = text.size(withAttributes: attributes)
        c.saveGState()
        c.translateBy(x: 50 - size.width / 2, y: 39 - size.height / 2)
        c.scaleBy(x: 1.15, y: 1.2)
        text.draw(at: .zero, withAttributes: attributes)
        c.restoreGState()
        underline.apply(CGAffineTransform(rotationAngle: -0.10))
        XYE.line(CGPoint(x: 18, y: 78), to: CGPoint(x: 83, y: 69),
                 color: XYE.coral, width: 6, in: c)
    }

    private static func drawPartyPopper(_ c: CGContext) {
        let cone = UIBezierPath()
        cone.move(to: CGPoint(x: 10, y: 82))
        cone.addLine(to: CGPoint(x: 35, y: 40))
        cone.addLine(to: CGPoint(x: 63, y: 67))
        cone.close()
        XYE.paint(cone, XYE.goldLight, XYE.gold, c: c, shadow: 0.18)
        XYE.stroke(cone, color: XYE.woodInk.withAlphaComponent(0.55),
                   width: 1.3, in: c)
        let confetti: [(CGPoint, UIColor, CGFloat)] = [
            (CGPoint(x: 46, y: 27), XYE.coral, -0.4),
            (CGPoint(x: 67, y: 23), XYE.sky, 0.5),
            (CGPoint(x: 80, y: 38), XYE.pink, 0.2),
            (CGPoint(x: 61, y: 42), XYE.green, -0.2),
            (CGPoint(x: 86, y: 58), XYE.gold, 0.6),
            (CGPoint(x: 46, y: 13), XYE.indigo, 0.2)
        ]
        for item in confetti {
            c.saveGState()
            c.translateBy(x: item.0.x, y: item.0.y)
            c.rotate(by: item.2)
            XYE.fill(
                UIBezierPath(roundedRect: CGRect(x: -5, y: -2.5, width: 10, height: 5),
                             cornerRadius: 2),
                color: item.1,
                in: c
            )
            c.restoreGState()
        }
        let ribbon = UIBezierPath()
        ribbon.move(to: CGPoint(x: 35, y: 41))
        ribbon.addCurve(
            to: CGPoint(x: 69, y: 10),
            controlPoint1: CGPoint(x: 47, y: 36),
            controlPoint2: CGPoint(x: 56, y: 15)
        )
        XYE.stroke(ribbon, color: XYE.coral, width: 3.0, in: c)
    }

    private static func drawFireworks(_ c: CGContext) {
        let center = CGPoint(x: 50, y: 50)
        for index in 0..<14 {
            let angle = CGFloat(index) * .pi * 2 / 14
            let inner = CGPoint(
                x: center.x + cos(angle) * 12,
                y: center.y + sin(angle) * 12
            )
            let outer = CGPoint(
                x: center.x + cos(angle) * (index.isMultiple(of: 2) ? 41 : 32),
                y: center.y + sin(angle) * (index.isMultiple(of: 2) ? 41 : 32)
            )
            let color = index.isMultiple(of: 3)
                ? XYE.gold : (index.isMultiple(of: 2) ? XYE.coral : XYE.sky)
            XYE.line(inner, to: outer, color: color, width: 4.2, in: c)
            XYE.circle(x: outer.x - 2.5, y: outer.y - 2.5, diameter: 5,
                       color: color, in: c)
        }
        let core = XYE.star(center: center, outer: 14, inner: 6, points: 6)
        XYE.paint(core, XYE.goldLight, XYE.orange, c: c, shadow: 0.14)
    }

    private static func drawHeartHands(_ c: CGContext) {
        let left = UIBezierPath()
        left.move(to: CGPoint(x: 11, y: 49))
        left.addCurve(
            to: CGPoint(x: 39, y: 78),
            controlPoint1: CGPoint(x: 21, y: 40),
            controlPoint2: CGPoint(x: 37, y: 61)
        )
        left.addCurve(
            to: CGPoint(x: 24, y: 91),
            controlPoint1: CGPoint(x: 41, y: 88),
            controlPoint2: CGPoint(x: 31, y: 95)
        )
        left.addCurve(
            to: CGPoint(x: 8, y: 59),
            controlPoint1: CGPoint(x: 14, y: 85),
            controlPoint2: CGPoint(x: 6, y: 73)
        )
        left.close()
        let right = UIBezierPath()
        right.move(to: CGPoint(x: 89, y: 49))
        right.addCurve(
            to: CGPoint(x: 61, y: 78),
            controlPoint1: CGPoint(x: 79, y: 40),
            controlPoint2: CGPoint(x: 63, y: 61)
        )
        right.addCurve(
            to: CGPoint(x: 76, y: 91),
            controlPoint1: CGPoint(x: 59, y: 88),
            controlPoint2: CGPoint(x: 69, y: 95)
        )
        right.addCurve(
            to: CGPoint(x: 92, y: 59),
            controlPoint1: CGPoint(x: 86, y: 85),
            controlPoint2: CGPoint(x: 94, y: 73)
        )
        right.close()
        XYE.paint(left, XYE.handTop, XYE.handBottom, c: c, shadow: 0.18)
        XYE.paint(right, XYE.handLight, XYE.handTop, c: c, shadow: 0.18)
        let heart = XYE.heart(center: CGPoint(x: 50, y: 34), size: 29)
        XYE.paint(heart, XYE.coralLight, XYE.coral, c: c, shadow: 0.16)
    }

    private static func drawGhost(_ c: CGContext) {
        let ghost = UIBezierPath()
        ghost.move(to: CGPoint(x: 22, y: 88))
        ghost.addLine(to: CGPoint(x: 20, y: 45))
        ghost.addCurve(
            to: CGPoint(x: 50, y: 10),
            controlPoint1: CGPoint(x: 20, y: 24),
            controlPoint2: CGPoint(x: 33, y: 10)
        )
        ghost.addCurve(
            to: CGPoint(x: 80, y: 45),
            controlPoint1: CGPoint(x: 67, y: 10),
            controlPoint2: CGPoint(x: 80, y: 24)
        )
        ghost.addLine(to: CGPoint(x: 78, y: 88))
        ghost.addLine(to: CGPoint(x: 64, y: 79))
        ghost.addLine(to: CGPoint(x: 50, y: 89))
        ghost.addLine(to: CGPoint(x: 36, y: 79))
        ghost.close()
        XYE.paint(ghost, UIColor.white, XYE.cloudBlue, c: c, shadow: 0.20)
        XYE.stroke(ghost, color: XYE.indigo.withAlphaComponent(0.35),
                   width: 1.3, in: c)
        XYE.fill(
            UIBezierPath(ovalIn: CGRect(x: 31, y: 39, width: 11, height: 16)),
            color: XYE.inkDeep,
            in: c
        )
        XYE.fill(
            UIBezierPath(ovalIn: CGRect(x: 58, y: 39, width: 11, height: 16)),
            color: XYE.inkDeep,
            in: c
        )
        XYE.strokeArc(center: CGPoint(x: 50, y: 62), radius: 9,
                      start: 20, end: 160, color: XYE.inkDeep,
                      width: 3.0, in: c)
    }

    private static func drawLemon(_ c: CGContext) {
        let lemon = UIBezierPath()
        lemon.move(to: CGPoint(x: 12, y: 55))
        lemon.addCurve(
            to: CGPoint(x: 39, y: 18),
            controlPoint1: CGPoint(x: 21, y: 44),
            controlPoint2: CGPoint(x: 29, y: 25)
        )
        lemon.addCurve(
            to: CGPoint(x: 84, y: 36),
            controlPoint1: CGPoint(x: 58, y: 10),
            controlPoint2: CGPoint(x: 77, y: 19)
        )
        lemon.addCurve(
            to: CGPoint(x: 62, y: 79),
            controlPoint1: CGPoint(x: 92, y: 56),
            controlPoint2: CGPoint(x: 80, y: 72)
        )
        lemon.addCurve(
            to: CGPoint(x: 12, y: 55),
            controlPoint1: CGPoint(x: 39, y: 88),
            controlPoint2: CGPoint(x: 19, y: 76)
        )
        lemon.close()
        XYE.paint(lemon, XYE.lemonLight, XYE.lemon, c: c, shadow: 0.22)
        XYE.stroke(lemon, color: XYE.gold.withAlphaComponent(0.80),
                   width: 1.4, in: c)
        XYE.line(CGPoint(x: 28, y: 32), to: CGPoint(x: 47, y: 22),
                 color: UIColor.white.withAlphaComponent(0.48),
                 width: 3.0, in: c)
        let leaf = UIBezierPath()
        leaf.move(to: CGPoint(x: 70, y: 25))
        leaf.addCurve(
            to: CGPoint(x: 90, y: 13),
            controlPoint1: CGPoint(x: 72, y: 13),
            controlPoint2: CGPoint(x: 82, y: 10)
        )
        leaf.addCurve(
            to: CGPoint(x: 70, y: 25),
            controlPoint1: CGPoint(x: 86, y: 24),
            controlPoint2: CGPoint(x: 78, y: 28)
        )
        XYE.fill(leaf, color: XYE.green, in: c)
    }

    private static func drawGreens(_ c: CGContext) {
        let leaf = UIBezierPath()
        leaf.move(to: CGPoint(x: 50, y: 90))
        leaf.addCurve(
            to: CGPoint(x: 17, y: 49),
            controlPoint1: CGPoint(x: 38, y: 77),
            controlPoint2: CGPoint(x: 22, y: 67)
        )
        leaf.addCurve(
            to: CGPoint(x: 39, y: 13),
            controlPoint1: CGPoint(x: 13, y: 29),
            controlPoint2: CGPoint(x: 26, y: 19)
        )
        leaf.addCurve(
            to: CGPoint(x: 57, y: 39),
            controlPoint1: CGPoint(x: 47, y: 22),
            controlPoint2: CGPoint(x: 52, y: 31)
        )
        leaf.addCurve(
            to: CGPoint(x: 79, y: 20),
            controlPoint1: CGPoint(x: 61, y: 29),
            controlPoint2: CGPoint(x: 68, y: 23)
        )
        leaf.addCurve(
            to: CGPoint(x: 85, y: 58),
            controlPoint1: CGPoint(x: 91, y: 31),
            controlPoint2: CGPoint(x: 92, y: 47)
        )
        leaf.addCurve(
            to: CGPoint(x: 50, y: 90),
            controlPoint1: CGPoint(x: 78, y: 74),
            controlPoint2: CGPoint(x: 65, y: 84)
        )
        leaf.close()
        XYE.paint(leaf, XYE.greenLight, XYE.green, c: c, shadow: 0.21)
        XYE.stroke(leaf, color: XYE.greenDeep.withAlphaComponent(0.70),
                   width: 1.3, in: c)
        XYE.line(CGPoint(x: 51, y: 86), to: CGPoint(x: 41, y: 30),
                 color: XYE.cream.withAlphaComponent(0.76),
                 width: 3.0, in: c)
        XYE.line(CGPoint(x: 47, y: 62), to: CGPoint(x: 27, y: 49),
                 color: XYE.cream.withAlphaComponent(0.62),
                 width: 1.8, in: c)
        XYE.line(CGPoint(x: 49, y: 53), to: CGPoint(x: 68, y: 44),
                 color: XYE.cream.withAlphaComponent(0.62),
                 width: 1.8, in: c)
    }

    private static func drawDog(_ c: CGContext) {
        let leftEar = UIBezierPath()
        leftEar.move(to: CGPoint(x: 22, y: 36))
        leftEar.addCurve(
            to: CGPoint(x: 12, y: 12),
            controlPoint1: CGPoint(x: 12, y: 29),
            controlPoint2: CGPoint(x: 9, y: 18)
        )
        leftEar.addCurve(
            to: CGPoint(x: 37, y: 25),
            controlPoint1: CGPoint(x: 20, y: 8),
            controlPoint2: CGPoint(x: 31, y: 15)
        )
        leftEar.close()
        let rightEar = UIBezierPath()
        rightEar.move(to: CGPoint(x: 78, y: 36))
        rightEar.addCurve(
            to: CGPoint(x: 88, y: 12),
            controlPoint1: CGPoint(x: 88, y: 29),
            controlPoint2: CGPoint(x: 91, y: 18)
        )
        rightEar.addCurve(
            to: CGPoint(x: 63, y: 25),
            controlPoint1: CGPoint(x: 80, y: 8),
            controlPoint2: CGPoint(x: 69, y: 15)
        )
        rightEar.close()
        XYE.paint(leftEar, XYE.woodLight, XYE.wood, c: c, shadow: 0.16)
        XYE.paint(rightEar, XYE.woodLight, XYE.wood, c: c, shadow: 0.16)
        let head = XYE.facePath()
        XYE.paint(head, XYE.cream, XYE.goldLight, c: c, shadow: 0.20)
        XYE.stroke(head, color: XYE.woodInk.withAlphaComponent(0.58),
                   width: 1.3, in: c)
        XYE.fill(
            UIBezierPath(ovalIn: CGRect(x: 24, y: 42, width: 9, height: 11)),
            color: XYE.ink,
            in: c
        )
        XYE.fill(
            UIBezierPath(ovalIn: CGRect(x: 67, y: 42, width: 9, height: 11)),
            color: XYE.ink,
            in: c
        )
        let muzzle = UIBezierPath(
            ovalIn: CGRect(x: 34, y: 54, width: 32, height: 26)
        )
        XYE.fill(muzzle, color: UIColor.white.withAlphaComponent(0.88), in: c)
        let nose = UIBezierPath(
            ovalIn: CGRect(x: 43, y: 57, width: 14, height: 10)
        )
        XYE.fill(nose, color: XYE.inkDeep, in: c)
        XYE.strokeArc(center: CGPoint(x: 50, y: 64), radius: 8,
                      start: 20, end: 160, color: XYE.woodInk,
                      width: 2.2, in: c)
        let tongue = UIBezierPath(
            roundedRect: CGRect(x: 45, y: 71, width: 10, height: 14),
            cornerRadius: 5
        )
        XYE.paint(tongue, XYE.pinkLight, XYE.pink, c: c, shadow: 0.08)
    }

    // MARK: - Original fallback

    private static func drawOriginalFallback(
        _ glyph: String,
        in c: CGContext
    ) {
        var value: UInt64 = 1469598103934665603
        for scalar in glyph.unicodeScalars {
            value ^= UInt64(scalar.value)
            value = value &* 1099511628211
        }
        let coins: [UIColor] = [
            XYE.coral, XYE.gold, XYE.green, XYE.sky, XYE.indigo, XYE.pink
        ]
        let first = coins[Int(value % UInt64(coins.count))]
        let second = coins[Int((value >> 8) % UInt64(coins.count))]
        let badge = XYE.polygon(
            center: CGPoint(x: 50, y: 50),
            radius: 36,
            sides: 6,
            rotation: -.pi / 2
        )
        XYE.paint(badge, first, second, c: c, shadow: 0.18)
        let cut = XYE.polygon(
            center: CGPoint(x: 50, y: 50),
            radius: 16,
            sides: 4,
            rotation: .pi / 4
        )
        XYE.fill(cut, color: UIColor.white.withAlphaComponent(0.72), in: c)
    }
}

// MARK: - Vector primitives and palette

private enum XYE {
    static let ink = rgb(0x332426)
    static let inkDeep = rgb(0x1E171C)

    static let faceTop = rgb(0xFFE391)
    static let faceBottom = rgb(0xFFB454)
    static let faceInk = rgb(0xA85B2A)
    static let blush = rgb(0xFF6270)

    static let iceTop = rgb(0xD9F4FF)
    static let iceBottom = rgb(0x8EC9FF)
    static let iceInk = rgb(0x4D84B8)
    static let cyan = rgb(0x43B8ED)

    static let handTop = rgb(0xFFDAA4)
    static let handLight = rgb(0xFFE9BF)
    static let handBottom = rgb(0xEC9D57)
    static let handInk = rgb(0x9A5931)

    static let coralLight = rgb(0xFF8580)
    static let coral = rgb(0xF25564)
    static let coralDeep = rgb(0xB83048)
    static let pinkLight = rgb(0xFFA8C7)
    static let pink = rgb(0xEF6F9E)
    static let pinkInk = rgb(0x9F3E67)

    static let goldLight = rgb(0xFFE77B)
    static let gold = rgb(0xF4B83F)
    static let lemonLight = rgb(0xFFF077)
    static let lemon = rgb(0xF0C832)
    static let orangeLight = rgb(0xFFB859)
    static let orange = rgb(0xE8752F)

    static let greenLight = rgb(0x8BD783)
    static let green = rgb(0x45AE68)
    static let greenDeep = rgb(0x28794F)

    static let skyLight = rgb(0x91D7FF)
    static let sky = rgb(0x469CEF)
    static let cloudBlue = rgb(0xCBDCEC)
    static let indigoLight = rgb(0x8898F2)
    static let indigo = rgb(0x5368CC)

    static let woodLight = rgb(0xD99A63)
    static let wood = rgb(0xA8603B)
    static let woodInk = rgb(0x693A2C)
    static let boneLight = rgb(0xFFF4DA)
    static let bone = rgb(0xDDC9A5)
    static let boneInk = rgb(0x806F60)

    static let metalLight = rgb(0xF3F7FA)
    static let metal = rgb(0xAAB8C4)
    static let metalInk = rgb(0x5A6976)
    static let cream = rgb(0xFFE7BE)
    static let mouthDeep = rgb(0x351C25)
    static let mouthRed = rgb(0x922D44)

    static func rgb(_ hex: UInt32, alpha: CGFloat = 1) -> UIColor {
        UIColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    /// A faceted lacquer shield is the shared first-page silhouette. It is
    /// intentionally not a circle: a raised crown, planed cheekbones and a
    /// tapered jaw give the set its own bone structure.
    static func facePath() -> UIBezierPath {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 50, y: 5))
        path.addCurve(
            to: CGPoint(x: 82, y: 14),
            controlPoint1: CGPoint(x: 64, y: 5),
            controlPoint2: CGPoint(x: 77, y: 9)
        )
        path.addCurve(
            to: CGPoint(x: 92, y: 36),
            controlPoint1: CGPoint(x: 87, y: 18),
            controlPoint2: CGPoint(x: 90, y: 25)
        )
        path.addLine(to: CGPoint(x: 86, y: 67))
        path.addCurve(
            to: CGPoint(x: 68, y: 87),
            controlPoint1: CGPoint(x: 84, y: 77),
            controlPoint2: CGPoint(x: 78, y: 83)
        )
        path.addLine(to: CGPoint(x: 50, y: 96))
        path.addLine(to: CGPoint(x: 32, y: 87))
        path.addCurve(
            to: CGPoint(x: 14, y: 67),
            controlPoint1: CGPoint(x: 22, y: 83),
            controlPoint2: CGPoint(x: 16, y: 77)
        )
        path.addLine(to: CGPoint(x: 8, y: 36))
        path.addCurve(
            to: CGPoint(x: 18, y: 14),
            controlPoint1: CGPoint(x: 10, y: 25),
            controlPoint2: CGPoint(x: 13, y: 18)
        )
        path.addCurve(
            to: CGPoint(x: 50, y: 5),
            controlPoint1: CGPoint(x: 23, y: 9),
            controlPoint2: CGPoint(x: 36, y: 5)
        )
        path.close()
        return path
    }

    static func oval(_ rect: CGRect) -> UIBezierPath {
        UIBezierPath(ovalIn: rect)
    }

    static func rounded(_ rect: CGRect, _ radius: CGFloat) -> UIBezierPath {
        UIBezierPath(roundedRect: rect, cornerRadius: radius)
    }

    static func fill(
        _ path: UIBezierPath,
        color: UIColor,
        in context: CGContext
    ) {
        context.saveGState()
        context.addPath(path.cgPath)
        context.setFillColor(color.cgColor)
        context.fillPath()
        context.restoreGState()
    }

    static func stroke(
        _ path: UIBezierPath,
        color: UIColor,
        width: CGFloat,
        in context: CGContext
    ) {
        context.saveGState()
        context.addPath(path.cgPath)
        context.setStrokeColor(color.cgColor)
        context.setLineWidth(width)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.strokePath()
        context.restoreGState()
    }

    static func line(
        _ from: CGPoint,
        to: CGPoint,
        color: UIColor,
        width: CGFloat,
        in context: CGContext
    ) {
        let path = UIBezierPath()
        path.move(to: from)
        path.addLine(to: to)
        stroke(path, color: color, width: width, in: context)
    }

    static func strokeCubic(
        start: CGPoint,
        control1: CGPoint,
        control2: CGPoint,
        end: CGPoint,
        color: UIColor,
        width: CGFloat,
        in context: CGContext
    ) {
        let path = UIBezierPath()
        path.move(to: start)
        path.addCurve(
            to: end,
            controlPoint1: control1,
            controlPoint2: control2
        )
        stroke(path, color: color, width: width, in: context)
    }

    static func strokeArc(
        center: CGPoint,
        radius: CGFloat,
        start: CGFloat,
        end: CGFloat,
        color: UIColor,
        width: CGFloat,
        in context: CGContext
    ) {
        let path = UIBezierPath(
            arcCenter: center,
            radius: radius,
            startAngle: start * .pi / 180,
            endAngle: end * .pi / 180,
            clockwise: true
        )
        stroke(path, color: color, width: width, in: context)
    }

    static func circle(
        x: CGFloat,
        y: CGFloat,
        diameter: CGFloat,
        color: UIColor,
        in context: CGContext
    ) {
        fill(
            oval(CGRect(x: x, y: y, width: diameter, height: diameter)),
            color: color,
            in: context
        )
    }

    static func paint(
        _ path: UIBezierPath,
        _ top: UIColor,
        _ bottom: UIColor,
        c context: CGContext,
        shadow: CGFloat,
        reverse: Bool = false
    ) {
        let bounds = path.bounds
        if shadow > 0 {
            context.saveGState()
            context.setShadow(
                offset: CGSize(width: 0, height: 2.2),
                blur: 3.0,
                color: UIColor.black.withAlphaComponent(shadow).cgColor
            )
            context.addPath(path.cgPath)
            context.setFillColor(top.cgColor)
            context.fillPath()
            context.restoreGState()
        }

        context.saveGState()
        context.addPath(path.cgPath)
        context.clip()
        let first = reverse ? bottom : top
        let second = reverse ? top : bottom
        let colors = [first.cgColor, second.cgColor] as CFArray
        if let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors,
            locations: nil
        ) {
            let start = CGPoint(
                x: bounds.midX,
                y: reverse ? bounds.maxY : bounds.minY
            )
            let end = CGPoint(
                x: bounds.midX,
                y: reverse ? bounds.minY : bounds.maxY
            )
            context.drawLinearGradient(
                gradient,
                start: start,
                end: end,
                options: []
            )
        }
        context.restoreGState()
    }

    static func radialGlow(
        center: CGPoint,
        radius: CGFloat,
        color: UIColor,
        alpha: CGFloat,
        in context: CGContext
    ) {
        let colors = [
            color.withAlphaComponent(alpha).cgColor,
            color.withAlphaComponent(0).cgColor
        ] as CFArray
        guard let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors,
            locations: nil
        ) else { return }
        context.saveGState()
        context.drawRadialGradient(
            gradient,
            startCenter: center,
            startRadius: 0,
            endCenter: center,
            endRadius: radius,
            options: []
        )
        context.restoreGState()
    }

    static func heart(center: CGPoint, size: CGFloat) -> UIBezierPath {
        let half = size / 2
        let top = center.y - half * 0.38
        let bottom = center.y + half * 0.50
        let left = center.x - half
        let right = center.x + half
        let path = UIBezierPath()
        path.move(to: CGPoint(x: center.x, y: bottom))
        path.addCurve(
            to: CGPoint(x: left, y: center.y - half * 0.10),
            controlPoint1: CGPoint(x: center.x - half * 0.35,
                                   y: center.y + half * 0.34),
            controlPoint2: CGPoint(x: left, y: center.y + half * 0.20)
        )
        path.addCurve(
            to: CGPoint(x: center.x, y: top),
            controlPoint1: CGPoint(x: left, y: top - half * 0.12),
            controlPoint2: CGPoint(x: center.x - half * 0.32, y: top)
        )
        path.addCurve(
            to: CGPoint(x: right, y: center.y - half * 0.10),
            controlPoint1: CGPoint(x: center.x + half * 0.32, y: top),
            controlPoint2: CGPoint(x: right, y: top - half * 0.12)
        )
        path.addCurve(
            to: CGPoint(x: center.x, y: bottom),
            controlPoint1: CGPoint(x: right, y: center.y + half * 0.20),
            controlPoint2: CGPoint(x: center.x + half * 0.35,
                                   y: center.y + half * 0.34)
        )
        path.close()
        return path
    }

    static func star(
        center: CGPoint,
        outer: CGFloat,
        inner: CGFloat,
        points: Int = 5
    ) -> UIBezierPath {
        let path = UIBezierPath()
        let count = max(3, points)
        for index in 0..<(count * 2) {
            let radius = index.isMultiple(of: 2) ? outer : inner
            let angle = CGFloat(index) * .pi / CGFloat(count) - .pi / 2
            let point = CGPoint(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.close()
        return path
    }

    static func polygon(
        center: CGPoint,
        radius: CGFloat,
        sides: Int,
        rotation: CGFloat
    ) -> UIBezierPath {
        let path = UIBezierPath()
        let count = max(3, sides)
        for index in 0..<count {
            let angle = rotation + CGFloat(index) * .pi * 2 / CGFloat(count)
            let point = CGPoint(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.close()
        return path
    }

    static func slantedSocket(mirrored: Bool) -> UIBezierPath {
        let path = UIBezierPath()
        if mirrored {
            path.move(to: CGPoint(x: 55, y: 37))
            path.addLine(to: CGPoint(x: 78, y: 31))
            path.addCurve(
                to: CGPoint(x: 75, y: 52),
                controlPoint1: CGPoint(x: 80, y: 40),
                controlPoint2: CGPoint(x: 79, y: 47)
            )
            path.addLine(to: CGPoint(x: 58, y: 49))
            path.addCurve(
                to: CGPoint(x: 55, y: 37),
                controlPoint1: CGPoint(x: 55, y: 45),
                controlPoint2: CGPoint(x: 54, y: 41)
            )
        } else {
            path.move(to: CGPoint(x: 45, y: 37))
            path.addLine(to: CGPoint(x: 22, y: 31))
            path.addCurve(
                to: CGPoint(x: 25, y: 52),
                controlPoint1: CGPoint(x: 20, y: 40),
                controlPoint2: CGPoint(x: 21, y: 47)
            )
            path.addLine(to: CGPoint(x: 42, y: 49))
            path.addCurve(
                to: CGPoint(x: 45, y: 37),
                controlPoint1: CGPoint(x: 45, y: 45),
                controlPoint2: CGPoint(x: 46, y: 41)
            )
        }
        path.close()
        return path
    }
}

private func drawDroplet(
    at point: CGPoint,
    scale: CGFloat,
    color: UIColor,
    in context: CGContext
) {
    let path = UIBezierPath()
    path.move(to: CGPoint(x: point.x, y: point.y - 10 * scale))
    path.addCurve(
        to: CGPoint(x: point.x + 7 * scale, y: point.y + 4 * scale),
        controlPoint1: CGPoint(x: point.x + 1 * scale, y: point.y - 4 * scale),
        controlPoint2: CGPoint(x: point.x + 7 * scale, y: point.y - 1 * scale)
    )
    path.addCurve(
        to: CGPoint(x: point.x, y: point.y + 11 * scale),
        controlPoint1: CGPoint(x: point.x + 7 * scale, y: point.y + 9 * scale),
        controlPoint2: CGPoint(x: point.x + 4 * scale, y: point.y + 11 * scale)
    )
    path.addCurve(
        to: CGPoint(x: point.x - 7 * scale, y: point.y + 4 * scale),
        controlPoint1: CGPoint(x: point.x - 4 * scale, y: point.y + 11 * scale),
        controlPoint2: CGPoint(x: point.x - 7 * scale, y: point.y + 9 * scale)
    )
    path.addCurve(
        to: CGPoint(x: point.x, y: point.y - 10 * scale),
        controlPoint1: CGPoint(x: point.x - 7 * scale, y: point.y - 1 * scale),
        controlPoint2: CGPoint(x: point.x - 1 * scale, y: point.y - 4 * scale)
    )
    path.close()
    XYE.paint(
        path,
        color.withAlphaComponent(0.94),
        color.darkened(0.22),
        c: context,
        shadow: 0.12
    )
    XYE.circle(
        x: point.x - 2.5 * scale,
        y: point.y + 1 * scale,
        diameter: 3.2 * scale,
        color: UIColor.white.withAlphaComponent(0.72),
        in: context
    )
}

private func drawZ(at origin: CGPoint, size: CGFloat, in context: CGContext) {
    let path = UIBezierPath()
    path.move(to: origin)
    path.addLine(to: CGPoint(x: origin.x + size, y: origin.y))
    path.addLine(to: CGPoint(x: origin.x, y: origin.y + size))
    path.addLine(to: CGPoint(x: origin.x + size, y: origin.y + size))
    XYE.stroke(path, color: XYE.indigo, width: max(2.0, size * 0.27),
               in: context)
}

private extension UIColor {
    func darkened(_ amount: CGFloat) -> UIColor {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 1
        guard getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
            return self
        }
        let factor = max(0, 1 - amount)
        return UIColor(
            red: red * factor,
            green: green * factor,
            blue: blue * factor,
            alpha: alpha
        )
    }
}
