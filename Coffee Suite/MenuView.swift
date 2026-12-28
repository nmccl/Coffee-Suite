import SwiftUI
import SwiftData

/// How the menu can be filtered.
enum DrinkFilter: String, CaseIterable, Identifiable {
    case all, favorites, espresso, milk, brewed, iced

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    func matches(_ drink: CoffeeDrink) -> Bool {
        let kinds = Set(drink.layers.map(\.kind))
        let hasMilk = !kinds.isDisjoint(with: [.milk, .skimMilk, .oatMilk, .halfAndHalf, .foam])
        let hasEspresso = !kinds.isDisjoint(with: [.espresso, .ristretto])
        switch self {
        case .all: return true
        case .favorites: return drink.isFavorite
        case .espresso: return hasEspresso && !hasMilk && !drink.isIced
        case .milk: return hasMilk && !drink.isIced
        case .brewed: return !kinds.isDisjoint(with: [.brewed, .frenchPress, .moka]) && !drink.isIced
        case .iced: return drink.isIced
        }
    }
}

struct MenuView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CoffeeDrink.createdAt) private var drinks: [CoffeeDrink]

    @State private var filter: DrinkFilter = .all
    @State private var isAdding = false

    private var shown: [CoffeeDrink] { drinks.filter(filter.matches) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    PageTitle(title: "Menu", subtext: "\(drinks.count) drinks") {
                        IconButton(symbol: "plus", label: "New drink") { isAdding = true }
                            .padding(.leading, 12)
                    }
                    .padding(.top, 12)

                    ChipPicker(options: DrinkFilter.allCases, selection: $filter, title: \.title)
                        .padding(.top, 22)
                        .padding(.bottom, 10)

                    if shown.isEmpty {
                        EmptyLine(text: filter == .favorites ? "Swipe right on a drink to favorite it" : "Nothing here yet")
                            .padding(.top, 24)
                    }

                    ForEach(Array(shown.enumerated()), id: \.element.id) { index, drink in
                        NavigationLink(value: drink) {
                            row(drink, index: index + 1)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .leading) {
                            Button {
                                drink.isFavorite.toggle()
                                try? modelContext.save()
                            } label: {
                                Label(drink.isFavorite ? "Unfavorite" : "Favorite", systemImage: drink.isFavorite ? "star.slash" : "star")
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                modelContext.delete(drink)
                                try? modelContext.save()
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                .padding(.horizontal, Metrics.margin)
                .padding(.bottom, 40)
            }
            .swipeActionsContainer()
            .paperBackground()
            .hiddenNavigationBar()
            .navigationDestination(for: CoffeeDrink.self) { drink in
                DrinkDetailView(drink: drink)
            }
        }
        .sheet(isPresented: $isAdding) {
            DrinkEditor(drink: nil)
        }
    }

    private func row(_ drink: CoffeeDrink, index: Int) -> some View {
        VStack(spacing: 0) {
            IndexRow(index: index, title: drink.name, detail: "\(drink.vessel.title) · ≈ \(drink.caffeine) mg") {
                if drink.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.footnote)
                        .accessibilityLabel("Favorite")
                }
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.mute)
            }
            Hairline()
        }
        // Opaque so swipe actions slide under a solid row.
        .background { PaperBackground() }
    }
}

// MARK: - Detail

struct DrinkDetailView: View {
    let drink: CoffeeDrink

    @Environment(\.modelContext) private var modelContext
    @State private var isEditing = false
    @State private var isShowingBarista = false
    @State private var hadToday = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                PageTitle(drink.name, subtext: drink.timesHad == 0 ? "Not had yet" : "Had \(drink.timesHad)×")
                    .padding(.top, 4)

                LayeredCup(recipe: drink.recipe)
                    .padding(.top, 18)

                VStack(spacing: 0) {
                    PrinterSlot()
                    OrderTicket(drink: drink, number: "", reason: "", isLogged: hadToday)
                        .padding(.horizontal, 10)
                }
                .padding(.top, 10)

                HStack(spacing: 14) {
                    Button {
                        drink.isFavorite.toggle()
                        try? modelContext.save()
                    } label: {
                        Label(drink.isFavorite ? "Favorite" : "Favorite", systemImage: drink.isFavorite ? "star.fill" : "star")
                    }
                    .buttonStyle(OutlineButtonStyle())
                    .sensoryFeedback(.selection, trigger: drink.isFavorite)

                    Button("Show Barista") { isShowingBarista = true }
                        .buttonStyle(OutlineButtonStyle())
                }
                .padding(.top, 26)

                Button {
                    withAnimation(.spring(duration: 0.35, bounce: 0.35)) {
                        if hadToday { modelContext.undoTodaysLog(of: drink) } else { modelContext.logDrink(drink) }
                        hadToday = modelContext.todaysLog(of: drink) != nil
                    }
                } label: {
                    if hadToday {
                        Label("Had It", systemImage: "checkmark")
                    } else {
                        Text("Have It")
                    }
                }
                .buttonStyle(OutlineButtonStyle(filled: !hadToday))
                .sensoryFeedback(.impact(weight: .heavy), trigger: hadToday)
                .padding(.top, 14)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, 40)
        }
        .paperBackground()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { isEditing = true }
            }
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .suspendsDial()
        .onAppear { hadToday = modelContext.todaysLog(of: drink) != nil }
        .sheet(isPresented: $isEditing) {
            DrinkEditor(drink: drink)
        }
        .fullScreenCover(isPresented: $isShowingBarista) {
            BaristaCard(drink: drink)
        }
    }
}

/// The order, big and high-contrast, to hold up at the counter.
private struct BaristaCard: View {
    let drink: CoffeeDrink
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let recipe = drink.recipe

        VStack(alignment: .leading, spacing: 18) {
            Subtext("My order", size: .small)
            Text(drink.name)
                .font(.system(size: 48, weight: .semibold, design: .default))
                .minimumScaleFactor(0.5)
                .lineLimit(2)
            Subtext(recipe.sizeLabel, size: .small)
            Rule()
            ForEach(recipe.ticketLines, id: \.self) { line in
                HStack(alignment: .firstTextBaseline, spacing: 18) {
                    Text(line.quantity)
                        .foregroundStyle(Palette.mute)
                        .frame(minWidth: 70, alignment: .leading)
                    Text(line.item)
                }
                .font(.mono(.title2, weight: .medium))
            }
            Spacer()
            Subtext("Tap anywhere to close")
                .frame(maxWidth: .infinity)
        }
        .padding(Metrics.margin)
        .padding(.top, 30)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .paperBackground()
        .contentShape(.rect)
        .onTapGesture { dismiss() }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Closes the order")
    }
}

// MARK: - Editor

/// Builds a drink layer by layer, with the cup redrawing live as you go.
struct DrinkEditor: View {
    let drink: CoffeeDrink?

    @Environment(\.modelContext) private var modelContext
    @AppStorage("pickName") private var pickName = ""

    private struct EditableLayer: Identifiable {
        let id = UUID()
        var layer: DrinkLayer
    }

    // Assigned in init: @State is a macro in SDK 27, so no defaults here.
    @State private var name: String
    @State private var vessel: Vessel
    @State private var isIced: Bool
    @State private var isFavorite: Bool
    @State private var layers: [EditableLayer]

    init(drink: CoffeeDrink?) {
        self.drink = drink
        self.name = drink?.name ?? ""
        self.vessel = drink?.vessel ?? .cup
        self.isIced = drink?.isIced ?? false
        self.isFavorite = drink?.isFavorite ?? false
        self.layers = (drink?.layers ?? [DrinkLayer(.espresso, 2)]).map { EditableLayer(layer: $0) }
    }

    private var recipe: Recipe {
        Recipe(vessel: vessel, isIced: isIced, layers: layers.map(\.layer))
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        SheetScaffold(title: drink == nil ? "New Drink" : "Edit Drink", canSave: !trimmedName.isEmpty && !layers.isEmpty) {
            save()
        } content: {
            LayeredCup(recipe: recipe)
                .frame(maxWidth: .infinity)

            Subtext("≈ \(recipe.calories) kcal · \(recipe.caffeine) mg · \(recipe.volume.trimmed) / \(vessel.capacity.trimmed) oz")
                .frame(maxWidth: .infinity)
                .monospacedDigit()

            FieldRow(label: "Name", text: $name, prompt: "Gibraltar")

            VStack(alignment: .leading, spacing: 10) {
                Subtext("Served in")
                ChipPicker(options: Vessel.allCases, selection: $vessel.animation(.spring(duration: 0.5, bounce: 0.15)), title: \.title)
                ChipPicker(options: [false, true], selection: $isIced.animation(.spring(duration: 0.5)), title: { $0 ? "Iced" : "Hot" })
            }

            VStack(alignment: .leading, spacing: 14) {
                SectionLabel("Build · bottom to top")
                ForEach($layers) { $item in
                    layerRow($item)
                }
                Subtext("Add")
                ChipPicker(options: LayerKind.allCases, selection: addBinding, title: \.title)
            }

            Button {
                isFavorite.toggle()
            } label: {
                HStack {
                    Subtext("Favorite")
                    Spacer()
                    Image(systemName: isFavorite ? "star.fill" : "star")
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private func layerRow(_ item: Binding<EditableLayer>) -> some View {
        let kind = item.wrappedValue.layer.kind
        let step: Double = kind.unit == .ounces ? 0.5 : 1
        let unit = switch kind.unit {
        case .shots: "shots"
        case .pumps: "pumps"
        case .ounces: "oz"
        }

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(item.wrappedValue.layer.name)
                    .boldLabel()
                Spacer()
                Button {
                    move(item.wrappedValue.id, by: 1)
                } label: {
                    Image(systemName: "arrow.up").frame(width: 32, height: 32)
                }
                .accessibilityLabel("Move up")
                Button {
                    move(item.wrappedValue.id, by: -1)
                } label: {
                    Image(systemName: "arrow.down").frame(width: 32, height: 32)
                }
                .accessibilityLabel("Move down")
                Button {
                    withAnimation(.snappy) { layers.removeAll { $0.id == item.wrappedValue.id } }
                } label: {
                    Image(systemName: "xmark").frame(width: 32, height: 32)
                }
                .accessibilityLabel("Remove \(item.wrappedValue.layer.name)")
            }
            .font(.footnote.weight(.semibold))
            .buttonStyle(.plain)

            ValueStepper(
                label: unit,
                value: item.layer.amount.animation(.spring(duration: 0.4)),
                range: step...(kind.unit == .ounces ? 16 : 6),
                step: step
            )

            if kind == .syrup {
                FieldRow(label: "Flavor", text: item.layer.note, prompt: "vanilla syrup")
            }
            Hairline()
        }
    }

    /// Picking a chip appends that ingredient. The binding never holds a selection.
    private var addBinding: Binding<LayerKind> {
        Binding(
            get: { layers.last?.layer.kind ?? .espresso },
            set: { kind in
                let amount: Double = kind.unit == .ounces ? (kind == .foam ? 0.5 : 4) : 1
                withAnimation(.spring(duration: 0.5, bounce: 0.15)) {
                    layers.append(EditableLayer(layer: DrinkLayer(kind, amount)))
                }
            }
        )
    }

    /// Moves a layer up (toward the top of the cup) or down.
    private func move(_ id: UUID, by offset: Int) {
        guard let index = layers.firstIndex(where: { $0.id == id }) else { return }
        let target = index + offset
        guard layers.indices.contains(target) else { return }
        withAnimation(.spring(duration: 0.4)) { layers.swapAt(index, target) }
    }

    private func save() {
        let finalLayers = layers.map(\.layer)
        if let drink {
            // Keep today's pick pointing at this drink after a rename.
            if pickName == drink.name { pickName = trimmedName }
            drink.name = trimmedName
            drink.vessel = vessel
            drink.isIced = isIced
            drink.isFavorite = isFavorite
            drink.layers = finalLayers
        } else {
            modelContext.insert(CoffeeDrink(name: trimmedName, vessel: vessel, isIced: isIced, layers: finalLayers, isFavorite: isFavorite))
        }
    }
}

#Preview {
    MenuView()
        .environment(DialController())
        .modelContainer(PreviewData.container)
}
