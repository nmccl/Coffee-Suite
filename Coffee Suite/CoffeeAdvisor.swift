import Foundation

/// Picks today's drink from the menu.
///
/// Each drink gets a weight from favorites, how often you order it and how recently
/// you had it (to keep things varied). Late in the day, or close to your caffeine limit,
/// lighter drinks are favored. A seeded random pick keeps the recommendation stable
/// for the whole day, while `shuffle` asks for another option.
enum CoffeeAdvisor {
    struct Context {
        var date: Date = .now
        var caffeineToday = 0
        var caffeineLimit = 400
        var cutoffHour = 14

        var isPastCutoff: Bool {
            Calendar.current.component(.hour, from: date) >= cutoffHour
        }
    }

    /// Drinks at or under this many milligrams count as "light".
    static let lightCaffeine = 100

    static func recommend(from drinks: [CoffeeDrink], context: Context, shuffle: Int = 0) -> CoffeeDrink? {
        guard !drinks.isEmpty else { return nil }

        // Stable order so the same seed always yields the same pick.
        let ordered = drinks.sorted { $0.name < $1.name }
        let weights = ordered.map { weight(for: $0, context: context) }
        let total = weights.reduce(0, +)

        let day = Int(Calendar.current.startOfDay(for: context.date).timeIntervalSince1970 / 86_400)
        var rng = SeededGenerator(seed: UInt64(day) &* 31 &+ UInt64(shuffle) &* 7919)

        var roll = Double.random(in: 0..<total, using: &rng)
        for (drink, weight) in zip(ordered, weights) {
            if roll < weight { return drink }
            roll -= weight
        }
        return ordered.last
    }

    static func weight(for drink: CoffeeDrink, context: Context) -> Double {
        var weight = 1.0
        if drink.isFavorite { weight += 2.5 }
        weight += Double(min(drink.timesHad, 12)) * 0.25

        if let days = daysSinceLastHad(drink, on: context.date) {
            if days < 1 { weight *= 0.2 } else if days < 2 { weight *= 0.6 }
        }

        // Steer toward lighter drinks after the cutoff or when near the daily limit.
        if context.isPastCutoff {
            weight *= drink.caffeine <= lightCaffeine ? 2 : 0.25
        }
        if context.caffeineToday + drink.caffeine > context.caffeineLimit {
            weight *= 0.1
        }
        return max(weight, 0.05)
    }

    static func daysSinceLastHad(_ drink: CoffeeDrink, on date: Date) -> Int? {
        guard let last = drink.lastHad else { return nil }
        let calendar = Calendar.current
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: last), to: calendar.startOfDay(for: date)).day
    }

    static func reason(for drink: CoffeeDrink, context: Context) -> String {
        let days = daysSinceLastHad(drink, on: context.date)

        if context.isPastCutoff && drink.caffeine <= lightCaffeine {
            return "lighter on caffeine for the afternoon"
        }
        if drink.isFavorite, let days, days >= 3 {
            return "a favorite, last had \(days) days ago"
        }
        if drink.isFavorite { return "one of your favorites" }
        if drink.timesHad >= 3 { return "your usual, had \(drink.timesHad) times" }
        if drink.timesHad == 0 { return "something new to try" }
        return "a change of pace"
    }
}

/// SplitMix64, a small deterministic generator for the daily pick.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
