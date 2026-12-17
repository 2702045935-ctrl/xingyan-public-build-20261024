import UIKit

/// Shared artwork entry point for the first emoji page, message bubbles and
/// fullscreen sticker effects.
///
/// Classic messages intentionally keep their original Unicode glyph as the
/// storage and transport key. Only the visual representation is replaced by
/// the original vector renderer, so old messages, search and reactions remain
/// source-compatible.
enum XingyanEmojiArtwork {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 768
        cache.totalCostLimit = 40 * 1024 * 1024
        return cache
    }()

    private static let classicGlyphs: Set<String> = Set(
        ClassicEmojiSet.all.map { normalized($0.glyph) }
    )

    static func isClassic(_ glyph: String) -> Bool {
        classicGlyphs.contains(normalized(glyph))
    }

    static func image(for glyph: String, size: CGFloat) -> UIImage {
        let clean = normalized(glyph)
        let side = max(18, ceil(size))
        let renderScale = max(CGFloat(2), min(CGFloat(3), UIScreen.main.scale))
        let kind = isClassic(clean) ? "original" : "system"
        let key = "\(kind)|\(clean)|\(Int(side))|\(Int(renderScale))" as NSString
        if let hit = cache.object(forKey: key) {
            return hit
        }

        let result: UIImage
        if kind == "original" {
            result = ClassicEmojiOriginalRenderer.image(
                for: clean,
                side: side,
                scale: renderScale
            )
        } else {
            result = renderSystemFallback(
                clean,
                side: side,
                scale: renderScale
            )
        }
        let width = result.cgImage?.width ?? Int(side * renderScale)
        let height = result.cgImage?.height ?? Int(side * renderScale)
        cache.setObject(result, forKey: key, cost: max(1, width * height * 4))
        return result
    }

    private static func normalized(_ glyph: String) -> String {
        glyph
            .replacingOccurrences(of: "\u{FE0F}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Non-classic emoji (for example the fire sticker in the fullscreen
    /// renderer) continue to use the platform glyph. The classic first page
    /// never enters this path.
    private static func renderSystemFallback(
        _ glyph: String,
        side: CGFloat,
        scale: CGFloat
    ) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = scale
        let canvas = CGSize(width: side, height: side)
        return UIGraphicsImageRenderer(size: canvas, format: format).image { _ in
            let glyphSize = side * 0.78
            let font = UIFont(name: "AppleColorEmoji", size: glyphSize)
                ?? UIFont.systemFont(ofSize: glyphSize)
            let attributes: [NSAttributedString.Key: Any] = [.font: font]
            let string = glyph as NSString
            let box = string.size(withAttributes: attributes)
            string.draw(
                at: CGPoint(
                    x: (side - box.width) / 2,
                    y: (side - box.height) / 2
                ),
                withAttributes: attributes
            )
        }
    }
}
