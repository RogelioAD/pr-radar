import XCTest
@testable import PRRadarCore

final class BadgeSizingTests: XCTestCase {

    /// The shipping bounds: the smallest and largest real Dock tile sizes.
    let sizing = BadgeSizing(minimum: 28, maximum: 128)

    // MARK: - Caps

    func testClampsToTheBounds() {
        XCTAssertEqual(sizing.clamp(10), 28)
        XCTAssertEqual(sizing.clamp(48), 48)
        XCTAssertEqual(sizing.clamp(400), 128)
    }

    // MARK: - The character's own ceiling

    /// The Hulk is allowed twice as far up and no further down.
    ///
    /// Both halves matter. The ceiling is the joke; the floor staying put is
    /// what stops him also being draggable to half the size of everybody
    /// else, which is not the joke and would make him the one character who
    /// is hardest to see.
    func testARaisedCeilingLiftsOnlyTheTop() {
        let hulk = sizing.raised(by: 2)
        XCTAssertEqual(hulk.maximum, 256)
        XCTAssertEqual(hulk.minimum, sizing.minimum)
        XCTAssertEqual(hulk.clamp(200), 200, "the whole point is that 200 now fits")
        XCTAssertEqual(hulk.clamp(400), 256)
        XCTAssertEqual(hulk.clamp(10), 28)
    }

    /// A ceiling of 1 is the ordinary one, so the app can ask every character
    /// the same question rather than branching on who is showing.
    func testTheOrdinaryCeilingIsUnchangedByRaisingItByOne() {
        XCTAssertEqual(sizing.raised(by: 1).maximum, sizing.maximum)
        XCTAssertEqual(sizing.raised(by: 1).minimum, sizing.minimum)
    }

    /// Nobody shrinks the badge by claiming a ceiling below the shelf's. A
    /// fork writing `tileCeiling: 0.5` gets the normal ceiling, not half of
    /// one — the field raises a ceiling or does nothing.
    func testACeilingBelowOneIsIgnored() {
        XCTAssertEqual(sizing.raised(by: 0.5).maximum, sizing.maximum)
        XCTAssertEqual(sizing.raised(by: 0).maximum, sizing.maximum)
    }

    /// Dragging is bounded by whatever ceiling is in force, not by the
    /// shipping one — otherwise the corner grips and the slider would
    /// disagree about how big the Hulk goes.
    func testDraggingAHulkRunsToTheRaisedCeiling() {
        XCTAssertEqual(
            sizing.raised(by: 2).tileSize(from: 48, corner: .bottomRight,
                                          delta: CGPoint(x: 900, y: -900)),
            256)
    }

    func testDraggingPastALimitStopsThere() {
        XCTAssertEqual(
            sizing.tileSize(from: 48, corner: .bottomRight, delta: CGPoint(x: 900, y: -900)),
            128)
        XCTAssertEqual(
            sizing.tileSize(from: 48, corner: .bottomRight, delta: CGPoint(x: -900, y: 900)),
            28)
    }

    // MARK: - Direction

    /// Every corner has to grow when pulled away from the badge's centre, and
    /// shrink when pushed towards it. Deltas are in screen coordinates, y up.
    func testEachCornerGrowsWhenPulledOutward() {
        let outward: [(BadgeCorner, CGPoint)] = [
            (.topLeft, CGPoint(x: -10, y: 10)),
            (.topRight, CGPoint(x: 10, y: 10)),
            (.bottomLeft, CGPoint(x: -10, y: -10)),
            (.bottomRight, CGPoint(x: 10, y: -10)),
        ]
        for (corner, delta) in outward {
            XCTAssertEqual(sizing.tileSize(from: 48, corner: corner, delta: delta), 58,
                           "\(corner) should grow")
            let inward = CGPoint(x: -delta.x, y: -delta.y)
            XCTAssertEqual(sizing.tileSize(from: 48, corner: corner, delta: inward), 38,
                           "\(corner) should shrink")
        }
    }

    /// A diagonal drag moves the corner exactly as far as the hand. The
    /// averaging this relies on looks like a missing `sqrt(2)`; it is not, and
    /// the projection it is often mistaken for would run the badge out about
    /// 1.4x ahead of the pointer.
    func testDiagonalDragTracksTheHandOneToOne() {
        XCTAssertEqual(
            sizing.tileSize(from: 48, corner: .bottomRight, delta: CGPoint(x: 20, y: -20)),
            68)
    }

    /// Dragging along one axis only still resizes, at half rate — the square
    /// has to follow both axes and neither may be ignored.
    func testSingleAxisDragMovesAtHalfRate() {
        XCTAssertEqual(
            sizing.tileSize(from: 48, corner: .bottomRight, delta: CGPoint(x: 20, y: 0)),
            58)
    }

    // MARK: - Anchoring

    /// The corner opposite the one under the hand must not move. Everything
    /// else about the badge anchors bottom-right; a drag is the one case where
    /// that is wrong.
    func testOppositeCornerStaysStillForEveryCorner() {
        let frame = CGRect(x: 100, y: 200, width: 56, height: 64)
        let grown = CGSize(width: 76, height: 84)

        let topLeft = BadgeSizing.origin(dragging: .topLeft, in: frame, newSize: grown)
        XCTAssertEqual(CGPoint(x: topLeft.x + grown.width, y: topLeft.y),
                       CGPoint(x: frame.maxX, y: frame.minY),
                       "bottom-right holds")

        let topRight = BadgeSizing.origin(dragging: .topRight, in: frame, newSize: grown)
        XCTAssertEqual(topRight, CGPoint(x: frame.minX, y: frame.minY),
                       "bottom-left holds")

        let bottomLeft = BadgeSizing.origin(dragging: .bottomLeft, in: frame, newSize: grown)
        XCTAssertEqual(CGPoint(x: bottomLeft.x + grown.width, y: bottomLeft.y + grown.height),
                       CGPoint(x: frame.maxX, y: frame.maxY),
                       "top-right holds")

        let bottomRight = BadgeSizing.origin(dragging: .bottomRight, in: frame, newSize: grown)
        XCTAssertEqual(CGPoint(x: bottomRight.x, y: bottomRight.y + grown.height),
                       CGPoint(x: frame.minX, y: frame.maxY),
                       "top-left holds")
    }

    func testEveryCornerIsItsOppositesOpposite() {
        for corner in BadgeCorner.allCases {
            XCTAssertEqual(corner.opposite.opposite, corner)
            XCTAssertNotEqual(corner.opposite.isLeft, corner.isLeft)
            XCTAssertNotEqual(corner.opposite.isTop, corner.isTop)
        }
    }
}
