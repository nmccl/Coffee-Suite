import SwiftUI
import SwiftData

@main struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .foregroundStyle(Palette.ink)
                .tint(Palette.ink)
        }
        .modelContainer(for: [CoffeeDrink.self, DrinkLog.self, CafeVisit.self, Bean.self])
    }
}
