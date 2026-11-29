import Foundation

public enum XingyanPerformanceCore {
    public static let identifier = "xingyan.performance"
}

/// Converts an image into its real decoded backing-store cost.
/// UIKit reports dimensions in points; ignoring scale undercounts Retina
/// images by roughly 4-9x and defeats memory budgets.
public enum DecodedImageCost {
    public static func bytes(bytesPerRow: Int,
                             height: Int,
                             pointWidth: Double,
                             pointHeight: Double,
                             scale: Double) -> Int {
        if bytesPerRow > 0, height > 0 {
            return bytesPerRow * height
        }
        let width = max(1, pointWidth * max(1, scale))
        let heightValue = max(1, pointHeight * max(1, scale))
        return max(1, Int(width * heightValue * 4))
    }
}

public enum ModuleResourceQueue {
    /// Parsing, decoding preparation and cache maintenance live here rather
    /// than on the main render path.
    public static let media = DispatchQueue(
        label: "xingyan.module.media",
        qos: .utility,
        attributes: .concurrent
    )
}
