import XCTest
@testable import PRRadarCore

/// The arrival banner's row of faces, once a shelf outgrew the strip.
final class CastCarouselTests: XCTestCase {

    // MARK: - How many fit

    func testTheRowShowsAsManyAsFitAndNeverMoreThanFour() {
        // A Retina drawer: Marvel's widest portrait is 109 cells at half
        // scale, so four of them fit the runway.
        XCTAssertEqual(CastCarousel.slots(width: 233, slot: 54.5), 4)
        // The same drawer at 1x, where the art cannot be drawn smaller than
        // a point a cell. Two, and that is the honest answer rather than
        // four overlapping ones.
        XCTAssertEqual(CastCarousel.slots(width: 233, slot: 109), 2)
        // Wide enough for six still shows four. The caption beside them is
        // what says where to go, and it stops being readable long before
        // the faces stop fitting.
        XCTAssertEqual(CastCarousel.slots(width: 2000, slot: 54.5),
                       CastCarousel.most)
    }

    /// Never nothing. A runway too narrow for one face is a drawer somebody
    /// has made very small, and one clipped face beats an empty strip with a
    /// caption pointing at it.
    func testTheRowAlwaysShowsSomebody() {
        XCTAssertEqual(CastCarousel.slots(width: 10, slot: 109), 1)
        XCTAssertEqual(CastCarousel.slots(width: 0, slot: 109), 1)
        XCTAssertEqual(CastCarousel.slots(width: 233, slot: 0), 1)
    }

    /// A cohort that fits does not move. The four drawn cohorts are still
    /// four characters each, and a carousel of four in four slots would be
    /// motion for its own sake.
    func testAShelfThatFitsHoldsStill() {
        XCTAssertFalse(CastCarousel.scrolls(count: 4, slots: 4))
        XCTAssertFalse(CastCarousel.scrolls(count: 2, slots: 4))
        XCTAssertTrue(CastCarousel.scrolls(count: 8, slots: 4))
        XCTAssertTrue(CastCarousel.scrolls(count: 3, slots: 2))
    }

    // MARK: - Where it is

    /// Most of a cycle is spent parked. The strip sits above the list
    /// somebody opened the drawer to read, so it has to be the thing you
    /// notice second.
    func testItRestsForMostOfEveryCycle() {
        let period = CastCarousel.dwell + CastCarousel.slide
        for tick in stride(from: 0.0, to: CastCarousel.dwell, by: 0.25) {
            XCTAssertEqual(CastCarousel.position(at: tick).slid, 0, accuracy: 1e-9,
                           "moving \(tick)s into a \(period)s cycle")
        }
        XCTAssertGreaterThan(CastCarousel.position(at: CastCarousel.dwell + 0.45).slid, 0)
    }

    /// It arrives. A slide that stops at 0.98 leaves every face permanently
    /// a sliver off its slot, which is exactly the drift this type exists to
    /// keep out of the view.
    func testEachSlideStartsAndFinishesWhereItShould() {
        let period = CastCarousel.dwell + CastCarousel.slide
        for cycle in 0..<5 {
            let base = Double(cycle) * period
            XCTAssertEqual(CastCarousel.position(at: base).step, cycle)
            XCTAssertEqual(CastCarousel.position(at: base).slid, 0, accuracy: 1e-9)
            let last = base + CastCarousel.dwell + CastCarousel.slide - 1e-6
            XCTAssertEqual(CastCarousel.position(at: last).step, cycle)
            XCTAssertEqual(CastCarousel.position(at: last).slid, 1, accuracy: 1e-3)
        }
    }

    /// And it only ever goes forwards.
    func testTheSlideNeverRunsBackwards() {
        var previous = -1.0
        var step = 0
        for tick in stride(from: 0.0, to: 40.0, by: 0.05) {
            let here = CastCarousel.position(at: tick)
            if here.step != step {
                step = here.step
                previous = -1
            }
            XCTAssertGreaterThanOrEqual(here.slid, previous, "at \(tick)s")
            previous = here.slid
        }
    }

    // MARK: - Who is in it

    /// One more than fits, because the row is mid-slide for part of every
    /// cycle and the extra is what is coming in at the trailing edge.
    func testTheRowDrawsOneMoreFaceThanItShows() {
        XCTAssertEqual(CastCarousel.faces(count: 8, slots: 4, step: 0), [0, 1, 2, 3, 4])
        XCTAssertEqual(CastCarousel.faces(count: 8, slots: 4, step: 1), [1, 2, 3, 4, 5])
    }

    func testItWrapsRatherThanRunningOut() {
        XCTAssertEqual(CastCarousel.faces(count: 8, slots: 4, step: 6), [6, 7, 0, 1, 2])
        XCTAssertEqual(CastCarousel.faces(count: 8, slots: 4, step: 8), [0, 1, 2, 3, 4])
        XCTAssertEqual(CastCarousel.faces(count: 8, slots: 4, step: -1), [7, 0, 1, 2, 3])
    }

    /// A shelf that fits is drawn whole, with no spare face on the end:
    /// nothing is coming in, because nothing is moving.
    func testAShelfThatFitsIsDrawnWhole() {
        XCTAssertEqual(CastCarousel.faces(count: 4, slots: 4, step: 3), [0, 1, 2, 3])
        XCTAssertEqual(CastCarousel.faces(count: 0, slots: 4, step: 0), [])
    }

    /// **The point of the whole thing**: everybody gets seen. The option
    /// this replaced showed the first four and left the other four off their
    /// own banner.
    func testEveryCharacterIsShownWithinOneLap() {
        let cast = Mascot.cohort(.marvel).map(\.id)
        XCTAssertGreaterThan(cast.count, 4, "Marvel should still be outgrowing the strip")
        var seen: Set<MascotID> = []
        for step in 0..<cast.count {
            for index in CastCarousel.faces(count: cast.count, slots: 4, step: step) {
                seen.insert(cast[index])
            }
        }
        XCTAssertEqual(seen, Set(cast),
                       "\(Set(cast).subtracting(seen)) never appear on their own banner")
    }
}
