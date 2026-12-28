#if DEBUG
import Foundation
import SwiftData

/// Fills an empty app with a realistic week, for filming. Debug builds only.
///
/// Add `-demoData` under Scheme → Run → Arguments, delete the app from the
/// simulator, then run. It only loads when there's no history yet.
enum DemoData {
    static func loadIfNeeded(into context: ModelContext) {
        guard ProcessInfo.processInfo.arguments.contains("-demoData") else { return }
        let logs = (try? context.fetchCount(FetchDescriptor<DrinkLog>())) ?? 0
        let visits = (try? context.fetchCount(FetchDescriptor<CafeVisit>())) ?? 0
        guard logs == 0, visits == 0 else { return }

        let drinks = (try? context.fetch(FetchDescriptor<CoffeeDrink>())) ?? []
        let byName = Dictionary(drinks.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        // A week of mornings and the odd afternoon cup (none today, so Today starts fresh).
        let week: [[(String, Int)]] = [
            [("Cortado", 8), ("Pour Over", 14)],
            [("Flat White", 9)],
            [("Cortado", 7), ("Americano", 13)],
            [("Cappuccino", 8)],
            [("Cortado", 9), ("Espresso", 15)],
            [("French Press", 10)],
            [("Flat White", 8), ("Cold Brew", 13)],
        ]
        for (offset, day) in week.enumerated() {
            guard let date = calendar.date(byAdding: .day, value: -(offset + 1), to: today) else { continue }
            for (name, hour) in day {
                guard let drink = byName[name], let time = calendar.date(byAdding: .hour, value: hour, to: date) else { continue }
                context.insert(DrinkLog(name: drink.name, caffeine: drink.caffeine, calories: drink.calories, date: time))
                drink.timesHad += 1
                drink.lastHad = max(drink.lastHad ?? .distantPast, time)
            }
        }
        byName["Cortado"]?.isFavorite = true
        byName["Flat White"]?.isFavorite = true

        let day: TimeInterval = 86_400
        context.insert(CafeVisit(cafe: "Sunrise Coffee", city: "Las Vegas, NV", drink: "Cortado", rating: 5,
                                 notes: "Silky milk, chocolatey shot.", date: .now - day * 2))
        context.insert(CafeVisit(cafe: "Mothership Coffee", city: "Henderson, NV", drink: "Pour Over", rating: 4,
                                 notes: "Kenyan on the V60, bright and juicy.", date: .now - day * 6))
        context.insert(CafeVisit(cafe: "Vesta Coffee", city: "Las Vegas, NV", drink: "Flat White", rating: 4,
                                 notes: "Great texture, a little hot.", date: .now - day * 11))
        context.insert(CafeVisit(cafe: "PublicUs", city: "Las Vegas, NV", drink: "Cold Brew", rating: 3,
                                 date: .now - day * 19))

        context.insert(Bean(name: "Huila", roaster: "Onyx", origin: "Colombia", process: "Washed", roast: .light,
                            roastDate: .now - day * 9, rating: 4, notes: "Red apple, caramel."))
        context.insert(Bean(name: "Guji", roaster: "Counter Culture", origin: "Ethiopia", process: "Natural", roast: .light,
                            roastDate: .now - day * 4, notes: "Blueberry, jasmine."))
        context.insert(Bean(name: "Hometown Blend", roaster: "Mothership", origin: "Brazil, Guatemala", process: "Washed",
                            roast: .medium, roastDate: .now - day * 34, rating: 3, isOpen: false))
        try? context.save()
    }
}
#endif
