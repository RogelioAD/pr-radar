#!/usr/bin/env python3
"""Import the supplied sprite sheet onto the cast's 96 x 144 grid.

This is the `traced()` path, which the dragon already uses: art somebody
else drew, resampled onto this app's grid and *not* run through the outline
or the shading pass. Both passes exist to turn a flat authored half into a
lit drawing, and the reference is already lit — relighting it would flatten
every plane it was drawn with, and outlining it would put a black rim round
art that has its own edges.

Two things are decided here rather than copied:

  * Which colours become the **tell**. A traced figure keeps the
    reference's own palette, which means by default nothing on it moves
    when the app's state changes — and a mascot that cannot show a mood is
    a drawing. In both forms the reds are the fire, so the reds become the
    accent: the outer flame on the powered one, the flame in his hand on
    the civilian one.

  * The six **chassis rungs**, sampled from the reference's own dominant
    hue by luminance. The body then keeps the colour it was drawn in while
    still being a ramp the rest of the app understands.
"""
import colorsys
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import readpng


HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, '..', 'Art')
SRC = os.path.join(ART, 'human-torch.png')
OUT = os.environ.get('TRACE_OUT', '/tmp/')

CELLS_W, CELLS_H = 96, 144

# Both forms are anchored at the **feet** and scaled by the same amount, and
# centred on the torso rather than on the bounding box.
#
# Both of those were wrong in the first import and both were wrong in the
# same way: measured off the bounding box, the powered form is wider and
# taller than the civilian one, because it has flame trailing off it in
# every direction. Centring on that box put him a full six cells left of
# where he stands in his suit, and fitting it to the box made him shorter to
# make room for the fire above his head. He swapped forms by jumping
# sideways and shrinking.
#
# Both forms are anchored on the **head**, horizontally and vertically, and
# scaled by the same amount.
#
# The head rather than the feet, and that took two goes to get right. Feet
# are the landmark that sounds correct — he is standing in the same place
# either way — but the powered drawing is crouched into its pose, so its
# head sits two dozen source pixels lower. Anchored at the floor, his face
# moved down eleven cells when he lit up, which put the app's eye boxes on
# empty air above his head. There is a test for exactly that now.
#
# Anchored at the head his feet rise instead, which is not a compromise:
# he flies. Flaming on and lifting off the ground is what the character
# does, and it falls out of aligning the one thing an eye actually tracks.
#
# Both landmarks are measured rather than guessed: `centre` is the middle of
# the first skull-width run of pixels, `top` is the row it starts on.
SOURCE_TOP = 28         # the civilian figure's full height sets the scale
BASELINE = 301
HEAD_ROW = 8            # the cell row both heads start on

# Per figure: which sheet it is on, where its head is in that sheet, and —
# for a sheet that is not the Human Torch one — how tall its figure is and
# what row its head should land on.
#
# A second sheet needs all of that because nothing about the first one
# generalises: it was drawn at 275 pixels tall with four rows of headroom,
# and the Invisible Woman sheet is 125 tall with her hair touching the top
# edge. Scaling her by the Torch sheet's numbers would put her chin at the
# bottom of the frame.
# Doctor Doom, on a palette recovered from a lossy sheet.
#
# Everything else traced by table reads a sheet that still has its own
# colours. This one does not: it is a JPEG of about eighteen, and what is in
# the file is 24,128. So the eighteen were measured back out — the mean of
# every 4-pixel block over the figure, clustered at a radius of 34 — and
# `DOOM_SNAP` is that list. `resample` snaps each source pixel to the nearest
# entry and takes the mode per cell, which is a vote the ringing loses.
#
# Two of the clusters are not colours anybody drew. `(14, 85, 21)` is the halo
# where the figure meets the green page — 100% of it touches the page, which
# is how it was identified — and it goes in `page` so the halo snaps to it and
# is dropped. The other two were blends of gold against teal, 31 and 16 blocks,
# and they are simply left out: a pixel that was never a colour snaps to the
# nearest one that was, and over two dozen votes it never wins.
DOOM_SNAP = [
    (0, 128, 1), (14, 85, 21),                      # the page and its halo
    (33, 32, 48), (0, 71, 87), (1, 103, 103), (0, 144, 127),
    (52, 49, 74), (74, 69, 103), (104, 96, 143), (146, 114, 159),
    (184, 128, 177), (196, 177, 195), (228, 195, 220), (248, 224, 240),
    (74, 58, 28), (119, 87, 8), (131, 105, 47), (210, 179, 59), (248, 191, 48),
]

# Thor, braced with Mjolnir out, on a near-black page.
#
# The worst sheet by compression and the best by what is under it. It is a
# JPEG of 49,739 colours for a drawing made of about forty — twice Doom's
# damage — but the drawing beneath is an **8x upscale of an 80 x 60 sprite**,
# which is what makes it recoverable. The period was measured rather than
# guessed: summing column-to-column change energy and folding it modulo N
# peaks hardest at N = 8, and taking the median of each block's inner 4 x 4
# brings 49,739 colours back to a clean 80 x 60 grid.
#
# `THOR_SNAP` is the palette recovered from that grid, clustered at a radius
# of 26, keeping every cluster of fourteen blocks or more: 38 colours that
# cover 4,524 of the sheet's 4,800 native pixels.
#
# **Snapped and voted rather than block-sampled**, which is the opposite of
# what the 8x structure suggests. A point sample at each block's centre is
# one pixel of a JPEG and may be any of a few thousand near misses; the cells
# here each cover about fourteen source pixels, so the mode over a snapped
# vote outranks the ringing — Doom's mechanism, on a sheet that happens to
# have a block grid underneath it as well.
THOR_SNAP = [
    (3, 3, 3),                                      # the page
    # The armour and tunic. Seventeen tones, which is the deepest ramp any
    # sheet has brought to this shelf.
    (18, 20, 27), (29, 31, 38), (36, 41, 54), (47, 52, 69), (58, 65, 83),
    (74, 80, 106), (87, 94, 125), (99, 107, 147), (115, 124, 157),
    (128, 139, 173), (143, 153, 186), (161, 167, 197), (180, 183, 211),
    (193, 193, 220), (216, 216, 240), (224, 227, 244), (248, 247, 254),
    # The cape.
    (36, 1, 5), (72, 2, 8), (86, 3, 8), (121, 3, 6), (155, 2, 3),
    (167, 4, 5), (187, 15, 18), (221, 23, 27), (245, 34, 37),
    # The gold: helmet trim, the straps across his chest, the belt, the haft.
    (62, 38, 19), (74, 43, 8), (82, 58, 31), (106, 70, 7), (126, 82, 7),
    (148, 98, 9), (172, 119, 9), (188, 134, 10), (243, 176, 107),
    # His face and the fist he is not holding the hammer with.
    (197, 104, 83),
    # The one neutral, which is interior line work rather than a colour.
    (67, 61, 68),
]


# **The blues take the ramp**, and this is the least arguable version of that
# call the shelf has had: seventeen tones against the cape's nine, over the
# larger area, on the body of the character rather than on something hanging
# off him. Three tones to a rung for the first five and five on the sixth,
# which is where the armour's highlights and the hammer's face live.
#
# **The cape takes the reds the palette now owns.** Four levels for nine
# tones, which is a real loss and the best available: `crimson` is the only
# bright red there is, so his lit folds collapse onto one. The `maroon` pair
# added for the Hulk does the work underneath it — without those two the cape
# would have had `crimson` and black and nothing between.
#
# **The gold is the other half of the tell.** Mjolnir alone was the first
# answer and it failed in the one state that matters: the cape is crimson,
# `Health.bad` is red, and the hammer hangs directly over the cloth rather
# than out in clear air the way Cyclops's beam does — so the tell went
# invisible exactly when something was broken. The helmet trim, the straps
# across his chest and the belt sit on blue armour and read in every state,
# and they are inside the portrait crop as well, which gives the drawer a
# mood the hammer could never have given it. The Hulk's belt-and-teeth fix,
# for the same reason and with the same shape.
#
# The brightest warm tone is **not** part of it: at 188 luminance it is his
# blond hair rather than metal, and it stays `cream`.
THOR_SLOTS = {
    (3, 3, 3):        '.',
    # Three to a rung and two on the top one, which is a rebalance rather
    # than the obvious split and was forced by the hammer.
    #
    # The first cut put five tones on `X` — everything from 180 up — and
    # `chassisSpec` is supposed to be the rare one. On the armour that merely
    # flattened the highlights. On Mjolnir it was fatal: the head is 339 `X`
    # cells against 121 of everything brighter than mid, so promoting `X` to
    # the accent painted five of the hammer's tones one flat colour and the
    # tell came out as a hammer-shaped sticker. Evened out, its face splits
    # across two rungs again and the shading the artist drew survives the
    # trip.
    (18, 20, 27):     'D', (29, 31, 38):   'D', (36, 41, 54):   'D',
    (47, 52, 69):     'S', (58, 65, 83):   'S', (74, 80, 106):  'S',
    (87, 94, 125):    'B', (99, 107, 147): 'B', (115, 124, 157): 'B',
    (128, 139, 173):  'H', (143, 153, 186): 'H', (161, 167, 197): 'H',
    (180, 183, 211):  'W', (193, 193, 220): 'W', (216, 216, 240): 'W',
    (224, 227, 244):  'X', (248, 247, 254): 'X',
    (36, 1, 5):       'k',
    (72, 2, 8):       'j', (86, 3, 8):     'j',
    (121, 3, 6):      'q', (155, 2, 3):    'q', (167, 4, 5):    'q',
    (187, 15, 18):    'r', (221, 23, 27):  'r', (245, 34, 37):  'r',
    # The metal gold is the **second half of the tell**, and the split from
    # the browns beside it is by saturation rather than by hue. Both run the
    # same 26-42 degrees; the costume's gold sits at 0.80 and above, while
    # the haft's leather and the shadow under his jaw sit at 0.45 to 0.53.
    # Sorted by hue alone the leather came with it and his forearm flashed.
    (62, 38, 19):     'x', (82, 58, 31):   'x',
    (74, 43, 8):      'M', (106, 70, 7):   'M',
    (126, 82, 7):     'N', (148, 98, 9):   'N',
    (172, 119, 9):    'a', (188, 134, 10): 'a',
    # His hair, which stays blond. Saturated enough to pass the test above
    # and held out by hand: a Thor whose hair changes colour with the build
    # is somebody else, and it is the same call that keeps Spider-Man's
    # lenses white and the symbiote's spider white.
    (243, 176, 107):  'c',
    (197, 104, 83):   'z',
    (67, 61, 68):     't',
}

THOR_RAMP = [(0.108, 0.120, 0.156), (0.234, 0.258, 0.337),
             (0.393, 0.425, 0.561), (0.565, 0.600, 0.727),
             (0.770, 0.774, 0.877), (0.925, 0.929, 0.976)]

# Mjolnir, promoted to the tell after the trace rather than by colour.
#
# It has to be positional, and that is the whole difficulty of this figure.
# The hammer's face is drawn in the same blue-whites as his shoulder plates
# and his greaves, so a colour table cannot tell the two apart — map the
# bright blues to the accent and his armour lights up with it.
#
# The box is the hammer's corner of the frame, measured off the native grid
# and converted: native columns 3-17 and rows 16-35, which at this figure's
# scale is cells 8-41 by 42-86. Inside it, **only the chassis cells become
# the tell**. The cape sweeps through the same box and is drawn in reds, so
# asking for the blues takes the hammer and leaves the cloth behind it alone
# — a box alone would have turned a corner of his cape into a mood light.
#
# The haft stays gold. It is drawn in the same browns as the belt and the
# collar, and a tell that ran down the handle would have to stop arbitrarily
# where his fist closes on it.
MJOLNIR = (8, 41, 42, 86)

# **Only the hammer's edge lights up.** Its faces stay steel.
#
# Three versions got this wrong before the reason was clear, and the reason
# is structural rather than a number to tune. `accent` is *one* colour at
# three strengths, and the head is 339 cells of a single rung — so painting
# the whole thing in the tell replaces a six-rung drawing with one saturated
# shape, however the strengths are assigned. It is a hammer-shaped sticker,
# and no amount of moving `B` and `H` around changes that.
#
# Drawn in its own steel the block has everything the artist put there: a
# pale top face, a mid side turning away, a darker underside, hard edges
# between them. That is the drawing worth keeping, so it is kept — and the
# mood is carried by a rim around it instead, two cells deep so it survives
# a badge that is not large.
#
# The rim takes its strength from the rung underneath, which is what stops
# the outline being as flat as the fill was: the lit top edge comes out at
# full tint and the underside at the dimmest, so the ring reads as light
# running round a solid object rather than as a halo stuck on one.
_TELL_BY_RUNG = {'X': 'a', 'W': 'a', 'H': 'N', 'B': 'M', 'S': 'M', 'D': 'M'}
_CHASSIS = 'DSBHWX'


def mjolnir(rows):
    """Light the rim of the hammer's head, leaving its faces as drawn."""
    x0, x1, y0, y1 = MJOLNIR
    out = [list(r) for r in rows]
    box = {(x, y)
           for y in range(y0, min(y1 + 1, len(out)))
           for x in range(x0, min(x1 + 1, len(out[y])))
           if out[y][x] in _CHASSIS}

    # The largest run of steel in the box, which is the head.
    #
    # Not every cell in it: his forearm crosses the same corner of the frame
    # and is drawn in the same blues, and rimming that as well would have
    # put a second outline round his wrist.
    seen, head = set(), set()
    for start in box:
        if start in seen:
            continue
        stack, run = [start], set()
        seen.add(start)
        while stack:
            cx, cy = stack.pop()
            run.add((cx, cy))
            for q in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                if q in box and q not in seen:
                    seen.add(q)
                    stack.append(q)
        if len(run) > len(head):
            head = run

    edge = {p for p in head
            if any((p[0] + dx, p[1] + dy) not in head
                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    rim = set(edge)
    for x, y in edge:
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q in head:
                rim.add(q)

    for x, y in rim:
        out[y][x] = _TELL_BY_RUNG.get(out[y][x], out[y][x])

    if not 90 <= len(rim) <= 420:
        raise ValueError(
            f"Mjolnir's rim came out {len(rim)} cells of a {len(head)}-cell "
            f"head. The box has drifted off the hammer, or the figure has "
            f"been rescaled without moving it.")
    return [''.join(r) for r in out]


# The arc reactor, promoted to the tell after the trace rather than by colour.
#
# Positional for the same reason Mjolnir is, and more narrowly. The reactor's
# core is pure white and its ring is a pale blue, and the sheet draws two
# loose pixels of exactly those two colours on his cheek beside the left eye
# slit — a glint on the mask, not a lamp. Mapped by colour they would have
# lit up with the mood, which puts a second reactor on his face.
#
# So the table files all four pale tones under `silver` and this box promotes
# the ones inside it: the white core and the inner fill to the full accent,
# the cyan ring to the middle strength. The cheek keeps its glint in silver,
# which is what a glint is.
#
# Measured off the sheet and converted at this figure's 1:1 scale: source
# columns 79-84 on rows 48-52, which is cells 87-92 by 22-26.
REACTOR = (87, 92, 22, 26)


def reactor(rows):
    """Light the arc reactor, and only the arc reactor."""
    x0, x1, y0, y1 = REACTOR
    out = [list(r) for r in rows]
    lit = 0
    for y in range(y0, min(y1 + 1, len(out))):
        for x in range(x0, min(x1 + 1, len(out[y]))):
            if out[y][x] == 'e':
                out[y][x] = 'a'
                lit += 1
            elif out[y][x] == 'm':
                out[y][x] = 'N'
                lit += 1
    if not 14 <= lit <= 34:
        raise ValueError(
            f"The reactor came out {lit} cells. The box has drifted off his "
            f"chest, or the figure has been rescaled without moving it.")
    return [''.join(r) for r in out]


# The thrusters, which are the one thing on this shelf that is **drawn here
# rather than traced**.
#
# The sheet has him braced on both feet with nothing under them, and the
# flames are what Rogelio asked for as the tell. Everything else in this file
# is somebody else's drawing resampled; this is 60-odd cells of new art, and
# it is kept to a shape simple enough that it cannot argue with the figure
# above it: a jet per boot, straight down, narrowing.
#
# **The jets are found rather than placed.** A pair of hard-coded columns
# would be wrong the first time the figure is renudged, so the boots are
# recovered from the trace — the connected runs of lit cells in the bottom
# fourteen rows of the body, of which there are exactly two, because he is
# standing with his feet apart. Each jet starts on the row under its own
# boot's lowest cell and is the width of that boot's sole.
#
# **Both jets are the same length**, which is the one place this ignores the
# frame. His stance is uneven — the near boot lands nine rows below the far
# one — so equal plumes end on different rows, and that is correct: two
# engines at the same throttle under feet at different heights. Running both
# to the bottom edge instead would have made the far one half as long again
# as the near one, which reads as a figure falling over rather than hovering.
JET = 30

# The flicker, which is a fixed table rather than anything random.
#
# A smooth taper traces out as a triangle with two clean edges, and a flame
# has neither. These are the per-row nudges to the half-width, never more
# than a cell — and the two edges read it at different offsets, which is the
# part that matters. Taken from the same index both sides, the nudges are
# symmetric and the plume comes out notched like a drill bit instead of
# wavering.
_FLICKER = [0, 0, 1, 0, -1, 0, 0, 1, 0, 0, -1, 0, 1, 0, 0,
            -1, 0, 0, 1, 0, -1, 0, 0, 0, 1, 0, 0, -1, 0, 0]
_SKEW = 7

# How far a plume spreads past its own nozzle, as a multiple of the nozzle's
# half-width.
#
# It has to spread, and this is the one number that was tuned by looking.
# His boots trace to soles of five and four cells, and a jet held to that
# width for thirty rows is a skewer — the first version read as two tent
# pegs holding him up. A flame leaves a nozzle and opens out before it burns
# away, so the plume widens through its first third and comes to a point
# after it: `(1 - t ** _BURN)` is the burn-away and `t ** 0.5` the opening,
# and multiplying them is the teardrop everybody draws when they draw a
# flame.
#
# `_BURN` is the burn-away's exponent and was tuned alongside it. The first
# pair had the plume collapsing from halfway down, which left eight rows of
# one-cell tail hanging off each boot — a drip rather than a flame. Pushing
# it past 3 holds the width most of the way and then lets the tip go in four
# rows, which is what a jet actually looks like.
_SPREAD = 3.0
_BURN = 3.2

# Where the accent's three strengths fall, as a heat that heads away from
# the nozzle in both directions at once.
#
# Down the plume and out from its spine, rather than down it alone. A flame
# banded straight across is a stack of coloured bars; banded this way it has
# a bright core running through it with the edges falling away either side,
# which is what makes thirty rows of a single hue read as fire rather than as
# a painted cone.
#
# `_CORE` is how fast the heat falls off across the plume and it is the
# number that decides whether the jet has an inside. At 0.45 the whole width
# sat within one rung of itself and the flame came back as a silhouette with
# a shape and nothing in it. At 0.85 the spine, the body and the rim land on
# three different rungs at the same height, which is the drawing.
_CORE = 0.85

# The white-hot tongue at the nozzle, and the one part of the flame that is
# **not** the tell.
#
# Fire is white where it is hottest and takes its colour on the way out, so
# the couple of dozen cells right under each boot are `cream` rather than the
# accent. They stay white in every state, which is the same call that keeps
# Thor's hair blond and Spider-Man's lenses white: a thing that is white
# because of what it is does not change colour because a build broke.
#
# It costs nothing to read. The tongue is about four rows of a thirty-row
# plume, so the mood still has the other twenty-six and both jets entire —
# and having one fixed bright thing in the flame is what gives the tinted
# part something to be darker *than*.
#
# Both falls are clamped at zero before they are multiplied. Unclamped, two
# negatives make a positive and the tongue reappeared as a white crescent
# around the bottom rim of each plume — a flame with a cold edge lit up.
_TONGUE = 0.40
_TONGUE_FALL = 0.34
_TONGUE_WAIST = 1.5

_HOT, _WARM = 0.58, 0.30

# The per-row nudge to the heat, which is the flicker's other half.
#
# `_FLICKER` wobbles the silhouette and this wobbles what is inside it, so
# the core narrows and swells down the plume instead of tapering by rule.
# Without it the inside of the jet is three perfectly nested teardrops, which
# is tidier than fire ever is.
_WOBBLE = [0.00, 0.04, -0.03, 0.02, 0.06, -0.02, 0.00, 0.05, -0.04, 0.01,
           0.03, -0.05, 0.02, 0.00, 0.04, -0.03, 0.01, 0.05, -0.02, 0.00,
           0.03, -0.04, 0.02, 0.06, -0.01, 0.00, 0.04, -0.03, 0.02, 0.01]

# Where the plume stops being solid and goes to sparks.
#
# The last four rows drop every third cell on the diagonal, so the jet
# frays instead of ending on a drawn edge. A taper that stays solid to its
# last row reads as a shape that was cut out; fire comes apart at the end.
_TIP = 0.86

# The bottom of the body, in rows, where the two boots are looked for.
#
# Fourteen rather than the whole figure: his legs meet at the hip, so a
# search over the lot comes back with one shape instead of two.
_BOOT_ROWS = 14


def _boots(rows, floor):
    """The two boots, as connected runs of lit cells above `floor`."""
    low = floor - _BOOT_ROWS + 1
    cells = {(x, y)
             for y in range(low, floor + 1)
             for x in range(len(rows[y]))
             if rows[y][x] != '.'}
    seen, runs = set(), []
    for start in cells:
        if start in seen:
            continue
        stack, run = [start], set()
        seen.add(start)
        while stack:
            cx, cy = stack.pop()
            run.add((cx, cy))
            for q in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                if q in cells and q not in seen:
                    seen.add(q)
                    stack.append(q)
        runs.append(run)
    runs.sort(key=len, reverse=True)
    if len(runs) < 2:
        raise ValueError(
            f"Only {len(runs)} shape in the bottom {_BOOT_ROWS} rows. His "
            f"feet have stopped being drawn apart, which is what the jets "
            f"are placed from.")
    return runs[:2]


def thrusters(rows):
    """Draw a jet under each boot."""
    out = [list(r) for r in rows]
    floor = max(y for y in range(len(rows)) if set(rows[y]) != {'.'})
    lit = 0
    for boot in _boots(rows, floor):
        sole_y = max(y for _, y in boot)
        sole = [x for x, y in boot if y == sole_y]
        nozzle = (max(sole) - min(sole) + 1) / 2
        mid = (max(sole) + min(sole)) / 2
        for i in range(JET):
            y = sole_y + 1 + i
            if y >= CELLS_H:
                break
            t = i / (JET - 1)
            reach = (nozzle + nozzle * _SPREAD * t ** 0.5) * (1 - t ** _BURN)
            left = int(round(mid - reach)) - _FLICKER[i]
            right = int(round(mid + reach)) + _FLICKER[(i + _SKEW) % JET]
            for x in range(left, right + 1):
                if not (0 <= x < len(out[y])) or out[y][x] != '.':
                    continue
                if t > _TIP and (x + y) % 3 == 0:
                    continue
                spine = min(1.0, abs(x - mid) / max(reach, 1.0))
                heat = (1 - 0.82 * t) * (1 - _CORE * spine) + _WOBBLE[i]
                tongue = (max(0.0, 1 - t / _TONGUE_FALL)
                          * max(0.0, 1 - spine * _TONGUE_WAIST))
                out[y][x] = ('c' if tongue > _TONGUE
                             else 'a' if heat > _HOT
                             else 'N' if heat > _WARM else 'M')
                lit += 1
    if not 440 <= lit <= 820:
        raise ValueError(
            f"The jets came out {lit} cells. The boots have moved, or the "
            f"figure has been rescaled without retuning `JET`.")
    return [''.join(r) for r in out]


# Mr Fantastic's chest four, **drawn rather than traced** — the one place on
# this figure where the sheet is overruled.
#
# Everything else about him is the drawing resampled. This is not, and the
# reason is arithmetic rather than taste. The emblem is a white disc with a
# black ring and a black four, and at the shelf's 127 rows it lands on about
# twelve cells square — at which size it is a third white and two thirds
# black, because the ring and the numeral are strokes that do not thin when
# the figure does.
#
# Three ways to light that were tried and two of them fail. Tint the white
# and leave the black, and it reads as a dark blob with a couple of coloured
# arcs on it. Tint the whole emblem and put the ring and numeral a rung down,
# and at badge size the two rungs of one hue are a red circle with a smudge
# in it — the four is gone, which is the entire point of the badge. There is
# no third assignment, because the ring and the four are the same cells: the
# numeral's top joins the ring, so no flood fill separates them either.
#
# So the disc is drawn: the fill in the accent, a rim a rung down, and
# `FOUR` — the glyph this file already keeps for this logo — stamped through
# it in `outline`. Black on tint at every size, and it stays black in every
# state, because `outline` is not a tell and no pass repaints it.
#
# Measured off the trace so it lands where the art puts it: columns 60 to 71
# on rows 36 to 46.
EMBLEM = (60, 71, 36, 46)

# Where the fill stops and the rim starts, in cells from the middle.
_FILL, _RIM = 4.2, 5.6


# Below this row he wears nothing white.
#
# The badge ends on row 46 and the streaks at his temples on 22, so anything
# light and neutral further down is the compression inventing a reflection —
# four single cells, on a boot and on a knee, and a white speck on a boot
# that dark reads as a hole punched in it rather than as a highlight.
#
# Cleared by position rather than by isolation, which was the first rule and
# the wrong one: five of the temple cells are single too, because the streak
# is drawn a cell wide where it meets his hair.
_WHITE_FLOOR = 50


def emblem(rows):
    """Draw the badge on his chest, and clear the white that is not his."""
    x0, x1, y0, y1 = EMBLEM
    out = [list(r) for r in rows]
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    lit = 0
    for y in range(y0, min(y1 + 1, len(out))):
        for x in range(x0, min(x1 + 1, len(out[y]))):
            gap = math.hypot(x - cx, y - cy)
            if gap <= _FILL:
                out[y][x] = 'a'
            elif gap <= _RIM:
                out[y][x] = 'N'
            else:
                continue
            lit += 1
    # Centred in the box by arithmetic rather than by a second pair of
    # numbers to keep in step with the first.
    gx = x0 + ((x1 - x0 + 1) - len(FOUR[0])) // 2
    gy = y0 + ((y1 - y0 + 1) - len(FOUR)) // 2
    for j, line in enumerate(FOUR):
        for i, ch in enumerate(line):
            if ch == '#':
                out[gy + j][gx + i] = 'k'
    if not 80 <= lit <= 140:
        raise ValueError(
            f"The chest badge came out {lit} cells. The box has drifted off "
            f"his chest, or the figure has been rescaled without moving it.")

    # Each speck takes the commonest slot around it rather than one written
    # down here, so it closes up with whatever it was sitting in — a boot, a
    # knee — instead of with a colour that happens to suit today's trace.
    specks = 0
    for y in range(_WHITE_FLOOR, len(out)):
        for x in range(len(out[y])):
            if out[y][x] not in 'we':
                continue
            near = [out[y + dy][x + dx]
                    for dy in (-1, 0, 1) for dx in (-1, 0, 1)
                    if (dx or dy) and 0 <= y + dy < len(out)
                    and 0 <= x + dx < len(out[y + dy])
                    and out[y + dy][x + dx] not in '.we']
            if near:
                out[y][x] = max(set(near), key=near.count)
                specks += 1
    if specks > 12:
        raise ValueError(
            f"{specks} white cells below row {_WHITE_FLOOR}. That is a part "
            f"of him drawn in white rather than a speck, and clearing it is "
            f"no longer the right call.")
    return [''.join(r) for r in out]


# The page, and the halo where it meets him: page blended with suit, and
# desaturated by the blending, which is what tells it from a real highlight.
# Listed so the mode lands on it and the cell is dropped, rather than tracing
# in as a rim of pale blue round the figure.
REED_PAGE = {
    (111, 165, 254), (117, 163, 235), (104, 155, 238), (112, 155, 219),
    (106, 139, 195), (94, 129, 184), (90, 137, 218), (88, 120, 167),
    (78, 122, 205), (79, 110, 187),
}

REED_SNAP = [
    (111, 165, 254), (117, 163, 235), (104, 155, 238), (112, 155, 219),
    (106, 139, 195), (94, 129, 184), (90, 137, 218), (88, 120, 167),
    (78, 122, 205), (79, 110, 187), (33, 97, 199), (6, 25, 106),
    (14, 34, 60), (15, 37, 81), (9, 38, 120), (4, 16, 88), (16, 48, 97),
    (5, 50, 142), (18, 47, 127), (21, 58, 141), (23, 72, 163),
    (14, 79, 179), (39, 80, 160), (18, 87, 192), (30, 85, 179),
    (33, 97, 199), (48, 96, 181), (33, 103, 215), (49, 107, 204),
    (47, 112, 218), (43, 116, 230), (53, 125, 234), (48, 125, 250),
    (12, 13, 19), (4, 17, 39), (19, 22, 35), (8, 21, 53), (7, 9, 4),
    (38, 36, 31), (60, 38, 21), (31, 31, 48), (41, 43, 67), (34, 52, 86),
    (59, 59, 86), (36, 61, 106), (49, 70, 111), (37, 74, 134),
    (51, 80, 156), (56, 93, 167), (73, 72, 104), (94, 96, 97),
    (120, 125, 125), (253, 201, 150), (244, 191, 141), (226, 180, 136),
    (222, 163, 116), (206, 155, 111), (197, 144, 87), (184, 126, 76),
    (156, 111, 78), (140, 89, 50), (125, 100, 73), (115, 68, 37),
    (91, 57, 31), (243, 231, 241), (239, 232, 229), (221, 213, 207),
    (215, 212, 213), (211, 197, 183), (199, 191, 196), (171, 173, 174),
    (160, 160, 167), (145, 143, 147),
]

FIGURES = {
    'fire': dict(centre=159, top=60),
    'suit': dict(centre=506, top=36),
    'sue':  dict(sheet='invisible-woman.png', centre=81, top=0,
                 source_top=0, baseline=125, head_row=2, palette='sue'),
    # The two Spider-Men, each on its own sheet and drawn to the same box:
    # figure 72 x 114, and 131 tall once the spider sense above the head is
    # counted. Nothing has to be reconciled between them, so they share every
    # number except the column their figure is centred on.
    #
    # **The sense is drawn now, and that is the whole point of the revamp.**
    # The sheet these replace had none, so the app grew a `sense()` pass that
    # computed three strokes per side off a head ellipse and stamped them into
    # the empty cells around the skull — angles, reach, a step, a rule about
    # never painting over the figure. All of it was inventing the one feature
    # the character is read by. These sheets come with it in three yellows,
    # and the trace just reads them.
    #
    # Fitted so the *whole* composition fills the 144 rows rather than so the
    # figure does. At 127 rows of body — Doom's and Cyclops's number — the
    # sense pushes the total to 146 and the top ray loses its tip. 125 rows of
    # body puts the topmost ray on row 0 and the soles on row 143 with nothing
    # clipped and nothing spare, and two rows is not a difference anybody sees
    # on a shelf.
    'spidey':   dict(sheet='spidey-red.png', palette='spidey-red',
                     page={(0, 117, 0)}, block=1,
                     centre=41, top=1, source_top=1, baseline=132,
                     span=144, head_row=0),
    'symbiote': dict(sheet='spidey-black.png', palette='spidey-black',
                     page={(0, 117, 0)}, block=1,
                     centre=38, top=0, source_top=0, baseline=131,
                     span=144, head_row=0),
    # Doom, arms folded, on a flat green page — the revamp.
    #
    # Better art than the purple sheet in every way that shows, and worse in
    # the one way that matters to a tracer: it arrived as a JPEG, 24,128
    # distinct colours for a drawing made of about eighteen. The exact table
    # the purple sheet earned is impossible on that, so the palette is
    # **recovered** instead — block means over the figure, clustered, and the
    # clusters are what `snap` holds. Each cell then takes the mode of the
    # nearest-drawn-colour over everything it covers.
    #
    # That works here and would not have worked on the old comic-page JPEG,
    # for one reason: this figure is 641 source rows into 127 cells, so a cell
    # is five pixels across and two dozen votes decide it. Ringing loses every
    # one of those votes. The comic page was being *upscaled*, where there are
    # no votes to count.
    #
    # Fits the standard frame, which nothing else on this shelf manages. He is
    # 429 x 641, an aspect of 0.669 against the cell's 0.667 — arms folded and
    # the cape hanging rather than sweeping, so for once there is no overhang
    # to pay for. No `width`, no `figureWidth`.
    'doom': dict(sheet='doom-revamp.png', palette='doom',
                 page={(0, 128, 1), (14, 85, 21)},
                 snap=DOOM_SNAP,
                 centre=218, top=26, source_top=26, baseline=667,
                 # 140 rows, not the shelf's 127, and that is a judgement
                 # about weight rather than about height.
                 #
                 # 127 is what makes a figure the same size as Spider-Man, and
                 # by that measure he was already right. He did not look it.
                 # Spider-Man is drawn thick — shoulders, arms, a solid block
                 # of red — and Doom is drawn as a tall thin man in a cape
                 # that is nearly the colour of the drawer behind him, so the
                 # same 127 rows carry a fraction of the visual mass and he
                 # read as the small one of the shelf.
                 #
                 # What makes this free is his aspect: 429 x 641 is 0.669
                 # against the cell's 0.667, so he can be scaled until he
                 # very nearly *is* the frame. 140 rows puts him 94 columns
                 # across with a cell of margin either side, which is as far
                 # as this goes before the cape starts coming off.
                 span=140, head_row=2),
    # Cyclops, braced and firing, off the X-Men: Mutant Apocalypse rip.
    #
    # The pose is the one Rogelio picked out and saved as `cyclopspr.png`, but
    # it is traced from the **sheet** rather than from that crop. They are the
    # same drawing: a 56-cell shape match scores 0.73 against this cell and
    # nothing else on the sheet comes close. The crop had been through a lossy
    # re-save on the way — 2,469 distinct colours in a 79x78 image, against
    # 289 in the whole 800x600 sheet — and the damage is not subtle, a haze of
    # orange speckle over the silhouette and every hard edge softened. Tracing
    # it would have meant rebuilding by threshold what the sheet still has
    # exactly.
    #
    # 1:1 pixel art, so `block` is 1: a point sample per cell, which at 2.05
    # cells per source pixel turns one drawn pixel into two whole cells and
    # keeps every edge the artist cut.
    #
    # **The frame is 144.** At the shelf's 127 rows his figure comes out at
    # exactly 96 cells — to the cell, which is a coincidence and a useful one,
    # because it says the body is the shelf's own size. The optic blast needs
    # 39 columns past that, and those are the columns 96 does not have.
    'cyclops': dict(sheet='cyclops.png', palette='cyclops', width=144,
                    page={(255, 183, 47)}, block=1,
                    # The cell on the sheet. Both bounds matter: his
                    # neighbours in that row sit 12 and 15 pixels away, which
                    # is closer than the window reaches.
                    bounds=(350, 415), vbounds=(445, 506),
                    centre=383, top=445, source_top=445, baseline=507,
                    span=127, head_row=8),
    # The Hulk, braced with his arms out, on a magenta page.
    #
    # The cleanest sheet this file has had. Sixteen colours, no
    # anti-aliasing, and a page that is a single RGB -- (234, 28, 207) at
    # alpha 0, used nowhere in the drawing -- so `page` names it outright
    # rather than leaning on the alpha test. That matters here more than it
    # did anywhere else: the default `is_bg` also calls anything above 238 in
    # all three channels background, and his teeth and his belt buckle are
    # drawn in pure white. Left to the threshold they would have traced in as
    # holes in his face.
    #
    # **Centred on the figure, not on the head**, which is the one place this
    # file goes against its own rule. The rule is there to stop a character
    # jumping sideways when it changes form -- the Torch's two cells had to
    # agree with each other -- and a single-form figure has nothing to agree
    # with. Anchoring on his skull would have cost him his left fist: his head
    # centres on column 107 while the figure centres on 93.5, because the arm
    # on that side is thrown further out.
    #
    # 127 rows, the shelf's number, and he is the first on it who is **wider
    # than he is tall**: 152 x 136 is an aspect of 1.12 against the cell's
    # 0.67, so those 127 rows come out 142 columns across. Cyclops's 144-wide
    # frame takes him exactly, which is why there is no new frame width here.
    'hulk': dict(sheet='hulk.png', palette='hulk', width=144,
                 page={(234, 28, 207)}, block=1,
                 centre=94, top=30, source_top=30, baseline=166,
                 span=127, head_row=8),
    # Thor, braced with the hammer out, on a near-black page.
    #
    # **Nothing is cropped**, which is what the 176-wide frame is for and the
    # one rule this figure was fitted to. He measures 80 x 59 native -- an
    # aspect of 1.36 against the cell's 0.67, twice as wide for his height as
    # the frame wants and wider than the Hulk, who held the previous record
    # at 1.12. At the shelf's 127 rows that is 173 columns, so 144 would have
    # taken 29 of them off: the cape and the hammer are on one side and his
    # fist is on the other, and there is no 29 columns on this drawing that
    # are not one of those three.
    #
    # A frame is cheap and a limb is not. Doom carried 192 columns for the
    # same reason before his revamp, and the badge scales a character by its
    # *height*, so a wider frame costs him nothing where he is most often
    # seen. The drawer's portrait is where the width is paid for: it crops to
    # the head and loses the hammer, which is this character's tell -- and
    # that is the trade, taken deliberately.
    #
    # Centred on the figure rather than the head, the Hulk's reason: he is
    # one form, so there is nothing for an anchor to keep in agreement, and
    # the composition is the thing worth centring.
    # Iron Man, braced with both fists down, on a transparent page.
    #
    # **Traced 1:1**, which no other figure here manages and which is the
    # whole reason the numbers look the way they do. He measures 97 x 113,
    # and a scale of exactly 1.0 means one drawn pixel becomes one cell: no
    # vote, no average, no snap, nothing dropped. Rogelio asked for this one
    # close to exact and 1:1 is as exact as it gets.
    #
    # It costs a frame. At 1:1 he is 97 columns and the standard box is 96 —
    # one short — so he goes in the 144 Cyclops and the Hulk already use
    # rather than being scaled by 0.99 to save a column and resampled off
    # his own pixel grid to do it.
    #
    # **`head_row` is 1, not the shelf's 8.** That is the thruster budget.
    # His body wants 113 of the 144 rows and the jets want the rest, so the
    # seven spare rows above his helmet are spent below his boots instead —
    # Spider-Man's reasoning, who starts at row 0 so the sense above his head
    # is not clipped flat. 113 rows of body leaves 30 for the flames.
    #
    # He is 113 rows against the shelf's 127, so he is the small one on it.
    # That was taken knowingly: a hovering figure with full jets is the pose,
    # and the alternative was nine rows of flame under a full-size figure.
    #
    # Centred on 64 rather than on his own 63.5, because `origin_x` has to
    # land on a whole pixel for 1:1 to mean anything. Half a cell of lean is
    # not something anybody sees; a figure sampled off the half-pixel is.
    'ironman': dict(sheet='iron-man.png', palette='ironman', width=144,
                    page=frozenset(), block=1,
                    centre=64, top=27, source_top=27, baseline=140,
                    span=113, head_row=1),
    # Mr Fantastic, braced with both fists up, on a flat cornflower page.
    #
    # The sheet draws him and the Thing side by side, so `bounds` cuts at
    # column 235: his raised fist is the last of him and the Thing's starts
    # eight pixels later. Nothing else on the sheet is in his columns, so
    # there is no `vbounds` to write.
    #
    # **Damaged like Doom's and recovered like Doom's.** It is a JPEG of
    # 49,733 colours for a drawing made of about fifty, and the first guess
    # was wrong in an instructive way: folding column-to-column change energy
    # peaks at 8, which says an 8x upscale and Thor's block-median treatment.
    # It is not one. Run lengths along a row come in ones to fives, and
    # searching the 64 block phases moves the within-block variance by 6% —
    # there is no block grid under this, only a drawing at its own resolution
    # with the compression sitting on top. The peak at 8 is the artist's
    # stroke width, not a grid.
    #
    # So the palette is recovered by clustering a 3x3-median copy of him,
    # which is what takes the ringing off before anything is counted: 54
    # entries covering 97% of his pixels, grouped into the suit's ten blues,
    # the gloves' and boots' desaturated darks, his skin and hair, and the
    # whites of the emblem and his temples.
    #
    # He is 187 x 223, an aspect of 0.84, so at the shelf's 127 rows he comes
    # out 106 columns and goes in the 144 frame Cyclops, the Hulk and Iron
    # Man already use. Scaled *down*, 1.76 source pixels to the cell, which
    # is the thin end of what snapping can carry -- three or four votes a
    # cell rather than Doom's two dozen -- and it holds because the entries
    # are dense enough that a strayed pixel still lands on a neighbour of the
    # colour it strayed from.
    'reed': dict(sheet='mr-fantastic.png', palette='reed', width=144,
                 page=REED_PAGE, snap=REED_SNAP, bounds=(46, 235),
                 centre=142, top=79, source_top=79, baseline=302,
                 span=127, head_row=8),
    'thor': dict(sheet='thor.png', palette='thor', width=176,
                 page={(3, 3, 3)}, snap=THOR_SNAP,
                 centre=320, top=0, source_top=0, baseline=472,
                 span=127, head_row=8),
}


def is_bg(p, page=None):
    """Whether a pixel is the sheet's background.

    `page` names the background colours outright, for a sheet that is not
    drawn on white — which by now is every sheet but the Fantastic Four's.
    A set rather than one colour, because a page is rarely only itself: Doom's
    green screen comes with a halo where it meets the figure, and listing that
    halo as page is what stops it tracing in as a rim of chassis round him.

    Transparency is background whatever `page` says, which is the Iron Man
    sheet's whole answer: his field is alpha 0 and his drawn black is
    (0, 0, 0) at full alpha, so a page named by colour cannot tell the two
    apart. Hoisting the alpha test above the name costs the earlier sheets
    nothing — Doom's, Cyclops's, Spider-Man's and Thor's pages are opaque,
    and the Hulk's magenta is already drawn at alpha 0.
    """
    if p[3] < 24:
        return True
    if page is not None:
        return tuple(p[:3]) in page
    r, g, b, _ = p
    return r > 238 and g > 238 and b > 238


def family(r, g, b):
    """Hue bucket, perceptual luminance, saturation.

    Luma rather than HLS lightness, which was the first version and was
    quietly wrong: lightness is (max + min) / 2, so pure red and pure
    yellow both score exactly 0.5. Sampling a ramp by it gathered six tones
    that were all the same brightness and the figure came back flat, and
    separating skin from flame by it could not work at all.
    """
    hue, _, sat = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
    lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255
    deg = hue * 360
    if sat < 0.16:
        return 'grey', lum, sat
    if deg < 16 or deg >= 345:
        return 'red', lum, sat
    if deg < 44:
        return 'orange', lum, sat
    if deg < 70:
        return 'yellow', lum, sat
    if deg < 190:
        return 'green', lum, sat
    if deg < 262:
        return 'blue', lum, sat
    return 'pink', lum, sat


def resample(px, scale, origin_x, origin_y, bounds=None, block=None,
              page=None, vbounds=None, cells_w=None, snap=None):
    """Area-average the source into the 96 x 144 grid.

    Averaging rather than nearest-neighbour: the reference is anti-aliased
    and roughly twice the grid's resolution, so picking one source pixel per
    cell throws away half the drawing and turns a shaded limb into a
    stair-stepped one. Background does not get a vote — averaged in, it
    washes every edge pixel toward white and the figure comes back with a
    halo baked into it.
    """
    cells_w = cells_w or CELLS_W
    grid = []
    inks = []
    for cy in range(CELLS_H):
        row = []
        inks.append([])
        for cx in range(cells_w):
            sx0 = origin_x + cx / scale
            sx1 = origin_x + (cx + 1) / scale
            sy0 = origin_y + cy / scale
            sy1 = origin_y + (cy + 1) / scale

            # Art already on a pixel grid is sampled, not averaged.
            #
            # Averaging is right for the Fantastic Four sheets, which are
            # anti-aliased paintings at roughly twice this resolution. It is
            # wrong for art that is *already* pixels: the Spider-Man sheet is
            # drawn in 5-pixel blocks, 150 of them across the figure, and 150
            # into 96 is not a whole number — so every block straddles a cell
            # boundary and comes back as a blend of itself and the white page.
            # The result was a rim of pale red round a suit whose every edge
            # the artist drew hard, and no threshold fixes that, because the
            # halo is a real average of two real colours.
            #
            # One art pixel per cell keeps the edge that was drawn. The figure
            # lands at about 2.2 cells per block, so a block becomes two or
            # three whole cells and no cell is ever part background.
            if block:
                # Offset, because a block grid need not start at the origin.
                #
                # Doom's sheet is drawn in 6-pixel blocks whose columns do
                # start on a multiple of six and whose **rows start on y % 6
                # == 2**. Rounded to a plain multiple, two cells in every six
                # sampled the block below the one they cover, which put a
                # one-cell ledge along every horizontal edge in the drawing:
                # his belt, the hem of the tunic and the top of each boot all
                # arrived with a step cut out of them.
                mx = int((sx0 + sx1) / 2) // block * block + block // 2
                my = int((sy0 + sy1) / 2) // block * block + block // 2
                if not (0 <= my < len(px) and 0 <= mx < len(px[0])) or (
                        bounds and not (bounds[0] <= mx <= bounds[1])) or (
                        vbounds and not (vbounds[0] <= my <= vbounds[1])):
                    row.append(None)
                    inks[-1].append(0.0)
                    continue
                p = px[my][mx]
                if is_bg(p, page):
                    row.append(None)
                    inks[-1].append(0.0)
                else:
                    row.append((float(p[0]), float(p[1]), float(p[2])))
                    inks[-1].append(
                        1.0 if 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2] < 20
                        else 0.0)
                continue

            # A lossy sheet, recovered: snap every pixel the cell covers to
            # the nearest colour somebody actually drew, then take the mode.
            #
            # Averaging is wrong here for the usual reason — the art has hard
            # edges — and a point sample is wrong too, because on a JPEG the
            # one pixel it lands on may be any of a few thousand near-misses.
            # Neither failure is about the drawing; both are about the
            # compression sitting on top of it.
            #
            # Snapping answers both at once, and only because the cell is
            # *larger* than the damage: this sheet comes in at five source
            # pixels to the cell, so a couple of dozen votes decide each one
            # and the ringing is outvoted by the colour it rang around.
            # `snap` is the palette recovered from the sheet's own block
            # means; what is not in it, such as the halo where the figure
            # meets the page, is listed there too and mapped to nothing.
            if snap:
                tally = {}
                for sy in range(int(sy0), max(int(sy0) + 1, int(sy1))):
                    for sx in range(int(sx0), max(int(sx0) + 1, int(sx1))):
                        if not (0 <= sy < len(px) and 0 <= sx < len(px[0])):
                            continue
                        if bounds and not (bounds[0] <= sx <= bounds[1]):
                            continue
                        if vbounds and not (vbounds[0] <= sy <= vbounds[1]):
                            continue
                        q = px[sy][sx][:3]
                        best, gap = None, None
                        for cand in snap:
                            d = ((q[0] - cand[0]) ** 2 + (q[1] - cand[1]) ** 2
                                 + (q[2] - cand[2]) ** 2)
                            if gap is None or d < gap:
                                best, gap = cand, d
                        tally[best] = tally.get(best, 0) + 1
                if not tally:
                    row.append(None)
                    inks[-1].append(0.0)
                    continue
                win = max(tally.items(), key=lambda kv: kv[1])[0]
                if is_bg(win + (255,), page):
                    row.append(None)
                    inks[-1].append(0.0)
                else:
                    row.append((float(win[0]), float(win[1]), float(win[2])))
                    inks[-1].append(0.0)
                continue

            r = g = b = 0.0
            lit = total = dark = 0
            for sy in range(int(sy0), max(int(sy0) + 1, int(sy1))):
                for sx in range(int(sx0), max(int(sx0) + 1, int(sx1))):
                    if not (0 <= sy < len(px) and 0 <= sx < len(px[0])):
                        continue
                    if bounds and not (bounds[0] <= sx <= bounds[1]):
                        total += 1
                        continue
                    total += 1
                    p = px[sy][sx]
                    if is_bg(p, page):
                        continue
                    lit += 1
                    if 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2] < 20:
                        dark += 1
                    r += p[0]; g += p[1]; b += p[2]
            if total == 0 or lit * 2 < total:
                row.append(None)
                inks[-1].append(0.0)
            else:
                row.append((r / lit, g / lit, b / lit))
                inks[-1].append(dark / lit)
        grid.append(row)
    return grid, inks


def ramp_from(grid, hue):
    """Six rungs, sampled from the reference's own dominant hue.

    By luminance percentile rather than by clustering: the drawing already
    has a ramp in it — somebody chose those tones — and the job here is to
    find it, not to invent a new one.
    """
    tones = []
    for row in grid:
        for cell in row:
            if cell is None:
                continue
            fam, lum, sat = family(*cell)
            if fam in hue:
                tones.append((lum, cell))
    tones.sort(key=lambda t: t[0])
    if not tones:
        return [(0.1, 0.1, 0.1)] * 6
    # Averaged within each sixth rather than one pixel picked from it. A
    # single sample is a single pixel of somebody's anti-aliasing, and the
    # first go at this produced a blue ramp with a violet rung in the middle
    # of it.
    out = []
    for i in range(6):
        lo = int(len(tones) * i / 6)
        hi = max(lo + 1, int(len(tones) * (i + 1) / 6))
        band = [c for _, c in tones[lo:hi]]
        out.append(tuple(sum(c[j] for c in band) / len(band) / 255
                         for j in range(3)))
    return out


RUNGS = 'DSBHW'   # deep -> light; X is the sixth and is hand-placed only


def classify(cell, kind, ramp_lums):
    """One averaged colour -> one slot."""
    if cell is None:
        return '.'
    fam, lum, sat = family(*cell)
    hue, _, _ = colorsys.rgb_to_hls(cell[0] / 255, cell[1] / 255, cell[2] / 255)
    deg = hue * 360

    if kind == 'fire':
        # The reds are the outer flame and become the tell. The body keeps
        # its own oranges and yellows as chassis rungs, so he still has
        # shading — remapped wholesale to the three accent strengths he came
        # back as a flat silhouette, because three tones cannot carry a body.
        if fam == 'red':
            return 'a' if lum > 0.42 else ('N' if lum > 0.3 else 'M')
        if fam == 'grey' and lum < 0.3:
            return 'k'
    else:
        # The civilian suit. Hair, skin and the flame in his raised fist are
        # all warm, and the three are separated on hue and luminance taken
        # off the reference itself rather than on guessed thresholds: the
        # hair runs hue 30-50 at full saturation, the skin sits at hue 10-20
        # and half again as bright, and the flame is the only thing that is
        # both that saturated and that dark.
        #
        # Hair and skin are painted in the fixed trophy slots — gold and
        # bronze — rather than off his ramp. A ramp is one hue and his is
        # the blue of the suit; these are the only fixed warm tones the
        # alphabet has, and three rungs of gold is exactly what blond hair
        # needs.
        if 25 <= deg <= 65 and sat > 0.7 and lum > 0.45:
            return 'c' if lum > 0.80 else ('o' if lum > 0.62 else 'n')
        if deg <= 25 or deg >= 340:
            if sat > 0.85 and lum < 0.48:
                return 'a' if lum > 0.34 else 'N'      # the flame he holds
            if lum > 0.34:
                return 'z' if lum > 0.60 else 'x'      # skin
            return 'k'
        if fam == 'grey' and lum < 0.26:
            return 'k'

    # Everything else lands on the nearest rung by luminance.
    best, gap = 'H', 99.0
    for letter, target in zip(RUNGS, ramp_lums):
        if abs(lum - target) < gap:
            best, gap = letter, abs(lum - target)
    return best


# The team badge, stamped on the chest of both forms after the trace.
#
# The powered form has fire all over it and the civilian form has a flame in
# his raised fist, so both already carry a tell — but the fist is a long way
# from his face, and the header lockup crops to the head. A character whose
# tell is outside its own crop is a character the header cannot show a mood
# on, which is the entire reason a tell exists. The badge is central, it is
# on both forms in the same place, and it is what makes four separate
# drawings read as one team.
FOUR = [
    '..###.',
    '.####.',
    '##.##.',
    '#..##.',
    '######',
    '...##.',
    '...##.',
]
CHEST = {'suit': (45, 32), 'fire': (44, 28), 'sue': (44, 36)}


def stamp(rows, kind):
    out = [list(r) for r in rows]
    x0, y0 = CHEST[kind]
    for j, line in enumerate(FOUR):
        for i, c in enumerate(line):
            if c == '.':
                continue
            x, y = x0 + i, y0 + j
            if 0 <= x < CELLS_W and 0 <= y < CELLS_H and out[y][x] != '.':
                out[y][x] = 'a'
    return [''.join(r) for r in out]


def trace(kind):
    spec = FIGURES[kind]
    w, h, px = readpng.read(os.path.join(ART, spec.get('sheet', 'human-torch.png')))
    top = spec.get('source_top', SOURCE_TOP)
    # How many cell rows the whole figure is allowed.
    #
    # The default fills the grid, which is right for a bust and wrong for a
    # standing figure with something drawn *around* its head. At full height
    # the Spider-Man figures ran five rows off the bottom — his boots were
    # being cut — while the sense strokes were clipped flat against row 0.
    # Giving the body 126 rows buys the headroom the tell needs at both ends.
    scale = spec.get('span', CELLS_H - 4) / (spec.get('baseline', BASELINE) - top)
    # The frame, which is not 96 for everyone any more.
    #
    # It was while every character was a figure standing in a box. Doom is a
    # figure *and* what he is firing: at the cast's own size his arm alone
    # fills the 96, and the three bolts need 88 more. A wider frame is the
    # honest answer — the alternative is a smaller Doom, which is the thing
    # this grid exists to stop.
    cells_w = spec.get('width', CELLS_W)
    origin_y = spec['top'] - spec.get('head_row', HEAD_ROW) / scale
    origin_x = spec['centre'] - (cells_w / 2) / scale
    page = spec.get('page')
    grid, ink = resample(px, scale, origin_x, origin_y, spec.get('bounds'),
                         spec.get('block'), page, spec.get('vbounds'),
                         cells_w, spec.get('snap'))

    if spec.get('palette') == 'sue':
        return sue(grid), SUIT_RAMP
    if spec.get('palette') == 'doom':
        return by_table(grid, DOOM_SLOTS, DOOM_RAMP, 'DOOM_SLOTS')

    if spec.get('palette') == 'cyclops':
        return by_table(grid, CYCLOPS_SLOTS, CYCLOPS_RAMP, 'CYCLOPS_SLOTS')

    if spec.get('palette') == 'spidey-red':
        return by_table(grid, SPIDEY_RED_SLOTS, SPIDEY_RED_RAMP,
                        'SPIDEY_RED_SLOTS')

    if spec.get('palette') == 'spidey-black':
        return by_table(grid, SPIDEY_BLACK_SLOTS, SPIDEY_BLACK_RAMP,
                        'SPIDEY_BLACK_SLOTS')

    if spec.get('palette') == 'hulk':
        return by_table(grid, HULK_SLOTS, HULK_RAMP, 'HULK_SLOTS')

    if spec.get('palette') == 'reed':
        rows, ramp = by_table(grid, REED_SLOTS, REED_RAMP, 'REED_SLOTS')
        return emblem(rows), ramp

    if spec.get('palette') == 'ironman':
        rows, ramp = by_table(grid, IRONMAN_SLOTS, IRONMAN_RAMP,
                              'IRONMAN_SLOTS')
        return thrusters(reactor(rows)), ramp

    if spec.get('palette') == 'thor':
        rows, ramp = by_table(grid, THOR_SLOTS, THOR_RAMP, 'THOR_SLOTS')
        return mjolnir(rows), ramp

    hue = ('orange', 'yellow') if kind == 'fire' else ('blue',)
    ramp = ramp_from(grid, hue)
    ramp_lums = [0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2] for c in ramp[:5]]

    rows = [''.join(classify(cell, kind, ramp_lums) for cell in row)
            for row in grid]
    return stamp(rows, kind), ramp


# **The teal takes the ramp and the armour takes the greyscale**, which is the
# reverse of what the pixel counts suggest and is still right. The armour
# arrives as eight tones against the cloak's four, so by weight it should have
# the six rungs. But the ramp is the only thing in this palette that can hold
# an arbitrary colour, and teal is a colour the palette does not otherwise
# own — there is no cyan slot, no green-blue, nothing between `visorLit` and
# `azure`. Put the armour on the ramp and the cloak, which is the biggest
# shape on him and the one anybody names him by, comes back navy or grey.
#
# The armour loses its lavender cast in the trade and reads as steel with a
# violet mid-tone, which is the version of Doom everybody draws anyway.
DOOM_SLOTS = {
    # The cloak, the hood and the tunic. Four tones and the deepest is also
    # his outline — he is lined in his own dark, the way the purple sheet
    # lined him in dark green rather than in ink.
    (33, 32, 48):     'D',
    (0, 71, 87):      'S',
    (1, 103, 103):    'B',
    (0, 144, 127):    'H',
    # The plate. Eight tones onto seven slots, monotonic, with the two
    # darkest collapsed — they are the inside of the same shadow.
    (52, 49, 74):     'v',
    (74, 69, 103):    't',
    # `silverShade` before `violet`, not after, and the order was picked by
    # rendering the three combinations against the sheet. Violet is the only
    # lavender in the palette and it is a *vivid* one; put it on the darker of
    # these two and the shadow down each greave reads as a purple line drawn
    # on the armour rather than as the side of it turning away. On the lighter
    # tone it is the lilac the sheet actually has.
    (104, 96, 143):   'm',
    (146, 114, 159):  'y',
    (184, 128, 177):  'P',
    (196, 177, 195):  'p',
    (228, 195, 220):  'e',
    (248, 224, 240):  'c',
    # The tell: the collar clasps and the belt, the same answer the purple
    # sheet gave and the same reason — it is centre-frame, so the crop can
    # stop at his chest.
    (74, 58, 28):     'M',
    (119, 87, 8):     'N',
    (131, 105, 47):   'N',
    (210, 179, 59):   'a',
    (248, 191, 48):   'a',
}

# His own four, with two rungs carried on past the brightest teal he is drawn
# in — `Expression` reaches for the top of a ramp when a character flares.
DOOM_RAMP = [(0.129, 0.125, 0.188), (0.000, 0.278, 0.341),
             (0.004, 0.404, 0.404), (0.000, 0.565, 0.498),
             (0.133, 0.698, 0.620), (0.329, 0.816, 0.741)]


# Cyclops, the same way: an exact table, because the sheet affords one.
#
# **The optic blast is the tell**, which is the first time on this shelf that
# the thing a character is famous for and the thing the app needs have been
# the same object. It is three pinks on the beam itself plus the visor red
# that throws it — the visor goes in deliberately, on the dimmest accent
# strength, so the mood reads on his face as well as out in front of him and
# a crop that keeps the head keeps a tell.
#
# **The blues take the ramp and the golds take the fixed warm slots**, which
# is Spider-Man's rule applied to a costume that is more evenly split than his
# was. Five blues is a real ramp. The five golds have four warm slots between
# them and the two darkest are the shading and the gold's own outline, so they
# go to `ink` and `outline`: this palette has nothing warm below `bronzeShade`
# at 0.41, and the alternative is a pair of mid-golds pretending to be one.
CYCLOPS_SLOTS = {
    # The suit. Five tones, drawn as a ramp, used as one.
    (16, 32, 64):     'D',
    (0, 40, 104):     'S',
    (0, 56, 144):     'B',
    (0, 72, 208):     'H',
    (64, 112, 200):   'W',
    # The harness, shorts and boots.
    (72, 56, 16):     'k',          # the gold's outline, which is olive
    (112, 72, 0):     't',
    (152, 104, 0):    'x',
    (208, 152, 0):    'n',
    (248, 232, 0):    'o',
    # His chin, which is all of him that is not covered.
    (240, 192, 136):  'c',
    (136, 88, 64):    'z',
    (32, 32, 32):     'k',
    # The tell.
    (248, 80, 152):   'a',          # the core of the blast
    (248, 56, 136):   'a',
    (248, 32, 104):   'N',
    (200, 0, 56):     'M',          # the visor
}

# His blues, with a sixth rung extrapolated.
#
# The five in the file stop at #4070c8 and `Expression` reaches past the top
# of a ramp when a character flares, so a sixth is carried on the same line
# rather than repeating the fifth and flaring into a flat patch.
CYCLOPS_RAMP = [(0.063, 0.125, 0.251), (0.000, 0.157, 0.408),
                (0.000, 0.220, 0.565), (0.000, 0.282, 0.816),
                (0.251, 0.439, 0.784), (0.420, 0.600, 0.898)]


# The red suit.
#
# **Red takes the ramp and blue takes what is left**, which is the same call
# the first import made and for the same reason \u2014 but the arithmetic is
# closer now. This sheet is 1,597 red pixels against 1,722 blue, near enough
# even, and the tie goes to red because red arrives as *six* tones and the
# ramp has exactly six rungs. It is the one mapping in this file that is
# exact on both sides at once.
#
# The blue is where the loss is. The palette owns four cool slots and two of
# them are the same darkness, so five blues come back as three: `visor` for
# the deepest, `visorLit` for the two mid tones and `azure` for the two
# lightest. That is still twice what the suit had before, when every blue
# pixel on him was one flat `azure` and his legs read as a cut-out.
SPIDEY_RED_SLOTS = {
    (117, 0, 0):      'D',
    (167, 0, 0):      'S',
    (202, 0, 0):      'B',
    (238, 42, 0):     'H',
    (238, 85, 0):     'W',
    (238, 117, 0):    'X',
    (0, 0, 150):      'V',
    (0, 42, 220):     'U',
    (0, 85, 238):     'U',
    (0, 117, 238):    'u',
    (0, 150, 238):    'u',
    # The lenses, in the white they were drawn in. They are not the tell and
    # must not become it: `drawEye` would paint over them anyway, and a
    # Spider-Man whose eyes change colour is wearing somebody else's mask.
    (238, 238, 238):  'w',
    (202, 202, 202):  'e',
    (167, 167, 167):  'm',
    (0, 0, 0):        'k',
    # The tell: the sense, as drawn.
    (238, 238, 0):    'a',
    (238, 202, 0):    'N',
    (238, 167, 0):    'M',
}

SPIDEY_RED_RAMP = [(0.459, 0.000, 0.000), (0.655, 0.000, 0.000),
                   (0.792, 0.000, 0.000), (0.933, 0.165, 0.000),
                   (0.933, 0.333, 0.000), (0.933, 0.459, 0.000)]

# The symbiote, which is the easy one of the pair.
#
# He is one hue from top to bottom, so his four near-blacks and the two greys
# above them are six rungs of a single ramp with nothing left over and nothing
# to collapse \u2014 the opposite of the red suit's problem.
#
# His spider stays white, which is the rule the first import arrived at the
# hard way: the chest mark was the obvious tell until you draw it in
# `Health.good` and find that a white spider turning green is not his spider
# any more. White is what it is drawn in and white is what it stays, on
# `light` and `silver`, while the sense above his head does the moving.
SPIDEY_BLACK_SLOTS = {
    (15, 0, 26):      'D',
    (24, 0, 51):      'S',
    (23, 28, 56):     'B',
    (33, 40, 86):     'H',
    (74, 76, 91):     'W',
    (131, 134, 162):  'X',
    (255, 255, 255):  'w',          # the chest spider and the lenses
    (188, 193, 238):  'e',
    (52, 52, 52):     't',
    (0, 0, 0):        'k',
    (238, 238, 0):    'a',
    (238, 202, 0):    'N',
    (238, 167, 0):    'M',
}

SPIDEY_BLACK_RAMP = [(0.059, 0.000, 0.102), (0.094, 0.000, 0.200),
                     (0.090, 0.110, 0.220), (0.129, 0.157, 0.337),
                     (0.290, 0.298, 0.357), (0.514, 0.525, 0.635)]



HULK_SLOTS = {
    # The body. Five greens, drawn as a ramp, used as one — the sixth is a
    # single stray pixel that folds into the deepest.
    (0, 72, 0):       'D',
    (0, 80, 0):       'D',
    (0, 112, 0):      'S',
    (0, 144, 0):      'B',
    (0, 176, 0):      'H',
    (0, 208, 0):      'W',
    # The torn trousers. See the note above on what this costs.
    (112, 0, 32):     'q',
    (80, 0, 0):       'j',
    (64, 0, 0):       'V',
    (32, 0, 0):       'k',
    (0, 0, 0):        'k',
    # The tell: the belt, the teeth and his eye.
    (255, 255, 255):  'a',
    (240, 240, 240):  'a',
    (176, 176, 176):  'N',
    (112, 112, 112):  'M',
}

# His five, with a sixth carried on past the brightest green he is drawn in —
# `Expression` reaches for the top of a ramp when a character flares, and
# repeating the fifth would flare him into a flat patch.
#
# The drawn five step by exactly 32/255 in green and nothing else, so the
# sixth continues that step. Its red and blue come up with it rather than
# staying at zero: a specular rung is a surface catching the light, and at
# full saturation it reads as more green rather than as brighter green.
HULK_RAMP = [(0.000, 0.314, 0.000), (0.000, 0.439, 0.000),
             (0.000, 0.565, 0.000), (0.000, 0.690, 0.000),
             (0.000, 0.816, 0.000), (0.188, 0.941, 0.188)]


# **The red takes the ramp**, which on this sheet is not a judgement call: it
# is 3,497 of his 4,396 drawn pixels, it carries six separable tones, and it
# is the armour itself rather than trim on top of it. The gold mask, the
# silver waist and the reactor divide what is left.
#
# **Forty-seven reds for six rungs**, and forty-one of them are a single
# pixel each. The sheet has been through a lossy re-save somewhere: under the
# seven tones somebody chose there is a haze of near-misses — (121, 21, 19)
# with 665 pixels, and then (122, 21, 19), (123, 20, 18), (124, 20, 18) with
# one to nine each, all within a hundredth of a luminance of it.
#
# Listed rather than snapped, which is the opposite of what Doom's sheet and
# Thor's needed. Snapping is for art being scaled *down*, where a cell covers
# a couple of dozen source pixels and the damage is outvoted. Here the scale
# is 1:1 and a cell is one pixel, so there is no vote to hold — every stray
# would simply win its own cell. Naming all forty-seven costs four lines of
# table and keeps the exact-table guarantee the rest of this file runs on: a
# sheet that changes raises a `KeyError` rather than quietly looking slightly
# wrong.
#
# **The gold loses a plane and the silver keeps all of its own.** The mask is
# drawn in four tones and the palette has three warm slots that stay in order
# — `gold`, `goldShade`, `bronzeShade` — so its two darker olives merge. The
# fourth tone is the shadow under his jaw and it merges upward, into brown
# rather than into grey: `ink` would have matched the luminance almost
# exactly and taken half his face to neutral, which is a Thor's-hair problem.
# A gold mask whose shadow is not gold is somebody else's helmet.
IRONMAN_SLOTS = {
    # The armour, deepest first.
    (23, 5, 4):       'D', (40, 1, 1):     'D', (44, 9, 7):     'D',
    (45, 9, 7):       'D',
    (72, 5, 5):       'S', (95, 0, 0):     'S',
    (128, 0, 0):      'B', (118, 9, 9):    'B',
    (121, 21, 19):    'H', (122, 21, 19):  'H', (123, 20, 18):  'H',
    (124, 20, 18):    'H', (125, 20, 18):  'H', (126, 19, 17):  'H',
    (127, 20, 18):    'H', (128, 18, 16):  'H', (128, 20, 18):  'H',
    (129, 19, 17):    'H', (130, 17, 15):  'H', (130, 17, 16):  'H',
    (131, 17, 15):    'H', (133, 18, 17):  'H', (136, 18, 16):  'H',
    (138, 14, 12):    'H', (138, 17, 16):  'H', (139, 13, 12):  'H',
    (140, 17, 15):    'H', (142, 12, 11):  'H', (142, 16, 15):  'H',
    (145, 11, 10):    'H', (147, 10, 9):   'H', (158, 13, 12):  'H',
    (169, 10, 9):     'H', (171, 10, 9):   'H',
    (154, 28, 24):    'W', (155, 28, 24):  'W', (156, 28, 24):  'W',
    (157, 28, 24):    'W', (160, 28, 24):  'W', (161, 28, 24):  'W',
    (165, 27, 24):    'W', (171, 27, 24):  'W', (182, 27, 24):  'W',
    (190, 26, 24):    'W', (191, 26, 24):  'W', (201, 26, 23):  'W',
    # Twenty-one pixels, which is what `chassisSpec` is supposed to be: the
    # lit edge of a shoulder, a knuckle and the top of one boot.
    (250, 83, 83):    'X',
    # The mask.
    (224, 224, 111):  'o',
    (164, 134, 28):   'n',
    (159, 111, 0):    'x', (128, 128, 0):  'x', (89, 89, 0):    'x',
    # The waist plate and the plate on his thigh. Four greys onto four
    # slots in order, the only merge being pure black with the near-black
    # under it.
    (150, 148, 150):  'e',
    (128, 128, 128):  'm',
    (91, 91, 91):     't',
    (49, 49, 49):     'k', (0, 0, 0):      'k',
    # One pixel of navy on his hip, which is a stray rather than a colour —
    # there is nothing else blue on this drawing. Filed with the linework.
    (0, 37, 97):      'k',
    # The reactor, filed as silver here and promoted by `reactor()`. See the
    # note on `REACTOR` for why it cannot be done by colour.
    (255, 255, 255):  'e', (255, 255, 254): 'e', (190, 222, 231): 'e',
    (69, 169, 193):   'm',
}

# **The bottom two rungs are lifted and the rest is the sheet's.** The same
# bargain Thor's ramp makes, forced by the same thing: his drawn ramp is
# bottom-heavy — four of its six tones sit under a fifth of full brightness —
# and the deepest two land at 0.075 and 0.098, which is at or under the
# drawer's own material. Drawn as sampled, 1,740 cells of him, every shadowed
# plane of the armour, sat *in* the drawer rather than on it.
#
# Lifted to 0.116 and 0.143, which is as far as the lift can go: the rung
# above is the sheet's own (118, 9, 9) at 0.163, and overshooting it puts the
# ramp out of order — which is worse than a dark rung, because a ramp that
# climbs and then steps back down shades every curve on him inside out. The
# hue is untouched and the four rungs above are exactly the tones the artist
# chose: (118, 9, 9), (121, 21, 19), (154, 28, 24) and the rare (250, 83, 83).
IRONMAN_RAMP = [(0.282, 0.047, 0.039), (0.353, 0.055, 0.047),
                (0.463, 0.035, 0.035), (0.475, 0.082, 0.075),
                (0.604, 0.110, 0.094), (0.980, 0.325, 0.325)]


# **The suit takes the ramp**, which on this sheet is not close: ten blues
# against four of anything else, over three quarters of his drawn pixels, and
# it is the costume rather than trim on it. The gloves, boots and belt are
# separated from the suit's dark end **by saturation rather than luminance**,
# the split Thor's gold needed — they run the same blue-violet hues at 0.17 to
# 0.35 saturation while the suit's darkest shadow is still above 0.6, and
# sorted by brightness alone his boots came back as more suit.
#
# They land on `glass` and `ink` rather than on the ramp's bottom rungs, which
# keeps them reading as a different material instead of as more shadow. The
# knuckle highlights were on `silverShade` for a version and had to come down:
# at 0.53 luminance against a drawn 0.30 his gloves read as chrome.
#
# **The skin gets three slots for eleven tones** and that is simply what the
# palette has — `cream`, `bronze`, `bronzeShade` are the warm ladder, and the
# first cut put the top three tones on `cream` and washed his face out at
# 0.93 against a drawn 0.79. Only the two brightest are cream now. His hair
# shares `bronzeShade` with the deepest skin shadow, which at a head of
# twenty-odd cells is a merge nobody can see.
REED_SLOTS = {
    # The suit, deepest first. The dominant tone is (33, 97, 199) at a fifth
    # of him, and it sits on `base` where a dominant tone belongs.
    (6, 25, 106):     'D', (14, 34, 60):   'D', (15, 37, 81):   'D',
    (9, 38, 120):     'D', (4, 16, 88):    'D',
    (16, 48, 97):     'S', (5, 50, 142):   'S', (18, 47, 127):  'S',
    (21, 58, 141):    'B', (23, 72, 163):  'B', (14, 79, 179):  'B',
    (39, 80, 160):    'H', (18, 87, 192):  'H', (30, 85, 179):  'H',
    (33, 97, 199):    'H', (48, 96, 181):  'H', (33, 103, 215): 'H',
    (49, 107, 204):   'W', (47, 112, 218): 'W', (43, 116, 230): 'W',
    # 8% of him, which is how much of a front-lit figure is lit.
    (53, 125, 234):   'X', (48, 125, 250): 'X',
    # The gloves, the boots and the belt.
    (12, 13, 19):     'k', (4, 17, 39):    'k', (19, 22, 35):   'k',
    (8, 21, 53):      'k', (7, 9, 4):      'k', (38, 36, 31):   'k',
    (60, 38, 21):     'k',
    (31, 31, 48):     'v',
    (41, 43, 67):     't', (34, 52, 86):   't', (59, 59, 86):   't',
    (36, 61, 106):    't', (49, 70, 111):  't', (37, 74, 134):  't',
    (51, 80, 156):    't', (56, 93, 167):  't', (73, 72, 104):  't',
    (94, 96, 97):     't', (120, 125, 125): 't',
    # His face and hair.
    (253, 201, 150):  'c', (244, 191, 141): 'c',
    (226, 180, 136):  'z', (222, 163, 116): 'z', (206, 155, 111): 'z',
    (197, 144, 87):   'z',
    (184, 126, 76):   'x', (156, 111, 78): 'x', (140, 89, 50):  'x',
    (125, 100, 73):   'x', (115, 68, 37):  'x', (91, 57, 31):   'x',
    # The emblem and the streaks at his temples, which are the same white.
    # `emblem()` is what tells them apart, and it has to be the box: there is
    # no colour here that is the badge and not his hair.
    (243, 231, 241):  'w', (239, 232, 229): 'w', (221, 213, 207): 'w',
    (215, 212, 213):  'w', (211, 197, 183): 'w', (199, 191, 196): 'w',
    (171, 173, 174):  'e', (160, 160, 167): 'e', (145, 143, 147): 'e',
}

# Six rungs, the sheet's own, untouched. He is the first figure on this shelf
# that needed no lift at the bottom: his deepest blue is 0.112 luminance but
# it is a *saturated* navy rather than a near-neutral, so it holds its hue
# against the drawer's material where Thor's and Iron Man's greyed out.
# Cyclops ships a deep of 0.110 for the same reason.
REED_RAMP = [(0.024, 0.098, 0.416), (0.082, 0.227, 0.553),
             (0.090, 0.282, 0.639), (0.129, 0.380, 0.780),
             (0.169, 0.455, 0.902), (0.188, 0.490, 0.980)]


def by_table(grid, slots, ramp, who):
    """Map each sampled cell straight onto its slot."""
    rows = []
    for row in grid:
        line = ''
        for cell in row:
            if cell is None:
                line += '.'
                continue
            key = tuple(int(v) for v in cell)
            if key not in slots:
                raise KeyError(
                    f"{key} is not in {who}. The sheet has changed, or it is "
                    f"being averaged rather than point-sampled \u2014 a blend of "
                    f"two of his colours is not one of them.")
            line += slots[key]
        rows.append(line)
    return rows, ramp


# The suit, as the Human Torch sheet has it. Shared on purpose: the two
# sheets were drawn by different hands for different games and her navy is
# four times darker than his blue. Sampled from her own art she comes out a
# silhouette, and two people in the same uniform in visibly different
# uniforms is not a team.
SUIT_RAMP = [(0.106, 0.176, 0.455), (0.125, 0.259, 0.545), (0.133, 0.306, 0.671),
             (0.133, 0.357, 0.753), (0.161, 0.404, 0.808), (0.173, 0.514, 0.894)]


def sue(grid):
    """The Invisible Woman sheet, which needs its own rules.

    Her suit's rungs are **stretched** across her own range rather than read
    off absolute luminance. Everything else here maps a tone onto the
    nearest rung by brightness, which works while the art is lit the way
    this cast is lit; her sheet runs from 6% to 28%, so every cell of it
    lands on the bottom rung and she comes back as a silhouette.
    
    Stretched linearly, and not by percentile — which was the first attempt
    and collapsed. Her art is three heavily repeated tones and very little
    else, so half the pixels share one value: cut into six by rank, four of
    the cuts land on that same value and every one of those pixels still
    gets the same rung. Spreading her range end to end keeps the few
    highlights she does have as highlights.
    """
    # Through `family`, so this is the same 0-to-1 luminance the comparison
    # below uses. Computed inline it came out on the 0-to-255 scale, every
    # cell read as darker than the darkest cut, and she rendered as one flat
    # navy shape — which looked exactly like art that was simply flat.
    blues = sorted(family(*c)[1] for row in grid for c in row
                   if c is not None and family(*c)[0] == 'blue')
    # Trimmed ends, so one stray anti-aliased pixel does not set the range.
    lo = blues[int(len(blues) * 0.02)] if blues else 0.0
    hi = blues[int(len(blues) * 0.98)] if blues else 1.0
    span = max(0.01, hi - lo)

    rows = []
    for row in grid:
        line = ''
        for cell in row:
            if cell is None:
                line += '.'
                continue
            fam, lum, sat = family(*cell)
            hue, _, _ = colorsys.rgb_to_hls(*[v / 255 for v in cell])
            deg = hue * 360
            if 25 <= deg <= 70 and sat > 0.25 and lum > 0.34:
                line += 'c' if lum > 0.74 else ('o' if lum > 0.50 else 'n')
            elif (deg <= 25 or deg >= 330) and lum > 0.40 and sat > 0.15:
                line += 'z' if lum > 0.58 else 'x'
            elif lum < 0.055:
                line += 'k'
            else:
                at = int((lum - lo) / span * len(RUNGS))
                line += RUNGS[max(0, min(len(RUNGS) - 1, at))]
        rows.append(line)
    return stamp(rows, 'sue')


if __name__ == '__main__':
    from mascot import png, swift
    import mascot
    for kind in ('fire', 'suit', 'sue', 'spidey', 'symbiote', 'doom',
                 'cyclops', 'hulk', 'thor', 'ironman', 'reed'):
        # Per figure, not once: `mascot` works in module-level W/H and Doom's
        # frame is wider than everybody's.
        mascot.format(FIGURES[kind].get('width', CELLS_W), CELLS_H)
        rows, ramp = trace(kind)
        open(OUT + f'traced-{kind}.txt', 'w').write(swift(rows))
        lit = sum(1 for r in rows for c in r if c != '.')
        print(f'{kind}: {lit} lit cells, ramp '
              + ' '.join(f'#{int(c[0]*255):02x}{int(c[1]*255):02x}{int(c[2]*255):02x}'
                         for c in ramp))
        png(OUT + f'traced-{kind}.png', rows, ramp, scale=5, tint=(0.95, 0.35, 0.12))
