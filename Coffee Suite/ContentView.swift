import SwiftUI
import SwiftData

struct ContentView: View {
    @SceneStorage("page") private var page: Page = .today
    @State private var dial = DialController()

    @Environment(\.modelContext) private var modelContext
    /// Bumped when the starter menu changes, so pre-release installs pick up the new one.
    @AppStorage("seededMenuVersion") private var seededMenuVersion = 0
    private let currentMenuVersion = 2

    var body: some View {
        DialNavigator(selection: $page, isEnabled: dial.isEnabled) {
            Group {
                switch page {
                case .today: TodayView()
                case .menu: MenuView()
                case .brew: BrewView()
                case .journal: JournalView()
                case .beans: BeansView()
                case .settings: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .paperBackground()
        }
        .environment(dial)
        .task { seedMenuIfNeeded() }
    }

    /// Seeds the starter menu only into an empty store. A pre-release install that
    /// still has the first, untouched starter menu gets the classic one instead.
    private func seedMenuIfNeeded() {
        guard seededMenuVersion < currentMenuVersion else { return }
        let existing = (try? modelContext.fetch(FetchDescriptor<CoffeeDrink>())) ?? []

        if seededMenuVersion == 0 && existing.isEmpty {
            CoffeeDrink.starterMenu().forEach(modelContext.insert)
        } else if seededMenuVersion < 2 || UserDefaults.standard.bool(forKey: "didSeedMenu") {
            // Replace the old café-chain menu from the first MVP build.
            existing.forEach(modelContext.delete)
            CoffeeDrink.starterMenu().forEach(modelContext.insert)
            UserDefaults.standard.removeObject(forKey: "pickName")
        }
        try? modelContext.save()
        seededMenuVersion = currentMenuVersion
    }
}

#Preview {
    ContentView()
        .modelContainer(PreviewData.container)
}
