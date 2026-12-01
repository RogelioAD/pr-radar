import XCTest
@testable import PRRadarCore

/// The store behind "tell me once".
///
/// The case that matters is the last one: the store full, the same payload
/// arriving on every poll, and nothing announcing itself twice. That is the bug
/// these tests exist for — a `Set` trimmed with `prefix` evicted by hash
/// position, which lands on a live key as readily as a dead one and lands on
/// the *same* live key every save, so one approval announced itself once a
/// minute for as long as the pull request stayed open.
final class SeenKeysTests: XCTestCase {

    func testRemembersWhatItWasGiven() {
        var seen = SeenKeys(cap: 10)
        XCTAssertTrue(seen.isEmpty)
        seen.remember(["a", "b"])
        XCTAssertTrue(seen.contains("a"))
        XCTAssertTrue(seen.contains("b"))
        XCTAssertFalse(seen.contains("c"))
    }

    func testKeepsInsertionOrderAndDropsDuplicates() {
        var seen = SeenKeys(cap: 10)
        seen.remember(["a", "b", "a"])
        XCTAssertEqual(seen.keys, ["a", "b"])
        seen.remember(["c"])
        XCTAssertEqual(seen.keys, ["a", "b", "c"])
    }

    func testTrimsTheOldestOnceOverCap() {
        var seen = SeenKeys(cap: 3)
        seen.remember(["a", "b", "c"])
        seen.remember(["d"])
        XCTAssertEqual(seen.keys, ["b", "c", "d"])
        XCTAssertFalse(seen.contains("a"))
    }

    /// A key handed over this round cannot be the one evicted, which is the
    /// promise the whole type is for.
    func testNeverEvictsAKeyFromThisRound() {
        var seen = SeenKeys(cap: 3)
        seen.remember(["a", "b", "c"])
        seen.remember(["x", "y", "z", "w"])
        for key in ["x", "y", "z", "w"] { XCTAssertTrue(seen.contains(key)) }
        XCTAssertEqual(seen.keys, ["x", "y", "z", "w"])
    }

    /// A still-visible key moves to the tail rather than ageing out underneath
    /// a run of newer ones.
    func testStillVisibleKeysAgeForward() {
        var seen = SeenKeys(cap: 3)
        seen.remember(["old", "a", "b"])
        seen.remember(["old", "c"])
        XCTAssertEqual(seen.keys, ["b", "old", "c"])
        seen.remember(["old", "d"])
        XCTAssertTrue(seen.contains("old"))
    }

    /// The reported bug, as a loop: a saturated store, a payload that does not
    /// change, and no second announcement of anything.
    func testASaturatedStoreAnnouncesNothingTwice() {
        let backlog = (0..<600).map { "old-\($0)" }
        let live = ["pr#1010:review:james", "pr#1010:review:samie"]

        var seen = SeenKeys(cap: 600)
        seen.remember(backlog)

        var announced: [String] = []
        for _ in 0..<50 {
            let fresh = live.filter { !seen.contains($0) }
            announced.append(contentsOf: fresh)
            seen.remember(live)
        }

        XCTAssertEqual(announced, live, "each approval announced exactly once")
    }
}
