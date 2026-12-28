import SwiftUI

struct SettingsView: View {
    @AppStorage("appearance") private var appearance: Appearance = .system
    @AppStorage("caffeineLimit") private var caffeineLimit = 400
    @AppStorage("caffeineCutoffHour") private var cutoffHour = 14

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                PageTitle("Settings", subtext: "Version \(version)")
                    .padding(.top, 12)

                SectionLabel("Appearance")
                    .padding(.top, 16)
                ChipPicker(options: Appearance.allCases, selection: $appearance, title: \.title)

                SectionLabel("Caffeine")
                    .padding(.top, 16)
                ValueStepper(label: "Daily limit", value: limitBinding, range: 50...800, step: 25) { "\(Int($0)) mg" }
                ValueStepper(label: "Lighter after", value: cutoffBinding, range: 10...22, step: 1) { hourText(Int($0)) }
                Text("Your own targets. The daily pick leans toward lighter drinks after the cutoff and near your limit.")
                    .font(.footnote)
                    .foregroundStyle(Palette.mute)

                SectionLabel("About")
                    .padding(.top, 16)
                Text("Calories and caffeine are estimates from USDA FoodData Central and standard café recipes. Real values vary by beans, dose and milk. This app isn't medical advice.")
                    .font(.footnote)
                    .foregroundStyle(Palette.mute)
                Text("Everything you log stays on this device.")
                    .font(.footnote)
                    .foregroundStyle(Palette.mute)

                HStack {
                    Subtext("Made by Noah McClung")
                    Spacer()
                    Link(destination: URL(string: "https://www.noahmcclung.com")!) {
                        Subtext("noahmcclung.com")
                    }
                }
                .padding(.top, 24)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, 40)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var limitBinding: Binding<Double> {
        Binding(get: { Double(caffeineLimit) }, set: { caffeineLimit = Int($0) })
    }

    private var cutoffBinding: Binding<Double> {
        Binding(get: { Double(cutoffHour) }, set: { cutoffHour = Int($0) })
    }

    private func hourText(_ hour: Int) -> String {
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: .now) ?? .now
        return date.formatted(.dateTime.hour())
    }
}

#Preview {
    SettingsView()
        .paperBackground()
}
