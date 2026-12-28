import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Recipes

struct BrewStep: Hashable {
    let title: String
    let seconds: Int
    /// Total water poured by the end of this step, as a fraction of the recipe's water.
    var pourTo: Double?
}

struct BrewMethod: Identifiable, Hashable {
    let id: String
    let name: String
    /// Grams of water per gram of coffee (for espresso, grams out per gram in).
    let ratio: Double
    let dose: Double
    /// Celsius, or nil for stovetop methods.
    let temperature: Double?
    let grind: String
    let steps: [BrewStep]

    var totalSeconds: Int { steps.reduce(0) { $0 + $1.seconds } }
    var isEspresso: Bool { id == "espresso" }

    static let all: [BrewMethod] = [
        BrewMethod(id: "pourover", name: "Pour Over", ratio: 16, dose: 20, temperature: 94, grind: "Medium-fine", steps: [
            BrewStep(title: "Bloom", seconds: 45, pourTo: 0.15),
            BrewStep(title: "Pour in slow circles", seconds: 45, pourTo: 0.6),
            BrewStep(title: "Pour to the top", seconds: 45, pourTo: 1),
            BrewStep(title: "Let it draw down", seconds: 45),
        ]),
        BrewMethod(id: "frenchpress", name: "French Press", ratio: 15, dose: 30, temperature: 94, grind: "Coarse", steps: [
            BrewStep(title: "Pour all the water", seconds: 30, pourTo: 1),
            BrewStep(title: "Steep", seconds: 210),
            BrewStep(title: "Break the crust, skim", seconds: 30),
            BrewStep(title: "Plunge slowly and pour", seconds: 30),
        ]),
        BrewMethod(id: "aeropress", name: "AeroPress", ratio: 16, dose: 15, temperature: 85, grind: "Medium-fine", steps: [
            BrewStep(title: "Pour all the water", seconds: 15, pourTo: 1),
            BrewStep(title: "Stir ten times", seconds: 15),
            BrewStep(title: "Cap and steep", seconds: 75),
            BrewStep(title: "Press gently", seconds: 30),
        ]),
        BrewMethod(id: "moka", name: "Moka Pot", ratio: 10, dose: 15, temperature: nil, grind: "Fine", steps: [
            BrewStep(title: "Heat on medium", seconds: 180),
            BrewStep(title: "Coffee flows, lower the heat", seconds: 60),
            BrewStep(title: "Off heat when it sputters", seconds: 15),
        ]),
        BrewMethod(id: "espresso", name: "Espresso", ratio: 2, dose: 18, temperature: 93, grind: "Fine", steps: [
            BrewStep(title: "Pre-infuse", seconds: 6),
            BrewStep(title: "Extract", seconds: 24, pourTo: 1),
        ]),
    ]
}

// MARK: - Page

struct BrewView: View {
    @State private var method = BrewMethod.all[0]
    @State private var dose = BrewMethod.all[0].dose
    @State private var ratio = BrewMethod.all[0].ratio

    @State private var isRunning = false
    @State private var startedAt: Date?
    @State private var accumulated: TimeInterval = 0

    private var water: Double { dose * ratio }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PageTitle("Brew", subtext: "\(method.grind) grind")
                    .padding(.top, 12)

                ChipPicker(options: BrewMethod.all, selection: $method, title: \.name)
                    .padding(.top, 22)

                recipe
                    .padding(.top, 26)

                TimelineView(.animation(minimumInterval: 0.1, paused: !isRunning)) { context in
                    session(at: context.date)
                }
                .padding(.top, 30)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, 40)
        }
        .scrollBounceBehavior(.basedOnSize)
        .onChange(of: method) {
            reset()
            dose = method.dose
            ratio = method.ratio
        }
        .onChange(of: isRunning) { keepAwake(isRunning) }
        .onDisappear { keepAwake(false) }
    }

    // MARK: Recipe

    private var recipe: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionLabel("Recipe")
            ValueStepper(label: "Coffee", value: $dose, range: 5...80, step: 1) { "\($0.trimmed) g" }
            ValueStepper(label: "Ratio", value: $ratio, range: 1...20, step: 0.5) { "1:\($0.trimmed)" }
            Hairline()
            HStack(alignment: .top) {
                stat(method.isEspresso ? "Yield" : "Water", "\(Int(water.rounded())) g")
                stat("Temp", temperatureText)
                stat("Time", clock(method.totalSeconds))
            }
        }
    }

    private var temperatureText: String {
        guard let celsius = method.temperature else { return "Off boil" }
        return Measurement(value: celsius, unit: UnitTemperature.celsius)
            .formatted(.measurement(width: .narrow, usage: .weather, numberFormatStyle: .number.precision(.fractionLength(0))))
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Subtext(label)
            Text(value)
                .font(.system(.title3, design: .rounded, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Session

    private func elapsed(at date: Date) -> TimeInterval {
        accumulated + (startedAt.map { date.timeIntervalSince($0) } ?? 0)
    }

    private func session(at date: Date) -> some View {
        let total = TimeInterval(method.totalSeconds)
        let time = min(elapsed(at: date), total)
        let isDone = time >= total
        let stepIndex = currentStep(at: time)
        let step = method.steps[stepIndex]

        return VStack(spacing: 26) {
            ZStack {
                BrewRing(progress: time / total, stepMarks: stepMarks)
                VStack(spacing: 8) {
                    Text(clock(Int(time)))
                        .font(.system(size: 56, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: false))
                    Subtext(isDone ? "Enjoy" : step.title)
                        .multilineTextAlignment(.center)
                    if !isDone, let pourTo = step.pourTo {
                        Subtext("\(method.isEspresso ? "Out to" : "Pour to") \(Int((water * pourTo).rounded())) g")
                    }
                }
                .frame(width: 170)
            }
            .frame(width: 250, height: 250)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Brew timer")
            .accessibilityValue(isDone ? "Done" : "\(clock(Int(time))), \(step.title)")

            HStack(spacing: 14) {
                Button("Reset", action: reset)
                    .buttonStyle(OutlineButtonStyle())
                    .disabled(time == 0)
                Button(isRunning ? "Pause" : (time > 0 && !isDone ? "Resume" : "Start")) {
                    isDone ? restart() : toggle()
                }
                .buttonStyle(OutlineButtonStyle(filled: true))
            }

            steps(current: isDone ? method.steps.count : stepIndex)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: stepIndex)
        .sensoryFeedback(.success, trigger: isDone) { _, done in done }
        .onChange(of: isDone) { _, done in
            if done { finish() }
        }
    }

    private func steps(current: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionLabel("Steps")
            ForEach(Array(method.steps.enumerated()), id: \.offset) { index, step in
                let start = method.steps.prefix(index).reduce(0) { $0 + $1.seconds }
                let detail = [
                    "\(clock(start))–\(clock(start + step.seconds))",
                    step.pourTo.map { "to \(Int((water * $0).rounded())) g" },
                ].compactMap(\.self).joined(separator: " · ")

                IndexRow(index: index + 1, title: step.title, detail: detail) {
                    if index < current {
                        Image(systemName: "checkmark").font(.footnote.weight(.semibold))
                    }
                }
                .opacity(index < current ? 0.45 : 1)
                .animation(.snappy, value: current)
                Hairline()
            }
        }
    }

    /// Fractions of the total time where each step starts, for the ring's long ticks.
    private var stepMarks: [Double] {
        let total = Double(method.totalSeconds)
        var marks: [Double] = []
        var running = 0
        for step in method.steps {
            marks.append(Double(running) / total)
            running += step.seconds
        }
        return marks
    }

    private func currentStep(at time: TimeInterval) -> Int {
        var running = 0
        for (index, step) in method.steps.enumerated() {
            running += step.seconds
            if time < TimeInterval(running) { return index }
        }
        return method.steps.count - 1
    }

    // MARK: Timer control

    private func toggle() {
        if isRunning {
            accumulated = elapsed(at: .now)
            startedAt = nil
        } else {
            startedAt = .now
        }
        isRunning.toggle()
    }

    private func restart() {
        reset()
        toggle()
    }

    private func finish() {
        accumulated = TimeInterval(method.totalSeconds)
        startedAt = nil
        isRunning = false
    }

    private func reset() {
        isRunning = false
        startedAt = nil
        accumulated = 0
    }

    private func keepAwake(_ awake: Bool) {
        #if canImport(UIKit)
        // Keep the screen on mid-brew, so the timer stays visible with wet hands.
        UIApplication.shared.isIdleTimerDisabled = awake
        #endif
    }

    private func clock(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

/// A ring of 60 ticks that fill as the brew progresses, with long ticks where steps begin.
private struct BrewRing: View {
    let progress: Double
    let stepMarks: [Double]

    private let count = 60

    var body: some View {
        let filled = Int((progress * Double(count)).rounded(.down))
        ZStack {
            RingTicks(fractions: (0..<count).map { Double($0) / Double(count) }, length: 10)
                .stroke(Palette.line, style: StrokeStyle(lineWidth: 2, lineCap: .round))
            RingTicks(fractions: (0..<filled).map { Double($0) / Double(count) }, length: 10)
                .stroke(.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round))
            RingTicks(fractions: stepMarks, length: 20, inset: 14)
                .stroke(.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }
    }
}

private struct RingTicks: Shape {
    let fractions: [Double]
    let length: CGFloat
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2 - inset
        var path = Path()
        for fraction in fractions {
            // Start at 12 o'clock and run clockwise.
            let angle = fraction * 2 * .pi - .pi / 2
            let direction = CGPoint(x: cos(angle), y: sin(angle))
            path.move(to: CGPoint(x: center.x + direction.x * (outer - length), y: center.y + direction.y * (outer - length)))
            path.addLine(to: CGPoint(x: center.x + direction.x * outer, y: center.y + direction.y * outer))
        }
        return path
    }
}

#Preview {
    BrewView()
        .paperBackground()
}
