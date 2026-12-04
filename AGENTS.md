# AGENTS.md

Persistent product and engineering principles for Getting Somewhere. Read this before making changes.

## What this product is

A native iOS personal health analytics app. It helps people understand **how their health and physical capabilities change over time**. The prototype covers daily step count only; the architecture should generalize to resting heart rate, cardiovascular fitness, workout performance, walking speed, and weight without rework.

## Product principles

1. **Longitudinal, not daily.** Default to weeks, months, and years. A single day is context, never a verdict.
2. **No gamification.** No streaks, badges, rings, confetti, or celebratory language. No arbitrary targets (including 10,000 steps) unless the user sets one themselves.
3. **Honest framing.** Show decline as plainly as improvement. Do not editorialize, moralize, or motivate. The user is an adult reading their own data.
4. **Analytical vocabulary.** Baselines, rolling averages, trends, distributions, period-over-period comparison. Prefer a defensible statistic over a reassuring one.
5. **Respect missing data.** A day with no samples is not a zero. Gaps are shown as gaps.
6. **Zero manual entry.** Features must work from data the device already collects.
7. **Local-first.** Data stays on device. No accounts, no backend, no telemetry, no third-party SDKs for now.

## Engineering principles

- **Native frameworks only.** SwiftUI, Swift Charts, HealthKit, Swift Concurrency, Foundation, Swift Testing. Adding any external dependency requires explicit approval.
- **One application target.** No packages, no modules. The folder layout carries the structure.
- **No premature architecture.** The intentional abstractions are the `StepDataSource` protocol and the `Metric` navigation vocabulary (see ARCHITECTURE.md). Do not add coordinators, routers, DI containers, repository layers, or Clean Architecture ceremony.
- **No persistence layer.** HealthKit is the system of record; derived values are recomputed. If performance demands it, cache in memory inside a store — do not introduce SwiftData or Core Data.
- **Pure domain logic.** Analytics live in `Domain/` as pure functions over value types, free of SwiftUI, Charts, and HealthKit imports. This is the layer that gets tests.
- **Stores are thin.** `@Observable @MainActor` types that load data and expose it. Real computation belongs in Domain; views stay declarative.
- **Injection via initializers.** `AppDependencies` is built once in `@main` and passed down. No singletons, no global state, no environment keys for dependencies.
- **Dates normalized at the boundary.** Data sources return start-of-day values in the user's current calendar.
- Follow Swift API Design Guidelines. Comment only where intent is non-obvious; do not narrate code.

## Where code goes

```
App/  Features/{Overview,Movement,Explore,Settings}/  Domain/  Data/  DesignSystem/  PreviewSupport/
```

A feature folder owns its screen, its store, and its components — nothing else. If a second
metric would need a type unchanged, it belongs in `Domain/`, `Data/`, or `DesignSystem/`, not
inside a feature. The Xcode project uses file-system-synchronized groups, so moving a file on
disk is the whole change; never hand-edit `project.pbxproj`.

## SwiftUI conventions

- **Navigation.** One `NavigationStack` inside each tab, never one wrapping the `TabView`. Push
  values (`Metric`), not views; resolve them in `MetricDestination`. A screen never declares its
  own `NavigationStack` — it sets `navigationTitle` and lets its host provide the stack.
- **Store ownership.** `RootView` owns stores with `@State`. Screens take a plain
  `let store: SomeStore`; `@Observable` tracks reads during `body`, so no property wrapper is
  needed to observe. Use `Bindable(store).property` where a binding is required. Never use
  `State(initialValue:)` in a `View.init` to accept an injected object.
- **Surfaces.** Content screens are a `ScrollView` of `cardSurface()` / `CardSection` cards with
  `.screenInsets()`. Screens made of *controls* — Settings, and anything with toggles, pickers,
  or text fields — use `Form`, which handles Dynamic Type row metrics, keyboard avoidance, and
  system restyles that hand-built cards would not. Do not rebuild a form out of cards.
- **Formatting.** Use `FormatStyle` (`value.formatted(.stepCount)`), not `String`-returning
  extensions on `Int` or `Double`.
- **Charts.** Shared marks, scales, and legends live in `DesignSystem/DailyTrendChart.swift` and
  are parameterised on `DatedValue`. Axis arithmetic belongs in `Domain/ChartScale.swift` so it
  can be tested. Metric-specific choices (bar width, number format) are passed in.
- **Previews.** Every screen and component gets a `#Preview`. Use `PreviewStoreHost` and the
  `.typical` / `.sparse` / `.empty` fixtures; include at least one awkward case, not just the
  healthy one.

## Verification

```bash
xcodebuild -project GettingSomewhere.xcodeproj -scheme GettingSomewhere \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' \
  -only-testing:GettingSomewhereTests test
```

Specify an explicit `OS=` — a bare device name no longer resolves. Run the full `test` action
(which includes UI tests) only when launch behaviour changed.

## Prototype posture

This is a product experiment. Prefer the version you can build today and demo tomorrow. Skip error-handling ceremony, settings screens, migration paths, and configurability until a real need appears. Favor working UI over infrastructure.

## When unsure

Ask whether the change helps someone understand a long-term trend in their own body. If it instead nudges, rewards, or scores them, it does not belong here.

## Other

Don't use the simulator for every little code change, only when necessary.
