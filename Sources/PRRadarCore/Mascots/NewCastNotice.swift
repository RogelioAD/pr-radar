import Foundation

/// The one-off strip that says a cohort of characters has arrived.
///
/// Its whole job is to be seen once and then stop. A banner that comes back
/// every time the drawer opens is not an announcement, it is an advert — and
/// this one sits above the list somebody opened the drawer to read.
///
/// It was tied to October when the Halloween four were seasonal. They are
/// permanent now, so the month has nothing to do with it: what it announces
/// is the newest cohort this build ships, once, to whoever has not seen it.
/// Adding a fifth cohort makes it news again with no code here changing.
public enum NewCastNotice {

    /// The cohort a build announces: the last built-in one the cast declares.
    ///
    /// Read off `MascotCohort.shown` rather than written down, so the day a
    /// cohort is appended this follows it. `custom` is never announced — a
    /// fork's own characters are not news to the fork that wrote them, and a
    /// hidden one is never announced either: a banner pointing at a shelf the
    /// room does not draw is an advert for something that is not there.
    public static var cohort: MascotCohort? {
        MascotCohort.shown.last { $0 != .custom && !Mascot.cohort($0).isEmpty }
    }

    /// Who the banner is showing.
    public static var visitors: [MascotID] {
        guard let cohort else { return [] }
        return Mascot.cohort(cohort).map(\.id)
    }

    /// Whether to show it. `acknowledged` is the cohort already dismissed.
    ///
    /// A dismissal naming a cohort this build does not have is read as having
    /// seen everything, rather than as having seen nothing. It means the last
    /// banner somebody dismissed was for a shelf that has since been taken out
    /// — so the newest cohort here is one they were shown *before* it, and
    /// announcing an older group because its successor was removed is not news,
    /// it is the advert this type exists to avoid.
    public static func shouldShow(acknowledged: String?) -> Bool {
        guard let cohort else { return false }
        guard let acknowledged else { return true }
        guard let seen = MascotCohort(rawValue: acknowledged) else { return false }
        return seen != cohort
    }

    /// What dismissing it records.
    public static var acknowledgement: String? { cohort?.rawValue }

    /// The heading. The cohort's own line if it has one, otherwise its title
    /// — which is what the room calls it, so by default the banner and the
    /// shelf it points at agree.
    ///
    /// A shelf that supplies a `callToArms` is deliberately breaking that
    /// agreement: the banner is a one-off announcement and the shelf heading
    /// is a label somebody reads every time they open the room, and a joke
    /// wears out at very different rates in those two places.
    public static var headline: String {
        cohort?.callToArms ?? cohort?.title ?? "New mascots"
    }

    /// The whole strip, read out.
    ///
    /// Built here rather than in the view because the heading is no longer
    /// guaranteed to be a noun phrase. "Marvel" wants a colon after it and
    /// "To me, my PRs!" very much does not — a label that says
    /// "To me, my PRs!: Spidey, Symbiote and six others" is not something
    /// anybody should have to hear.
    public static func announcement(_ ids: [MascotID]) -> String {
        let lead = headline.last.map { ".!?:".contains($0) } == true
            ? headline : headline + ":"
        return "\(lead) \(names(ids)). Pick one in the mascot room."
    }

    /// "Boo, Flit, Gourd and Rattle" — an Oxford-less list, because it is a
    /// caption rather than prose.
    public static func names(_ ids: [MascotID]) -> String {
        let names = ids.map { Mascot.named($0).name }
        guard let last = names.last else { return "" }
        guard names.count > 1 else { return last }
        return names.dropLast().joined(separator: ", ") + " and " + last
    }
}
