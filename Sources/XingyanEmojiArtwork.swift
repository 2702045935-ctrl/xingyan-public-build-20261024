import CoreImage
import UIKit

/// A restrained, material-aware finish for the classic emoji pack.
/// Apple Color Emoji supplies the high-resolution base artwork; the finish
/// only adds a small per-material color grade, a soft key light, subtle
/// ambient shade and a light contact edge so the set keeps native crispness.
enum XingyanEmojiArtwork {
    private struct Finish {
        let saturation: Double
        let contrast: Double
        let brightness: Double
        let hueAngle: Double
        let highlight: Double
        let shade: Double
    }

    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 768
        return cache
    }()
    private static let context = CIContext(options: [
        .useSoftwareRenderer: false,
        .cacheIntermediates: true
    ])
    private static let classicGlyphs: Set<String> = Set(
        ClassicEmojiSet.all.map { normalized($0.glyph) }
    )

    static func isClassic(_ glyph: String) -> Bool {
        classicGlyphs.contains(normalized(glyph))
    }

    static func image(for glyph: String, size: CGFloat) -> UIImage {
        let clean = normalized(glyph)
        let side = max(18, ceil(size))
        let renderScale = max(CGFloat(3), min(CGFloat(4), UIScreen.main.scale))
        let key = "\(clean)|\(Int(side))|\(Int(renderScale))" as NSString
        if let hit = cache.object(forKey: key) {
            return hit
        }

        let rendered = renderBase(clean, size: side, scale: renderScale)
        let result: UIImage
        if isClassic(clean), let styled = stylize(rendered, glyph: clean) {
            result = addDepthShadow(styled, canvas: rendered.size)
        } else {
            result = rendered
        }
        cache.setObject(result, forKey: key)
        return result
    }

    private static func normalized(_ glyph: String) -> String {
        glyph
            .replacingOccurrences(of: "\u{FE0F}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func renderBase(_ glyph: String,
                                   size: CGFloat,
                                   scale: CGFloat) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = scale
        let canvas = CGSize(width: size, height: size)
        return UIGraphicsImageRenderer(size: canvas, format: format).image { _ in
            let glyphSize = size * 0.78
            let font = UIFont(name: "AppleColorEmoji", size: glyphSize)
                ?? UIFont.systemFont(ofSize: glyphSize)
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font
            ]
            let string = glyph as NSString
            let box = string.size(withAttributes: attributes)
            string.draw(
                at: CGPoint(
                    x: (size - box.width) / 2,
                    y: (size - box.height) / 2
                ),
                withAttributes: attributes
            )
        }
    }

    private static func stableHash(_ text: String) -> UInt64 {
        var hash: UInt64 = 1469598103934665603
        for scalar in text.unicodeScalars {
            hash ^= UInt64(scalar.value)
            hash = hash &* 1099511628211
        }
        return hash
    }

    private static func stylize(_ image: UIImage, glyph: String) -> UIImage? {
        guard let source = image.cgImage else { return nil }
        let input = CIImage(cgImage: source)
        let extent = input.extent
        let hash = stableHash(glyph)
        let finish = finish(for: glyph, hash: hash)

        guard let controls = CIFilter(name: "CIColorControls") else { return nil }
        controls.setValue(input, forKey: kCIInputImageKey)
        controls.setValue(finish.saturation, forKey: kCIInputSaturationKey)
        controls.setValue(finish.contrast, forKey: kCIInputContrastKey)
        controls.setValue(finish.brightness, forKey: kCIInputBrightnessKey)
        guard let graded = controls.outputImage else { return nil }

        guard let hue = CIFilter(name: "CIHueAdjust") else { return nil }
        hue.setValue(graded, forKey: kCIInputImageKey)
        hue.setValue(finish.hueAngle, forKey: kCIInputAngleKey)
        guard let shifted = hue.outputImage else { return nil }

        // Soft key light from the upper-left, clipped strictly to the glyph.
        guard let radial = CIFilter(name: "CIRadialGradient") else {
            return nil
        }
        radial.setValue(CIVector(x: extent.width * 0.29,
                                 y: extent.height * 0.73),
                        forKey: "inputCenter")
        radial.setValue(0.0, forKey: "inputRadius0")
        radial.setValue(extent.width * 0.58, forKey: "inputRadius1")
        radial.setValue(CIColor(red: 1, green: 1, blue: 1,
                                alpha: finish.highlight),
                        forKey: "inputColor0")
        radial.setValue(CIColor(red: 1, green: 1, blue: 1, alpha: 0.0),
                        forKey: "inputColor1")
        guard let gradient = radial.outputImage?.cropped(to: extent),
              let clear = CIFilter(name: "CIConstantColorGenerator"),
              let masked = CIFilter(name: "CIBlendWithAlphaMask"),
              let screen = CIFilter(name: "CIScreenBlendMode") else {
            return nil
        }
        clear.setValue(CIColor(red: 0, green: 0, blue: 0, alpha: 0),
                       forKey: kCIInputColorKey)
        guard let clearImage = clear.outputImage?.cropped(to: extent) else {
            return nil
        }
        masked.setValue(gradient, forKey: kCIInputImageKey)
        masked.setValue(clearImage, forKey: kCIInputBackgroundImageKey)
        masked.setValue(input, forKey: kCIInputMaskImageKey)
        guard let highlighted = masked.outputImage else { return nil }
        screen.setValue(highlighted, forKey: kCIInputImageKey)
        screen.setValue(shifted, forKey: kCIInputBackgroundImageKey)
        guard let lit = screen.outputImage?.cropped(to: extent) else {
            return nil
        }

        // Ambient shade from the opposite side gives objects volume without
        // washing out or re-coloring the original material.
        guard let shadeRadial = CIFilter(name: "CIRadialGradient"),
              let shadeMask = CIFilter(name: "CIBlendWithAlphaMask"),
              let multiply = CIFilter(name: "CIMultiplyBlendMode") else {
            return nil
        }
        shadeRadial.setValue(CIVector(x: extent.width * 0.73,
                                      y: extent.height * 0.22),
                             forKey: "inputCenter")
        shadeRadial.setValue(0.0, forKey: "inputRadius0")
        shadeRadial.setValue(extent.width * 0.62, forKey: "inputRadius1")
        shadeRadial.setValue(CIColor(red: 0.05, green: 0.08, blue: 0.16,
                                     alpha: finish.shade),
                             forKey: "inputColor0")
        shadeRadial.setValue(CIColor(red: 0.05, green: 0.08, blue: 0.16,
                                     alpha: 0.0),
                             forKey: "inputColor1")
        guard let shadeGradient = shadeRadial.outputImage?
            .cropped(to: extent) else { return nil }
        shadeMask.setValue(shadeGradient, forKey: kCIInputImageKey)
        shadeMask.setValue(clearImage, forKey: kCIInputBackgroundImageKey)
        shadeMask.setValue(input, forKey: kCIInputMaskImageKey)
        guard let shadeLayer = shadeMask.outputImage else { return nil }
        multiply.setValue(shadeLayer, forKey: kCIInputImageKey)
        multiply.setValue(lit, forKey: kCIInputBackgroundImageKey)
        guard let output = multiply.outputImage?.cropped(to: extent),
              let cg = context.createCGImage(output, from: extent) else {
            return nil
        }
        return UIImage(
            cgImage: cg,
            scale: image.scale,
            orientation: .up
        )
    }

    private static func finish(for glyph: String,
                               hash: UInt64) -> Finish {
        let scalar = glyph.unicodeScalars.first?.value ?? 0
        let variation = (Double((hash >> 17) % 5) - 2.0) * 0.003
        let saturationLift = (Double((hash >> 7) % 3) - 1.0) * 0.006

        if isFace(scalar) {
            return Finish(
                saturation: 1.038 + saturationLift,
                contrast: 1.028,
                brightness: 0.003,
                hueAngle: variation * 0.55,
                highlight: 0.115,
                shade: 0.068
            )
        }
        if isPersonOrHand(scalar) {
            return Finish(
                saturation: 1.026 + saturationLift,
                contrast: 1.024,
                brightness: 0.002,
                hueAngle: variation * 0.45,
                highlight: 0.100,
                shade: 0.065
            )
        }
        if isBladeOrMetal(scalar) {
            return Finish(
                saturation: 1.036 + saturationLift,
                contrast: 1.056,
                brightness: 0.004,
                hueAngle: variation * 0.32,
                highlight: 0.180,
                shade: 0.128
            )
        }
        if isCosmic(scalar) {
            return Finish(
                saturation: 1.062 + saturationLift,
                contrast: 1.042,
                brightness: 0.004,
                hueAngle: variation * 0.65,
                highlight: 0.158,
                shade: 0.088
            )
        }
        if isWarmVivid(scalar) {
            return Finish(
                saturation: 1.066 + saturationLift,
                contrast: 1.036,
                brightness: 0.002,
                hueAngle: variation * 0.72,
                highlight: 0.148,
                shade: 0.082
            )
        }
        return Finish(
            saturation: 1.048 + saturationLift,
            contrast: 1.032,
            brightness: 0.002,
            hueAngle: variation * 0.60,
            highlight: 0.128,
            shade: 0.078
        )
    }

    private static func isFace(_ scalar: UInt32) -> Bool {
        (0x1F600...0x1F64F).contains(scalar)
            || (0x1F910...0x1F92F).contains(scalar)
            || (0x1F970...0x1F97A).contains(scalar)
            || scalar == 0x263A
            || scalar == 0x2639
    }

    private static func isPersonOrHand(_ scalar: UInt32) -> Bool {
        (0x1F44B...0x1F450).contains(scalar)
            || (0x1F466...0x1F487).contains(scalar)
            || (0x1F90C...0x1F93A).contains(scalar)
            || (0x1F9B5...0x1F9DD).contains(scalar)
            || (0x1FAF0...0x1FAF8).contains(scalar)
    }

    private static func isBladeOrMetal(_ scalar: UInt32) -> Bool {
        scalar == 0x1F52A
            || scalar == 0x1F5E1
            || scalar == 0x2694
            || scalar == 0x1F528
            || scalar == 0x1FA93
            || scalar == 0x1F529
    }

    private static func isCosmic(_ scalar: UInt32) -> Bool {
        scalar == 0x2600
            || scalar == 0x263C
            || (0x1F311...0x1F31E).contains(scalar)
            || (0x1F30C...0x1F320).contains(scalar)
    }

    private static func isWarmVivid(_ scalar: UInt32) -> Bool {
        scalar == 0x2764
            || scalar == 0x1F5A4
            || scalar == 0x1F9E1
            || (0x1F493...0x1F49F).contains(scalar)
            || (0x1F32D...0x1F35F).contains(scalar)
            || (0x1F950...0x1F96F).contains(scalar)
    }

    private static func addDepthShadow(
        _ image: UIImage,
        canvas: CGSize
    ) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = image.scale
        return UIGraphicsImageRenderer(size: canvas, format: format).image { _ in
            let rect = CGRect(origin: .zero, size: canvas)
            let context = UIGraphicsGetCurrentContext()
            context?.setShadow(
                offset: CGSize(width: 0, height: canvas.height * 0.013),
                blur: canvas.height * 0.034,
                color: UIColor.black.withAlphaComponent(0.12).cgColor
            )
            image.draw(in: rect)
            context?.setShadow(
                offset: .zero,
                blur: 0,
                color: UIColor.clear.cgColor
            )
            image.draw(in: rect)
        }
    }
}
