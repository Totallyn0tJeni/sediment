import Foundation

/// The uneven top edge of a layer.
struct Contour {
    private let waves: [(frequency: Double, phase: Double, height: Double)]

    init(seed: UInt64) {
        var random = SeededRandom(seed: seed)
        waves = [(0.5...1.2, 0.6), (1.6...3.0, 0.28), (5.0...8.0, 0.12)].map { range, height in
            (
                Double.random(in: range, using: &random),
                Double.random(in: 0...(2 * .pi), using: &random),
                height
            )
        }
    }

    /// Height from -1 to 1 at `x`, which runs from 0 to 1 across the screen.
    func height(at x: Double) -> Double {
        waves.reduce(0) { $0 + $1.height * sin($1.frequency * 2 * .pi * x + $1.phase) }
    }
}
