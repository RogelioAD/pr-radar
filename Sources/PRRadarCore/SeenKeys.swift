import Foundation

/// What has already been announced, in the order it was announced.
///
/// Every "notify me once" store in the app is a set of keys with a ceiling on
/// it, because a set that only grows is a plist that only grows. The ceiling is
/// the easy half. **Which entries it drops is the half that decides whether the
/// feature works at all**, and a `Set` cannot answer it: a set has no order, so
/// trimming one evicts by hash position — an entry chosen at random, and the
/// same entry on every save, because a seeded hash is stable within a run.
///
/// An arbitrary eviction is only harmless if the key it takes is dead. Take a
/// live one — an approval still sitting on a pull request still open — and the
/// next poll finds it missing, announces it, saves, evicts it again, and the
/// banner returns every minute for as long as the pull request stays open. That
/// is not a cache going cold. It is the one bug this store exists to prevent,
/// arriving on a timer.
///
/// So this keeps an order, and promises something stronger than a ceiling:
/// **anything handed to `remember` survives the save.** Callers hand over
/// everything currently visible, not just what they fired about, which makes
/// the promise the one that matters — a key can only be evicted once the thing
/// it names is no longer in the feed, and a key that is no longer in the feed
/// can no longer be announced. Eviction therefore stops being able to cause a
/// notification, whatever the ceiling is and however full the store gets.
public struct SeenKeys: Equatable, Sendable {

    /// Oldest first; the tail is the most recent round.
    public private(set) var keys: [String]

    /// How many keys to keep. Treated as a target rather than a hard limit:
    /// the live-key promise wins where the two disagree, which can only happen
    /// when a single round is itself larger than the ceiling.
    public let cap: Int

    private var index: Set<String>

    public init(_ keys: [String] = [], cap: Int) {
        var order: [String] = []
        var index: Set<String> = []
        for key in keys where index.insert(key).inserted { order.append(key) }
        self.keys = order
        self.index = index
        self.cap = max(1, cap)
    }

    public var isEmpty: Bool { keys.isEmpty }
    public var count: Int { keys.count }

    public func contains(_ key: String) -> Bool { index.contains(key) }

    /// Records this round's keys and trims the oldest dead ones to fit.
    ///
    /// Keys already known are moved to the tail rather than left where they
    /// were. A comment on a long-lived pull request is visible on every poll
    /// for weeks; remembering it once and never touching it again would let it
    /// drift to the front of the queue and be evicted while still on screen,
    /// which is the same bug by a slower route.
    public mutating func remember(_ incoming: [String]) {
        var round: [String] = []
        var live: Set<String> = []
        for key in incoming where live.insert(key).inserted { round.append(key) }

        var kept = keys.filter { !live.contains($0) }
        kept.append(contentsOf: round)

        // Never trim into the round just remembered: it sits at the tail, and
        // the floor keeps the cut above it.
        let ceiling = max(cap, round.count)
        if kept.count > ceiling { kept.removeFirst(kept.count - ceiling) }

        keys = kept
        index = Set(kept)
    }
}
