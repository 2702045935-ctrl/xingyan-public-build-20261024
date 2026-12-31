import Foundation
import ImageIO
import PDFKit
import UIKit
import UniformTypeIdentifiers
import Vision

enum XiaoxingInputExtraction {
    static let maximumCharacters = 12_000

    private static let textExtensions: Set<String> = [
        "txt", "md", "markdown", "json", "csv", "tsv", "xml", "html",
        "htm", "rtf", "log", "yaml", "yml", "ini", "conf", "css",
        "js", "jsx", "ts", "tsx", "swift", "py", "java", "kt", "kts",
        "c", "cc", "cpp", "h", "hpp", "m", "mm", "sql", "sh", "zsh"
    ]

    static func fileText(from url: URL) -> String? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let ext = url.pathExtension.lowercased()
        if ext == "pdf" {
            guard let document = PDFDocument(url: url),
                  let text = document.string
            else { return nil }
            return limited(text)
        }

        if let type = try? url.resourceValues(
            forKeys: [.contentTypeKey]
        ).contentType, type.conforms(to: .image),
           let image = UIImage(contentsOfFile: url.path) {
            return imageText(from: image)
        }

        guard textExtensions.contains(ext) else { return nil }
        guard let values = try? url.resourceValues(
            forKeys: [.fileSizeKey]
        ),
              (values.fileSize ?? 0) <= 12 * 1024 * 1024,
              let data = try? Data(
                contentsOf: url,
                options: [.mappedIfSafe]
              )
        else { return nil }

        let decoded = String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .utf16)
            ?? String(data: data, encoding: .isoLatin1)
        return decoded.flatMap(limited)
    }

    static func imageText(from image: UIImage) -> String? {
        guard let cgImage = image.cgImage else { return nil }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        request.usesLanguageCorrection = true
        let handler = VNImageRequestHandler(
            cgImage: cgImage,
            orientation: cgOrientation(image.imageOrientation),
            options: [:]
        )
        do {
            try handler.perform([request])
        } catch {
            return nil
        }
        let lines = (request.results ?? []).compactMap { observation in
            observation.topCandidates(1).first?.string
        }
        return lines.isEmpty ? nil : limited(lines.joined(separator: "\n"))
    }

    private static func limited(_ raw: String) -> String? {
        let normalized = raw
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .replacingOccurrences(of: "\u{0}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return nil }
        return String(normalized.prefix(maximumCharacters))
    }

    private static func cgOrientation(
        _ orientation: UIImage.Orientation
    ) -> CGImagePropertyOrientation {
        switch orientation {
        case .up: return .up
        case .upMirrored: return .upMirrored
        case .down: return .down
        case .downMirrored: return .downMirrored
        case .left: return .left
        case .leftMirrored: return .leftMirrored
        case .right: return .right
        case .rightMirrored: return .rightMirrored
        @unknown default: return .up
        }
    }
}
