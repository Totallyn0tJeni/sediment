import Foundation

/// Everything that has been buried, newest first.
struct Ground: Codable, Equatable {
    /// Wear a memory takes when it is dug up and put back without being restored.
    static let exposureCost = 3.0
    private static let secondsPerDay = 86_400.0

    private(set) var strata: [Stratum]
    private(set) var lastSettled: Date

    init(now: Date) {
        strata = []
        lastSettled = now
    }

    /// New ground with one weathered layer in it, so there is something to dig on the first day.
    static func withFoundLayer(now: Date) -> Ground {
        var ground = Ground(now: now)
        if var found = Stratum(
            text: "Someone stood here before you and was sure they would remember all of it.",
            mineral: .quartz,
            weight: .heavy,
            buriedAt: now.addingTimeInterval(-60 * secondsPerDay),
            seed: 1859,
            wasFound: true
        ) {
            found.weather(by: 60)
            ground.strata = [found]
        }
        return ground
    }

    subscript(id: Stratum.ID) -> Stratum? {
        strata.first { $0.id == id }
    }

    /// Wear per day beneath `overburden`. Deep layers are sheltered but never quite safe.
    static func wearRate(under overburden: Int) -> Double {
        0.15 + 0.85 * exp(-Double(overburden) / 4)
    }

    /// How far a layer is squeezed by what lies above it, from 1 down to 0.55.
    static func compaction(under overburden: Int) -> Double {
        max(0.55, 1 / (1 + 0.05 * Double(overburden)))
    }

    /// The total weight above each layer, in the same order as `strata`.
    var overburdens: [Int] {
        var total = 0
        return strata.map { stratum in
            defer { total += stratum.weight.rawValue }
            return total
        }
    }

    /// Applies the time since the last visit. Does nothing if the clock has gone backwards.
    mutating func settle(to now: Date) {
        let days = now.timeIntervalSince(lastSettled) / Self.secondsPerDay
        guard days > 0 else { return }
        for (i, overburden) in overburdens.enumerated() {
            strata[i].weather(by: days * Self.wearRate(under: overburden))
        }
        lastSettled = now
    }

    mutating func bury(_ stratum: Stratum, now: Date) {
        settle(to: now)
        strata.insert(stratum, at: 0)
    }

    /// Air is hard on old things: looking without restoring costs a little.
    mutating func expose(_ id: Stratum.ID) {
        update(id) { $0.weather(by: Self.exposureCost) }
    }

    mutating func restore(_ id: Stratum.ID, as text: String) {
        update(id) { $0.restore(as: text) }
    }

    mutating func remove(_ id: Stratum.ID, now: Date) {
        settle(to: now)
        strata.removeAll { $0.id == id }
    }

    /// Ages everything as though `days` had passed.
    mutating func skip(days: Double, now: Date) {
        settle(to: now)
        let interval = days * Self.secondsPerDay
        for i in strata.indices { strata[i].buriedAt.addTimeInterval(-interval) }
        lastSettled = now.addingTimeInterval(-interval)
        settle(to: now)
    }

    private mutating func update(_ id: Stratum.ID, _ change: (inout Stratum) -> Void) {
        guard let i = strata.firstIndex(where: { $0.id == id }) else { return }
        change(&strata[i])
    }
}
