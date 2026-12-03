# Getting Somewhere

A native iOS app for longitudinal personal health analytics.

Most health apps ask whether you hit your number today. This one asks a different question: **how are your health and physical capabilities changing over time?** No streaks, no badges, no arbitrary daily targets — just an honest, well-presented view of your own trajectory.

## Status

Early prototype. The current focus is a single metric — **daily step count** — used to establish the data pipeline, the analytics vocabulary, and the visual language. This is a product experiment, not a production application.

Three tabs: **Overview** (where each measured metric stands), **Explore** (the catalogue, including the metrics not measured yet), and **Settings** (data source and privacy). Movement is the only metric with anything behind it.

## Principles

- **Local-first and privacy-conscious.** Health data stays on device. No accounts, no backend, no analytics SDKs.
- **Analytical and data-forward.** Trends, baselines, and comparisons over time — not daily scorekeeping.
- **Editorial visualization.** Charts are the interface, with the restraint and typographic care of a good print data feature.
- **Native by default.** SwiftUI, Swift Charts, HealthKit, Swift Concurrency. No third-party dependencies.
- **Zero manual entry.** Value comes from data the device already collects.

## Missing observations

A day the device never measured is not a day of zero steps, and the two are kept distinct everywhere:

- Unrecorded days are absent from the observation series; a recorded zero is present with a value of zero.
- Averages, medians, and peaks are computed over observed days only. Missing days are excluded from both numerator and denominator — never zero-filled, carried forward, or interpolated.
- Every figure is shown alongside its coverage ("87 of 90 days recorded"), because a statistic over a period with gaps describes the days that were recorded, not the period.
- The 30-day trailing mean skips missing days inside its window, and is withheld entirely when fewer than half the window's days were observed. Those stretches render as gaps in the line rather than a confident straight segment.

## Requirements

- Xcode 26.x
- iOS 26.2+ (simulator or device)

## Build and run

```bash
open GettingSomewhere.xcodeproj
```

Or from the command line:

```bash
xcodebuild -project GettingSomewhere.xcodeproj \
  -scheme GettingSomewhere \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' \
  build
```

Run the analytical tests:

```bash
xcodebuild -project GettingSomewhere.xcodeproj \
  -scheme GettingSomewhere \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' \
  -only-testing:GettingSomewhereTests test
```

Drop `-only-testing:` to include the UI tests. Pass an explicit `OS=` in the destination; a bare
device name no longer resolves against installed runtimes. Substitute whatever
`xcrun simctl list devices available` reports.

HealthKit is not wired up yet; the prototype runs against a reproducible two-year generated
history. `HealthKitStepDataSource` reserves the place the real source will take.

## Layout

```
GettingSomewhere/
  App/              Composition root, tab shell, navigation vocabulary
  Features/         Overview, Movement, Explore, Settings
  Domain/           Value types and pure analytical functions
  Data/             Observation sources behind a protocol
  DesignSystem/     Palette, surfaces, formatting, shared chart
  PreviewSupport/   DEBUG-only fixtures for #Preview
```

See [ARCHITECTURE.md](ARCHITECTURE.md) for the reasoning.

## Roadmap sketch

1. Step count: history, rolling baselines, trend over time.
2. HealthKit read integration behind the existing data-source protocol.
3. Additional metrics as the analytics vocabulary generalizes — resting heart rate, cardiovascular fitness, walking speed, workout performance, weight.

## Documentation

- [ARCHITECTURE.md](ARCHITECTURE.md) — structure, data flow, and the decisions behind them
- [AGENTS.md](AGENTS.md) — product and engineering principles for contributors and coding agents
