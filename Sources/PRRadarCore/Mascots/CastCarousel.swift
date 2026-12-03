import Foundation

/// The arrival banner's row of faces, when there are more of them than fit.
///
/// The strip was built when a cohort was four characters drawn at 48 cells,
/// and four of those are 192 points of a 440-point drawer. The traced shelf
/// broke both halves of that: it grows a character at a time rather than
/// arriving as a set, and its portraits are twice as wide — a traced figure
/// crops to its `headBox`, which is 96 to 109 columns against the drawn
/// cast's 48. Marvel at eight measures 388 points of row on a Retina display
/// and 776 on a 1× one, before the heading, the caption and the dismiss
/// button have asked for anything.
///
/// So the row shows as many as fit and walks along the cast, one face at a
/// time, wrapping. Everybody gets seen; nobody is cut in half.
///
/// The arithmetic is here rather than in the view because it is arithmetic,
/// and because a carousel that is wrong is wrong in ways a screenshot does
/// not show — a step that does not match the slot width drifts by a pixel a
/// cycle and is a mess four minutes later.
public enum CastCarousel {

    /// Seconds a face spends parked before the row moves on.
    ///
    /// Two. It was four, which made a lap of an eight-character shelf take
    /// forty seconds — long enough that somebody opening the drawer, reading
    /// the heading and closing it again would see the same four faces every
    /// time and never learn there were more. Two makes the lap twenty, which
    /// is still a pause rather than a flicker.
    public static let dwell: Double = 2

    /// Seconds the row spends moving between two of those.
    ///
    /// Under a second on purpose, and well under `dwell`: this sits above
    /// the list somebody opened the drawer to read, so it has to be the
    /// thing you notice second. Roughly a quarter of the cycle moving and
    /// three quarters still reads as a shelf being walked along rather than
    /// as a slideshow — so shortening the dwell shortens this with it,
    /// rather than leaving a quick step and a long wait.
    public static let slide: Double = 0.6

    /// The most faces the row will ever show at once.
    ///
    /// Four, because four is what the strip was drawn around and what a
    /// cohort used to be. More would fit on a wide display and would still
    /// be wrong: the caption beside them is what says where to go, and it
    /// stops being readable long before the faces stop fitting.
    public static let most = 4

    /// How many whole faces fit in `width`, at `slot` points each.
    ///
    /// Never zero. A runway too narrow for one face is a drawer somebody has
    /// made very small, and one face clipped is a better answer than an empty
    /// strip with a caption pointing at nothing.
    public static func slots(width: CGFloat, slot: CGFloat) -> Int {
        guard slot > 0 else { return 1 }
        return max(1, min(most, Int(width / slot)))
    }

    /// Whether the row has to move at all.
    public static func scrolls(count: Int, slots: Int) -> Bool { count > slots }

    /// Where the row is at `time`: which face leads, and how far it has slid
    /// towards the next one, as 0 to 1.
    ///
    /// Eased rather than linear, so it leaves and arrives rather than
    /// starting and stopping at full speed — and the easing is in here with
    /// the step so the two cannot disagree about where a face is.
    public static func position(at time: TimeInterval) -> (step: Int, slid: Double) {
        let period = dwell + slide
        let cycles = max(0, time) / period
        let step = Int(cycles.rounded(.down))
        let into = (cycles - Double(step)) * period
        guard into > dwell else { return (step, 0) }
        let raw = min(1, (into - dwell) / slide)
        // Ease in and out, which is the same curve `SwiftUI`'s `.easeInOut`
        // draws, written out so the view does not have to animate anything
        // and the test can check it.
        let eased = raw < 0.5
            ? 2 * raw * raw
            : 1 - pow(-2 * raw + 2, 2) / 2
        return (step, eased)
    }

    /// The cast indices to draw, in order, for a row of `slots` at `step`.
    ///
    /// One more than fits, because the row is mid-slide for part of every
    /// cycle and the extra is what is coming in at the trailing edge. Without
    /// it the last slot empties as the row moves and fills again when it
    /// stops, which reads as a character being dropped.
    public static func faces(count: Int, slots: Int, step: Int) -> [Int] {
        guard count > 0 else { return [] }
        guard count > slots else { return Array(0..<count) }
        let lead = ((step % count) + count) % count
        return (0...slots).map { (lead + $0) % count }
    }
}
