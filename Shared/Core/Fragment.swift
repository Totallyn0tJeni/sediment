import Foundation

/// A few consecutive words of an old memory, carrying enough to keep wearing away on their own.
/// This is all the widget is ever given.
struct Fragment: Codable, Equatable, Identifiable {
    static let wordLimit = 4
    /// Days a memory spends in the ground before any of it can surface.
    static let minimumAge = 7.0

    let id: Stratum.ID
    let seed: UInt64
    let mineral: Mineral
    let buriedAt: Date
    let wasFound: Bool
    let glyphs: [Glyph]
    let wear: Double
    let wearPerDay: Double
    let takenAt: Date

    /// Returns `nil` if the memory is too recent or nothing in it survives.
    init?(of stratum: Stratum, overburden: Int, now: Date) {
        let age = now.timeIntervalSince(stratum.buriedAt) / Ground.secondsPerDay
        guard stratum.wasFound || age >= Self.minimumAge else { return nil }

        let words = stratum.glyphs.split(whereSeparator: \.isSpace)
        let excerpts = (0...max(0, words.count - Self.wordLimit)).map { start in
            Array(words[start..<min(words.count, start + Self.wordLimit)].joined(separator: [Glyph.space]))
        }
        .filter { $0.contains(where: \.survives) }
        var random = SeededRandom(seed: stratum.seed)
        guard let excerpt = excerpts.randomElement(using: &random) else { return nil }

        id = stratum.id
        seed = stratum.seed
        mineral = stratum.mineral
        buriedAt = stratum.buriedAt
        wasFound = stratum.wasFound
        glyphs = excerpt
        wear = stratum.wear
        wearPerDay = Ground.wearRate(under: overburden)
        takenAt = now
    }

    /// What will be left on `date`.
    func glyphs(at date: Date) -> [Glyph] {
        let days = max(0, date.timeIntervalSince(takenAt) / Ground.secondsPerDay)
        return glyphs.map { glyph in
            var glyph = glyph
            glyph.crumble(at: wear + days * wearPerDay)
            return glyph
        }
    }

    /// The link that opens this memory in the app.
    var url: URL { URL(string: "sediment://layer/\(id.uuidString)")! }

    static func stratumID(from url: URL) -> Stratum.ID? {
        guard url.scheme == "sediment", url.host == "layer" else { return nil }
        return UUID(uuidString: url.lastPathComponent)
    }
}

extension [Fragment] {
    /// One fragment per calendar day, going through all of them before any repeats.
    func surfacing(on date: Date, calendar: Calendar = .current) -> Fragment? {
        let legible = filter { $0.glyphs(at: date).contains(where: \.survives) }
            .sorted { $0.seed < $1.seed }
        guard !legible.isEmpty else { return nil }
        let day = calendar.dateComponents([.day], from: .distantPast, to: calendar.startOfDay(for: date)).day ?? 0
        return legible[abs(day) % legible.count]
    }
}

extension Ground {
    func fragments(now: Date) -> [Fragment] {
        zip(strata, overburdens).compactMap { Fragment(of: $0, overburden: $1, now: now) }
    }
}
