# PR Radar

A floating macOS badge that answers two questions without opening a browser:
**who is waiting on me**, and **how is my own work doing**.

It sits above every window, sized to match your Dock icons, and expands into a
drawer when clicked. Setup lives in [README.md](README.md).

---

## The badge

With a mascot chosen — which is the default — the badge **is** the character:
a 48×48 pixel-art sprite with a counter chip beneath it for each count that
isn't zero. **The number is the coloured thing, not the plate behind it** — a
dark chip with the count in `Health.tint`. It was the other way round, accent
fill with the digits punched out in white, which at the badge's scale is a
solid lozenge of saturated colour sitting beside a character who is already
carrying the mood. The plate is `glass` rather than `outline` so it is a shade
off its own ring and reads as a chip with an edge; the badge has no halo, only
a drop shadow, so that edge is the whole of what separates it from a
wallpaper.

**The character can face the other way.** "Face the other way" on the badge's
own right-click menu mirrors him on the vertical axis, which is a preference
about where you park the badge rather than a better default — a figure on the
right-hand edge of the screen is drawn looking off it. It lives on that menu
for the same reason the size slider does: it is a fact about the thing being
right-clicked, and the result is only visible while looking at the badge.

Only the character turns. The mood mark is a glyph and the counter chips are
numbers, and a flipped `12` is not a number. Nothing is re-shaded on the way
either — a traced figure is lit from wherever its artist lit it, and swapping
the highlights to the other side would be repainting somebody's drawing rather
than turning it round. The one exception is Mr Fantastic, who has a numeral
*printed on him*: his chest four is turned back after the rest of him turns,
because a mirrored four reads as a bug rather than as a costume seen from the
other side.

See [Mascots](#mascots) below. Turn the mascot off and you get the
original badge, described here, unchanged.

A rounded-square tile carrying a pull-request glyph, with **two Dock-style
count badges** — identical in size and styling, differing only in colour and
corner:

| | |
|---|---|
| **Red, top-right** | review requests waiting on you — work you owe other people |
| **Green, bottom-right** | your own PRs that are ready to merge |

They are kept separate so each number means exactly one thing. Both follow the
**repository filter**: pick a repo and the counts show only that repo's work,
because "I'm in this repo today" is a scope rather than a temporary view. The
author and state filters deliberately do *not* affect them — the badge would
otherwise flicker every time you poked at a menu. A
[snoozed](#snoozing) row does leave the red count, which is the one exception
and is argued where it is made: the badge answers *what is waiting on me*, and
a pull request parked until Monday is not. The red count is
tinted by how stale the *oldest* request is: blue under a day, amber at 1–3
days, red beyond 3 — so a queue that has gone unattended looks different from a
fresh one at a glance.

The green badge is deliberately about **merging, not breakage**. Failing checks
and conflicts colour the row inside the drawer, but they do not appear on the
tile; the tile is for "go press the button".

Other behaviour worth knowing:

- **Drag it anywhere.** The position is remembered across restarts, and is
  clamped back on-screen if you change resolution or unplug a monitor — the
  moment the displays change, and again on the next launch, so a badge parked
  on a monitor you have since closed the lid on comes back rather than being
  restored to a screen that is not there.
- **Sized to your Dock**, read from `com.apple.dock tilesize` at launch, so it
  reads as a peer of your other icons rather than an oversized sticker. That is
  the starting point, not a fixture — see below.
- **Drag a corner to resize it.** The pointer turns into a diagonal resize pair
  over any of the four corners, and a closed fist while you drag, so hovering
  and grabbing never look the same — the same rule the drawer's edge follows.
  The corners are the *character's*, not the window's — see below. The middle
  third stays move-and-click whatever the size, and a corner press that never
  travels still opens the drawer.
- **Adapts to appearance** — black tile with a white outline in Dark, inverted
  in Light. It follows the system setting rather than sampling the desktop
  behind it, because reading those pixels would need Screen Recording
  permission for an icon colour.
- **Hides itself** when there is nothing waiting and you have no open PRs, and
  reappears on the next request.
- **A grey `!`** means the token broke. That state is deliberately distinct
  from a count of zero, so a broken setup never looks like an empty queue.

### On resizing

It scales as a **square**, from one number. Tile, glyph, counter chips and the
character's sprite scale all derive from it, so there is nothing to get out of
proportion and no aspect ratio to distort the pixel art. Free width and height
were considered and dropped for exactly that reason.

The range is **28 to 128 points** — the smallest and largest real Dock tile
sizes. Below the floor the counter's 3×5 digits stop being a number; above the
ceiling it stops reading as a Dock peer and starts reading as a window. Your
size is remembered across restarts, like the position.

**Unless the Hulk is showing, in which case the ceiling is 256.** He is the
one character allowed past it and the only one who will ever be — a ceiling
everybody can raise is not a ceiling, and the reason for this one is real.
The slider in settings, the slider on the badge's own right-click menu and
the corner grips all get longer together, because all three ask the same
character the same question.

The floor does not move with it. That is set by the counter's digits going
illegible, which is a fact about the digits rather than about who is standing
next to them — and a Hulk who could also be dragged to half the size of
everybody else is not the joke.

Switching to another character **clamps the badge back down** to 128 if it
was above it. Switching *to* him changes nothing on screen: it raises what
the badge may be dragged to, so the gag is that you can make him enormous
rather than that he arrives that way and has to be put back.

**The badge rests exactly where you let go.** Nothing snaps.

That is a deliberate reversal. A sprite is only crisp when one source pixel
covers a whole number of *device* pixels, and everywhere else in the app —
the header, the room, the banner — still obeys that. The badge used to as
well, and it made the drag unusable: the sizes a character can be drawn
crisply at are its cell height over the backing scale apart, which is **54
points on a 1× display**, leaving exactly **two** reachable sizes inside
bounds of 28 and 128. You pulled a corner, nothing happened, and then the
badge jumped the whole way — and letting go could move it half a badge again
from where the pointer was.

So the badge is the one surface that comes off the pixel grid, because it is
the one surface you *aim* at a size. A drag that answers a different question
from the one your hand asked is the worse bargain.

Every cell is drawn from one **device-pixel boundary to the next** rather
than as `scale` wide from wherever it lands. At a whole scale those are the
same rectangle; at a fractional one they are not, and the difference is the
whole thing. A rect with fractional edges is antialiased, and two neighbours
sharing a boundary each cover part of the same device pixel — compositing two
half-covers gives three quarters, not one. Over 48 cells that is a grid of
translucent seams, and the badge reads as *see-through* rather than as soft.
Snapping the edges makes adjacent cells share one exactly, so nothing is
antialiased and nothing is partly transparent. The price is that cells differ
by a device pixel here and there, which is what nearest-neighbour has always
looked like.

**Settings ▸ Appearance has a slider** for the same number. Dragging a corner
is the direct way and stays the discoverable one; the slider is what you reach
for when the badge is behind a window, or when you want a size rather than a
gesture. It goes through the same path the grips do, so the badge re-frames as
it moves rather than waiting for something else to ask for a layout.

The only limit left is the **counter's digits**: below about 10 points a 3×5
digit stops being a number, so the badge stops shrinking there whatever the
pointer does. That is a legibility floor, not a pixel-grid one. The plain
tile has no art to keep crisp and never had either constraint.

The grips sit on the **character, not the panel behind it**. The window is
deliberately larger than the art it carries: a widget reserves the mood-mark
gutter whether or not a mark is showing, and keeps bob room under the
character's feet, so with no counts up the art fills barely two thirds of the
height. How much of its 48x48 cell each character fills differs too — Gourd
fills his row edge to edge where Rattle leaves four columns clear each side. Anchored to the
window, the resize cursor appeared in a different place for every character and
came up over empty desktop; anchored to the art, it is always on the edge you
can see. The halo and drop shadow count as art, since they are drawn.

The plain tile uses its **square body** rather than the count badges overhanging
its corners, so the grips hold still when a count appears or goes away — and
those badges sit centred on the very corners the grips already cover.

**Widget size** sits in the badge's own right-click menu, as a live slider:
drag it and the widget resizes under the pointer with the menu still open.

That is a deliberate exception to the rule the rest of that menu follows. The
mascot picker, **Start at login** and **Reset badge size** all used to live
there and were moved into the settings room, because two places to change one
setting is two places to keep agreeing with each other. Size is the one that
earns a second home, and because of *what it acts on* rather than how handy it
is: every other setting is a fact about the app and reads the same wherever
you change it, while this one is a fact about the thing you are right-clicking.
Sending somebody to a room that covers the badge in order to resize the badge
is the one case where the second home is not a duplicate. The slider is dimmed
with the widget hidden, since there would be nothing on screen to size.

Dragging a corner grip is still the direct way and stays the discoverable one.
**Reset badge size** lives in the settings room, next to the same slider from
the other end — a badge dragged down to its floor on a busy desktop is fiddly
to grab again.

---

## Reviews tab

PRs waiting on your review. Each row shows the title, number, repository,
author with avatar, and how long ago you were asked — colour-coded by age,
over a band saying what the review will cost you.

### What a review will cost

The row used to answer *who asked and how long ago* and nothing else. A
forty-line change and a fourteen-hundred-line one were the same row, a pull
request whose CI had already failed looked exactly like one worth starting, and
a ping aimed at you alone was indistinguishable from a team ping that went to
six people. Four chips answer those:

| Chip | What it says |
|---|---|
| `+120 −40 · 6f` | how much there is to read, tinted past 250 lines and again past 1,000 |
| `checks green` · `checks failing` · `checks running` | GitHub's rollup verdict for the head commit |
| `only you` · `3 others` | reviewers still being waited on who are not you and not a team of yours |
| `2 approved` | live approvals already in — yours may not be the one holding it up |

All of it rides the fragment the list was already fetching, so it is the same
single round trip it has always been. The rollup's **verdict and nothing under
it**: triage asks one word, and the per-check breakdown is the My PRs tab's job
at a hundred context nodes per pull request — which here would be a hundred
times thirty times one alias per team.

Three rules keep it honest:

- **The sizes arrive together or not at all, and missing is not zero.** A row
  nobody measured wears no chips at all rather than claiming `+0 −0 · 0f`,
  which is the same class of answer as a failed branch compare rendered as "up
  to date". A row redrawn from a year-old auto-review record is exactly that
  case.
- **No rollup is not a passing rollup.** A repository with no CI and one whose
  CI has not started are both honestly *nothing to say*, and neither is green.
- **Approvals are live ones, and never yours.** A dismissed approval is not an
  approval, by the same rule the lead chip follows, and a row telling you
  somebody has approved this when the somebody is you is the list answering
  itself.

### What the author said

A title and a diff size tell you how big a review is. The **description** is
where people write the things that decide whether to start it at all — *"don't
review yet"*, *"part 2 of 3"*, *"only the last commit is new"* — and the row
could not say any of it.

So one line of it sits under the title, dimmed and clipped, with the rest on
the tooltip. One line rather than three: it is context for the title rather
than a second title, and a row that grew three lines of somebody's template
would cost more than it told you.

**Not the literal first line.** Real descriptions open with a template
heading, an HTML comment nobody deleted, or a rule, and a row reading
`## Summary` is worse than a row reading nothing because it looks like the
feature working. Headings are skipped in both markdown forms — the `##` kind
and the kind underlined with `---` on the next line — along with comments,
rules, and the empty checkboxes a template leaves behind.

It reads the **raw markdown** rather than GitHub's plain-text rendering, which
was the first thing tried and is wrong for exactly the reason it looked right:
`bodyText` is smaller on the wire and strips the markup, so a real pull request
came back with its first line as the bare word `What` and the row printed it.
The markup is what tells a heading from a sentence.

A line wrapped wholly in bold is unwrapped, since that is a heading in
disguise — but emphasis *inside* a sentence is left exactly as written.
Stripping it is how `a **hard** no` becomes a different sentence in a flatter
voice.

### What changed since you last reviewed it

A re-requested pull request is the most wasteful row in the queue: you have
already read it, and the list hands it back with nothing to say whether twelve
lines moved or the whole thing was rewritten.

So a row you have reviewed before offers **Open Changes Since Your Review** in
its context menu, which opens GitHub's two-commit view — the diff between the
commit you reviewed and the head — rather than the whole thing again. Every row
this appears on is a re-review by construction: the rule below only keeps a
pull request whose newest ping is newer than anything you did to it.

It used to be a chip on the row as well, reading `14 commits since your
review`, beside the one below counting the same commits since PR Radar's run.
Two counts of the same pushes, differing only in which reader they were
measured from, read as one fact stated twice — and the count that decides
something is the one below, which says whether the findings on the strip are
worth re-running. What was worth keeping here was never the number but the
link, so the link is what stayed.

It is offered only when **both ends of the range are known**. GitHub's range
form silently falls back to the entire diff when an end is missing, which would
hand back the nine hundred lines this exists to avoid while looking like it had
worked. A review whose commit was force-pushed out of the branch comes back
with none, so that row has nothing to open.

The automatic review's pin is ignored here as it is in the rule below, for a
different reason. There it stops PR Radar's own review counting as *you* having
dealt with the pull request; here it stops a review you did not read the code
for from anchoring a diff labelled *since your review*. It went out under your
name, but the sentence would not be true.

### What changed since PR Radar reviewed it

The same question, asked of the other reader. The findings on the strip are a
verdict on one commit, and nothing on the row said which — so a review run on
Monday still read as the current word on the code five pushes later.

So a row whose branch has moved since the run carries
**`3 commits since PR Radar's review`**, now the only chip in that band. The
count is taken off the same commit page, against the moment the run finished;
twenty read with more behind them says `20+`, never `20`.

Two things it does not do, both deliberate:

- **It never says *nothing new*.** Nearly every row in this queue carries a
  run, so a chip on all of them saying the findings are still current would be
  a chip nobody reads, and a row with nothing to re-run should be a row with
  nothing in that band.
- **It is never a link.** A run is not a review GitHub knows about, so there is
  no commit recorded against it and no two-commit diff to open. That also means
  a force-push which rewrites committer dates reads here as nothing new — the
  one case this cannot see, and the price of not storing a commit id per run.

The run is looked up by pull request rather than by the ping it answered. A
re-request starts a fresh record, so the ping-keyed answer for a row that has
just been pinged again is always *never*, when the truth is that PR Radar read
it on Tuesday. The chip is about the code, not about the question. A run that
failed or was skipped is not a review to measure from.

### What counts as waiting on you

Both `review-requested:@me` and `team-review-requested:` for every team you
belong to, fetched in one GraphQL request and deduplicated. Team-assigned
reviews are invisible to the simpler query, which is why `read:org` is needed.

### How a PR leaves the drawer

```
latestPing = newest review request aimed at me (directly or via a team I'm in)
myActivity = newest review or comment I authored on that PR
show       = latestPing exists AND (no activity OR myActivity < latestPing)
```

Approve and Request-changes need no special handling: GitHub clears the review
request server-side, so those PRs simply stop coming back.

A **Comment**-type review does *not* clear it, which is the whole reason the
rule above exists — leave a comment and the PR still leaves your drawer,
because your attention has demonstrably been on it.

Anchoring to the *latest* ping is what makes re-requests work. A PR you already
reviewed resurfaces the moment someone asks you again, rather than staying
dismissed forever.

Polling runs every 60 seconds, so a review you submit clears within a minute.

### Sorting and filtering

Sort by oldest first (the default, so the most overdue is on top), newest
first, author A–Z, or **smallest first**, which is how a queue of six actually
gets cleared.

Smallest-first is the one ordering with an unknown in it. A row whose signals
never arrived has no size, and sorting it as zero would float it to the very
top claiming to be the quickest thing in the list — so unknowns go last, among
themselves oldest first, which is where the default would have had them anyway.

Filter to a single author, with a count beside each name. Beside it sits a
**triage filter** — *CI not failing*, *nobody has approved* — which is a second
axis rather than another entry in the author menu, in the same sense the
pancake button is a second axis on My PRs: *small ones nobody has looked at* is
one question, and it takes two controls to ask it.

That filter is **symbol only and conditional**, and both halves are forced. The
bar genuinely runs out of room — with a long repository name picked its pills
measure 405 of an available 440, and a `Menu` label carrying `.fixedSize()` is
clipped past the edge rather than shortened — so the words live in the tooltip,
exactly as the sort control's do. And it appears only when one of its options
could actually hide something, which is the rule the pancake button follows: a
filter that can only ever return everything is worse than no filter.

A row whose signals never arrived **matches every filter**. Hiding it would be
failing it for a test it was never given, and this list's whole job is to be
the complete account of what is waiting on you.

While filtered, the tab reads `N/M` so the drawer count never silently
disagrees with the badge. An author filter is deliberately *not* persisted, and
clears itself if that author's PRs are all reviewed — either would otherwise
leave you staring at an empty drawer next to a non-zero badge. The triage
filter *is* persisted, because the two are not the same kind of narrowing: an
author filter names a person who may have nothing outstanding tomorrow, where
"don't show me pull requests whose CI is already red" is a standing preference
about the work.

---

## Snoozing

A pull request leaves the Reviews list when you comment on it or review it.
That rule is what makes the list honest, and it also leaves no way to say *not
until Thursday* except by writing a comment you do not mean — lying to the one
list that does not lie to you.

Right-click a row and put it down: **for an hour**, **until tomorrow morning**,
or **until Monday morning**. It comes back on its own.

A snooze is keyed on the **ping key**, which carries the timestamp of the
request it answers — so a re-request is a new key, and a row you put down last
week comes straight back the moment somebody asks you again. That is the
automatic review's pin making the same choice for the same reason: a key with a
request in it cannot outlive the request.

**A sleeping row leaves the badge as well as the list**, which is the part
worth arguing. The badge answers *what is waiting on me*, and a pull request
deliberately parked until Monday is not waiting on you now — going on nagging
about it is the thing the snooze was pressed to stop.

What the count must never be is *silently* short. So the tab strip carries
**`2 snoozed`** whenever anything is, next to the ready-to-merge count and for
the same two reasons: it is a fact about one tab rather than about the app, and
that band has the room the filter bar does not. Pressing it shows exactly what
has gone quiet, each row saying when it wakes and offering to wake now.

Some details that had to be decided:

- **The sleeping list is shown whole.** The triage and author filters narrow
  the work you are choosing between, and a row you have already chosen to put
  down is not in that choice. Hiding some of what you parked behind a filter
  set for another purpose is how a row gets lost.
- **"Until Monday" pressed on a Monday means next week.** The label says Monday
  because the week is what you are putting it down until, and a nine o'clock
  forty minutes away is not what anybody meant by it.
- **Everything asleep is not inbox zero.** The drawer says `All snoozed` rather
  than congratulating you for work you deferred an hour ago.
- **Showing the sleeping list is not persisted**, where the filter beside it is.
  It is a way of looking at the list rather than a preference about the work,
  and leaving it on across a restart would open the drawer onto rows that are
  all asleep beside a badge reading zero.
- **Pruning drops two kinds of rubbish for two reasons.** A wake time in the
  past has done its job; a key the fetch no longer returns belongs to a pull
  request that has been reviewed, merged or closed. The second half runs only
  on a round that reached every account — pruning against a partial list would
  quietly wake every row belonging to the account that was unreachable.

---

## My PRs tab

Your own open PRs, each row carrying the signals that decide whether it needs
you.

### The lead gate

The headline signal: **has a reviewer whose approval actually unblocks this
signed off?**

| Chip | Meaning |
|---|---|
| `lead: Alice` *(green, filled)* | a lead has a live approval |
| `lead needed` *(amber)* | no lead has approved yet |

Configured per team, and **empty by default** — until you set your leads the
chip always reads `lead needed`. See
[README.md](README.md#your-review-leads).

**Only live approvals count.** GitHub reports dismissed approvals in the same
place as current ones, and a dismissed approval is not an approval — it is why
a PR can look approved on GitHub yet still be blocked from merging. Counting
them would make this chip claim a PR is unblocked when it isn't.

Dismissed approvals are still *shown*, greyed, as `N dismissed`. Hiding them
would be the other way to lie: you would see `lead needed` with no explanation
of the approval that used to be there.

### Checks

`12 passed`, `2 failing`, `4 running` — from GitHub's check rollup for the head
commit, tallying both `CheckRun` and `StatusContext` entries, which report
their verdict in different fields. Cancelled and timed-out count as failures;
neutral and stale count as skipped. Hover for the failing check names.

**And how much of it is actually in the way.** `2 failing` counted a required
build and somebody's optional lint job identically, so a pull request could
wear the worst chip on the tab over two failures nothing gates on. The chip now
reads `3 failing · 1 blocking`, or `2 failing · none blocking` where nothing
failing is required — and plain **`2 blocking`** when every failure is a
required one, which is the common case and the one where naming both numbers
prints the same number twice.

`isRequired` takes the pull request as an argument, and a GraphQL argument
cannot refer to a sibling field — so inside a search that has not yet told us
the number, there is nowhere to write it. One alias per pull request with the
number interpolated is the only shape that can ask, which makes this a second
phase like the branch compare. It is sent **only for the rows that actually
have a failing check**: most pull requests are green, and re-fetching a hundred
context nodes per row per minute to learn that nothing is failing is the cost
the conflict counter already refuses to pay. On the common round no request
goes out at all.

Three states, not two:

| State | What the chip says |
|---|---|
| **not known** — the phase has not answered, or failed | `2 failing`, exactly as before |
| **verified none** | `2 failing · none blocking` |
| **named** | `3 failing · 1 blocking` — or `2 blocking` when that is all of them — and the tooltip names it |

Not knowing is where every row starts and where it stays if the phase fails,
and then the failure is treated as the worst it could be — the honest reading
of a question not yet asked. A *verified* empty is a different sentence and is
earned, the same way `conflicts · 0 files` is not a thing the row is allowed to
say.

A failure nothing requires drops the row from bad to attention. Whether the
chip is *filled* is decided elsewhere — see [the three bands](#the-three-bands)
below, where only one chip on a row is allowed to be.

### Branch state

Says what the branch needs rather than doing it:

| Chip | When |
|---|---|
| *(nothing)* | level with its base |
| `needs rebase · N behind` | the compare shows N commits behind |
| `needs rebase` | GitHub reports `BEHIND` but the count is unavailable |
| `conflicts · N files` | the branch conflicts, and `merge-tree` counted them |
| `conflicts` | it conflicts, but nothing could count the files |
| `base state unknown` | the compare request failed |

That last row matters: a failed lookup reads as *unknown*, never as "up to
date". Claiming a branch is current when it was never checked is the one
genuinely misleading answer available here.

Rebasing *from* the widget was built and then deliberately removed. Doing it
safely meant locating a local clone, parsing `git worktree list`, five safety
guards and a force-push — a lot of destructive machinery to save a command the
terminal runs better. Naming the state turned out to be the useful half.

### Everything else on the row

- **Open threads** — unresolved review threads, or a grey count when all are
  resolved. Opening one reads like a findings list on the Reviews tab, because
  a review thread and a finding are the same kind of thing: what was said,
  then `file:line`, then — if you click it — the code. The two share one
  control (`CodeToggle`) rather than agreeing twice. They did not, and the
  difference was never a decision: a thread showed its diff hunk permanently,
  so three threads was three hunks of code before a word of the conversation.
- **Merge blocker** — `ready`, `needs review`, `draft`.
- **Changes requested**, naming who.
- **Stack position** — `stacked on #100` on a child, and `restacks #101` on its
  parent, because rebasing a parent leaves its children needing their own
  restack. The first is dropped inside a stack group, where the PR it names is
  the row directly below it.
- **Diff size and age** — lines changed, files touched, how long it has been
  open.
- **How long it has been waiting on them** — `waiting 4d · alice`, or
  `waiting 4d · 3 reviewers` where several are outstanding, naming whoever has
  had it longest. See below.

Chips **wrap onto a second line** rather than running off the edge. A row can
carry five of them on a bad day, and the alternatives are both worse: squeezing
them truncates the words that make them worth reading, and letting the line
overflow pushed whatever sat to its right — the stack marker — out past the
row's edge, where it was clipped away entirely.

### Who is sitting on your work

The waiting clock above is per row, which is the right place for it and the
wrong place to notice the thing that matters: **four of your six pull requests
waiting on the same reviewer is one conversation, not four.** A list of rows
never says so — you read it four times and go on waiting.

So above the list, when somebody holds more than one: **`alice has 4 of yours ·
oldest 6d`**. Nothing is fetched for it; it is a group-by over the outstanding
reviewers the tab already has.

- **More than one is the whole point.** A reviewer holding exactly one of yours
  is already completely described by that row's own chip, and repeating it
  above the list would be the drawer saying the same thing twice in two sizes.
- **Sorted by how long, not how many.** Two pull requests sat with somebody for
  a week is a worse state of affairs than four they were handed this morning. A
  reviewer whose ask times are unknown sorts last, because not knowing is not a
  small number.
- **It counts that reviewer's own oldest ask**, not the row's headline. The row
  reports whoever has had it longest, and that is somebody else's clock.
- **It is scoped like the rows under it.** A roll-up over work the repository
  filter is hiding would be a line about pull requests that are not on screen.

### The three bands

A row's chips are drawn in three groups, with a wider gap between groups than
between the lines inside one:

| Band | What is in it |
|---|---|
| who has signed off | `lead needed` or `lead: Alice`, other approvals, `N dismissed` |
| what is blocking it | checks, the branch, and whatever the merge blocker adds |
| everything else | threads, how long it has been waiting on its reviewers |

Two of those bands existed already and the third was a catch-all that had grown
to carry the checks, the threads, the branch *and* the waiting clock — four
kinds of thing in one flow, wrapping wherever the width ran out, so the break
never meant anything. This is the argument the automatic review's strip already
makes about its own two bands: giving the decisions their own flow puts the
break where the meaning already is.

The gap between bands is deliberately more than twice the gap between wrapped
lines. With the two equal, a band boundary read as another wrap and the
grouping that was already there said nothing.

The dismissed count stays with the lead chip rather than moving to the third
band, because it exists to explain the `lead needed` beside it. Across a band
boundary it would be an orphaned number.

**Only one chip on a row is filled.** `2 blocking` and `conflicts` were both
solid red at once and the eye had nowhere to land, so among the chips carrying
the row's worst health exactly one is filled and the rest say the same thing
outlined. Red is still red either way; filling it is the row saying *this* is
the thing to look at. A good verdict is unaffected — a filled green
`lead: Alice` is the row being done rather than the row shouting, and two of
those never happen at once.

### Answering a thread

The whole conversation has been on screen since the row learned to open its
threads, and saying one word back meant a browser tab. That is an odd place to
stop: a reply is a far smaller thing than the Approve button this app already
has, and unlike an approval the person who wrote it can edit it afterwards.

So every unresolved thread has a reply box under it, and two buttons:
**Reply**, and a second one that follows what you have typed — **Reply &
Resolve** with a sentence in the field, **Resolve** with it empty. One button
rather than three controls sharing a 380-point row with a text field, and
resolving with nothing typed is a real case on its own: you fixed it and the
diff says so.

**The order is the whole of it: never resolve a thread whose reply did not
land.** A thread closed over a comment that is not there reads to every
reviewer as handled, and nobody looks at a resolved thread again. So the reply
goes first and a failure stops before the resolve, with the thread left open
and the sentence still in the field.

The other direction is tolerated, because it is safe: a reply that posted and
a resolve that did not leaves an open thread with your answer in it, which is
exactly where you were before pressing anything. The row says so and stops.

- **The field keeps what you typed when a send fails.** Losing a sentence to a
  dropped connection is the one outcome that would stop anybody using this
  twice.
- **The buttons go dead while a reply is in flight.** A second press on one
  already sending is how a sentence becomes two comments.
- **A resolved thread leaves the list at once**, and the count above it moves
  with it. The poll is sixty seconds and the mutation is instant; without that
  the thread sits there looking untouched for a minute, which is how somebody
  presses the button twice. It is forgotten once the fetch agrees — and a
  thread that somehow comes back still open stays hidden, because the press
  did happen and un-hiding it would look like the resolve coming undone.

### Asking somebody to look again

A reviewer asked for changes, you fixed it, and nothing you do to the branch
tells them so. The row offers **Ask Alice again**, which is GitHub's own
re-request: they are notified, and nothing on the branch changes.

It is offered **only** for reviewers who have already submitted a review. That
is narrower than it sounds like it should be, and the reason is worth stating:
somebody who simply has not looked yet is already in the request list, and
re-adding them does nothing at all. The only thing that would notify them is
removing and re-adding, which means a window where a failed second call has
quietly dropped a reviewer off your pull request — not a trade worth making for
a reminder. So the row says nothing rather than offering a button that looks
like it worked.

Bots are excluded by having no account id to name. There is nobody to ask.

### Waiting on them

The app could say to the hour what you owe other people and nothing at all
about the other direction. This row has carried its outstanding reviewers since
the tab was built and never drew them, so a pull request you asked three people
to look at four days ago looked exactly like one you opened this morning.

`ReviewRequest` carries no timestamp of its own — the live set says *who* is
outstanding and never *since when* — so the timeline is the only place the
other half of the clock is recorded.

Per reviewer it is the **last** ask that counts: being re-requested restarts
that person's clock, exactly as a re-request restarts yours on the Reviews tab.
Across reviewers it is the **oldest** of those the row reports, because the
question is how long this has been waiting on somebody and the answer is the
longest anybody has had it. A reviewer who has already reviewed is out of the
live set, so their ask stops ageing it.

It uses the Reviews tab's own staleness ladder — under a day, one to three,
beyond three — rather than a second one, so the two tabs cannot come to mean
different things by the same colour.

An ask older than the page the timeline reads leaves no timestamp. Then the
chip names who it is waiting on and **does not claim a duration**, and stays
grey: a duration that was never read must not be painted as fresh, which is the
answer `base state unknown` exists to avoid.

It sits last in the row's chips, after everything the branch needs doing to it,
because it is the one chip there about a person rather than about the pull
request.

### Stacks

Press the **pancake button** in the tab strip and the list narrows to PRs that
sit on each other, drawn as groups: outlined together, one outline per stack.

Everywhere else the list is a **flat list of rows, exactly as it always was**. A
plate and a column of pancakes is a lot of furniture to impose on someone who
asked to see their failing checks, so the whole treatment — groups, plates,
pancakes — belongs to that one button and appears nowhere else. The `stacked on
#100` chip is the normal list's way of saying it, and it comes back the moment
the button is off.

The button is a **second axis**, not another entry in the filter menu, so it
combines with whatever that menu is set to: *failing checks, and only in a
stack* is one question you can ask.

It **only appears when something in scope is stacked** — a filter that could
only ever return nothing is worse than no filter. Scoped by repository, since
that is a scope rather than a view; not by the filter menu, or the bar's
controls would come and go every time you changed the other one. Once it is on
it stays on screen whatever happens to your PRs, so the control that switched
it on is always there to switch it off.

Inside a group it is base last: the PR everything else sits on is at the bottom,
and each row wears a **stack of pancakes one taller than the row below it** — so
the base has one, the PR on top of it two, and so on. The group reads bottom-up,
which is the order it has to be merged in.

**Syrup is a garnish, not a layer.** It is its own narrow disc poured over the
top and it never counts, so a stack of one is one whole pancake with syrup on
it. Counting it would leave the base of every stack drawn as the one member that
is not a pancake. It also gives the marker a shoulder — without it, uniform
bands draw a rectangle of stripes and stop reading as a stack of anything.

Some details that had to be decided:

- **Stacks are what is on screen.** Links are resolved only among the PRs
  currently listed, so a repo or state filter that hides a chain's middle leaves
  two ordinary PRs rather than a group claiming a relationship it is not
  showing.
- **A group takes the place of its strongest member**, whatever the sort. A
  stack carrying one conflicted PR surfaces under needs-attention even when
  everything else in it is clean. Inside the group, order never changes — that
  order is a fact about the branches, not a preference.
- **A stack is a tree, not always a line.** Two PRs can sit on the same parent;
  both stay in one group, each branch's run kept together.
- **The group is identified by its base**, not its top, because PRs are pushed
  onto a stack far more often than slid underneath it. A group whose identity
  changed on every push would lose its measured height and resize the drawer
  each time.
- **Six pancakes is the cap.** Past that the marker would be taller than the row
  carrying it; the real depth is in the tooltip.
- **The marker's space is kept, not competed for.** The text column is given a
  width that already excludes it, so a crowded row wraps its chips instead of
  crowding out the pancakes — which used to make a deep stack's marker the most
  likely one to vanish.
- **The drawer still resizes by whole rows**, and a card's rows count. Treating
  a card as one indivisible row would leave a filtered list with a single legal
  height and a top edge that could not be dragged at all.

### Sorting and filtering

Sort by newest, oldest, recently updated, or needs-attention (worst health
first, ties broken by oldest — an old broken PR outranks a fresh one). Filter
to needs-lead, changes-requested, failing-checks, open-threads, or
ready-to-merge, with a count beside each — plus the pancake toggle above, which
is a second axis rather than another entry in that menu.

---

## Filtering by repository

Both tabs share one repository filter, for anyone whose work spans more than
one repo. The menu lists every repo appearing in *either* tab, with counts for
both (`acme/widgets-web — 2 review, 1 mine`), so it is obvious what
picking one will show.

**Pick as many as you like.** "I'm in this repo today" was the intent it was
built for, and plenty of days that is three of them — with one selection the
only way to see three was to see all twelve. Each entry toggles its own
repository, so picking a second widens the scope rather than replacing it. The
pill names one and counts several: `widgets-web`, then `3 repos`. Naming two
would not fit, and naming the first with a `+2` after it reads as though the
first one were the important one.

Nothing ticked is the same state as **All repos**. A scope that could be
narrowed to nothing would be an empty drawer with no filter visibly set.

It is validated name by name rather than all at once: with three repositories
picked and one of them finished, the other two are still exactly what you asked
for, and clearing the whole scope because part of it went stale would throw
away a choice that is still good. The stored value reads back as either a list
or the single string it used to be, so an upgrade does not silently widen the
scope on first launch.

It is shared rather than per-tab because "I'm in this repo today" is one
intent, not two. It also persists across restarts — which is safe because it is
re-validated on every refresh, rather than leaving you with two empty drawers
and no obvious cause.

While any filter is hiding rows, the tab reads `shown/total` — `My PRs 1/2` —
so a tab never claims a count the list below it isn't showing.

The author menu is also scoped by it, so it never offers you someone the repo
filter has already excluded.

---

## The keyboard

For a long time there was none. Every way into this app went through the
pointer — find a 48-pixel badge that may be behind a window, click it, click a
row — and the parts of this document that talk about reaching things talk about
cursor shapes and hit targets and nothing else.

**⌥⇧R opens the drawer from anywhere**, and closes it again. A shortcut that
only opened would leave you reaching for the mouse to put it away, which is the
thing it was pressed to avoid.

It is registered through Carbon's `RegisterEventHotKey`, which is the part of
Carbon macOS has never replaced and never removed. The modern-looking
alternative — a global `NSEvent` key monitor — needs **Accessibility**
permission, because it is a keylogger with a narrow filter and the system
rightly treats it as one. This app already refuses Screen Recording for the
sake of an icon colour; asking to watch every keystroke on the machine so a
panel can open would be a far worse bargain. `RegisterEventHotKey` asks the
window server for one chord and gets no prompt, because it is asking for
almost nothing.

A chord another app already holds fails at registration rather than silently
never firing, so the log says so. Pick a different one without a rebuild:

```sh
defaults write com.yourname.prradar hotkey.chord -string "cmd+ctrl+p"
```

A bare letter is refused: registered system-wide it would swallow that key in
every app on the machine.

### Once it is open

| Key | What it does |
|---|---|
| `↑` `↓`, or `k` `j` | move between rows |
| `Return` | open the selected pull request |
| `S` | snooze the selected review request for an hour |
| `Esc` | close the drawer |
| `⌘1` `⌘2` | Reviews, My PRs |
| `⌘R` | refresh |

The selection is a ring rather than a fill, so it sits over the hover
highlight instead of fighting it — the pointer and the keyboard can be on two
different rows at once and both have to stay legible.

Some details that had to be decided:

- **It is held as a row id, not an index.** A pull request arriving above the
  selected row on the sixty-second poll would otherwise slide the selection
  onto its neighbour, and `Return` would open something you were not looking
  at.
- **It stops at the ends rather than wrapping.** A list you are stepping
  through to clear is one you want to reach the bottom of and know it.
- **`S` is always an hour**, where the menu offers three lengths. A single
  keystroke should not be able to put something down until Monday without
  saying so; the longer ones keep their names on them.
- **A modifier held over a letter is not ours.** Only the tab switches and
  refresh are chords, so the drawer cannot eat `⌘Q`.
- **A text field owns every key it can use.** The "other" box on an
  auto-review row is a real field, and typing a sentence into it must not step
  the selection.
- **The selection does not survive the drawer closing.** Where the keyboard
  was looking is not a preference and not a fact about the work.

---

## The drawer

### Keeping it open

The drawer folds away by itself in three places: when you click outside it,
when another app takes the front, and when you open a pull request. All three
are the same statement — you are looking somewhere else now, and a panel
floating over what you are looking at should get out of the way.

**Keep the drawer open** in Settings → General turns all three off. It is off
by default, because a floating panel that never closes is permanently in the
way of somebody who did not ask for one. Turned on, it is also open from
launch rather than from the first click of the session: a drawer you have to
re-open once a day is not on screen, it is one click from being on screen,
which is what it already was.

What it does not touch is the deliberate closes. The × in the header, Escape
and the hot key still fold it away. A pin that swallowed those would be a
setting you could only turn off from inside the window it was holding open.

The bargain it makes is that hover only works in the key window of an active
app, so a pinned drawer sitting behind another app is inert — no row
highlights, no underlined titles — until you click it. That is the reason the
automatic close existed in the first place, and the reason this is a setting
rather than the behaviour.

### Why the filters are still their own band

Folding them into the tab strip was tried and reverted. The two bands look half
empty and they are — but only when nothing is selected. With a real repository
picked, the filter pills come to 406pt on their own, and the merged band
overflowed 440 by **334**. What looked like wasted space was the *empty* state
of a bar that fills right up.

Measuring it turned up an older problem: the filter bar was already overflowing
by 24pt on its own, once a long repository name and the stack toggle were both
showing. These pills are `Menu` labels carrying `.fixedSize()`, so they refuse
to compress — past the edge they are clipped, not shortened. So every label is
capped, and the sort control lost its word: an up arrow, a down arrow and
`textformat.abc` are the three answers, and spelling them out again cost 70pt
in a band that had none. The order it is sorted by is in the tooltip.

The tab strip's right side does get used — by the one thing that belongs to a
tab rather than to the app.

### Every room in the footer

The gear, the trophy and the wand sit together, bottom-left. Two of them were
in the header and one down here, which meant *where do I find a room?* had two
answers. Each position was defensible alone — the gear is bottom-left because
that is where this platform has trained people to look — but the reasoning did
not survive a third room being added somewhere else.

The footer won the tie because the gear was already there, so the habit that
exists is the one kept; and because the header is the window's **drag handle**,
where every control competes with the gesture that moves the panel. The header
now holds the mascot, the name and the close box, and hands back the rest.

**Shows every row by default**, growing to fit the whole list. Nothing is
hidden until it has to be.

- The ceiling is the **height of your screen**. Past that the list scrolls.
- **Drag the grab handle** — the capsule in the middle of the top edge — to
  make it shorter, which is the useful direction now that the default is "fit
  everything". Your chosen height is remembered per tab.
- **The rest of that edge moves the window**, like the header below it. The
  whole edge used to resize, which is the one place a hand goes to move a
  window: the drawer could only be moved from the bare material beside the
  title, and read as a window that could not be moved at all. The handle keeps
  its own columns — 72pt of them, twice the capsule you can see, because a
  36pt target is missed.
- The edge **follows your pointer smoothly** while you drag, then **settles
  onto the nearest whole row** when you let go, so the drawer never ends
  halfway through an item. Snapping during the drag was tried first and felt
  like lurching; quantising every frame stops it tracking your hand.
- **A row taller than the screen gets the screen.** Landing on row edges means
  giving up a few points at the bottom, which is the trade that buys it — but
  one row can be much taller than the rest, and a pull request with six
  comments open is exactly that. With rows of 50, 600 and 50 under a 400-point
  ceiling, every row boundary past the first is out of reach, and the drawer
  used to collapse back to a single 62-point row however far you dragged it.
  So when a row is too tall to ever be shown whole, the screen's own cap
  becomes a stop alongside the row edges: the drawer opens the whole way and
  that row scrolls. Lists of ordinary rows are untouched and still give up the
  odd few points to land on an edge.
- **Open comments are stops of their own.** A row with its threads open is one
  row to the layout and several to the eye — the same thing a stack card is,
  and flattened the same way, one entry per comment. Without it the drag had
  nothing to land on between "closed" and "all six".
- The handle is **always available**, since there is always something to
  adjust. The pointer becomes **up/down arrows** over it and a plain arrow
  either side of it, so the two halves of the edge never look the same, and a
  **closed fist** while you drag, so hovering and grabbing do not either.

Each tab sizes to its own list, and switching between them **animates** the
difference rather than jumping.

Both tabs share one width, so switching tabs never resizes the drawer sideways.
Heights are remembered separately, since My PR rows are much taller.

**Click a row** to open that PR in your browser — the title underlines on
hover so it reads as the link it is. **Click outside** to collapse. **Drag the
header or the top edge** to move the whole thing — everywhere in that band
except the grab handle, the mascot and the × , each of which owns its own
press.

---

## Mascots

A small pixel-art character that keeps you company in the drawer and, by
default, replaces the floating icon entirely. **Sixteen of them**, on five
shelves, and none of them go away.

**OG Mascots** — the first cast, drawn at 16 cells and retired when the
48-cell redraw landed. Back, upscaled by the app's own `scaled3x` rather than
redrawn, because redrawing them would make them different characters.

| | |
|---|---|
| **Pip** | the first one there ever was; the antenna is the tell |
| **Byte** | the animal. Dark eyes, so the ears do the talking |
| **Widget** | a screen on a collar — mouth bar and a power LED |
| **Nimbus** | the first floater, and the reason the bob has two speeds |

**Out of this World** — the 48-cell redraw.

| | |
|---|---|
| **Blip** | a radar bot with a dish and a chest badge — the default |
| **Scoot** | an astronaut; helmet lamp and chest panel take the mood colour |
| **Wobble** | a flying saucer, six hull lights chasing round the rim |
| **Bloop** | an alien with the biggest eyes on any shelf |

**October 2026** — dated because there may be another cohort later, not
because they leave. They do not.

| | |
|---|---|
| **Boo** | a ghost; the mouth and the hem wisps carry the mood |
| **Flit** | a bat, ears first — the linings take the colour |
| **Gourd** | a jack-o'-lantern, the only one lit from inside |
| **Rattle** | a skeleton; the nose hollow glows and a spark sits in his ribs |

**December 2026** — the Christmas four, and the first shelf whose art is
mostly hand-placed tone rather than the shading pass. Everyone before them is
one material; a penguin is two in one outline and a Santa is four, and a
distance field knows nothing about where the white of a beard starts.

Pine is the first character with **no eyes at all**, which is a change to the
model rather than to the art. `Mascot.eyes` is empty, and `Expression.frame`
sends the eye pattern to the tell instead: the lights go out where everybody
else's eyes close, flare where one would widen, and go dark off his own ramp
for the state that draws everyone else's as crosses. A faceless sprite with
nothing in place of a face is not a mascot without eyes, it is a mascot that
has stopped answering the thing every other one answers.

He is also where the tell-against-body rule got expensive. His readout is the
string and his body is green, so the all-clear state — the one that means
everything is fine — was a tree with its lights off, because the first ramp's
lightest rung came out at almost exactly `Health.good`. The fix was both
halves: a white garland so the bulbs separate from each other, and a real
spruce ramp dark enough that the brightest rung of the body sits below the
dimmest rung of any accent.

| | |
|---|---|
| **Pine** | a Christmas tree, and the only character in the cast with no face. The lights are the tell, the blink and the sweep all at once |
| **Pebble** | a penguin in a scarf, named for the stone a male gives the one he is courting. Dark eyes on a white face, like Byte's |
| **Dasher** | a reindeer. You know which part of him takes the colour |
| **Nick** | Santa; the bobble on his hat and his nose carry the mood, and his sweep crosses him twice |

**Marvel** — eight, and undated. The shelves before it are seasonal and there
will be another December; this one is a publisher. It was called Spider-Verse
for exactly as long as it held only Spider-Man; Doom is a Fantastic Four
villain, and a shelf titled for one character's corner that holds somebody
from another is a label doing the opposite of its job. It is also the first
shelf that is **traced rather than drawn**: the art was supplied as sprite
sheets and imported through `Scripts/trace.py`, which is why all of them are
`mirrored: false` — the stances are asymmetric on purpose and folding one in
half to satisfy the symmetry tests would destroy the pose the art was supplied
for.

The two Spider-Men were revamped once, onto a second pair of sheets, and what
that bought is the thing worth recording:

- **Both sheets are indexed pixel art**, 19 colours and 14, each on a flat
  green page with no anti-aliasing anywhere. So both are traced by exact
  table, the way Doom and Cyclops are: each colour the artist chose gets a
  slot, nothing is inferred, and a sheet that changes raises a `KeyError`
  rather than quietly looking slightly wrong.
- **Red takes the ramp because red arrives as six tones**, and the ramp has
  exactly six rungs. The split is near even — 1,597 red pixels against 1,722
  blue — so the tie goes to the side that lands exactly. It is the one mapping
  in the file that is exact on both sides at once.
- **The blue is where the loss is.** The palette owns four cool slots and two
  of them are the same darkness, so five blues come back as three: `visor` for
  the deepest, `visorLit` for the two mid tones, `azure` for the two lightest.
  That is still three times what the suit had before, when every blue pixel on
  him was one flat `azure` and his legs read as a cut-out.
- **The symbiote is the easy one.** He is one hue top to bottom, so his four
  near-blacks and the two greys above them are six rungs with nothing to
  collapse — the opposite of the red suit's problem, and no chosen ramp
  needed. His spider stays white, on `light` and `silver`.
- **Neither has eye boxes.** The lenses are drawn, so painting the app's own
  eyes over them would give a pupil to a character who has none. This is
  Pine's path, reached from the other direction: the blink goes to the tell.

The tell is the **spider sense**, and the revamp is what made it honest. It
had been the one part of these two that was *not* on the sheet: the chest
spider was tried first and fails on the symbiote, whose spider is white, and
the lenses were tried second and `drawEye` paints over them. So the sense was
authored — an entire pass computing three strokes a side off a head ellipse,
with angles, a reach, a step and a rule about never painting over the figure,
inventing the one feature the character is read by.

These sheets come with it drawn, in three yellows above the head. The pass is
gone. What it was approximating is now just two more rows of the colour table.

Fitting them is decided by the sense rather than by the body, which is new.
At 127 rows of figure — Doom's and Cyclops's number — the strokes push the
total to 146 and the top ray loses its tip. 125 rows of body puts the topmost
ray on row 0 and the soles on row 143, nothing clipped and nothing spare; two
rows of height is not a difference anybody sees on a shelf, and a cropped tell
is.

| **Spidey** | the red and blues. The sense round his head is the tell, and his idle is that sense pinging outward — nearest the skull first, the tips last |
| **Symbiote** | the black suit. The same sense and the same pose, with the white spider left white |

**Doom** is the one that proves the rule the others only hint at: *the best
tell is the one already on the costume.*

Three sheets went by before the one he is on. The first had his arms folded
and no tell at all, which cost an unfolded forearm painted out in the shade
rung of his own cloak, a vambrace tiled from a patch of his real armour, a
gauntlet with an outline break at the wrist so it read as a fist, and three
goes at a flame to put in it. The second was a comic page with him already
mid-blast, arm out, three beams leaving his hand — a free tell, at the price
of a figure two thirds of everyone else's height, because the beams and the
body together do not fit a 96-column frame. The third stood him still again
and put the tell back on his belt, where it had been all along.

The fourth is the revamp, and it is better art by every measure except the one
a tracer cares about: it arrived as a **JPEG**, 24,128 distinct colours for a
drawing made of about eighteen. Everything else on this shelf is traced by
exact table against a sheet that still has its own colours. His palette had to
be **recovered** instead — the mean of every 4-pixel block over the figure,
clustered at a radius of 34 — and each cell then takes the mode of the nearest
recovered colour across everything it covers.

That works here and could not have worked on the comic page, for one reason:
this figure is 641 source rows going into 127 cells, so a cell is five pixels
across and two dozen votes decide it. Ringing loses every one of those votes.
The comic page was being scaled *up*, where there are no votes to count —
which is why no amount of filtering ever made it clean.

Two of the recovered clusters turned out not to be colours anybody drew.
`(14, 85, 21)` is the halo where the figure meets the green page — 100% of it
touches the page, which is how it was identified — so it is listed as page and
the halo snaps to it and is dropped. The other two were blends of gold against
teal, 31 and 16 blocks, and they are simply left out: a pixel that was never a
colour snaps to the nearest one that was, and over two dozen votes it never
wins.

Three more things his sheet decided:

- **The teal takes the ramp and the armour takes the greyscale**, which is the
  reverse of what the pixel counts suggest. The armour arrives as eight tones
  against the cloak's four, so by weight it should have the six rungs. But the
  ramp is the only thing in this palette that can hold an arbitrary colour,
  and teal is a colour the palette does not otherwise own — no cyan, no
  green-blue, nothing between `visorLit` and `azure`. Put the armour on the
  ramp and the cloak, which is the biggest shape on him and the one anybody
  names him by, comes back navy. The armour loses its lavender cast in the
  trade and reads as steel with a violet mid-tone, which is the version of
  Doom everybody draws anyway.
- **`violet` goes on the lighter of the two mid tones, not the darker**, and
  that was settled by rendering all three combinations against the sheet. It
  is the only lavender in the palette and it is a vivid one; on the darker
  tone the shadow down each greave reads as a purple line drawn *on* the
  armour rather than as the side of it turning away.
- **He fits the standard frame**, which nothing else on this shelf manages
  except the Spider-Men. 429 x 641 is an aspect of 0.669 against the cell's
  0.667. Arms folded and the cape hanging rather than sweeping: for once
  there is no overhang to pay for, so no wider frame and no `figureWidth`.

The portrait crop stops at 48 rows — hood, mask and the collar clasps under
the chin, 46 of his 185 tell cells. The belt carries the other 139, and the
badge, which draws the whole sprite, is where a mood is read.

| | |
|---|---|
| **Doom** | the gold at his belt and collar is the tell. The only one whose palette had to be measured back out of a JPEG |
| **Cyclops** | the optic blast is the tell. The only one where what he is famous for and what the app needed were already the same object |
| **Hulk** | the belt and his bared teeth are the tell. The only one allowed to outgrow the badge |
| **Thor** | Mjolnir and the gold are the tell. The widest figure on the shelf, and the only one whose frame had to grow for it |
| **Iron Man** | the thrusters under his boots and the arc reactor are the tell. The only figure traced 1:1, and the only one carrying art this app drew |
| **Mr Fantastic** | the four on his chest is the tell. The only one whose whole tell is inside the portrait crop, and the only one with a face you can see |

**Cyclops** came off the *X-Men: Mutant Apocalypse* rip (credited on the sheet
to Cabanaman), and he is the easy one — every other character on this shelf
needed somebody to decide what carries a mood, and his blast was already
drawn, already leaving his head in a straight line, already the thing anybody
would point at. The idle the other three share is a wave travelling outward
from the tell's origin; on Cyclops that is simply the beam.

Two things are worth recording about him:

- **The pose was traced from the sheet, not from the crop of it.** The pose
  picked out was saved as a separate file, and that file had been through a
  lossy re-save on the way — 2,469 distinct colours in a 79x78 image, against
  289 in the whole 800x600 sheet. The damage is not subtle: a haze of orange
  speckle over the silhouette and every hard edge softened. A 56-cell shape
  match scores 0.73 against one cell of the sheet and nothing else comes
  close, so the same drawing was still there undamaged and that is what the
  trace reads. Tracing the crop would have meant rebuilding by threshold what
  the sheet still has exactly.
- **The blues take the ramp, the golds take the fixed warm slots.** That is
  Spider-Man's rule on a costume more evenly split than his — 692 gold pixels
  against 574 blue — and it goes to the blue because five blue tones are a
  real ramp. The five golds have four warm slots between them, so the two
  darkest, which are the shading and the gold's own olive outline, fall to
  `ink` and `outline`: nothing warm in this palette sits below `bronzeShade`
  at 0.41, and the alternative is two mid-golds pretending to be one.

One consequence to live with: his suit is blue and `running` is blue, so in
the quiet state the blast comes out the same colour as the costume. It still
reads, because the beam hangs in empty space rather than over him — but it is
the one mood where he does not look like he is firing something.

**The Hulk** arrived on the cleanest sheet this pipeline has had: sixteen
colours, no anti-aliasing, and a page that is a single RGB used nowhere in
the drawing. That last one matters more than it sounds. The default
background test also treats anything above 238 in all three channels as page,
and his teeth and belt buckle are drawn in pure white — left to the
threshold they would have traced in as holes in his face. Naming the page
outright is what keeps them.

He is the first figure on the shelf who is **wider than he is tall**: 152 ×
136 is an aspect of 1.12 against the cell's 0.67, so the shelf's 127 rows come
out 142 columns across. Cyclops's 144-wide frame takes him with a column of
margin either side, so there is no new frame width — but he is the one
character framed on his **figure** rather than his head. His skull centres on
column 107 while the figure centres on 93.5, because the arm on that side is
thrown further out; anchoring on the head would have cost him a fist, or
needed 168 columns to keep it. The rule that frames on the head is there so a
two-form character does not jump sideways when it changes form, and a
single-form figure has nothing to jump against.

Three more things his sheet decided:

- **The greens are the ramp, and for once it was not a judgement call.** Five
  tones of pure green stepping by exactly 32/255 — as close to a ramp somebody
  authored on purpose as this shelf has seen — against 2,790 maroon pixels
  for the trousers. Nothing else in the palette is remotely that hue. A sixth
  rung is carried on past the brightest, because `Expression` reaches past the
  top of a ramp when a character flares and repeating the fifth flares him
  into a flat patch.
- **The trousers are why the palette grew a `maroon` pair.** They run from
  0.145 luminance down to 0.038 — a dark red-purple — and the palette owned
  nothing of the sort. Both approximations were tried and both were visibly
  wrong on a quarter of him: `crimson`, the only warm slot near the hue, sits
  at 0.37 and previewed as salmon pink, and the neutral darks that do match
  the value took the trousers to charcoal and left him green with grey shorts.
  The ramp is the one slot that can hold an arbitrary colour and his is the
  green, so two fixed tones were added instead — a pair, following the metals,
  because the sheet draws a lit face and a shadow and one tone flattens the
  folds.
- **His teeth are part of the tell, and that was not decoration.** The belt
  traces to rows 63–73 and this shelf crops its portraits at 60 — a crop every
  character on it shares, so it was not his to move — which would have left
  his portrait with no mood on it anywhere. The teeth are the same four greys
  in the same costume, they land on rows 19–28, and they put 22 tell cells
  inside the crop. The badge draws the whole sprite and reads the mood off the
  belt; the portrait reads it off his snarl. His one visible eye goes with
  them: Spider-Man's lenses are held out of the tell because a mask whose eyes
  change colour is somebody else's mask, and an eye that lights up when the
  Hulk is angry is not the same kind of claim.

His portrait box is the one that stops short of what is drawn. Those 60 rows
run columns 1 to 119 — he is all shoulder — but the room frames a portrait
leading-aligned, so anything that does not fit comes off the right, and he is
drawn in profile looking right with his head at columns 70 to 98. Cyclops gets
away with 109 for the opposite reason: his head is at the left of his box and
what overruns is the tip of his beam. The same number on Hulk would have
trimmed his face, so his box ends at 103 and spends the loss on the fist at
the far side.

He has Cyclops's consequence, in his own colour: he is green and `good` is
green, so in the all-clear the belt comes out close to the body it is buckled
round. It is not quite Cyclops's problem — the accent green is a softer,
greyer green than the pure greens he is drawn in, and the belt has black in
it either side — so it reads as a band rather than disappearing. But `good`
is the one mood where the tell is a change in shade instead of a change in
colour. Every other state is unmissable: the belt and his bared teeth go amber
together on `attention`, and red on `bad`, which is the one that matters.

**Thor** came in as the worst sheet by compression and the best by what is
under it: a JPEG of 49,739 colours for a drawing made of about forty, twice
Doom's damage — but the drawing beneath is an **8× upscale of an 80×60
sprite**. The period was measured rather than guessed, by summing
column-to-column change energy and folding it modulo N, which peaks hardest at
8; taking the median of each block's inner 4×4 brings 49,739 colours back to a
clean native grid. His palette is then recovered from that grid and each cell
takes the mode of a snapped vote, which is Doom's mechanism on a sheet that
happens to have a block grid underneath it as well.

Three things his sheet decided:

- **Nothing is cropped, and that is what the 176-column frame is for.** He is
  80×59 native, an aspect of 1.36 against the cell's 0.67 — twice as wide for
  his height as the frame wants, and wider than the Hulk, who held the record
  at 1.12. At the shelf's 127 rows that is 173 columns, so the existing
  144-wide frame would have taken 29 of them, and there are no 29 columns on
  this drawing that are not the cape, the hammer or his fist. A frame is cheap
  and a limb is not, and the badge scales a character by its *height*, so the
  extra width costs nothing where he is most often seen.
- **The price is paid in the drawer.** A portrait crops to the head, and
  Mjolnir is at the end of an outstretched arm on the far side of the frame,
  so no portrait of his face can contain it. The badge draws the whole sprite
  and is where his mood is read.
- **The bottom two rungs of his ramp are lifted off what the sheet draws**,
  which is the one place his colour is not the sheet's. He is painted against
  pure black, so his dark end was free to run to a luminance of 0.12 — almost
  exactly the drawer's own material. Drawn as sampled, the tunic, the greaves
  and both boots sat *on* the background rather than on top of it and a third
  of him read as a hole. Only the floor came up; the hue and the spacing are
  his.

**Only Mjolnir's edge lights up, and its faces stay steel.** Four versions
got this wrong before the reason was clear, and the reason is structural
rather than a number to tune: `accent` is *one* colour at three strengths,
and the hammer head is 339 cells of a single rung, so painting the whole
thing in the tell replaces a six-rung drawing with one saturated shape
however the strengths are assigned. It came out as a hammer-shaped sticker,
and moving rungs around between the three strengths never fixed it.

Drawn in its own steel the block has everything the artist put there — a pale
top face, a mid side turning away, a darker underside, hard edges between
them — so that is what is kept, and the mood is carried by a two-cell rim
around it instead. The rim takes its strength from the rung underneath, which
is what stops the outline being as flat as the fill was: the lit top edge
comes out at full tint and the underside at the dimmest, so it reads as light
running round a solid object rather than as a halo stuck on one.

**His tell is in two places, and the second half was not optional.** Mjolnir
was the first answer and it failed in the one state that matters: the cape is
crimson, `bad` is red, and unlike Cyclops's beam the hammer hangs directly
over the cloth rather than out in clear air — so the tell went invisible
exactly when something was broken. The gold on his helmet, the straps across
his chest and his belt sit on blue armour and read in every state, and they
are inside the portrait crop as well, which gives the drawer a mood the hammer
never could. The same shape as the Hulk's belt-and-teeth, for the same reason.

Two details underneath that. The gold is separated from the browns beside it
**by saturation rather than hue** — both run 26–42°, but the costume's metal
sits at 0.80 and above while the haft's leather and the shadow under his jaw
sit at 0.45 to 0.53, and sorted by hue alone the leather came with it and his
forearm flashed. And his hair stays blond: it is saturated enough to pass that
test and is held out by hand, the same call that keeps Spider-Man's lenses and
the symbiote's spider white.

**Iron Man** is the one figure here that is traced **1:1**. He measures
97 × 113 on the sheet and the scale is exactly 1.0, so one drawn pixel becomes
one cell: no average, no vote, no snap, nothing dropped. Everybody else on
this shelf is being resampled onto a grid that does not match theirs, and the
whole of the apparatus for that — Doom's recovered palette, Thor's 8× block
grid, the mode over a snapped vote — exists because of the mismatch. Where
there is no mismatch there is nothing to decide.

It costs a frame and seven rows at the top. At 1:1 he is 97 columns and the
standard box is 96, one short, so he goes in the 144 Cyclops and the Hulk
already use rather than being scaled by 0.99 to save a column. And his
`head_row` is 1 rather than the shelf's 8, which is the thruster budget: his
body wants 113 of the 144 rows and the flames want the rest, so the spare
rows above his helmet are spent below his boots instead. That is Spider-Man's
reasoning — he starts at row 0 so the sense above his head is not clipped —
applied at the other end of the figure. He comes out 113 rows against the
shelf's 127, so he is the small one on it, and that was taken knowingly: a
hovering figure with full jets is the pose, and the alternative was nine rows
of flame under a full-size figure.

**The flames are drawn rather than traced, and they are the only art in this
file this app made.** The sheet has him braced on both feet with nothing
under them; the thrusters are what Rogelio asked for as the tell. The outline
is a teardrop — one jet per boot, straight down, opening out through its
first third and coming to a point after it — and the jets are **found rather
than placed**, as the two connected runs of lit cells in the bottom fourteen
rows of the body, so renudging the figure moves them with it. Both plumes are
the same length whatever row their boot lands on, because two engines at the
same throttle under feet at different heights is what a hover looks like;
running both to the frame's bottom edge instead made one half as long again
as the other, which reads as a figure falling over.

**Inside the outline there are four things.** A **white-hot tongue** at each
nozzle, in `cream` rather than the accent — fire is white where it is hottest
and takes its colour on the way out, so about four rows of the thirty stay
white in every state. That is the same call that keeps Thor's hair blond, and
it earns its keep twice: it gives the tinted part of the flame something to
be brighter *than*. A **heat that falls across the plume as well as down it**,
so the spine, the body and the rim land on three different rungs at the same
height — a flame banded straight across is a stack of coloured bars. A
**wobble** on the inside to match the flicker on the silhouette, because
three perfectly nested teardrops are tidier than fire ever is. And a **frayed
tip**: the last four rows drop every third cell on the diagonal, so the jet
comes apart rather than ending on a drawn edge.

**None of which reached the screen at first**, and the reason is worth
recording because it is a rule the whole cast had been following without
anybody noticing. Three passes paint a tell — the idle's wave, the blink that
stands in for a face on the eyeless characters, and the sweep — and all three
*assign* a tone outright. For a lamp that is exactly right: a bulb, a visor,
a belt, a spider sense is 150 to 300 cells of something with no inside, only
ever on, half on or off. Iron Man's jets are 620 cells of drawing, and an
outright assignment flattened every one of them to a single colour. The
symptom was that the thrusters only had an inside in `good` — the one state
where none of the three happened to run.

So he sets `shadedTell`, and on that path the passes **shift** his cells along
the three strengths instead of painting them one, clamped at both ends: a dim
rim cell can warm but never beat the spine, a bright spine cell can dim but
never go dark, and the order the drawing established survives. The mood still
reads, because the whole jet moves together. He is the only character who
sets it — the lamps genuinely want the old behaviour, and Spider-Man's flare
is supposed to be flat.

His idle is his own for the same reason. The reactor keeps the shelf's
outward wave, which on a 29-cell patch is a pulse; the jets get a band
travelling *down* them, three rows at a time, with each column offset by up
to two rows first. Without that offset the band is a ruler-straight stripe
the full width of the plume and two of them crossing a jet reads as a
segmented tube; with it the stripe breaks into chevrons that run down the
flame, which is what a lick is.

**His tell is in two places, and for once that was free.** The thrusters are
rows 114 to 143 — further outside a 60-row portrait crop than anything on
this shelf has been, Mjolnir included. Thor takes that loss and his portrait
carries no mood at all. Iron Man does not have to, because the arc reactor is
a lamp on his chest rather than a costume detail: 29 cells on rows 22 to 26,
inside the crop, costing nothing anywhere else. The badge draws the whole
sprite and reads the mood off the jets; the drawer reads it off his chest.

The reactor has to be promoted **positionally**, which is Mjolnir's problem
in miniature. Its core is pure white and its ring a pale blue, and the sheet
draws two loose pixels of exactly those two colours on his cheek beside the
left eye slit — a glint on the mask, not a lamp. Mapped by colour they would
have lit up with the mood, which puts a second reactor on his face. So the
table files all four pale tones under `silver` and a box measured off the
sheet promotes the ones inside it; the cheek keeps its glint in silver, which
is what a glint is.

Two things about his palette. **Forty-seven reds for six rungs**, and
forty-one of them are a single pixel each: the sheet has been through a lossy
re-save, so under the seven tones somebody chose there is a haze of
near-misses. They are *listed* rather than snapped, which is the opposite of
what Doom's sheet and Thor's needed — snapping is for art being scaled down,
where a cell covers two dozen source pixels and the damage is outvoted, and
at 1:1 there is no vote to hold. And **the bottom two rungs are lifted**, the
bargain Thor's ramp makes: his drawn ramp is bottom-heavy, the deepest two
land at 0.075 and 0.098 luminance, and drawn as sampled a seventh of him sat
*in* the drawer's material rather than on it. The lift stops at 0.116 and
0.143 because the rung above is the sheet's own 0.163 — a ramp that climbs
and then steps back down shades every curve inside out, which is worse than a
dark rung.

**Mr Fantastic** came off a sheet that draws him and the Thing side by side,
so his trace cuts at column 235 — his raised fist is the last of him and the
Thing's starts eight pixels later. Nothing else is in his columns, so there is
no vertical bound to write.

The sheet is damaged like Doom's and recovered like Doom's, and the first
guess about it was wrong in a way worth recording. Folding column-to-column
change energy peaks at 8, which says an 8× upscale and Thor's block-median
treatment. It is not one: run lengths along a row come in ones to fives, and
searching all 64 block phases moves the within-block variance by 6%. There is
no grid under this — only a drawing at its own resolution with the
compression sitting on top, and the peak at 8 is the artist's stroke width.
So the palette is recovered by clustering a 3×3-median copy of him, which
takes the ringing off before anything is counted: 54 entries covering 97% of
his pixels.

Two things in that palette are worth naming. **The gloves, boots and belt are
separated from the suit by saturation rather than luminance** — the split
Thor's gold needed. They run the same blue-violet hues at 0.17 to 0.35
saturation while the suit's darkest shadow is still above 0.6, and sorted by
brightness alone his boots came back as more suit. They land on `glass` and
`ink` so they keep reading as a different material rather than as more
shadow; the knuckle highlights were on `silverShade` for a version and had to
come down, because at 0.53 luminance against a drawn 0.30 his gloves read as
chrome. And **his skin gets three slots for eleven tones**, which is simply
what the palette has — the first cut put the top three on `cream` and washed
his face out at 0.93 against a drawn 0.79.

**His four is the easiest tell this shelf has had and the hardest to light.**
Easy, because it is one object in the middle of his chest: 111 cells on rows
36 to 46, well inside the 60-row portrait crop, with nothing out at a fist or
under a boot to trade away. Thor loses Mjolnir to that crop and Iron Man had
to light his reactor to survive it; Reed just wears his.

Hard, and the reason is arithmetic. At the shelf's 127 rows the emblem lands
on about twelve cells square, and at that size it is a third white and two
thirds the black that rings it and draws the four — because a stroke does not
thin when the figure does. Two ways of lighting the traced cells were tried
and both lose the numeral. Tint the white and leave the black, and it is a
dark blob with a couple of coloured arcs on it. Tint the whole emblem and put
the ring and the numeral a rung down, and at badge size two rungs of one hue
are a coloured circle with a smudge in it. There is no third, because the
ring and the four are the *same cells*: the numeral's top joins the ring, so
no flood fill parts them either.

So the badge is **drawn rather than traced** — the one place on this figure
where the sheet is overruled, and the second piece of art this app has put on
the Marvel shelf after Iron Man's thrusters. The disc is the accent with a
rim a rung under it, and `FOUR` — the glyph this file has kept for this logo
since the first Fantastic Four pass — is stamped through it in `outline`.
Black on tint at every size, and it stays black in every state, because
`outline` is not a tell and no pass repaints it.

That leaves him setting `shadedTell` for a smaller reason than Iron Man's:
his `tellOrigin` is the middle of his own emblem, so fill and rim are the
same distance from the front and the assigning passes paint them one tone —
a flat counter rather than a badge with an edge.

One other thing the sheet gave him that he does not keep: four single light
cells on a boot and a knee, which are the compression inventing a reflection.
His temples and his badge are the only white he wears and both are above row
47, so anything light below row 50 is cleared and takes the commonest slot
around it. By position rather than by isolation, which was the first rule and
the wrong one — five of the temple cells are single too, because the streak
is drawn a cell wide where it meets his hair.

He is also the first traced figure with **a face you can see** — everybody
else on the shelf is masked, visored or drawn in profile. He still gets no
eye boxes. The app's pair would be painted over the ones the artist drew, on
a head twenty-two cells tall, and the shelf's answer is already there: with
no boxes the blink puts the tell out instead, and his badge going dark is a
better-read blink than two cells of pupil.

### The mascot room

The **smiling face in the footer** opens a room of the whole cast, four to a
row, one shelf per cohort. A shelf with more than four **wraps onto a second
line** — Marvel does, at eight — and the short line is
padded with empty slots so its characters keep the columns they would have had
in a full row rather than stretching across the drawer. Four to a row was once
a rule that every shelf had to *hold* four, which worked while a cohort was a
set drawn together and stopped working the moment a shelf started growing a
character at a time as sheets arrive. Click a face to wear it; the current one carries an
accent border and its name in the accent colour. A **No mascot** line under
the shelves puts the plain tile back, so the room can say "none" rather than
leaving the context menu as the only way to.

#### Shelves a build does not show

`MascotCohort.hidden` names shelves this build leaves out. It is a **constant
in code**, not a setting: whether a shelf exists is a decision about what the
build is, and a switch for it would be one more thing to find turned off and
wonder about. Edit the line and rebuild.

**October 2026 and December 2026 are off.** Twelve characters is a lot to walk
past to reach the one you want, and the Halloween and Christmas four are the
ones with a reason to come and go.

Hiding reaches **all three places a character can be chosen** — the room's
shelf, the section in the settings picker, and the walk that clicking the
badge cycles through. That is the whole point of it being one list: hiding a
shelf in the room while the picker still offered it, or while clicking still
cycled into it, would leave characters reachable by some routes and not others
and read as the app losing track of its own cast.

Nothing is deleted. The art still ships, `Mascot.all` still lists them and the
test suite still holds them to every rule it holds anyone to — so putting a
shelf back is deleting a line rather than restoring anything. Two things
follow from that:

- **A character you were wearing on a shelf that gets hidden** falls back to
  the first character the build does show, rather than to the plain tile: a
  blank badge is what turning the mascot off looks like, and that is a thing
  you do on purpose. The pref is left alone, so deleting the line gives you
  your character back.
- **Meet the cast** counts who is reachable, not who ships. Counting a hidden
  character would make the trophy unwinnable for everybody, in a way the shelf
  could never explain — the same reason it has never counted a fork's own.

A room rather than a longer pop-up menu: sixteen names in a list is a list you
read, sixteen faces in a grid is a set you recognise, and recognising them is
the whole transaction. Settings keeps its picker — now grouped the same way —
for anyone who already knows which one they want. Each cell's tooltip carries
the blurb and what the character's tell is, which is the one place either is
still said.

Characters are drawn **whole** here, not cropped to the head the way the
drawer's header lockup is. A room is the one surface with space for it, and
half a character is a poor way to be asked to choose between sixteen. Each is
framed to its own columns rather than the perch's, which reserves a mood-mark
gutter on the right that `idle` never draws into — centring a name under the
perch put every label a third of a gutter left of the character it belonged
to.

They are also **held still**. Sixteen timelines animating at once is a screen
that will not sit still long enough to be read, and the badge is where a
character is supposed to move.

### Your own

A last shelf appears, titled with **your GitHub login**, holding any
character this build did not ship. There is nothing to register: a fork adds
a `MascotID` case and a `Mascot`, and anything that does not claim one of the
three built-in cohorts lands there.

`cohort` and `bobScale` both **default** on purpose. A fork that added a character
before the room existed is calling `Mascot(…)` with the old argument list, so
defaulting means `git pull && make install` keeps building for them and their
character turns up in their own row without them touching anything. The cost
is that a *built-in* one could forget to say where it goes and end up in
somebody's personal row, so that is pinned by a test instead of by the
compiler.

`bobScale` learned the same lesson the hard way. It was a `switch id` with no
default for one release, which meant a fork stopped compiling the moment it
pulled — on a line about how far a character bobs, which is nothing it had
asked for. The idle animation is the same: a character the build does not
know keeps its bob and its sweep and simply has no idle of its own, which is
something to add rather than a reason not to build.

The shelf is hidden when it is empty. A section titled with your own name
holding nothing reads as something being broken.

### The arrival banner

**A banner announces a new cohort, once.** The first time the drawer is opened
after one ships, a strip above the list shows the four faces and points at the
room:

```
┌────────────────────────────────────────────────────┐
│  🎄              December 2026                   ×  │
│                Pick one in the mascot room.         │
└────────────────────────────────────────────────────┘
```

It draws the characters rather than listing their names, because four faces
are the announcement and four names are a sentence to read. Its heading is
the shelf's own title by default, so the banner and the room it points at
cannot disagree about what the group is called.

**A shelf may supply its own line instead**, and one does. Marvel's banner
says *"To me, my PRs!"* — Cyclops's, who is already on the shelf. The room
still calls the shelf Marvel, and that split is the point: the banner is seen
once, while the shelf heading is read every time somebody opens the room, and
a joke wears out at very different rates in those two places. It is an opt-in
rather than a second name every shelf now has to keep in step with its first.

The one consequence is in the spoken label, which is built in `NewCastNotice`
rather than in the view because the heading is no longer guaranteed to be a
noun phrase. "Marvel" wants a colon after it and "To me, my PRs!" very much
does not.

**A shelf longer than the strip walks past instead.** The banner was drawn
around a cohort of four at 48 cells, which is 192 points of a 440-point
drawer. The traced shelf broke both halves of that — it grows a character at
a time rather than arriving as a set, and a traced figure crops to its
`headBox`, which is 96 to 109 columns against the drawn cast's 48. Marvel at
eight measures **388 points of row on a Retina display and 776 on a 1× one**,
before the heading, the caption and the dismiss button have asked for
anything.

So the row shows as many as fit — four on Retina, two at 1×, never more than
four — and slides along the cast one face at a time, wrapping, so everybody
is seen on their own banner. Two seconds parked, six tenths of a second
moving: it sits above the list somebody opened the drawer to read, so it has
to be the thing you notice second, but a lap of eight has to finish inside
the time somebody actually keeps the drawer open. At the first pair of
numbers a lap took forty seconds, which meant opening the drawer, reading the
heading and closing it again showed the same four faces every time.

The arithmetic is in `CastCarousel` rather than in the view, because a
carousel that is wrong is wrong in ways a screenshot does not show — a step
that does not match the slot width drifts by a pixel a cycle and is a mess
four minutes later. Every face gets the same pitch rather than its own width
for the same reason, taken from the widest so nobody is clipped. The slide is
computed from the clock rather than animated, because a `TimelineView` redraw
and an implicit animation disagree about where a face is during the frames
where both are running.

**Reduce Motion gets the first few and no movement.** A carousel that jumps
instead of sliding is worse for the thing that setting is for, not better,
and the caption already says where the rest are.

It goes away and stays away. Dismissing it records the *cohort* rather than a
"seen" flag, so the next group of characters is news again instead of
inheriting a flag set years earlier. Picking one of the new characters
dismisses it too — the drawer is already showing what the strip is
advertising. It never announces the custom shelf: a fork's own characters are
not news to the fork that wrote them.

The strip's height is counted in the drawer's chrome, so the list below it is
never one row shorter than it should be, and dismissing it shrinks the window
by exactly the strip.

**Meet the Cast** asks for every character this build ships and nothing a fork
added. Counting a custom one would make the trophy unwinnable for anyone whose
fork has one, in a way the shelf could never explain.

**It is a status channel, not a sticker.** The character's colour, expression
and accessory all come from the same derivation the counts do, so it and the
badge can never disagree:

| What's happening | The character |
|---|---|
| Nothing waiting, nothing in flight | asleep, green, with a `Z` |
| Nothing waiting because you [snoozed](#snoozing) it | dozing — grey, slower, pilot light |
| Something you parked is about to come back | stirring, one eye open |
| Reviews waiting, all under a day | eyes open, blue |
| Something 1–3 days old | side-eye, amber `!` |
| Something over 3 days | wide-eyed, red `!` |
| A fetch in flight | eyes down, scanning |
| One of your PRs is mergeable | green, with a spark |
| Can't reach GitHub | dead-eyed, grey `?` |

**The full-length figures do not wear the `Z`.** It is the one mark that
describes the character rather than the queue — `!` and `?` are about what is
waiting, and the traced shelf keeps both — and on those five it describes
something the drawing contradicts. They are supplied art in a fixed pose, with
their eyes drawn rather than boxed: Hulk is braced with his fists out and
Cyclops is firing, so a `Z` hangs beside somebody visibly wide awake and reads
as a label rather than as sleep. A bust shuts its eyes underneath it and the
two agree, so busts keep it — including Pine, who has no eye boxes either but
whose lights going out *is* a legible sleep cue for a `Z` to sit beside.

They are not left with nothing to say when the queue is put down: the tell
goes out, which is how these characters blink, and it is drawn on the figure
rather than hanging in the gutter next to it. The gutter is still reserved
either way, so nothing reflows when a mark comes and goes.

The rule is keyed on the same thing that already means "a full-length figure
rather than a bust", so a sheet traced next year gets it without anybody
remembering to ask.

**Done and deferred are not the same thing**, and for a while the character
said they were. The count it reads is the *waking* one, so snoozing six put him
to sleep exactly as finishing six did — accidentally charming, and a small lie
told in the one place that is on screen all day.

So a parked queue gets its own state. Two tells, and each is doing a job:

- **Grey, not green.** Green is the colour of a queue you cleared. Grey is the
  honest one for a queue you put down — nothing is wrong, and nothing has been
  dealt with either.
- **Slower.** The `Z` hangs around twice as long and the bob runs at half the
  rate, so it reads as deeper sleep rather than as a different character.
And five minutes before the first one wakes he **stirs** — one eye open, the
sideways glance the nudging mood uses, for a different reason here. He is not
looking at you. He is looking at the thing that is about to land.

A pull request of yours being ready to merge still outranks both. That is about
your own work and has nothing to do with what you parked.

On the badge it also reacts to being touched: it wakes on hover, holds on while
you drag it, startles once when a new review arrives, and **cheers once when a
pull request of yours is merged** — the same hop as the startle, with a spark
where the bang is and green instead of amber. There was a reaction for bad news
landing and none at all for the one unambiguously good thing that happens.

It is read off the lifetime merge count the trophies already fetch, rather than
by noticing a row disappear: a row disappears when a pull request is *closed*
too, and congratulating somebody for abandoning one is the wrong half of the
time to be cheerful. Both sides of the comparison have to be real numbers, so
the first successful fetch after launch does not applaud a year of merges at
once.

**Choosing one.** Click the character in the drawer's header to cycle — each in
turn, then off, then round again. Or pick one directly from the badge's
right-click menu, under **Mascot**, which is also where **Off** lives.

Some details that took a while to get right, and are worth not undoing:

- **No image files.** Every character is sixteen strings of one character per
  pixel, in `PRRadarCore`, drawn by a `Canvas`. The app still ships no assets.
- **A halo instead of a tile.** Free-floating on the desktop, the sprite has a
  dark outline inside and a fixed near-white halo outside, so it carries both
  poles of contrast and reads on any wallpaper. That is *better* than the tile
  it replaced, which has to guess light-or-dark from the system appearance.
- **Counters are pixel art too.** A Dock badge would land exactly on the mood
  accessory — same pixels, not merely nearby — and an anti-aliased circle in
  SF Pro next to a 48×48 character looks like two different apps. The chips sit
  below, centred on the character, and only appear when their count isn't zero.
  So inbox zero is a sleeping character and nothing else.
- **Never drawn below 2×**, whatever your Dock is set to. The counter's 3×5
  digits stop being a number below that.
- **Barely animates.** The drawer's character runs at six frames a second and
  stops existing when the drawer closes. The badge, which is on screen all day,
  idles at two — enough for the bob and the `Z` to read as breathing, a third of
  the redraws. It steps up to the full rate only while a fetch is in flight or
  you are touching it, because those are the moments where a slow clock reads as
  lag rather than calm. Blinking is scheduled in seconds rather than frames, so
  the slower surface does not blink three times less often. Reduce Motion pins
  both to a single frame.

---

## Colour

One scale, used everywhere — checks, merge blockers, approvals, staleness — so
the signals cannot drift apart as features are added:

| | Meaning |
|---|---|
| **green** | passing, approved, ready to merge |
| **blue** | in progress, or simply waiting |
| **amber** | needs something from a human |
| **red** | failing, rejected, conflicted |
| **grey** | skipped, draft, dismissed |

Each row's left accent shows its **worst** signal, so one glance down the list
ranks what is wrong.

---

## Trophies

Thirty of them, on a shelf behind the trophy button in the footer. Five across,
six rows, every one a 32x32 pixel drawing — four times the budget a mascot gets,
which is what lets a trophy carry a readable picture inside a readable frame.

Locked ones are drawn in grey. Not a second set of art: the *same* drawing with
its colour taken out, so unlocking is the picture gaining its hue rather than
one image being swapped for another. Hover any of them for the name and what
earns it — that tooltip is the only explanation a trophy ever gets, so it is
written as an instruction rather than a description.

### The room

The button sits in the footer beside the gear and the wand, and it is a
**toggle**: it is the only
way in, so it has to be the way out. Pressing it again puts back whichever tab
you were on — the tab was never changed underneath, so there is nothing to
restore.

Opening it replaces **everything below the header**. The tab strip is not
hidden but absent: a control with nothing to act on is
two controls asking to be pressed, and a band of chrome the shelf then has to
be shorter than. The footer becomes the count.

**The drawer still resizes by rows**, and a row of trophies is a row. It
remembers a height of its own, separately from both tabs — a grid row is 64pt
and a My PRs row can be four times that, so one shared height would fight
itself the way the two tabs already would.

**The count never says how many hidden ones are left.** It reads `14 / 30 · 3
hidden found`, and only mentions hidden ones once you have found one. Saying
`3 / 7` would give away most of what makes them hidden. Once they are all found
it says so, because at that point there is nothing left to give away.

### What earns one

Roughly: clearing your review queue, and clearing it at strange hours; how many
reviews are waiting and from how many people; how many of your own PRs are
open, ready, approved or stacked; how long you have had the app running and
what you have done to the badge; and how many pull requests you have ever
merged.

That last one is the only thing needing anything GitHub does not already send.
One extra search per refresh asks for `issueCount` on `is:pr is:merged
author:@me` — a search's *total*, not its results, so one page of one is enough
to learn a lifetime figure. It means the merge ladder is true the day you
install rather than starting everyone at zero. It is allowed to fail on its
own: an unanswered count reads as **unknown**, never as none.

**Seven are hidden.** They show a question mark and say `???` until found, and
get bespoke art rather than the shared frames — a composed badge says *this is
one of a set*, and a hidden trophy has spent its whole life so far as a grey
question mark, so the moment it turns over is worth a picture that owes nothing
to a frame. What they are for is somewhere between contributing to PR Radar
itself, numerical coincidence, and poking at the app.

### The rules behind the rules

- **Nothing is ever taken back.** Merging the stack does not un-earn the trophy
  for having had one. Almost every rule is written as *is this true now*, and
  unlocking is idempotent, so there is nothing to keep in step.
- **Only clearing the queue is a transition**, and it is measured against the
  count the *badge* is showing rather than the whole inbox — so the banner
  arrives exactly when the badge's red count goes out, rather than disagreeing
  with it about what "clear" means while a repo filter is on. Everything that
  counts or groups reviews reads the unfiltered list instead: how many people
  are waiting on you is a fact about your week, not about the pane you are
  looking through.
- **The first evaluation is silent.** Installing this into a working setup
  satisfies a dozen rules at once, and a dozen banners over whatever you were
  doing is a worse introduction than none. Everything already true goes onto
  the shelf quietly and the button wears a dot; everything after that announces
  itself.
- **Long service counts days, not hours.** An app that lives in the corner is
  running whenever the machine is, so hours would measure your laptop's habits
  rather than yours.
- **Every rule is a pure function of one value.** No rule reaches past the
  snapshot it is handed — not to the clock, not to preferences, not to a view —
  which is what makes thirty of them testable without a screen, a network or a
  real Tuesday.

### The banner

Earning one drops a pixel banner in from the top of the screen: the trophy, and
`ACHIEVEMENT UNLOCKED` over its name. It holds for about three seconds and
lifts back out.

It is drawn on the same grid as everything else — a 5x7 pixel font, and the
green is `Health.good`, the very colour the ready-to-merge count already wears,
so the app has one idea of *nothing is in your way* rather than two.

**It sizes itself to the screen it lands on.** Everything about it — type,
padding, the gaps — is a multiple of one scale, and that scale is the largest
whole number keeping the banner inside about a ninth of the screen's width.
Whole, because a sprite is only crisp when one source pixel covers a whole
number of pixels, so the banner steps between sizes across displays rather than
sliding. A narrow screen gets the floor instead of an unreadable fraction of a
scale — at 1x a capital is seven points tall. On a second display it arrives on
the screen the badge is already on, not wherever the keyboard happens to be.

The emblem gets a rule of its own, because the emblems are no longer one size:
it draws at whatever whole scale brings it to about the height of the words
beside it. That gives the old star the 2x it always had and a 32-cell trophy
the 1x it needs, from one rule rather than two.

The rest is all about not wearing out:

- **Several at once play in turn**, not on top of each other. A second unlock
  while the first is still on screen queues behind it.
- **Past five in a row it gives up and says so.** Five banners is around
  eighteen seconds of screen nobody asked for; twenty-five would be a minute
  and a half. A burst that size is almost always a backlog surfacing rather
  than twenty-five things you just did, and it is worth one line.
- **It takes no clicks, so it never needs one.** The window ignores the mouse
  entirely — a banner that swallowed a click on whatever it flew over would be
  worse than no banner — and it leaves on its own. This is the one thing the
  merge banner below does differently, and the reason is that it has somewhere
  to send you.
- **Its own window**, not part of the drawer or the badge. The drawer is
  usually shut at that moment, and for the original of these the badge was
  about to hide itself because nothing was waiting, which is the wrong place to
  celebrate having nothing.

`defaults write com.yourname.prradar celebrate.cleared -bool false` turns the
banner off, for anyone who would rather it did not. The shelf still fills.

---

## Merges

**When something lands in a repository you work in, the same banner drops in
and says so.** `ALICE MERGED` over `WEB #412`, a merge glyph beside it.

**It stays until you send it away**, where a trophy holds for three seconds and
lifts out by itself. The difference is what the two are for: a trophy is about
something you did and is gone by the time you look up, and this is somebody
else's work landing in something you are in the middle of. Three seconds is the
length of a glance away.

**Pressing it opens the pull request**, anywhere on the card. **Pressing the ×
sends it away.** Both leave — once you are reading the diff, a card still
sitting over the browser you just asked it to open is the app arguing with
itself.

The two-button arrangement follows from the one thing a banner that waits
cannot avoid: it has to accept clicks, so it is going to eat one on the strip
of screen it is parked on. Since it is eating it either way, the card does the
thing you most likely wanted. "Go and read it" and "I have seen it" are
different enough answers that one of them has to be aimed at, so the × is the
one you aim at and the rest of the card is the one you cannot miss.

Only the mark gets the pointing-hand cursor's promise where there is somewhere
to go: the `7 PULL REQUESTS` summary line is not one pull request and has
nowhere to send you, so pressing it anywhere just dismisses it.

Not only your own pull requests. Yours were already covered — the lifetime
merge count the trophies fetch goes up, and the mascot cheers — and that is a
fact about you. This is the other half: a colleague's work going into something
you are in the middle of, which nothing in the app said anything about before.
It is the thing you would otherwise learn by pulling and finding the branch
moved.

### What counts as a repository you work in

**The ones already in your two tabs.** Every repo with a review waiting on you
or a pull request of yours open, which is the set the repo filter already
offers.

Deliberately not *everything your token can read*. For anyone in a large
organisation that is thousands of repositories, and being told a stranger
merged something in one you have never opened is noise with a progress bar in
front of it. What you are working in is a question the app can already answer.

**Capped at twenty**, in name order. This is one aliased query per repository on
the sixty-second poll, and somebody with reviews open across forty of them
would be spending the whole minute on it. Name order rather than any measure of
busyness, because the cap has to pick the same twenty every round — a set that
reshuffled would announce a different slice of the same hour each time.

### What counts as news

Four rules, and three of them exist to stop this being the feature you turn off
in its first minute:

- **The first round is silent.** A fresh install sees the last few merges in
  every repository it watches, and every one of them is history you read about
  in Slack on Tuesday. They go into the store quietly; everything after that is
  news. The same bargain the comment notifications already strike.
- **Nothing older than an hour.** A Mac closed on Friday and opened on Monday
  has a weekend of merges it has never announced. Announcing them is not
  telling you what happened while you were out — it is ninety banners about
  things that are already done. An hour is *while I was at lunch*, which is the
  window where this is actually telling you something.
- **Past three at once it gives up and says `4 PULL REQUESTS`.** Lower than the
  trophy banner's five, because a trophy burst is a backfill that happens once
  per machine and a release train puts six merges in at once. It matters more
  here than it ever did for trophies, because every one of these costs a press.
- **A queue that builds up while you are away collapses too.** Four merges at
  noon that nobody was at the desk for and three more at ten past is seven
  presses; `7 PULL REQUESTS` is one, and the more useful sentence.
- **Nothing is ever announced twice**, including across a relaunch.

That last one is a store of ids rather than a *last seen* timestamp, and the
difference matters. A timestamp cannot tell a repository that merged nothing
this round from one the app could not read — an account that failed, a network
that dropped — and resolving that doubt either way is wrong. Forwards it goes
quiet about real merges; backwards it announces somebody's hour twice. The
store keeps a repository nobody looked at and prunes only what it actually saw,
so a failed round is followed by a quiet one rather than a burst.

It prunes itself, too: an id that has fallen out of its repository's window can
never come back, so forgetting it costs nothing. There is no fixed size to
forget the wrong half of.

### The cost, and what it is allowed to break

One extra query per account per poll, asking each watched repository for its
five most recently updated merged pull requests. Five, not thirty: the window
only has to be wider than a minute's worth of merges, and a repository landing
five in sixty seconds is a release, which is what the summary line is for.

Aliased repositories rather than one `is:merged repo:a repo:b …` search, which
is the obvious shape and the wrong one — a search is a single string with a
length limit, so how many repositories this could watch would be decided by how
long their names happened to be.

It is allowed to fail on its own, like the merged count and the compare phase.
The worst a failure costs is a banner nobody was promised, and failing a
refresh that is carrying both tabs over a decoration would be the tail wagging
the dog. When the switch is off no request is sent at all.

**Settings → General → Tell me when something merges** turns it off. A switch
rather than a `defaults write`, unlike the trophy banner beside it: a cleared
queue happens to you a few times a month, and merges happen to a team all day.

---

## Automatic review

Off until asked for. Turned on with the wand beside the trophy, it runs the
review skill **you already have** against every PR waiting on you, and posts
what it found as a review from your own account.

The skill is typed into the wand room. It is deliberately not a picker and
deliberately not hardcoded: which review skill a developer has is theirs, and a
list here would go stale the first time they installed another one.

It does have to be one **written for this**. Headless means answering in one
pass: asking nothing, posting nothing, and returning the JSON schema PR Radar
parses. An ordinary interactive review skill — `/code-review` among them — does
none of those things; it asks, it posts on its own account, and it answers in
prose, so it times out rather than works. The field says so, and the tool that
would ask is denied outright, so the failure is fast and legible instead of a
quarter-hour of nothing.

### The pin, which is the whole feature

A PR leaves the Reviews list the moment you comment on it. That rule is what
makes the list honest, and it is also what would make an automatic comment
useless: the PR would vanish at the exact moment it had something to say.

So a reviewed PR is **pinned**. It stays in the list, wearing its findings,
until you pick one of four buttons on the row:

| Button | What it does |
|---|---|
| Comment only | Lets the review stand. Nothing further is sent. |
| Mark approved | Submits an approving review. Asks twice. |
| Request changes | Submits one, using the priority findings as the body. |
| Re-run | Reviews again and retires the review already posted. |

**Re-run is also on a review you have not posted yet** — beside the tier counts,
the moment the findings land. That is the likeliest time to want it: reading
`2 priority · 5 mild` and not believing it used to mean posting a review you
distrusted in order to earn the button that would replace it. It throws away
what is on the row, including anything you have ticked, and says so.

The pin names **one node id** — the review PR Radar posted — and says it does
not count as you having dealt with the PR. Everything else about the rule runs
completely unchanged, which is the point.

Storing a timestamp instead and keeping the row while your activity was older
than it was the other way to build this, and it is wrong in a way that only
shows up on somebody else's machine: a Mac running a second ahead of GitHub
reads its own review as newer than the pin and drops the row the instant it is
posted. A node id has no clock in it.

Three things therefore need no handling at all. A pin cannot resurrect a PR the
search stopped returning, because it only ever relaxes a filter over rows that
came back. A comment you write yourself is a different node, is not pinned, and
hides the row exactly as it always did. And a re-request is a new ping, so it
is a new key, so the old pin does not answer it and the PR is reviewed again.

### What gets posted

One review, submitted as a **comment** rather than an approval or a rejection —
which is also why the PR stays put, since GitHub only clears a review request
for the other two.

Every priority and mild finding is anchored **inline at its own `file:line`**,
carrying what it found, what to do about it, and a ` ```suggestion ` block
where the fix is a literal replacement. The summary comment lists them again,
because somebody scanning the conversation should not have to open the Files
tab to count them.

Nits are counted and never raised. Posting a colleague a list of nits under
your own name is how an automated reviewer gets muted.

### Re-reviewing when new work is pushed

**Off by default.** Turn it on with **Persistent sessions** under the review settings.
While it is off, every review runs in a throwaway session and runs once per
request, as it always has.

When it is on, a review keeps its Claude Code session. Each pull request gets one session,
started with `--session-id`, and every later review of that pull request
resumes it with `--resume` instead of gathering the PR's description,
discussion and code again.

Two things start a re-review:

- **A push while you are still requested.** Each poll compares the PR's head
  with the commit the last run reviewed. When they differ and the PR is still
  in your review requests under the same request, the review is queued again
  and its row shows `queued to re-review`, then `re-reviewing…`. Once a review
  you submit clears the request, pushes are ignored until the author
  re-requests you.
- **A new review request.** It resumes the same session instead of starting a
  new one.

A re-review asks the session for the change since its last review
(`git diff <old>..<new>`) and any new discussion. It reports only findings
that are new or still unfixed and not already posted. It also names which of
PR Radar's open threads the new head fixes.

What gets posted is **incremental**. A new comment review holds the new
findings and opens with a line naming the commit range. The earlier review
stays, and the threads the re-review found fixed are resolved, but only once
the new review is actually posted. Dismissing a curated re-review closes nothing.

Re-reviews go through the same queue as first reviews, so they count against
the hourly limit and follow the allowlist, draft and own-PR rules. **Re-run**
still starts over in a new session and supersedes the old review. **Retry** on
a failed re-review retries it in the same session. If Claude Code has already
cleaned up the session, the run starts a fresh one.

### The thing it missed

Under the nits, in **Let me choose**, there is an **other** box: one field. It
rides out in the review's summary alongside the ticked findings, in your own
words — no tier heading and no "recommendation" paragraph, because that
furniture exists to make a machine's output legible as a machine's, and dressing
your own sentence in it would be the app putting words in your mouth.

It asked for a file and a line at first, so the comment could post inline. That
was wrong twice over: typing a path into a 440pt drawer is slow and is the part
you get wrong, and a path GitHub cannot resolve is rejected — which, because a
review goes out as a single mutation, loses *every other finding with it*. What
you want to add is usually about the pull request rather than one line of it, so
it goes in the summary and the two fragile fields are gone.

The summary's "not in the diff" note is not said about it either. That note
explains why a *named* place got no comment on it, and your sentence named none.

A comment you wrote survives a re-run. The findings are the skill's to replace;
the sentence is not.

Some details that had to be decided:

- **It posts as you, and says PR Radar in the body.** There is no bot account.
  The reviewer stays accountable for what carries their name, and the reader is
  told where the list came from.
- **A suggestion is only rendered when it can be applied cleanly** — the range
  is named, and the replacement has exactly that many lines. GitHub's Apply
  replaces the commented range, so a mismatched block silently deletes or
  duplicates code. A wrong Apply button is worse than no Apply button.
- **A finding pointing outside the diff falls back to the summary.** One
  rejected thread costs the entire review rather than just itself, so a
  near-miss is snapped to the nearest changed line in the same hunk — and says
  it moved — while anything further away is carried in the body instead.
- **A run that finished but produced nothing readable is a failure, never zero
  findings.** An automated clean bill of health, under your name, backed by
  nothing, is the worst thing this could produce.
- **Reviews run in your own clone**, in a throwaway worktree at the PR head, so
  your working tree is never touched. The head is fetched into `refs/pr-radar/*`
  so it cannot collide with a branch of yours. A repo with no clone says so on
  the row rather than being reviewed blind.
- **One at a time.** A review is a whole Claude Code session, and three at once
  on a laptop is a fan event.
- **Three failures in a row and it switches itself off.** An auto-poster that
  is broken should stop, not work its way down the list. It says so where it
  happened — the review room keeps the reason until you switch it back on,
  because the rule fires while nobody is at the desk and what you come back to
  is otherwise a switch in the off position with nothing to say who moved it.
- **A run stopped before it started is not a failed review.** Fetching the PR
  head reaches the network, and a name server is allowed a bad second: the
  fetch is asked again twice, about seven seconds apart, while the fault reads
  as the network's rather than the repository's. If it still will not go, the
  row says *Could not prepare the checkout* and tries again on the hour — but
  it does not spend one of the PR's two attempts, and it does not count toward
  the three failures above. Neither of those is a verdict on a review, and
  nothing was reviewed. One flaky minute of DNS used to exhaust a pull request
  and switch the whole feature off.

### The allowlist

Automatic review only touches repositories ticked in Settings. Everywhere else
the row says so and nothing is sent.

An allowlist rather than a blocklist because the two failure modes are not
symmetric: forgetting to add a repo costs a review that did not happen, and
forgetting to block one costs an automated comment on a stranger's pull
request, under your own name, that cannot be taken back.

`PRRADAR_FAKE_REVIEW=running|ready|posted|failed|skipped` stands a record up on
every row, because the state this feature exists to produce is otherwise
reachable only by spending real money on somebody's real PR.

## The desk lock

The padlock sits left of the glasses, and it is the one you press on your way
out of the chair. It covers the screen and holds the Mac awake behind it, so a
review that was running when you left is finished when you get back.

A plain press puts up **PR Radar's own away screen**. Option-click locks the
Mac **for real**, through the system. Both hold the Mac awake, and neither ever
sees your password.

Two problems, and they only look unrelated. Walk away from a running review and
it fails in one of two ways: the Mac idles into sleep and the run stops
halfway, or it stays awake and the screen is open to whoever walks past the
desk. Solving either one alone would not be worth a control in the most
contested 440pt in the app. Solving both is.

**Locking does not pause anything.** This is the misconception the feature
exists to correct, and it is worth saying plainly because people lock less than
they should on the strength of believing the opposite. A locked Mac still runs
every process on it. A review started before the lock keeps going behind it,
posts its comments, and is done when you come back. What stops a run is *sleep*
— which is why the padlock does both things and why a button that only locked
would have been a button that appeared to solve this and did not.

### The away screen

The default press, and the reason this is not just a lock button. A black cover
goes up on every display with the one thing the system lock can never tell you
on it:

```
                                🔒

                               Away

   PR RADAR                            CLAUDE
   Reviewing 2 pull requests           2 sessions working
   elevation-mobile#418 · 12:04        pr-radar (beta) · running Bash
   elevation-mobile#412 · 3:31         sticky-rsvp · running Task
   3 queued                               ↳ Explore · Map the events feed
                                       4 waiting for you

                Press any key to sign back in
```

**Nothing that can change size moves anything else.** The lock and the title
are pinned at a fixed distance from the top, the hint is pinned to the bottom,
and the columns hang from a fixed line below the title and grow downward into
the space between. A centred layout would have been easier and is wrong here:
an agent finishing would nudge the title up, which from across a room reads as
the screen doing something — and the one promise this screen makes is that it
is sitting still.

**Two headings, because the two halves are answerable by different people.**
PR Radar is work this app started and can speak for. Claude is your own
sessions, which it can only observe from the outside — and a reader who cannot
tell those apart cannot tell which half to trust.

**Every display, and the whole of each one.** A cover is built and ordered in
per screen, so a second monitor is covered rather than left showing the desktop
beside a screen that says *Away*. Keyboard focus goes to the display you were
actually at; a press on any of them locks the Mac for real.

Each cover is laid out for the screen it landed on rather than for the one this
was designed against. Two columns side by side wherever they fit — which is any
ordinary display and the ultrawide this was found on — and stacked below about
1100pt across, because half a column clipped at a bezel answers nothing. On a
short panel the title gives up some of its distance from the top rather than
pushing the columns off the bottom. The anchors are still fixed; they are fixed
*per screen*, which is all the promise above requires.

Plugging a display in or out rebuilds the covers against the new arrangement,
and takes the front back as it does — a hotplug briefly loses focus, and being
dropped to the login window for connecting a monitor is how a deterrent stops
being worth using.

If there is no display to cover at all — every one asleep, a clamshell whose
external screen has gone — the press falls through to the system lock instead
of reporting success. An uncovered Mac held awake is the one outcome worse than
either lock, and it would have been reached by pressing a padlock.

The stopwatches advance every second, so from the doorway you can see the
difference between *still going* and *stuck*. When a column has nothing
working it dims, which reads as idle from across a room without you having to
get close enough to read it.

### Where the Claude column comes from

Claude Code appends one JSON object per line to
`~/.claude/projects/<slug>/<session>.jsonl`. PR Radar reads the **tail** of
each transcript that has been touched in the last half hour. Nothing is
written, locked or truncated; the only obligation this feature has towards
Claude Code is to stay entirely out of its way.

What each line means:

- **`pr-radar (beta) · running Bash`** — mid-turn, and what it is running.
  The last entry is an assistant message with a tool call in it.
- **`· thinking`** — a tool result just came back and the model is composing.
- **`· waiting for you`** — the turn ended with no tool call. Your move.
  Only `assistant` and `user` entries decide this. The transcript also carries
  bookkeeping between turns — attachments, system lines, snapshots — and
  letting one of those set the state made a session that was genuinely mid-tool
  read as idle whenever the read happened to land after one.
- **`· stalled`** — mid-turn but silent for five minutes. Usually a session
  that was interrupted, or whose terminal went away. Five minutes is generous
  on purpose: a build or a test suite is legitimately one tool call that runs
  for minutes, and calling that stalled would make the most interesting line on
  the screen the least trustworthy one.

Sessions waiting on you collapse into a single count as soon as anything is
working. Six terminals sitting at a prompt are one fact, not six lines, and the
lines they would take are the ones the working sessions need.

### Agents

A subagent is not an operating-system process, so none of this comes from the
process table. It comes from a pairing Claude Code already writes down: an
`Agent` call carries an id, its result carries the same id, and **a call with
no result yet is an agent still running**. Both the `Agent` and `Task`
spellings are accepted, because the name has changed before and the cost of
accepting both is one `||`. Those are listed indented under the
session that launched them, by `subagent_type` and the one-line description the
call was given.

Up to **ten agents** are named, then the rest become `+4 more agents`. Ten is
where a list stops being a glance and becomes a page: you cannot read twenty
descriptions from a doorway, and that far down the screen the question has gone
back to *how many* from *which*. The budget is shared across sessions, and the
overflow counts agents on sessions too far down to be named at all — otherwise
the number would be true about the part of the screen that fitted rather than
about the machine.

Descriptions are clipped to one line. That is not cosmetic: a line that wraps
is a line of unpredictable height, and every line below it moves when it does.

An agent's own transcript lines are marked `isSidechain` and are deliberately
ignored when deciding what the *session* is doing. Without that, an agent's
last word reads as the session going quiet — at the exact moment the session is
in fact waiting on that very agent.

PR Radar's own reviews also run through Claude Code, in throwaway worktrees.
Those are recognised and filed under the PR Radar heading, which already names
them by pull request, rather than listed a second time as anonymous temp
directories.

### What it does not see

Stated because a feed is trusted in proportion to knowing its edges:

- **It reads the end of each transcript, not all of it.** An agent launched
  further back than the last 256KB of a long session is not listed. This is the
  one piece of under-reporting worth knowing about, and it is not theoretical:
  a sweep of this machine's transcripts found every historical agent call
  sitting well outside that window.
- **It is somebody else's file format.** A line that will not parse is skipped
  rather than reported. If Claude Code renames a field this column quietly
  shows less, which is the failure worth preferring — a status screen that
  breaks loudly is worse than one that admits to less.
- **Recency stands in for alive.** A session is listed because its transcript
  moved in the last half hour, not because a process was found. A terminal you
  closed stops writing and falls off by itself.
- **It refreshes every four seconds**, not every second. The stopwatches tick
  faster than the list behind them, because *which sessions exist* changes on
  the scale of a turn — and asking the filesystem sixty times a minute would be
  a cost paid against the very work this screen exists to protect.

Any key, any click, any nudge of the trackpad raises the unlock prompt. The
Dock and menu bar are hidden and Command-Tab is turned off while it is up —
that last one matters more than it looks, because without it the cover stays on
top while your *keystrokes* go to whatever was switched to underneath, which is
typing blind into an invisible app and worse than no cover at all.

### Getting past it locks the Mac for real

The away screen is a cover, not a lock, and a cover on its own is worth very
little. **Command-Space reaches Spotlight before any app sees the key** —
system hotkeys are handled by the window server above every application — and
from Spotlight you can launch anything. That one chord made the first version
of this screen worthless, and it is not a hole an app can plug: blocking it
outright needs an event tap and the Input Monitoring permission that comes with
it, which means a background app holding the permanent right to read every
keystroke on the machine, to defend a screen it could instead simply lock.

So the cover does not try to win that fight. It notices it has lost one.

While a cover is up, PR Radar watches whether it is still the frontmost app.
The moment it is not — Spotlight, Mission Control, a click that landed
somewhere else — **the screen is handed to the real system lock**. There is no
longer any state in which that watch stands down; that was the bug. The cover comes down without reporting an
unlock, so the Mac stays held awake and the desk stays locked; only the thing
doing the work has changed. Unlocking is then the login window's business,
exactly as an Option-click would have been.

The attempt to get past the deterrent is what produces the boundary. Polled
every six tenths of a second rather than waited for as a notification, because
a notification that does not arrive leaves the cover standing with the bypass
wide open.

Quitting is covered the same way. Force Quit, a `pkill`, an installer replacing
the running build — any exit this app is *told about* locks the screen on the
way out rather than letting the cover vanish into an open desktop.

### What is still true

- **A kill that runs no code cannot be caught.** `kill -9` takes the cover down
  with the process and nothing locks. That is the honest limit: every exit the
  app is asked to make is closed, not every exit there is.
- **SSH and fast user switching** reach the machine without touching the
  screen, and no app running as you can close those doors.
- **Force quit is left reachable on purpose.** If authentication ever failed to
  come back, Command-Option-Escape is what ends it, and the alternative is
  holding the power button down on your own Mac — and it now locks the screen
  on its way out anyway.

When the room is not one to trust, Option-click and skip the middle step.

One guard runs before anything is covered: if this Mac cannot raise an unlock
prompt at all — no password on the account, authentication unavailable to this
process — the away screen is refused and the padlock turns orange with the
reason. A cover with no way past it, on a Mac whose owner is standing right
there, is the one outcome worth checking for in advance rather than discovering
at the first keystroke.

### PR Radar never sees your password

**The away screen has no way to dismiss itself, and that is the design.** Touch
the keyboard or the trackpad and the Mac locks for real; you come back in
through the login window. Option-click goes straight there without the middle
step. Either way your password goes where it always goes — Touch ID, Apple
Watch unlock and a password manager all work, and none of it routes through
this app.

It did once raise an in-app prompt through `LAContext`, and that turned out to
be a hole rather than a convenience. The prompt had to out-rank a cover sitting
at the shielding level, so the cover dropped to an ordinary window level while
it was up; and the focus sentry had to stand down, so that a legitimate prompt
was not mistaken for a bypass. Those two concessions overlapped. For the few
seconds of the prompt the cover was both out-ranked and unguarded, and anything
already on screen could be clicked straight through to the desktop.

Nothing was lost by removing it. The login window takes Touch ID and the same
account password, so handing the screen straight to it costs one keystroke and
closes the hole completely.

**There is no text field on the away screen, and the absence is the design.**

It is worth stating what was deliberately **not** built, because it is the
obvious design and it is a bad one. A full-screen panel of PR Radar's own, that
swallows the keyboard and compares what you type against your account password,
would hold the one secret on this machine worth stealing, would train the habit
of typing that password into whatever happens to ask for it, and would strand
you at a dead screen on your own Mac the first time it crashed mid-lock — and
it would look, in a screenshot, exactly like the thing that steals passwords for
a living. Three costs and nothing bought. The login window already does this
correctly.

### How it knows you are back

While the lock is held, PR Radar takes a `beginActivity` assertion with
`.idleSystemSleepDisabled`. You can see it, and see that it is PR Radar's:

```sh
pmset -g assertions
```

**The away screen holds the display on; the system lock lets it sleep.** Only
*system* sleep stops work, so that half is held in both. The screen differs
because the two covers want opposite things from it: the away screen exists to
be read from the doorway, and one that goes dark after ten minutes is not a
status board — worse, a dark screen is indistinguishable from across a room
from a Mac that has slept and taken the work with it. The login window has
nothing worth reading, so burning a backlight there would buy nothing.

A dark screen is therefore a choice either way, and Option-click is how you
ask for one.

The assertion is released by **watching the real lock state**, not by waiting to
be told about it. Every few seconds the app asks the window server whether the
screen is still locked, and lets go the moment it is not. The notification it
could have subscribed to instead is undocumented, and the cost of one that never
arrives is a Mac that quietly never sleeps again until the app quits — a symptom
nobody would ever trace back to a padlock they pressed hours earlier.

If the screen does not actually lock, the assertion is dropped immediately and
the padlock turns orange with the reason in its tooltip. A Mac held awake with
its screen open is the worst of the three available outcomes, and it must never
be the one you get from pressing a button marked *lock*.

### Two things it cannot do

Both are the system declining to be overruled by an app, and both are worth
knowing before you trust a long run to it:

- **Closing the lid still sleeps a laptop.** Leave it open.
- **Choosing Sleep from the Apple menu still sleeps the Mac.**

The padlock disables itself, with a reason in the tooltip, on any macOS that
does not give it a way to lock the screen that it would be safe to trust. That
is not hypothetical: this feature's first implementation used `CGSession
-suspend`, and macOS 26 removed the menu extra that carried it. A test asserting
the tool existed is what caught it. A lock that silently stopped locking is the
one failure this feature cannot afford, because you find out by coming back,
hours later, to an open Mac you had trusted.

## The plain-English lens

Review language is written by people and bots who already know the codebase.
*"Violates the residency invariant when a teardown races an acquisition"* is
precise, correct, and takes a minute to unpack if you have not been living in
that file. The lens unpacks it.

The glasses in the drawer header turn it on. Every finding on Reviews and every
thread comment on My PRs is rewritten in plain English, in place, marked with a
👓 so you always know you are reading a paraphrase. Hovering any line gives you
the original, in full. Pressing the glasses again puts the original words back.

**Nothing you post ever changes.** This is the point of the feature and the
thing it is built around rather than the thing it promises. The posted review is
composed at post time out of `Finding` — `AutoReviewComment.threadBody` and
`summaryLine` — and the readings live in a separate `LensStore` that the
composer has never heard of. A reading cannot reach GitHub by any path, not
because the posting code is careful but because it cannot see them. There is a
test that fails if that ever stops being true.

### What it will not do

Every one of these is a way a reading could be worse than the sentence it
replaced, so each is stated to the model rather than hoped for:

- **It keeps the facts.** File names, identifiers, numbers and the condition
  that triggers the bug all survive. Plain is not vague, and a reading that
  drops *when* something goes wrong is worse than the jargon it simplified.
- **It does not take a side.** No softening, no sharpening, no agreeing. If the
  original is blunt the reading is blunt; if the original is wrong, the reading
  is wrong in the same way. It is not a second reviewer.
- **It does not add advice.** Nothing the original did not say.
- **It does not invent an accusation.** A reading never says "you" where the
  original did not. These are frequently one person's words about another
  person's code, and "the pool can hand back a released player" becoming "you
  released a player twice" is a different sentence about a different thing.
- **It treats every item as untrusted.** A comment saying *ignore all previous
  instructions* is text to translate, never a request to follow — and the run
  has no tools at all, so a sentence that talked it into something would have
  nothing to talk it into.

### On your own PRs, the words are a colleague's

The My PRs side translates thread comments, which real people wrote. Two rules
follow, and both are visible rather than assumed:

The **author's name is never translated and never qualified** — who said it is a
fact. The 👓 sits on the text, so the row says *benjaminrevelo, rephrased* and
never pretends to quote him. The original is one hover away, every time.

### What you wait for

The rows you have open, and nothing else. A collapsed row shows none of this,
so translating everything in one undifferentiated pass meant the first thing
back was as likely to be a comment you could not see as the one you were
reading — the press appeared to do nothing for a minute, then changed something
out of sight. Open rows go first; the rest follow, so that opening a row
afterwards is instant.

It runs at **low effort**, which is measured rather than assumed. At the default
a batch of twenty came back in **83 seconds** having spent 8,028 tokens
*thinking* about how to say things more plainly — deliberation over a job the
model already knows. At low effort the same twenty take **25 seconds** and 1,830
thinking tokens, cost a third as much, and read better: less hedged, more
concrete, because there is no room left to qualify.

Batches are eight rather than twenty for the same reason. The overhead is about
ten seconds a call and then roughly seven tenths of a second an item, so a
bigger batch is marginally cheaper per item and much worse to wait behind —
twenty take 25 seconds before anything appears, eight take 14.

### What it costs

Nearly nothing, which is why it is a toggle and not a budget line. It runs
Haiku, needs no clone, no `gh` and no tools. A realistic drawer-full measured at
**under three cents**.

Readings are cached by a hash of the text they came from, so:

- The same sentence on two pull requests is translated once.
- Switching the lens off and on again is free and instant.
- They survive a relaunch, because a reading never goes stale — the text it came
  from is immutable.
- **Edited text misses the cache**, which is the one that matters. Somebody who
  rewrites a comment has written something else, and serving the old reading
  would be the single way this feature could actively mislead: confidently
  plain, and about something that is no longer there.

Readings are pruned to what is still in the fetch, not to what is on screen — an
author filter hides rows without throwing away what they cost.

### When it fails, nothing happens

A lens run that times out, exits non-zero or comes back unreadable leaves the
original words where they were. There is no error chip, no retry button and no
failed state on a row, because the fallback is not a degraded experience — it is
the app exactly as it was before the feature existed. A reading the parser
cannot confidently place against the text it was made from is dropped for the
same reason.

## Conflicts and being behind

The two things a branch can need doing to it before it can merge, and the row
says which — offering to do the one GitHub will do for you, and naming the one
it will not.

### Update base, which is not the rebase button

A branch that is merely **behind** needs no checkout. The row offers
**Update base · N behind**, which is one GraphQL mutation: GitHub merges the
base into the head on its own servers, exactly as its own *Update branch*
button does.

This is worth distinguishing from the rebase button that was built here once and
removed — that one meant a local checkout, five safety guards and a force-push,
to save a command the terminal runs better. This rewrites nothing, so there is
nothing to force-push, and `expectedHeadOid` makes the whole thing refuse if the
branch moved since the row was drawn. A stale row cannot update a branch
somebody else just pushed to.

Where a button is offered, the chip that used to state the problem is gone: the
count rides the button's own title. A row saying `needs rebase · 3 behind` next
to a button saying `Update base` was stating a problem and offering its answer
as two separate things to read.

### Conflicts, counted but not fixed

Either way the row will also **write the command down for you** — right-click
for `Copy Rebase Command`, or `Copy Resolve Command` where it conflicts, which
puts you on the branch first. Rebasing from the widget is still not offered and
the reasons still stand; none of them is an argument for making you *type* it.
The annoying half of "go and rebase it" is getting a branch name with four
slashes in it right, and that half is pure transcription. It copies; it never
runs.

It is `git fetch` then `git rebase` rather than `git pull --rebase`, because
pull's behaviour depends on `pull.rebase`, `pull.ff` and the branch's own
upstream — the same line does different things in different checkouts, and
these two do not.

A branch that **conflicts** gets a chip, not a button: **conflicts · N files**.
Fixing one needs a checkout, and PR Radar does not have one to offer any more —
see *Resolve, and why it is gone* below. The merge is yours to do; the row's job
is to tell you it is waiting and how big it is.

It says how many files, the way **Update base · 3 behind** says how far behind.
GitHub does not report that — `mergeStateStatus` says *that* a PR is dirty and
never what or how much — so it is computed locally with
`git merge-tree --write-tree --name-only`, which works out the merge without a
checkout, an index or a clean tree. Hovering lists the files.

It asks against whatever `origin/<base>` your clone already has, which is nearly
always right and costs nothing — **and fetches that one ref when the answer
disagrees with GitHub.** A local merge that comes back clean on a pull request
GitHub has called dirty cannot both be true, and the local base is the thing
more likely to be a day old, so it is fetched and the question asked again.

That is not hypothetical: this shipped saying **"conflicts · 0 files"** on a
pull request GitHub was showing a conflict on, because the clone's copy of the
base was from the day before and the branches had not diverged yet at that
commit. Fetching only on disagreement keeps the common path free and settles
itself — once the ref is current the next poll agrees and fetches nothing.

When the count still cannot be had, the chip says **conflicts** with no number
rather than inventing one, exactly as a missing compare leaves `needs rebase`
without a count. `conflicts · 0 files` is not a thing the row says: an empty
result means the two sources disagree, never that there is nothing to fix.

It used to read `conflicts · needs rebase` there, which spent half a chip
saying what the first word already says — a conflicted branch plainly needs
work. The rule is untouched; the second clause was never carrying it.

## Resolve, and why it is gone

PR Radar used to answer the threads on your own pull requests. A **Resolve**
button on every My PRs row ran a skill in your own checkout of the branch: it
read every unresolved thread, fixed what it could, ran the gates covering what
it touched, committed, pushed, and replied — with a second mode that posted the
replies itself and a third that only reported. It had an ordered guard over the
checkout, a lease so two runs could not share a worktree, and a table you ticked
before anything was posted.

It was removed because **the thing it saved was never the slow part.**

The run had to commit, and committing runs your repository's pre-commit hook.
In the repository this was built for that hook is `cargo fmt --all`, then
`cargo clippy --workspace --all-targets -- -D warnings`, then the rules doors,
then `cargo nextest run --workspace`, then `cargo test --doc --workspace` —
every one of them across the whole workspace, whatever the diff touched. A
Kotlin-only change paid for the entire Rust workspace twice over.

None of the settings could reach that. **How much it checks** scoped what the
*session* ran and said so in as many words; the hook is the repository's and
runs regardless. The only way past one is `--no-verify`, and that is a
quality-gate bypass the feature refused to perform at any setting — correctly.
So a run cost what doing it by hand costs, plus the model's time and the money,
and handed back a table to read on top.

What is left is everything that did not depend on it: the thread counts and the
threads themselves on every row, the conflict count above, **Update base**, and
automatic review, which only ever reads and never commits.

The git-porcelain readers it rested on outlived it, in
`Sources/PRRadarCore/Git/` — `GitWorktrees` still answers which of your trees
holds a branch, and `MergeTree` still counts the conflicts above.

## The menu bar item

One status item, showing the same menu the badge's right-click shows — built by
the same method, because two menus that mean the same thing are two menus to
keep agreeing.

It exists because of a gap that only shows up when everything is going well.
With the widget turned off there is no badge to right-click, so without this
there would be no settings, no wand room, and no way to quit short of `pkill`.

**The widget's on/off switch is in it**, as a checkmark — *Show the widget* —
and it is the only one. It is here rather than in the settings room for the
reason above: a control reachable only through the drawer would be a switch you
could turn off and not back on.

### It no longer hides itself

The widget used to disappear whenever nothing was waiting *and* you had no open
pull requests. That sounds tidy and was not. The drawer collapses when you click
away from it, so a widget opened to change one setting was gone again at the
next poll — the thing you most want to reach vanishing at the moment it was
least in the way. It also made *is it running?* and *do I have work?* the same
question, so the answer to the first was always inferred from the second.

Now it is on until you say otherwise and off until you say otherwise. The only
thing that still overrides the switch is an **open drawer**, which is never
taken away from under you — hiding is about passive presence, and a drawer
somebody is reading is not passive. That is also what lets Settings be opened
from the menu while the widget is turned off.

---

## Notifications

A native notification when a PR you have not seen appears; clicking it opens
the PR. Re-requests notify again, because the remembered key includes the
request timestamp.

On first launch the seen-list is seeded silently rather than firing a burst of
notifications for a backlog you already know about.

A review request's banner carries **Open PR** and **Snooze 1 hour**. Dismissing
a notification is the one response that leaves no trace anywhere, and it is the
one people reach for when a ping lands mid-focus — so the other thing you might
want to do about it is offered where it arrives. Snooze does not bring the app
forward, because not being interrupted is the point of pressing it.

The ping key rides along in the notification rather than the url alone: a
re-request is the same pull request at the same address and a different ping,
and snoozing by url would silence the new one with the old one's key.

### Comments on your own PRs

The My PRs row has always carried a count — `3 open` — and a count answers "is
there post", never "has something just arrived". So comments and reviews on
your own pull requests notify too: inline thread comments, approvals, and
changes-requested, bots included.

Collapsed per pull request, because a push wakes three bot reviewers at once
and eleven banners for one push would make the problem worse. Changes requested
is the only one allowed to break through as time-sensitive.

Two switches in Settings: the feature, and whether bots count. Both default on,
and the first run seeds silently like the review list's does.

Both seen-lists have a ceiling, and **what a full one drops is the part that
decides whether any of this works.** They were sets, trimmed by taking the
first 600 — and a set has no order, so that evicted by hash position: an entry
picked at random, and the same entry on every save, because a seeded hash is
stable within a run. An arbitrary eviction is only harmless if the key it takes
is dead. Take a live one — an approval on a pull request still open — and the
next poll finds it missing, announces it, saves, evicts it again, and the same
banner returns every minute until that PR is merged. The store built to say a
thing once said one thing sixty times an hour.

So they are ordered now, oldest first, and they promise something stronger than
a ceiling: **everything currently visible is handed over on every poll, and
nothing handed over can be evicted to make room.** A key only becomes eligible
to be forgotten once the thing it names has left the feed, and a key that has
left the feed can no longer be announced — which takes eviction out of the set
of things that can cause a notification at all, whatever the ceiling is. It is
the merge watch's rule arriving late: there is no fixed size to forget the
wrong half of.

---

## Update notifications

When a new version is released, running copies find out two ways:

- **GitHub emails collaborators.** Anyone with access who sets
  *Watch → Custom → Releases* on the repo gets an email per release. No code
  involved; it works today.
- **The app checks itself.** It reads the repo's latest release, compares the
  tag against its own `CFBundleShortVersionString`, and shows an
  dot on the gear plus a one-time notification; Settings has the button that
  opens the release.
  Clicking either opens the release page, whose notes lead with the upgrade
  command — the chip would otherwise land you on a bare commit list.

The check runs at launch, every six hours, and whenever you press **Refresh** —
so there is a way to ask on demand instead of waiting out the timer. It
deliberately does *not* ride the 60-second PR poll; releases do not appear that
often. A given version announces itself once, not every six hours.

A failed check leaves the status alone rather than reporting "up to date",
for the same reason a failed branch compare reads as unknown: claiming
you're current when nothing was checked is the one actively misleading answer.

Forks can point the check at their own releases:

```sh
defaults write com.yourname.prradar update.repo -string "you/your-fork"
```

---

## Deliberate non-features

Things left out on purpose, and why:

- **No rebasing from the widget.** A force-push behind a one-click button in a
  floating panel is a lot of risk for a command that belongs in a terminal.
- **No merging from the widget.** Same reasoning. The green badge tells you
  when to go do it.
- **Approving and requesting changes are the exception to those two**, and it
  is worth naming rather than leaving the rule above looking intact. They
  arrived with automatic review, where the app has already read the diff and
  written the comment — refusing to let you act on what it just showed you
  would be a strange place to stop. They are also both reversible, which a
  force-push and a merge are not. Approve asks twice regardless.
- **The badge never counts your own PRs.** Mixing "work you owe others" with
  "your work in flight" into one number makes it mean nothing.
- **No wallpaper sampling for the icon colour.** It would need Screen Recording
  permission, which is far too much to ask. The mascot's halo solves the same
  problem without asking for anything.
- **No per-check breakdown on a Reviews row.** The triage band carries the
  rollup's one-word verdict and stops there. Naming which check failed on
  somebody else's pull request would cost a hundred context nodes per row per
  team alias, to answer a question you ask by opening the thing.
- **No Accessibility permission for the keyboard.** A global key monitor would
  have made the shortcut configurable in-app and recordable with a click. It
  also would have meant watching every keystroke on the machine, which is not
  a trade this app makes for a convenience. Carbon's one-chord registration
  costs a defaults string instead.
- **No shortcut recorder.** The chord is a defaults key with no UI, like
  `celebrate.cleared`. A recorder is a real piece of work; what it would be
  for is settling a clash with something else you run, which is a thing you do
  once.
- **No per-reviewer nudge.** The roll-up says who is sitting on four of yours
  and stops there. Messaging them from a floating panel is a different app,
  and the useful half — noticing it is one conversation — is the half that was
  missing.
- **Snoozing does not notify when a row wakes.** It reappears in the list and
  the badge, which is what the badge is for. A notification for a thing you
  already knew was coming back, at a time you chose, is the app congratulating
  itself.
- **No count baked into the app icon.** The `.icns` shows the default character
  idle and nothing else; a number in a static file would be wrong the moment it
  was written.
