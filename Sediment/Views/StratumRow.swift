import SwiftUI

/// One layer in the cliff face.
struct StratumRow: View {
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
        .padding(.vertical, RockFace.relief)
        .frame(maxWidth: .infinity, minHeight: thickness)
        .background {
            RockFace(color: stratum.mineral.color, seed: stratum.seed, glyphs: stratum.glyphs)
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
}
