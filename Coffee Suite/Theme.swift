import SwiftUI
import SwiftData
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Appearance

enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }
    var title: String { rawValue.capitalized }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

// MARK: - Palette

/// Shared with noahmcclung.com: ink on warm paper, with a muted grey for subtexts.
enum Palette {
    /// #0D0D0C on light, paper on dark.
    static let ink = dynamic(light: 0x0D0D0C, dark: 0xF8F7F4)
    /// #6F6E69 on light, #A3A29C on dark.
    static let mute = dynamic(light: 0x6F6E69, dark: 0xA3A29C)
    /// Hairlines: ink at 10%.
    static let line = ink.opacity(0.1)

    static func paper(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x0D0D0C) : Color(hex: 0xF8F7F4)
    }

    /// Slightly raised surface (ticket, dial, cards).
    static func raised(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x1A1A18) : .white
    }

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        #if canImport(UIKit)
        Color(UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
        #else
        Color(hex: light)
        #endif
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

// MARK: - Metrics

enum Metrics {
    static let margin: CGFloat = 28
    static let rowSpacing: CGFloat = 18
    static let sectionSpacing: CGFloat = 34
}

// MARK: - Type

extension Font {
    /// SF Mono, used for tickets and technical labels.
    static func mono(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .monospaced, weight: weight)
    }
}

extension View {
    /// The semibold label style used throughout the app.
    func boldLabel() -> some View {
        font(.system(.body, weight: .semibold))
    }

    func paperBackground() -> some View {
        background { PaperBackground() }
    }
}

/// Portfolio-style subtext: monospaced, uppercase, tracked out, muted.
/// `.micro` is 11pt at 0.12em, `.small` is 13pt at 0.08em.
struct Subtext: View {
    enum Size { case micro, small }

    let text: String
    var size: Size = .micro

    init(_ text: String, size: Size = .micro) {
        self.text = text
        self.size = size
    }

    var body: some View {
        Text(text.uppercased())
            .font(.mono(size == .micro ? .caption2 : .footnote))
            .tracking(size == .micro ? 1.3 : 1.05)
            .foregroundStyle(Palette.mute)
    }
}

extension Date {
    /// "12.26.2026", the portfolio's date format.
    var dotted: String {
        formatted(.verbatim("\(month: .twoDigits).\(day: .twoDigits).\(year: .defaultDigits)", timeZone: .current, calendar: .current))
    }
}

extension Int {
    /// "01", "02" … for indexed lists.
    var indexLabel: String { String(format: "%02d", self) }
}

extension Double {
    /// "12" for whole numbers, "4.5" otherwise.
    var trimmed: String {
        formatted(.number.precision(.fractionLength(0...1)))
    }
}

// MARK: - Surfaces

struct PaperBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Palette.paper(colorScheme).ignoresSafeArea()
    }
}

/// Thick horizontal divider.
struct Rule: View {
    var body: some View {
        Rectangle()
            .fill(.primary)
            .frame(height: 2)
    }
}

/// Hairline divider.
struct Hairline: View {
    var body: some View {
        Rectangle()
            .fill(Palette.line)
            .frame(height: 1)
    }
}

/// Dashed divider, like the perforations on a receipt.
struct DashedRule: View {
    var body: some View {
        HorizontalLine()
            .stroke(Palette.mute, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            .frame(height: 1)
    }
}

struct HorizontalLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

// MARK: - Page chrome

/// Top of every page: a large title with a subtext on the trailing edge.
struct PageTitle<Trailing: View>: View {
    let title: String
    var subtext: String?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(.title2, weight: .semibold))
            Spacer()
            if let subtext { Subtext(subtext) }
            trailing
        }
    }
}

extension PageTitle where Trailing == EmptyView {
    init(_ title: String, subtext: String? = nil) {
        self.title = title
        self.subtext = subtext
        self.trailing = EmptyView()
    }
}

/// A section label in subtext style with a hairline under it.
struct SectionLabel<Trailing: View>: View {
    let text: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .center) {
                Subtext(text)
                Spacer()
                trailing
            }
            Hairline()
        }
    }
}

extension SectionLabel where Trailing == EmptyView {
    init(_ text: String) {
        self.text = text
        self.trailing = EmptyView()
    }
}

/// Indexed list row: "01" in subtext, a title, an optional detail line, and a trailing value.
struct IndexRow<Trailing: View>: View {
    let index: Int
    let title: String
    var detail: String?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Subtext(index.indexLabel)
                .frame(width: 24, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .boldLabel()
                    .lineLimit(1)
                if let detail {
                    Subtext(detail)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 12)
            trailing
        }
        .padding(.vertical, 12)
        .contentShape(.rect)
    }
}

/// Small round icon action, like "+".
struct IconButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(.body, weight: .semibold))
                .frame(width: 36, height: 36)
                .overlay { Circle().stroke(.primary, lineWidth: 2) }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Outlined pill button for primary actions.
struct OutlineButtonStyle: ButtonStyle {
    var filled = false

    func makeBody(configuration: Configuration) -> some View {
        OutlineButton(configuration: configuration, filled: filled)
    }

    private struct OutlineButton: View {
        let configuration: ButtonStyleConfiguration
        let filled: Bool
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .boldLabel()
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .foregroundStyle(filled ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
                .background {
                    Capsule().fill(filled ? AnyShapeStyle(.primary) : AnyShapeStyle(.clear))
                }
                .overlay { Capsule().stroke(.primary, lineWidth: 2) }
                .contentShape(Capsule())
                // Dim when disabled so it never looks tappable when it isn't.
                .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.3)
        }
    }
}

/// Muted placeholder line for empty sections.
struct EmptyLine: View {
    let text: String

    var body: some View {
        Text(text)
            .boldLabel()
            .foregroundStyle(Palette.mute)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Controls

/// A row of outlined capsules; the selected one is filled.
struct ChipPicker<Value: Hashable>: View {
    let options: [Value]
    @Binding var selection: Value
    let title: (Value) -> String

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { option in
                    let isSelected = option == selection
                    Button {
                        withAnimation(.snappy) { selection = option }
                    } label: {
                        Text(title(option).uppercased())
                            .font(.mono(.caption, weight: .medium))
                            .tracking(1)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .foregroundStyle(isSelected ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
                            .background { Capsule().fill(isSelected ? AnyShapeStyle(.primary) : AnyShapeStyle(.clear)) }
                            .overlay { Capsule().stroke(.primary, lineWidth: 1.5) }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.vertical, 2)
            .padding(.horizontal, 1)
        }
        .scrollIndicators(.hidden)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// "−  value  +" with round outlined buttons.
struct ValueStepper: View {
    let label: String
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 1
    var format: (Double) -> String = { $0.trimmed }

    var body: some View {
        HStack {
            Subtext(label)
            Spacer()
            Button { change(-step) } label: { stepperIcon("minus") }
                .disabled(value <= range.lowerBound)
            Text(format(value))
                .font(.system(.body, design: .rounded, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText(value: value))
                .frame(minWidth: 64)
            Button { change(step) } label: { stepperIcon("plus") }
                .disabled(value >= range.upperBound)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(format(value))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: change(step)
            case .decrement: change(-step)
            @unknown default: break
            }
        }
    }

    private func change(_ delta: Double) {
        withAnimation(.snappy) {
            value = min(max(value + delta, range.lowerBound), range.upperBound)
        }
    }

    private func stepperIcon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(.footnote, weight: .bold))
            .frame(width: 30, height: 30)
            .overlay { Circle().stroke(.primary, lineWidth: 1.5) }
            .contentShape(Circle())
    }
}

/// Five tick marks, like the dial's detents. Tap a tick to rate.
struct TickRating: View {
    @Binding var rating: Int
    var isEditable = true

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...5, id: \.self) { value in
                Capsule()
                    .fill(value <= rating ? Color.primary : Palette.line)
                    .frame(width: 4, height: value <= rating ? 18 : 12)
                    .frame(width: 14, height: 22, alignment: .bottom)
                    .contentShape(.rect)
                    .onTapGesture {
                        guard isEditable else { return }
                        withAnimation(.snappy) { rating = value == rating ? 0 : value }
                    }
            }
        }
        .sensoryFeedback(.selection, trigger: rating)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rating")
        .accessibilityValue("\(rating) of 5")
        .accessibilityAdjustableAction { direction in
            guard isEditable else { return }
            switch direction {
            case .increment: rating = min(rating + 1, 5)
            case .decrement: rating = max(rating - 1, 0)
            @unknown default: break
            }
        }
    }
}

// MARK: - Form fields

/// Minimal text field with a subtext label and a hairline underneath.
struct FieldRow: View {
    let label: String
    @Binding var text: String
    var prompt: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Subtext(label)
            TextField(label, text: $text, prompt: Text(prompt), axis: .vertical)
                .boldLabel()
            Hairline()
        }
    }
}

/// Numeric field variant.
struct NumberFieldRow: View {
    let label: String
    @Binding var value: Int
    var unit: String = ""

    private var optionalValue: Binding<Int?> {
        Binding(
            get: { value == 0 ? nil : value },
            set: { value = $0 ?? 0 }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Subtext(label)
            HStack {
                // Show 0 as an empty field with a placeholder, so typing doesn't produce "0650".
                TextField(label, value: optionalValue, format: .number, prompt: Text("0"))
                    .numberKeyboard()
                Text(unit).foregroundStyle(Palette.mute)
            }
            .boldLabel()
            Hairline()
        }
    }
}

/// Shared chrome for add/edit sheets: Cancel, title, Save.
struct SheetScaffold<Content: View>: View {
    let title: String
    var saveTitle = "Save"
    var canSave = true
    let onSave: () -> Void
    @ViewBuilder var content: Content

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Cancel") { dismiss() }
                    .foregroundStyle(Palette.mute)
                Spacer()
                Text(title)
                Spacer()
                Button(saveTitle) {
                    onSave()
                    // Persist right away instead of waiting for autosave,
                    // so edits survive the app being closed immediately.
                    try? modelContext.save()
                    dismiss()
                }
                .disabled(!canSave)
                .opacity(canSave ? 1 : 0.3)
            }
            .boldLabel()
            .buttonStyle(.plain)
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 24)
            .padding(.bottom, 18)

            Rule().padding(.horizontal, Metrics.margin)

            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    content
                }
                .padding(Metrics.margin)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .paperBackground()
        .presentationBackground { PaperBackground() }
    }
}

extension View {
    @ViewBuilder
    func numberKeyboard() -> some View {
        #if os(iOS)
        keyboardType(.numberPad)
        #else
        self
        #endif
    }

    @ViewBuilder
    func hiddenNavigationBar() -> some View {
        #if os(iOS)
        toolbar(.hidden, for: .navigationBar)
        #else
        self
        #endif
    }
}
