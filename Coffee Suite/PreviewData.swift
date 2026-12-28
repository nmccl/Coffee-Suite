import Foundation
import SwiftData

/// In-memory store with the starter menu and a little history, for previews.
enum PreviewData {
    static let container: ModelContainer = {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        // Previews only; a failure here should be loud.
        let container = try! ModelContainer(
            for: CoffeeDrink.self, DrinkLog.self, CafeVisit.self, Bean.self,
            configurations: configuration
        )
        let context = container.mainContext
        CoffeeDrink.starterMenu().forEach(context.insert)

        let day: TimeInterval = 86_400
        context.insert(CafeVisit(cafe: "Sunrise Coffee", city: "Las Vegas, NV", drink: "Cortado", rating: 5,
                                 notes: "Silky milk, chocolatey shot.", date: .now - day * 2))
        context.insert(CafeVisit(cafe: "Mothership Coffee", city: "Henderson, NV", drink: "Pour Over", rating: 4,
                                 notes: "Kenyan, bright and juicy.", date: .now - day * 9))
        context.insert(Bean(name: "Huila", roaster: "Onyx", origin: "Colombia", process: "Washed", roast: .light,
                            roastDate: .now - day * 11, rating: 4, notes: "Red apple, caramel."))
        context.insert(Bean(name: "Yirgacheffe", roaster: "Counter Culture", origin: "Ethiopia", process: "Natural",
                            roast: .light, roastDate: .now - day * 30, rating: 5, isOpen: false))
        return container
    }()
}
