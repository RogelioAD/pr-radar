import AppKit
import Combine
import SwiftUI
import PRRadarCore

/// Owns the floating panel: its position, its badge/drawer sizing, the
/// user-resizable drawer height, and click-outside-to-collapse.
@MainActor
final class PanelController {
    let panel: FloatingPanel
    private let state: AppState
    private var hostingView: DraggableHostingView<RootView>!
    private var outsideClickMonitor: Any?
    /// Live only while the drawer is open. A **local** monitor, which sees
    /// only this process's events and needs no permission — the global one
    /// beside it watches mouse-downs, which is allowed; watching keystrokes
    /// globally is not, and is not wanted.
    private var keyMonitor: Any?
    private var activationObservers: [Any] = []

    /// Source of truth for position: the badge's rect in screen coordinates.
    /// The expanded drawer is laid out relative to this, so collapsing always
    /// returns the badge to exactly where the user left it.
    private var badgeFrame: NSRect

    /// The collapsed footprint, which is not a constant any more: with a mascot
    /// on, the widget grows with the counts beside it. Tracking it rather than
    /// fixing it to the worst case matters because the hosting view takes mouse
    /// events across the panel's whole bounds — an oversized panel is an
    /// invisible click target sitting on the desktop.
    private var badgeSize: CGSize {
        guard let layout = state.badgeLayout else {
            return Layout.tileBadgeSize(tile: state.badgeTileSize)
        }
        return Layout.badgeSize(for: layout, scale: badgeScale)
    }

    /// Where the badge's art sits inside the panel, from the visual top-left.
    ///
    /// Recomputed rather than cached on a timer: it changes whenever the
    /// composition does — a count appearing, a mood changing the mood mark,
    /// the character being switched. `applyFrame` is the one place that already
    /// runs on every one of those, so it is where this is refreshed.
    private var badgeArtRect: NSRect = .zero

    private func currentBadgeArtRect() -> NSRect {
        guard let layout = state.badgeLayout else {
            return Layout.tileArtRect(tile: state.badgeTileSize)
        }
        return Layout.badgeArtRect(for: layout, scale: badgeScale)
            ?? NSRect(origin: .zero, size: badgeSize)
    }

    /// The sprite scale the mascot badge is actually drawn at.
    ///
    /// Snapped to whole device pixels, so it advances in steps while the tile
    /// size the user is dragging moves continuously. That is the price of pixel
    /// art staying crisp, and it is the same bargain the drawer makes when it
    /// settles onto a row boundary.
    private var badgeScale: CGFloat {
        // Only meaningful while a character is drawn; the plain tile is not
        // snapped to anything.
        guard let mascot = state.selectedMascot else { return 1 }
        return Layout.badgeScale(tile: state.badgeTileSize,
                                 backingScale: state.backingScale,
                                 mascot: mascot)
    }

    /// The screen the panel is actually on, for anything that has to appear
    /// beside it rather than wherever the keyboard happens to be.
    var currentScreen: NSScreen? {
        NSScreen.screens.first { $0.frame.intersects(panel.frame) } ?? NSScreen.main
    }

    /// Keeps the view's idea of the backing scale in step with the screen the
    /// panel is really on, so the frame reserved and the pixels drawn agree.
    private func syncBackingScale() {
        let screen = NSScreen.screens.first { $0.frame.intersects(panel.frame) } ?? NSScreen.main
        let scale = screen?.backingScaleFactor ?? 2
        if state.backingScale != scale { state.backingScale = scale }
    }

    /// Where the header's controls are, reported by the view layer. The header
    /// is the drag handle, so without these a press on the update chip or the
    /// collapse button would be taken as a window drag and never reach it.
    private var headerControls: [CGRect] = []

    /// Height the user is dragging towards, live during a resize.
    private var resizeDraft: CGFloat?
    /// Set while the window is travelling between the badge and the drawer.
    /// Layout requests arriving mid-flight would retarget it and fight the
    /// animation, and a second toggle would start a competing one.
    private var cancellables: Set<AnyCancellable> = []
    private var isAnimatingFrame = false
    /// True while `applyFrame(animated:)` is in flight.
    ///
    /// Separate from `isAnimatingFrame`, which also gates expand and collapse:
    /// this one must not swallow a click on the close box for the length of a
    /// resize. It exists for one job — stopping a measurement that lands
    /// mid-flight from calling the *un*-animated `applyFrame`, which snaps the
    /// panel to a new frame while an animation is still travelling to the old
    /// one. Nothing is lost by waiting: the completion handler re-reads the
    /// target, which is exactly what it is there for.
    private var isResizingFrame = false

    /// How long the drawer takes to double and to come back.
    ///
    /// Slower than the 0.16 a tab switch uses, because this is 440 points of
    /// travel rather than a few dozen, and a jump that size at that speed reads
    /// as a flicker rather than a movement.
    private static let widthDuration: TimeInterval = 0.22

    /// True only between mouse-down and mouse-up on the resize edge. While
    /// set, heights are clamped but not snapped, so the edge follows the
    /// pointer instead of jumping row to row.
    private var isDraggingHeight = false

    /// One-shot, so `PRRADAR_DEBUG=1` prints the badge's grip map on the first
    /// frame that has been laid out. The drawer's equivalent is printed every
    /// time it opens; the badge has no such moment, and refreshes come round
    /// often enough that logging on each would bury everything else.
    private var hasLoggedBadgeZones = false

    /// Captured on the first movement of a corner drag, so the whole gesture is
    /// measured against the press rather than accumulated frame to frame — the
    /// badge is being re-framed under the pointer on every one of them, and
    /// accumulating would let rounding walk it across the desktop.
    /// Where the corner drag started, and which corner it was. The corner is
    /// kept because the settle has to re-anchor on it: letting go re-frames
    /// the badge at the snapped size, and doing that from the bottom-right
    /// default would slide the corner out from under the hand that just let
    /// go of it.
    private var cornerDragOrigin: (tile: CGFloat, frame: NSRect, corner: BadgeCorner)?

    var onOpen: (ReviewItem) -> Void = { _ in }
    var onOpenMyPR: (MyPullRequest) -> Void = { _ in }
    var onRefresh: () -> Void = {}
    var menuProvider: () -> NSMenu? = { nil }

    init(state: AppState) {
        self.state = state
        self.badgeFrame = Self.initialBadgeFrame(size: Self.startingBadgeSize(state: state))

        panel = FloatingPanel(
            contentRect: badgeFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false          // shadows are drawn in SwiftUI
        panel.isFloatingPanel = true
        // Deliberately false. It reads like the cautious choice for a panel
        // that must not steal focus, but it refuses key status unless a view
        // wants text input — so the makeKeyAndOrderFront below never took, and
        // SwiftUI's hover tracking, which is live only in the key window, never
        // fired. No row highlighted and no title underlined. The resize cursor
        // was unaffected only because that tracking area is .activeAlways.
        //
        // Nothing here grabs focus on its own regardless: the badge is shown
        // with orderFrontRegardless, and the panel is made key only when the
        // drawer is deliberately opened.
        panel.becomesKeyOnlyIfNeeded = false
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = false
        panel.animationBehavior = .none
        // Without this the tracking area never receives mouseMoved, so the
        // cursor could not be reasserted while the pointer sat on the strip.
        panel.acceptsMouseMovedEvents = true

        let root = RootView(
            state: state,
            onOpen: { [weak self] in self?.onOpen($0) },
            onOpenMyPR: { [weak self] in self?.onOpenMyPR($0) },
            onCollapse: { [weak self] in self?.setExpanded(false) },
            onRefresh: { [weak self] in self?.onRefresh() },
            onRowHeights: { [weak self] in self?.adoptRowHeights($0) },
            onRowCuts: { [weak self] in self?.adoptRowCuts($0) },
            onSelectTab: { [weak self] in self?.selectTab($0) },
            onToggleFindings: { [weak self] in self?.toggleFindings($0) },
            onToggleThreads: { [weak self] in self?.toggleThreads($0) },
            onToggleRoom: { [weak self] in self?.toggleRoom($0) },
            onResetBadgeSize: { [weak self] in self?.resetBadgeSize() },
            onBadgeSize: { [weak self] in self?.setBadgeSize($0) },
            onHeaderControls: { [weak self] in self?.headerControls = $0 }
        )
        hostingView = DraggableHostingView(rootView: root)
        hostingView.zoneAt = { [weak self] point in self?.zone(at: point) ?? .move }
        hostingView.resizeEdgeThickness = Layout.resizeEdge
        hostingView.onMoveFinished = { [weak self] in self?.persistPosition() }
        hostingView.onResize = { [weak self] in self?.previewResize(to: $0) }
        hostingView.onResizeFinished = { [weak self] in self?.commitResize() }
        hostingView.onCornerDrag = { [weak self] corner, delta in
            self?.previewCornerResize(corner: corner, delta: delta)
        }
        hostingView.onCornerDragFinished = { [weak self] in self?.commitCornerResize() }
        // Supplied rather than probed, so the region the cursor changes over and
        // the region a press resizes from cannot drift apart.
        hostingView.cornerGripRegion = { [weak self] in
            guard let self, !self.state.expanded else { return nil }
            return self.badgeArtRect
        }
        // A hand on the panel outranks whatever the queue is doing. Only
        // while the badge is collapsed: the expanded drawer's header is a
        // window handle, and startling the character every time the drawer is
        // nudged reads as a glitch rather than a response.
        hostingView.onPressChanged = { [weak self] pressed in
            guard let self else { return }
            self.state.isPressingBadge = pressed && !self.state.expanded
        }
        hostingView.onClick = { [weak self] in
            guard let self else { return }
            // A press on the resize edge that never moved: clear the drag flag
            // before treating it as a click, or layout would stay unsnapped.
            self.isDraggingHeight = false
            // Only the badge opens on a click. The expanded drawer's header is
            // for dragging the window, and closing belongs to the × in it —
            // a stray click while repositioning used to shut the drawer.
            guard !self.state.expanded else { return }
            self.setExpanded(true)
        }
        hostingView.contextMenuProvider = { [weak self] point in
            guard let self else { return nil }
            // Below the header the rows own the right-click — each carries its
            // own Open and Copy items. The app menu stays where it has always
            // been reachable: the collapsed badge, and the drawer's header.
            if self.state.expanded, self.zone(at: point) == .none { return nil }
            return self.menuProvider()
        }
        panel.contentView = hostingView

        observeActivation()
        observeWidth()
        observeNotice()
        observeMascot()
        applyFrame()
    }

    /// Re-frames the drawer when something *other* than a deliberate move
    /// changes how wide it should be.
    ///
    /// The deliberate ones go through `resettle(into:)` and move both halves
    /// together. This is for the rest, and they are not rare: pressing a
    /// decision on a row retires its findings with the record, and a refresh
    /// that drops the row does the same. Neither is a thing anybody thought to
    /// tell the panel about, so the drawer stayed at double width over a list
    /// that had nothing open in it — a row reading `done` in a window twice the
    /// size of anything left in it.
    ///
    /// Read a turn late, because `objectWillChange` fires before the change it
    /// is announcing and the width is a function of the value afterwards.
    ///
    /// The contents have already re-laid themselves out by the time this runs,
    /// so there is no second half to synchronise here: the window is catching
    /// up, not leading. It is transparent outside the drawer's own rounded
    /// rectangle, so what it is catching up across cannot be seen anyway.
    private func observeWidth() {
        state.objectWillChange
            .sink { [weak self] _ in
                Task { @MainActor in self?.syncWidth() }
            }
            .store(in: &cancellables)
    }

    /// Re-frames the drawer when the arrival banner comes or goes.
    ///
    /// Nothing else would. `syncWidth` only acts on a width that has changed,
    /// and this changes the height: the banner is counted in `chromeHeight`,
    /// so dismissing it leaves the window 52pt taller than what is now in it
    /// — a band of empty material under the footer. It is the same argument
    /// `observeWidth` makes, on the other axis.
    ///
    /// Two ways in, which is why this watches the state rather than hanging
    /// off the button: the × dismisses it, and so does picking one of the
    /// new characters, from the header, the room or Settings.
    ///
    /// Read a turn late for the same reason `syncWidth` is — `@Published`
    /// announces the change before it has happened, and the height is a
    /// function of the value afterwards.
    private func observeNotice() {
        state.$seenCastNotice
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.state.expanded else { return }
                    self.applyFrame(animated: true)
                }
            }
            .store(in: &cancellables)
    }

    /// Brings the badge back under the new character's size ceiling.
    ///
    /// Only the Hulk has one above the shelf's, so in practice this is the one
    /// transition that does anything: leaving him at a size nobody else is
    /// allowed to reach would hand Spider-Man a window-sized badge and a
    /// slider whose far end sat halfway along it.
    ///
    /// Through `setBadgeSize` rather than by writing the number, because
    /// setting it is only half of it — the panel is framed from that size and
    /// has to be re-framed. Written into `AppState.mascot`'s `didSet` first,
    /// where the art shrank and the window it sat in did not, until the next
    /// poll happened to call `refreshBadgeSize`.
    ///
    /// One direction only. Choosing the Hulk raises what the badge *may* be
    /// dragged to and resizes nothing: the gag is that you can make him
    /// enormous, not that he arrives that way and has to be put back.
    private func observeMascot() {
        state.$mascot
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] mascot in
                Task { @MainActor in
                    guard let self else { return }
                    self.setBadgeSize(Layout.badgeSizing(for: mascot)
                        .clamp(self.state.badgeTileSize))
                }
            }
            .store(in: &cancellables)
    }

    private func syncWidth() {
        guard state.expanded, !isAnimatingFrame, !isResizingFrame else { return }
        guard abs(state.drawerWidth - panel.frame.width) >= 1 else { return }
        resettle()
    }

    /// Hover only works while the panel is key, and a panel is only key while
    /// its app is active. Losing active status therefore leaves an open drawer
    /// looking normal but completely inert — no row highlights, no underlined
    /// titles — which is what a machine waking from sleep produces.
    ///
    /// Clicking outside already collapses the drawer, so treating any loss of
    /// active status the same way keeps one rule rather than two. Becoming
    /// active again re-takes key, for the paths that do not go through a
    /// collapse at all.
    ///
    /// A pinned drawer stays open through this and is therefore inert while
    /// another app is in front — which is the bargain the setting makes, and
    /// why it is off by default. The re-key on becoming active is what brings
    /// it back, and it was already there.
    private func observeActivation() {
        let centre = NotificationCenter.default
        activationObservers = [
            centre.addObserver(forName: NSApplication.didResignActiveNotification,
                               object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    Log.debug("app resigned active (expanded=\(self?.state.expanded ?? false))")
                    self?.autoCollapse()
                }
            },
            centre.addObserver(forName: NSApplication.didBecomeActiveNotification,
                               object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.state.expanded else { return }
                    self.panel.makeKeyAndOrderFront(nil)
                    Log.debug("app became active; re-keyed "
                              + "(key=\(self.panel.isKeyWindow))")
                }
            },
            // Posted for a monitor being plugged or unplugged, a resolution
            // change, and the dock moving. The badge is parked in absolute
            // screen coordinates, so all of them can leave it somewhere that
            // no longer exists.
            centre.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                               object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.refitToScreens() }
            },
        ]
    }

    deinit {
        activationObservers.forEach(NotificationCenter.default.removeObserver)
    }

    // MARK: - Visibility

    func show() {
        guard !state.shouldHidePanel else {
            hide()
            return
        }
        if !panel.isVisible { panel.orderFrontRegardless() }
        syncBackingScale()
        // Counts move, and with a mascot on they move the widget's width with
        // them. Cheap: returns immediately unless the size actually changed.
        if !state.expanded { syncBadgeFrameSize() }
        applyFrame()
        if !hasLoggedBadgeZones, !state.expanded, hostingView.bounds.width > 0 {
            hasLoggedBadgeZones = true
            logZoneMap()
        }
    }

    func hide() {
        if state.expanded { setExpanded(false) }
        panel.orderOut(nil)
    }

    func syncVisibility() {
        state.shouldHidePanel ? hide() : show()
    }

    /// Opens the drawer because somebody asked for it, whatever the hide rule
    /// says.
    ///
    /// `show()` declines when there is nothing waiting, which is right for the
    /// poll that calls it thirty times an hour and wrong for a person choosing
    /// a menu item. An empty queue is the *commonest* moment to want the
    /// settings room — it is when the badge is not on screen to right-click —
    /// so refusing there would make the menu bar item useless in the one case
    /// it exists for.
    ///
    /// It stays open afterwards because `shouldHidePanel` yields to an expanded
    /// drawer; without that the next refresh would close it again.
    func reveal(_ room: DrawerRoom? = nil) {
        if !panel.isVisible { panel.orderFrontRegardless() }
        syncBackingScale()
        if let room { state.open(room) }
        if state.expanded {
            applyFrame(animated: true)
        } else {
            setExpanded(true)
        }
        panel.makeKeyAndOrderFront(nil)
    }

    // MARK: - Expand / collapse

    func toggle() { setExpanded(!state.expanded) }

    /// Shuts the drawer because the app decided to, rather than because
    /// somebody asked.
    ///
    /// Clicking away, the app losing active status and opening a pull request
    /// are all the same thing said three ways: you are looking somewhere else
    /// now, so the panel floating over what you are looking at gets out of the
    /// way. Somebody who has pinned the drawer has said they want it there
    /// anyway, and all three stop.
    ///
    /// The deliberate closes do not come through here, and must not: the close
    /// box, Escape and the hot key still fold it away while pinned. A pin that
    /// swallowed those would be a setting you could only turn off from inside
    /// the window it was holding open.
    func autoCollapse() {
        guard !state.drawerPinned else { return }
        setExpanded(false)
    }

    func setExpanded(_ expanded: Bool, activating: Bool = true) {
        guard state.expanded != expanded, !isAnimatingFrame else { return }
        expanded ? expand(activating: activating) : collapse()
    }

    /// Opens a pinned drawer at launch, without taking the keyboard.
    ///
    /// A pin says the drawer belongs on screen, and a drawer that has to be
    /// clicked open once per launch is not on screen — it is one click from
    /// being on screen, which is what it already was.
    ///
    /// `activating: false` is the whole of the difference, and it matters
    /// because of where this runs: the commonest way to have both this and
    /// "Open at login" on is to have turned them both on, and an app that
    /// seizes the keyboard partway through someone's login is a worse problem
    /// than the one the pin solves.
    func restorePinnedDrawer() {
        guard state.drawerPinned, !state.expanded else { return }
        setExpanded(true, activating: false)
    }

    /// Unfolds the drawer out of the badge.
    ///
    /// The state flips first so the drawer is being drawn while the window
    /// grows, which is what makes the travel visible at all — an empty window
    /// changing size shows nothing.
    private func expand(activating: Bool = true) {
        state.expanded = true
        // `Carousel` is for sitting there clicking the mascot, so the count
        // starts again every time the drawer does.
        state.mascotCycles = 0
        // The room is persisted, so the drawer can open straight onto it
        // without `open(_:)` ever being called.
        if state.showingTrophies, state.trophyState.hasUnseen {
            state.trophyState.markAllSeen()
        }
        // A non-activating panel would otherwise leave the rows unclickable,
        // and a borderless one only takes key because FloatingPanel allows it.
        //
        // Skipped for a drawer being restored at launch — see
        // `restorePinnedDrawer`. It comes back inert, exactly as a pinned
        // drawer does whenever another app is in front, and the activation
        // observer re-keys it the moment anybody clicks it.
        if activating {
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
        } else {
            panel.orderFrontRegardless()
        }
        installOutsideClickMonitor()
        installKeyMonitor()
        animate(to: targetFrame(), curve: .easeOut) { [weak self] in
            guard let self else { return }
            // Hover is live only in the key window of an active app, so these
            // two flags are the difference between a working drawer and an
            // inert one that looks identical.
            Log.debug("expanded: appActive=\(NSApp.isActive) key=\(self.panel.isKeyWindow)")
            self.logZoneMap()
            // The rows measure themselves while this animation is still
            // running, and `adoptRowHeights` deliberately refuses to retarget a
            // frame in flight — so the first open of a session lands on the
            // estimate and stays there until something else asks for a layout.
            // A row and its estimate used to be within a few points of each
            // other, which is why this never showed; a stack group is not, and
            // the drawer opened a third of the height it needed.
            self.applyFrame(animated: true)
        }
    }

    /// Folds the drawer back into the badge.
    ///
    /// The state flip waits for the travel to finish, for the same reason in
    /// reverse: swapping to the badge first leaves an empty transparent window
    /// animating, so the drawer appears to vanish instead of collapsing.
    ///
    /// The badge is the drawer's own bottom-right corner, so the two frames
    /// interpolate directly with nothing faked in between.
    private func collapse() {
        // Shutting the drawer on the shelf ends the visit as surely as walking
        // out of it does, so the dots do not survive to a second opening.
        if state.room == .trophies { state.endTrophyVisit() }
        removeOutsideClickMonitor()
        removeKeyMonitor()
        // The keyboard's place in a list is not something to come back to.
        state.selection.clear()
        // The character may have been switched in the header while the drawer
        // was open, so the badge it is folding back into is not necessarily the
        // size it was when it unfolded.
        syncBadgeFrameSize()
        animate(to: badgeFrame, curve: .easeIn) { [weak self] in
            guard let self else { return }
            self.state.expanded = false
            self.applyFrame()
            self.logZoneMap()
        }
    }

    private func animate(to frame: NSRect,
                         curve: CAMediaTimingFunctionName,
                         then finish: @escaping () -> Void) {
        isAnimatingFrame = true
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.2
            context.timingFunction = CAMediaTimingFunction(name: curve)
            panel.animator().setFrame(frame, display: true)
        }, completionHandler: { [weak self] in
            guard let self else { return }
            self.isAnimatingFrame = false
            finish()
            self.hostingView.updateTrackingAreas()
            self.hostingView.refreshHoverZone()
        })
    }

    // MARK: - Geometry

    /// The screen the panel is on caps the drawer; past that the list scrolls.
    private var availableMaxHeight: CGFloat {
        let screen = NSScreen.screens.first { $0.frame.intersects(panel.frame) }
            ?? NSScreen.main
        return Layout.maxHeight(on: screen)
    }

    private var drawerHeight: CGFloat {
        Layout.drawerHeight(rowHeights: state.activeRowHeights,
                            itemCount: state.activeRowCount,
                            userContentHeight: state.userContentHeight,
                            maxHeight: availableMaxHeight,
                            snapping: !isDraggingHeight,
                            surface: state.activeSurface,
                            notice: noticeHeight)
    }

    /// The drawer grows up and to the left, keeping the badge's bottom-right
    /// corner visually pinned where the user parked it.
    private func targetFrame() -> NSRect {
        guard state.expanded else { return badgeFrame }
        let width = state.drawerWidth
        let raw = NSRect(
            x: badgeFrame.maxX - width,
            y: badgeFrame.minY,
            width: width,
            height: drawerHeight
        )
        return clamp(raw)
    }

    private func applyFrame(animated: Bool = false, duration: TimeInterval = 0.16) {
        badgeArtRect = currentBadgeArtRect()
        let frame = targetFrame()
        guard animated, panel.isVisible else {
            panel.setFrame(frame, display: true)
            return
        }
        // Smooths the jump when switching tabs, and the settle after a resize.
        // Never used mid-drag: animating towards a target the pointer is still
        // moving would lag behind the cursor.
        isResizingFrame = true
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = duration
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().setFrame(frame, display: true)
        }, completionHandler: { [weak self] in
            guard let self else { return }
            self.isResizingFrame = false
            // The drawer has finished travelling; whatever is under the pointer
            // now is the answer, whether or not the pointer moved to get there.
            self.hostingView.refreshHoverZone()

            // And it may have been travelling to the wrong place.
            //
            // A row that is taller than the estimate — one carrying an
            // automatic review's status strip, say — has no measurement at all
            // for the frame *before* it is drawn: `activeRowHeights` drops the
            // rows it has not heard from, so the target falls back to the
            // estimate. Switching to a tab therefore aims the animation at a
            // height that is about to be wrong, the real measurement lands
            // mid-flight, and the direct `setFrame` it triggers is overwritten
            // when the animation reaches the height it was originally aimed at.
            // The row ends up cut off by the footer.
            //
            // Re-reading the target here is the fix: whatever the rows have
            // since said they need, this is the last word.
            let settled = self.targetFrame()
            if abs(settled.height - self.panel.frame.height) >= 1 {
                // Eased rather than set outright. The correction is usually a
                // row or two, and arriving at a height by stepping to it is
                // the jolt at the end of an otherwise smooth move.
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = 0.1
                    context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                    self.panel.animator().setFrame(settled, display: true)
                }
            }
        })
    }

    /// What the arrival banner is costing the drawer right now, which is
    /// nothing at all on any day it is not up.
    private var noticeHeight: CGFloat {
        state.showsCastNotice ? Layout.castNoticeHeight : 0
    }

    private static let zones = DrawerZones(headerHeight: Layout.headerHeight,
                                           resizeEdge: Layout.resizeEdge,
                                           resizeHandle: Layout.resizeHandle)

    /// Classifies a point for the drag handler.
    ///
    /// Collapsed, the badge resizes from any of its four corners and moves from
    /// everywhere else. Expanded, the grab handle at the middle of the top edge
    /// resizes and the rest of the header moves; everywhere else belongs to
    /// SwiftUI so rows, menus and the footer buttons stay clickable. The drawer
    /// deliberately grows no corner grips — it has its own handle, and two
    /// would disagree.
    ///
    /// `NSHostingView` is flipped, so its y grows downward — the conversion to
    /// a distance-from-top is what keeps the zones the right way up.
    private func zone(at point: NSPoint) -> DraggableHostingView<RootView>.Zone {
        guard state.expanded else {
            if let corner = Layout.badgeZones.corner(at: point,
                                                     art: badgeArtRect,
                                                     viewHeight: hostingView.bounds.height,
                                                     isFlipped: hostingView.isFlipped) {
                return .corner(corner)
            }
            return .move
        }
        let distance = DrawerZones.distanceFromTop(
            pointY: point.y,
            viewHeight: hostingView.bounds.height,
            isFlipped: hostingView.isFlipped
        )
        // Resizable everywhere except a surface that sizes itself, where the
        // strip would be an edge the pointer can pull and nothing can follow.
        return Self.zones.zone(distanceFromTop: distance,
                               distanceFromLeft: point.x,
                               width: hostingView.bounds.width,
                               canResize: !state.activeSurface.fitsContent,
                               controls: headerControls)
    }

    /// Dumps what a press at each part of the real, laid-out drawer would do.
    /// Cheap insurance against the coordinate flip silently inverting again.
    private func logZoneMap() {
        guard Log.enabled else { return }
        guard state.expanded else {
            logBadgeZoneMap()
            return
        }
        let height = hostingView.bounds.height
        let probes: [(String, CGFloat)] = [
            ("grab handle (top centre)", 2),
            ("header", Layout.headerHeight / 2),
            ("tab strip", Layout.headerHeight + Layout.tabStripHeight / 2),
            ("first row", Layout.headerHeight + Layout.tabStripHeight + 30),
            ("footer / Refresh", height - Layout.footerHeight / 2),
        ]
        Log.debug("zone map (flipped=\(hostingView.isFlipped) height=\(height) "
                  + "rows=\(state.activeRowCount) max=\(availableMaxHeight)):")
        for (label, visualY) in probes {
            // Probes are expressed as distance from the visual top; convert
            // back into view space before asking the classifier.
            let pointY = hostingView.isFlipped ? visualY : height - visualY
            let zone = zone(at: NSPoint(x: state.drawerWidth / 2, y: pointY))
            Log.debug("   \(label): \(zone)")
        }
        // Must read `move`: the top edge either side of the handle is what
        // moves the window, and the whole of it resizing is the bug this
        // probe exists to catch coming back.
        let edgeY = hostingView.isFlipped ? 2 : height - 2
        for x in [CGFloat(8), state.drawerWidth - 8] {
            Log.debug("   top edge beside the handle (x=\(Int(x))): "
                      + "\(zone(at: NSPoint(x: x, y: edgeY)))")
        }
        // Each header control probed through the same path a real press takes.
        // These must read `.none`: a control the drag band still owns never
        // sees its click. Absent rects mean the preference never arrived, which
        // looks identical from the outside.
        for rect in headerControls {
            let pointY = hostingView.isFlipped ? rect.midY : height - rect.midY
            let zone = zone(at: NSPoint(x: rect.midX, y: pointY))
            Log.debug("   control \(rect.integral): \(zone)")
        }
        if headerControls.isEmpty { Log.debug("   control rects: none reported") }
    }

    /// The same, for the collapsed badge: its four grips and its middle, probed
    /// through the path a real press takes. The flip is the trap here — this is
    /// what shows an inverted conversion without squinting at the screen.
    private func logBadgeZoneMap() {
        let size = hostingView.bounds.size
        let art = badgeArtRect
        guard art.width > 0, art.height > 0 else { return }
        let inset = Layout.badgeGrip / 2
        let probes: [(String, CGPoint)] = [
            ("top-left", CGPoint(x: art.minX + inset, y: art.minY + inset)),
            ("top-right", CGPoint(x: art.maxX - inset, y: art.minY + inset)),
            ("bottom-left", CGPoint(x: art.minX + inset, y: art.maxY - inset)),
            ("bottom-right", CGPoint(x: art.maxX - inset, y: art.maxY - inset)),
            ("middle", CGPoint(x: art.midX, y: art.midY)),
            // Must read `move`: the panel's own corner is transparent space a
            // long way from the art, and grabbing there was the bug.
            ("panel corner", CGPoint(x: size.width - 1, y: size.height - 1)),
        ]
        Log.debug("badge zone map (flipped=\(hostingView.isFlipped) "
                  + "panel=\(size) art=\(art.integral) tile=\(state.badgeTileSize)):")
        for (label, visual) in probes {
            // Probes are expressed from the visual top-left; convert back into
            // view space before asking the classifier.
            let pointY = hostingView.isFlipped ? visual.y : size.height - visual.y
            Log.debug("   \(label): \(zone(at: NSPoint(x: visual.x, y: pointY)))")
        }
    }

    private func persistPosition() {
        // When expanded, the badge's notional spot is the drawer's bottom-right.
        let frame = panel.frame
        let size = badgeSize
        badgeFrame = clamp(NSRect(
            x: frame.maxX - size.width,
            y: frame.minY,
            width: size.width,
            height: size.height
        ))
        Prefs.badgeOrigin = badgeFrame.origin
        recordParkedCorner()
    }

    /// Remembers which quarter of the screen the badge was left in.
    ///
    /// Quarters rather than anything tighter: `Four Corners` is about having
    /// moved the badge all the way round at some point, and a rule that
    /// wanted the badge within some number of points of a literal corner
    /// would be a rule nobody could satisfy on purpose or by accident.
    private func recordParkedCorner() {
        guard let visible = currentScreen?.visibleFrame, visible.width > 0 else { return }
        let horizontal = badgeFrame.midX < visible.midX ? "left" : "right"
        let vertical = badgeFrame.midY < visible.midY ? "bottom" : "top"
        state.trophyState.record(TrophyFact.badgeCorner("\(vertical)-\(horizontal)"))
    }

    /// Re-frames the collapsed badge when the widget's own size changes — a
    /// count crossing into two digits, or the mascot being switched off.
    ///
    /// Anchored bottom-right, which is the corner everything else is measured
    /// from: the drawer unfolds up and to the left of it, so growing leftwards
    /// keeps a parked badge where it was parked.
    func refreshBadgeSize() {
        syncBackingScale()
        guard !state.expanded, syncBadgeFrameSize() else { return }
        applyFrame()
    }

    /// Resizes the stored badge rect in place. Separate from the above because
    /// `collapse()` needs it while the drawer still counts as expanded — it is
    /// animating *towards* the badge frame, so a stale size lands the drawer
    /// somewhere the badge is not.
    @discardableResult
    private func syncBadgeFrameSize() -> Bool {
        let size = badgeSize
        guard abs(size.width - badgeFrame.width) > 0.5
                || abs(size.height - badgeFrame.height) > 0.5 else { return false }
        badgeFrame = clamp(NSRect(x: badgeFrame.maxX - size.width,
                                  y: badgeFrame.minY,
                                  width: size.width,
                                  height: size.height))
        Prefs.badgeOrigin = badgeFrame.origin
        return true
    }

    // MARK: - Resizing

    /// Live feedback while dragging the top edge.
    ///
    /// Follows the pointer one-to-one, clamped but not snapped. Snapping every
    /// frame made the drag lurch between rows rather than track the hand.
    private func previewResize(to windowHeight: CGFloat) {
        guard !state.activeSurface.fitsContent else { return }
        isDraggingHeight = true
        // The *active* surface's chrome, not the Reviews tab's. The trophy
        // room hides the tab strip and the filter bar, so charging the drag
        // for them put the content height 64pt — one whole row of trophies —
        // below what the window was actually showing, and the edge fought
        // the pointer all the way up.
        let chrome = Layout.chromeHeight(for: state.activeSurface, notice: noticeHeight)
        let content = Layout.sizing(for: state.activeSurface, notice: noticeHeight).clamp(
            windowHeight - chrome,
            rowHeights: state.activeRowHeights,
            itemCount: state.activeRowCount,
            limit: availableMaxHeight - chrome
        )
        resizeDraft = content
        state.userContentHeight = content
        applyFrame()
    }

    /// On release, settle onto the nearest row edge — animated, so it glides
    /// into place instead of popping.
    private func commitResize() {
        guard !state.activeSurface.fitsContent else { return }
        isDraggingHeight = false
        guard let draft = resizeDraft else { return }
        resizeDraft = nil

        let snapped = Layout.sizing(for: state.activeSurface, notice: noticeHeight).snap(
            draft,
            rowHeights: state.activeRowHeights,
            itemCount: state.activeRowCount,
            limit: availableMaxHeight
                - Layout.chromeHeight(for: state.activeSurface, notice: noticeHeight)
        )
        state.userContentHeight = snapped
        Prefs.setDrawerContentHeight(snapped, for: state.activeSurface)
        // The edge jumps to the nearest row on release; .alignment is the
        // system feedback for exactly that, and on a trackpad it makes the snap
        // felt rather than only seen.
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        // A touch slower than a tab switch: this is a settle, and the travel
        // is at most half a row, so a quick snap reads as a jolt.
        applyFrame(animated: true, duration: 0.22)
    }

    // MARK: - Badge resizing

    /// Live feedback while dragging a badge corner.
    ///
    /// The corner opposite the one under the hand stays put, which is the whole
    /// promise of a resize handle — everything *else* about the badge anchors
    /// bottom-right, because that is the corner the drawer unfolds from.
    private func previewCornerResize(corner: BadgeCorner, delta: CGPoint) {
        // The drawer owns resizing while it is open, and the badge frame it
        // folds back into must not move under it.
        guard !state.expanded else { return }

        let start = cornerDragOrigin
            ?? (tile: state.badgeTileSize, frame: badgeFrame, corner: corner)
        cornerDragOrigin = start
        state.badgeTileSize = Layout.badgeSizing(for: state.mascot)
            .tileSize(from: start.tile, corner: corner, delta: delta)
        let size = badgeSize
        badgeFrame = clamp(NSRect(
            origin: BadgeSizing.origin(dragging: corner, in: start.frame, newSize: size),
            size: size
        ))
        applyFrame()
    }

    /// On release, keep exactly the size the hand let go at.
    ///
    /// There used to be a settle here, onto the nearest size the art could be
    /// drawn crisply at. It was the wrong trade for this surface: the rungs
    /// are 54 points apart on a 1x screen, so letting go asked a question and
    /// got a different answer back — sometimes half the badge away from where
    /// the pointer was. The drag is the instruction now, and the cost is a
    /// softened edge at sizes between two rungs.
    private func commitCornerResize() {
        cornerDragOrigin = nil
        Prefs.badgeOrigin = badgeFrame.origin
        // No haptic and no animation: `.alignment` announces a snap, and
        // easing towards a target is only worth it when the target is not
        // already where the pointer is. Both were feedback for a settle that
        // no longer happens.
        applyFrame()
        // The grips just moved out from under a pointer that may not have, so
        // the cursor has to be re-derived rather than waiting to be told.
        hostingView.updateTrackingAreas()
        logZoneMap()
    }

    /// Puts the badge back to the size it had before anyone dragged it: the
    /// user's Dock tile size. Reachable from the context menu, because a badge
    /// dragged down to its floor on a busy desktop is fiddly to grab again.
    /// The settings slider's way in.
    ///
    /// Routed through here rather than bound straight to `state.badgeTileSize`
    /// because setting the number is only half of it: the panel is framed from
    /// that size and has to be re-framed, which is what `refreshBadgeSize`
    /// does. A binding would have moved the readout and left the badge alone
    /// until something else happened to ask for a layout.
    func setBadgeSize(_ tile: CGFloat) {
        let clamped = Layout.badgeSizing(for: state.mascot).clamp(tile)
        guard abs(clamped - state.badgeTileSize) >= 0.5 else { return }
        state.badgeTileSize = clamped
        refreshBadgeSize()
        hostingView.updateTrackingAreas()
    }

    func resetBadgeSize() {
        state.badgeTileSize = Layout.dockTileSize
        // Cleared rather than written back as the Dock's current size: the
        // default is "follow the Dock", and storing today's number would freeze
        // the badge at it the next time the Dock's slider moved.
        Prefs.badgeTileSize = nil
        refreshBadgeSize()
        hostingView.updateTrackingAreas()
    }

    private func adoptRowHeights(_ heights: [String: CGFloat]) {
        guard !heights.isEmpty else { return }
        let changed = heights.contains { key, value in
            guard let existing = state.rowHeights[key] else { return true }
            return abs(existing - value) >= 1
        }
        guard changed else { return }
        state.rowHeights.merge(heights) { _, new in new }
        if state.expanded, !isAnimatingFrame, !isResizingFrame { applyFrame() }
    }

    /// The same, for where inside a row the drawer may stop.
    ///
    /// Replaced per row rather than merged, unlike the heights: a row's cuts
    /// are a complete description of what is open on it, so a row that closed
    /// its threads has to lose them. Merging would leave the stops of a list
    /// that is no longer drawn, and the drawer would size itself to comments
    /// nobody can see.
    private func adoptRowCuts(_ cuts: [String: [CGFloat]]) {
        let tidied = cuts.mapValues { $0.sorted() }
        guard tidied != state.rowCuts else { return }
        state.rowCuts = tidied
        if state.expanded, !isAnimatingFrame, !isResizingFrame { applyFrame() }
    }

    /// Re-lays out an open drawer after the list changes.
    func refreshLayoutIfExpanded() {
        if state.expanded, !isAnimatingFrame, !isResizingFrame { applyFrame() }
    }

    /// Opens or closes a row's findings list.
    ///
    /// Through the panel rather than straight into the state, unlike the ticks
    /// beside it, because this is the one thing in the list that changes the
    /// drawer's *width* — and a width nothing re-frames is a panel whose window
    /// and whose contents disagree, which clips. The same `resettle` a tab
    /// switch uses: a different set of rows to measure, a different frame, and
    /// a different zone map under a pointer that has not moved.
    func toggleFindings(_ key: String) {
        var opened = state.openFindings
        if opened.contains(key) { opened.remove(key) } else { opened.insert(key) }
        resettle(into: state.drawerWidth(room: state.room, tab: state.selectedTab,
                                         openKeys: opened)) {
            state.openFindings = opened
        }
    }

    /// The same, for the unresolved threads on one of your own pull requests.
    ///
    /// A separate method rather than one taking a tab, because the two sets are
    /// keyed differently and conflating them is how a row on one tab would open
    /// a row on the other.
    func toggleThreads(_ id: String) {
        var opened = state.openThreads
        if opened.contains(id) { opened.remove(id) } else { opened.insert(id) }
        resettle(into: state.drawerWidth(room: state.room, tab: state.selectedTab,
                                         openKeys: opened)) {
            state.openThreads = opened
        }
    }

    /// Switching tabs changes which rows — and so which measured heights — are
    /// in play, and may change the width too: findings are a `reviews` thing,
    /// so leaving that tab gives the extra width back.
    func selectTab(_ tab: DrawerTab) {
        guard state.selectedTab != tab else { return }
        resettle(into: state.drawerWidth(room: state.room, tab: tab)) {
            state.selectedTab = tab
        }
    }

    /// Enters or leaves a room.
    ///
    /// Leaving restores the tab underneath rather than picking a default:
    /// `selectedTab` was never changed, so there is nothing to restore — the
    /// surface simply stops being the room.
    func toggleRoom(_ room: DrawerRoom) {
        // A room covers the list, so entering one is always a way back to the
        // standard width — and leaving one can be a way back out to double it.
        let after: DrawerRoom? = state.room == room ? nil : room
        resettle(into: state.drawerWidth(room: after, tab: state.selectedTab)) {
            state.toggle(room)
        }
    }

    /// Opens the drawer straight into a room, for the context menu.
    ///
    /// The menu is reachable with the drawer shut, so this has to expand as
    /// well as switch — and it sets the room *before* expanding so the panel is
    /// framed for the room's chrome on the way out rather than growing to a
    /// list's height and then correcting itself.
    func openRoom(_ room: DrawerRoom) {
        if state.expanded {
            resettle(into: state.drawerWidth(room: room, tab: state.selectedTab)) {
                state.open(room)
            }
        } else {
            state.open(room)
            setExpanded(true)
        }
    }

    /// Everything that has to happen when the drawer changes what it is
    /// showing: a different set of measured rows, so a different height, and
    /// a different zone map under whatever the pointer is already over.
    private func resettle() {
        applyFrame(animated: true)
        hostingView.updateTrackingAreas()
        hostingView.refreshHoverZone()
    }

    /// The same, for a change that may also alter the drawer's *width*.
    ///
    /// Every route in and out of the wide drawer runs through here — opening or
    /// closing a findings list, changing tab, walking into a room — because
    /// they share one failure. The window's frame eases; the contents re-lay
    /// out the instant the state changes. So for the length of the animation
    /// the drawer was one width and the contents inside it were drawn for
    /// another, and the mismatch reads as the content arriving before the
    /// window rather than as a window moving badly.
    ///
    /// Making the change inside `withAnimation` is what puts the two on the
    /// same clock. It is done *only* when the width actually changes: wrapping
    /// an ordinary tab switch would animate the swap from one list to the
    /// other, which is a different and unasked-for effect.
    private func resettle(into width: CGFloat, _ change: () -> Void) {
        guard width != state.drawerWidth else {
            change()
            resettle()
            return
        }
        withAnimation(.easeOut(duration: Self.widthDuration), change)
        applyFrame(animated: true, duration: Self.widthDuration)
        hostingView.updateTrackingAreas()
        hostingView.refreshHoverZone()
    }

    // MARK: - Screen fitting

    /// Keeps the panel on a visible screen — a resolution change or an
    /// unplugged monitor must not strand it offscreen.
    private func clamp(_ rect: NSRect) -> NSRect {
        ScreenFit.fit(rect, onto: Self.visibleFrames)
    }

    /// Every attached display's visible area, main screen first.
    ///
    /// The order is the fallback: a rect that overlaps no screen at all — what
    /// unplugging a monitor leaves behind — is fitted onto the first frame in
    /// the list, and the main screen is the one the user is certainly looking
    /// at, being the one that still has the menu bar.
    private static var visibleFrames: [CGRect] {
        let screens = NSScreen.screens
        guard let main = NSScreen.main else { return screens.map(\.visibleFrame) }
        return [main.visibleFrame] + screens.filter { $0 !== main }.map(\.visibleFrame)
    }

    /// Re-fits the badge after the displays change.
    ///
    /// macOS does shuffle windows off a disconnected screen by itself, but that
    /// move does not stick here: `badgeFrame` is the source of truth and every
    /// refresh re-frames the panel from it, so the widget is put straight back
    /// into coordinates no screen covers and vanishes again. Correcting the
    /// stored rect is what makes it stay.
    ///
    /// The backing scale is resynced in the same breath — a Retina laptop and
    /// an external panel rarely agree, and the badge's art is sized from it.
    private func refitToScreens() {
        syncBackingScale()
        if !state.expanded { syncBadgeFrameSize() }
        let fitted = clamp(badgeFrame)
        if fitted != badgeFrame {
            badgeFrame = fitted
            Prefs.badgeOrigin = badgeFrame.origin
            Log.debug("screens changed; badge refitted to \(badgeFrame.origin)")
        }
        applyFrame()
    }

    /// `badgeSize` needs a panel to pick a screen from, and there is not one
    /// yet at init. Main screen and no counts is close enough for the first
    /// frame; the first refresh corrects it.
    private static func startingBadgeSize(state: AppState) -> CGSize {
        guard let layout = state.badgeLayout else {
            return Layout.tileBadgeSize(tile: state.badgeTileSize)
        }
        let scale = Layout.badgeScale(tile: state.badgeTileSize,
                                      backingScale: NSScreen.main?.backingScaleFactor ?? 2,
                                      mascot: state.selectedMascot ?? .blip)
        return Layout.badgeSize(for: layout, scale: scale)
    }

    private static func initialBadgeFrame(size: CGSize) -> NSRect {
        let width = size.width, height = size.height
        if let saved = Prefs.badgeOrigin {
            // Fitted, not trusted: the position was saved against whatever
            // displays were attached at the time, and launching on the laptop
            // alone after parking the badge on a monitor would otherwise
            // restore it to a screen that is not there.
            return ScreenFit.fit(NSRect(x: saved.x, y: saved.y, width: width, height: height),
                                 onto: visibleFrames)
        }
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        return NSRect(
            x: visible.maxX - width - Layout.screenInset,
            y: visible.minY + Layout.screenInset,
            width: width, height: height
        )
    }

    // MARK: - Click outside

    // MARK: - Keys

    /// What the arrow keys, Return and `S` do while the drawer is open.
    ///
    /// A local monitor rather than `keyDown` on the hosting view. The drawer
    /// is a SwiftUI tree full of buttons and text fields, and whichever of
    /// them happens to hold focus would otherwise swallow the arrows — the
    /// "other" box on an auto-review row is a `TextField`, and typing a
    /// sentence into it must not step the selection.
    private func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) {
            [weak self] event in
            guard let self, self.state.expanded else { return event }
            // A field with focus owns every key it can use. The selection is
            // for stepping a list, never for competing with somebody typing.
            if self.panel.firstResponder is NSTextView { return event }

            let flags = event.modifierFlags
            guard let command = KeyCommand.from(
                characters: event.charactersIgnoringModifiers ?? "",
                keyCode: event.keyCode,
                hasCommand: flags.contains(.command),
                hasOption: flags.contains(.option),
                hasControl: flags.contains(.control))
            else { return event }

            // Returning nil swallows the event, which is only right for keys
            // the drawer actually used — anything else is still the app's.
            return self.perform(command) ? nil : event
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    /// The three commands that need the window or the browser; the rest are
    /// the state's own business.
    private func perform(_ command: KeyCommand) -> Bool {
        switch command {
        case .collapse:
            setExpanded(false)
            return true
        case .refresh:
            onRefresh()
            return true
        case .open:
            if let item = state.selectedItem {
                onOpen(item)
                return true
            }
            if let mine = state.selectedMyPR {
                onOpenMyPR(mine)
                return true
            }
            return false
        default:
            return state.handle(command)
        }
    }

    private func installOutsideClickMonitor() {
        guard outsideClickMonitor == nil else { return }
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            guard let self else { return }
            let mouse = NSEvent.mouseLocation
            if !self.panel.frame.contains(mouse) {
                Task { @MainActor in self.autoCollapse() }
            }
        }
    }

    private func removeOutsideClickMonitor() {
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }
}
