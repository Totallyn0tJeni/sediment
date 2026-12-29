import Foundation

/// Keeps the ground in a single file on this device.
struct GroundArchive {
    let url: URL

    /// Returns `nil` if nothing has been saved yet.
    func load() throws -> Ground? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(Ground.self, from: Data(contentsOf: url))
    }

    func save(_ ground: Ground) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        var options: Data.WritingOptions = .atomic
        #if os(iOS)
        options.insert(.completeFileProtection)
        #endif
        try JSONEncoder().encode(ground).write(to: url, options: options)
    }

    /// Moves an unreadable file out of the way without deleting it.
    func setAside() throws {
        let name = "unreadable-\(UUID().uuidString).json"
        try FileManager.default.moveItem(
            at: url,
            to: url.deletingLastPathComponent().appendingPathComponent(name)
        )
    }
}
