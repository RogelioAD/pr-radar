import SwiftUI
import PRRadarCore

/// Reports each row's measured height, keyed by a tab-namespaced row id, so the
/// panel can size itself to a whole number of rows instead of guessing.
struct RowHeightsKey: PreferenceKey {
    static var defaultValue: [String: CGFloat] = [:]
    static func reduce(value: inout [String: CGFloat], nextValue: () -> [String: CGFloat]) {
        value.merge(nextValue()) { _, new in new }
    }
}

/// Where inside a row the drawer may stop, keyed the same way heights are.
///
/// Offsets from the row's own top, one per comment or finding on it. A row with
/// nothing open reports none and stays a single stop; an open one becomes as
/// many stops as it has things showing, so a drag can settle on the nearest
/// comment instead of choosing between a collapsed row and all six.
///
/// Separate from `RowHeightsKey` rather than folded into it because the two are
/// measured against different things — a height is the row, a cut is a position
/// inside it — and because every surface reports heights while only two report
/// cuts.
struct RowCutsKey: PreferenceKey {
    static var defaultValue: [String: [CGFloat]] = [:]
    static func reduce(value: inout [String: [CGFloat]],
                       nextValue: () -> [String: [CGFloat]]) {
        // Appended, not replaced: each comment reports its own cut under the
        // row's key, so the row's list is built from several contributions.
        value.merge(nextValue()) { $0 + $1 }
    }
}

/// Frames of the controls the header carries, in the drawer's own coordinate
/// space. The header doubles as the window's drag handle, so the panel needs to
/// know where they are to leave their clicks to SwiftUI.
struct HeaderControlsKey: PreferenceKey {
    static var defaultValue: [CGRect] = []
    static func reduce(value: inout [CGRect], nextValue: () -> [CGRect]) {
        value.append(contentsOf: nextValue())
    }
}

struct DrawerView: View {
    @Environment(\.openURL) private var openURL
    /// Read here rather than inside `MascotView`, which already honours it
    /// for its own timeline: the banner's row moves as a whole, and a row
    /// that slides is motion whether or not the faces in it are animating.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Named so control frames are measured against the drawer's top-left,
    /// which is the frame of reference the zone rules already use.
    static let coordinateSpace = "drawer"

    @ObservedObject var state: AppState
    let onOpen: (ReviewItem) -> Void
    let onOpenMyPR: (MyPullRequest) -> Void
    let onCollapse: () -> Void
    let onRefresh: () -> Void
    let onRowHeights: ([String: CGFloat]) -> Void
    /// Where inside each row the drawer may stop. Reported with the heights
    /// because they are read together and a stale pairing sizes the list to
    /// cuts that belong to a layout it no longer has.
    let onRowCuts: ([String: [CGFloat]]) -> Void
    let onSelectTab: (DrawerTab) -> Void
    /// Opening a findings list resizes the drawer, so it goes through the panel
    /// rather than straight into the state the way the ticks do.
    let onToggleFindings: (String) -> Void
    /// Likewise for a My PRs row's unresolved threads.
    let onToggleThreads: (String) -> Void
    let onToggleRoom: (DrawerRoom) -> Void
    let onResetBadgeSize: () -> Void
    let onBadgeSize: (CGFloat) -> Void
    let onHeaderControls: ([CGRect]) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Top edge is the resize grab strip — see PanelController.zone(at:).
            grabber
            header
            Divider().opacity(0.6)
            if state.showsCastNotice {
                castNotice
                Divider().opacity(0.6)
            }
            // A room replaces everything below the header. Not hidden but
            // *absent*: a tab strip and a filter bar with nothing to act on
            // are two controls asking to be pressed and one band of chrome
            // the room then has to be shorter than.
            switch state.room {
            case .trophies:
                TrophyRoomView(state: state, onRowHeights: onRowHeights)
                Divider().opacity(0.6)
                trophyFooter
            case .mascots:
                MascotRoomView(state: state,
                               onRowHeights: onRowHeights,
                               onPick: { state.mascot = $0 })
                Divider().opacity(0.6)
                mascotFooter
            case .review:
                ReviewRoomView(state: state, onRowHeights: onRowHeights)
                Divider().opacity(0.6)
                reviewFooter
            case .settings:
                SettingsView(state: state,
                             onRowHeights: onRowHeights,
                             onResetBadgeSize: onResetBadgeSize,
                             onBadgeSize: onBadgeSize,
                             onRefresh: onRefresh)
                Divider().opacity(0.6)
                settingsFooter
            case nil:
                TabStripView(state: state, onSelect: onSelectTab)
                Divider().opacity(0.6)
                filterBar
                Divider().opacity(0.6)
                content
                Divider().opacity(0.6)
                footer
            }
        }
        .frame(width: state.drawerWidth)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.white.opacity(0.14), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.32), radius: 18, y: 6)
        .coordinateSpace(name: Self.coordinateSpace)
        .onPreferenceChange(HeaderControlsKey.self, perform: onHeaderControls)
    }

    /// Always shown: with the drawer defaulting to every row, dragging it
    /// *shorter* is the useful direction, so the handle is never inert.
    /// Drawn only where it does something. The strip's height is reserved
    /// either way, because `chromeHeight` counts it and a surface that sizes
    /// itself must still agree with the geometry about where its top is — but
    /// a handle offering a drag that cannot move anything is worse than no
    /// handle at all.
    ///
    /// The tooltip is scoped to the handle's own columns rather than the whole
    /// strip. Either side of it the top edge moves the window, and a band
    /// promising "drag to resize" across all 440pt of an edge that mostly does
    /// something else is the label lying about the control.
    @ViewBuilder
    private var grabber: some View {
        if state.activeSurface.fitsContent {
            Color.clear
                .frame(height: Layout.resizeEdge)
                .frame(maxWidth: .infinity)
        } else {
            Capsule()
                .fill(Color.secondary.opacity(0.35))
                .frame(width: Layout.resizeHandleMark, height: 4)
                .frame(width: Layout.resizeHandle, height: Layout.resizeEdge)
                .contentShape(Rectangle())
                .help("Drag to resize — snaps to whole rows")
                .frame(maxWidth: .infinity)
        }
    }

    /// The one-off "they're here" strip, above whatever the drawer is showing.
    ///
    /// Above the tab strip rather than inside the list, because it is about
    /// the app rather than about any one tab — and inside a list it would
    /// scroll away from the thing it is announcing.
    ///
    /// It draws the characters rather than describing them. A line of text
    /// saying four names is a line of text; four faces is the feature. They
    /// are held still: this is a strip that exists to be read once and
    /// dismissed, and four timelines animating at somebody while they try to
    /// read past it is the opposite of what a one-off notice should do.
    ///
    /// Fixed to `Layout.castNoticeHeight`, which is the same number
    /// `chromeHeight` reserves. Letting it size itself is how the panel ends
    /// up framed for a strip of one height around a strip of another.
    /// The banner's faces, walking along the cast.
    ///
    /// A shelf can be longer than the strip now — Marvel is eight, and eight
    /// traced portraits are 388 points of a 440-point drawer before the
    /// caption has asked for anything. So the row shows as many as fit and
    /// slides to the next one, slowly, wrapping. See `CastCarousel`.
    ///
    /// The slide is computed from the clock rather than animated, which is
    /// what keeps it honest: a `TimelineView` redraw and an implicit
    /// animation disagree about where a face is during the frames where both
    /// are running, and the drift is only visible after a few minutes.
    ///
    /// Bottom-aligned: they crop to different numbers of rows, and centring
    /// them leaves the row hanging at several heights.
    @ViewBuilder
    private func castRow(_ cast: [Mascot],
                         scale: CGFloat, slot: CGFloat, slots: Int) -> some View {
        // Reduce Motion gets the first few and no movement. A carousel that
        // jumps instead of sliding is worse for the thing the setting is for,
        // not better — and the caption already says where the rest are.
        if reduceMotion || !CastCarousel.scrolls(count: cast.count, slots: slots) {
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(cast.prefix(slots), id: \.id) { mascot in
                    face(mascot, scale: scale, slot: slot)
                }
            }
        } else {
            // Twenty a second, which is more than this file gives anything
            // else and is affordable here for two reasons: the faces are
            // `.still`, so nothing is re-rendering art between steps, and
            // the strip is a one-off that only exists while the drawer is
            // open. At twelve the slide moved in visible seven-point jumps
            // once it was shortened.
            TimelineView(.periodic(from: .now, by: 1 / 20)) { timeline in
                let now = timeline.date.timeIntervalSinceReferenceDate
                let (step, slid) = CastCarousel.position(at: now)
                let shown = CastCarousel.faces(count: cast.count,
                                               slots: slots, step: step)
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(shown, id: \.self) { index in
                        face(cast[index], scale: scale, slot: slot)
                    }
                }
                .offset(x: -CGFloat(slid) * slot)
            }
        }
    }

    /// One face in its slot, leading-aligned so the empty mark gutter hangs
    /// off the right rather than being split either side of it.
    private func face(_ mascot: Mascot, scale: CGFloat, slot: CGFloat) -> some View {
        MascotView(mascot: mascot,
                   style: Mood.idle.style,
                   scale: scale,
                   crop: mascot.headRows,
                   tempo: .still)
            .frame(width: slot, alignment: .leading)
    }

    private var castNotice: some View {
        let visitors = state.castNoticeVisitors
        let cast = visitors.map(Mascot.named)
        let scale = Layout.noticeMascotScale(for: cast, backingScale: state.backingScale)
        let slot = Layout.noticeFaceSlot(for: cast, backingScale: state.backingScale)
        let slots = CastCarousel.slots(width: Layout.noticeFaceRunway, slot: slot)
        return HStack(spacing: 8) {
            castRow(cast, scale: scale, slot: slot, slots: slots)
                .frame(width: slot * CGFloat(slots), alignment: .leading)
                .clipped()
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text(NewCastNotice.headline)
                    .font(.system(size: 12, weight: .semibold))
                // Short, and it has to stay short. On a 1x display a 48-cell
                // character cannot be drawn below 48pt, so four of them take
                // 192pt of a 440pt strip — nearly half of it — where on a 2x
                // display the same row is 105pt. The caption has to fit the
                // narrow case, and the rest of what there is to say is in the
                // tooltip and the accessibility label.
                Text("Pick one in the mascot room.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            // Or the Spacer beside it wins the negotiation and the caption
            // truncates with 80pt of empty strip to its right.
            .layoutPriority(1)

            Spacer(minLength: 4)

            Button(action: state.dismissCastNotice) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 18, height: 18)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Dismiss — they are here for good either way")
            .accessibilityLabel("Dismiss the new mascots notice")
        }
        .padding(.horizontal, 12)
        .frame(height: Layout.castNoticeHeight)
        .frame(maxWidth: .infinity)
        .background(Color.accentColor.opacity(0.08))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(NewCastNotice.announcement(visitors))
    }

    /// True when the content area is showing its own, larger mascot.
    ///
    /// Both surfaces are live whenever the list is empty, and the same
    /// character twice in one 440pt panel is one too many — so the big one
    /// wins and the header falls back to the identity glyph.
    ///
    /// Never in a room: neither has an empty state down there to carry a
    /// character, so surrendering the header's would leave the drawer with no
    /// mascot at all and no way to reach the button that cycles it.
    private var contentShowsMascot: Bool {
        guard state.room == nil else { return false }
        return state.selectedMascot != nil && (state.authError != nil || isListEmpty)
    }

    private var isListEmpty: Bool {
        switch state.selectedTab {
        case .reviews: return state.items.isEmpty || state.displayedItems.isEmpty
        case .mine: return state.myPRs.isEmpty || state.displayedMyPRs.isEmpty
        }
    }

    /// The character the header is showing, or nil when it is showing the
    /// plain identity glyph — either because the mascot is off, or because the
    /// content area below is already showing a bigger one.
    /// A way straight to the release notes, beside the close box.
    ///
    /// The header carried a chip like this once and lost it, for a reason worth
    /// restating: this is the most contested 440pt in the app and it doubles as
    /// the window's drag handle. What makes one affordable again is that it is
    /// a chip and not a banner, it is absent every day there is no release, and
    /// `headerControl` takes it out of the drag region so the handle loses only
    /// the width it actually occupies.
    ///
    /// It links out rather than opening Settings. The gear's dot already points
    /// at the room that can act on it; this answers the other question — what
    /// is even in it — which only the release page can.
    @ViewBuilder
    private var updateChip: some View {
        if let version = state.updateStatus.newerVersion,
           let url = state.updateStatus.url {
            Button { openURL(url) } label: {
                Chip(text: "update \(version.description)",
                     symbol: "arrow.down.circle",
                     health: .running)
            }
            .buttonStyle(.plain)
            .help("What is in \(version.description) — opens the release notes")
            .accessibilityLabel("Update \(version.description) available")
            .headerControl()
        }
    }

    private var headerMascot: Mascot? {
        contentShowsMascot ? nil : state.selectedMascot
    }

    /// Always a button, whatever it happens to be drawing.
    ///
    /// The cast cycles through whoever is on duty — blip → scoot → wobble →
    /// bloop, plus the October four when they are about — then off, then round
    /// again. "Off" is a stop on that loop rather than the end of it. Drawing
    /// the glyph as inert art there is what strands somebody who cycles one
    /// past the last character: the only way back in would be the context menu.
    ///
    /// Clicking has to be published as a header control or the press is taken
    /// as a window drag and never arrives — the same machinery the update chip
    /// already uses.
    private var identity: some View {
        Button { state.cycleMascot() } label: {
            if let mascot = headerMascot {
                // Cropped to the head. The band is 48pt and a 48-cell
                // character cannot be drawn below 48pt on a 1x display, so
                // the full body physically will not fit here — which is what
                // `headRows` has always been for.
                MascotView(mascot: mascot,
                           style: state.spriteStyle,
                           scale: Layout.headerMascotScale(
                            for: mascot, backingScale: state.backingScale),
                           crop: mascot.headRows)
            } else {
                Image(systemName: "arrow.triangle.pull")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                    // A 12pt glyph is a poor target; the row's full height is
                    // already reserved, so spend it.
                    .frame(width: 18, height: Layout.headerHeight - Layout.resizeEdge)
                    .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        .help(identityHelp)
        .headerControl()
    }

    private var identityHelp: String {
        guard let next = state.nextMascotName else { return "" }
        if let mascot = headerMascot { return "\(mascot.name) — click for \(next)" }
        if state.selectedMascot == nil { return "No mascot — click for \(next)" }
        return "Click for \(next)"
    }

    // The header also drags the window — see PanelController.zone(at:).
    private var header: some View {
        HStack(spacing: 8) {
            identity
            Text("PR Radar")
                .font(.system(size: 12.5, weight: .semibold))
            Spacer()
            deskLock
            lensToggle
            updateChip
            Button(action: onCollapse) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Close")
            .headerControl()
        }
        .padding(.horizontal, 12)
        .frame(height: Layout.headerHeight - Layout.resizeEdge)
        .contentShape(Rectangle())
    }

    /// The desk lock: cover the screen, and hold the Mac awake behind it so
    /// whatever is running finishes.
    ///
    /// A plain press puts up PR Radar's own away screen, which says what is
    /// still running and is dismissed by the system's authentication prompt.
    /// **Option**-click locks the Mac for real. The soft one is the default
    /// because it is the one wanted most days — a deterrent against the
    /// colleague who nudges the trackpad, plus a status you can read from the
    /// doorway — and because the hard one is still a modifier away on the day
    /// the room is not one to trust. Neither ever sees your password.
    ///
    /// Beside the lens because the two are the same kind of statement — about
    /// how you are using the app right now, not about any one pull request —
    /// and to the left of it because this is the one you reach for while
    /// standing up to leave. The close box stays furthest right, where a press
    /// aimed at it cannot land on something that takes the screen.
    ///
    /// Present in a room, unlike the lens. The lens needs a list to put itself
    /// over; walking away from the desk is something you do from wherever you
    /// happen to be in the app, and a lock that disappeared depending on which
    /// tab was open would be a lock you stopped trusting to be there.
    ///
    /// Disabled rather than hidden when the Mac cannot be locked, which is the
    /// opposite of the lens's rule and for the opposite reason: a missing lens
    /// costs a reading, and a missing lock is discovered by coming back to an
    /// unlocked Mac. The tooltip says why.
    @ViewBuilder
    private var deskLock: some View {
        // Read at press time rather than tracked, because this is the only
        // moment it matters and a published modifier-flag state would redraw
        // the header every time a thumb brushed Option.
        Button { state.lockDesk(hard: NSEvent.modifierFlags.contains(.option)) } label: {
            // The failed state gets its own glyph rather than a tint. Every
            // other signal in this header is a colour on a shape that stays
            // put, and this is the one place where the shape has to carry the
            // message on its own: the press that failed may have been the last
            // thing done before turning away from the screen.
            Image(systemName: state.deskLockError == nil ? "lock" : "lock.slash")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(state.deskLockError == nil ? .secondary : Color.orange)
                .frame(width: 18, height: Layout.headerHeight - Layout.resizeEdge)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!state.deskLockAvailable)
        .help(DeskLock.help(available: state.deskLockAvailable,
                            error: state.deskLockError))
        .accessibilityLabel("Lock the screen and keep this Mac awake")
        .headerControl()
    }

    /// The lens: review language in plain English, for reading only.
    ///
    /// In the header rather than on each row because it is a statement about
    /// how you are reading, not an action on one pull request — the same reason
    /// the mascot cycles from up here. Pressing it translates everything on
    /// screen that has no reading yet; pressing it again puts the original
    /// words back without discarding anything, so the second press and every
    /// one after it is free.
    ///
    /// Absent in a room, where there is no list to put a lens over. Absent
    /// rather than disabled: a control that cannot do anything in four of the
    /// five places it appears is chrome you learn to ignore in the fifth.
    @ViewBuilder
    private var lensToggle: some View {
        if state.room == nil {
            Button { state.toggleLens() } label: {
                // One glyph in three states, rather than three glyphs: off is
                // grey, on is tinted, and working pulses. A second symbol for
                // the working state would read as a different control arriving
                // for a few seconds and leaving again.
                Image(systemName: "eyeglasses")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(state.lensOn ? Color.accentColor : .secondary)
                    .symbolEffect(.pulse, isActive: state.lensTranslating)
                    .frame(width: 18, height: Layout.headerHeight - Layout.resizeEdge)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(state.claudePath == nil)
            .help(lensHelp)
            .headerControl()
        }
    }

    private var lensHelp: String {
        if state.claudePath == nil {
            return "Claude Code was not found, so there is nothing to translate with."
        }
        if state.lensTranslating { return "Reading it back in plain English…" }
        return state.lensOn
            ? "Showing plain English in the rows you have open. Hover any line "
                + "for the original. Click to put the original words back."
            : "Read the findings and comments back in plain English. Changes "
                + "the rows you have open — nothing posted ever changes, this "
                + "is a lens, not an edit."
    }

    /// The shelf's way in, beside the title.
    ///
    /// Next to the name rather than out by the close button, because that is
    /// what it is: a place in this app, not an action on the list below.
    ///
    /// The gear used to sit here too and now lives in the footer. Settings are
    /// reached far less often than they are *looked for*, and the bottom-left
    /// of a panel is where this platform has trained people to look — while the
    /// shelf is a surprise, and a surprise is better off where the eye already
    /// is.
    /// A toggle rather than a one-way door: each button is the only control
    /// that opens its room, so it has to be the one that closes it — the X
    /// further along shuts the whole drawer, which is a different thing to
    /// want.
    ///
    /// Clicking has to be published as a header control or the press is taken
    /// as a window drag and never arrives — the same machinery the update chip
    /// already uses.
    private func roomButton(_ room: DrawerRoom,
                            symbol: String,
                            filled: String,
                            in placement: RoomButtonPlacement = .header) -> some View {
        let open = state.room == room
        return Button { onToggleRoom(room) } label: {
            Image(systemName: open ? filled : symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(open ? Color.accentColor : .secondary)
                .overlay(alignment: .topTrailing) {
                    if let tint = dot(for: room) {
                        Circle()
                            .fill(tint)
                            .frame(width: Layout.noticeDot, height: Layout.noticeDot)
                            .offset(x: 3, y: -2)
                    }
                }
                .frame(width: 18, height: placement.height)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help(for: room))
        // Read out as what it is — a place you are in or out of — rather than
        // as a button whose label is the name of a drawing.
        .accessibilityLabel(name(of: room))
        .accessibilityAddTraits(open ? [.isSelected] : [])
        .headerControl(placement == .header)
    }

    /// Where a room's button is drawn, which decides both how tall it is and
    /// whether the panel has to be told it exists.
    ///
    /// The header doubles as the window's drag handle, so a control there has
    /// to be published or its press is taken as a drag and never arrives. The
    /// footer is not a drag handle — `DrawerZones` only consults the control
    /// list once a point is already inside the header band — so a footer rect
    /// in that list is a value nothing can ever read.
    private enum RoomButtonPlacement {
        case header
        case footer

        var height: CGFloat {
            switch self {
            case .header: return Layout.headerHeight - Layout.resizeEdge
            case .footer: return Layout.footerHeight
            }
        }
    }

    /// The dot over a room's button, or nil for no dot.
    ///
    /// On the trophy it is the entire announcement for a silent backfill:
    /// nothing banners on first run, so without it a shelf could fill up with
    /// nobody ever learning there was a shelf.
    ///
    /// On the wand it says the opposite kind of thing — not "there is something
    /// new in here" but "this is switched on", which a room button cannot
    /// otherwise show: its accent colour is already spoken for, meaning the
    /// room is open. Green for armed, blue while a review is actually running.
    /// Two signals on one glyph would be too many; this is the second half of
    /// one signal, which is how much the header can carry.
    ///
    /// Settings has neither a backlog to announce nor a state to be in, and a
    /// permanent dot on a gear would only teach the dot to be ignored on the
    /// two beside it.
    private func dot(for room: DrawerRoom) -> Color? {
        switch room {
        case .trophies:
            guard state.trophyState.hasUnseen, state.room != .trophies else { return nil }
            return Health.good.tint
        case .mascots:
            // The same announcement the banner makes, on the button that
            // answers it. Gone once the room has been opened, whether or not
            // the strip was dismissed from the strip itself.
            guard state.showsCastNotice, state.room != .mascots else { return nil }
            return Health.good.tint
        case .review:
            if state.reviewInFlight != nil { return Health.running.tint }
            return state.autoReviewEnabled ? Health.good.tint : nil
        case .settings:
            // A new release, which Settings already has a row to act on. The
            // dot is the announcement; the chip that used to make it sat in the
            // header, which is the most contested 440pt in the app and also the
            // window's drag handle — a lot of room for something that is true
            // a few days a year.
            return state.updateStatus.newerVersion != nil ? Health.running.tint : nil
        }
    }

    private func name(of room: DrawerRoom) -> String {
        switch room {
        case .trophies: return "Trophy room"
        case .mascots: return "Mascots"
        case .review: return "Automatic review"
        case .settings: return "Settings"
        }
    }

    private func help(for room: DrawerRoom) -> String {
        if state.room == room { return "Back to your pull requests" }
        switch room {
        case .trophies:
            let unseen = state.trophyState.unseenCount
            guard unseen > 0 else { return "Trophy room" }
            return unseen == 1 ? "Trophy room — 1 new" : "Trophy room — \(unseen) new"
        case .mascots:
            guard let mascot = state.selectedMascot else { return "Mascots" }
            return "Mascots — \(mascot.name)"
        case .review:
            // Names the PR being reviewed, which is the one fact the room is
            // opened to check and the only place it is said without opening it.
            if let key = state.reviewInFlight,
               let running = state.items.first(where: { $0.pingKey == key }) {
                return "Reviewing \(running.repoShortName)#\(running.number)"
            }
            return state.autoReviewEnabled
                ? "Automatic review — on"
                : "Automatic review — off"
        case .settings:
            guard let version = state.updateStatus.newerVersion else { return name(of: room) }
            return "Settings — PR Radar \(version) is available"
        }
    }

    /// What the review room has instead of a footer.
    ///
    /// The one-line version of the group above: whether it is on, and what it
    /// is doing. The refresh button below a list is about the list, and this is
    /// not a list.
    private var reviewFooter: some View {
        HStack(spacing: 6) {
            roomButtons
            Text(state.reviewSummary)
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
            Spacer()
        }
        .padding(.horizontal, 12)
        .frame(height: Layout.footerHeight)
    }

    /// What the room has instead of a footer.
    ///
    /// The count, and nothing else: the refresh button below a list is about
    /// the list, and a shelf does not refresh — it is the same thirty
    /// drawings whatever GitHub says.
    private var trophyFooter: some View {
        HStack(spacing: 6) {
            roomButtons
            Text(state.trophyProgress)
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
            Spacer()
        }
        .padding(.horizontal, 12)
        .frame(height: Layout.footerHeight)
    }

    /// Says which character is on, which is the one fact the room is opened
    /// to change and the only thing a grid of faces does not already say.
    private var mascotFooter: some View {
        HStack(spacing: 6) {
            roomButtons
            Text(state.selectedMascot.map { "\($0.name) — \($0.tellName)" } ?? "No mascot")
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
                .lineLimit(1)
            Spacer()
        }
        .padding(.horizontal, 12)
        .frame(height: Layout.footerHeight)
    }

    /// The gear, bottom-left, on whichever surface the drawer is showing.
    ///
    /// In all three footers rather than only the list's: it is the way *out* of
    /// the settings room as well as the way in, so a surface that dropped it
    /// would be one somebody could reach and then have to guess their way back
    /// from. Leading edge, ahead of everything else, because that is the corner
    /// it is being looked for in.
    private var settingsButton: some View {
        roomButton(.settings, symbol: "gearshape", filled: "gearshape.fill", in: .footer)
    }

    /// Every room, in one place.
    ///
    /// The shelf and the wand used to live in the header and the gear down
    /// here, which meant "where do I find a room?" had two answers. Each was
    /// defensible on its own — the gear is bottom-left because that is where
    /// this platform has trained people to look — but the reasoning does not
    /// survive a third room being added somewhere else.
    ///
    /// The footer wins the tie for two reasons. It is where the gear already
    /// was, so the habit that exists is the one kept; and the header is the
    /// window's drag handle, where every control is competing with the gesture
    /// that moves the panel.
    ///
    /// Gear first: it is the oldest of the three and the one hands already go
    /// to. The other two then read as having joined it.
    private var roomButtons: some View {
        HStack(spacing: 2) {
            settingsButton
            roomButton(.trophies, symbol: "trophy", filled: "trophy.fill", in: .footer)
            roomButton(.mascots, symbol: "face.smiling",
                       filled: "face.smiling.inverse", in: .footer)
            roomButton(.review, symbol: "wand.and.stars",
                       filled: "wand.and.sparkles", in: .footer)
        }
    }

    /// What the settings room has instead of a footer.
    ///
    /// The running version, and nothing else. It is the one fact a settings
    /// panel is always asked for and the one this app had nowhere to put:
    /// there is no Dock icon, no menu bar item and so no About window.
    private var settingsFooter: some View {
        HStack(spacing: 6) {
            roomButtons
            Text("PR Radar \(state.appVersion)")
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
                .textSelection(.enabled)

            Spacer()

            // Every switch and picker in the room applies the moment it is
            // touched, which is this platform's convention and is not worth
            // breaking. A typed field cannot do that — it has no moment — so it
            // is the one thing here that can be sitting unsaved, and this says
            // so rather than leaving the reader to wonder.
            Button("Save changes") { state.saveSettings() }
                .buttonStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(state.hasPendingSettings
                                 ? AnyShapeStyle(Color.accentColor)
                                 : AnyShapeStyle(.tertiary))
                .disabled(!state.hasPendingSettings)
                .help(state.hasPendingSettings
                      ? "Apply what you have typed"
                      : "Nothing typed is waiting to be saved")
        }
        .padding(.horizontal, 12)
        .frame(height: Layout.footerHeight)
    }

    @ViewBuilder
    private var filterBar: some View {
        switch state.selectedTab {
        case .reviews: ReviewFilterBar(state: state)
        case .mine: MyPRFilterBar(state: state)
        }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        if let authError = state.authError {
            problem(title: "Can't reach GitHub", detail: authError, symbol: "key.slash")
        } else {
            switch state.selectedTab {
            case .reviews: reviewsList
            case .mine: myPRList
            }
        }
    }

    @ViewBuilder
    private var reviewsList: some View {
        let items = state.displayedItems
        if state.items.isEmpty {
            problem(title: "Inbox zero", detail: "No reviews waiting on you.",
                    symbol: "checkmark.circle")
        } else if items.isEmpty, state.showingSnoozed {
            problem(title: "Nothing is snoozed",
                    detail: "Everything you put down has come back.",
                    symbol: "sun.max")
        } else if items.isEmpty, state.snoozedCount > 0, !state.isFiltered,
                  !state.isReviewFiltered {
            // Everything in scope is asleep. Saying "inbox zero" here would be
            // the drawer congratulating you for work you deferred an hour ago.
            problem(title: "All snoozed",
                    detail: "\(state.snoozedCount) waiting on you, put down for now.",
                    symbol: "zzz")
        } else if items.isEmpty {
            // Named by whichever filter actually emptied it. The author filter
            // used to be assumed, so turning on "nobody has approved" and
            // matching nothing produced "Nothing from that author" over a list
            // with no author filter set at all.
            problem(title: state.authorFilter.map { "Nothing from \($0)" }
                        ?? state.effectiveReviewFilter.emptyTitle,
                    detail: "Clear the filter to see the other \(state.count).",
                    symbol: "line.3.horizontal.decrease.circle")
        } else {
            ScrollViewReader { scroller in
            ScrollView {
                VStack(spacing: Layout.rowSpacing) {
                    ForEach(items) { item in
                        RowView(item: item, now: state.clock,
                                isSelected: state.selection.id == item.id,
                                accountLabel: state.accountLabel(for: item.account),
                                review: state.review(for: item),
                                waiting: AutoReviewQueue.waiting(for: item.pingKey,
                                                                 in: state.reviewQueue),
                                sending: state.rowActions.isActing(on: item.pingKey),
                                showingFindings: state.openFindings.contains(item.pingKey),
                                onToggleFindings: { onToggleFindings(item.pingKey) },
                                onAction: { state.act($0, on: item) },
                                onSetFinding: { state.setFinding($0, on: item, selected: $1) },
                                onSetTier: { state.setTier($0, on: item, selected: $1) },
                                onAddComment: { state.addAuthoredComment($0, on: item) },
                                onRemoveComment: {
                                    state.removeAuthoredComment($0, on: item)
                                },
                                onSnooze: { state.snooze(item, until: $0) },
                                onWake: state.showingSnoozed ? { state.wake(item) } : nil,
                                wakesAt: state.wakeTime(for: item),
                                lensReading: { state.lensReading(for: $0) },
                                rowKey: state.rowKey(.reviews, item.id)) {
                            onOpen(item)
                        }
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 6)
            }
            .onPreferenceChange(RowHeightsKey.self, perform: onRowHeights)
            .onPreferenceChange(RowCutsKey.self, perform: onRowCuts)
            // Keeping the keyboard's row on screen. The drawer fits its whole
            // list by default, so this only does anything once the list is
            // taller than the screen or has been dragged shorter — which is
            // exactly when stepping off the bottom would otherwise look like
            // the arrow keys having stopped working.
            .onChange(of: state.selection.id) { _, id in
                guard let id else { return }
                withAnimation(.easeOut(duration: 0.12)) {
                    scroller.scrollTo(id, anchor: .center)
                }
            }
            }
        }
    }

    /// Who is sitting on more than one of your pull requests.
    ///
    /// One chip each, wrapping like any other band. It reads as a row of the
    /// list rather than as a header, because a header would need a word
    /// telling you what it is and these chips say it themselves.
    private var reviewerLoadBand: some View {
        ChipFlow(spacing: ChipMetrics.spacing, lineSpacing: ChipMetrics.lineSpacing) {
            ForEach(state.reviewerLoads) { load in
                Chip(text: [load.label, load.ageLabel(now: state.clock)]
                        .compactMap { $0 }.joined(separator: " · "),
                     symbol: "person.badge.clock",
                     health: load.health(now: state.clock))
                    .help(load.help(now: state.clock))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            GeometryReader { geometry in
                Color.clear.preference(
                    key: RowHeightsKey.self,
                    value: [RowHeightKeys.key(surface: .mine,
                                              id: "reviewer-load"): geometry.size.height])
            }
        )
    }

    @ViewBuilder
    private var myPRList: some View {
        let items = state.displayedMyPRs
        if state.myPRs.isEmpty {
            problem(title: "No open PRs", detail: "Nothing of yours is in flight.",
                    symbol: "tray")
        } else if items.isEmpty {
            problem(title: state.myPRStackedOnly && state.effectiveMyPRFilter == .all
                        ? "Nothing is stacked"
                        : "Nothing matches \(state.effectiveMyPRFilter.label)",
                    detail: "Clear the filter to see all \(state.myPRs.count).",
                    symbol: "line.3.horizontal.decrease.circle")
        } else {
            ScrollView {
                VStack(spacing: Layout.rowSpacing) {
                    // Above the rows, because it is about all of them. Inside
                    // the ScrollView rather than pinned over it: it is a fact
                    // about the list, and a list you have scrolled down is a
                    // list you are no longer reading the top of.
                    if !state.reviewerLoads.isEmpty { reviewerLoadBand }

                    ForEach(state.displayedMyPRUnits) { unit in
                        switch unit {
                        case .single(let item):
                            MyPRRowView(item: item, now: state.clock,
                                        isSelected: state.selection.id == item.id,
                                        onReply: { thread, body, resolve in
                                            await state.reply(to: thread, body: body,
                                                              on: item,
                                                              resolving: resolve)
                                        },
                                        onNudge: { state.nudge($0, on: item) },
                                        accountLabel: state.accountLabel(for: item.account),
                                        onOpen: { onOpenMyPR(item) },
                                        width: state.listContentWidth,
                                        showingThreads: state.openThreads.contains(item.id),
                                        onToggleThreads: { onToggleThreads(item.id) },
                                        onUpdateBranch: { state.updateBranch(item) },
                                        lensReading: { state.lensReading(for: $0) },
                                        rowKey: state.rowKey(.mine, item.id),
                                        acting: state.rowActions.isActing(on: item.id))
                        case .stack(let stack):
                            MyPRStackView(stack: stack, now: state.clock,
                                          accountLabel: {
                                              state.accountLabel(for: $0.account)
                                          },
                                          onOpen: { onOpenMyPR($0) },
                                          width: state.listContentWidth,
                                          showingThreads: {
                                              state.openThreads.contains($0.id)
                                          },
                                          onToggleThreads: { onToggleThreads($0.id) },
                                          acting: { state.rowActions.isActing(on: $0.id) },
                                          onUpdateBranch: { state.updateBranch($0) },
                                          lensReading: { state.lensReading(for: $0) },
                                          rowKey: { state.rowKey(.mine, $0.id) })
                        }
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 6)
            }
            .onPreferenceChange(RowHeightsKey.self, perform: onRowHeights)
            .onPreferenceChange(RowCutsKey.self, perform: onRowCuts)
        }
    }

    private var footer: some View {
        HStack(spacing: 6) {
            roomButtons
            Button(action: onRefresh) {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 9, weight: .bold))
                    Text("Refresh").font(.system(size: 10.5))
                }
                .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .disabled(state.isRefreshing)
            .help("Refresh now — also checks for a new PR Radar release")

            Spacer()

            if state.isRefreshing {
                Text("updating…").font(.system(size: 10)).foregroundStyle(.tertiary)
            } else if let lastUpdated = state.lastUpdated {
                Text("updated \(TimeAgo.short(since: lastUpdated, now: state.clock))")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: Layout.footerHeight)
    }

    /// The empty and error states already reserve a whole row's height for a
    /// 20pt SF Symbol, so the mascot costs no layout at all — and it puts the
    /// character where the drawer is otherwise at its most boring.
    private func problem(title: String, detail: String, symbol: String) -> some View {
        VStack(spacing: 6) {
            if let mascot = state.selectedMascot {
                MascotView(mascot: mascot,
                           style: state.spriteStyle,
                           scale: Layout.emptyStateMascotScale(
                            for: mascot, backingScale: state.backingScale),
                           crop: mascot.portraitCrop)
            } else {
                Image(systemName: symbol).font(.system(size: 20)).foregroundStyle(.tertiary)
            }
            Text(title).font(.system(size: 12.5, weight: .semibold))
            Text(detail)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        // The same number the panel sizes itself by. A floor alone was not
        // enough: the view grew, and the drawer it was growing inside had
        // already been told it only needed one row.
        .frame(height: Layout.emptyStateHeight)
    }
}

/// The Reviews tab's sort + author filter, plus the triage filter beside them.
struct ReviewFilterBar: View {
    @ObservedObject var state: AppState

    /// Each entry with what picking it would leave, the way the author menu
    /// names a count beside every login. A filter that would empty the list is
    /// worth knowing about before it does.
    private func reviewFilterLabel(_ filter: ReviewFilter) -> String {
        let count = filter.apply(to: state.scopedItems).count
        return "\(filter.label) (\(count))"
    }

    var body: some View {
        HStack(spacing: 6) {
            // Same order as the My PRs bar: the two scopes, then sort, then
            // the narrowing filter. One bar's habits should carry to the other.
            if state.showsAccountPicker { AccountFilterMenu(state: state) }

            RepoFilterMenu(state: state)

            Menu {
                ForEach(ReviewSortOrder.allCases, id: \.self) { order in
                    Button {
                        state.sortOrder = order
                    } label: {
                        if state.sortOrder == order {
                            Label(order.label, systemImage: "checkmark")
                        } else {
                            Text(order.label)
                        }
                    }
                }
            } label: {
                FilterPill(symbol: state.sortOrder.symbol, active: false)
                    .help("Sorted by \((state.sortOrder.label).lowercased())")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()

            Menu {
                Button { state.authorFilter = nil } label: {
                    if state.authorFilter == nil {
                        Label("All authors", systemImage: "checkmark")
                    } else {
                        Text("All authors")
                    }
                }
                Divider()
                ForEach(state.authors, id: \.self) { author in
                    Button {
                        state.authorFilter = (state.authorFilter == author) ? nil : author
                    } label: {
                        let count = state.items.filter { $0.authorLogin == author }.count
                        if state.authorFilter == author {
                            Label("\(author) (\(count))", systemImage: "checkmark")
                        } else {
                            Text("\(author) (\(count))")
                        }
                    }
                }
            } label: {
                // A pencil, not a bust: the account picker at the head of this
                // same bar is the profile glyph, and the two answer different
                // questions — who *wrote* the pull request, against which of
                // your identities fetched it. Two identical busts in one bar
                // asked the reader to tell them apart by their words alone.
                FilterPill(symbol: "pencil",
                           text: state.authorFilter ?? "All authors",
                           active: state.isFiltered)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()

            // Symbol only, and only when it could do something.
            //
            // Both halves are forced by the bar's width. These pills are
            // `Menu` labels carrying `.fixedSize()`, so past the edge they are
            // clipped rather than shortened — and with a long repository name
            // picked this bar was already measured at 406 of its 440 points.
            // A worded pill does not fit; a wordless one does, and the words
            // live in the tooltip, exactly as the sort control's do.
            if state.showsReviewFilter {
                Menu {
                    ForEach(ReviewFilter.allCases, id: \.self) { filter in
                        Button {
                            state.reviewFilter = filter
                        } label: {
                            if state.reviewFilter == filter {
                                Label(reviewFilterLabel(filter), systemImage: "checkmark")
                            } else {
                                Text(reviewFilterLabel(filter))
                            }
                        }
                    }
                } label: {
                    FilterPill(symbol: state.effectiveReviewFilter.symbol,
                               active: state.isReviewFiltered)
                        .help(state.isReviewFiltered
                              ? "Showing only: \(state.effectiveReviewFilter.label.lowercased())"
                              : "Narrow by what the checks and approvals say")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }

            Spacer()

            if state.isFiltered || state.isRepoFiltered || state.isReviewFiltered {
                Button {
                    state.authorFilter = nil
                    state.repoFilter = []
                    state.reviewFilter = .all
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Clear filters")
            }
        }
        .padding(.horizontal, 8)
        .frame(height: Layout.filterBarHeight)
    }
}

private extension View {
    /// Publishes this view's frame as a header control, so a press on it
    /// reaches SwiftUI instead of being taken as a window drag.
    ///
    /// Takes a flag rather than being left off at the call site so that one
    /// control drawn in two places stays one piece of code. Off, it publishes
    /// an empty list rather than a rect nothing will read: the zone rules only
    /// consult these once a press is already inside the header band, so a
    /// frame reported from anywhere else is at best inert and at worst a claim
    /// about the layout that is not true.
    func headerControl(_ active: Bool = true) -> some View {
        background(
            GeometryReader { geometry in
                Color.clear.preference(
                    key: HeaderControlsKey.self,
                    value: active
                        ? [geometry.frame(in: .named(DrawerView.coordinateSpace))]
                        : []
                )
            }
        )
    }
}
