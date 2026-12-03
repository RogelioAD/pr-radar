import XCTest
@testable import PRRadarCore

/// The banner's whole job is to be seen once and then stop.
final class NewCastNoticeTests: XCTestCase {

    func testItAnnouncesTheNewestBuiltInCohort() {
        XCTAssertEqual(NewCastNotice.cohort, .marvel)
        XCTAssertEqual(NewCastNotice.visitors, [.spidey, .symbiote, .doom, .cyclops, .hulk, .thor, .ironman, .reed])
    }

    /// Never the custom shelf. A fork's own characters are not news to the
    /// fork that wrote them, and announcing them would put a banner in front
    /// of somebody every time they added one.
    func testItNeverAnnouncesTheCustomShelf() {
        XCTAssertNotEqual(NewCastNotice.cohort, .custom)
        XCTAssertFalse(NewCastNotice.visitors.contains { Mascot.named($0).cohort == .custom })
    }

    func testItShowsOnceAndThenStops() {
        XCTAssertTrue(NewCastNotice.shouldShow(acknowledged: nil))
        XCTAssertFalse(NewCastNotice.shouldShow(acknowledged: NewCastNotice.acknowledgement))
    }

    /// The regression this guards: a boolean "seen" flag would stay dismissed
    /// for ever, and the next cohort is news again.
    func testAnOlderAcknowledgementDoesNotSilenceANewerCohort() {
        XCTAssertTrue(NewCastNotice.shouldShow(acknowledged: MascotCohort.og.rawValue))
        XCTAssertTrue(NewCastNotice.shouldShow(acknowledged: MascotCohort.space.rawValue))
        XCTAssertTrue(NewCastNotice.shouldShow(acknowledged: MascotCohort.october2026.rawValue))
        XCTAssertTrue(NewCastNotice.shouldShow(acknowledged: MascotCohort.december2026.rawValue))
    }

    /// The other direction, and the one a removed cohort creates: somebody
    /// dismissed a banner for a shelf that is not in this build any more.
    /// They have seen a *later* announcement than the one left, so there is
    /// nothing to tell them.
    func testADismissedCohortThisBuildNoLongerShipsSilencesTheBanner() {
        XCTAssertFalse(NewCastNotice.shouldShow(acknowledged: "fantasticFour"))
    }

    /// Whoever it names has to be somebody the picker will actually offer.
    func testEveryCharacterNamedIsOneTheAppShips() {
        for id in NewCastNotice.visitors {
            XCTAssertTrue(Mascot.all.contains { $0.id == id }, "\(id) is announced but absent")
        }
    }

    /// A shelf with no line of its own is announced by its title, so the
    /// banner and the room it points at cannot disagree about what the group
    /// is called. Marvel is the exception and says so below.
    func testAShelfWithoutALineKeepsItsTitle() {
        for cohort in MascotCohort.shown where cohort != .marvel && cohort != .custom {
            XCTAssertNil(cohort.callToArms, "\(cohort) has grown a line of its own")
            XCTAssertNotNil(cohort.title, "\(cohort) has nothing to be announced by")
        }
    }

    func testNamesReadAsASentence() {
        XCTAssertEqual(NewCastNotice.names([.boo, .flit, .gourd, .rattle]),
                       "Boo, Flit, Gourd and Rattle")
        XCTAssertEqual(NewCastNotice.names([.boo, .flit]), "Boo and Flit")
        XCTAssertEqual(NewCastNotice.names([.boo]), "Boo")
        XCTAssertEqual(NewCastNotice.names([]), "")
    }

    /// The Marvel shelf announces itself with Cyclops's line rather than its
    /// own name, and the room still calls it Marvel.
    ///
    /// Both halves matter. The banner is seen once; the shelf heading is read
    /// every time somebody opens the room, and a joke wears out at very
    /// different rates in those two places.
    func testTheMarvelBannerBorrowsCyclopssLine() {
        XCTAssertEqual(NewCastNotice.cohort, .marvel)
        XCTAssertEqual(NewCastNotice.headline, "To me, my PRs!")
        XCTAssertEqual(MascotCohort.marvel.title, "Marvel")
    }

    /// Nobody else has one, so nobody else's banner changed.
    func testOnlyMarvelHasALineOfItsOwn() {
        let loud = MascotCohort.allCases.filter { $0.callToArms != nil }
        XCTAssertEqual(loud, [.marvel])
        for cohort in MascotCohort.allCases where cohort.callToArms == nil {
            XCTAssertNil(cohort.callToArms, "\(cohort)")
        }
    }

    /// Read out, the heading does not get a colon stapled onto its own
    /// exclamation mark.
    func testTheSpokenBannerDoesNotPunctuateTwice() {
        let spoken = NewCastNotice.announcement([.spidey, .reed])
        XCTAssertEqual(spoken,
                       "To me, my PRs! Spidey and Mr Fantastic. "
                       + "Pick one in the mascot room.")
        XCTAssertFalse(spoken.contains("!:"))
    }
}
