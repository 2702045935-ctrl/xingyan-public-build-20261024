import CoreImage
import UIKit

/// A lightweight, deterministic finish applied to the classic emoji pack.
/// The base glyph keeps its meaning, while color grade, clay-like specular
/// light, gentle depth shadow and per-expression hue drift make the whole
/// pack read as one original set instead of raw system emoji.
enum XingyanEmojiArtwork {
    private static let cache = NSCache<NSString, UIImage>()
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
        let key = "\(clean)|\(Int(side * UIScreen.main.scale))" as NSString
        if let hit = cache.object(forKey: key) {
            return hit
        }

        let rendered = renderBase(clean, size: side)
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

    private static func renderBase(_ glyph: String, size: CGFloat) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = UIScreen.main.scale
        let canvas = CGSize(width: size, height: size)
        return UIGraphicsImageRenderer(size: canvas, format: format).image { _ in
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            let font = UIFont.systemFont(ofSize: size * 0.74)
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font,
                .paragraphStyle: paragraph
            ]
            let string = glyph as NSString
            let box = string.boundingRect(
                with: CGSize(width: size, height: size),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: attributes,
                context: nil
            )
            let inset = size * 0.09
            let drawWidth = max(1, size - inset * 2)
            string.draw(
                in: CGRect(
                    x: inset,
                    y: max(inset, (size - box.height) / 2),
                    width: drawWidth,
                    height: min(drawWidth, box.height + 4)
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

        guard let controls = CIFilter(name: "CIColorControls") else { return nil }
        controls.setValue(input, forKey: kCIInputImageKey)
        controls.setValue(1.13 + Double((hash >> 7) % 4) * 0.012,
                          forKey: kCIInputSaturationKey)
        controls.setValue(1.055, forKey: kCIInputContrastKey)
        controls.setValue(0.010, forKey: kCIInputBrightnessKey)
        guard let graded = controls.outputImage else { return nil }

        let hueOffset = (
            Double((hash >> 17) % 11) - 5.0
        ) / 180.0 * .pi * 0.44
        guard let hue = CIFilter(name: "CIHueAdjust") else { return nil }
        hue.setValue(graded, forKey: kCIInputImageKey)
        hue.setValue(hueOffset, forKey: kCIInputAngleKey)
        guard let shifted = hue.outputImage else { return nil }

        guard let sharpen = CIFilter(name: "CISharpenLuminance") else {
            return nil
        }
        sharpen.setValue(shifted, forKey: kCIInputImageKey)
        sharpen.setValue(0.24, forKey: kCIInputSharpnessKey)
        guard let sharpened = sharpen.outputImage else { return nil }

        // Soft top-left clay highlight, clipped strictly to the emoji's alpha.
        guard let radial = CIFilter(name: "CIRadialGradient") else {
            return nil
        }
        radial.setValue(CIVector(x: extent.width * 0.31,
                                 y: extent.height * 0.72),
                        forKey: "inputCenter")
        radial.setValue(0.0, forKey: "inputRadius0")
        radial.setValue(extent.width * 0.52, forKey: "inputRadius1")
        radial.setValue(CIColor(red: 1, green: 1, blue: 1, alpha: 0.46),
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
        // The original alpha is the high-fidelity clip for the highlight.
        masked.setValue(input, forKey: kCIInputMaskImageKey)
        guard let highlighted = masked.outputImage else { return nil }
        screen.setValue(highlighted, forKey: kCIInputImageKey)
        screen.setValue(sharpened, forKey: kCIInputBackgroundImageKey)
        guard let output = screen.outputImage,
              let cg = context.createCGImage(output, from: extent) else {
            return nil
        }
        return UIImage(
            cgImage: cg,
            scale: image.scale,
            orientation: .up
        )
    }

    private static func addDepthShadow(
        _ image: UIImage,
        canvas: CGSize
    ) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = UIScreen.main.scale
        return UIGraphicsImageRenderer(size: canvas, format: format).image { _ in
            let rect = CGRect(origin: .zero, size: canvas)
            let context = UIGraphicsGetCurrentContext()
            context?.setShadow(
                offset: CGSize(width: 0, height: canvas.height * 0.026),
                blur: canvas.height * 0.062,
                color: UIColor.black.withAlphaComponent(0.20).cgColor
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
