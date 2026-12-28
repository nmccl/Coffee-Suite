import SwiftUI
import SwiftData

/// Café visits and how they were. Ratings feed back into the daily pick.
struct JournalView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CafeVisit.date, order: .reverse) private var visits: [CafeVisit]

    @State private var isAdding = false
    @State private var editing: CafeVisit?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PageTitle(title: "Journal", subtext: visits.count == 1 ? "1 visit" : "\(visits.count) visits") {
                    IconButton(symbol: "plus", label: "New visit") { isAdding = true }
                        .padding(.leading, 12)
                }
                .padding(.top, 12)
                .padding(.bottom, 18)

                if visits.isEmpty {
                    EmptyLine(text: "Log a café visit to remember what was good")
                        .padding(.top, 12)
                }

                ForEach(visits) { visit in
                    Button {
                        editing = visit
                    } label: {
                        row(visit)
                    }
                    .buttonStyle(.plain)
                    .swipeActions {
                        Button(role: .destructive) {
                            modelContext.delete(visit)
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
        .sheet(isPresented: $isAdding) {
            VisitEditor(visit: nil)
        }
        .sheet(item: $editing) { visit in
            VisitEditor(visit: visit)
        }
    }

    private func row(_ visit: CafeVisit) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Subtext(visit.city.isEmpty ? "Café" : visit.city)
                    Spacer()
                    Subtext(visit.date.dotted)
                }
                HStack(alignment: .firstTextBaseline) {
                    Text(visit.cafe)
                        .font(.system(.title3, weight: .semibold))
                        .lineLimit(1)
                    Spacer()
                    TickRating(rating: .constant(visit.rating), isEditable: false)
                }
                if !visit.drink.isEmpty {
                    Text(visit.drink)
                        .font(.mono(.callout))
                }
                if !visit.notes.isEmpty {
                    Text(visit.notes)
                        .foregroundStyle(Palette.mute)
                        .lineLimit(2)
                }
            }
            .padding(.vertical, 16)
            Hairline()
        }
        .contentShape(.rect)
        // Opaque so swipe actions slide under a solid row.
        .background { PaperBackground() }
        .accessibilityElement(children: .combine)
    }
}

struct VisitEditor: View {
    let visit: CafeVisit?

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CoffeeDrink.createdAt) private var drinks: [CoffeeDrink]

    // Assigned in init: @State is a macro in SDK 27, so no defaults here.
    @State private var cafe: String
    @State private var city: String
    @State private var drink: String
    @State private var rating: Int
    @State private var notes: String
    @State private var date: Date

    init(visit: CafeVisit?) {
        self.visit = visit
        self.cafe = visit?.cafe ?? ""
        self.city = visit?.city ?? ""
        self.drink = visit?.drink ?? ""
        self.rating = visit?.rating ?? 0
        self.notes = visit?.notes ?? ""
        self.date = visit?.date ?? .now
    }

    private var trimmedCafe: String { cafe.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        SheetScaffold(title: visit == nil ? "New Visit" : "Edit Visit", canSave: !trimmedCafe.isEmpty) {
            save()
        } content: {
            FieldRow(label: "Café", text: $cafe, prompt: "Sunrise Coffee")
            FieldRow(label: "City", text: $city, prompt: "Las Vegas, NV")

            VStack(alignment: .leading, spacing: 10) {
                FieldRow(label: "Ordered", text: $drink, prompt: "Cortado")
                // Quick picks from the menu, so ratings line up with your drinks.
                ChipPicker(options: drinks.map(\.name), selection: $drink, title: { $0 })
            }

            HStack {
                Subtext("Rating")
                Spacer()
                TickRating(rating: $rating)
            }

            HStack {
                Subtext("Date")
                Spacer()
                DatePicker("Date", selection: $date, in: ...Date.now, displayedComponents: .date)
                    .labelsHidden()
            }

            FieldRow(label: "Notes", text: $notes, prompt: "Silky milk, chocolatey shot")
        }
    }

    private func save() {
        let city = city.trimmingCharacters(in: .whitespaces)
        let drink = drink.trimmingCharacters(in: .whitespaces)
        if let visit {
            visit.cafe = trimmedCafe
            visit.city = city
            visit.drink = drink
            visit.rating = rating
            visit.notes = notes
            visit.date = date
        } else {
            modelContext.insert(CafeVisit(cafe: trimmedCafe, city: city, drink: drink, rating: rating, notes: notes, date: date))
        }
    }
}

#Preview {
    JournalView()
        .paperBackground()
        .modelContainer(PreviewData.container)
}
