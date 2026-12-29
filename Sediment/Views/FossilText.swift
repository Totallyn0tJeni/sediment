import SwiftUI

/// Surviving letters in bone, rebuilt ones in slanted plaster, and a dot where a letter is lost.
struct FossilText: View {
    let glyphs: [Glyph]

    var body: some View {
        Text(attributed)
            .accessibilityLabel(spoken)
    }

    private var attributed: AttributedString {
        glyphs.reduce(into: AttributedString()) { result, glyph in
            var piece = AttributedString(glyph.mark ?? "·")
            if glyph.isGap {
                piece.foregroundColor = Palette.pit
            } else if glyph.material == .plaster {
                piece.foregroundColor = Palette.plaster
                piece.inlinePresentationIntent = .emphasized
            } else {
                piece.foregroundColor = Palette.bone
            }
            result += piece
        }
    }

    /// Word by word: whole words are read out, broken ones are spelled with their gaps.
    private var spoken: String {
        glyphs.split(whereSeparator: \.isSpace).map { word in
            if word.allSatisfy(\.survives) { return word.compactMap(\.mark).joined() }
            if word.allSatisfy(\.isGap) { return "lost word" }
            return word.map { $0.mark ?? "blank" }.joined(separator: " ")
        }
        .joined(separator: ", ")
    }
}
