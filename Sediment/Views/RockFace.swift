import SwiftUI

/// Gritty rock with an uneven top edge, for use as a background.
struct RockFace: View {
    /// How far the uneven edge reaches above and below its space.
    static let relief: CGFloat = 9

    let color: Color
    let seed: UInt64
    var glyphs: [Glyph] = []

    var body: some View {
        Canvas { context, size in
            let contour = Contour(seed: seed)
            func edge(_ x: CGFloat) -> CGFloat {
                Self.relief * (1 + contour.height(at: x / max(1, size.width)))
            }

            var top = Path()
            top.move(to: CGPoint(x: 0, y: edge(0)))
            for x in stride(from: CGFloat(4), through: size.width + 4, by: 4) {
                top.addLine(to: CGPoint(x: x, y: edge(x)))
            }
            var rock = top
            rock.addLine(to: CGPoint(x: size.width + 4, y: size.height))
            rock.addLine(to: CGPoint(x: 0, y: size.height))
            rock.closeSubpath()

            context.clip(to: rock)
            context.fill(rock, with: .color(color))
            context.drawGrit(seed: seed, in: size)
            drawFragments(in: context, size: size)
            context.stroke(top, with: .color(.black.opacity(0.45)), lineWidth: 3)
        }
        // Drawn taller than its space so the wavy top overlaps whatever is above.
        .padding(.vertical, -Self.relief)
        .accessibilityHidden(true)
    }

    /// A few surviving letters show at the cliff face, tumbled out of order.
    private func drawFragments(in context: GraphicsContext, size: CGSize) {
        var random = SeededRandom(seed: seed ^ 0xF055)
        let marks = glyphs.filter(\.survives).compactMap(\.mark).shuffled(using: &random)
        let shown = 5
        for (i, mark) in marks.prefix(shown).enumerated() {
            // Each letter gets its own stretch of rock so they don't pile up.
            let slot = (Double(i) + Double.random(in: 0.15...0.85, using: &random)) / Double(shown)
            var letter = context
            letter.translateBy(
                x: size.width * (0.45 + 0.42 * slot),
                y: size.height * Double.random(in: 0.35...0.75, using: &random)
            )
            letter.rotate(by: .degrees(Double.random(in: -100...100, using: &random)))
            letter.draw(
                Text(mark)
                    .font(.system(size: 17, design: .serif))
                    .foregroundStyle(Palette.bone.opacity(0.6)),
                at: .zero
            )
        }
    }
}
