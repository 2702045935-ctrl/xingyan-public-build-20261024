import SwiftUI

enum FileTransferVisual {
    static let highlightBlue = Color(hex: 0x0A84FF)
}

enum FileUploadUX {
    static let maxBytes = 100 * 1024 * 1024

    static func progress(_ value: Double) -> Double {
        min(1, max(0, value))
    }

    static func uploading(_ value: Double) -> String {
        let fraction = progress(value)
        if fraction <= 0 { return Tr("准备发送") }
        if fraction >= 0.999 { return Tr("发送中…") }
        if fraction >= 0.97 { return Tr("正在确认…") }
        return Tr("上传中") + " \(Int(fraction * 100))%"
    }

    static func batchUploading(_ index: Int, of count: Int) -> String {
        let current = min(max(1, index), max(1, count))
        return Tr("上传中") + " \(current)/\(max(1, count))"
    }

    static func failure(_ reason: String) -> String {
        let value = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? Tr("发送失败") : value
    }

    static func exceedsLimit(_ bytes: Int) -> Bool {
        bytes > maxBytes
    }

    static var limitMessage: String {
        Tr("单个文件不能超过 100MB")
    }
}

struct FileUploadProgressBar: View {
    let progress: Double
    var tint: Color = FileTransferVisual.highlightBlue
    var height: CGFloat = 3

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            let value = FileUploadUX.progress(progress)
            let fillWidth = value > 0
                ? max(height, geo.size.width * value)
                : 0
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.primary.opacity(
                                    scheme == .dark ? 0.10 : 0.055
                                ),
                                tint.opacity(
                                    scheme == .dark ? 0.14 : 0.09
                                )
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )

                Capsule()
                    .strokeBorder(
                        Color.white.opacity(
                            scheme == .dark ? 0.08 : 0.62
                        ),
                        lineWidth: 0.5
                    )

                if fillWidth > 0 {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    tint.opacity(0.80),
                                    tint,
                                    Color(hex: 0x58BAFF)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: fillWidth)
                        .overlay(alignment: .top) {
                            Capsule()
                                .fill(
                                    Color.white.opacity(
                                        scheme == .dark ? 0.36 : 0.30
                                    )
                                )
                                .frame(
                                    height: max(0.6, height * 0.26)
                                )
                                .padding(
                                    .horizontal,
                                    max(1.4, height * 0.42)
                                )
                                .padding(
                                    .top,
                                    max(0.4, height * 0.16)
                                )
                        }
                        .shadow(
                            color: tint.opacity(
                                scheme == .dark ? 0.42 : 0.22
                            ),
                            radius: max(1, height * 0.9),
                            y: 0
                        )
                }
            }
        }
        .frame(height: height)
        .animation(
            reduceMotion
                ? nil
                : .linear(duration: 0.16),
            value: progress
        )
        .accessibilityHidden(true)
    }
}
