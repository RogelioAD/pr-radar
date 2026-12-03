import AppKit
import Network
import SwiftUI
import PRRadarCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    private let state = AppState()
    private let notifier = Notifier()
    /// Held for the life of the app: a status item released goes out of the
    /// menu bar with it.
    private var statusItem: NSStatusItem?
    private var panel: PanelController!
    private let banner = DropBanner()
    /// The review count at the last refresh, so a queue reaching zero can be
    /// told from a queue that was already there. nil until the first refresh
    /// lands: launching into an empty queue is not an achievement.
    private var lastReviewCount: Int?
    /// Pull requests ever merged, from the count query. nil until it answers,
    /// which the rules read as *unknown* rather than as none.
    private var mergedLifetime: Int?
    private var pollTask: Task<Void, Never>?
    private var clockTask: Task<Void, Never>?
    private var updateTask: Task<Void, Never>?
    /// Guards the release check the way `isRefreshing` guards the PR fetch.
    /// Needed now that a manual press no longer rides the PR fetch's guard:
    /// the six-hour timer and a press can otherwise overlap, and two checks
    /// racing both read the old `notifiedUpdate` and both notify.
    private var isCheckingForUpdate = false
    /// The system-wide shortcut that opens the drawer. Held for the life of
    /// the app: released, it unregisters itself.
    private var hotKey: HotKey?
    /// The points readout inside the context menu's size row, kept so the
    /// number can follow the slider while the menu is open. Weak: the menu
    /// owns the view and is rebuilt on every right-click.
    private weak var badgeSizeReadout: NSTextField?

    /// Discovered once per launch and reused for every poll.
    /// Viewer login and teams per account id. One entry per identity, because
    /// the teams that decide which review requests are yours are a property of
    /// the account, not of the machine.
    private var viewerCache: [String: (login: String, teams: [TeamRef])] = [:]
    private lazy var autoReviewer: AutoReviewCoordinator = {
        let coordinator = AutoReviewCoordinator(state: state)
        state.autoReviewer = coordinator
        return coordinator
    }()

    private lazy var lens: LensCoordinator = {
        let coordinator = LensCoordinator(state: state)
        state.lens = coordinator
        return coordinator
    }()

    private lazy var deskLock: DeskLockCoordinator = {
        let coordinator = DeskLockCoordinator(state: state)
        state.deskLock = coordinator
        return coordinator
    }()

    private let pathMonitor = NWPathMonitor()
    /// Assumed true until the monitor says otherwise, so a slow first callback
    /// cannot swallow the launch fetch.
    private var isOnline = true

    /// Low Power Mode is the user asking for less background work, and a review
    /// request is not worth overruling that for — the drawer's Refresh is still
    /// immediate either way.
    private var pollInterval: Duration {
        ProcessInfo.processInfo.isLowPowerModeEnabled ? .seconds(300) : .seconds(60)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Log.debug("applicationDidFinishLaunching")
        // The system's tooltip delay is tuned for hints you can do without.
        // Here a tooltip is the *only* label a trophy has — the grid is
        // deliberately captionless — so waiting out the default reads as the
        // app having nothing to say rather than as it being discreet.
        //
        // Registered rather than set, so it lives in the registration domain:
        // anyone who has chosen their own `NSInitialToolTipDelay` keeps it.
        UserDefaults.standard.register(defaults: ["NSInitialToolTipDelay": 250])
        // Features that have been removed, and the records they left in
        // somebody's plist. The sweep existed and was never called, which is
        // how a retired feature's data outlived it by two releases.
        Prefs.clearRetiredKeys()
        guard !anotherCopyIsRunning() else {
            // Before any UI exists, so a duplicate never gets as far as
            // placing a panel.
            NSApp.terminate(nil)
            return
        }
        if let appearance = Log.forcedAppearance {
            NSApp.appearance = appearance
        }
        notifier.onSnooze = { [weak self] ping in
            guard let self else { return }
            self.state.snoozes.snooze(ping, until: Date().addingTimeInterval(3_600))
            Log.debug("snoozed from a notification: \(ping)")
        }
        notifier.prepare()
        installStatusItem()
        state.onWidgetVisibilityChanged = { [weak self] in self?.panel.syncVisibility() }
        // Touched so the lazy initialiser runs and `state.lens` is set before
        // the header button can be pressed. Otherwise the first press of the
        // lens does nothing, and only a poll would fix it.
        _ = lens
        // The same, and it matters more here: a lock that does nothing the
        // first time it is pressed is discovered by walking away from an
        // unlocked Mac.
        _ = deskLock

        panel = PanelController(state: state)
        panel.onOpen = { [weak self] item in
            NSWorkspace.shared.open(item.url)
            // Automatic rather than deliberate: you asked for the browser, not
            // for the drawer to shut. Somebody who has pinned it keeps it.
            self?.panel.autoCollapse()
        }
        panel.onOpenMyPR = { [weak self] item in
            NSWorkspace.shared.open(item.url)
            self?.panel.autoCollapse()
        }
        panel.onRefresh = { [weak self] in self?.refreshNow() }
        panel.menuProvider = { [weak self] in self?.buildMenu() }
        panel.show()
        // After `show()`, which parks the badge: the drawer unfolds out of that
        // frame, so it has to exist before this animates away from it.
        panel.restorePinnedDrawer()

        // Only does anything when the cheap search found nothing, and it runs
        // off the launch path because it starts somebody else's shell.
        Task { await state.resolveClaudeFromLoginShell() }

        installHotKey()
        startNetworkMonitor()
        startPolling()
        startClock()
        startUpdateChecks()
    }

    /// Registers the shortcut that opens the drawer from anywhere.
    ///
    /// Failure is logged and otherwise ignored. The commonest cause is another
    /// app holding the same chord, and there is nothing useful to do about it
    /// from here — every other way in still works, and the defaults key says
    /// how to pick a different one.
    private func installHotKey() {
        let chord = HotKeyChord.parse(Prefs.hotKey) ?? HotKeyChord.default
        hotKey = HotKey(chord: chord) { [weak self] in
            guard let self else { return }
            // A toggle, not an open. The shortcut's whole value is being able
            // to glance and go back, and a key that only opens leaves you
            // reaching for the mouse to put it away.
            let opening = !self.state.expanded
            self.panel.setExpanded(opening)
            if opening {
                // Taking key focus is what makes the arrow keys work. Without
                // it the drawer opens behind whatever you were typing in and
                // the keys go there instead.
                NSApp.activate(ignoringOtherApps: true)
                self.panel.panel.makeKeyAndOrderFront(nil)
            }
        }
        Log.debug(hotKey == nil
                  ? "hot key \(chord.display) could not be registered (already taken?)"
                  : "hot key \(chord.display) registered")
    }

    /// A second copy is not a harmless spare: it restores the same saved badge
    /// origin and floats at the same window level, so the two panels land on
    /// exactly the same frame. Whichever the window server puts in front hides
    /// the other's count badges — the counters go first, being the part that
    /// overhangs the tile — and the order flips as windows are ordered front,
    /// which is what made it look intermittent.
    ///
    /// Returns false when unbundled, which is how `make run` starts it: there
    /// is no bundle identifier to match on, and a debug copy running alongside
    /// the installed one is deliberate.
    private func anotherCopyIsRunning() -> Bool {
        guard let identifier = Bundle.main.bundleIdentifier else { return false }
        let mine = ProcessInfo.processInfo.processIdentifier
        let others = NSRunningApplication
            .runningApplications(withBundleIdentifier: identifier)
            .filter { $0.processIdentifier != mine }
        guard !others.isEmpty else { return false }
        Log.debug("already running as pid \(others.map(\.processIdentifier)); exiting")
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        // An away screen must never come down into an unlocked desktop just
        // because this app was asked to quit. See `lockOnExitIfCovered`.
        deskLock.lockOnExitIfCovered()
        pollTask?.cancel()
        clockTask?.cancel()
        updateTask?.cancel()
        pathMonitor.cancel()
    }

    // MARK: - Polling

    /// Polling into a dead network just logs a failure a minute, and the
    /// interesting moment — coming back online — used to wait out the rest of
    /// the interval. Watching the path covers both.
    private func startNetworkMonitor() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in
                guard let self else { return }
                let online = path.status == .satisfied
                defer { self.isOnline = online }
                Log.debug("network: \(online ? "online" : "offline")")
                // Reconnecting is worth a fetch immediately rather than at the
                // next tick: it is exactly when the list is most out of date.
                if online, !self.isOnline { await self.refresh() }
            }
        }
        pathMonitor.start(queue: DispatchQueue(label: "com.rogelioacosta.prradar.network"))
    }

    private func startPolling() {
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                if self?.isOnline ?? true {
                    await self?.refresh()
                } else {
                    Log.debug("poll skipped: offline")
                }
                try? await Task.sleep(for: self?.pollInterval ?? .seconds(60))
            }
        }
    }

    /// Re-renders relative timestamps between network polls.
    private func startClock() {
        clockTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                self?.state.clock = Date()
            }
        }
    }

    /// Releases appear on the order of days, so this checks at launch and then
    /// every six hours rather than riding the 60-second PR poll.
    private func startUpdateChecks() {
        updateTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.checkForUpdate()
                try? await Task.sleep(for: .seconds(6 * 60 * 60))
            }
        }
    }

    private func checkForUpdate() async {
        guard !isCheckingForUpdate else { return }
        isCheckingForUpdate = true
        defer { isCheckingForUpdate = false }

        guard let token = try? Token.resolve() else { return }
        let repo = Prefs.updateRepo
        let current = Bundle.main
            .object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String

        // Acted on the chip: the version now running is one this app once
        // told you about. Checked here rather than at launch because
        // `notifiedUpdate` is only ever written here, and the two readings
        // would otherwise be a launch apart.
        if let current, let running = AppVersion(current),
           let announced = Prefs.notifiedUpdate.flatMap(AppVersion.init),
           running >= announced {
            state.trophyState.record(TrophyFact.installedOfferedUpdate)
        }

        // Before the network, not after: the point is to see the announcement
        // without one having been published, and a failed check would otherwise
        // overwrite it with `.unknown`.
        if let faked = Log.fakeUpdate {
            state.updateStatus = faked
            Log.debug("update check: faked -> \(faked)")
            return
        }

        do {
            let release = try await GitHubClient(token: token).fetchLatestRelease(repo: repo)
            let status = UpdateCheck.evaluate(current: current,
                                              latestTag: release?.tagName,
                                              releaseURL: release?.url)
            state.updateStatus = status
            Log.debug("update check: current=\(current ?? "?") "
                      + "latest=\(release?.tagName ?? "none") -> \(status)")

            // Announce a given version once, not every six hours.
            if case .available(let version, let url) = status,
               Prefs.notifiedUpdate != version.description {
                Prefs.notifiedUpdate = version.description
                notifier.notifyUpdate(version: version.description, url: url)
            }
            panel.refreshLayoutIfExpanded()
        } catch {
            // Leaves the status at whatever it was: a failed check must not
            // claim the app is current.
            Log.debug("update check failed: \(error)")
        }
    }

    /// Pressing Refresh also looks for a new PR Radar release, so there is a
    /// way to ask on demand rather than waiting out the six-hour timer. The
    /// background poll deliberately does not: it runs every 60 seconds, and
    /// releases do not appear that often.
    ///
    /// The two run as separate awaits rather than one combined pass because
    /// `refresh` drops out early when a poll is already in flight. Folding the
    /// release check into it meant a press landing in that window was a silent
    /// no-op — and a manual press is exactly when someone is watching for an
    /// answer. Each now guards only itself.
    private func refreshNow() {
        Task {
            await refresh()
            await checkForUpdate()
        }
    }

    private func refresh() async {
        guard !state.isRefreshing else { return }
        state.isRefreshing = true
        defer { state.isRefreshing = false }

        // Off the main actor: discovery runs `gh auth status`, which validates
        // every token over the network to report its state. Synchronously on
        // the main thread that is a beachball on every poll, where the old code
        // made one fast local call.
        let accounts = Self.padded(await Task.detached { Accounts.discover() }.value)
        state.accounts = accounts
        validateAccountFilter(against: accounts)

        // Sequential rather than concurrent. Each account is a couple of round
        // trips on a background poll, and doing them in turn keeps the viewer
        // cache a plain dictionary touched only from this actor. Worth
        // parallelising if anyone runs enough accounts to feel it.
        var fetches: [AccountFetch] = []
        for account in accounts {
            fetches.append(await fetch(account))
        }

        let reachable = fetches.filter { $0.error == nil }

        // Every account failing is the old total-failure case: keep the last
        // known list rather than blanking out on a transient network problem.
        // Some failing is different in kind — the lists below are real, just
        // short — and is carried by failedAccounts instead.
        guard !reachable.isEmpty else {
            let message = fetches.compactMap(\.error).first ?? "No GitHub account available."
            Log.debug("refresh failed for every account: \(message)")
            // The list left standing is the previous round's, and that one was
            // whole. Marking accounts here would put "…" against a total that
            // is complete and merely a minute old, which is a different fault
            // with a different remedy.
            state.failedAccounts = []
            state.lastError = message
            if state.items.isEmpty {
                state.authError = message
                panel.syncVisibility()
            }
            return
        }

        // Marked after the all-failed case above, which is not a short round.
        state.failedAccounts = Set(fetches.filter(\.isShort).map(\.account.id))

        var items = AccountMerge.merge(reachable.map(\.items))

        // Rows PR Radar has reviewed and is still owed an answer on. They are
        // added back rather than found, because they cannot be found: posting
        // the review fulfilled the request and GitHub stopped listing this
        // viewer as a reviewer, so no search returns them. Without this the row
        // disappeared on the next poll — within a minute of the review going up
        // — taking Approve and Request-changes with it and leaving a public
        // review on somebody's pull request that could not be followed through
        // from here.
        let closed = reachable.reduce(into: Set<String>()) { $0.formUnion($1.closedPins) }
        // Heads first, so a re-review it queues is in the log before the rows
        // owed a decision are worked out from it.
        var heads: [String: String] = [:]
        for fetch in reachable { heads.merge(fetch.heads) { first, _ in first } }
        for item in items { if let oid = item.headOid { heads[item.id] = oid } }
        autoReviewer.noticeHeads(heads, closed: closed, fetched: items)
        let awaiting = state.autoReviewLog.awaitingDecision(fetched: items, closed: closed)
        if !awaiting.isEmpty {
            items = (items + awaiting).sorted { $0.pingedAt < $1.pingedAt }
            Log.debug("kept \(awaiting.count) row(s) awaiting a decision")
        }
        // An account whose pull requests could not be read keeps the ones it
        // contributed last round. Replacing them with nothing would turn a
        // transient failure into "you have no open PRs", which is what this
        // code path did before accounts were split out and is the behaviour
        // worth keeping.
        var mine = AccountMerge.merge(reachable.map {
            $0.myPRs ?? previousMyPRs(for: $0.account)
        })
        // After the merge rather than inside each account's fetch: there is one
        // longest stack across the lists the drawer shows, not one per identity.
        if Log.fakeStacks { mine = Self.splittingTheLongestStack(mine) }

        // Summed across the accounts that answered, and left nil when none did.
        // A partial sum under-reports, which costs at most a late trophy; a zero
        // standing in for "did not answer" would instead read as a real count
        // and tell the rules the viewer has never merged anything.
        let counted = reachable.compactMap(\.merged)
        let previouslyMerged = mergedLifetime
        mergedLifetime = counted.isEmpty ? nil : counted.reduce(0, +)

        // Something of yours went in.
        //
        // Read off the lifetime count the trophies already fetch rather than
        // by noticing a row disappear: a row disappears when it is closed too,
        // and congratulating somebody for abandoning a pull request is the
        // wrong half of the time to be cheerful. This number only goes up for
        // a merge.
        //
        // Both sides have to be real. nil on either means a round that did not
        // answer, and the jump from "did not know" to a number is not news —
        // it is the first successful fetch, and on launch that would applaud a
        // year of merges at once.
        if let now = mergedLifetime, let before = previouslyMerged, now > before {
            Log.debug("merged \(now - before) since the last round")
            state.cheer()
        }

        Log.debug("refresh ok: \(items.count) items from \(reachable.count)/\(accounts.count) account(s)")
        state.authError = nil
        // The first account's failure, so a partial round still names one cause.
        // The count of what failed lives in failedAccounts; this is the wording.
        state.lastError = fetches.compactMap(\.error).first
        state.items = items
        // Drop measurements for rows that are gone, and an author filter
        // whose author no longer has anything waiting — otherwise the
        // drawer would sit empty next to a non-zero badge.
        state.rowHeights = RowHeightKeys.pruned(state.rowHeights,
                                                surface: .reviews,
                                                liveIDs: Set(items.map(\.id)))
        if let author = state.authorFilter,
           !items.contains(where: { $0.authorLogin == author }) {
            state.authorFilter = nil
        }
        state.clock = Date()
        state.lastUpdated = Date()
        // Wake what is due, and forget what is gone. Only a round that reached
        // every account is allowed to do the second half — see `Snoozes.prune`.
        state.pruneSnoozes(complete: fetches.allSatisfy { $0.error == nil })
        // Threads the fetch now agrees are resolved stop being remembered.
        state.pruneResolved()

        // The one edge worth a reaction: something new landed while you
        // were not looking.
        if notifier.notifyNewPings(in: items) { state.startle() }

        state.rowHeights = RowHeightKeys.pruned(state.rowHeights,
                                                surface: .mine,
                                                liveIDs: Set(mine.map(\.id)))
        state.myPRs = mine
        countConflicts(in: mine)
        // After the assignment, not beside `notifyNewPings` above: your own
        // pull requests have not landed at that point, so a call there would
        // every time be reading the *previous* poll's comments.
        notifier.notifyNewComments(in: mine)
        validateRepoFilter()
        // Costs nothing when the lens is off, and one set lookup per visible
        // item when it is on and nothing new arrived. Only genuinely new text
        // starts a process.
        lens.translateVisible()
        // Readings for text nobody can see again are dropped. Keyed by their
        // source, so this is the only thing that ever shrinks the store.
        state.lensStore.prune(keeping: state.lensKeepable)
        Log.debug("my PRs: \(mine.count), ready to merge: \(state.myPRsReadyToMerge)")

        // After both lists, like the trophies below and for a plainer
        // reason: the repositories this watches are the ones the lists name.
        announceMerges(fetches.flatMap(\.merges))

        // Once both tabs have landed, never between them: a third of the rules
        // read the review queue, a third read your own pull requests, and three
        // read both.
        evaluateTrophies()

        // Deliberately not awaited, and deliberately outside `isRefreshing`:
        // a review can run for a quarter of an hour, and holding the refresh
        // flag for that long would freeze the poll loop and grey out the
        // drawer's own refresh button until it finished.
        autoReviewer.isOnline = isOnline
        autoReviewer.refreshLanded()

        panel.refreshLayoutIfExpanded()
        panel.refreshBadgeSize()
        panel.syncVisibility()
        if Log.startExpanded && !(items.isEmpty && state.myPRs.isEmpty) {
            panel.setExpanded(true)
        }
    }

    // MARK: - Per-account fetch

    /// One account's contribution to the two lists, kept whole until every
    /// account has reported.
    ///
    /// The error is carried rather than thrown because a failure here is not a
    /// failure of the refresh: the other accounts' rows are still good, and the
    /// only wrong answer is to discard them or to present what is left as
    /// complete.
    private struct AccountFetch {
        let account: Account
        var items: [ReviewItem] = []
        /// nil when this half could not be fetched — which is not the same as
        /// fetching it and finding none, and must not be stored as if it were.
        var myPRs: [MyPullRequest]?
        /// Lifetime merged count, which the trophy rules read. nil when this
        /// account did not answer — distinct from zero, which is a real count.
        var merged: Int?
        /// The last few pull requests to land in the repositories this
        /// account can see. Empty also means "did not ask", which is the right
        /// reading: `MergeWatch.remembered` keeps a repository nobody looked at
        /// rather than forgetting it and announcing its hour twice.
        var merges: [MergedPR] = []
        /// Node ids of pinned pull requests this account found closed or
        /// merged, so their rows can stand down. Empty also means "did not
        /// ask", which is deliberately the same as "nothing to drop" — a row
        /// outliving its PR is a far smaller harm than one vanishing early.
        var closedPins: Set<String> = []
        /// Head commits of the pull requests the pinned lookup found, by
        /// `repo#number`, so a reviewed one that has moved can be re-reviewd.
        var heads: [String: String] = [:]
        var error: String?

        /// Whether this account's contribution is short, for any reason. An
        /// account can be perfectly reachable and still return half a round.
        var isShort: Bool { error != nil || myPRs == nil }
    }

    private func fetch(_ account: Account) async -> AccountFetch {
        guard account.isHealthy else {
            // gh already knows this token is bad, so there is nothing to learn
            // from spending a round trip to be told again.
            return AccountFetch(account: account,
                                error: "\(account.login.isEmpty ? "This account" : account.login) needs `gh auth login`.")
        }
        guard let token = Accounts.token(for: account) else {
            // The empty login is the no-`gh` machine, where the only useful
            // thing to say names both ways of supplying a token.
            return AccountFetch(account: account,
                                error: account.login.isEmpty
                                    ? TokenError.notFound.localizedDescription
                                    : "No token for \(account.login). Run `gh auth login`.")
        }

        if Log.failAccount == account.login {
            return AccountFetch(account: account,
                                error: "forced failure (PRRADAR_FAIL_ACCOUNT)")
        }

        let client = GitHubClient(token: token)
        do {
            let viewer: (login: String, teams: [TeamRef])
            if let cached = viewerCache[account.id] {
                viewer = cached
            } else {
                let discovered = try await client.fetchViewerAndTeams()
                viewer = (discovered.login, discovered.teams)
                viewerCache[account.id] = viewer
            }
            autoReviewer.viewerLogins.insert(viewer.login)

            let searches = try await client.fetchPullRequests(teams: viewer.teams)
            // Without this the automatic review's own comment would dismiss the
            // very PR it was posted to draw attention to.
            let inbox = ReviewInbox(viewerLogin: viewer.login, teams: viewer.teams,
                                    pins: state.autoReviewLog.pins,
                                    runs: state.autoReviewLog.lastRuns)
            var result = AccountFetch(account: account,
                                      items: tagged(inbox.build(from: searches), with: account))

            // Then ask after the ones the search can no longer see. Only their
            // state is wanted: a pull request merged or closed while the
            // decision sat there has nothing left to decide. Failure is
            // swallowed on purpose — not knowing keeps the row, and the row is
            // the thing worth protecting.
            //
            // Reviewed pull requests with a session are asked after too, for
            // their head: a push to one is what starts a re-review.
            let fetchedIDs = Set(result.items.compactMap(\.nodeID))
            let tracked = state.autoReviewLog.records.values
                .filter { $0.subject?.account == account.id && AutoReviewLog.keepsRow($0) }
                .compactMap { $0.subject?.nodeID }
            var seenIDs = Set<String>()
            let sessionIDs = state.persistentSessions
                ? state.reviewSessions.nodeIDs(account: account.id) : []
            let pinnedIDs = (tracked + sessionIDs)
                .filter { !fetchedIDs.contains($0) && seenIDs.insert($0).inserted }
            for start in stride(from: 0, to: pinnedIDs.count, by: 30) {
                let batch = Array(pinnedIDs[start..<min(start + 30, pinnedIDs.count)])
                guard let seen = try? await client.fetchPinnedPullRequests(ids: batch)
                else { continue }
                for node in seen.nodes {
                    guard let id = node.id else { continue }
                    if let state = node.state, state != "OPEN" { result.closedPins.insert(id) }
                    if let repo = node.repository?.nameWithOwner, let number = node.number,
                       let oid = node.head?.nodes.first?.commit?.oid {
                        result.heads["\(repo)#\(number)"] = oid
                    }
                }
            }

            // The My PRs half is independently fallible: losing it must not cost
            // the review requests this account already returned.
            do {
                guard Log.failAccount != "mine" else {
                    throw TokenError.notFound  // any error; the path is what matters
                }
                result.myPRs = tagged(try await fetchMyPRs(client: client, host: account.host),
                                      with: account)
            } catch {
                // Left nil deliberately. The account stays reachable — its
                // review requests arrived — but it is short, so it is marked,
                // and the caller keeps this account's previous pull requests
                // rather than replacing them with nothing.
                Log.debug("my PRs fetch failed for \(account.id): \(error)")
            }
            result.merged = await fetchMergedCount(client: client)
            // Last, because it is the only phase that needs the other two: the
            // repositories worth watching are the ones this account's own two
            // lists turned up, and asking before they land would watch
            // whatever the previous round happened to leave behind.
            result.merges = await fetchRecentMerges(client: client, from: result)
            return result
        } catch {
            Log.debug("fetch failed for \(account.id): \(error)")
            return AccountFetch(account: account, error: error.localizedDescription)
        }
    }

    /// Works out what has been earned, and says so.
    ///
    /// Run once per refresh, after *both* tabs have landed: a third of the
    /// rules read the review queue, a third read your own pull requests, and
    /// three of them read both. Evaluating between the two fetches would give
    /// every rule a view of half a refresh.
    ///
    /// All the rules themselves live in `TrophyEvaluator`. This assembles
    /// what it is allowed to see and does what it says.
    private func evaluateTrophies() {
        // A forced shelf is a fiction, and evaluating against it would end
        // it: the backfill would fill an empty one on the first refresh,
        // which is the very state `none` exists to hold still.
        guard Log.fakeShelf == nil else { return }

        // The banner needs something to be earned, and most of what earns
        // one is not arrangeable on demand. This drops real ones on the first
        // refresh so they can be looked at. See `Log.fakeBanner`.
        if lastReviewCount == nil, !Log.fakeBanner.isEmpty {
            banner.show(Self.requestedBanners(Log.fakeBanner),
                        on: panel.currentScreen)
        }

        var snapshot = TrophySnapshot()
        snapshot.reviews = state.items
        snapshot.myPRs = state.myPRs
        snapshot.scopedReviewCount = state.count
        snapshot.previousScopedReviewCount = lastReviewCount
        snapshot.mergedLifetime = mergedLifetime
        snapshot.badgeTileSize = state.badgeTileSize
        // The bounds, plainly. These used to be the *reachable* extremes,
        // narrower than the bounds whenever a character was drawn, because a
        // snapped scale could not land on either end — so a trophy asking for
        // the largest badge would have waited for ever. Nothing snaps now and
        // both ends are reachable exactly.
        // Per character since the Hulk arrived: his ceiling is twice
        // everybody's, so "dragged it as large as it goes" is a different
        // number depending on who is standing there. Taking the flat one
        // would have handed out the trophy at half his size.
        snapshot.badgeMinimum = Layout.badgeSizing(for: state.mascot).minimum
        snapshot.badgeMaximum = Layout.badgeSizing(for: state.mascot).maximum
        snapshot.mascotCyclesThisSession = state.mascotCycles
        snapshot.now = Date()
        // From the same pref the update check watches, so a fork rewards
        // contributions to the fork rather than to the original.
        snapshot.homeRepo = Prefs.updateRepo
        lastReviewCount = state.count

        let (next, unlocked) = TrophyEvaluator.evaluate(snapshot, state: state.trophyState)
        state.trophyState = next
        guard !unlocked.isEmpty else { return }
        Log.debug("unlocked: \(unlocked.map(\.rawValue).joined(separator: ", "))")
        // Looking at the shelf is what marks it read. Doing it here as well
        // as on opening the room covers the case of something unlocking
        // while the room is already the thing on screen — the dot would
        // otherwise appear for trophies being looked at.
        if state.expanded, state.showingTrophies {
            state.trophyState.markAllSeen()
        }
        guard Prefs.celebrateCleared else { return }
        banner.show(unlocked, on: panel.currentScreen)
    }

    /// Resolves `PRRADAR_FAKE_BANNER` into trophies.
    ///
    /// Debug only. `many` expands past the banner's run limit so the summary
    /// form is reachable — that path is otherwise only seen on a first
    /// install, which is exactly once per machine.
    private static func requestedBanners(_ names: [String]) -> [TrophyID] {
        if names == ["many"] {
            return Trophy.all.prefix(8).map(\.id)
        }
        return names.compactMap { name in
            guard let id = TrophyID(rawValue: name) else {
                Log.debug("no trophy called '\(name)'")
                return nil
            }
            return id
        }
    }

    /// How many pull requests one account's viewer has ever merged.
    ///
    /// Swallowed on failure, like the My PRs fetch and for the same reason:
    /// a count that did not answer must read as *unknown* to the rules, not
    /// as zero — and certainly not as a reason to fail the refresh that
    /// carries both tabs.
    private func fetchMergedCount(client: GitHubClient) async -> Int? {
        do {
            return try await client.fetchMergedCount()
        } catch {
            Log.debug("merged count failed: \(error)")
            return nil
        }
    }

    /// The last few pull requests to land in the repositories one account
    /// can see.
    ///
    /// Swallowed on failure, like the merged count above and the My PRs fetch
    /// before it. The worst this costs is a banner nobody was promised, and
    /// failing a refresh that is carrying two tabs over a decoration would be
    /// the tail wagging the dog.
    ///
    /// Skipped entirely when the switch is off, so somebody who turned this
    /// off is not quietly paying for it on every poll.
    private func fetchRecentMerges(client: GitHubClient,
                                   from result: AccountFetch) async -> [MergedPR] {
        guard state.announceMerges else { return [] }
        let repos = MergeWatch.watchable(reviews: result.items.map(\.repo),
                                         mine: (result.myPRs ?? []).map(\.repo))
        guard !repos.isEmpty else { return [] }
        do {
            return try await client.fetchRecentMerges(repos: repos)
        } catch {
            Log.debug("recent merges failed: \(error)")
            return []
        }
    }

    /// Puts what has just landed on screen, and remembers everything it saw.
    ///
    /// The store is written whether or not anything was announced — that is
    /// what makes the first round silent and the second one honest, and it is
    /// the same bargain `Notifier.notifyNewPings` strikes one function along.
    private func announceMerges(_ seen: [MergedPR]) {
        guard state.announceMerges else { return }
        let landed = MergeWatch.landed(seen, announced: Prefs.announcedMerges)
        // Written from what was *seen* rather than from what was announced: a
        // merge the freshness floor suppressed must not arrive in a burst
        // later, and the first round writes the whole window and says nothing.
        Prefs.announcedMerges = MergeWatch.remembered(Prefs.announcedMerges, seeing: seen)

        // Debug only, and it stands in for the round rather than joining it —
        // on the first refresh, where the store is being seeded and nothing
        // real can be announced anyway. See `Log.fakeMerge`.
        let showing = (lastReviewCount == nil ? Log.fakeMerge : nil) ?? landed
        guard !showing.isEmpty else { return }
        Log.debug("merged: \(showing.map(\.id).joined(separator: ", "))")
        banner.show(merges: showing, on: panel.currentScreen)
        // The same nod the mascot gives your own merges. Somebody else's work
        // landing in a repository you are in is good news too, and the
        // character reacting to it is what keeps the badge and the banner
        // reading as one app rather than two.
        state.cheer()
    }

    /// Repeats the discovered account up to `PRRADAR_FAKE_ACCOUNTS`.
    ///
    /// Debug only. See `Log.fakeAccounts`. The copies are marked active so that
    /// `Accounts.token(for:)` falls back to the real token for them — without
    /// that they would every one of them fail to resolve, and the fake would
    /// only ever show the strip full of broken accounts rather than the working
    /// state it exists to produce.
    private static func padded(_ accounts: [Account]) -> [Account] {
        guard let want = Log.fakeAccounts, let real = accounts.first,
              accounts.count < want
        else { return accounts }
        let extra = (accounts.count..<want).map { index in
            Account(login: "\(real.login)-alt\(index)",
                    host: real.host,
                    isActive: true,
                    isHealthy: true,
                    scopes: real.scopes)
        }
        Log.debug("faking \(extra.count) extra account(s)")
        return accounts + extra
    }

    /// What this account contributed to the last round, kept when a fetch for
    /// it fails.
    private func previousMyPRs(for account: Account) -> [MyPullRequest] {
        state.myPRs.filter { $0.account == account.id }
    }

    private func tagged(_ items: [ReviewItem], with account: Account) -> [ReviewItem] {
        items.map { var copy = $0; copy.account = account.id; return copy }
    }

    private func tagged(_ prs: [MyPullRequest], with account: Account) -> [MyPullRequest] {
        prs.map { var copy = $0; copy.account = account.id; return copy }
    }

    /// One account's own pull requests.
    private func fetchMyPRs(client: GitHubClient,
                            host: String) async throws -> [MyPullRequest] {
        let result = try await client.fetchMyPullRequests()
        var mine = MyPRInbox(leads: Prefs.leadsByRepo, host: host).build(from: result)

        // Second phase, independently fallible: if it fails, behindBy stays
        // nil and the row shows "behind ?" rather than claiming "behind 0".
        do {
            let compares = try await client.fetchCompares(for: mine)
            mine = MyPRInbox.applyCompares(compares, to: mine)
        } catch {
            Log.debug("compare phase failed: \(error)")
        }

        // Third phase, independently fallible for the same reason and sent
        // only when something is actually failing. If it fails the chip says
        // `2 failing` exactly as it always has, rather than guessing at which
        // of them stands between this branch and a merge.
        do {
            let required = try await client.fetchRequiredChecks(for: mine)
            mine = MyPRInbox.applyRequiredChecks(required, to: mine)
        } catch {
            Log.debug("required-checks phase failed: \(error)")
        }

        if let fake = Log.fakeBehind {
            mine = mine.map { var copy = $0; copy.behindBy = fake; return copy }
        }
        if Log.fakeReady {
            mine = mine.map { var copy = $0; copy.mergeBlocker = .clean; return copy }
        }
        return mine
    }

    /// Drops a scope naming an account that is no longer logged in — otherwise
    /// logging out between launches leaves the drawer scoped to an identity it
    /// cannot read, which looks exactly like having nothing to do.
    private func validateAccountFilter(against accounts: [Account]) {
        guard let scope = state.accountFilter else { return }
        if !accounts.contains(where: { $0.id == scope }) {
            Log.debug("clearing stale account filter: \(scope)")
            state.accountFilter = nil
        }
    }

    /// Cuts the longest stack's middle link, turning one group into two.
    ///
    /// Debug only. See `Log.fakeStacks`.
    private static func splittingTheLongestStack(_ items: [MyPullRequest]) -> [MyPullRequest] {
        let stacks = MyPRGrouping.units(items, order: .newestFirst).compactMap { unit -> MyPRStack? in
            guard case .stack(let stack) = unit else { return nil }
            return stack
        }
        guard let longest = stacks.max(by: { $0.depth < $1.depth }),
              longest.depth >= 4 else { return items }
        let cut = longest.members[longest.depth / 2]
        return items.map { item in
            var copy = item
            if copy.id == cut.id { copy.stackedOn = nil }
            if copy.repo == cut.repo { copy.blocksRestackOf.removeAll { $0 == cut.number } }
            return copy
        }
    }

    /// Drops a persisted repo filter that no longer matches anything in either
    /// tab — otherwise a repo you finished with would leave both drawers empty
    /// next to non-zero badges, with no obvious cause.
    ///
    /// The rule itself lives on AppState, which is also where an account switch
    /// reaches it. One implementation, because the two triggers must agree.
    /// Works out what actually conflicts, for the rows GitHub says are dirty.
    ///
    /// A third phase, and the same bargain as the compare phase above it: it is
    /// independently fallible, and a failure leaves `conflictedFiles` nil so
    /// the row says `conflicts` the way it always did rather than claiming a
    /// number it does not have.
    ///
    /// **Only conflicted rows, and nothing on the common path.** It returns
    /// before touching the disk when nothing is dirty, which is almost always,
    /// so the sixty-second poll pays nothing for this most of the time. A dirty
    /// row costs one `worktree list` per repository plus one `merge-tree` per
    /// pull request — and `merge-tree` is the cheap way to ask, since it
    /// computes the merge without a checkout, an index or a clean tree.
    ///
    /// **It fetches the base, but only when the answer disagrees with GitHub.**
    /// Computing against whatever `origin/<base>` the clone already has is
    /// nearly always right and costs nothing, so that is tried first. When it
    /// comes back *clean* on a pull request GitHub has called dirty, the two
    /// cannot both be true and the local base is the thing more likely to be
    /// out of date — so that one ref is fetched and the question asked again.
    ///
    /// This is not a hypothetical. It shipped reporting
    /// **"conflicts · 0 files"** on a pull request GitHub was showing a
    /// conflict on, because the clone's copy of the base branch was a day old
    /// and the branches had not diverged yet at that commit. Fetching only on
    /// disagreement keeps the common path free and is self-limiting: once the
    /// ref is current the next poll agrees and fetches nothing.
    ///
    /// Detached, so a slow repository cannot hold up the poll that found it.
    private func countConflicts(in items: [MyPullRequest]) {
        let dirty = items.filter(\.isConflicted)
        guard !dirty.isEmpty, let root = Prefs.reviewWorkspace else { return }

        Task { [weak self] in
            guard let self else { return }
            var counted: [String: [String]] = [:]
            // One worktree listing per repository, not per pull request.
            var treesByRepo: [String: [GitWorktrees.Entry]] = [:]
            // And at most one fetch per repository per pass, however many of
            // its pull requests disagree.
            var fetched: Set<String> = []

            for pr in dirty {
                if treesByRepo[pr.repo] == nil {
                    guard let clone = await self.state.findCheckout(of: pr.repo,
                                                                    under: root)
                    else { continue }
                    let porcelain = (try? await AppState.runGit(
                        ["-C", clone.path, "worktree", "list", "--porcelain"])) ?? ""
                    treesByRepo[pr.repo] = GitWorktrees.parse(porcelain: porcelain)
                }
                guard let trees = treesByRepo[pr.repo],
                      case .success(let found) = GitWorktrees.holding(
                        branch: pr.headRefName, in: trees),
                      let tree = found
                else { continue }

                var paths = await Self.conflicts(in: tree.path, base: pr.baseRefName)

                // GitHub says this branch conflicts and the local answer says
                // it does not. They cannot both be right, and the local base is
                // the one that goes stale — so fetch that single ref and ask
                // again, once, before believing either.
                if paths?.isEmpty == true, !fetched.contains(pr.repo),
                   let clone = await self.state.findCheckout(of: pr.repo, under: root) {
                    fetched.insert(pr.repo)
                    _ = try? await AppState.runGit(
                        ["-C", clone.path, "fetch", "--quiet", "origin", pr.baseRefName])
                    paths = await Self.conflicts(in: tree.path, base: pr.baseRefName)
                }

                // Only a real, counted conflict is stored. A clean result here
                // means the two sources still disagree after a fetch, and the
                // honest answer to that is "no number" — never zero, which
                // would have the row contradict itself and, worse, look calmer
                // than the truth.
                guard let paths, !paths.isEmpty else { continue }
                counted[pr.id] = paths
            }

            guard !counted.isEmpty else { return }
            await MainActor.run {
                // Written back against the live list rather than the one this
                // started from: a poll may have landed while git was thinking,
                // and reviving a row it dropped would be worse than a count
                // arriving a minute late.
                self.state.myPRs = self.state.myPRs.map { pr in
                    guard let paths = counted[pr.id] else { return pr }
                    var copy = pr
                    copy.conflictedFiles = paths
                    return copy
                }
            }
        }
    }

    /// Asks one worktree what a merge of its base would conflict on.
    ///
    /// nil when the question could not be answered at all; empty when it
    /// merges cleanly. The caller cares about the difference.
    private static func conflicts(in tree: String, base: String) async -> [String]? {
        guard let git = AppState.gitPath() else { return nil }
        let result = try? await ProcessRunner.run(
            executable: git,
            arguments: ["-C", tree] + MergeTree.arguments(head: "HEAD",
                                                          base: "origin/\(base)"),
            timeout: 60)
        guard let result else { return nil }
        return MergeTree.conflictedPaths(exitCode: result.exitCode, output: result.stdout)
    }

    private func validateRepoFilter() {
        let before = state.repoFilter
        state.dropStaleRepoFilter()
        let dropped = before.subtracting(state.repoFilter)
        if !dropped.isEmpty {
            Log.debug("dropped stale repo scope: \(dropped.sorted().joined(separator: ", "))")
        }
    }

    // MARK: - Menu bar
    //
    // The way in when the badge is not on screen.
    //
    // For a long time the context menu on the badge was the only way to reach
    // anything — including Quit — and the comment here said so. That held up
    // only because the badge was assumed to be there. It is not: the widget
    // takes itself off the desktop when nothing is waiting and you have no open
    // pull requests, which is a sensible thing to do and leaves the app running
    // with no interface whatsoever. Everything you might want at that moment —
    // the settings room, the wand room, Quit — was unreachable, and the empty
    // queue is exactly when you are most likely to want to change a setting.
    //
    // So: one status item, showing the same menu the badge shows. Not a second
    // menu — the same one, built by the same method, because two menus that
    // mean the same thing are two menus to keep agreeing.

    private func installStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        // A template image, so it inverts with the menu bar and follows the
        // user's accent and reduced-transparency settings rather than being a
        // coloured sticker that only looks right on one wallpaper.
        //
        // The dot-and-waves rather than `antenna.radiowaves.left.and.right`,
        // which was the first attempt: the antenna is wide at menu-bar size and
        // leans on its mast, while this one leads with the point and reads as
        // something being swept rather than broadcast.
        //
        // Overridable without a rebuild, because this is a question of taste
        // that is answered by looking at it in the menu bar next to everything
        // else, not by reasoning about it:
        //
        //     defaults write com.yourname.prradar menubar.symbol -string scope
        //
        // An unrecognised name falls back rather than leaving an empty slot —
        // a status item with no image is a few invisible pixels you cannot find
        // to click, which would take the app's only escape hatch with it.
        let fallback = "dot.radiowaves.left.and.right"
        let chosen = UserDefaults.standard.string(forKey: "menubar.symbol") ?? fallback
        let image = NSImage(systemSymbolName: chosen,
                            accessibilityDescription: "PR Radar")
            ?? NSImage(systemSymbolName: fallback,
                       accessibilityDescription: "PR Radar")
        image?.isTemplate = true
        item.button?.image = image
        item.button?.toolTip = "PR Radar"
        item.button?.target = self
        item.button?.action = #selector(statusItemPressed)
        // Both buttons open the menu. A left click that did something *else*
        // would make the only reliable way to quit depend on knowing which
        // button to use.
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem = item
    }

    @objc private func statusItemPressed() {
        guard let button = statusItem?.button else { return }
        let menu = buildMenu()
        // `menu.popUp` rather than assigning `statusItem.menu`: assigning it
        // makes the menu own the click, and the item can then never do anything
        // but open a menu. Popping it by hand keeps the door open for the
        // button to grow a different behaviour later without this becoming a
        // rewrite.
        menu.popUp(positioning: nil,
                   at: NSPoint(x: 0, y: button.bounds.maxY + 4),
                   in: button)
    }

    // MARK: - Context menu
    //
    // Shown from the badge and from the menu bar item, so it is built in one
    // place and has to make sense reached either way.

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        if let lastUpdated = state.lastUpdated {
            let status = NSMenuItem(
                title: "Updated \(TimeAgo.long(since: lastUpdated))",
                action: nil, keyEquivalent: "")
            status.isEnabled = false
            menu.addItem(status)
        }
        if let error = state.lastError ?? state.authError {
            let item = NSMenuItem(title: String(error.prefix(70)), action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
        }
        menu.addItem(.separator())

        // Advertised rather than left to be discovered. A system-wide shortcut
        // nobody knows about is a shortcut nobody presses, and this menu is
        // the one place every way into the app is already listed. Disabled,
        // because it is a label: the chord itself is what presses it, and the
        // menu cannot be open at the time.
        if let hotKey {
            let item = NSMenuItem(title: "Open the drawer with \(hotKey.chord.display)",
                                  action: nil, keyEquivalent: "")
            item.isEnabled = false
            menu.addItem(item)
            menu.addItem(.separator())
        }

        menu.addItem(withTitle: "Refresh now",
                     action: #selector(menuRefresh), keyEquivalent: "r").target = self
        if case .available(let version, _) = state.updateStatus {
            let item = NSMenuItem(title: "Download PR Radar \(version)…",
                                  action: #selector(menuOpenUpdate),
                                  keyEquivalent: "")
            item.target = self
            menu.addItem(item)
            menu.addItem(.separator())
        }

        // The widget's on/off switch, and the only one. It lives here rather
        // than in the settings room because of where it is needed: with the
        // widget turned off there is no badge to right-click, so a control
        // reachable only through the drawer would be a switch you could turn
        // off and not back on. A checkmark rather than a verb, so the menu says
        // what the state *is* instead of making you work it out from what the
        // item offers to do.
        let visible = NSMenuItem(title: "Show the widget",
                                 action: #selector(menuToggleWidget),
                                 keyEquivalent: "")
        visible.state = state.widgetVisible ? .on : .off
        visible.target = self
        menu.addItem(visible)

        // Which way the character faces, and here for the same reason the
        // size slider is: it is a fact about the thing being right-clicked
        // rather than about the app. Where you park the badge decides it —
        // a figure on the right-hand edge of the screen is drawn looking off
        // it — and the result is only visible while looking at the badge.
        //
        // Only the character turns. The mood mark is a glyph and the counter
        // chips are numbers, and a flipped 12 is not a number.
        let facing = NSMenuItem(title: "Face the other way",
                                action: #selector(menuToggleFlip),
                                keyEquivalent: "")
        facing.state = state.mascotFlipped ? .on : .off
        facing.isEnabled = state.widgetVisible
        facing.target = self
        menu.addItem(facing)
        menu.addItem(.separator())

        menu.addItem(withTitle: "Open review requests on GitHub",
                     action: #selector(menuOpenGitHub), keyEquivalent: "").target = self

        // The size slider, which is the one control that earns a second home.
        //
        // The rule the rest of this menu follows still holds: the mascot
        // picker, "Start at login" and "Reset badge size" were all here until
        // the drawer grew a settings room, and they went because two places to
        // change one setting is two places to keep agreeing with each other.
        // Size is the exception because of *what it acts on*. Every other
        // setting is a fact about the app and reads the same wherever it is
        // changed; this one is a fact about the thing being right-clicked, and
        // the result of a drag is only visible while looking at the badge.
        // Sending someone to a room that covers the badge in order to resize
        // the badge is the one case where a second home is not a duplicate.
        //
        // A live NSSlider rather than the step items a menu usually gets.
        // `isContinuous`, so the widget resizes under the pointer with the
        // menu still open, which is the whole point: a size is landed on by
        // eye, not picked off a list.
        menu.addItem(.separator())
        menu.addItem(badgeSizeItem())

        menu.addItem(withTitle: "Settings…",
                     action: #selector(menuOpenSettings), keyEquivalent: ",").target = self

        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit PR Radar",
                     action: #selector(menuQuit), keyEquivalent: "q").target = self
        return menu
    }

    /// The size row: a caption, a slider and the current value in points.
    ///
    /// Laid out by hand rather than left to a stack view's defaults, because a
    /// view-based menu item that does not line up with the titles above and
    /// below it reads as something that fell into the menu. 14 points of
    /// leading inset is where AppKit puts a title next to its checkmark column.
    private func badgeSizeItem() -> NSMenuItem {
        let item = NSMenuItem()
        let row = NSView(frame: NSRect(x: 0, y: 0, width: 232, height: 40))

        let caption = NSTextField(labelWithString: "Widget size")
        caption.font = .menuFont(ofSize: 0)
        caption.frame = NSRect(x: 14, y: 21, width: 120, height: 16)
        row.addSubview(caption)

        let readout = NSTextField(labelWithString: "")
        readout.font = .monospacedDigitSystemFont(ofSize: NSFont.smallSystemFontSize,
                                                  weight: .regular)
        readout.textColor = .secondaryLabelColor
        readout.alignment = .right
        readout.frame = NSRect(x: 170, y: 22, width: 48, height: 14)
        row.addSubview(readout)

        let slider = NSSlider(value: Double(state.badgeTileSize),
                              minValue: Double(Layout.badgeSizing(for: state.mascot).minimum),
                              maxValue: Double(Layout.badgeSizing(for: state.mascot).maximum),
                              target: self,
                              action: #selector(menuBadgeSizeChanged(_:)))
        slider.isContinuous = true
        slider.controlSize = .small
        slider.frame = NSRect(x: 14, y: 2, width: 204, height: 18)
        // Dimmed with the widget hidden: there is nothing on screen to size,
        // and a slider that moves a number nobody can see is a broken control
        // rather than a disabled one.
        slider.isEnabled = state.widgetVisible
        caption.textColor = state.widgetVisible ? .labelColor : .disabledControlTextColor
        row.addSubview(slider)

        badgeSizeReadout = readout
        updateBadgeSizeReadout()
        item.view = row
        return item
    }

    private func updateBadgeSizeReadout() {
        badgeSizeReadout?.stringValue = "\(Int(state.badgeTileSize.rounded())) pt"
    }

    @objc private func menuBadgeSizeChanged(_ sender: NSSlider) {
        panel.setBadgeSize(CGFloat(sender.doubleValue))
        // Read back from the state rather than from the slider: `setBadgeSize`
        // clamps, and on a screen whose bounds bite first the readout would
        // otherwise count past the size the badge actually took.
        updateBadgeSizeReadout()
    }

    // Both reveal rather than merely open: chosen from the menu bar there may
    // be no window on screen at all, and `openRoom` assumes there is one.
    @objc private func menuOpenSettings() { panel.reveal(.settings) }

    @objc private func menuToggleWidget() {
        state.widgetVisible.toggle()
        // Turning it on shows the badge rather than the drawer: the drawer is
        // what the badge is for, and opening both at once would answer a
        // question nobody asked.
    }

    @objc private func menuToggleFlip() {
        state.mascotFlipped.toggle()
    }

    @objc private func menuRefresh() { refreshNow() }

    @objc private func menuOpenGitHub() {
        let url = URL(string: "https://github.com/pulls/review-requested")!
        NSWorkspace.shared.open(url)
    }

    @objc private func menuOpenUpdate() {
        if let url = state.updateStatus.url { NSWorkspace.shared.open(url) }
    }

    @objc private func menuQuit() { NSApp.terminate(nil) }
}
