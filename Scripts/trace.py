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
}

# `bounds` is the figure's own columns, and it is not an optimisation.
#
# The window this grid samples is 221 source pixels wide — 96 cells at the
# scale a figure on a shared sheet works out to, which is wider than the
# figure. Cyclops's neighbours in his row sit twelve and fifteen pixels from
# him and arrived down both sides of him as floating scraps of somebody else.
# A sheet with one figure on it never had to say where that figure stopped;
# a sheet that is a grid of them does.
#
def is_bg(p, page=None):
    """Whether a pixel is the sheet's background.

    `page` names the background colours outright, for a sheet that is not
    drawn on white — which by now is every sheet but the Fantastic Four's.
    A set rather than one colour, because a page is rarely only itself: Doom's
    green screen comes with a halo where it meets the figure, and listing that
    halo as page is what stops it tracing in as a rim of chassis round him.
    """
    if page is not None:
        return tuple(p[:3]) in page
    r, g, b, a = p
    return a < 24 or (r > 238 and g > 238 and b > 238)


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
                 'cyclops'):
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
