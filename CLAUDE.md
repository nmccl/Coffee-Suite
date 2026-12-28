# Coffee Suite — Project Handoff

A minimalist, UI-heavy **coffee enthusiast suite** for the App Store. It grew out of the coffee
recommendation page in the user's personal **BulkingApp** (sibling folder `../BulkingApp`, which must stay untouched).
This file captures every decision made so far. **Status: brand-new Xcode template; nothing built yet.**

## Next step

When the user says "build it", build the full app (in the order under *Build order*), get it polished and verified,
**then** write `BuildAlong.md` (see *Video workflow*). Ask before deviating from the decisions below.

---

## Design direction (decided)

**Keep the style, change the layout.** The user's style: monochrome black/white, off-white paper (`white 0.973`)
in light mode and near-black (`white 0.05`) in dark mode, thick 2pt rules, SF Pro Semibold labels, SF Pro Rounded for big numbers,
SF Symbols line icons, light + dark + "System" appearance setting.

**Do NOT reuse BulkingApp's layout**, which was copied from a reference weather app:
- full-screen grey text menu with the current page in black
- centered caps title → huge number → column strip → "name / centered icon / grey ⁄ **bold**" rows
- header and date with a rule → big centered illustration → label/value rows (the "outfit" screen)

The user's principle: a font and a minimalist style aren't ownable, but a specific layout and its expression are.

**The user strongly prefers custom, tactile UI over standard iOS components.** They rejected a bottom TabView:
"standard generic UI keeps things mediocre." Propose bold interactions first, with accessibility fallbacks.

### Navigation: the dial (signature interaction)
- **Open:** thumb drag from the **left screen edge** rightward. A **half-circle dial** rolls out from the left edge,
  vertically centered, about 60% of the screen width. The current page **blurs, dims, and scales to about 0.96**.
- **Turn:** one continuous gesture. Keep the thumb down and slide up or down to rotate. Pages sit around the arc like radio stations,
  with minor ticks between them. A fixed selection notch sits at 3 o'clock.
- **Haptics:** a quick selection buzz each time a page crosses the notch, and a heavier impact on commit.
- **Physics:** momentum on flick, deceleration, snapping to page detents.
- **Commit:** lifting the thumb rolls the dial back into the edge and the new page comes into focus.
- **Discoverability:** a thin tick or handle on the left edge that can be tapped or dragged.
- **Conflicts:** the dial only on top-level pages. Pushed detail screens keep the system back-swipe.
- **Accessibility:** Reduce Motion means a fade instead of a spin. VoiceOver gets an accessible page menu or rotor.

### Pages (proposed, confirm if unsure)
Today (daily pick and caffeine) · Menu (your drinks) · Brew (recipes and timer) · Journal (cafés and ratings) · Beans · Settings

### Page layout: Ticket + layered cup
- **Ticket:** drinks and the daily pick are shown as a **café order ticket**: SF Mono line items
  (`2× espresso shot`, `8oz whole milk`, `vanilla · 1 pump`), dashed dividers, and a total line (`220 kcal · 150mg`).
  The ticket tears off and a new one prints when the user taps "Another".
- **Layered cup:** an illustrated cup **cross-section** showing the drink's layers (espresso, milk, foam, syrup, ice),
  drawn in the line-art style. Layers **animate** between drinks, so a cortado and a latte look visibly different.
  This means drinks need a structured recipe (layers and amounts), not just a free-text `base` string.

Other feature ideas discussed: caffeine total with a cutoff time and a lock-screen widget, saved exact orders to show the barista,
brew recipes with a pour-over/espresso timer and ratios, café journal with ratings that feeds recommendations, and a bean log.
Daily pick could factor in time of day, weather (iced when hot), and caffeine already consumed.

---

## Reuse from BulkingApp (`../BulkingApp/BulkingApp/`)
Copy and adapt; don't edit BulkingApp itself.
- `CoffeeAdvisor.swift`: the daily-pick algorithm. Weighted by favorite +2.5, `timesHad`×0.25 (capped at 12), calories/200,
  and a recency penalty (×0.2 if had today, ×0.6 if had yesterday). A SplitMix64 seeded RNG with a per-day seed makes the pick stable all day,
  and `shuffle` gives "Another". The pick is persisted in AppStorage (`coffeePickDay`, `coffeePickName`, `coffeeShuffle`).
  Calories-as-bonus was for bulking, so reconsider it for a general coffee app.
- `Models.swift` → `CoffeeDrink` plus a 20-drink starter menu with approximate 16oz whole-milk values.
- `CoffeeView.swift`: the Have It / Logged ✓ (tap to undo) logic, rename-keeps-pick, and the editor sheet. **Copy the logic, not the layout.**
- `Theme.swift`: `SheetScaffold`, `FieldRow`, `NumberFieldRow`, and `OutlineButtonStyle` (dims when disabled) are style-level and fine to reuse.
- `CalorieStore.swift` and `../BulkingApp/CaloriesWidget/`: the App Group and shared UserDefaults pattern for a widget.
- `VlogKit/IconGenerator.swift`: CoreGraphics script that draws light, dark and tinted 1024px app icons.

## Lessons already learned (avoid repeating these bugs)
- **SDK 27 `@State` is a macro.** For editor sheets, declare `@State private var x: T` **without** a default and assign it in `init`.
  Assigning to a `@State` that has a default value doesn't work. Read the `swiftui-whats-new-27` skill references before using new APIs.
- **Swipe actions outside `List`** need `.swipeActionsContainer()` on the ScrollView (iOS 27). Rows need an opaque background.
- **Save explicitly** (`try? modelContext.save()`) after edits, favorites, deletes and undo. Autosave lost edits when the app was killed quickly.
- **Seeding:** only seed when the store is actually empty, not just behind an AppStorage flag. A flag-only guard double-seeded the menu.
- **Number fields:** bind through an `Int?` with a `"0"` prompt so typing doesn't produce "0650".
- **Center full-screen overlays on the screen, not the safe area**: use `.ignoresSafeArea()` on the content and put chrome in a ZStack.
  The top inset is taller than the bottom one, so safe-area centering sits about 14pt low.
- **Fixed-height frames for big SF Symbols** that swap (cup ↔ takeout cup) prevent the layout from jumping.
- `line.2.horizontal` isn't a real SF Symbol; `line.3.horizontal` is.
- **Widget bundle ID** must be prefixed by the app's ID (this app is `com.noahmcclung.CoffeeSuite`, so use `com.noahmcclung.CoffeeSuite.Widget`).
- **App icon:** the asset catalog needs `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`. The Xcode build-setting tool rejected this key in
  BulkingApp, so it had to be added to the app target's configs in `project.pbxproj` directly, with the user told about it.
- **Running `swiftc` scripts from the agent shell** needs `-module-cache-path /tmp/...` because of the sandbox.
- Verify UI with the `device-interaction` skill via a subagent on the "iPhone 18 Pro (27.2)" simulator. It caught real bugs every time.

## Video workflow
The user records **YouTube coding vlogs**. After the app is finished:
- Write `BuildAlong.md`: a collaborative, step-by-step rebuild. Some steps say "Claude writes this" and others give the user code plus
  instructions to type, so the video shows natural construction, not B-roll followed by a finished product.
- Each step must compile and visibly change the preview, with a 🎬 filming tip.
- **Verify the steps programmatically:** apply them to a scratch copy and diff against the finished code.
- Keep a backup of finished files outside compiled folders, for example `VlogKit/Finished/*.swift.txt`.
- A debug-only `-demoData` launch argument that seeds realistic data into an empty store worked well in BulkingApp.

## Conventions
- Swift 5 mode, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, iOS 27 deployment target, SwiftData, Swift Testing, no Combine.
- Markdown tables always use leading and trailing pipes.
- Commit only when the user asks.
- The user's pronouns are unknown, so use they/them.
