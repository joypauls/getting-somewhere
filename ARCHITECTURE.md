# Architecture

One application target, no packages, no external dependencies. The structure is
feature-oriented at the top and layered within.

```
GettingSomewhere/
  App/              Composition root, tab shell, cross-feature navigation vocabulary
  Features/
    Overview/       Where each measured metric currently stands
    Movement/       Daily steps: screen, store, and its components
    Explore/        The catalogue of metrics, measured and not
    Settings/       Data source and privacy
  Domain/           Value types and pure analytical functions
  Data/             Sources of observations behind a protocol
  DesignSystem/     Palette, surfaces, formatting, shared chart and controls
  PreviewSupport/   Fixtures for #Preview, compiled only in DEBUG
```

## Why Domain and Data are not inside Features

A feature folder owns its *presentation and its feature state*. It does not own
the vocabulary. `DailyStepObservation`, `MovementPeriod`, `ChartScale`, and the
trailing-mean machinery are the shared language of the app — resting heart rate
will reuse the period model and the scale rules verbatim. Filing them under
`Features/Movement/` would only mean moving them again.

The rule of thumb: if a second metric would need it unchanged, it belongs in
`Domain/`, `Data/`, or `DesignSystem/`.

## Layers

| Layer | Contains | Rules |
| --- | --- | --- |
| Domain | Value types, pure functions | No SwiftUI, no HealthKit, no Charts. All tested. |
| Data | `StepDataSource` and conformances | `async throws`; returns start-of-day dates in the user's calendar. |
| Feature state | `@Observable @MainActor` stores | Load, hold, expose. Real computation delegates to Domain. |
| Presentation | Screens and components | Declarative; no statistics inline. |
| Design system | Tokens, surfaces, shared chart | Metric-agnostic. |

## Data flow

```
StepDataSource ──▶ MovementStore ──▶ StepStatistics / StepSummary / ChartScale
                        │
                        ▼
              MovementScreen ──▶ DailyTrendChart
```

HealthKit is the intended system of record. There is no persistence layer and no
cache beyond what a store holds in memory; derived values are recomputed.

## Navigation

```
RootView (TabView)
├── Tab Overview  → NavigationStack → OverviewScreen  ─push(Metric)─▶ MetricDestination
├── Tab Explore   → NavigationStack → ExploreScreen   ─push(Metric)─▶ MetricDestination
└── Tab Settings  → NavigationStack → SettingsScreen
```

- **A `NavigationStack` inside each tab, never one around the `TabView`.** A
  wrapping stack gives all tabs one shared history and hides the tab bar on push.
- **Destinations are values.** `Metric` is `Hashable`; stacks resolve it through
  `navigationDestination(for:)`. `MetricDestination` is the single resolver, so
  two stacks cannot drift into showing different screens for the same metric.
- **A screen never provides its own stack.** It sets `navigationTitle` and lets
  whichever stack is hosting it apply that — which is what makes the same
  `MovementScreen` work as both a tab root and a pushed detail.

## Dependencies and ownership

`AppDependencies` is a plain struct built once in `@main` and passed down by
initialiser. No singletons, no container, no environment keys.

Stores are owned by `RootView` with `@State`, not by the screens. Two reasons:

1. A tab switch rebuilds a tab's view tree. A store owned by a screen would
   reload its data and lose the chosen period every time.
2. `State(initialValue:)` inside a `View.init` only takes effect on the very
   first initialisation; later ones are silently discarded. Owning the store
   where it is actually created avoids the trap entirely.

Screens therefore take `let store: MovementStore`. With `@Observable` this is
enough: Observation tracks the properties read during `body`, so updates arrive
without a property wrapper. `@State` on a reference type means *ownership*, and
nothing more. Where a screen needs to write to the store, it makes a binding at
the point of use with `Bindable(store).period`.

## Previews

Every screen and component has at least one `#Preview`. `PreviewStepData.swift`
is wrapped in `#if DEBUG` and supplies `.typical`, `.sparse`, and `.empty`
coverage, plus `PreviewStoreHost`, which owns a store and performs the
asynchronous load a preview body cannot do itself.

## Testing

Swift Testing. The analytical layer is the layer with tests: `StepStatistics`,
`StepSummary`, `MovementPeriod`, `ChartScale`, `SyntheticStepDataSource`,
`StepCountFormat`, and `MovementStore` (which is tested through a fixed data
source rather than the generated one). Views are not unit tested; previews cover
them.
