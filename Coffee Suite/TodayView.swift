import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Query(sort: \CoffeeDrink.name) private var drinks: [CoffeeDrink]
    @Query private var todaysLogs: [DrinkLog]

    // Today's pick is persisted so it stays put all day, even after it's logged.
    @AppStorage("pickDay") private var pickDay = ""
    @AppStorage("pickName") private var pickName = ""
    @AppStorage("pickShuffle") private var shuffle = 0

    @AppStorage("caffeineLimit") private var caffeineLimit = 400
    @AppStorage("caffeineCutoffHour") private var cutoffHour = 14

    init() {
        let start = Calendar.current.startOfDay(for: .now)
        _todaysLogs = Query(
            filter: #Predicate<DrinkLog> { $0.date >= start },
            sort: \DrinkLog.date,
            order: .reverse
        )
    }

    private var todayKey: String { Date.now.formatted(.iso8601.year().month().day()) }

    private var pick: CoffeeDrink? { drinks.first { $0.name == pickName } }

    private var caffeineToday: Int { todaysLogs.reduce(0) { $0 + $1.caffeine } }

    private var hadPickToday: Bool {
        guard let pick else { return false }
        return todaysLogs.contains { $0.name == pick.name }
    }

    private var context: CoffeeAdvisor.Context {
        CoffeeAdvisor.Context(caffeineToday: caffeineToday, caffeineLimit: caffeineLimit, cutoffHour: cutoffHour)
    }

    /// "360-1": day of the year, then how many tickets have printed today.
    private var ticketNumber: String {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: .now) ?? 0
        return String(format: "%03d-%d", day, shuffle + 1)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                header
                    .padding(.top, 12)

                CaffeineMeter(amount: caffeineToday, limit: caffeineLimit)
                    .padding(.top, 22)

                if let pick {
                    LayeredCup(recipe: pick.recipe)
                        .padding(.top, 18)

                    printer(for: pick)
                        .padding(.top, 14)

                    actions(for: pick)
                        .padding(.top, 26)
                } else {
                    EmptyLine(text: "Add a drink to your menu to get a pick")
                        .padding(.top, 40)
                }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, 40)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onAppear(perform: refreshPick)
        .onChange(of: pick == nil) { refreshPick() }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Today")
                .font(.system(.title2, weight: .semibold))
            Spacer()
            Text(Date.now, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                .boldLabel()
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Ticket

    private func printer(for drink: CoffeeDrink) -> some View {
        VStack(spacing: 0) {
            PrinterSlot()

            ZStack(alignment: .top) {
                OrderTicket(
                    drink: drink,
                    number: ticketNumber,
                    reason: CoffeeAdvisor.reason(for: drink, context: context),
                    isLogged: hadPickToday
                )
                .id("\(pickDay)-\(shuffle)-\(drink.name)")
                .transition(ticketTransition)
            }
            .padding(.horizontal, 10)
            .clipShape(BelowTopEdge())
        }
    }

    private var ticketTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            // The new ticket prints out of the slot once the old one is torn away.
            insertion: .move(edge: .top).animation(.easeOut(duration: 0.5).delay(0.22)),
            removal: .modifier(active: TearOff(progress: 1), identity: TearOff(progress: 0))
                .animation(.easeIn(duration: 0.32))
        )
    }

    // MARK: Actions

    private func actions(for drink: CoffeeDrink) -> some View {
        HStack(spacing: 14) {
            Button("Another") {
                withAnimation(.spring(duration: 0.6, bounce: 0.15)) { shuffleForAnother() }
            }
            .buttonStyle(OutlineButtonStyle())
            .disabled(drinks.count < 2)

            Button {
                withAnimation(.spring(duration: 0.35, bounce: 0.35)) {
                    if hadPickToday { undoHadIt(drink) } else { logHadIt(drink) }
                }
            } label: {
                if hadPickToday {
                    Label("Had It", systemImage: "checkmark")
                } else {
                    Text("Have It")
                }
            }
            .buttonStyle(OutlineButtonStyle(filled: !hadPickToday))
            .accessibilityHint(hadPickToday ? "Removes today's log entry" : "Logs this drink")
        }
        .sensoryFeedback(.impact(weight: .light), trigger: shuffle)
        .sensoryFeedback(.impact(weight: .heavy), trigger: hadPickToday)
    }

    // MARK: Logic

    private func refreshPick() {
        guard pickDay != todayKey || pick == nil else { return }
        if pickDay != todayKey { shuffle = 0 }
        pickName = CoffeeAdvisor.recommend(from: drinks, context: context, shuffle: shuffle)?.name ?? ""
        pickDay = todayKey
    }

    /// Rolls again until the pick changes.
    private func shuffleForAnother() {
        let current = pickName
        for _ in 0..<12 {
            shuffle += 1
            if let next = CoffeeAdvisor.recommend(from: drinks, context: context, shuffle: shuffle)?.name, next != current {
                pickName = next
                return
            }
        }
    }

    private func logHadIt(_ drink: CoffeeDrink) {
        modelContext.insert(DrinkLog(name: drink.name, caffeine: drink.caffeine, calories: drink.calories))
        drink.timesHad += 1
        drink.lastHad = .now
        try? modelContext.save()
    }

    /// Removes today's log entry for this drink and rolls back its history.
    private func undoHadIt(_ drink: CoffeeDrink) {
        guard let entry = todaysLogs.first(where: { $0.name == drink.name }) else { return }
        modelContext.delete(entry)
        drink.timesHad = max(drink.timesHad - 1, 0)

        // Point lastHad at the previous time it was logged, if any.
        let name = drink.name
        let removedDate = entry.date
        var previous = FetchDescriptor<DrinkLog>(
            predicate: #Predicate { $0.name == name && $0.date < removedDate },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        previous.fetchLimit = 1
        drink.lastHad = (try? modelContext.fetch(previous))?.first?.date
        try? modelContext.save()
    }
}

/// Today's caffeine as a strip of ticks, echoing the dial.
struct CaffeineMeter: View {
    let amount: Int
    let limit: Int

    private let tickCount = 40

    private var filledTicks: Int {
        guard limit > 0 else { return 0 }
        return min(Int((Double(amount) / Double(limit) * Double(tickCount)).rounded()), tickCount)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Caffeine")
                    .boldLabel()
                Spacer()
                Text("\(amount)")
                    .font(.system(.title3, design: .rounded, weight: .semibold))
                    .contentTransition(.numericText(value: Double(amount)))
                Text("/ \(limit) mg")
                    .boldLabel()
                    .foregroundStyle(.secondary)
            }
            .monospacedDigit()

            HStack(alignment: .bottom, spacing: 0) {
                ForEach(0..<tickCount, id: \.self) { index in
                    Capsule()
                        .fill(index < filledTicks ? Color.primary : Color.primary.opacity(0.15))
                        .frame(width: 2, height: index.isMultiple(of: 5) ? 14 : 9)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 14, alignment: .bottom)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Caffeine today")
        .accessibilityValue("\(amount) of \(limit) milligrams")
    }
}

#Preview {
    TodayView()
        .paperBackground()
        .modelContainer(PreviewData.container)
}
