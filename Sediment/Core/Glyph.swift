import Foundation

/// One character of a buried memory.
struct Glyph: Codable, Equatable {
    enum Material: String, Codable {
        /// Written on the day it was buried.
        case bone
        /// Filled in later, from memory.
        case plaster
        /// The space between words. Never decays, so the shape of a sentence outlives its letters.
        case space
    }

    /// `nil` once the character has crumbled. Nothing else records what it was.
    private(set) var mark: String?
    let material: Material
    /// The amount of wear at which this character crumbles.
    let resistance: Double

    static let space = Glyph(mark: " ", material: .space, resistance: .infinity)

    var isSpace: Bool { material == .space }
    var survives: Bool { !isSpace && mark != nil }
    var isGap: Bool { !isSpace && mark == nil }

    mutating func crumble(at wear: Double) {
        if !isSpace && wear >= resistance { mark = nil }
    }

    // JSON has no infinity, so spaces are stored without a resistance.
    private enum CodingKeys: String, CodingKey { case mark, material, resistance }

    init(mark: String?, material: Material, resistance: Double) {
        self.mark = mark
        self.material = material
        self.resistance = resistance
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mark = try c.decodeIfPresent(String.self, forKey: .mark)
        material = try c.decode(Material.self, forKey: .material)
        resistance = try c.decodeIfPresent(Double.self, forKey: .resistance) ?? .infinity
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(mark, forKey: .mark)
        try c.encode(material, forKey: .material)
        if resistance.isFinite { try c.encode(resistance, forKey: .resistance) }
    }
}

/// How long each kind of character lasts. Vowels are soft tissue; consonants are bone.
enum Hardness {
    /// Plaster is weaker than what it replaces.
    static let plasterStrength = 0.6

    /// Days a character would last at the surface.
    static func lifespan(
        of character: Character,
        startsWord: Bool,
        using random: inout SeededRandom
    ) -> Double {
        let range: ClosedRange<Double>
        if character.isNumber {
            range = 60...500
        } else if character.isLetter {
            range = isVowel(character) ? 4...40 : 30...400
        } else if character.isPunctuation {
            range = 2...20
        } else {
            range = 20...200
        }
        var days = Double.random(in: range, using: &random)
        if startsWord { days *= 1.8 }
        if character.isUppercase { days *= 1.5 }
        return days
    }

    static func isVowel(_ character: Character) -> Bool {
        "aeiou".contains(folded(character))
    }

    static func folded(_ character: Character) -> String {
        String(character).folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }
}
