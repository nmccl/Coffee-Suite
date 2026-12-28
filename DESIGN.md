# Design System — Noah McClung apps

One visual world shared by every app and by [noahmcclung.com](https://www.noahmcclung.com/).
Drop this file into a new project and copy the two Swift files at the bottom (`Theme.swift`, `DialNavigator.swift`).
SwiftUI, iOS 27+, no third-party dependencies.

---

## 1. Principles

- **Ink on paper.** Pure monochrome. Hierarchy comes from weight, size, spacing and line, never from color.
  The only exception is the system red on destructive swipe actions.
- **Custom and tactile over stock.** No tab bars and no stock lists. Prefer gestures with physical feel:
  detents, momentum, haptics, things that print, tear, stamp and turn. Every custom control still gets
  a VoiceOver and Reduce Motion path.
- **Technical-drawing details.** Thick 2pt rules, hairlines, tick marks, dashed perforations, numbered indexes
  (`01`, `02`), leader-line callouts.
- **Own the layout, not just the style.** A font and a palette aren't ownable. Layouts and interactions are, so design them fresh.
  Don't copy reference apps.
- **Honest data.** When a number is estimated, mark it (`≈`) and say where it comes from.

## 2. Color tokens

| Token | Light | Dark | Use |
|---|---|---|---|
| `Palette.ink` | `#0D0D0C` | `#F8F7F4` | Text, strokes, fills (`.primary` resolves to it at the root) |
| `Palette.paper` | `#F8F7F4` | `#0D0D0C` | Page background |
| `Palette.raised` | `#FFFFFF` | `#1A1A18` | Tickets, dials, cards |
| `Palette.mute` | `#6F6E69` | `#A3A29C` | Subtexts, secondary values, leader lines |
| `Palette.line` | ink @ 10% | ink @ 10% | Hairlines, empty ticks |

Set `.foregroundStyle(Palette.ink)` and `.tint(Palette.ink)` on the root view.
Appearance (System / Light / Dark) is applied through `window.overrideUserInterfaceStyle`.
`preferredColorScheme(nil)` doesn't reliably return to System after an override.

## 3. Typography

| Role | Spec | SwiftUI |
|---|---|---|
| Page title | SF Pro Semibold, Title 2 | `.font(.system(.title2, weight: .semibold))` |
| Label / row title | SF Pro Semibold, Body | `.boldLabel()` |
| **Subtext** | **Monospaced, UPPERCASE, 11pt, +0.12em tracking, mute** | `Subtext("Las Vegas, NV")` |
| Subtext (small) | Monospaced, UPPERCASE, 13pt, +0.08em tracking, mute | `Subtext("…", size: .small)` |
| Big numbers | SF Pro Rounded Semibold, monospaced digits | `.font(.system(.title3, design: .rounded, weight: .semibold)).monospacedDigit()` |
| Ticket / receipt | SF Mono | `.font(.mono(.callout))` |

**Subtext rules (match the portfolio):**
- Always uppercase, monospaced, tracked out and muted. The web uses JetBrains Mono, the apps use SF Mono.
- Dates use dots: `12.26.2026` (`date.dotted`).
- Pairs are separated by three spaces: `SAT   12.26.2026`, `LAS VEGAS, NV   12.26.2026`.
- Inline separators are a middle dot with spaces: `10 OZ CUP · ≈ 126 MG`.
- Indexes are two digits: `01`, `02` (`index.indexLabel`).
- Section labels are subtexts over a hairline (`SectionLabel`), not bold headers.

## 4. Layout

- Page margin **28pt** (`Metrics.margin`), row spacing **18**, section spacing **34**.
- Page top: `PageTitle(title, subtext:)`, with the large title on the left and a subtext (plus an optional round action) on the right.
- Lists: `IndexRow` (index · title · subtext detail · trailing value) separated by `Hairline()`.
- Primary actions are full-width pills (`OutlineButtonStyle`, with `filled: true` for the main one). Pin them to the
  bottom with `.safeAreaInset(edge: .bottom)` when the content above them changes height.
- Center full-screen overlays on the **screen**, not the safe area (`.ignoresSafeArea()` on a GeometryReader).
- A paper strip sits behind the status bar so scrolled content never runs under the clock.

## 5. Components (in `Theme.swift`)

| Component | What it is |
|---|---|
| `PaperBackground`, `.paperBackground()` | Full-bleed paper |
| `Subtext` | The portfolio subtext |
| `PageTitle` | Title + subtext + optional trailing action |
| `SectionLabel` | Subtext + hairline |
| `IndexRow` | Numbered list row |
| `Rule` / `Hairline` / `DashedRule` | 2pt rule, 1pt 10% line, receipt perforation |
| `OutlineButtonStyle` | Pill button, outlined or filled; dims when disabled |
| `IconButton` | Round outlined icon action (`plus`) |
| `Chip`, `ChipPicker`, `ChipRow` | Capsule chips in subtext type for single-select or actions; rows bleed to the screen edge |
| `ValueStepper` | `LABEL   −  20 g  +` with round buttons, haptic ticks and VoiceOver adjustable |
| `TickRating` | Five tick marks as a 0–5 rating, like dial detents |
| `FieldRow`, `NumberFieldRow` | Subtext label, bold field, hairline. Number fields bind through `Int?` with a `"0"` prompt |
| `SheetScaffold` | Cancel · Title · Save sheet chrome that saves explicitly |
| `EmptyLine` | Muted placeholder sentence |

## 6. Signature interaction: the dial (`DialNavigator.swift`)

Top-level navigation is a **half-circle dial that rolls out of the left screen edge**, not a tab bar.

- **Open:** drag right from the left edge. The dial rolls out (it slides and rotates in), and the page behind blurs (8pt),
  dims and scales to 0.96. A tap on the thin edge handle opens it and leaves it open.
- **Turn:** keep the thumb down and slide up or down, at 0.5° per point with 30° between pages. Pages sit around the rim like
  radio stations, with minor ticks every 6°. A fixed notch sits at 3 o'clock, and stations fade as they turn away.
- **Haptics:** `.selection` each time a page crosses the notch, and `.impact(.medium)` on commit.
- **Physics:** rubber-band past the ends. On lift, a flick adds damped momentum (at most one extra page), then it
  springs to the detent.
- **Commit:** the page swaps instantly behind the blur, then the dial rolls away and the page comes into focus.
- **Pushed screens:** call `.suspendsDial()` so the edge belongs to the system back swipe.
- **Accessibility:** Reduce Motion fades instead of spinning. VoiceOver gets an adjustable "Page" element on the edge
  (swipe up and down) plus named actions for every page.

To reuse it, change the `Page` enum (cases, titles, SF Symbols), wrap the root in `DialNavigator(selection:isEnabled:)`,
and inject a `DialController` with `.environment(...)`.

Lessons learned while building it:
- Taps and drags on the edge share **one** `DragGesture(minimumDistance: 0)`, so they can never both fire.
- Give the full-screen dial layer `alignment: .topLeading`, or the edge strip ends up centered on screen.
- Station hit areas must hug the label (`contentShape` before the frame), because neighbors overlap near the hub.

## 7. Motion and haptics vocabulary

| Moment | Motion | Haptic |
|---|---|---|
| Value changes (stepper, chip, rating) | `.snappy` | `.selection` |
| Something morphs (drawing, layout) | `.spring(duration: 0.5–0.6, bounce: 0.15)` | none |
| Something is committed (dial, log, stamp) | spring with a little bounce | `.impact(.medium/.heavy)` |
| Something new prints or tears | asymmetric transition: tear out and drop, then print in with a 0.2s delay | `.impact(.light)` |
| Reduce Motion | crossfades, no spins or travel | unchanged |

## 8. Platform lessons (SDK 27)

- `@State` is a macro. In editors, declare `@State private var x: T` with no default and assign it in `init`.
- Swipe actions outside `List` need `.swipeActionsContainer()` on the ScrollView, and rows need an opaque background.
  Tint non-destructive actions `Palette.mute`; with an ink tint the icon disappears.
- Don't stack two `.sheet` modifiers on one view. Use a single `.sheet(item:)` with a route enum (`EditorRoute`).
- With `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `InsettableShape` types and their helpers must be `nonisolated`.
- Save explicitly (`try? modelContext.save()`) after every edit. Seed only into an empty store.

---

## Appendix A — `Theme.swift`

