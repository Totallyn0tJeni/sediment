import SwiftUI

enum Palette {
    static let bone = Color(red: 0.96, green: 0.91, blue: 0.80)
    static let plaster = Color(red: 0.62, green: 0.80, blue: 0.90)
    static let pit = Color.white.opacity(0.35)
    static let bedrock = Color(red: 0.07, green: 0.06, blue: 0.07)
    static let bed = Color(red: 0.13, green: 0.11, blue: 0.11)
    static let skyTop = Color(red: 0.10, green: 0.13, blue: 0.22)
    static let skyBottom = Color(red: 0.42, green: 0.27, blue: 0.27)
}

extension Mineral {
    // Dark enough for white text to stay readable on every one.
    var color: Color {
        switch self {
        case .ochre: Color(red: 0.58, green: 0.35, blue: 0.12)
        case .salt: Color(red: 0.49, green: 0.39, blue: 0.46)
        case .copper: Color(red: 0.15, green: 0.41, blue: 0.37)
        case .basalt: Color(red: 0.20, green: 0.22, blue: 0.27)
        case .quartz: Color(red: 0.33, green: 0.39, blue: 0.53)
        case .clay: Color(red: 0.49, green: 0.30, blue: 0.23)
        }
    }
}

extension GraphicsContext {
    /// Scatters pebbles and grit over `size`, the same way every time for a given seed.
    func drawGrit(seed: UInt64, in size: CGSize, density: Double = 0.012) {
        var random = SeededRandom(seed: seed)
        let count = min(1_500, Int(size.width * size.height * density))
        for _ in 0..<count {
            let width = Double.random(in: 1...5, using: &random)
            let rect = CGRect(
                x: Double.random(in: 0...max(1, size.width), using: &random),
                y: Double.random(in: 0...max(1, size.height), using: &random),
                width: width,
                height: width * Double.random(in: 0.3...0.8, using: &random)
            )
            let isLight = Bool.random(using: &random)
            let opacity = Double.random(in: 0.05...0.2, using: &random)
            fill(Path(ellipseIn: rect), with: .color((isLight ? Color.white : .black).opacity(opacity)))
        }
    }
}
