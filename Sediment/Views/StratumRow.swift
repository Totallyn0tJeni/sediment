import SwiftUI

/// One layer in the cliff face.
struct StratumRow: View {
    /// How far the uneven edge reaches above and below the row.
    private static let relief: CGFloat = 9

    let stratum: Stratum
    let overburden: Int

    private var thickness: CGFloat {
        let natural: CGFloat = switch stratum.weight {
        case .light: 68
        case .medium: 96
        case .heavy: 132
        }
        return max(48, natural * Ground.compaction(under: overburden))
    }

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(stratum.wasFound ? "Already here" : stratum.buriedAt.formatted(date: .abbreviated, time: .omitted))
                    .font(.subheadline.weight(.semibold))
                Text(stratum.mineral.name)
                    .font(.caption)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
        .padding(.vertical, Self.relief)
        .frame(maxWidth: .infinity, minHeight: thickness)
        .background {
            // Drawn taller than the row so its wavy top overlaps the layer above.
            rock.padding(.vertical, -Self.relief)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityHint("Digs up this memory")
    }

    private var label: String {
        let date = stratum.wasFound
            ? "Already here"
            : stratum.buriedAt.formatted(date: .long, time: .omitted)
        return "\(date), \(stratum.mineral.name), \(stratum.weight.name)"
    }

    private var rock: some View {
        Canvas { context, size in
            let contour = Contour(seed: stratum.seed)
            func edge(_ x: CGFloat) -> CGFloat {
                Self.relief * (1 + contour.height(at: x / max(1, size.width)))
            }

            var top = Path()
            top.move(to: CGPoint(x: 0, y: edge(0)))
            for x in stride(from: CGFloat(4), through: size.width + 4, by: 4) {
                top.addLine(to: CGPoint(x: x, y: edge(x)))
            }
            var body = top
            body.addLine(to: CGPoint(x: size.width + 4, y: size.height))
            body.addLine(to: CGPoint(x: 0, y: size.height))
            body.closeSubpath()

            context.clip(to: body)
            context.fill(body, with: .color(stratum.mineral.color))
            context.drawGrit(seed: stratum.seed, in: size)
            drawFragments(in: context, size: size)
            context.stroke(top, with: .color(.black.opacity(0.45)), lineWidth: 3)
        }
        .accessibilityHidden(true)
    }

    /// A few surviving letters show at the cliff face, tumbled out of order.
    private func drawFragments(in context: GraphicsContext, size: CGSize) {
        var random = SeededRandom(seed: stratum.seed ^ 0xF055)
        let marks = stratum.glyphs.filter(\.survives).compactMap(\.mark).shuffled(using: &random)
        for mark in marks.prefix(5) {
            var letter = context
            letter.translateBy(
                x: size.width * Double.random(in: 0.45...0.85, using: &random),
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
