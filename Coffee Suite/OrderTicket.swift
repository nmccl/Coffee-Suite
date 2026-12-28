import SwiftUI

/// The day's drink printed as a café order ticket.
struct OrderTicket: View {
    let drink: CoffeeDrink
    let number: String
    let reason: String
    let isLogged: Bool

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let recipe = drink.recipe

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("ORDER \(number)")
                Spacer()
                Text(Date.now, format: .dateTime.hour().minute())
            }
            .font(.mono(.caption))
            .foregroundStyle(.secondary)

            DashedRule()

            HStack(alignment: .firstTextBaseline) {
                Text(drink.name.uppercased())
                    .font(.mono(.title3, weight: .semibold))
                Spacer(minLength: 12)
                Text(recipe.sizeLabel)
                    .font(.mono(.caption))
                    .foregroundStyle(.secondary)
            }

            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 6) {
                ForEach(recipe.ticketLines, id: \.self) { line in
                    GridRow {
                        Text(line.quantity).foregroundStyle(.secondary)
                        Text(line.item)
                    }
                }
            }
            .font(.mono(.callout))

            DashedRule()

            HStack {
                Text("TOTAL")
                Spacer()
                Text("\(drink.calories) kcal · \(drink.caffeine) mg")
            }
            .font(.mono(.callout, weight: .semibold))
            .monospacedDigit()

            DashedRule()

            Text("* \(reason)")
                .font(.mono(.caption))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 28)
        .background {
            TicketShape()
                .fill(Paper.raised(colorScheme))
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.5 : 0.08), radius: 8, y: 4)
        }
        .overlay(alignment: .trailing) {
            if isLogged {
                Stamp(text: "HAD IT")
                    .padding(.trailing, 22)
                    .transition(.scale(scale: 1.8).combined(with: .opacity))
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A rubber-stamp mark across the ticket.
private struct Stamp: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.mono(.headline, weight: .bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .overlay {
                RoundedRectangle(cornerRadius: 6).strokeBorder(lineWidth: 2.5)
            }
            .rotationEffect(.degrees(-12))
            .opacity(0.85)
    }
}

/// A receipt with a torn, zigzag bottom edge.
struct TicketShape: Shape {
    var tooth: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        let depth = tooth / 2
        let count = max(Int(rect.width / tooth), 1)
        let width = rect.width / CGFloat(count)

        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - depth))
        for index in 0..<count {
            let x = rect.maxX - CGFloat(index) * width
            path.addLine(to: CGPoint(x: x - width / 2, y: rect.maxY))
            path.addLine(to: CGPoint(x: x - width, y: rect.maxY - depth))
        }
        path.closeSubpath()
        return path
    }
}

/// The slot the ticket prints out of.
struct PrinterSlot: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Capsule().fill(.primary)
            Capsule()
                .fill(Paper.base(colorScheme))
                .frame(height: 2)
                .padding(.horizontal, 10)
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}

/// Clips only above the view's top edge, so tickets appear to come out of the slot
/// but can still fall freely below it when torn off.
struct BelowTopEdge: Shape {
    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.minX - 500, y: rect.minY, width: rect.width + 1000, height: rect.height + 2000))
    }
}

/// Tearing a ticket off: it swings down from the left and drops away.
struct TearOff: ViewModifier {
    let progress: Double

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(9 * progress), anchor: .topLeading)
            .offset(y: 110 * progress)
            .opacity(1 - progress)
    }
}
