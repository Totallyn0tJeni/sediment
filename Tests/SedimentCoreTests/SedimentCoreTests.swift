import Foundation
import XCTest
@testable import SedimentCore

final class SedimentCoreTests: XCTestCase {
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let text = "We walked home along the river and nobody said a word."

    private func day(_ n: Double) -> Date { start.addingTimeInterval(n * 86_400) }

    private func layer(_ text: String, weight: Weight = .medium, seed: UInt64 = 7) -> Stratum {
        Stratum(text: text, mineral: .clay, weight: weight, buriedAt: start, seed: seed)!
    }

    private func surviving(_ s: Stratum) -> Int { s.glyphs.filter(\.survives).count }

    // MARK: Burying

    func testBlankTextCannotBeBuried() {
        XCTAssertNil(Stratum(text: " \n\t ", mineral: .clay, weight: .light, buriedAt: start, seed: 1))
    }

    func testTextIsTidiedAndLimited() {
        XCTAssertEqual(layer("  a \n\n b  ").transcript, "a b")
        XCTAssertEqual(layer(String(repeating: "x", count: 500)).glyphs.count, 140)
        XCTAssertEqual(layer(String(repeating: "x", count: 139) + " y").glyphs.count, 139)
    }

    func testEmojiAndAccentsStayWhole() {
        XCTAssertEqual(layer("Café 👩‍👩‍👧 été").transcript, "Café 👩‍👩‍👧 été")
    }

    // MARK: Decay

    func testVowelsGoBeforeConsonants() {
        var vowels = 0, consonants = 0
        for seed in 0..<50 {
            var s = layer("bababababa", seed: UInt64(seed))
            s.weather(by: 30)
            for g in s.glyphs where g.survives { if g.mark == "a" { vowels += 1 } else { consonants += 1 } }
        }
        XCTAssertGreaterThan(consonants, vowels * 2)
    }

    func testCrumbledLettersAreGoneFromTheSavedFile() throws {
        var s = layer(text)
        s.weather(by: 1_000_000)
        XCTAssertEqual(surviving(s), 0)
        XCTAssertTrue(s.glyphs.allSatisfy { $0.isSpace || $0.mark == nil })
        XCTAssertEqual(s.glyphs.filter(\.isSpace).count, 10)
        XCTAssertEqual(s.originalRemaining, 0)
        let json = String(decoding: try JSONEncoder().encode(s), as: UTF8.self)
        XCTAssertEqual(json.components(separatedBy: "\"mark\"").count - 1, 10)
    }

    func testManySmallVisitsAgeTheSameAsOneLongAbsence() {
        var often = Ground(now: start), once = often
        let a = layer(text), b = layer(text, seed: 8)
        for s in [a, b] { often.bury(s, now: start); once.bury(s, now: start) }
        for i in 1...200 { often.settle(to: day(Double(i) / 2)) }
        once.settle(to: day(100))
        XCTAssertEqual(often.strata.map(\.transcript), once.strata.map(\.transcript))
        XCTAssertEqual(often.strata[1].wear, once.strata[1].wear, accuracy: 1e-6)
    }

    func testClockGoingBackwardsChangesNothing() {
        var ground = Ground(now: start)
        ground.bury(layer(text), now: start)
        let before = ground
        ground.settle(to: day(-30))
        XCTAssertEqual(ground, before)
    }

    func testBurialShelters() {
        let old = layer(text)
        var bare = Ground(now: start), covered = bare
        bare.bury(old, now: start)
        covered.bury(old, now: start)
        for i in 0..<4 { covered.bury(layer("later", weight: .heavy, seed: UInt64(i)), now: start) }
        bare.settle(to: day(60))
        covered.settle(to: day(60))
        XCTAssertGreaterThan(surviving(covered[old.id]!), surviving(bare[old.id]!))
        XCTAssertGreaterThan(covered[old.id]!.wear, 0)
    }

    func testNewLayerDoesNotShelterRetroactively() {
        let old = layer(text)
        var ground = Ground(now: start)
        ground.bury(old, now: start)
        ground.bury(layer("later", weight: .heavy), now: day(10))
        XCTAssertEqual(ground[old.id]!.wear, 10, accuracy: 1e-9)
        XCTAssertEqual(ground.strata[0].wear, 0)
    }

    func testExposureCosts() {
        let s = layer(text)
        var ground = Ground(now: start)
        ground.bury(s, now: start)
        ground.expose(s.id)
        XCTAssertEqual(ground[s.id]!.wear, Ground.exposureCost)
    }

    func testSkippingTimeMatchesWaiting() {
        let s = layer(text)
        var waited = Ground(now: start), skipped = waited
        waited.bury(s, now: start)
        skipped.bury(s, now: start)
        waited.settle(to: day(30))
        skipped.skip(days: 30, now: start)
        XCTAssertEqual(waited[s.id]!.glyphs, skipped[s.id]!.glyphs)
        XCTAssertEqual(skipped[s.id]!.buriedAt, day(-30))
        XCTAssertEqual(skipped.lastSettled, start)
    }

    // MARK: Restoring

    func testPerfectRecallKeepsEverySurvivor() {
        var s = layer(text)
        s.weather(by: 40)
        let bones = surviving(s)
        XCTAssertGreaterThan(bones, 0)
        XCTAssertLessThan(bones, s.originalCount)
        s.restore(as: text)
        XCTAssertEqual(s.glyphs.filter { $0.material == .bone }.count, bones)
        XCTAssertEqual(s.transcript, text)
        XCTAssertEqual(s.castings, 1)
    }

    func testMisrememberingLosesWhatDoesNotFit() {
        var s = layer("cat")
        s.restore(as: "cot")
        XCTAssertEqual(s.glyphs.map(\.material), [.bone, .plaster, .bone])
        XCTAssertEqual(s.originalRemaining, 2.0 / 3.0, accuracy: 1e-9)
    }

    func testSurvivorKeepsItsOwnCaseAndAccent() {
        var s = layer("Été")
        s.restore(as: "ete")
        XCTAssertEqual(s.transcript, "Été")
        XCTAssertTrue(s.glyphs.allSatisfy { $0.material == .bone })
    }

    func testTiesGoToTheClosestPosition() {
        // The only survivor is the last letter, so it must land on the last "a".
        let glyphs = (0..<4).map {
            Glyph(mark: $0 == 3 ? "a" : nil, material: .bone, resistance: 1)
        }
        XCTAssertEqual(Alignment.match(glyphs, to: Array("aaaa")), [nil, nil, nil, 3])
    }

    func testFreshPlasterOutlastsTheCastingAndStaysPlaster() {
        var s = layer(text)
        s.weather(by: 5_000)
        s.restore(as: "something else entirely")
        s.weather(by: 1)
        XCTAssertEqual(surviving(s), s.glyphs.filter { !$0.isSpace }.count)
        s.restore(as: "something else entirely")
        XCTAssertEqual(s.originalRemaining, 0)
        XCTAssertEqual(s.castings, 2)
    }

    func testBlankRestorationIsIgnored() {
        var s = layer(text)
        let before = s
        s.restore(as: "  ")
        XCTAssertEqual(s, before)
    }

    // MARK: Surfacing

    private func groundWithLayers(_ count: Int) -> Ground {
        var ground = Ground(now: start)
        for i in 0..<count { ground.bury(layer(text, seed: UInt64(i)), now: start) }
        return ground
    }

    func testOnlyMemoriesAWeekOldSurface() {
        var ground = groundWithLayers(1)
        ground.settle(to: day(6.9))
        XCTAssertEqual(ground.fragments(now: day(6.9)), [])
        ground.settle(to: day(7))
        XCTAssertEqual(ground.fragments(now: day(7)).count, 1)
        XCTAssertEqual(Ground.withFoundLayer(now: start).fragments(now: start).count, 1)
    }

    func testFragmentIsAShortExcerpt() throws {
        for seed in 0..<30 {
            let s = layer(text, seed: UInt64(seed))
            let fragment = try XCTUnwrap(Fragment(of: s, overburden: 0, now: day(7)))
            let excerpt = fragment.glyphs.compactMap(\.mark).joined()
            XCTAssertEqual(excerpt.split(separator: " ").count, 4)
            XCTAssertTrue(text.contains(excerpt))
        }
        XCTAssertEqual(Fragment(of: layer("Rain"), overburden: 0, now: day(7))?.glyphs.count, 4)
    }

    func testNothingSurfacesOnceEverythingHasCrumbled() {
        var s = layer(text)
        s.weather(by: 1_000_000)
        XCTAssertNil(Fragment(of: s, overburden: 0, now: day(7)))
    }

    func testFragmentWearsAwayExactlyAsTheMemoryDoes() throws {
        var ground = groundWithLayers(3)
        ground.settle(to: day(10))
        let fragment = try XCTUnwrap(ground.fragments(now: day(10)).last)
        ground.settle(to: day(60))
        let later = try XCTUnwrap(ground[fragment.id]).glyphs
        let predicted = fragment.glyphs(at: day(60))
        XCTAssertNotEqual(predicted, fragment.glyphs)
        XCTAssertTrue(later.indices.contains { later[$0...].starts(with: predicted) })
        XCTAssertEqual(fragment.glyphs(at: day(1)), fragment.glyphs)
    }

    func testEveryFragmentSurfacesBeforeAnyRepeats() throws {
        var ground = groundWithLayers(5)
        ground.settle(to: day(8))
        let fragments = ground.fragments(now: day(8))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "America/Toronto"))
        let shown = (8..<13).compactMap { fragments.surfacing(on: day(Double($0)), calendar: calendar)?.id }
        XCTAssertEqual(Set(shown).count, 5)
        let morning = calendar.startOfDay(for: day(9))
        XCTAssertEqual(
            fragments.surfacing(on: morning, calendar: calendar),
            fragments.surfacing(on: morning.addingTimeInterval(80_000), calendar: calendar)
        )
        XCTAssertNil([Fragment]().surfacing(on: start))
    }

    func testFragmentLinksBackToItsMemory() throws {
        let fragment = try XCTUnwrap(Fragment(of: layer(text), overburden: 0, now: day(7)))
        XCTAssertEqual(Fragment.stratumID(from: fragment.url), fragment.id)
        XCTAssertNil(Fragment.stratumID(from: URL(string: "https://example.com/layer/\(fragment.id)")!))
        XCTAssertNil(Fragment.stratumID(from: URL(string: "sediment://layer/nonsense")!))
    }

    func testFragmentArchiveRoundTrip() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let archive = FragmentArchive(url: url)
        XCTAssertEqual(archive.load(), [])
        let fragments = Ground.withFoundLayer(now: start).fragments(now: start)
        archive.save(fragments)
        XCTAssertEqual(archive.load(), fragments)
    }

    // MARK: Everything else

    func testFoundLayerIsWornButLegible() throws {
        let found = try XCTUnwrap(Ground.withFoundLayer(now: start).strata.first)
        XCTAssertTrue(found.wasFound)
        XCTAssertTrue((0.3...0.8).contains(found.originalRemaining))
    }

    func testRemoveTakesOnlyThatLayer() {
        let a = layer("a"), b = layer("b")
        var ground = Ground(now: start)
        ground.bury(a, now: start)
        ground.bury(b, now: start)
        ground.remove(a.id, now: day(1))
        XCTAssertEqual(ground.strata.map(\.id), [b.id])
    }

    func testArchiveRoundTripAndSetAside() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let archive = GroundArchive(url: folder.appendingPathComponent("ground.json"))
        XCTAssertNil(try archive.load())

        var ground = Ground.withFoundLayer(now: start)
        ground.bury(layer(text, seed: .max), now: start)
        try archive.save(ground)
        XCTAssertEqual(try archive.load(), ground)

        try Data("nonsense".utf8).write(to: archive.url)
        XCTAssertThrowsError(try archive.load())
        try archive.setAside()
        XCTAssertNil(try archive.load())
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path).count, 1)
    }

    func testContourStaysInBounds() {
        for seed in 0..<100 {
            let contour = Contour(seed: UInt64(seed))
            for i in 0...100 { XCTAssertLessThanOrEqual(abs(contour.height(at: Double(i) / 100)), 1) }
        }
    }

    func testQuickSwipesLeaveNoHoles() {
        let end = CGPoint(x: 30, y: 40)
        let path = BrushField.path(from: .zero, to: end, spacing: 8)
        XCTAssertEqual(path.count, 7)
        XCTAssertEqual(path.last, end)
        var last = CGPoint.zero
        for point in path {
            XCTAssertLessThanOrEqual(hypot(point.x - last.x, point.y - last.y), 8.0001)
            last = point
        }
        XCTAssertEqual(BrushField.path(from: end, to: end, spacing: 8), [end])
    }

    func testBrushing() {
        var field = BrushField(columns: 10, rows: 10)
        XCTAssertTrue(field.brush(x: 0.5, y: 0.5, radiusX: 0.2, radiusY: 0.2))
        XCTAssertFalse(field.brush(x: 0.5, y: 0.5, radiusX: 0.2, radiusY: 0.2))
        XCTAssertFalse(field.brush(x: 5, y: 5, radiusX: 0.2, radiusY: 0.2))
        XCTAssertGreaterThan(field.progress, 0)
        field.clearAll()
        XCTAssertEqual(field.progress, 1)
    }
}
