import Foundation
import SwiftData

// MARK: - Vessels

/// What the drink is served in. Each vessel has its own silhouette in the cup drawing.
enum Vessel: String, Codable, CaseIterable, Identifiable {
    case demitasse, gibraltar, smallCup, cup, mug, tallGlass

    var id: String { rawValue }

    var title: String {
        switch self {
        case .demitasse: "Demitasse"
        case .gibraltar: "Gibraltar"
        case .smallCup: "6 oz Cup"
        case .cup: "10 oz Cup"
        case .mug: "Mug"
        case .tallGlass: "Tall Glass"
        }
    }

    /// Fluid ounces to the rim.
    var capacity: Double {
        switch self {
        case .demitasse: 3
        case .gibraltar: 4.5
        case .smallCup: 6
        case .cup: 10
        case .mug: 12
        case .tallGlass: 16
        }
    }
}

// MARK: - Ingredients

/// One ingredient in a drink, stacked bottom to top in the cup.
enum LayerKind: String, Codable, CaseIterable, Identifiable {
    case espresso, ristretto, brewed, frenchPress, moka, coldBrew, water
    case milk, skimMilk, oatMilk, halfAndHalf, foam, syrup

    var id: String { rawValue }

    enum Unit { case shots, pumps, ounces }

    var unit: Unit {
        switch self {
        case .espresso, .ristretto: .shots
        case .syrup: .pumps
        default: .ounces
        }
    }

    var title: String {
        switch self {
        case .espresso: "espresso"
        case .ristretto: "ristretto"
        case .brewed: "brewed coffee"
        case .frenchPress: "french press"
        case .moka: "moka coffee"
        case .coldBrew: "cold brew"
        case .water: "hot water"
        case .milk: "whole milk"
        case .skimMilk: "skim milk"
        case .oatMilk: "oat milk"
        case .halfAndHalf: "half & half"
        case .foam: "milk foam"
        case .syrup: "syrup"
        }
    }

    /// Fluid ounces per unit, so layers can be drawn to scale.
    var ouncesPerUnit: Double {
        switch self {
        case .espresso: 1
        case .ristretto: 0.75
        case .syrup: 0.25
        default: 1
        }
    }

    /// Approximate kcal per unit.
    ///
    /// Based on USDA FoodData Central: espresso 9 kcal/100 g, brewed coffee 1 kcal/100 g,
    /// whole milk 149 kcal/cup, nonfat milk 83 kcal/cup, half & half 315 kcal/cup.
    /// Oat milk follows a typical unsweetened barista oat milk (about 120 kcal/cup).
    /// Foam is milk stretched to about 2.5× its volume. A syrup pump is about 20 kcal.
    var caloriesPerUnit: Double {
        switch self {
        case .espresso: 2.7
        case .ristretto: 2
        case .brewed, .frenchPress, .coldBrew: 0.3
        case .moka: 2
        case .water: 0
        case .milk: 18.6
        case .skimMilk: 10.4
        case .oatMilk: 15
        case .halfAndHalf: 39.4
        case .foam: 7.4
        case .syrup: 20
        }
    }

    /// Approximate caffeine in mg per unit.
    ///
    /// USDA lists espresso at 212 mg/100 g (about 63 mg per 1 oz shot) and brewed coffee
    /// at 40 mg/100 g (about 12 mg per fl oz). A ristretto uses the same dose as a shot,
    /// and most caffeine extracts early, so it's counted the same. Immersion and moka
    /// brews are estimates; real values vary with dose, grind and beans.
    var caffeinePerUnit: Double {
        switch self {
        case .espresso, .ristretto: 63
        case .brewed: 12
        case .frenchPress, .coldBrew: 13
        case .moka: 50
        default: 0
        }
    }

    var isCoffee: Bool { caffeinePerUnit > 0 }
}

struct DrinkLayer: Codable, Hashable {
    var kind: LayerKind
    var amount: Double
    /// Optional display name that replaces the generic one, e.g. "vanilla syrup".
    var note: String

    init(_ kind: LayerKind, _ amount: Double, _ note: String = "") {
        self.kind = kind
        self.amount = amount
        self.note = note
    }

    var ounces: Double { amount * kind.ouncesPerUnit }
    var name: String { note.isEmpty ? kind.title : note }
    var calories: Double { amount * kind.caloriesPerUnit }
    var caffeine: Double { amount * kind.caffeinePerUnit }
}

/// A line item on the order ticket.
struct TicketLine: Hashable {
    let quantity: String
    let item: String
}

/// Everything needed to draw and total a drink.
struct Recipe: Hashable {
    var vessel: Vessel
    var isIced: Bool
    var layers: [DrinkLayer]

    var calories: Int { Int(layers.reduce(0) { $0 + $1.calories }.rounded()) }
    var caffeine: Int { Int(layers.reduce(0) { $0 + $1.caffeine }.rounded()) }
    var volume: Double { layers.reduce(0) { $0 + $1.ounces } }

    var sizeLabel: String {
        "\(vessel.title) · \(isIced ? "Iced" : "Hot")"
    }

    var ticketLines: [TicketLine] {
        var lines = layers.map { layer -> TicketLine in
            switch layer.kind.unit {
            case .shots:
                return TicketLine(quantity: "\(layer.amount.trimmed)×", item: "\(layer.name) shot")
            case .pumps:
                let unit = layer.amount == 1 ? "pump" : "pumps"
                return TicketLine(quantity: "\(layer.amount.trimmed) \(unit)", item: layer.name)
            case .ounces:
                // A dollop reads better as "+ milk foam" than "0.5oz milk foam".
                if layer.kind == .foam && layer.amount < 1 {
                    return TicketLine(quantity: "+", item: layer.name)
                }
                return TicketLine(quantity: "\(layer.amount.trimmed)oz", item: layer.name)
            }
        }
        if isIced { lines.append(TicketLine(quantity: "+", item: "ice")) }
        return lines
    }
}

// MARK: - Drinks

@Model
final class CoffeeDrink {
    var name: String
    var vesselRaw: String = Vessel.cup.rawValue
    var isIced: Bool
    /// JSON-encoded `[DrinkLayer]`, bottom to top.
    var layersData: Data
    var isFavorite: Bool
    var timesHad: Int
    var lastHad: Date?
    var createdAt: Date

    var vessel: Vessel {
        get { Vessel(rawValue: vesselRaw) ?? .cup }
        set { vesselRaw = newValue.rawValue }
    }

    var layers: [DrinkLayer] {
        get { (try? JSONDecoder().decode([DrinkLayer].self, from: layersData)) ?? [] }
        set { layersData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var recipe: Recipe { Recipe(vessel: vessel, isIced: isIced, layers: layers) }
    var calories: Int { recipe.calories }
    var caffeine: Int { recipe.caffeine }

    init(name: String, vessel: Vessel, isIced: Bool = false, layers: [DrinkLayer], isFavorite: Bool = false) {
        self.name = name
        self.vesselRaw = vessel.rawValue
        self.isIced = isIced
        self.layersData = (try? JSONEncoder().encode(layers)) ?? Data()
        self.isFavorite = isFavorite
        self.timesHad = 0
        self.lastHad = nil
        self.createdAt = .now
    }

    /// The classic café menu, built the traditional way, used to seed a new install.
    static func starterMenu() -> [CoffeeDrink] {
        [
            CoffeeDrink(name: "Espresso", vessel: .demitasse,
                        layers: [.init(.espresso, 1)]),
            CoffeeDrink(name: "Doppio", vessel: .demitasse,
                        layers: [.init(.espresso, 2)]),
            CoffeeDrink(name: "Ristretto", vessel: .demitasse,
                        layers: [.init(.ristretto, 1)]),
            // Espresso "marked" with a spoonful of foam.
            CoffeeDrink(name: "Macchiato", vessel: .demitasse,
                        layers: [.init(.espresso, 1), .init(.foam, 0.5)]),
            CoffeeDrink(name: "Cortado", vessel: .gibraltar,
                        layers: [.init(.espresso, 2), .init(.milk, 2)]),
            CoffeeDrink(name: "Flat White", vessel: .smallCup,
                        layers: [.init(.ristretto, 2), .init(.milk, 3.5), .init(.foam, 0.4)]),
            // Thirds: espresso, steamed milk, foam.
            CoffeeDrink(name: "Cappuccino", vessel: .smallCup,
                        layers: [.init(.espresso, 2), .init(.milk, 1.8), .init(.foam, 1.8)]),
            CoffeeDrink(name: "Latte", vessel: .cup,
                        layers: [.init(.espresso, 2), .init(.milk, 7), .init(.foam, 0.5)]),
            CoffeeDrink(name: "Breve", vessel: .cup,
                        layers: [.init(.espresso, 2), .init(.halfAndHalf, 5), .init(.foam, 0.5)]),
            // Espresso first, then water.
            CoffeeDrink(name: "Americano", vessel: .cup,
                        layers: [.init(.espresso, 2), .init(.water, 6)]),
            // Water first, espresso on top, so the crema survives.
            CoffeeDrink(name: "Long Black", vessel: .smallCup,
                        layers: [.init(.water, 3.5), .init(.espresso, 2)]),
            CoffeeDrink(name: "Café au Lait", vessel: .cup,
                        layers: [.init(.brewed, 4.5), .init(.milk, 4)]),
            CoffeeDrink(name: "Pour Over", vessel: .cup,
                        layers: [.init(.brewed, 8.5)]),
            CoffeeDrink(name: "French Press", vessel: .mug,
                        layers: [.init(.frenchPress, 10)]),
            CoffeeDrink(name: "Moka Pot", vessel: .demitasse,
                        layers: [.init(.moka, 2)]),
            CoffeeDrink(name: "Cold Brew", vessel: .tallGlass, isIced: true,
                        layers: [.init(.coldBrew, 9)]),
            CoffeeDrink(name: "Iced Latte", vessel: .tallGlass, isIced: true,
                        layers: [.init(.milk, 7), .init(.espresso, 2)]),
        ]
    }
}

// MARK: - Log

/// One drink had on a given day. Feeds the caffeine total and the pick's recency.
@Model
final class DrinkLog {
    var name: String
    var caffeine: Int
    var calories: Int
    var date: Date

    init(name: String, caffeine: Int, calories: Int, date: Date = .now) {
        self.name = name
        self.caffeine = caffeine
        self.calories = calories
        self.date = date
    }
}

// MARK: - Journal

/// A café visit: where, what you ordered, and how it was.
@Model
final class CafeVisit {
    var cafe: String
    var city: String
    var drink: String
    var rating: Int
    var notes: String
    var date: Date

    init(cafe: String, city: String = "", drink: String = "", rating: Int = 0, notes: String = "", date: Date = .now) {
        self.cafe = cafe
        self.city = city
        self.drink = drink
        self.rating = rating
        self.notes = notes
        self.date = date
    }
}

// MARK: - Beans

enum RoastLevel: String, Codable, CaseIterable, Identifiable {
    case light, medium, dark

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

/// A bag of beans.
@Model
final class Bean {
    var name: String
    var roaster: String
    var origin: String
    var process: String
    var roastRaw: String
    var roastDate: Date
    var rating: Int
    var notes: String
    var isOpen: Bool
    var addedAt: Date

    var roast: RoastLevel {
        get { RoastLevel(rawValue: roastRaw) ?? .medium }
        set { roastRaw = newValue.rawValue }
    }

    /// Whole days since roasting.
    var daysOffRoast: Int {
        let calendar = Calendar.current
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: roastDate), to: calendar.startOfDay(for: .now)).day ?? 0
    }

    init(name: String, roaster: String = "", origin: String = "", process: String = "", roast: RoastLevel = .medium,
         roastDate: Date = .now, rating: Int = 0, notes: String = "", isOpen: Bool = true) {
        self.name = name
        self.roaster = roaster
        self.origin = origin
        self.process = process
        self.roastRaw = roast.rawValue
        self.roastDate = roastDate
        self.rating = rating
        self.notes = notes
        self.isOpen = isOpen
        self.addedAt = .now
    }
}
