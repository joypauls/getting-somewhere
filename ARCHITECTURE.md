# Architecture (Proposed)

A deliberately small design: four layers, one dependency boundary, no framework beyond what Apple ships.

```
View (SwiftUI + Swift Charts)
  ↓ observes
ViewModel / Store (@Observable, @MainActor)
  ↓ calls
Analytics (pure functions over value types)
  ↑ consumes
HealthDataSource (protocol)  ──┬── SampleHealthDataSource  (now)
                               └── HealthKitDataSource     (later)
```

The only abstraction we invest in up front is `HealthDataSource`. It exists for a concrete reason: it lets the entire app be built and demoed on generated data today, and switch to HealthKit later without touching views or analytics. Every other boundary is a plain function or a plain type.

## Layers

### Domain (`Domain/`)

Value types and pure analytics. No imports beyond `Foundation`.

```swift
struct DailyMetric: Identifiable, Hashable {   // one day, one value
    let date: Date       // start of day, user's calendar
    let value: Double
}

enum Metric: String { case steps /* ... */ }   // unit, display name, formatting
```

Analytics are free functions or small static namespaces — `rollingMean(_:window:)`, `baseline(_:over:)`, `trend(_:)`, `compare(_:to:)`. Pure functions in, value types out: trivially testable, no mocks required. This is where the product's actual thinking lives, so it is the layer that gets real test coverage.

### Data (`Data/`)

```swift
protocol HealthDataSource: Sendable {
    func dailyValues(for metric: Metric, in range: DateInterval) async throws -> [DailyMetric]
    func requestAuthorization(for metrics: [Metric]) async throws
}
```

- `SampleHealthDataSource` — deterministic, seeded generator producing plausible multi-year step history (weekday/weekend rhythm, seasonality, noise, gaps). Drives the prototype and SwiftUI previews.
- `HealthKitDataSource` — later; wraps `HKStatisticsCollectionQuery` with daily cumulative-sum buckets and maps to the same `[DailyMetric]`.

No database. HealthKit is the system of record; anything derived is recomputed. If recomputation ever becomes slow, the fix is an in-memory cache in the store, not a persistence layer.

### Presentation (`Features/`)

One folder per screen (`Features/StepsOverview/`), each with an `@Observable @MainActor` store holding loading state and the arrays the charts render. Stores receive a `HealthDataSource` by initializer injection — no singletons, no DI container. Views stay declarative and dumb; any non-trivial computation belongs in Domain.

### Design system (`DesignSystem/`)

Small and shared from day one, because the editorial aesthetic is a product requirement rather than a coat of paint: type scale, color roles, number/date formatters, axis and gridline styling, and reusable chart primitives (trend line, baseline band, comparison overlay). Charts should look like they belong to the same publication.

## Conventions

- Swift Concurrency throughout; `async/await` for data access, `@MainActor` for stores and views.
- Dates are normalized to start-of-day in the user's current calendar at the data-source boundary. Everything downstream assumes that invariant.
- Gaps in data are represented explicitly (missing days are absent, not zero) — a day with no data is not a day with no steps.
- Swift Testing (`@Test`/`#expect`) for the Domain layer. UI tests stay minimal during prototyping.

## Deliberate non-goals

No Core Data or SwiftData, no networking, no accounts, no sync, no Combine, no Coordinator/Router, no repository-over-repository indirection, no third-party packages. Each of these should only arrive with a specific problem attached that the current structure cannot solve.
