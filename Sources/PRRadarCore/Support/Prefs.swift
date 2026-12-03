import Foundation

/// Small persisted bits: where the badge sits, and which pings we already
/// notified about.
public enum Prefs {
    private static let defaults = UserDefaults.standard

    private enum Key {
        static let badgeX = "badge.origin.x"
        static let badgeY = "badge.origin.y"
        static let badgeTile = "badge.tileSize"
        static let seenPings = "seen.pings"
        static let seenComments = "seen.comments"
        static let notifyComments = "notify.comments"
        static let notifyBotComments = "notify.botComments"
        static let sortOrder = "list.sortOrder"
        static let reviewFilter = "list.reviewFilter"
        static let snoozes = "list.snoozes"
        static let hotKey = "hotkey.chord"
        static let drawerContentHeight = "drawer.contentHeight"
        static let selectedTab = "drawer.selectedTab"
        static let myPRSortOrder = "mine.sortOrder"
        static let myPRFilter = "mine.filter"
        static let myPRStackedOnly = "mine.stackedOnly"
        static let celebrateCleared = "celebrate.cleared"
        static let announceMerges = "merges.announce"
        static let announcedMerges = "merges.announced"
        static let widgetVisible = "badge.visible"
        static let leadsByRepo = "leads.byRepo"
        static let repoFilter = "list.repoFilter"
        static let accountFilter = "list.accountFilter"
        static let updateRepo = "update.repo"
        static let notifiedUpdate = "update.notifiedVersion"
        static let mascot = "mascot.choice"
        static let seenCastNotice = "mascot.seenCastNotice"
        static let mascotFlipped = "mascot.flipped"
        static let trophies = "trophies.state"
        static let drawerRoom = "drawer.room"
        static let drawerPinned = "drawer.pinned"
        /// Superseded by `drawerRoom`. Still read once, to carry an upgrader
        /// who left the drawer sitting in the trophy room.
        static let legacyShowingTrophies = "drawer.showingTrophies"
        static let reviewAuto = "review.auto"
        static let reviewStopped = "review.stopped"
        static let reviewSkill = "review.skill"

        static let claudePath = "review.claudePath"
        static let reviewMode = "review.mode"
        /// Superseded by `reviewMode`. Still read once, to carry anyone who had
        /// already turned automatic posting off.
        static let reviewAutoPost = "review.autoPost"
        static let reviewRepos = "review.repos"
        static let reviewWorkspace = "review.workspace"
        static let reviewModel = "review.model"
        static let reviewBudget = "review.budget"
        static let reviewMaxPerHour = "review.maxPerHour"
        static let reviewLog = "review.log"
        static let reviewSessions = "review.sessions"
        static let persistentSessions = "review.persistentSessions"
        static let lensOn = "lens.on"
        static let lensModel = "lens.model"
        static let lensBudget = "lens.budget"
        static let lensStore = "lens.store"

    }

    public static var badgeOrigin: CGPoint? {
        get {
            guard defaults.object(forKey: Key.badgeX) != nil,
                  defaults.object(forKey: Key.badgeY) != nil
            else { return nil }
            return CGPoint(x: defaults.double(forKey: Key.badgeX),
                           y: defaults.double(forKey: Key.badgeY))
        }
        set {
            guard let point = newValue else { return }
            defaults.set(point.x, forKey: Key.badgeX)
            defaults.set(point.y, forKey: Key.badgeY)
        }
    }

    /// The badge's square size in points, as dragged from one of its corners.
    ///
    /// nil means never resized, which is not the same as zero — the default is
    /// the user's Dock tile size, and that is the app's to decide rather than
    /// this store's.
    public static var badgeTileSize: CGFloat? {
        get {
            guard defaults.object(forKey: Key.badgeTile) != nil else { return nil }
            return CGFloat(defaults.double(forKey: Key.badgeTile))
        }
        set {
            if let newValue {
                defaults.set(Double(newValue), forKey: Key.badgeTile)
            } else {
                defaults.removeObject(forKey: Key.badgeTile)
            }
        }
    }

    public static var sortOrder: ReviewSortOrder {
        get {
            guard let raw = defaults.string(forKey: Key.sortOrder),
                  let order = ReviewSortOrder(rawValue: raw)
            else { return .oldestFirst }
            return order
        }
        set { defaults.set(newValue.rawValue, forKey: Key.sortOrder) }
    }

    /// Review requests put down until later, as ping key to wake time.
    ///
    /// Persisted, and it has to be: a snooze whose whole point is to outlast
    /// today would be worthless if quitting the app woke everything up.
    public static var snoozes: Snoozes {
        get { Snoozes.decoded(from: defaults.data(forKey: Key.snoozes)) }
        set { defaults.set(newValue.encoded(), forKey: Key.snoozes) }
    }

    /// The system-wide chord that opens the drawer, as `opt+shift+r`.
    ///
    /// Defaults alone, with no UI, like `celebrate.cleared` beside it. A
    /// shortcut recorder is a real piece of work and this is one string; what
    /// it is for is settling a clash with something else you run, which is a
    /// thing you do once.
    public static var hotKey: String? {
        get { defaults.string(forKey: Key.hotKey) }
        set {
            if let newValue { defaults.set(newValue, forKey: Key.hotKey) }
            else { defaults.removeObject(forKey: Key.hotKey) }
        }
    }

    /// Which triage filter the Reviews tab is narrowed by.
    ///
    /// Persisted, where the author filter is not. The two are not the same
    /// kind of narrowing: an author filter names a person who may have nothing
    /// outstanding tomorrow, and leaving one on across a restart is how you
    /// end up staring at an empty drawer beside a non-zero badge. "Don't show
    /// me pull requests whose CI is already red" is a standing preference
    /// about the work, and it survives its own emptiness — the list it hides
    /// from is the whole list, and the bar says so while it is hiding anything.
    public static var reviewFilter: ReviewFilter {
        get {
            guard let raw = defaults.string(forKey: Key.reviewFilter),
                  let filter = ReviewFilter(rawValue: raw)
            else { return .all }
            return filter
        }
        set { defaults.set(newValue.rawValue, forKey: Key.reviewFilter) }
    }

    /// The repo the drawer is narrowed to, as `owner/name`, or nil for all.
    ///
    /// Unlike the author filter this *is* persisted — "I'm working in one repo
    /// today" outlives a restart. The empty-drawer risk that keeps the author
    /// filter session-only is handled by validating it on every refresh and
    /// dropping it when it matches nothing.
    /// Stored as an array, and still readable as the single string it used to
    /// be. Somebody upgrading has one repository in this key as a bare string,
    /// and `stringArray(forKey:)` returns nil for that — so the scope would
    /// silently widen to everything on the first launch after an update.
    public static var repoFilter: Set<String> {
        get {
            if let many = defaults.stringArray(forKey: Key.repoFilter) {
                return Set(many)
            }
            if let one = defaults.string(forKey: Key.repoFilter) { return [one] }
            return []
        }
        set {
            if newValue.isEmpty {
                defaults.removeObject(forKey: Key.repoFilter)
            } else {
                defaults.set(newValue.sorted(), forKey: Key.repoFilter)
            }
        }
    }

    /// Which account the lists are scoped to, by `host/login`. nil means all
    /// of them. Persisted like the repo scope, and validated on every refresh:
    /// an account logged out of between launches must not leave the app scoped
    /// to an identity it can no longer read, which would show an empty drawer
    /// that looks exactly like having nothing to do.
    public static var accountFilter: String? {
        get { defaults.string(forKey: Key.accountFilter) }
        set {
            if let newValue {
                defaults.set(newValue, forKey: Key.accountFilter)
            } else {
                defaults.removeObject(forKey: Key.accountFilter)
            }
        }
    }

    /// Which repository the update check watches. Overridable so a fork
    /// checks its own releases rather than the original's.
    public static var updateRepo: String {
        get { defaults.string(forKey: Key.updateRepo) ?? "RogelioAD/pr-radar" }
        set { defaults.set(newValue, forKey: Key.updateRepo) }
    }

    /// The newest version already announced, so one release notifies once.
    public static var notifiedUpdate: String? {
        get { defaults.string(forKey: Key.notifiedUpdate) }
        set {
            if let newValue {
                defaults.set(newValue, forKey: Key.notifiedUpdate)
            } else {
                defaults.removeObject(forKey: Key.notifiedUpdate)
            }
        }
    }

    /// Which character keeps you company, or nil for none.
    ///
    /// Stored as a string rather than an index so reordering the cast never
    /// silently changes somebody's pick. An unrecognised value — a character
    /// that existed in an older build — falls back to the default rather than
    /// to nothing, because a missing mascot looks like a bug and a different
    /// one looks like a choice.
    public static var mascot: MascotID? {
        get {
            guard let raw = defaults.string(forKey: Key.mascot) else { return .blip }
            if raw == mascotOffValue { return nil }
            return MascotID(rawValue: raw) ?? .blip
        }
        set { defaults.set(newValue?.rawValue ?? mascotOffValue, forKey: Key.mascot) }
    }

    private static let mascotOffValue = "off"

    /// The cohort whose arrival notice has already been seen, as
    /// `MascotCohort`'s raw value.
    ///
    /// The cohort rather than a boolean, so the next group of characters is
    /// news again instead of inheriting a flag set years earlier.
    /// Whether the badge's character is drawn facing the other way.
    ///
    /// Off by default: every character is drawn facing the way its artist
    /// drew it, and turning one round is a preference about where on the
    /// screen you park the badge rather than a better default.
    public static var mascotFlipped: Bool {
        get { defaults.bool(forKey: Key.mascotFlipped) }
        set { defaults.set(newValue, forKey: Key.mascotFlipped) }
    }

    public static var seenCastNotice: String? {
        get { defaults.string(forKey: Key.seenCastNotice) }
        set { defaults.set(newValue, forKey: Key.seenCastNotice) }
    }

    /// Whether the My PRs list is narrowed to stacks.
    ///
    /// A second axis rather than another `MyPRFilter` case: "show me the stack I
    /// am juggling" is a different question from "show me what is broken", and
    /// answering both at once is the useful combination.
    public static var myPRStackedOnly: Bool {
        get { defaults.bool(forKey: Key.myPRStackedOnly) }
        set { defaults.set(newValue, forKey: Key.myPRStackedOnly) }
    }

    /// Whether clearing the review queue drops the achievement banner.
    ///
    /// Defaults on, and has no UI: it fires rarely enough to be a pleasure
    /// rather than an interruption. `defaults write ... celebrate.cleared
    /// -bool false` for anyone who disagrees.
    /// Whether the widget is on the desktop at all.
    ///
    /// One switch, answered once, in the menu bar — not a condition the app
    /// re-evaluates behind you.
    ///
    /// It used to hide itself whenever nothing was waiting and you had no open
    /// pull requests, which sounds tidy and is not: the drawer collapses when
    /// you click away from it, so a widget opened to change one setting was
    /// gone again at the next poll, and the thing you most want to be able to
    /// reach vanished at the exact moment it was least in the way. Worse, it
    /// made "is it running?" and "do I have work?" the same question, so the
    /// answer to the first was always inferred from the second.
    ///
    /// Now it is on until you say otherwise and off until you say otherwise.
    /// The menu bar icon is always there either way, so turning it off cannot
    /// strand you.
    public static var widgetVisible: Bool {
        get {
            guard defaults.object(forKey: Key.widgetVisible) != nil else { return true }
            return defaults.bool(forKey: Key.widgetVisible)
        }
        set { defaults.set(newValue, forKey: Key.widgetVisible) }
    }

    public static var celebrateCleared: Bool {
        get {
            guard defaults.object(forKey: Key.celebrateCleared) != nil else { return true }
            return defaults.bool(forKey: Key.celebrateCleared)
        }
        set { defaults.set(newValue, forKey: Key.celebrateCleared) }
    }

    /// Whether something landing in a repository you work in drops a banner.
    ///
    /// On by default, and a switch rather than a silent default like
    /// `celebrateCleared` beside it, because the two have very different
    /// appetites behind them. A cleared queue happens to you a few times a
    /// month; merges happen to a team all day, and somebody on a busy monorepo
    /// is entitled to turn this off from the room rather than from a `defaults
    /// write` they would have to be told about.
    public static var announceMerges: Bool {
        get {
            guard defaults.object(forKey: Key.announceMerges) != nil else { return true }
            return defaults.bool(forKey: Key.announceMerges)
        }
        set { defaults.set(newValue, forKey: Key.announceMerges) }
    }

    /// Merges already put on screen, by `MergedPR.id`.
    ///
    /// Its own store rather than a timestamp to compare against, for the reason
    /// `MergeWatch.remembered` sets out: a high-water mark cannot tell a
    /// repository that merged nothing from one the app could not read this
    /// round, and resolving that doubt either way is wrong — forwards it goes
    /// quiet, backwards it announces an hour of somebody else's work twice.
    ///
    /// Unbounded here on purpose. It is `MergeWatch` that keeps it small, by
    /// dropping ids that have fallen out of their repository's window, and it
    /// can do that honestly where a `prefix(400)` across a set cannot.
    public static var announcedMerges: Set<String> {
        get { Set(defaults.stringArray(forKey: Key.announcedMerges) ?? []) }
        set { defaults.set(Array(newValue), forKey: Key.announcedMerges) }
    }

    /// The trophy shelf, as one JSON blob.
    ///
    /// One key rather than a key per trophy: the whole thing is rewritten on
    /// every refresh, and thirty writes to say nothing changed is twenty-nine
    /// more than the job needs. Decoding is total — a corrupt or absent value
    /// reads as an empty shelf rather than throwing, because a trophy room is
    /// not worth failing a launch over.
    public static var trophyState: TrophyState {
        get { TrophyState.decoded(from: defaults.data(forKey: Key.trophies)) }
        set { defaults.set(newValue.encoded(), forKey: Key.trophies) }
    }

    /// Which room the drawer is sitting in, or nil for the ordinary tabs.
    ///
    /// Persisted, like the selected tab, so the drawer opens on whatever you
    /// were last looking at. The tab underneath is kept as well, so leaving a
    /// room puts you back where you were rather than on the default tab.
    ///
    /// Stored as a string with an explicit "none", the way the mascot is, so
    /// that "no room" and "never asked" are different values in the store —
    /// which is what lets the old boolean be read exactly once, on the first
    /// launch after upgrading, and never consulted again.
    ///
    /// An unrecognised value reads as no room rather than as a fault: a build
    /// that drops a room should put someone back in the drawer, not strand
    /// them in a surface it can no longer draw.
    public static var drawerRoom: DrawerRoom? {
        get {
            guard let raw = defaults.string(forKey: Key.drawerRoom) else {
                return defaults.bool(forKey: Key.legacyShowingTrophies) ? .trophies : nil
            }
            return raw == noRoomValue ? nil : DrawerRoom(rawValue: raw)
        }
        set { defaults.set(newValue?.rawValue ?? noRoomValue, forKey: Key.drawerRoom) }
    }

    private static let noRoomValue = "none"

    /// Whether the drawer stays open instead of folding away when you look
    /// elsewhere.
    ///
    /// Off by default, and it has to be: the drawer is a panel that floats over
    /// whatever you are working in, and one that never closes is one that is
    /// permanently in the way of somebody who did not ask for that.
    ///
    /// What it suppresses is only the *automatic* closes — clicking away, the
    /// app losing active status, and opening a pull request. The deliberate
    /// ones all still work, because a pin that swallowed the close box would
    /// be a setting you could not get out of from the window it was holding
    /// open. See `PanelController.autoCollapse`.
    public static var drawerPinned: Bool {
        get { defaults.bool(forKey: Key.drawerPinned) }
        set { defaults.set(newValue, forKey: Key.drawerPinned) }
    }

    public static var selectedTab: DrawerTab {
        get {
            defaults.string(forKey: Key.selectedTab)
                .flatMap(DrawerTab.init(rawValue:)) ?? .reviews
        }
        set { defaults.set(newValue.rawValue, forKey: Key.selectedTab) }
    }

    public static var myPRSortOrder: MyPRSortOrder {
        get {
            defaults.string(forKey: Key.myPRSortOrder)
                .flatMap(MyPRSortOrder.init(rawValue:)) ?? .newestFirst
        }
        set { defaults.set(newValue.rawValue, forKey: Key.myPRSortOrder) }
    }

    public static var myPRFilter: MyPRFilter {
        get {
            defaults.string(forKey: Key.myPRFilter)
                .flatMap(MyPRFilter.init(rawValue:)) ?? .all
        }
        set { defaults.set(newValue.rawValue, forKey: Key.myPRFilter) }
    }

    /// Leads per repository, keyed by lowercase `owner/repo`.
    public static var leadsByRepo: [String: [String]] {
        get { defaults.dictionary(forKey: Key.leadsByRepo) as? [String: [String]] ?? [:] }
        set { defaults.set(newValue, forKey: Key.leadsByRepo) }
    }

    /// Height of the row list the user dragged the drawer to, if they have.
    /// Stored per surface: My PR rows are much taller than review rows and a
    /// trophy grid row is shorter than either, so one shared height would
    /// fight itself every time the drawer changed what it was showing.
    ///
    /// The author filter is deliberately *not* persisted: restoring one would
    /// show an empty drawer next to a non-zero badge.
    public static func drawerContentHeight(for surface: DrawerSurface) -> CGFloat? {
        let key = "\(Key.drawerContentHeight).\(surface.rawValue)"
        guard defaults.object(forKey: key) != nil else { return nil }
        let value = defaults.double(forKey: key)
        return value > 0 ? value : nil
    }

    public static func setDrawerContentHeight(_ height: CGFloat?, for surface: DrawerSurface) {
        let key = "\(Key.drawerContentHeight).\(surface.rawValue)"
        if let height {
            defaults.set(Double(height), forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }

    // MARK: - Automatic review

    /// Whether PR Radar reviews the PRs waiting on you by itself.
    ///
    /// Off until asked, and inert without `reviewSkill` — the header toggle
    /// sends you to Settings rather than turning on a feature that has nothing
    /// to run.
    public static var autoReview: Bool {
        get { defaults.bool(forKey: Key.reviewAuto) }
        set { defaults.set(newValue, forKey: Key.reviewAuto) }
    }

    /// Why automatic review switched itself off, kept so the answer outlives
    /// the launch it was decided in.
    ///
    /// Stored rather than held in memory because the whole point of the rule
    /// that writes it is that it fires unattended: a Mac left running overnight
    /// is also a Mac that gets restarted, and the switch being off is the part
    /// that survives. Cleared by switching the feature back on.
    public static var autoReviewStopped: String? {
        get { defaults.string(forKey: Key.reviewStopped) }
        set {
            let trimmed = newValue?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let trimmed, !trimmed.isEmpty {
                defaults.set(trimmed, forKey: Key.reviewStopped)
            } else {
                defaults.removeObject(forKey: Key.reviewStopped)
            }
        }
    }

    /// The review skill to run, as the user types it — `/my-review`.
    ///
    /// Deliberately not hardcoded and deliberately not a picker: which review
    /// skill a developer has is theirs, and a list here would go stale the
    /// first time they installed another one.
    ///
    /// It also has to be one they *wrote for this*. An ordinary interactive
    /// review skill — `/code-review` among them — asks questions, posts on its
    /// own account and answers in prose, and headless there means a quarter of
    /// an hour of nothing followed by a timeout. The field says so.
    public static var reviewSkill: String? {
        get { defaults.string(forKey: Key.reviewSkill) }
        set {
            if let newValue { defaults.set(newValue, forKey: Key.reviewSkill) }
            else { defaults.removeObject(forKey: Key.reviewSkill) }
        }
    }

    /// A `claude` binary named by hand, for a setup neither the candidate list
    /// nor the login shell turns up.
    ///
    /// Worth having because the failure it answers is total and silent: the
    /// room says "Claude Code is not installed" and there is nothing the
    /// developer can do about it from inside the app, however plainly they can
    /// see the binary in their own terminal.
    public static var claudePath: String? {
        get { defaults.string(forKey: Key.claudePath) }
        set {
            let trimmed = newValue?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let trimmed, !trimmed.isEmpty { defaults.set(trimmed, forKey: Key.claudePath) }
            else { defaults.removeObject(forKey: Key.claudePath) }
        }
    }

    /// How much of a finished review goes out without being looked at.
    ///
    /// Superseded the old `review.autoPost` boolean, which is still read once
    /// so that anyone who had turned posting off does not silently get it back
    /// on: off meant "let me see it first", which is exactly `.curated`.
    ///
    /// An unrecognised value reads as `.curated` rather than `.automatic`. A
    /// build that cannot understand the stored mode must not resolve that
    /// doubt by posting to somebody's pull request.
    public static var reviewMode: AutoReviewMode {
        get {
            if let raw = defaults.string(forKey: Key.reviewMode) {
                return AutoReviewMode(rawValue: raw) ?? .curated
            }
            guard defaults.object(forKey: Key.reviewAutoPost) != nil else { return .automatic }
            return defaults.bool(forKey: Key.reviewAutoPost) ? .automatic : .curated
        }
        set { defaults.set(newValue.rawValue, forKey: Key.reviewMode) }
    }

    /// The repositories automatic review is allowed to touch, as `owner/name`.
    ///
    /// An allowlist rather than a blocklist, because the failure modes are not
    /// symmetric: forgetting to add a repo costs a review that did not happen,
    /// and forgetting to block one costs a comment on a stranger's PR.
    public static var reviewRepos: [String] {
        get { defaults.stringArray(forKey: Key.reviewRepos) ?? [] }
        set { defaults.set(newValue, forKey: Key.reviewRepos) }
    }

    /// Where the user's clones live, so a review has code to read.
    public static var reviewWorkspace: String? {
        get { defaults.string(forKey: Key.reviewWorkspace) }
        set {
            if let newValue { defaults.set(newValue, forKey: Key.reviewWorkspace) }
            else { defaults.removeObject(forKey: Key.reviewWorkspace) }
        }
    }

    /// An explicit model for the review session, or nil to let the CLI choose.
    public static var reviewModel: String? {
        get { defaults.string(forKey: Key.reviewModel) }
        set {
            if let newValue { defaults.set(newValue, forKey: Key.reviewModel) }
            else { defaults.removeObject(forKey: Key.reviewModel) }
        }
    }

    /// The ceiling on one review, in dollars. Zero means no ceiling, which is
    /// a choice rather than a default.
    ///
    /// Ten, because the first real measurement of this was $3.89 for one review
    /// of one pull request — and the fifty cents it defaulted to before that
    /// was not a cautious ceiling, it was a guarantee of failure. Every review
    /// died partway through, exited non-zero, and reported nothing useful. A
    /// cap is worth having; a cap below the cost of the thing it caps is just a
    /// slow way of turning the feature off.
    public static var reviewBudget: Double {
        get {
            guard defaults.object(forKey: Key.reviewBudget) != nil else { return 10 }
            return defaults.double(forKey: Key.reviewBudget)
        }
        set { defaults.set(newValue, forKey: Key.reviewBudget) }
    }

    /// How many reviews may *start* in any rolling hour. Zero means no cap.
    ///
    /// Six, which is what it was when it was hardcoded — the point of surfacing
    /// it is not a better default but a visible one. A row that says "hourly
    /// limit reached" is naming a number, and a number nobody can see or change
    /// reads as the feature having quietly broken.
    ///
    /// Counted from the moment a review *starts*, so a run that fails still
    /// spends its slot. That is the honest accounting — a failed review costs
    /// the same tokens as one that worked — but it does mean a broken setup
    /// burns the hour twice as fast as it looks like it should.
    public static var reviewMaxPerHour: Int {
        get {
            guard defaults.object(forKey: Key.reviewMaxPerHour) != nil else { return 6 }
            return max(0, defaults.integer(forKey: Key.reviewMaxPerHour))
        }
        set { defaults.set(max(0, newValue), forKey: Key.reviewMaxPerHour) }
    }

    /// Every automatic review the app remembers, as one JSON blob — the same
    /// shape, and for the same reason, as `trophyState`.
    public static var autoReviewLog: AutoReviewLog {
        get { AutoReviewLog.decoded(from: defaults.data(forKey: Key.reviewLog)) }
        set { defaults.set(newValue.encoded(), forKey: Key.reviewLog) }
    }

    /// Whether reviews keep their session and re-review when the head moves.
    /// Off by default: it keeps sessions on disk and runs more reviews.
    public static var persistentSessions: Bool {
        get { defaults.bool(forKey: Key.persistentSessions) }
        set { defaults.set(newValue, forKey: Key.persistentSessions) }
    }

    /// The Claude session behind each reviewed pull request, so a re-review can
    /// resume it.
    public static var reviewSessions: ReviewSessions {
        get { ReviewSessions.decoded(from: defaults.data(forKey: Key.reviewSessions)) }
        set { defaults.set(newValue.encoded(), forKey: Key.reviewSessions) }
    }

    /// Whether somebody commenting on one of your own pull requests is worth a
    /// banner.
    ///
    /// On by default. The row has always carried the count and the count has
    /// always been the wrong unit for this: it says there is post, never that
    /// something has just arrived.
    public static var notifyComments: Bool {
        get {
            guard defaults.object(forKey: Key.notifyComments) != nil else { return true }
            return defaults.bool(forKey: Key.notifyComments)
        }
        set { defaults.set(newValue, forKey: Key.notifyComments) }
    }

    /// Whether a machine counts.
    ///
    /// On by default, and a separate switch rather than folded into the one
    /// above, because the two are genuinely different appetites: bots are most
    /// of the volume on a busy repo and also most of what there is to answer.
    /// Somebody who wants the humans and not the robots can have that without
    /// turning the feature off.
    public static var notifyBotComments: Bool {
        get {
            guard defaults.object(forKey: Key.notifyBotComments) != nil else { return true }
            return defaults.bool(forKey: Key.notifyBotComments)
        }
        set { defaults.set(newValue, forKey: Key.notifyBotComments) }
    }

    /// Comments already announced, by `PRComment.id`.
    ///
    /// Its own store rather than sharing `seenPings`, so that clearing one
    /// cannot silence the other — and because they fill at very different
    /// rates: a busy pull request produces more comments in a morning than you
    /// get review requests in a month, and one shared 400-entry window would
    /// let the comments evict the pings.
    ///
    /// Ordered rather than a bare set, and trimmed by `SeenKeys` rather than
    /// here — see that type for why the *choice* of what to evict is the whole
    /// of this store's correctness. An order written into the plist also means
    /// the queue survives a relaunch, which a set reconstructed from an array
    /// never did.
    public static var seenComments: SeenKeys {
        get { SeenKeys(defaults.stringArray(forKey: Key.seenComments) ?? [], cap: 600) }
        set { defaults.set(newValue.keys, forKey: Key.seenComments) }
    }

    // MARK: - The plain-English lens

    /// Whether the drawer is currently showing plain-English readings.
    ///
    /// Persisted, unlike most view state, because it is a statement about how
    /// somebody reads rather than about this minute: a developer who wants
    /// review language unpacked wants it unpacked tomorrow too, and a lens that
    /// switched itself off at every launch would be a setting pretending to be
    /// a toggle.
    public static var lensOn: Bool {
        get { defaults.bool(forKey: Key.lensOn) }
        set { defaults.set(newValue, forKey: Key.lensOn) }
    }

    /// The model that does the rewriting.
    ///
    /// Haiku by default, and this is the one place in the app where the cheap
    /// model is also the right one. Reviewing is judgement and resolving was
    /// surgery; this is a mechanical transformation of a paragraph with no code
    /// to read and no decision to make. Paying Opus prices to simplify a
    /// sentence would be the kind of cost nobody notices until the month's bill.
    public static var lensModel: String {
        get { defaults.string(forKey: Key.lensModel) ?? "claude-haiku-4-5-20251001" }
        set {
            let trimmed = newValue.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { defaults.removeObject(forKey: Key.lensModel) }
            else { defaults.set(trimmed, forKey: Key.lensModel) }
        }
    }

    /// The ceiling on one lens run, in dollars. Zero means no ceiling.
    ///
    /// Low on purpose, and low in a way the other two budgets are not: a run
    /// here is a few thousand tokens through the cheapest model, so a ceiling
    /// of one dollar is roughly a hundred times what a batch should cost. It is
    /// here to catch a runaway, not to ration a feature.
    public static var lensBudget: Double {
        get {
            guard defaults.object(forKey: Key.lensBudget) != nil else { return 1 }
            return defaults.double(forKey: Key.lensBudget)
        }
        set { defaults.set(max(0, newValue), forKey: Key.lensBudget) }
    }

    /// The readings themselves.
    ///
    /// Persisted because they are expensive to make and never go stale: a
    /// reading is keyed by a hash of its source text, so the only thing that
    /// invalidates one is the text changing, and changed text keys elsewhere.
    /// Carrying them across a relaunch means the lens comes back instantly on
    /// everything already read, and costs nothing to do so.
    public static var lensStore: LensStore {
        get { LensStore.decoded(from: defaults.data(forKey: Key.lensStore)) }
        set { defaults.set(newValue.encoded(), forKey: Key.lensStore) }
    }

    // MARK: - Retired settings

    /// Clears what removed features left behind.
    ///
    /// Worth doing rather than leaving orphaned, because not all of these are
    /// flags. `resolve.log` held every run's table — drafted replies, shas,
    /// failure text — and `list.opened` held a date per pull request. Both are
    /// somebody's record of their own work, sitting in a plist no code reads
    /// any more.
    ///
    /// **Resolve** ran a skill against your own pull requests, in your own
    /// checkout. It went because the thing it saved was never the slow part:
    /// the pre-commit hook it had to sit through is the same hook you sit
    /// through, so the run cost what doing it by hand costs and spent money on
    /// top.
    ///
    /// **Opened** put an `opened 3h ago` chip on a row you had clicked into,
    /// with a *Not mine* button to take it off again. It went because neither
    /// half said what it meant: the chip recorded the weakest fact the app had
    /// — that a browser was opened — and the button was named for the reason
    /// you might press it rather than the one thing it did, which was clear
    /// the chip.
    ///
    /// Called once per launch. A no-op on a machine that never ran either
    /// feature, and `removeObject` on an absent key is free.
    public static func clearRetiredKeys() {
        for key in ["resolve.skill", "resolve.mode", "resolve.repos",
                    "resolve.outOfScope", "resolve.pending", "resolve.gates",
                    "resolve.budget", "resolve.timeoutMinutes", "resolve.log",
                    "list.opened"] {
            defaults.removeObject(forKey: key)
        }
    }

    /// Review requests already announced, by `ReviewItem.pingKey`.
    ///
    /// Kept from growing without bound across months of use, and kept in order
    /// for the same reason `seenComments` is: the ceiling is only safe if what
    /// it drops is something no longer being asked of you.
    public static var seenPings: SeenKeys {
        get { SeenKeys(defaults.stringArray(forKey: Key.seenPings) ?? [], cap: 400) }
        set { defaults.set(newValue.keys, forKey: Key.seenPings) }
    }
}
