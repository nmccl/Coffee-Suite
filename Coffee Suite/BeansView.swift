import SwiftUI
import SwiftData

/// The bags you're brewing and the ones you've finished.
struct BeansView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Bean.roastDate, order: .reverse) private var beans: [Bean]

    @State private var isAdding = false
    @State private var editing: Bean?

    private var open: [Bean] { beans.filter(\.isOpen) }
    private var finished: [Bean] { beans.filter { !$0.isOpen } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PageTitle(title: "Beans", subtext: "\(open.count) open") {
                    IconButton(symbol: "plus", label: "New bag") { isAdding = true }
                        .padding(.leading, 12)
                }
                .padding(.top, 12)

                if beans.isEmpty {
                    EmptyLine(text: "Add a bag to track freshness and favorites")
                        .padding(.top, 30)
                }

                section("Open", open)
                section("Finished", finished)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, 40)
        }
        .swipeActionsContainer()
        .sheet(isPresented: $isAdding) {
            BeanEditor(bean: nil)
        }
        .sheet(item: $editing) { bean in
            BeanEditor(bean: bean)
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [Bean]) -> some View {
        if !items.isEmpty {
            SectionLabel(title)
                .padding(.top, Metrics.sectionSpacing)

            ForEach(Array(items.enumerated()), id: \.element.id) { index, bean in
                Button {
                    editing = bean
                } label: {
                    row(bean, index: index + 1)
                }
                .buttonStyle(.plain)
                .swipeActions(edge: .leading) {
                    Button {
                        bean.isOpen.toggle()
                        try? modelContext.save()
                    } label: {
                        Label(bean.isOpen ? "Finished" : "Reopen", systemImage: bean.isOpen ? "checkmark" : "arrow.uturn.backward")
                    }
                }
                .swipeActions {
                    Button(role: .destructive) {
                        modelContext.delete(bean)
                        try? modelContext.save()
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
    }

    private func row(_ bean: Bean, index: Int) -> some View {
        let detail = [bean.roaster, bean.origin, bean.roast.title].filter { !$0.isEmpty }.joined(separator: " · ")

        return VStack(spacing: 0) {
            IndexRow(index: index, title: bean.name, detail: detail) {
                VStack(alignment: .trailing, spacing: 6) {
                    if bean.isOpen {
                        Text("\(bean.daysOffRoast)")
                            .font(.system(.title3, design: .rounded, weight: .semibold))
                            .monospacedDigit()
                        Subtext("days off roast")
                    } else {
                        TickRating(rating: .constant(bean.rating), isEditable: false)
                    }
                }
            }
            Hairline()
        }
        // Opaque so swipe actions slide under a solid row.
        .background { PaperBackground() }
        .accessibilityElement(children: .combine)
    }
}

struct BeanEditor: View {
    let bean: Bean?

    @Environment(\.modelContext) private var modelContext

    // Assigned in init: @State is a macro in SDK 27, so no defaults here.
    @State private var name: String
    @State private var roaster: String
    @State private var origin: String
    @State private var process: String
    @State private var roast: RoastLevel
    @State private var roastDate: Date
    @State private var rating: Int
    @State private var notes: String
    @State private var isOpen: Bool

    init(bean: Bean?) {
        self.bean = bean
        self.name = bean?.name ?? ""
        self.roaster = bean?.roaster ?? ""
        self.origin = bean?.origin ?? ""
        self.process = bean?.process ?? ""
        self.roast = bean?.roast ?? .medium
        self.roastDate = bean?.roastDate ?? .now
        self.rating = bean?.rating ?? 0
        self.notes = bean?.notes ?? ""
        self.isOpen = bean?.isOpen ?? true
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        SheetScaffold(title: bean == nil ? "New Bag" : "Edit Bag", canSave: !trimmedName.isEmpty) {
            save()
        } content: {
            FieldRow(label: "Name", text: $name, prompt: "Huila")
            FieldRow(label: "Roaster", text: $roaster, prompt: "Onyx")
            FieldRow(label: "Origin", text: $origin, prompt: "Colombia")

            VStack(alignment: .leading, spacing: 10) {
                FieldRow(label: "Process", text: $process, prompt: "Washed")
                ChipPicker(options: ["Washed", "Natural", "Honey", "Anaerobic"], selection: $process, title: { $0 })
            }

            VStack(alignment: .leading, spacing: 10) {
                Subtext("Roast")
                ChipPicker(options: RoastLevel.allCases, selection: $roast, title: \.title)
            }

            HStack {
                Subtext("Roasted on")
                Spacer()
                DatePicker("Roasted on", selection: $roastDate, in: ...Date.now, displayedComponents: .date)
                    .labelsHidden()
            }

            HStack {
                Subtext("Rating")
                Spacer()
                TickRating(rating: $rating)
            }

            VStack(alignment: .leading, spacing: 10) {
                Subtext("Bag")
                ChipPicker(options: [true, false], selection: $isOpen, title: { $0 ? "Open" : "Finished" })
            }

            FieldRow(label: "Tasting notes", text: $notes, prompt: "Red apple, caramel")
        }
    }

    private func save() {
        let clean = { (text: String) in text.trimmingCharacters(in: .whitespaces) }
        if let bean {
            bean.name = trimmedName
            bean.roaster = clean(roaster)
            bean.origin = clean(origin)
            bean.process = clean(process)
            bean.roast = roast
            bean.roastDate = roastDate
            bean.rating = rating
            bean.notes = notes
            bean.isOpen = isOpen
        } else {
            modelContext.insert(Bean(name: trimmedName, roaster: clean(roaster), origin: clean(origin), process: clean(process),
                                     roast: roast, roastDate: roastDate, rating: rating, notes: notes, isOpen: isOpen))
        }
    }
}

#Preview {
    BeansView()
        .paperBackground()
        .modelContainer(PreviewData.container)
}
