#!/usr/bin/env python3
"""Coffee Suite build-along: one source of truth for the on-camera rebuild.

    python3 VlogKit/buildalong.py snapshot   # copy the app's current sources into VlogKit/Finished
    python3 VlogKit/buildalong.py generate   # write VlogKit/Start, VlogKit/Pieces and BuildAlong.md
    python3 VlogKit/buildalong.py verify     # replay every step on a scratch copy, build each, diff the end

Every step is defined once below, so the doc, the staged files and the verification can't drift apart.
Nothing in VlogKit is compiled into the app.
"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "Coffee Suite")
KIT = os.path.join(ROOT, "VlogKit")
FINISHED = os.path.join(KIT, "Finished")
START = os.path.join(KIT, "Start")
PIECES = os.path.join(KIT, "Pieces")


def finished(name):
    with open(os.path.join(FINISHED, name + ".txt")) as f:
        return f.read()


def between(text, start, end):
    """Slice of `text` from `start` (inclusive) up to `end` (exclusive)."""
    i = text.index(start)
    j = text.index(end, i)
    return text[i:j]


def cut(text, block):
    assert text.count(block) == 1, f"block not unique: {block[:60]!r}"
    return text.replace(block, "")


# ---------------------------------------------------------------------------
# Staged files
# ---------------------------------------------------------------------------

def staged():
    """Every file Claude writes during the build, keyed by piece name."""
    p = {}

    # --- Theme part 1: tokens only. The subtext is typed on camera.
    theme = finished("Theme.swift")
    p["01-Theme.swift"] = (
        theme[: theme.index("// MARK: - Type")]
        + between(theme, "// MARK: - Type", "/// Portfolio-style subtext")
        + "// MARK: - Surfaces\n\n"
        + between(theme, "struct PaperBackground: View {", "/// Thick horizontal divider.")
    ).rstrip() + "\n"

    p["02-Theme.swift"] = theme
    p["02-ContentView.swift"] = SAMPLER

    # --- Models without the two drinks typed on camera.
    p["03-Models.swift"] = cut(finished("Models.swift"), MACCHIATO_CORTADO)

    # --- Cup with flat fills; the line-art fills are typed on camera.
    cup = finished("LayeredCup.swift")
    p["03-LayeredCup.swift"] = cup.replace(LAYER_FILL_FINAL, LAYER_FILL_STAGED)

    # --- Ticket without the tear-off modifier.
    p["06-OrderTicket.swift"] = cut(finished("OrderTicket.swift"), TEAR_OFF + "\n")

    # --- Today's logic. DrinkStore waits for EditorRoute; Today fades for now.
    p["07-CoffeeAdvisor.swift"] = finished("CoffeeAdvisor.swift")
    p["07-DrinkStore.swift"] = cut(finished("DrinkStore.swift"), EDITOR_ROUTE)
    p["07-PreviewData.swift"] = finished("PreviewData.swift")
    p["07-MyApp.swift"] = finished("MyApp.swift")
    p["07-TodayView.swift"] = finished("TodayView.swift").replace(TRANSITION_FINAL, TRANSITION_STAGED)

    # --- The dial, without its feel (rubber band + haptics).
    dial = finished("DialNavigator.swift").replace(TURN_FINAL, TURN_STAGED)
    p["09-DialNavigator.swift"] = cut(dial, DIAL_HAPTICS)
    p["09-DemoData.swift"] = finished("DemoData.swift")
    content = finished("ContentView.swift").replace(ALL_CASES, TODAY_ONLY)
    p["09-ContentView.swift"] = content.replace("#Preview {", COMING_SOON + "#Preview {", 1)

    p["11-MenuView.swift"] = finished("MenuView.swift")
    brew = finished("BrewView.swift")
    p["12-BrewView.swift"] = brew.replace(between(brew, "/// A ring of 60 ticks", "#Preview {"), RING_STAGED)
    p["14-JournalView.swift"] = finished("JournalView.swift")
    p["14-BeansView.swift"] = finished("BeansView.swift")
    p["15-SettingsView.swift"] = finished("SettingsView.swift")
    return p


# ---------------------------------------------------------------------------
# Snippets (finished text is read from VlogKit/Finished at runtime where possible)
# ---------------------------------------------------------------------------

SAMPLER = '''import SwiftUI

/// A tour of the design kit. Step 9 replaces it with the real app.
struct ContentView: View {
    @State private var method = "Pour Over"
    @State private var dose = 20.0
    @State private var rating = 4

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.rowSpacing) {
                PageTitle("Coffee Suite", subtext: "Las Vegas, NV   \\(Date.now.dotted)")

                SectionLabel("Menu")
                IndexRow(index: 1, title: "Cortado", detail: "Gibraltar · ≈ 126 mg") {
                    Image(systemName: "star.fill").font(.footnote)
                }
                Hairline()
                IndexRow(index: 2, title: "Flat White", detail: "6 oz cup · ≈ 126 mg") {
                    EmptyView()
                }
                Hairline()

                SectionLabel("Controls")
                    .padding(.top, 16)
                ChipPicker(options: ["Pour Over", "French Press", "AeroPress"], selection: $method, title: { $0 })
                ValueStepper(label: "Coffee", value: $dose, range: 5...60) { "\\($0.trimmed) g" }
                HStack {
                    Subtext("Rating")
                    Spacer()
                    TickRating(rating: $rating)
                }

                HStack(spacing: 14) {
                    Button("Another") {}
                        .buttonStyle(OutlineButtonStyle())
                    Button("Have It") {}
                        .buttonStyle(OutlineButtonStyle(filled: true))
                }
                .padding(.top, 12)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 12)
        }
        .paperBackground()
    }
}

#Preview {
    ContentView()
}
'''

SUBTEXT_TYPED = '''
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
        formatted(.verbatim("\\(month: .twoDigits).\\(day: .twoDigits).\\(year: .defaultDigits)", timeZone: .current, calendar: .current))
    }
}
'''

HELLO = '''        Text("Hello, world!")
            .padding()
'''

HELLO_SUBTEXT = '''        VStack(alignment: .leading, spacing: 10) {
            Text("Coffee Suite")
                .font(.system(.title2, weight: .semibold))
            HStack {
                Subtext("Las Vegas, NV")
                Spacer()
                Subtext(Date.now.dotted)
            }
        }
        .padding(Metrics.margin)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .paperBackground()
'''

RISTRETTO = '''            CoffeeDrink(name: "Ristretto", vessel: .demitasse,
                        layers: [.init(.ristretto, 1)]),
'''

MACCHIATO_CORTADO = '''            // Espresso "marked" with a spoonful of foam.
            CoffeeDrink(name: "Macchiato", vessel: .demitasse,
                        layers: [.init(.espresso, 1), .init(.foam, 0.5)]),
            CoffeeDrink(name: "Cortado", vessel: .gibraltar,
                        layers: [.init(.espresso, 2), .init(.milk, 2)]),
'''

LAYER_FILL_STAGED = '''    var body: some View {
        // Flat for now: coffee dark, everything else light.
        Rectangle().fill(Color.primary.opacity(kind.isCoffee ? 0.85 : 0.1))
    }
'''

TRANSITION_STAGED = '''    private var ticketTransition: AnyTransition {
        // A plain fade for now.
        .opacity
    }
'''

TURN_STAGED = '''    private func turn(by verticalTranslation: CGFloat) {
        rotation = dragStartRotation + Double(verticalTranslation) * degreesPerPoint
        notchIndex = clampedIndex(rotation / step)
    }
'''

DIAL_HAPTICS_ANCHOR = '''            // Center the dial on the physical screen, not the safe area.
            .ignoresSafeArea()
        }
'''

DIAL_HAPTICS = '''        .sensoryFeedback(.selection, trigger: notchIndex)
        .sensoryFeedback(.impact(weight: .medium), trigger: commits)
'''

ALL_CASES = '''                case .today: TodayView()
                case .menu: MenuView()
                case .brew: BrewView()
                case .journal: JournalView()
                case .beans: BeansView()
                case .settings: SettingsView()
'''

TODAY_ONLY = '''                case .today: TodayView()
                default: ComingSoonPage(page: page)
'''

COMING_SOON = '''/// Stand-in for pages that aren't built yet. Deleted in the last step.
private struct ComingSoonPage: View {
    let page: Page

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: page.symbol)
                .font(.system(size: 54, weight: .light))
            Text(page.title)
                .font(.system(.title2, weight: .semibold))
            Subtext("Coming up next")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

'''

RING_STAGED = '''/// A placeholder ring until the ticks are drawn.
private struct BrewRing: View {
    let progress: Double
    let stepMarks: [Double]

    var body: some View {
        Circle().stroke(Palette.line, lineWidth: 2)
    }
}

'''


def load_finished_snippets():
    """Snippets that must match the finished code exactly, read from the backups."""
    global LAYER_FILL_FINAL, TEAR_OFF, EDITOR_ROUTE, TRANSITION_FINAL, TURN_FINAL, RING_FINAL
    cup = finished("LayeredCup.swift")
    LAYER_FILL_FINAL = between(between(cup, "struct LayerFill: View {", "#Preview {"), "    var body: some View {", "}\n\n")[:-0 or None]
    # Up to and including the closing brace of `body`.
    block = between(cup, "struct LayerFill: View {", "#Preview {")
    start = block.index("    var body: some View {")
    end = block.rindex("    }\n}\n")
    LAYER_FILL_FINAL = block[start:end] + "    }\n"
    TEAR_OFF = between(finished("OrderTicket.swift"), "/// Tearing a ticket off", "#Preview {")[:-1]
    EDITOR_ROUTE = between(finished("DrinkStore.swift"), "/// One sheet for both", "/// Logging shared")
    today = finished("TodayView.swift")
    TRANSITION_FINAL = between(today, "    private var ticketTransition: AnyTransition {", "    // MARK: Actions")[:-1]
    dial = finished("DialNavigator.swift")
    TURN_FINAL = between(dial, "    private func turn(by verticalTranslation: CGFloat) {", "    private func finishDrag")[:-1]
    RING_FINAL = between(finished("BrewView.swift"), "/// A ring of 60 ticks", "#Preview {")


# ---------------------------------------------------------------------------
# Steps
# ---------------------------------------------------------------------------
# ops: ("claude", file, piece) | ("replace", file, find, new) | ("after", file, anchor, new)
#      ("before", file, anchor, new) | ("delete", file, block)

def steps():
    return [
        dict(
            title="Paper, ink and the portfolio subtext", minutes="6–8", who="both",
            cameras="A (screen) for the Claude part → C (hands) → A while typing → B (face) for the reveal",
            say="Every app I make shares one visual world with my website. It starts with three colors and one tiny label style.",
            ops=[("claude", "Theme.swift", "01-Theme.swift"),
                 ("after", "Theme.swift", between(finished("Theme.swift"), "extension View {\n    /// The semibold", "/// Portfolio-style subtext")[:-1], SUBTEXT_TYPED),
                 ("replace", "ContentView.swift", HELLO, HELLO_SUBTEXT)],
            prompt="Create Theme.swift with the app's color tokens from VlogKit/Pieces/01-Theme.swift.txt.",
            notes=["**You type:** the `Subtext` view and the dotted date, right below the `extension View { … }` block in `Theme.swift`.",
                   "**You type:** the new `body` for `ContentView` so the preview shows it off."],
            check="Preview `ContentView.swift`: off-white paper, \"Coffee Suite\", and `LAS VEGAS, NV` / `12.28.2026` in tracked-out grey mono.",
            tip="Put the preview next to noahmcclung.com in a browser. The subtexts match exactly, and that's the hook for the whole video."),
        dict(
            title="The component kit", minutes="3", who="claude",
            cameras="A (screen), speed-ramp the generation, then hold on the preview",
            say="Rules, hairlines, numbered rows, chips, steppers, a tick rating. Five minutes of components and the whole app's look is done.",
            ops=[("claude", "Theme.swift", "02-Theme.swift"), ("claude", "ContentView.swift", "02-ContentView.swift")],
            prompt="Fill out Theme.swift with the full component kit from VlogKit/Pieces/02-Theme.swift.txt, and turn ContentView into the sampler in VlogKit/Pieces/02-ContentView.swift.txt.",
            check="Preview `ContentView.swift`: a sampler page with indexed rows, chips, a stepper, tick rating and pill buttons. Switch the canvas to Live and tap the chips, stepper and ticks.",
            tip="Live preview and tap every control. The selection haptics won't fire in the canvas, so say they're coming in the phone shot."),
        dict(
            title="Drinks as recipes, and the cup", minutes="4", who="claude",
            cameras="A (screen) → B (face) explaining vessels",
            say="A latte isn't a text field. It's espresso, steamed milk and foam, in a 10 oz cup. So every drink is a stack of layers in a real vessel.",
            ops=[("claude", "Models.swift", "03-Models.swift"), ("claude", "LayeredCup.swift", "03-LayeredCup.swift")],
            prompt="Create Models.swift from VlogKit/Pieces/03-Models.swift.txt and LayeredCup.swift from VlogKit/Pieces/03-LayeredCup.swift.txt.",
            check="Preview `LayeredCup.swift` in Live mode and tap **Next**: the vessel morphs between demitasse, 6 oz cup, 10 oz cup, mug and tall glass. Layers are still flat grey.",
            tip="Tap Next slowly for one full loop. The morph between the demitasse and the tall glass is the best B-roll in the video."),
        dict(
            title="Real coffee, not café chains", minutes="2", who="you",
            cameras="B (face) for the rant → C (hands) → A",
            say="A macchiato is a shot of espresso *marked* with a spoon of foam, not a caramel milkshake. A cortado is equal parts espresso and milk in a Gibraltar glass.",
            ops=[("after", "Models.swift", RISTRETTO, MACCHIATO_CORTADO)],
            notes=["**You type:** the two drinks right below the Ristretto entry in `starterMenu()`."],
            check="Preview `LayeredCup.swift` and tap **Next** past Ristretto: the Macchiato (a dot of foam on one shot) and the Cortado in its Gibraltar now appear.",
            tip="Cut to a real cortado on the counter (angle E), then back to the preview."),
        dict(
            title="Line-art fills", minutes="3", who="you",
            cameras="C (hands) → A, then a long hold on the preview",
            say="It's monochrome, so the layers need texture: dots for foam, lines for water, solid ink for espresso. Like a technical drawing.",
            ops=[("replace", "LayeredCup.swift", LAYER_FILL_STAGED, None)],  # filled in below
            notes=["**You type:** the `body` of `LayerFill` at the bottom of `LayeredCup.swift`."],
            check="Preview `LayeredCup.swift`: foam is dotted, water is lined, syrup is hatched, and espresso is solid ink.",
            tip="Type the `case .foam` line last and let the preview refresh on camera. The dots popping in is very satisfying."),
        dict(
            title="The order ticket", minutes="2", who="claude",
            cameras="A (screen)",
            say="Each drink prints as a café order ticket: mono line items, perforations and a torn edge.",
            ops=[("claude", "OrderTicket.swift", "06-OrderTicket.swift")],
            prompt="Create OrderTicket.swift from VlogKit/Pieces/06-OrderTicket.swift.txt.",
            check="Preview `OrderTicket.swift`: a white receipt under a black slot, CORTADO, `2× espresso shot`, `2oz whole milk`, and `≈ 43 kcal · 126 mg`.",
            tip="Zoom the canvas in on the zigzag edge and the ≈ sign, then explain the USDA numbers."),
        dict(
            title="Today: the daily pick", minutes="4", who="claude",
            cameras="A (screen) → B (face) explaining the algorithm",
            say="The pick is seeded by the date, so it stays put all day. Favorites, recency, your café ratings and caffeine left all tilt the odds.",
            ops=[("claude", "CoffeeAdvisor.swift", "07-CoffeeAdvisor.swift"), ("claude", "DrinkStore.swift", "07-DrinkStore.swift"),
                 ("claude", "PreviewData.swift", "07-PreviewData.swift"), ("claude", "MyApp.swift", "07-MyApp.swift"),
                 ("claude", "TodayView.swift", "07-TodayView.swift")],
            prompt="Add the Today page: create CoffeeAdvisor.swift, DrinkStore.swift, PreviewData.swift and TodayView.swift, and update MyApp.swift, from the 07- files in VlogKit/Pieces.",
            check="Preview `TodayView.swift` in Live mode: caffeine ticks, the cup, the ticket and the pinned buttons. **Another** just crossfades for now, and **Have It** stamps the ticket and fills the ticks.",
            tip="Tap Have It on camera. The stamp slams in, which sets up the next step."),
        dict(
            title="Tear it off, print a new one", minutes="3", who="you",
            cameras="C (hands) → A → D (phone) once it runs",
            say="Swapping drinks should feel like tearing a ticket off the printer, not a fade.",
            ops=[("before", "OrderTicket.swift", "#Preview {", None), ("replace", "TodayView.swift", TRANSITION_STAGED, None)],
            notes=["**You type:** the `TearOff` modifier at the bottom of `OrderTicket.swift`, above `#Preview`.",
                   "**You type:** the new `ticketTransition` in `TodayView.swift`."],
            check="Live preview `TodayView.swift`, tap **Another**: the old ticket swings down and drops, then a new one prints out of the slot while the cup morphs.",
            tip="Record this one at 120fps on the phone (angle D) for slow motion."),
        dict(
            title="The dial", minutes="5", who="claude",
            cameras="A (screen) → D (phone, overhead) for the first pull",
            say="No tab bar. Pull from the left edge and a dial rolls out. Keep your thumb down and turn it like a radio.",
            ops=[("claude", "DialNavigator.swift", "09-DialNavigator.swift"), ("claude", "DemoData.swift", "09-DemoData.swift"),
                 ("claude", "ContentView.swift", "09-ContentView.swift")],
            prompt="Add the dial: create DialNavigator.swift and DemoData.swift and replace ContentView.swift, from the 09- files in VlogKit/Pieces.",
            check="**Run** on the simulator (⌘R): drag from the left edge, keep holding, slide down. The dial turns and pages switch on release. The other pages show \"Coming up next\". There's no rubber band at the ends and no haptics yet.",
            tip="Pull the dial back and forth past the ends to show it just stops dead. Next step fixes that."),
        dict(
            title="Give the dial its feel", minutes="3", who="you",
            cameras="C (hands) → A → D (phone, overhead, audio on) for the haptics",
            say="Two things make it feel physical: a rubber band at the ends, and a click every time a page crosses the notch.",
            ops=[("replace", "DialNavigator.swift", TURN_STAGED, None), ("after", "DialNavigator.swift", DIAL_HAPTICS_ANCHOR, DIAL_HAPTICS)],
            notes=["**You type:** the new `turn(by:)` in `DialNavigator.swift`.",
                   "**You type:** the two `.sensoryFeedback` lines at the end of `body`."],
            check="**Run on your iPhone**: each page clicks as it passes the notch, and lifting gives a heavier thunk. Past Today or Settings the dial stretches and springs back.",
            tip="Put a lav mic near the phone. You can hear the Taptic Engine ticks in a quiet room."),
        dict(
            title="Menu", minutes="3", who="both",
            cameras="A (screen) → D (phone) for the editor",
            say="Every drink is editable layer by layer, and the cup redraws while you build it.",
            ops=[("claude", "MenuView.swift", "11-MenuView.swift"),
                 ("after", "ContentView.swift", "                case .today: TodayView()\n", "                case .menu: MenuView()\n")],
            prompt="Create MenuView.swift from VlogKit/Pieces/11-MenuView.swift.txt.",
            notes=["**You type:** one line in `ContentView`'s `switch`, under `case .today`."],
            check="Run: dial to **Menu** for the 01–17 list and filter chips. Open a drink to see Show Barista, and in **Edit** switch the vessel and add a layer while the cup morphs.",
            tip="Show that the dial handle disappears on the detail page and the back swipe works. That's the dial being polite."),
        dict(
            title="Brew", minutes="2", who="both",
            cameras="A (screen)",
            say="Guided recipes: pour over, French press, AeroPress, moka and espresso. Change the dose and the water updates.",
            ops=[("claude", "BrewView.swift", "12-BrewView.swift"),
                 ("after", "ContentView.swift", "                case .menu: MenuView()\n", "                case .brew: BrewView()\n")],
            prompt="Create BrewView.swift from VlogKit/Pieces/12-BrewView.swift.txt.",
            notes=["**You type:** `case .brew: BrewView()` under the Menu case."],
            check="Preview `BrewView.swift`: method chips, recipe steppers, a big 0:00 inside a plain circle, and the steps list.",
            tip="Say the plain circle is a placeholder: it should look like the dial."),
        dict(
            title="The brew ring", minutes="3", who="you",
            cameras="C (hands) → A → E (real pour over) synced with the timer",
            say="Same tick marks as the dial, so the timer feels like part of the same machine.",
            ops=[("replace", "BrewView.swift", RING_STAGED, None)],
            notes=["**You type:** replace the placeholder `BrewRing` at the bottom of `BrewView.swift` with the real ring and its `RingTicks` shape."],
            check="Live preview `BrewView.swift` and press **Start**: 60 ticks fill clockwise, long ticks mark each step, and the step label changes at 0:45.",
            tip="Brew a real V60 on camera (angle E) with the phone propped up running the timer."),
        dict(
            title="Journal and Beans", minutes="4", who="both",
            cameras="A (screen) → B (face) for the bug story",
            say="Real bug from building this: two sheets on one view and the plus button just did nothing. The fix is one sheet driven by a route.",
            ops=[("before", "DrinkStore.swift", "/// Logging shared by Today and the Menu.", None),
                 ("claude", "JournalView.swift", "14-JournalView.swift"), ("claude", "BeansView.swift", "14-BeansView.swift"),
                 ("after", "ContentView.swift", "                case .brew: BrewView()\n", "                case .journal: JournalView()\n                case .beans: BeansView()\n")],
            prompt="Create JournalView.swift and BeansView.swift from the 14- files in VlogKit/Pieces.",
            notes=["**You type first:** `EditorRoute` in `DrinkStore.swift`, above `/// Logging shared by Today and the Menu.`",
                   "**You type last:** the Journal and Beans cases in `ContentView`."],
            check="Run: add a café visit (rating with the ticks, dated `12.28.2026`) and a bag of beans that shows days off roast.",
            tip="Rate a café 5 and mention that it nudges the daily pick toward that drink."),
        dict(
            title="Settings, and the dial is complete", minutes="2", who="both",
            cameras="A (screen) → D (phone) spinning through all six pages",
            say="The last page closes the loop. Every station on the dial is real now.",
            ops=[("claude", "SettingsView.swift", "15-SettingsView.swift"),
                 ("replace", "ContentView.swift", "                case .beans: BeansView()\n                default: ComingSoonPage(page: page)\n",
                  "                case .beans: BeansView()\n                case .settings: SettingsView()\n"),
                 ("delete", "ContentView.swift", COMING_SOON)],
            prompt="Create SettingsView.swift from VlogKit/Pieces/15-SettingsView.swift.txt.",
            notes=["**You type:** swap the `default:` line for `case .settings: SettingsView()`.",
                   "**You delete:** the whole `ComingSoonPage` struct. Nothing uses it anymore."],
            check="Run: all six pages are real. Switch Appearance to Dark and back to System.",
            tip="One continuous take on the phone: turn the dial through every page without lifting, then lift on Today."),
    ]


def resolve(steps_list):
    """Fill in typed ops whose new text is the finished code."""
    fills = {
        4: [MACCHIATO_CORTADO], 5: [LAYER_FILL_FINAL], 8: [TEAR_OFF + "\n", TRANSITION_FINAL],
        10: [TURN_FINAL], 13: [RING_FINAL], 14: [EDITOR_ROUTE],
    }
    for number, step in enumerate(steps_list, 1):
        queue = list(fills.get(number, []))
        ops = []
        for op in step["ops"]:
            if op[0] != "claude" and len(op) > 3 and op[3] is None:
                op = (op[0], op[1], op[2], queue.pop(0))
            ops.append(op)
        step["ops"] = ops
    return steps_list


# ---------------------------------------------------------------------------
# Applying steps
# ---------------------------------------------------------------------------

def apply(op, files, pieces):
    kind, name = op[0], op[1]
    if kind == "claude":
        files[name] = pieces[op[2]]
        return
    text = files[name]
    target = op[2]
    assert text.count(target) == 1, f"{name}: expected exactly one match for {target[:70]!r}"
    if kind == "replace":
        files[name] = text.replace(target, op[3])
    elif kind == "after":
        files[name] = text.replace(target, target + op[3])
    elif kind == "before":
        files[name] = text.replace(target, op[3] + target)
    elif kind == "delete":
        files[name] = text.replace(target, "")


def start_files():
    return {name[:-4]: open(os.path.join(START, name)).read() for name in os.listdir(START) if name.endswith(".swift.txt")}


# ---------------------------------------------------------------------------
# Commands
# ---------------------------------------------------------------------------

def snapshot():
    os.makedirs(FINISHED, exist_ok=True)
    for name in os.listdir(FINISHED):
        os.remove(os.path.join(FINISHED, name))
    for name in sorted(os.listdir(SRC)):
        if name.endswith(".swift"):
            shutil.copy(os.path.join(SRC, name), os.path.join(FINISHED, name + ".txt"))
    print("Finished backups:", len(os.listdir(FINISHED)), "files")


def generate():
    load_finished_snippets()
    pieces = staged()
    for folder in (START, PIECES):
        os.makedirs(folder, exist_ok=True)
        for name in os.listdir(folder):
            os.remove(os.path.join(folder, name))
    for name, text in pieces.items():
        open(os.path.join(PIECES, name + ".txt"), "w").write(text)
    template = lambda path: subprocess.run(["git", "show", f"4742c40:Coffee Suite/{path}"], cwd=ROOT,
                                          capture_output=True, text=True, check=True).stdout
    open(os.path.join(START, "MyApp.swift.txt"), "w").write(template("MyApp.swift"))
    open(os.path.join(START, "ContentView.swift.txt"), "w").write(template("ContentView.swift"))
    render(resolve(steps()))
    print("Pieces:", len(pieces), "· BuildAlong.md written")


def verify():
    load_finished_snippets()
    pieces = staged()
    step_list = resolve(steps())
    scratch = "/tmp/coffee-buildalong"
    shutil.rmtree(scratch, ignore_errors=True)
    shutil.copytree(os.path.join(ROOT, "Coffee Suite.xcodeproj"), os.path.join(scratch, "Coffee Suite.xcodeproj"))
    os.makedirs(os.path.join(scratch, "Coffee Suite"))
    shutil.copytree(os.path.join(SRC, "Assets.xcassets"), os.path.join(scratch, "Coffee Suite", "Assets.xcassets"))

    files = start_files()

    def build(label):
        src = os.path.join(scratch, "Coffee Suite")
        for name in os.listdir(src):
            if name.endswith(".swift"):
                os.remove(os.path.join(src, name))
        for name, text in files.items():
            open(os.path.join(src, name), "w").write(text)
        result = subprocess.run(
            ["xcodebuild", "-project", os.path.join(scratch, "Coffee Suite.xcodeproj"), "-scheme", "Coffee Suite",
             "-destination", "generic/platform=iOS Simulator", "-derivedDataPath", "/tmp/coffee-buildalong-dd",
             "CODE_SIGNING_ALLOWED=NO", "build", "-quiet"],
            capture_output=True, text=True)
        errors = [l for l in (result.stdout + result.stderr).splitlines() if "error:" in l]
        status = "OK " if result.returncode == 0 else "FAIL"
        print(f"{status} {label}")
        for line in errors[:12]:
            print("     ", line)
        return result.returncode == 0

    ok = build("start (template)")
    for number, step in enumerate(step_list, 1):
        for op in step["ops"]:
            apply(op, files, pieces)
        ok = build(f"step {number:02d}: {step['title']}") and ok

    expected = {name[:-4]: open(os.path.join(FINISHED, name)).read() for name in os.listdir(FINISHED)}
    if files.keys() != expected.keys():
        ok = False
        print("File set differs. Missing:", sorted(expected.keys() - files.keys()), "Extra:", sorted(files.keys() - expected.keys()))
    for name in sorted(expected.keys() & files.keys()):
        if files[name] != expected[name]:
            ok = False
            print("DIFF", name)
            subprocess.run(["diff", "-u", "--label", "finished", "--label", "rebuilt", "-", "-"], input=expected[name] + "\0" + files[name], text=True)
    print("VERIFIED: every step builds and the result matches the finished app." if ok else "NOT VERIFIED")
    return ok


# ---------------------------------------------------------------------------
# Rendering BuildAlong.md
# ---------------------------------------------------------------------------

WHO = {"claude": "🤖 Claude writes this", "you": "⌨️ You type this", "both": "🤖 Claude + ⌨️ you"}


def code(text):
    return "```swift\n" + text.rstrip("\n") + "\n```\n"


def render(step_list):
    out = [HEADER]
    for number, step in enumerate(step_list, 1):
        out.append(f"\n---\n\n## Step {number}: {step['title']}\n\n")
        out.append(f"**{WHO[step['who']]}** · ≈ {step['minutes']} min · 🎥 {step['cameras']}\n\n")
        out.append(f"> 🗣️ *\"{step['say']}\"*\n\n")
        notes = list(step.get("notes", []))
        for op in step["ops"]:
            kind, name = op[0], op[1]
            if kind == "claude":
                out.append(f"**🤖 `{name}`.** Ask Claude in Xcode:\n\n> {step['prompt']}\n\n"
                           f"<sub>No Claude on camera? Paste `VlogKit/Pieces/{op[2]}.txt` into `{name}` (create the file if it's new).</sub>\n\n")
                step["prompt"] = "(same prompt, already sent)"
                continue
            if notes:
                out.append(notes.pop(0) + "\n\n")
            if kind == "replace":
                out.append(f"In `{name}`, **find:**\n\n" + code(op[2]) + "\n**Replace it with:**\n\n" + code(op[3]) + "\n")
            elif kind == "after":
                out.append(f"In `{name}`, **find:**\n\n" + code(op[2]) + "\n**Add right below it:**\n\n" + code(op[3]) + "\n")
            elif kind == "before":
                out.append(f"In `{name}`, **find:**\n\n" + code(op[2]) + "\n**Add right above it:**\n\n" + code(op[3]) + "\n")
            elif kind == "delete":
                out.append(f"In `{name}`, **delete:**\n\n" + code(op[2]) + "\n")
        for note in notes:
            out.append(note + "\n\n")
        out.append(f"✅ **Check:** {step['check']}\n\n🎬 *{step['tip']}*\n")
    out.append(FOOTER)
    open(os.path.join(ROOT, "BuildAlong.md"), "w").write("".join(out))


HEADER = open(os.path.join(KIT, "header.md")).read() if os.path.exists(os.path.join(KIT, "header.md")) else ""
FOOTER = open(os.path.join(KIT, "footer.md")).read() if os.path.exists(os.path.join(KIT, "footer.md")) else ""

if __name__ == "__main__":
    command = sys.argv[1] if len(sys.argv) > 1 else "verify"
    {"snapshot": snapshot, "generate": generate, "verify": verify}[command]()
