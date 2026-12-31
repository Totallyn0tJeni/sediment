import Foundation

/// What a memory is made of.
enum Mineral: String, Codable, CaseIterable, Identifiable {
    case ochre, salt, copper, basalt, quartz, clay

    var id: String { rawValue }
    var name: String { rawValue.capitalized }

    var feeling: String {
        switch self {
        case .ochre: "Joy"
        case .salt: "Longing"
        case .copper: "Anger"
        case .basalt: "Grief"
        case .quartz: "Clarity"
        case .clay: "Ordinary"
        }
    }
}

/// How heavily a memory sits. Heavy layers are thicker and shelter what lies beneath them.
enum Weight: Int, Codable, CaseIterable, Identifiable {
    case light = 1, medium, heavy

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .light: "Light"
        case .medium: "Medium"
        case .heavy: "Heavy"
        }
    }
}

/// One buried memory.
struct Stratum: Codable, Identifiable, Equatable {
    static let characterLimit = 140

    let id: UUID
    let seed: UInt64
    let mineral: Mineral
    let weight: Weight
    /// Already in the ground when the app was first opened.
    let wasFound: Bool
    /// How many characters were buried on the first day.
    let originalCount: Int
    var buriedAt: Date
    private(set) var glyphs: [Glyph]
    private(set) var wear: Double = 0
    private(set) var castings = 0

    /// Returns `nil` when there is nothing in `text` to bury.
    init?(
        text: String,
        mineral: Mineral,
        weight: Weight,
        buriedAt: Date,
        seed: UInt64,
        wasFound: Bool = false
    ) {
        let characters = Self.normalized(text)
        guard !characters.isEmpty else { return nil }

        var random = SeededRandom(seed: seed)
        id = UUID()
        self.seed = seed
        self.mineral = mineral
        self.weight = weight
        self.wasFound = wasFound
        self.buriedAt = buriedAt
        glyphs = characters.indices.map { i in
            if characters[i] == " " { return .space }
            let startsWord = i == 0 || characters[i - 1] == " "
            return Glyph(
                mark: String(characters[i]),
                material: .bone,
                resistance: Hardness.lifespan(of: characters[i], startsWord: startsWord, using: &random)
            )
        }
        originalCount = glyphs.filter { !$0.isSpace }.count
    }

    /// Collapses whitespace and line breaks, then applies the length limit.
    static func normalized(_ text: String) -> [Character] {
        let joined = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        var characters = Array(joined.prefix(characterLimit))
        if characters.last == " " { characters.removeLast() }
        return characters
    }

    /// The share of the characters first written that are still here, from 0 to 1.
    var originalRemaining: Double {
        Double(glyphs.filter { $0.survives && $0.material == .bone }.count) / Double(originalCount)
    }

    /// What is left, with each run of missing letters written as an ellipsis.
    var transcript: String {
        var result = ""
        var inGap = false
        for glyph in glyphs {
            if glyph.isGap {
                if !inGap { result += "…" }
                inGap = true
            } else {
                result += glyph.mark ?? ""
                inGap = false
            }
        }
        return result
    }

    mutating func weather(by amount: Double) {
        wear += max(0, amount)
        for i in glyphs.indices { glyphs[i].crumble(at: wear) }
    }

    /// Rebuilds the memory from `text`. Surviving letters that fit stay where they are,
    /// everything else is cast in plaster, and survivors that don't fit are lost.
    mutating func restore(as text: String) {
        guard let cast = casting(of: text) else { return }
        glyphs = cast
        castings += 1
    }

    /// The glyphs `restore(as:)` would leave behind, or `nil` if `text` is blank.
    func casting(of text: String) -> [Glyph]? {
        let characters = Self.normalized(text)
        guard !characters.isEmpty else { return nil }

        let matches = Alignment.match(glyphs, to: characters)
        var random = SeededRandom(seed: seed &+ UInt64(castings + 1))
        return characters.indices.map { i in
            if characters[i] == " " { return .space }
            let startsWord = i == 0 || characters[i - 1] == " "
            let lifespan = Hardness.lifespan(of: characters[i], startsWord: startsWord, using: &random)
            if let match = matches[i] { return glyphs[match] }
            return Glyph(
                mark: String(characters[i]),
                material: .plaster,
                resistance: wear + lifespan * Hardness.plasterStrength
            )
        }
    }
}

/// Fits surviving letters into a rewritten sentence.
enum Alignment {
    /// For each character, the index of the surviving glyph it lines up with.
    /// Keeps as many survivors as possible, in order. Ties go to the closest position.
    static func match(_ glyphs: [Glyph], to characters: [Character]) -> [Int?] {
        let bones: [(index: Int, key: String)] = glyphs.indices.compactMap { i in
            guard glyphs[i].survives, let mark = glyphs[i].mark?.first else { return nil }
            return (i, Hardness.folded(mark))
        }
        let keys = characters.map(Hardness.folded)
        var result = [Int?](repeating: nil, count: keys.count)
        guard !bones.isEmpty, !keys.isEmpty else { return result }

        // The closeness bonuses add up to less than 1, so they never outweigh one more match.
        let bonus = 1 / Double(min(bones.count, keys.count) + 1)
        func score(_ b: Int, _ k: Int) -> Double {
            let from = Double(bones[b].index) / Double(glyphs.count)
            let to = Double(k) / Double(keys.count)
            return 1 + bonus * (1 - abs(from - to))
        }

        var best = [[Double]](
            repeating: [Double](repeating: 0, count: keys.count + 1),
            count: bones.count + 1
        )
        for b in bones.indices.reversed() {
            for k in keys.indices.reversed() {
                best[b][k] = max(best[b + 1][k], best[b][k + 1])
                if bones[b].key == keys[k] {
                    best[b][k] = max(best[b][k], best[b + 1][k + 1] + score(b, k))
                }
            }
        }

        var b = 0, k = 0
        while b < bones.count && k < keys.count {
            if best[b][k] == best[b + 1][k] {
                b += 1
            } else if best[b][k] == best[b][k + 1] {
                k += 1
            } else {
                result[k] = bones[b].index
                b += 1
                k += 1
            }
        }
        return result
    }
}
