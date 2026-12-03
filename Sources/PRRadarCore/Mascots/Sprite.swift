import Foundation

/// A cell in a sprite grid. One character per pixel in the source literals,
/// so a whole character is sixteen readable strings rather than a blob.
public enum Slot: Character, CaseIterable, Sendable {
    case outline = "k"
    case body    = "g"
    case shade   = "d"
    case light   = "w"
    case glass   = "v"
    case blush   = "p"
    /// Pancakes, and the only two slots with a hue of their own. The palette is
    /// otherwise greyscale plus `blush`, and the one coloured slot — `accent` —
    /// takes a live `Health` tint. Drawing batter in that would make the
    /// pancakes change colour with the mood, which is not what a pancake does.
    case batter  = "b"
    case syrup   = "s"

    // MARK: - Trophies
    //
    // The cast is drawn in greyscale so a mood can tint it; a trophy is the
    // opposite kind of picture. It has to be recognisable as *itself* across
    // fifty of them in one grid, and it has nothing to be tinted by — so the
    // colour is the drawing rather than a property of the moment.
    //
    // The three metals come in pairs. A tier is swapped by exchanging one pair
    // for another, which is what makes the ten/fifty/hundred/five-hundred
    // ladder read as one ladder instead of four unrelated pictures — see
    // `TrophyTier`.
    case gold        = "o"
    case goldShade   = "n"
    case silver      = "e"
    case silverShade = "m"
    case bronze      = "z"
    case bronzeShade = "x"
    /// A fourth pair, and the only one that is not a metal: the dark
    /// red-purple of a pair of torn trousers.
    ///
    /// Added for the Hulk, and added rather than approximated because the
    /// alternatives were both visibly wrong on a quarter of him. His maroons
    /// run from 0.145 luminance down to 0.038, and everything else fixed in
    /// this palette is either bright — `crimson` sits at 0.37, which previewed
    /// as salmon — or neutral-dark, which took the trousers to charcoal and
    /// left him green with grey shorts. A ramp can hold an arbitrary colour
    /// and his is spoken for by the green.
    ///
    /// A pair rather than one tone, following the metals above: the sheet
    /// draws a lit face and a shadow, and one maroon flattens the folds.
    case maroon      = "q"
    case maroonShade = "j"
    /// The motif hues. Deliberately few: a grid of fifty drawings each reaching
    /// for its own palette is a colour chart, not a set.
    case crimson = "r"
    case azure   = "u"
    case violet  = "y"
    case leaf    = "f"
    /// Interior linework, softer than `outline` — a 32-cell drawing needs a
    /// line *inside* the silhouette, and the full outline black closes shapes
    /// that were meant to stay open.
    case ink   = "t"
    /// Paper, engraving plates, the whites of things. Warm rather than
    /// `light`'s neutral, so a plaque does not read as a hole in the grid.
    case cream = "c"

    /// The only slot that takes a live colour. Everything else is fixed by the
    /// appearance; this one is `Health.tint`, which is what keeps a mascot and
    /// the count it sits next to from ever disagreeing.
    case accent  = "a"

    // MARK: - The 48-cell cast
    //
    // A second family, uppercase so a mascot literal is never read against a
    // trophy's. Six chassis rungs rather than the old three: at 48 cells a
    // surface is lit on one side and shaded on the other, and two tones
    // cannot carry that. These resolve against the *character's* own
    // `ChassisRamp` rather than the shared greyscale, which is what lets four
    // of them stand next to each other and not read as one machine in four
    // poses.
    case chassisDeep  = "D"
    case chassisShade = "S"
    case chassisMid   = "B"
    case chassisBase  = "H"
    case chassisLight = "W"
    /// Specular. Hand-placed only — the shading pass that bakes the other five
    /// is forbidden from inventing this one, because a highlight it decides on
    /// its own turns a soft edge into a hard white rim.
    case chassisSpec  = "X"

    case visor    = "V"
    /// Glass catching the light: bevels, glare, and whatever a beam is
    /// crossing right now.
    case visorLit = "U"
    case cheek    = "P"

    /// The accent at two lower strengths, for a trailing beam or a lamp
    /// between pulses. Blends of `Health.tint` rather than fixed colours, so a
    /// dimmed tell is still the same hue as the count beside it.
    case accentMid = "N"
    case accentDim = "M"

    /// True of the six rungs that a character's own ramp answers for.
    public var isChassis: Bool {
        switch self {
        case .chassisDeep, .chassisShade, .chassisMid,
             .chassisBase, .chassisLight, .chassisSpec: return true
        default: return false
        }
    }
}

public struct Point: Hashable, Sendable {
    public let x: Int
    public let y: Int
    public init(_ x: Int, _ y: Int) {
        self.x = x
        self.y = y
    }
}

/// A rectangular grid of slots, parsed once from string literals.
///
/// Indexing is by `Int`, not `String.Index`: the grid is read pixel by pixel on
/// every frame, and walking a `String` for each one is the kind of cost that
/// only shows up as a warm laptop.
public struct Sprite: Equatable, Sendable {
    public let width: Int
    public let height: Int
    /// Row-major, `nil` where the source had `.`.
    public private(set) var cells: [Slot?]

    /// Traps on malformed art rather than drawing it wrong. A sprite literal is
    /// source code, so a bad one is a compile-time mistake noticed at first run
    /// — and every literal in the app is built by the test suite.
    public init(_ rows: [String]) {
        precondition(!rows.isEmpty, "sprite has no rows")
        let w = rows[0].count
        precondition(rows.allSatisfy { $0.count == w },
                     "sprite rows disagree on width: \(rows.map(\.count))")
        width = w
        height = rows.count
        cells = rows.flatMap { row in
            row.map { character -> Slot? in
                if character == "." { return nil }
                guard let slot = Slot(rawValue: character) else {
                    preconditionFailure("unknown sprite slot '\(character)'")
                }
                return slot
            }
        }
    }

    /// Out of bounds reads as empty, so callers can probe neighbours without
    /// guarding every edge.
    public subscript(x: Int, y: Int) -> Slot? {
        get {
            guard x >= 0, y >= 0, x < width, y < height else { return nil }
            return cells[y * width + x]
        }
        set {
            precondition(x >= 0 && y >= 0 && x < width && y < height,
                         "write out of bounds at (\(x), \(y))")
            cells[y * width + x] = newValue
        }
    }

    /// Write that shrugs off the edges, for drawing code that works in the
    /// character's coordinates rather than the grid's — an eight-wide startled
    /// eye on a six-wide box legitimately reaches past it.
    public mutating func plot(_ x: Int, _ y: Int, _ slot: Slot) {
        guard x >= 0, y >= 0, x < width, y < height else { return }
        self[x, y] = slot
    }

    /// The same drawing facing the other way.
    ///
    /// Columns reversed and rows left alone, which is what "flip on the y
    /// axis" means: the axis is the vertical one and the figure turns about
    /// it. Nothing is re-shaded on the way — a traced figure is lit from
    /// wherever the artist lit it, and swapping its highlights to the other
    /// side would be repainting somebody's drawing rather than turning it
    /// round.
    ///
    /// Applied to the character alone and never to the furniture. The mood
    /// mark is a glyph and the counter chips are numbers, and a flipped `12`
    /// is not a number.
    /// `upright` is a patch that is turned back after the rest of the figure
    /// has turned — a numeral printed on the character, which reads as a
    /// mistake backwards however the rest of him is facing. Given in the
    /// *original* drawing's coordinates, because that is where it was
    /// measured.
    public func flipped(keeping upright: Mascot.Upright? = nil) -> Sprite {
        var out = self
        for y in 0..<height {
            for x in 0..<width {
                out.cells[y * width + x] = cells[y * width + (width - 1 - x)]
            }
        }
        guard let upright else { return out }
        // Where that patch has landed: a box at x..<x+w is now at
        // width-x-w..<width-x.
        let left = width - upright.x - upright.width
        for y in upright.y..<min(upright.y + upright.height, height) {
            for offset in 0..<upright.width {
                let from = left + upright.width - 1 - offset
                let to = left + offset
                guard (0..<width).contains(from), (0..<width).contains(to) else { continue }
                out.cells[y * width + to] = cells[y * width + (width - 1 - from)]
            }
        }
        return out
    }

    public var litPoints: [Point] {
        (0..<height).flatMap { y in
            (0..<width).compactMap { x in self[x, y] == nil ? nil : Point(x, y) }
        }
    }

    /// The sticker halo: every empty cell touching a lit one, including the
    /// ring just outside the grid. Drawn in a fixed near-white outside the dark
    /// outline, which is what lets one static treatment survive a desktop the
    /// app is not allowed to look at.
    public func halo() -> Set<Point> {
        var result: Set<Point> = []
        for y in -1...height {
            for x in -1...width where self[x, y] == nil {
                let touches = (-1...1).contains { dy in
                    (-1...1).contains { dx in self[x + dx, y + dy] != nil }
                }
                if touches { result.insert(Point(x, y)) }
            }
        }
        return result
    }
}
