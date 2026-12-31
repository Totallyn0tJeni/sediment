import Foundation

/// Passes fragments from the app to its widget.
struct FragmentArchive {
    let url: URL

    init(url: URL) { self.url = url }

    #if os(iOS)
    /// The folder both can reach, or `nil` if the app group isn't set up.
    init?() {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "AppGroup") as? String,
              let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
        else { return nil }
        url = folder.appending(path: "fragments.json")
    }
    #endif

    func load() -> [Fragment] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Fragment].self, from: data)) ?? []
    }

    /// If the new fragments can't be saved, the old ones are deleted: better an empty widget than
    /// one that keeps showing a memory after it was removed.
    func save(_ fragments: [Fragment]) {
        var options: Data.WritingOptions = .atomic
        #if os(iOS)
        // Widgets are redrawn while the device is locked, when fully protected files can't be read.
        options.insert(.completeFileProtectionUntilFirstUserAuthentication)
        #endif
        do {
            try JSONEncoder().encode(fragments).write(to: url, options: options)
        } catch {
            try? FileManager.default.removeItem(at: url)
        }
    }
}
