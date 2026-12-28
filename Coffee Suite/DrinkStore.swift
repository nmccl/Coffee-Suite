import Foundation
import SwiftData

/// Logging shared by Today and the Menu.
extension ModelContext {
    /// Logs a drink for now and updates its history.
    func logDrink(_ drink: CoffeeDrink) {
        insert(DrinkLog(name: drink.name, caffeine: drink.caffeine, calories: drink.calories))
        drink.timesHad += 1
        drink.lastHad = .now
        try? save()
    }

    /// Today's most recent log of this drink, if any.
    func todaysLog(of drink: CoffeeDrink) -> DrinkLog? {
        let name = drink.name
        let start = Calendar.current.startOfDay(for: .now)
        var descriptor = FetchDescriptor<DrinkLog>(
            predicate: #Predicate { $0.name == name && $0.date >= start },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return (try? fetch(descriptor))?.first
    }

    /// Removes today's log of this drink and rolls back its history.
    func undoTodaysLog(of drink: CoffeeDrink) {
        guard let entry = todaysLog(of: drink) else { return }
        delete(entry)
        drink.timesHad = max(drink.timesHad - 1, 0)

        // Point lastHad at the previous time it was logged, if any.
        let name = drink.name
        let removedDate = entry.date
        var previous = FetchDescriptor<DrinkLog>(
            predicate: #Predicate { $0.name == name && $0.date < removedDate },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        previous.fetchLimit = 1
        drink.lastHad = (try? fetch(previous))?.first?.date
        try? save()
    }

    /// Average café rating per drink name (lowercased), from the journal.
    func journalRatings() -> [String: Double] {
        let visits = (try? fetch(FetchDescriptor<CafeVisit>())) ?? []
        let rated = visits.filter { $0.rating > 0 && !$0.drink.isEmpty }
        let groups = Dictionary(grouping: rated) { $0.drink.lowercased().trimmingCharacters(in: .whitespaces) }
        return groups.mapValues { visits in
            Double(visits.reduce(0) { $0 + $1.rating }) / Double(visits.count)
        }
    }
}
