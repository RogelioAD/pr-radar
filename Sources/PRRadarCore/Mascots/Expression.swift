import Foundation

extension Mascot {

    /// The glass this character has, as a bounding box, or nil for the one who
    /// has none.
    ///
    /// Derived from the art rather than declared, so moving a visor by a pixel
    /// cannot leave a beam sweeping the wrong rectangle.
    public var glassBounds: (origin: Point, width: Int, height: Int)? {
        var minX = Int.max, minY = Int.max, maxX = Int.min, maxY = Int.min
        for point in sprite.litPoints {
            guard let slot = sprite[point.x, point.y],
                  slot == .visor || slot == .visorLit else { continue }
            minX = min(minX, point.x); maxX = max(maxX, point.x)
            minY = min(minY, point.y); maxY = max(maxY, point.y)
        }
        guard minX <= maxX else { return nil }
        return (Point(minX, minY), maxX - minX + 1, maxY - minY + 1)
    }

    /// The rows the character actually occupies.
    ///
    /// The sweeps that travel the whole body need this rather than the grid's
    /// full height: a band walking 0..<48 spends a third of its cycle in the
    /// empty rows above and below a character, which reads as the animation
    /// stopping. Derived, so it cannot fall out of step with a redraw.
    public var litRows: ClosedRange<Int> {
        let ys = sprite.litPoints.map(\.y)
        return (ys.min() ?? 0)...(ys.max() ?? 0)
    }

    /// The rows a travelling band can actually light.
    ///
    /// Narrower than `litRows`, and the difference matters. A band only
    /// touches chassis and tell — it deliberately leaves the outline alone,
    /// because an outline that flashes stops reading as an edge. Plenty of
    /// silhouettes open and close on rows that are *nothing but* outline:
    /// Nimbus is a rounded cloud whose first three and last three rows are
    /// pure `k`, so a band parked there painted nothing at all and the sweep
    /// appeared to stop for a sixth of its cycle.
    public var sweepRows: ClosedRange<Int> { sweepRows(of: sprite) }

    /// The same, of whichever form is actually on screen.
    ///
    /// Taken off `sprite` unconditionally this was wrong the moment a
    /// character had two forms: a figure that grows a flame when it powers
    /// up occupies rows its own civilian drawing does not, and a band
    /// confined to the civilian rows stops a third of the way down the one
    /// being drawn.
    public func sweepRows(of grid: Sprite) -> ClosedRange<Int> {
        let ys = grid.litPoints.filter {
            guard let slot = grid[$0.x, $0.y] else { return false }
            return slot.isChassis || isTell(slot)
        }.map(\.y)
        guard let low = ys.min(), let high = ys.max() else {
            let all = grid.litPoints.map(\.y)
            return (all.min() ?? 0)...(all.max() ?? 0)
        }
        return low...high
    }

    /// The character with a mood applied and one frame of its own idling.
    ///
    /// Order matters and is the argument. The tic runs first because it moves
    /// parts of the body the eyes sit on; the eyes are drawn next; the sweep
    /// runs last so the beam passes *over* a lit eye and flares it, rather
    /// than under it where the eye would swallow the beam whole.
    public func frame(eyes pattern: EyePattern,
                      frame: Int = 0,
                      sweeping: Bool = false,
                      breath: Breath = .steady,
                      powered: Bool = false) -> Sprite {
        var grid = art(powered: powered)
        let face = face(powered: powered)
        // Where the lamps are, read off the art *before* the idle runs.
        //
        // Taken afterwards this misses some of them, and in a way that only
        // shows on one character: Pine's twinkle flares a quarter of his
        // bulbs to `light`, which is not an accent rung and so is not a tell
        // cell any more. A blink that asked the grid which cells were lit
        // therefore put out three bulbs in four and left the rest burning.
        let lamps = face.eyes.isEmpty
            ? grid.litPoints.filter { isTell(grid[$0.x, $0.y]) } : []
        tic(&grid, frame: frame, breath: breath)
        if breathes { breathe(&grid, frame: frame, breath: breath) }
        if face.eyes.isEmpty {
            unlit(&grid, lamps: lamps, pattern: pattern)
        } else {
            for box in face.eyes {
                drawEye(&grid, at: box, size: face.size, pattern: pattern)
            }
        }
        if sweeping { sweep(&grid, frame: frame) }
        return grid
    }

    // MARK: - Eyes

    /// What a character with no face does where everybody else's eyes are
    /// drawn.
    ///
    /// The pattern still has to land somewhere. A sprite with no eye boxes
    /// and nothing in its place is a character that looks identical awake
    /// and asleep — which is not "a mascot without eyes", it is a mascot
    /// that has stopped responding to the thing every other one responds to.
    ///
    /// So it lands on the tell. For the tree that is literally right: the
    /// lights are the face, so the lights go out when a face would close,
    /// flare when one would widen, and go dark off the character's own ramp
    /// for the state that draws everybody else's eyes as crosses.
    private func unlit(_ grid: inout Sprite, lamps: [Point], pattern: EyePattern) {
        // A tell that is a drawing moves along the rungs instead of being
        // painted one of them. See `Mascot.shadedTell` — and note that
        // `dead` is deliberately not on this path: lights off is lights off,
        // and a flame shifted two steps is still a flame.
        if shadedTell, pattern != .dead {
            let steps: Int
            switch pattern {
            case .open:   return
            case .wide:   steps = -1
            case .glance: steps = 1
            case .shut:   steps = 2
            case .dead:   return
            }
            for point in lamps { shiftTell(&grid, point, by: steps) }
            return
        }
        let tone: Slot?
        switch pattern {
        case .open:   tone = nil
        case .wide:   tone = flare
        case .glance: tone = .accentMid
        case .shut:   tone = .accentDim
        // Not dim but *off*, in a rung of the body — the one state where the
        // lights are not lit at all rather than lit low.
        case .dead:   tone = .chassisShade
        }
        guard let tone else { return }
        for point in lamps { grid.plot(point.x, point.y, tone) }
    }

    /// The three accent strengths, brightest first. One list so the passes
    /// that step along them cannot disagree about the order.
    static let tellRungs: [Slot] = [.accent, .accentMid, .accentDim]

    /// Move one tell cell along those rungs, keeping what the art drew there.
    ///
    /// Clamped rather than wrapped, which is the whole point: wrapped, a dim
    /// rim cell lands on the brightest rung and a bright spine cell on the
    /// dimmest, and the drawing turns inside out. Clamped, the order the
    /// artwork established survives every pass that touches it.
    func shiftTell(_ grid: inout Sprite, _ point: Point, by steps: Int) {
        guard let drawn = grid[point.x, point.y],
              let rung = Mascot.tellRungs.firstIndex(of: drawn) else { return }
        grid.plot(point.x, point.y,
                  Mascot.tellRungs[min(2, max(0, rung + steps))])
    }

    private func drawEye(_ grid: inout Sprite, at box: Point, size: Int? = nil,
                         pattern: EyePattern) {
        let n = size ?? eyeSize
        switch pattern {
        case .open, .wide:
            // Startled is the same lens one pixel bigger all round, not a
            // different drawing — an eye that changes shape when surprised
            // reads as a different character.
            let pad = pattern == .wide ? 1 : 0
            let m = n + pad * 2
            // Corners come off a lens to round it, but a two-cell eye is
            // four corners and nothing else — cut, it draws no pupil at
            // all, and the character stares out of the art's own sockets
            // while the blink does nothing. Below three cells there is no
            // roundness to find.
            let cut = m < 3 ? 0 : max(1, m / 4)
            for j in 0..<m {
                for i in 0..<m where !isCorner(i, j, of: m, cut: cut) {
                    grid.plot(box.x - pad + i, box.y - pad + j, eyeInk)
                }
            }
            // The catchlight, which never covers the middle of the lens.
            //
            // It could not, while the smallest eye in the cast was four
            // cells: the highlight sits at (1, 1) and the centre of a
            // four-cell box is (2, 2). At three cells they are the same
            // cell, and the eye comes back with a white pupil — which is a
            // blind eye, and which the mood test catches by reading exactly
            // that cell. Guarded rather than resized, so every eye already
            // drawn keeps the highlight it has.
            let g = max(2, n / 3)
            for j in 0..<(g - 1) {
                for i in 0..<g where i + 1 < n && j + 1 < n
                                  && !(i + 1 == n / 2 && j + 1 == n / 2) {
                    grid.plot(box.x + 1 + i, box.y + 1 + j, .light)
                }
            }
        case .shut:
            // Overhangs the box by a pixel each side: a closed lid is wider
            // than the eye it covers.
            let mid = n / 2
            for i in -1...n {
                grid.plot(box.x + i, box.y + mid, eyeInk)
                grid.plot(box.x + i, box.y + mid + 1, eyeInk)
            }
        case .glance:
            let off = n / 3
            for j in 1..<(n - 1) {
                for i in off..<n { grid.plot(box.x + i, box.y + j, eyeInk) }
            }
            grid.plot(box.x + off + 1, box.y + 2, .light)
        case .dead:
            for i in 0..<n {
                grid.plot(box.x + i, box.y + i, eyeInk)
                grid.plot(box.x + i + 1, box.y + i, eyeInk)
                grid.plot(box.x + n - 1 - i, box.y + i, eyeInk)
                grid.plot(box.x + n - i, box.y + i, eyeInk)
            }
        }
    }

    private func isCorner(_ i: Int, _ j: Int, of n: Int, cut: Int) -> Bool {
        i + j < cut || (n - 1 - i) + j < cut
            || i + (n - 1 - j) < cut || (n - 1 - i) + (n - 1 - j) < cut
    }

    // MARK: - Idling

    /// The small thing each character does whatever the mood is, so nobody is
    /// ever perfectly still.
    private func tic(_ grid: inout Sprite, frame: Int, breath: Breath) {
        let f = abs(frame)
        switch id {
        case .blip:
            let lit: Slot = f % 8 < 4 ? .accent : .accentDim
            repaintAccent(&grid, x: 20..<28, y: 1..<5, with: lit)
        case .scoot:
            // A glare crossing the visor on the diagonal, which is what a
            // curved faceplate does under a moving light.
            let gx = 10 + (f * 2) % 34
            for i in 0..<11 where grid[gx - i, 11 + i] == .visor {
                grid.plot(gx - i, 11 + i, .visorLit)
            }
        case .wobble:
            // Six hull lights, one lit at a time, going round. This is the
            // rotation a radar actually is, and it is his whole tell.
            let on = (f / 2) % 6
            for (index, x0) in [2, 9, 16, 29, 36, 43].enumerated() {
                for y in 23..<26 {
                    for x in x0..<(x0 + 3) where grid[x, y] == .accent || grid[x, y] == .accentDim {
                        grid.plot(x, y, index == on ? .accent : .accentDim)
                    }
                }
            }
        case .bloop:
            // Antennae lean together rather than independently: two stalks
            // waving out of phase reads as broken, not alive.
            let lean = [0, 1, 1, 0, -1, -1][f % 6]
            if lean != 0 {
                let row = (0...8).map { y in (0..<grid.width).map { grid[$0, y] } }
                for y in 0...8 {
                    for x in 0..<grid.width {
                        let from = x - lean
                        grid[x, y] = (from >= 0 && from < grid.width) ? row[y][from] : nil
                    }
                }
            }
            let pulse: Slot = f % 6 < 3 ? .accent : .accentDim
            repaintAccent(&grid, x: 0..<grid.width, y: 0..<4, with: pulse)

        case .boo:
            // The hem drifts, the way a sheet does. Only the bottom eight
            // rows move: shifting the whole of him is a slide across the
            // badge rather than a character standing still and billowing.
            let drift = [0, 1, 1, 0, -1, -1][f % 6]
            if drift != 0 { shift(&grid, rows: 39..<grid.height, by: drift) }
            repaintAccent(&grid, x: 0..<grid.width, y: 39..<grid.height,
                          with: f % 4 < 2 ? .accent : .accentDim)

        case .flit:
            // The ears swivel, which is the one thing a bat is always doing.
            let turn = [0, 0, 1, 1, 0, 0, -1, -1][f % 8]
            if turn != 0 { shift(&grid, rows: 2..<11, by: turn) }

        case .gourd:
            // The candle. Never fully out and never steady: two rungs of
            // guttering, which is what a flame behind a carving looks like.
            let flame: Slot = [Slot.accent, .accent, .accentMid, .accent,
                               .accentDim, .accentMid][f % 6]
            repaintAccent(&grid, x: 0..<grid.width, y: 0..<grid.height, with: flame)

        case .rattle:
            // His jaw. Two rows, so it reads as chattering rather than as the
            // whole skull nodding.
            if f % 4 < 2 { shift(&grid, rows: 20..<24, by: 0, down: 1) }

        case .pine:
            // The string twinkles, and the star pulses over the top of it.
            //
            // Which bulb is lit comes off where the bulb is as well as off
            // the frame, which is the whole of the difference between a
            // string of lights and a tree that flashes. `repaintAccent` is
            // no use here for exactly that reason: it takes a rectangle and
            // paints every tell cell in it the same tone, and every tell
            // cell on this character is a bulb.
            let star: Slot = f % 8 < 4 ? .accent : .accentMid
            for point in grid.litPoints where isTell(grid[point.x, point.y]) {
                // The topper is one object and pulses as one. Diced by the
                // same rule as the bulbs it came back as four flickering
                // fragments rather than a star.
                guard point.y >= 8 else {
                    grid.plot(point.x, point.y, star)
                    continue
                }
                // Four phases, and none of them `accentDim`. His body is a
                // dark spruce by design, and the dim rung is the accent
                // blended most of the way into whatever is behind it — so a
                // bulb parked there is a bulb nobody can see, on the one
                // character whose entire readout is bulbs. The string runs
                // between full and bright instead, which is also what a
                // string of lights with a couple of blown-out ones does.
                let phase = (point.x / 4 + point.y / 6 + f) % 4
                grid.plot(point.x, point.y,
                          phase == 0 ? .light
                        : phase == 3 ? .accentMid : .accent)
            }

        case .pebble:
            // The head tips, which is the whole of what a penguin standing
            // still does. Down to row 21, so the scarf stays where it was
            // wound rather than travelling with him.
            let tip = [0, 0, 1, 1, 0, 0, -1, -1][f % 8]
            if tip != 0 { shift(&grid, rows: 0..<22, by: tip) }
            repaintAccent(&grid, x: 0..<grid.width, y: 22..<38,
                          with: f % 8 < 4 ? .accent : .accentDim)

        case .dasher:
            // The ears flick. Taken as a band across the whole head rather
            // than as two patches, because the ears are not a separate thing
            // in the art — they are the widest rows of it.
            let flick = [0, 0, 1, 1, 0, 0, -1, -1][f % 8]
            if flick != 0 { shift(&grid, rows: 19..<27, by: flick) }
            repaintAccent(&grid, x: 0..<grid.width, y: 35..<42,
                          with: f % 6 < 3 ? .accent : .accentDim)

        case .nick:
            // The pom nods. One row, and only the top nine: a hat that
            // travelled further than that would leave his head behind it.
            if f % 8 < 4 { shift(&grid, rows: 0..<10, by: 0, down: 1) }
            repaintAccent(&grid, x: 0..<grid.width, y: 30..<40,
                          with: f % 10 < 5 ? .accent : .accentDim)

        // The original cast. Each keeps the one thing it always did — these
        // are the idles the 16-cell art was drawn around, at three times the
        // coordinates.
        case .pip:
            repaintAccent(&grid, x: 18..<30, y: 0..<6,
                          with: f % 8 < 4 ? .accent : .accentDim)

        case .byte:
            // The ears, which is the whole of him. They twitch rather than
            // blink: dark eyes leave nothing else on his face to move.
            let twitch = [0, 0, 1, 1, 0, 0, -1, -1][f % 8]
            if twitch != 0 { shift(&grid, rows: 0..<12, by: twitch) }

        case .widget:
            // The power LED only. The mouth bar is the tell you read, and a
            // mouth that flashes reads as a fault rather than as a face.
            repaintAccent(&grid, x: 30..<42, y: 27..<30,
                          with: f % 6 < 3 ? .accent : .accentDim)

        case .spidey, .symbiote, .doom, .cyclops, .hulk, .thor, .reed:
            // The tell, pinging outward from wherever it radiates. A wave
            // rather than a flat pulse: what is nearest the source brightens
            // first and the far edge last, which is the direction the thing is
            // supposed to travel. It is also the whole of their idle — these
            // are traced art and do not move otherwise, so if this stopped,
            // they would be posters.
            //
            // Hulk is the one where it travels in two places at once: his
            // origin is the belt, so the wave crosses the band and reaches
            // his teeth a beat later, up and across the chest. That is a
            // consequence of the tell being in two places rather than
            // anything arranged, and it reads as him winding up.
            //
            // Cyclops gets it for free and most literally of them. His
            // origin is the visor and his tell is a beam leaving it in a
            // straight line, so the wave this draws is the blast travelling —
            // which is what the rest are borrowing the look of.
            //
            // Iron Man is not here. He has two tells doing two different
            // things and gets his own idle below.
            let origin = Mascot.tellOrigin(id)
            for point in grid.litPoints where isTell(grid[point.x, point.y]) {
                let dx = Double(point.x - origin.x), dy = Double(point.y - origin.y)
                let step = Int((dx * dx + dy * dy).squareRoot() / 4)
                let phase = (((step - f / 2) % 3) + 3) % 3
                // A drawn tell takes the phase as a lift, the way it does in
                // the blink and the sweep. Mr Fantastic is the one it matters
                // for here: his origin is the middle of his own badge, so
                // every cell of it shares a step and the assigning version
                // painted all 111 of them one tone — a plain coloured circle
                // with the four gone out of it. See `Mascot.shadedTell`.
                guard !shadedTell else {
                    shiftTell(&grid, point, by: [0, 1, -1][phase])
                    continue
                }
                grid.plot(point.x, point.y,
                          [Slot.accent, .accentMid, .accentDim][phase])
            }

        case .ironman:
            // **Two tells with two jobs, so two idles.** He is the only one
            // who needs the split, and the jets are why.
            //
            // The reactor is a lamp, and it pulses like the rest of the
            // shelf's: the outward wave, which on a 29-cell patch is simply a
            // pulse. The jets are fire, and fire does not pulse in rings.
            //
            // Painted by distance they came out *flat*. That pass assigns a
            // tone from the step count alone, so it overwrites whatever the
            // cell was drawn in — and 620 of these cells were drawn with a
            // white-hot spine, a body and a dim rim, which is the whole of
            // what makes thirty rows of one hue read as fire rather than as a
            // shape. Every bit of it went on the floor, and on a tell this
            // large the result is a cut-out.
            //
            // So the flames **keep the rung they were drawn in** and a band
            // travels down them instead, lifting one step either way. Down
            // rather than out, because that is the direction a jet goes.
            // Clamped rather than wrapped: wrapped, a rim cell lands on the
            // brightest rung and a spine cell on the dimmest, and the flame
            // turns inside out three times a second — it came back looking
            // like crumpled foliage. Clamped, the spine can dim but never go
            // dark and the rim can warm but never beat the spine, so the
            // shading survives every frame of the flicker.
            let origin = Mascot.tellOrigin(id)
            let rungs = Mascot.tellRungs
            for point in grid.litPoints {
                guard let drawn = grid[point.x, point.y],
                      rungs.contains(drawn) else { continue }
                // The reactor is the only tell above the portrait crop; the
                // jets are the only thing below it. Split there rather than
                // on a row written down twice.
                guard point.y >= headRows else {
                    let dx = Double(point.x - origin.x), dy = Double(point.y - origin.y)
                    let step = Int((dx * dx + dy * dy).squareRoot() / 4)
                    let phase = (((step - f / 2) % 3) + 3) % 3
                    grid.plot(point.x, point.y, rungs[phase])
                    continue
                }
                // Three rows to a band, moving one band every other frame —
                // the cadence the rest of the shelf's wave travels at.
                //
                // **Offset per column before the band is worked out**, which
                // is the difference between fire and a barcode. Taken off the
                // row alone the band is a ruler-straight stripe the full
                // width of the plume, and two of them crossing a jet reads as
                // a segmented tube. Shifting each column by up to two rows
                // first breaks the stripe into chevrons that run down the
                // flame, which is what a lick is. The table is twelve long
                // against a band of three so it does not line up with itself,
                // and it is read off the absolute column so the two jets are
                // never in step.
                let ripple = Mascot.lick[point.x % Mascot.lick.count]
                let band = (((((point.y + ripple) / 3) - f / 2) % 3) + 3) % 3
                shiftTell(&grid, point, by: [0, 1, -1][band])
            }

        case .nimbus:
            repaintAccent(&grid, x: 0..<grid.width, y: 23..<28,
                          with: f % 10 < 5 ? .accent : .accentDim)

        default:
            // A character this build does not know — a fork's own. It keeps
            // its bob and its sweep and simply has no idle of its own, which
            // is a thing to add rather than a reason not to compile. Every
            // built-in having one is pinned by a test.
            break
        }
    }

    /// One cell of flame, before it is placed: where it goes and what it is
    /// drawn in. `y` is measured from the top of the art and is *allowed*
    /// to run past the bottom of it — see `flameOverflow`.
    struct Spark {
        let x: Int
        let y: Int
        let tone: Slot
    }

    /// The flame for one frame, cell by cell: the breath's drawing, stamped
    /// centred under the jaw. Shared by the part that lands on the art and
    /// the part that does not, so the two cannot disagree about where the
    /// fire is.
    func sparks(frame: Int, breath: Breath) -> [Spark] {
        var rows = breath.rows
        guard !rows.isEmpty else { return [] }

        // The tip guts. One row on and off the end reads as fire; more than
        // that reads as the state itself changing, which would make the one
        // honest readout on the badge a liar. The dying one is allowed to
        // move further, because being unsteady is what it is saying.
        let f = abs(frame)
        let trim = breath == .gutter ? [0, 1, 0, 2, 1, 0][f % 6]
                                     : [0, 1, 0, 0][f % 4]
        rows.removeLast(min(trim, rows.count - 1))

        // And the root of it dips. The tip flicker above is not enough on
        // its own: his jaw is four rows off the bottom of the art, so all
        // but the first rows of any flame are overflow, and a flicker that
        // only moved the tip left the badge itself perfectly still. The
        // dying one dips through all three strengths, because unsteadiness
        // is the whole of what it is saying.
        let dip = breath == .gutter ? [0, 1, 2, 0, 2, 1][f % 6]
                                    : [0, 0, 1, 0][f % 4]

        let lip = flameLip
        let left = sprite.width / 2 - (rows[0].count / 2)
        var out: [Spark] = []
        for (step, row) in rows.enumerated() {
            for (i, ch) in row.enumerated() {
                var tone: Slot
                switch ch {
                case "a": tone = .accent
                case "N": tone = .accentMid
                case "M": tone = .accentDim
                default:  continue
                }
                if step < 2 {
                    for _ in 0..<dip { tone = cooler(tone) }
                }
                let x = left + i
                guard x >= 0 && x < sprite.width else { continue }
                out.append(Spark(x: x, y: lip + step, tone: tone))
            }
        }
        return out
    }

    /// The flame, painted per frame instead of drawn into the sprite.
    ///
    /// Only the coal in his throat is in the art. A baked flame cannot be
    /// taken away again for `.out`, and the length of the fire *is* the
    /// state readout — see `Breath`.
    ///
    /// Over whatever is already there, which can only be his lower jaw: the
    /// flame never starts above the lip, and the lip is under the coal.
    /// Fire out of a mouth passes in front of the jaw it came through.
    private func breathe(_ grid: inout Sprite, frame: Int, breath: Breath) {
        for spark in sparks(frame: frame, breath: breath)
        where spark.y >= 0 && spark.y < grid.height {
            grid.plot(spark.x, spark.y, spark.tone)
        }
    }

    /// The flame that falls past the bottom of the art, as a sprite of its
    /// own for the layout to place underneath.
    ///
    /// This is the whole reason the fire is not clipped to the character's
    /// own 48 rows. A blast is longer than the room under his jaw, and the
    /// choice is to shorten the fire or to let it out of the frame —
    /// shortening it is the one thing that cannot happen, because the
    /// length is the readout. The layout reserves `overflowRows` under him
    /// whether he is breathing or not, for the same reason a perch reserves
    /// the mark gutter: a block that grows and shrinks with the mood
    /// reflows the badge every time the state changes.
    public func flameOverflow(frame: Int, breath: Breath) -> Sprite? {
        let room = overflowRows
        guard room > 0 else { return nil }
        let past = sparks(frame: frame, breath: breath)
            .filter { $0.y >= sprite.height && $0.y - sprite.height < room }
        guard !past.isEmpty else { return nil }

        var grid = Sprite(Array(repeating: String(repeating: ".", count: sprite.width),
                                count: room))
        for spark in past {
            grid.plot(spark.x, spark.y - sprite.height, spark.tone)
        }
        return grid
    }

    /// One strength down the accent ramp, and no further.
    private func cooler(_ slot: Slot) -> Slot {
        switch slot {
        case .accent:    return .accentMid
        case .accentMid: return .accentDim
        default:         return slot
        }
    }

    /// Slides a band of rows sideways, or down, leaving what it vacates empty.
    ///
    /// Shared by the four idles that move a part rather than recolour one.
    /// Each was a copy of the alien's antenna shuffle before this, and three
    /// copies of a loop that reads a row into an array and writes it back one
    /// place over is three chances to get the bounds wrong.
    private func shift(_ grid: inout Sprite, rows: Range<Int>, by dx: Int, down dy: Int = 0) {
        let band = rows.clamped(to: 0..<grid.height)
        let source = band.map { y in (0..<grid.width).map { grid[$0, y] } }
        for (index, y) in band.enumerated() {
            for x in 0..<grid.width {
                let fromX = x - dx, fromRow = index - dy
                grid[x, y] = (fromX >= 0 && fromX < grid.width
                              && fromRow >= 0 && fromRow < source.count)
                    ? source[fromRow][fromX] : nil
            }
        }
    }

    /// Four sweeps, one per character, and each one is theirs.
    ///
    /// Deriving the axis from the shape of the glass was the mistake: it
    /// collapsed a helmet scanning downward and a saucer's searchlight into
    /// the same beam going across, because all three happen to have a visor
    /// wider than it is tall. The kind is declared on the character now.
    ///
    /// What they share is that a real beam turns one way and never stops. All
    /// four wrap, so there is no frame without a sweep in it.
    private func sweep(_ grid: inout Sprite, frame: Int) {
        switch sweep {
        case .visor:   glassBeam(&grid, frame: frame, down: false)
        case .hud:     glassBeam(&grid, frame: frame, down: true)
        case .beam:    searchlight(&grid, frame: frame)
        case .psi:     rings(&grid, frame: frame)
        case .wisp:    shimmer(&grid, frame: frame, rising: true)
        case .echo:    sonar(&grid, frame: frame)
        case .flicker: candle(&grid, frame: frame)
        case .marrow:  spine(&grid, frame: frame)
        case .tinsel:  lights(&grid, frame: frame)
        case .flurry:  snow(&grid, frame: frame)
        case .tines:   antlers(&grid, frame: frame)
        case .tally:   list(&grid, frame: frame)
        case .radiate: radiate(&grid, frame: frame)
        }
    }

    /// The traced shelf's sweep: the tell actually going off.
    ///
    /// One bright band travelling outward per cycle, rather than the idle's
    /// slow three-step roll. Measured from `tellOrigin` rather than from the
    /// middle of the art: the spider sense radiates from the skull and Doom's
    /// aura from his fist, and a front measured off the sprite's centre would
    /// cross either of them sideways.
    private func radiate(_ grid: inout Sprite, frame: Int) {
        let front = Double(abs(frame) % 14) * 4
        let origin = Mascot.tellOrigin(id)
        for point in grid.litPoints where isTell(grid[point.x, point.y]) {
            let dx = Double(point.x - origin.x), dy = Double(point.y - origin.y)
            let gap = abs((dx * dx + dy * dy).squareRoot() - front)
            // A drawn tell takes the band as a lift rather than as a colour,
            // so the front still crosses it without erasing it. Iron Man is
            // the one this is for: his jets are the far end of a 90-row
            // throw, so for most of the cycle they sat in the band's outer
            // skirt and came out one flat `accentDim` shape. See
            // `Mascot.shadedTell`.
            guard !shadedTell else {
                shiftTell(&grid, point, by: gap < 5 ? -1 : (gap < 10 ? 0 : 1))
                continue
            }
            grid.plot(point.x, point.y,
                      gap < 5 ? .accent : (gap < 10 ? .accentMid : .accentDim))
        }
    }

    /// Boo, with nothing to put a beam on.
    ///
    /// A ghost is the one shape a beam cannot cross, because there is no
    /// surface for it to cross — so the light goes *through* him instead: a
    /// band rising up the body, brightening whatever it passes and flaring
    /// the mouth and the hem as it reaches them.
    ///
    /// Confined to the rows he actually occupies. A band walking the full 48
    /// spends a third of its cycle in empty space, which reads as the app
    /// having stopped rather than as a ghost.
    ///
    /// The trail wraps rather than running off the end, the same bargain
    /// `glassBeam` makes: his last row is the hem's outline and has nothing
    /// on it to light, so a trail that stopped there left one frame in every
    /// cycle with no sweep in it at all. Wrapped, the next shimmer is already
    /// entering at the top as the last one leaves — which is what a rising
    /// shimmer looks like anyway.
    private func shimmer(_ grid: inout Sprite, frame: Int, rising: Bool) {
        let rows = sweepRows(of: grid)
        let span = max(1, rows.count)
        let step = abs(frame) % span
        for band in 0...3 {
            let offset = rising ? (step - band + span) % span : (step + band) % span
            let y = rising ? rows.upperBound - offset : rows.lowerBound + offset
            guard rows.contains(y) else { continue }
            paintRow(&grid, y, lead: band == 0, strength: band == 0 ? 2 : 1)
        }
    }

    /// Flit's echolocation: three arcs thrown down and out of the muzzle, the
    /// nearest bright and the far ones fading.
    ///
    /// A cone rather than a ring — a bat calls forward, and a full circle
    /// would put the same pulse behind his own wings where it reads as a halo.
    private func sonar(_ grid: inout Sprite, frame: Int) {
        let apexX = Double(grid.width) / 2, apexY = 25.0
        for index in 0..<3 {
            let radius = (Double(abs(frame)) * 1.4 + Double(index) * 7)
                .truncatingRemainder(dividingBy: 21) + 4
            let tone: Slot = radius < 13 ? .accentMid : .accentDim
            var angle = 0.45
            while angle < 2.70 {
                let x = Int((apexX + cos(angle) * radius * 1.3).rounded())
                let y = Int((apexY + sin(angle) * radius).rounded())
                if grid[x, y] == nil {
                    grid.plot(x, y, tone)
                } else {
                    brighten(&grid, x, y, by: radius < 13 ? 2 : 1)
                }
                angle += 0.05
            }
        }
    }

    /// Gourd is lit from the inside, so his sweep is the candle rather than
    /// anything crossing him: the carving pulses and the light it throws
    /// creeps out into the rind around it.
    ///
    /// The spill is drawn from the *carved* cells rather than from a point,
    /// so it comes out of the eyes and the grin — which is where the light in
    /// a lantern actually leaves.
    private func candle(_ grid: inout Sprite, frame: Int) {
        let step = abs(frame) % 6
        // The white steps are the carving's. `light` is a fixed near-white,
        // off every character's ramp and out of reach of the tint — so on
        // the one whose fire carries a *length* as well as a hue, two frames
        // in six would wash the readout to white and take the state with
        // them. A jack-o'-lantern has nothing to read but mood and can
        // flare as white as it likes.
        let carved: [Slot] = breathes
            ? [.accent, .accent, .accentMid, .accent, .accentMid, .accent]
            : [.light, .accent, .accent, .accentMid, .accent, .light]
        let spill = [2, 1, 1, 0, 1, 2][step]
        let lit = grid.litPoints.filter { isTell(grid[$0.x, $0.y]) }
        for point in lit { grid.plot(point.x, point.y, carved[step]) }
        guard spill > 0 else { return }
        for point in lit {
            for dy in -spill...spill {
                for dx in -spill...spill where abs(dx) + abs(dy) <= spill {
                    brighten(&grid, point.x + dx, point.y + dy, by: spill)
                }
            }
        }
    }

    /// Rattle, read from the top down: a pulse that stops on each rib rather
    /// than sliding past them.
    ///
    /// Stepping is the whole difference between this and Boo's shimmer, which
    /// is otherwise the same band on the same axis. A smooth one down a
    /// skeleton reads as a photocopier; stopping at each bone reads as
    /// something being counted.
    private func spine(_ grid: inout Sprite, frame: Int) {
        let rows = sweepRows(of: grid)
        let stops = 9
        // Held for two frames apiece, so each stop is seen rather than
        // flicked through.
        let at = (abs(frame) / 2) % stops
        let head = rows.lowerBound + at * rows.count / stops
        for band in 0..<3 {
            let y = head + band
            guard rows.contains(y) else { continue }
            paintRow(&grid, y, lead: band == 0, strength: band == 0 ? 2 : 1)
        }
    }

    /// Pine's lights, walked down the tree a tier at a time and held on each,
    /// with the star flaring at the top of every lap.
    ///
    /// Stepping rather than sliding, which it shares with Rattle's spine and
    /// is the only thing it shares with anything. What makes it his is what
    /// it steps *on*: the garland, which is neither chassis nor tell but the
    /// white the bulbs hang from. Rattle's band lights a three-row stripe
    /// across everything it crosses; this lights one swag and the bulbs on
    /// it, and nothing in between.
    ///
    /// The tiers are found by clustering the white into bands rather than
    /// written down, so a redraw that moves a branch moves the sweep with it.
    private func lights(_ grid: inout Sprite, frame: Int) {
        let strung = grid.litPoints
            .filter { grid[$0.x, $0.y] == .cream }
            .sorted { ($0.y, $0.x) < ($1.y, $1.x) }
        guard let crown = strung.first?.y else { return }
        var tiers: [[Point]] = []
        for point in strung {
            if let last = tiers.last?.last, point.y - last.y <= 2 {
                tiers[tiers.count - 1].append(point)
            } else {
                tiers.append([point])
            }
        }

        // One stop per tier and one for the star, held three frames apiece so
        // each is seen rather than flicked through — the same bargain the
        // skeleton's pulse makes, for the same reason.
        let at = (abs(frame) / 3) % (tiers.count + 1)
        guard at < tiers.count else {
            // The star. It is above every garland, so the band never reaches
            // it and without this the topper would be the one part of him
            // the sweep left alone.
            for point in grid.litPoints
            where point.y < crown && isTell(grid[point.x, point.y]) {
                grid.plot(point.x, point.y, .light)
            }
            return
        }

        let tier = tiers[at]
        let top = tier[0].y
        for point in tier { grid.plot(point.x, point.y, .accent) }
        // The bulbs hang under the swag they belong to, so the band reaches
        // down past the white rather than stopping at it.
        for point in grid.litPoints
        where (top...(top + 5)).contains(point.y) && isTell(grid[point.x, point.y]) {
            grid.plot(point.x, point.y, .light)
        }
        for point in tier {
            for dx in -1...1 { brighten(&grid, point.x + dx, point.y + 2, by: 1) }
        }
    }

    /// Pebble's weather: flakes falling past him.
    ///
    /// The only sweep in the cast that is mostly drawn *outside* the
    /// silhouette, and the only one with no band in it at all. A penguin has
    /// no beam, no glass and nothing to pulse — what says the app is looking
    /// is that the world around him is still moving.
    ///
    /// The flakes are written down rather than generated, and that is not
    /// fussiness. The badge draws one frame at a time from the frame number
    /// alone and redraws from scratch, so anything that came out of a
    /// generator would be somewhere else every time the same frame came round
    /// — which is not snow, it is static.
    private func snow(_ grid: inout Sprite, frame: Int) {
        // Column, rate, and how far down it already was. Nine, at two rates,
        // spread across the full width: fewer than that reads as rain, and
        // one rate reads as a curtain being lowered.
        let flakes: [(x: Int, rate: Int, phase: Int)] = [
            (3, 2, 0), (8, 3, 11), (13, 2, 26), (19, 3, 5), (24, 2, 17),
            (29, 3, 33), (35, 2, 8), (40, 3, 21), (45, 2, 41),
        ]
        let f = abs(frame)
        for flake in flakes {
            let y = (f * flake.rate / 2 + flake.phase) % grid.height
            // The flake and the cell it has just left, rather than a cross.
            // Drawn as a cross each one came back with the layout's halo
            // round all five arms, which at badge size is not snow — it is
            // nine little buttons pinned to the air beside him.
            for (dx, dy) in [(0, 0), (0, -1)] {
                let x = flake.x + dx, at = y + dy
                guard x >= 0, x < grid.width, at >= 0, at < grid.height else { continue }
                let core = dx == 0 && dy == 0
                if grid[x, at] == nil {
                    grid.plot(x, at, core ? .accentMid : .accentDim)
                } else if core {
                    paintCell(&grid, x, at, lead: false, strength: 2)
                }
            }
        }
    }

    /// Dasher's charge: a pulse climbing out along both antlers at once, and
    /// the nose flaring as each one leaves the skull.
    ///
    /// Measured as a distance out from the centre line rather than as a row
    /// or a column, which is what makes it his: an antler is not a shape
    /// along x or along y, it is a pair of them going outwards together. The
    /// alien's rings are the only other sweep that expands, and his expand in
    /// every direction from a point rather than out along two limbs.
    ///
    /// Confined to the top of him, because that is where the antlers are and
    /// a pulse that carried on down his face would be somebody else's band.
    /// The reach is read off the art inside that band rather than taken as
    /// half the width, so it stops at the tips instead of carrying on into
    /// the air past them.
    private func antlers(_ grid: inout Sprite, frame: Int) {
        let rows = sweepRows(of: grid)
        let depth = max(2, rows.count * 2 / 5)
        let crown = rows.lowerBound...min(grid.height - 1, rows.lowerBound + depth)
        // The centre line falls between two columns, so a distance has to be
        // measured from each of them. Taken from `width / 2` alone, the pulse
        // reached one column further on the left than on the right.
        let left = grid.width / 2 - 1, right = grid.width / 2
        // Off the cells a band can actually light rather than off the whole
        // silhouette, and that is not a detail. An antler tapers to a point
        // that is pure outline, which a band deliberately leaves alone — so
        // a span measured off the drawing spends its last third painting
        // nothing, and the pulse appears to stop short of the tips and wait.
        let reach = carrying(grid)
            .filter { crown.contains($0.y) }
            .map { max(left - $0.x, $0.x - right) }
            .max() ?? 0
        let span = max(1, reach + 1)
        let head = abs(frame) % span
        for band in 0..<3 {
            let out = head - band
            guard out >= 0 else { continue }
            for y in crown {
                paintCell(&grid, left - out, y, lead: band == 0, strength: band == 0 ? 2 : 1)
                paintCell(&grid, right + out, y, lead: band == 0, strength: band == 0 ? 2 : 1)
            }
        }
        // The flare. The nose is well below the crown, so the band itself
        // never reaches it — without this his tell would be the one part of
        // him the sweep did not touch.
        //
        // Everything but the eyes. An accent-eyed character's eyes are tell
        // cells by the time this runs — the eye pass has already drawn them
        // — so a flare over every tell cell whitens both of them at once,
        // three frames in every lap. On a lamp that is a pulse; on a face it
        // is a character flinching. Dasher's own eyes went dark for a
        // different reason and no longer need this, which is exactly when a
        // guard is worth keeping: the next one to sweep this way will not
        // know the rule and will not have to.
        guard head < 3 else { return }
        for point in grid.litPoints
        where isTell(grid[point.x, point.y]) && !isEye(point) {
            grid.plot(point.x, point.y, .light)
        }
    }

    /// Whether a cell is inside a declared eye box, with a cell of margin for
    /// the startled lens — which is the same box one bigger all round.
    private func isEye(_ point: Point) -> Bool {
        eyes.contains { box in
            (box.x - 1...box.x + eyeSize).contains(point.x)
                && (box.y - 1...box.y + eyeSize).contains(point.y)
        }
    }

    /// Nick reading his list: a band crossing him from one side to the other.
    ///
    /// The one sweep that travels across a *body*. Blip's crosses as well,
    /// but his only ever touches glass — so on a character made of chassis
    /// and cloth this is an axis nobody else in the cast uses.
    ///
    /// Twice a cycle, and the second pass is the brighter one, which is the
    /// joke and is also the only thing that makes a wrapping band look like
    /// reading rather than like a photocopier. Same direction both times: a
    /// band that came back the way it went is a pendulum.
    private func list(_ grid: inout Sprite, frame: Int) {
        let xs = carrying(grid).map(\.x)
        guard let low = xs.min(), let high = xs.max() else { return }
        let span = max(1, high - low + 1)
        let step = abs(frame) % 36
        let checking = step >= 18
        let head = low + (step % 18) * span / 18
        for band in 0..<3 {
            let x = head - band
            guard x >= low else { continue }
            for y in 0..<grid.height {
                paintCell(&grid, x, y, lead: band == 0,
                          strength: band == 0 ? (checking ? 3 : 2) : 1)
            }
        }
    }

    /// The cells a travelling band can actually light: chassis and tell, and
    /// nothing else. The same filter `sweepRows` uses, lifted out because
    /// three of the December sweeps need the cells rather than the rows.
    private func carrying(_ grid: Sprite) -> [Point] {
        grid.litPoints.filter {
            guard let slot = grid[$0.x, $0.y] else { return false }
            return slot.isChassis || isTell(slot)
        }
    }

    /// One cell of a travelling band. `paintRow` is this across a row; the
    /// December four needed it across a column, a diagonal and a pair of
    /// distances, so the rule about what a band may touch lives here and the
    /// four of them only decide where to walk.
    private func paintCell(_ grid: inout Sprite, _ x: Int, _ y: Int,
                           lead: Bool, strength: Int) {
        guard x >= 0, x < grid.width, y >= 0, y < grid.height,
              let slot = grid[x, y] else { return }
        if isTell(slot) {
            grid.plot(x, y, lead ? .light : .accent)
        } else if slot.isChassis {
            brighten(&grid, x, y, by: strength)
        }
    }

    /// One row of a travelling band: the tell flares, the chassis brightens,
    /// and nothing else is touched.
    private func paintRow(_ grid: inout Sprite, _ y: Int, lead: Bool, strength: Int) {
        for x in 0..<grid.width {
            guard let slot = grid[x, y] else { continue }
            if isTell(slot) {
                grid.plot(x, y, lead ? .light : .accent)
            } else if slot.isChassis {
                brighten(&grid, x, y, by: strength)
            }
        }
    }

    func isTell(_ slot: Slot?) -> Bool {
        switch slot {
        case .accent, .accentMid, .accentDim: return true
        default: return false
        }
    }

    /// Blip across his HUD, Scoot down the inside of his helmet. The same
    /// beam on two axes, each with four steps of trail behind the head, and
    /// each drawn after the eyes so it passes *over* them and flares one as
    /// it crosses rather than sliding underneath it.
    private func glassBeam(_ grid: inout Sprite, frame: Int, down: Bool) {
        guard let glass = glassBounds else { return }
        let span = down ? glass.height : glass.width
        let head = (abs(frame) % 18) * span / 18
        for band in stride(from: 4, through: 0, by: -1) {
            let at = ((head - band) % span + span) % span
            let tone: Slot = band == 0 ? .accentMid : .accentDim
            if down {
                let y = glass.origin.y + at
                for x in glass.origin.x..<(glass.origin.x + glass.width) {
                    lightGlass(&grid, x, y, tone: tone, lead: band == 0)
                }
            } else {
                let x = glass.origin.x + at
                for y in glass.origin.y..<(glass.origin.y + glass.height) {
                    lightGlass(&grid, x, y, tone: tone, lead: band == 0)
                }
            }
        }
    }

    /// Wobble's tractor beam, swinging through an arc under the hull like a
    /// searchlight rather than hanging straight down.
    ///
    /// Drawn inside the sprite: the saucer stops at row 30 and the rows below
    /// it were left empty for exactly this, so the beam costs no extra room
    /// in the badge.
    private func searchlight(_ grid: inout Sprite, frame: Int) {
        let apexX = Double(grid.width) / 2, apexY = 31
        let angle = -0.55 + Double(abs(frame) % 30) / 30 * 1.1
        for depth in 1..<(grid.height - apexY) {
            let centre = apexX + sin(angle) * Double(depth)
            let half = 1 + depth / 5
            for offset in -half...half where grid[Int(centre) + offset, apexY + depth] == nil {
                grid.plot(Int(centre) + offset,
                          apexY + depth,
                          abs(offset) == half ? .accentDim : .accentMid)
            }
        }
    }

    /// Bloop has no glass to sweep, so he does the alien thing instead: three
    /// rings rippling off his head at once, and the eyes flashing as each one
    /// launches.
    ///
    /// In the design these expanded into the space around him. He fills his
    /// own 48 cells almost edge to edge, so rings confined to empty pixels
    /// were invisible for most of their life — a ring of radius 16 is still
    /// entirely inside his head. They ripple *through* him instead: empty
    /// cells take the accent, and his own surface brightens a step as the
    /// ring crosses it. Same expanding rings, rendered in whatever they pass
    /// over, which on a filled silhouette reads better than the original did.
    private func rings(_ grid: inout Sprite, frame: Int) {
        let cx = Double(grid.width) / 2, cy = 21.0
        for index in 0..<3 {
            let radius = (Double(abs(frame)) * 1.3 + Double(index) * 8).truncatingRemainder(dividingBy: 24)
            if radius < 3 { continue }
            let tone: Slot = radius < 11 ? .accentMid : .accentDim
            var step = 0.0
            while step < 6.2832 {
                let x = Int((cx + cos(step) * radius).rounded())
                let y = Int((cy + sin(step) * radius * 0.62).rounded())
                if grid[x, y] == nil {
                    grid.plot(x, y, tone)
                } else {
                    // Never over the tell or the eyes: the mood has to stay
                    // readable through the ripple.
                    brighten(&grid, x, y, by: radius < 11 ? 2 : 1)
                }
                step += 0.05
            }
        }
        // The flash on launch. Reads as the pulse leaving him, not as a blink.
        if (Double(abs(frame)) * 1.3).truncatingRemainder(dividingBy: 24) < 3 {
            for y in 0..<grid.height {
                for x in 0..<grid.width where grid[x, y] == .accent {
                    grid.plot(x, y, .light)
                }
            }
        }
    }

    private func lightGlass(_ grid: inout Sprite, _ x: Int, _ y: Int, tone: Slot, lead: Bool) {
        switch grid[x, y] {
        case .accent where lead: grid.plot(x, y, .light)   // an eye flares
        case .visor, .visorLit:  grid.plot(x, y, tone)
        default:                 break
        }
    }

    private func brighten(_ grid: inout Sprite, _ x: Int, _ y: Int, by steps: Int) {
        let ramp: [Slot] = [.chassisDeep, .chassisShade, .chassisMid,
                            .chassisBase, .chassisLight, .chassisSpec]
        guard let slot = grid[x, y], let at = ramp.firstIndex(of: slot) else { return }
        grid.plot(x, y, ramp[min(ramp.count - 1, at + steps)])
    }

    private func repaintAccent(_ grid: inout Sprite,
                               x: Range<Int>, y: Range<Int>, with slot: Slot) {
        for j in y {
            for i in x where grid[i, j] == .accent || grid[i, j] == .accentDim {
                grid.plot(i, j, slot)
            }
        }
    }
}
