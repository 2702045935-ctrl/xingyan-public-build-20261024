import CoreGraphics

enum MultiImageMosaic {
    static let gap: CGFloat = 3

    static func visibleCount(for total: Int) -> Int {
        min(9, max(0, total))
    }

    static func containerSize(for total: Int, width: CGFloat) -> CGSize {
        let w = max(1, width)
        if total <= 1 {
            return CGSize(width: w, height: min(188, w * 0.82))
        }
        let columns = gridColumns(for: total)
        let visible = visibleCount(for: total)
        let rows = Int(ceil(Double(visible) / Double(columns)))
        let tile = floor((w - CGFloat(columns - 1) * gap) / CGFloat(columns))
        return CGSize(
            width: w,
            height: CGFloat(rows) * tile
                + CGFloat(max(0, rows - 1)) * gap
        )
    }

    static func frames(count: Int, in bounds: CGRect) -> [CGRect] {
        let visible = visibleCount(for: count)
        guard visible > 0 else { return [] }
        if visible == 1 { return [bounds] }

        let columns = gridColumns(for: visible)
        let tileW = floor(
            (bounds.width - CGFloat(columns - 1) * gap) / CGFloat(columns)
        )
        let rows = Int(ceil(Double(visible) / Double(columns)))
        let tileH = floor(
            (bounds.height - CGFloat(max(0, rows - 1)) * gap) / CGFloat(rows)
        )
        return (0..<visible).map { index in
            let row = index / columns
            let column = index % columns
            return CGRect(
                x: bounds.minX + CGFloat(column) * (tileW + gap),
                y: bounds.minY + CGFloat(row) * (tileH + gap),
                width: tileW,
                height: tileH
            )
        }
    }

    private static func gridColumns(for total: Int) -> Int {
        if total == 2 { return 2 }
        if total == 3 { return 3 }
        if total == 4 { return 2 }
        return 3
    }
}
