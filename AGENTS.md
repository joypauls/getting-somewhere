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

## Design principles

- Editorial data visualization: generous whitespace, strong typographic hierarchy, restrained palette, few colors with clear meaning.
- The chart is the interface. Text supports the chart; it does not replace it.
- Precise labeling: units, time ranges, and what a line actually represents are always legible.
- Dark mode, Dynamic Type, and VoiceOver chart descriptions are expected, not optional.

## Engineering principles

- **Native frameworks only.** SwiftUI, Swift Charts, HealthKit, Swift Concurrency, Foundation, Swift Testing. Adding any external dependency requires explicit approval.
- **No premature architecture.** The one intentional abstraction is the `HealthDataSource` protocol (see ARCHITECTURE.md). Do not add coordinators, routers, DI containers, repository layers, or Clean Architecture ceremony.
- **No persistence layer.** HealthKit is the system of record; derived values are recomputed. If performance demands it, cache in memory inside a store — do not introduce SwiftData or Core Data.
- **Pure domain logic.** Analytics live in `Domain/` as pure functions over value types, free of SwiftUI and HealthKit imports. This is the layer that gets tests.
- **Stores are thin.** `@Observable @MainActor` types that load data and expose it. Real computation belongs in Domain; views stay declarative.
- **Injection via initializers.** No singletons, no global state.
- **Dates normalized at the boundary.** Data sources return start-of-day values in the user's current calendar.
- Follow Swift API Design Guidelines. Comment only where intent is non-obvious; do not narrate code.

## Prototype posture

This is a product experiment. Prefer the version you can build today and demo tomorrow. Skip error-handling ceremony, settings screens, migration paths, and configurability until a real need appears. Favor working UI over infrastructure.

## Verification

Build and test before declaring work done:

```bash
xcodebuild -project GettingSomewhere.xcodeproj -scheme GettingSomewhere \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build

xcodebuild -project GettingSomewhere.xcodeproj -scheme GettingSomewhere \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

Environment: Xcode 26.x, iOS 26.2+ deployment target, Swift Testing (not XCTest) for new tests.

New Swift files must be added to the Xcode target. This project uses `objectVersion = 77` (synchronized folder groups), so files placed inside `GettingSomewhere/` are picked up automatically — verify with a build rather than assuming.

## When unsure

Ask whether the change helps someone understand a long-term trend in their own body. If it instead nudges, rewards, or scores them, it does not belong here.
