import XCTest
@testable import PRRadarCore

/// Drawing the badge's character facing the other way.
final class FlipTests: XCTestCase {

    /// Columns reversed, rows untouched. "On the y axis" means the axis is
    /// the vertical one and the figure turns about it.
    func testAFlipReversesColumnsAndLeavesRowsAlone() {
        let sprite = Sprite(["kaw.", "..wk"])
        let flipped = sprite.flipped()
        XCTAssertEqual(flipped.width, sprite.width)
        XCTAssertEqual(flipped.height, sprite.height)
        for y in 0..<sprite.height {
            for x in 0..<sprite.width {
                XCTAssertEqual(flipped[x, y], sprite[sprite.width - 1 - x, y],
                               "(\(x), \(y))")
            }
        }
    }

    func testFlippingTwiceIsTheDrawingBack() {
        for mascot in Mascot.all {
            XCTAssertEqual(mascot.sprite.flipped().flipped(), mascot.sprite,
                           "\(mascot.name)")
        }
    }

    /// Nothing is lost or invented on the way. A flip that dropped a column
    /// would be a figure one cell narrower every time it was turned round.
    func testAFlipKeepsEveryCell() {
        for mascot in Mascot.all {
            let before = mascot.sprite.litPoints.count
            XCTAssertEqual(mascot.sprite.flipped().litPoints.count, before,
                           "\(mascot.name) loses cells when turned round")
        }
    }

    /// The traced shelf is drawn facing a particular way, so for them the
    /// flip actually does something — which is the half of this that matters,
    /// since they are the characters you would want to turn round.
    ///
    /// Not asserted of the drawn cast. `mirrored` records that the art was
    /// *authored* as half and reflected, not that the finished sprite is
    /// symmetric: the shading pass and each character's own details run
    /// after the reflection, so most of them are a little asymmetric and a
    /// few are very.
    func testTheTracedShelfActuallyTurnsRound() {
        for mascot in Mascot.all where !mascot.mirrored {
            XCTAssertNotEqual(mascot.sprite.flipped(), mascot.sprite,
                              "\(mascot.name) reads the same both ways")
        }
    }

    /// Only the character turns. A flipped `12` is not a number.
    func testTheCountsAndTheMarkAreNeverTurnedRound() {
        let plain = SpriteLayout.widget(mascot: .reed, style: Mood.alarmed.style,
                                        frame: 0, blink: false, reviews: 12,
                                        reviewHealth: .bad, readyToMerge: 3)
        let turned = SpriteLayout.widget(mascot: .reed, style: Mood.alarmed.style,
                                         frame: 0, blink: false, reviews: 12,
                                         reviewHealth: .bad, readyToMerge: 3,
                                         flipped: true)
        XCTAssertEqual(turned.width, plain.width)
        XCTAssertEqual(turned.height, plain.height)
        // The character is layer zero; everything after it is furniture and
        // has to come through untouched.
        XCTAssertNotEqual(turned.layers[0].sprite, plain.layers[0].sprite,
                          "the character did not turn round")
        XCTAssertEqual(turned.layers.count, plain.layers.count)
        for index in 1..<plain.layers.count {
            XCTAssertEqual(turned.layers[index].sprite, plain.layers[index].sprite,
                           "furniture layer \(index) was turned round with him")
            XCTAssertEqual(turned.layers[index].origin, plain.layers[index].origin,
                           "furniture layer \(index) moved")
        }
    }

    /// A cropped perch flips before it crops, so a character who says where
    /// his head is keeps pointing at it rather than at the columns his head
    /// used to be in.
    func testACroppedPortraitKeepsTheHeadInIt() {
        for mascot in Mascot.all where mascot.headBox != nil {
            let turned = SpriteLayout.perch(mascot: mascot, style: Mood.idle.style,
                                            frame: 0, blink: false,
                                            crop: mascot.headRows, flipped: true)
            XCTAssertFalse(turned.layers[0].sprite.litPoints.isEmpty,
                           "\(mascot.name) crops to nothing when turned round")
        }
    }

    /// A numeral printed on a character stays the right way round.
    ///
    /// Mr Fantastic is the only one, and he is the reason this exists: a
    /// mirrored four does not read as a costume seen from the other side, it
    /// reads as a bug — the same objection that keeps the counter chips out
    /// of the flip.
    func testAPrintedNumeralIsNotTurnedRoundWithHim() {
        let reed = Mascot.reed
        let upright = try! XCTUnwrap(reed.upright)
        let turned = reed.sprite.flipped(keeping: upright)
        let plain = reed.sprite

        // The emblem lands mirrored across the figure, and reads the same
        // way round as it started.
        let left = plain.width - upright.x - upright.width
        for y in upright.y..<(upright.y + upright.height) {
            for offset in 0..<upright.width {
                XCTAssertEqual(turned[left + offset, y],
                               plain[upright.x + offset, y],
                               "the four changed at (\(offset), \(y))")
            }
        }
        // And he did turn round everywhere else.
        XCTAssertNotEqual(turned, plain.flipped(), "the patch was not kept")
        XCTAssertNotEqual(turned, plain, "he did not turn round at all")
    }

    /// Nobody else claims one. It is a rectangle somebody measured, not a
    /// rule about art, so it should stay rare on purpose.
    func testOnlyTheCharacterWithANumeralOnHimHasAnUprightPatch() {
        let printed = Mascot.all.filter { $0.upright != nil }
        XCTAssertEqual(printed.map(\.id), [.reed],
                       "\(printed.map(\.name)) claim an upright patch")
    }

    /// The patch has to be inside the drawing, or it silently does nothing.
    func testAnUprightPatchIsInBounds() {
        for mascot in Mascot.all {
            guard let upright = mascot.upright else { continue }
            XCTAssertGreaterThanOrEqual(upright.x, 0, "\(mascot.name)")
            XCTAssertGreaterThanOrEqual(upright.y, 0, "\(mascot.name)")
            XCTAssertLessThanOrEqual(upright.x + upright.width,
                                     mascot.sprite.width, "\(mascot.name)")
            XCTAssertLessThanOrEqual(upright.y + upright.height,
                                     mascot.sprite.height, "\(mascot.name)")
        }
    }
}
