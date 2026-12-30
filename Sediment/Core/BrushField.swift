import Foundation

/// Tracks how much rock has been brushed away, on a coarse grid. Positions run from 0 to 1.
struct BrushField {
    let columns: Int
    let rows: Int
    private var cleared: Set<Int> = []

    init(columns: Int, rows: Int) {
        self.columns = columns
        self.rows = rows
    }

    var progress: Double { Double(cleared.count) / Double(columns * rows) }

    /// Clears every cell whose centre is within the brush. Returns whether any rock came away.
    @discardableResult
    mutating func brush(x: Double, y: Double, radiusX: Double, radiusY: Double) -> Bool {
        guard radiusX > 0, radiusY > 0 else { return false }
        let before = cleared.count
        for row in 0..<rows {
            for column in 0..<columns {
                let dx = ((Double(column) + 0.5) / Double(columns) - x) / radiusX
                let dy = ((Double(row) + 0.5) / Double(rows) - y) / radiusY
                if dx * dx + dy * dy <= 1 { cleared.insert(row * columns + column) }
            }
        }
        return cleared.count > before
    }

    /// Points along the way from `start` to `end`, not counting `start`, at most `spacing` apart.
    /// A quick swipe only reports a few positions, and the brush should clear everything between them.
    static func path(from start: CGPoint, to end: CGPoint, spacing: CGFloat) -> [CGPoint] {
        let distance = hypot(end.x - start.x, end.y - start.y)
        let count = max(1, Int((distance / spacing).rounded(.up)))
        return (1...count).map { step in
            let t = CGFloat(step) / CGFloat(count)
            return CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t)
        }
    }

    mutating func clearAll() { cleared = Set(0..<(columns * rows)) }
}
