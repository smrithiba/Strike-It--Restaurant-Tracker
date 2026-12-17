import Foundation

/// The matchbook cover and stripe pairs, by name; the screens turn names into colors
/// (matchbook-display, "Matchbook color is a palette entry").
public struct MatchbookPalette: Sendable {
    public enum Cover: Sendable {
        case red, yellow, mint, periwinkle, pink, cream
    }

    public enum Stripe: Sendable {
        case yellow, red, ink, pink, green
    }

    public struct Entry: Hashable, Sendable {
        /// Stored with each restaurant.
        public var number: Int
        public var cover: Cover
        public var stripe: Stripe

        public init(number: Int, cover: Cover, stripe: Stripe) {
            self.number = number
            self.cover = cover
            self.stripe = stripe
        }
    }

    public var entries: [Entry]
    /// Retired entry number to the number that replaces it.
    public var replacements: [Int: Int]

    public init(entries: [Entry], replacements: [Int: Int] = [:]) {
        self.entries = entries
        self.replacements = replacements
    }

    /// Numbers are stored and synced: add new entries at the end and never renumber. To retire
    /// one, keep it in `entries` and map its number in `replacements`.
    public static let current = MatchbookPalette(
        entries: [
            Entry(number: 1, cover: .red, stripe: .yellow),
            Entry(number: 2, cover: .yellow, stripe: .red),
            Entry(number: 3, cover: .yellow, stripe: .ink),
            Entry(number: 4, cover: .mint, stripe: .pink),
            Entry(number: 5, cover: .mint, stripe: .ink),
            Entry(number: 6, cover: .periwinkle, stripe: .red),
            Entry(number: 7, cover: .periwinkle, stripe: .yellow),
            Entry(number: 8, cover: .pink, stripe: .green),
            Entry(number: 9, cover: .cream, stripe: .green),
            Entry(number: 10, cover: .cream, stripe: .red),
        ],
        replacements: [:])

    /// The entry a restaurant storing `number` shows, following any retirement. Nil for a number
    /// the palette doesn't have.
    public func entry(for number: Int) -> Entry? {
        var shown = number
        var seen: Set<Int> = []
        while let replacement = replacements[shown], seen.insert(shown).inserted {
            shown = replacement
        }
        return entries.first { $0.number == shown }
    }

    /// The entry number for a matchbook new to `bowl`, given the stored numbers of the restaurants
    /// already in it: the one used least whose cover the bowl doesn't skip, ties to the earliest
    /// (matchbook-display, "Picking a matchbook's color").
    public func pickEntry(for bowl: BowlRecord, existing: [Int]) -> Int {
        let skipped = bowl.startingKey.flatMap(StartingBowl.init(rawValue:))?.skippedCover
        var uses: [Int: Int] = [:]
        for number in existing {
            if let shown = entry(for: number) {
                uses[shown.number, default: 0] += 1
            }
        }
        let allowed = entries.filter { replacements[$0.number] == nil && $0.cover != skipped }
        let picked = allowed.min {
            (uses[$0.number, default: 0], $0.number) < (uses[$1.number, default: 0], $1.number)
        }
        // Every bowl skips at most one cover, so there is always an entry left.
        return picked!.number
    }
}

extension StartingBowl {
    /// The cover color too close to the bowl's own. Drinks' is its drink.
    var skippedCover: MatchbookPalette.Cover? {
        switch self {
        case .cafe: .mint
        case .dinner: .red
        case .fastCasual: nil
        case .bakery: .yellow
        case .dessert: .pink
        case .drinks: .periwinkle
        }
    }
}
