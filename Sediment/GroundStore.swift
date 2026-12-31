import Foundation
import Observation
import WidgetKit

/// Holds the ground on screen and saves every change before showing it.
@MainActor
@Observable
final class GroundStore {
    private(set) var ground: Ground
    /// True when the saved file exists but can't be read. Nothing is written until this is resolved.
    private(set) var isUnreadable = false
    var saveError: String?

    private let archive: GroundArchive

    init() {
        var folder = URL.applicationSupportDirectory.appending(path: "Ground")
        #if DEBUG
        // UI tests name a throwaway folder so they never touch real memories.
        if let name = ProcessInfo.processInfo.environment["TEST_GROUND"] {
            folder = URL.temporaryDirectory.appending(path: name)
        }
        #endif
        archive = GroundArchive(url: folder.appending(path: "ground.json"))
        ground = Ground(now: .now)
        load()
    }

    /// Tries the saved file again, for example after the device has been unlocked.
    func load() {
        do {
            if let saved = try archive.load() {
                ground = saved
            } else {
                commit(.withFoundLayer(now: .now))
            }
            isUnreadable = false
        } catch {
            isUnreadable = true
        }
    }

    func startOver() {
        do {
            try archive.setAside()
            load()
        } catch {
            saveError = error.localizedDescription
        }
    }

    /// Called whenever the app comes to the front.
    func settle() {
        // iOS can launch the app while the device is locked, when the file is still encrypted.
        if isUnreadable { load() }
        change { $0.settle(to: .now) }
    }

    /// Returns whether the memory was saved, so the caller knows if it can let go of the text.
    func bury(_ text: String, as mineral: Mineral, weight: Weight) -> Bool {
        guard let stratum = Stratum(
            text: text,
            mineral: mineral,
            weight: weight,
            buriedAt: .now,
            seed: .random(in: .min ... .max)
        ) else { return false }
        return change { $0.bury(stratum, now: .now) }
    }

    func expose(_ id: Stratum.ID) {
        change { $0.expose(id) }
    }

    func restore(_ id: Stratum.ID, as text: String) -> Bool {
        change { $0.restore(id, as: text) }
    }

    func remove(_ id: Stratum.ID) -> Bool {
        change { $0.remove(id, now: .now) }
    }

    #if DEBUG
    func skip(days: Double) {
        change { $0.skip(days: days, now: .now) }
    }
    #endif

    @discardableResult
    private func change(_ edit: (inout Ground) -> Void) -> Bool {
        guard !isUnreadable else { return false }
        var next = ground
        edit(&next)
        return commit(next)
    }

    @discardableResult
    private func commit(_ next: Ground) -> Bool {
        do {
            try archive.save(next)
            ground = next
            FragmentArchive()?.save(next.fragments(now: .now))
            WidgetCenter.shared.reloadAllTimelines()
            return true
        } catch {
            saveError = error.localizedDescription
            return false
        }
    }
}
