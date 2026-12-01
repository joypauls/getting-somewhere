//
//  SyntheticStepDataSource.swift
//  GettingSomewhere
//

import Foundation

/// Generates a fixed, reproducible two-year step history.
///
/// The series tells one person's story: a long sedentary stretch, a deliberate
/// change in habits, and an uneven climb punctuated by setbacks and plateaus.
/// It exists so the analytics and the charts have something honest to chew on
/// before HealthKit is wired up — in particular something that trends, stalls,
/// and reverses, rather than noise around a constant.
nonisolated struct SyntheticStepDataSource: StepDataSource {
    static let defaultSeed: UInt64 = 0x5EED_C0DE

    let seed: UInt64
    let dayCount: Int
    /// Most recent day in the series.
    let endDate: Date
    let calendar: Calendar

    init(
        seed: UInt64 = Self.defaultSeed,
        dayCount: Int = 730,
        endingOn endDate: Date = Date(),
        calendar: Calendar = .current
    ) {
        self.seed = seed
        self.dayCount = dayCount
        self.endDate = endDate
        self.calendar = calendar
    }

    func dailyStepObservations(from startDate: Date, through endDate: Date) -> [DailyStepObservation] {
        let lowerBound = calendar.startOfDay(for: startDate)
        let upperBound = calendar.startOfDay(for: endDate)
        return allObservations().filter { $0.date >= lowerBound && $0.date <= upperBound }
    }

    /// The entire generated series, oldest to newest.
    func allObservations() -> [DailyStepObservation] {
        guard dayCount > 0 else { return [] }

        var rng = SeededRandomNumberGenerator(seed: seed)
        let lastDay = calendar.startOfDay(for: endDate)
        let gap = missingStretch()
        var observations: [DailyStepObservation] = []
        observations.reserveCapacity(dayCount)

        for index in 0..<dayCount {
            // Draw for every day, whether or not it is kept, so that adding or
            // removing a gap does not shift the whole stream.
            let noise = rng.nextGaussian(standardDeviation: Self.dayToDayVariability)
            let isStandout = Double.random(in: 0..<1, using: &rng) < Self.standoutDayProbability
            let standoutFactor = Double.random(in: 1.8..<3.2, using: &rng)
            let isUnrecorded = Double.random(in: 0..<1, using: &rng) < Self.unrecordedDayProbability
            let isMotionless = Double.random(in: 0..<1, using: &rng) < Self.motionlessDayProbability

            guard let date = calendar.date(byAdding: .day, value: index - (dayCount - 1), to: lastDay) else { continue }
            if isUnrecorded || gap.contains(index) { continue }

            if isMotionless {
                observations.append(DailyStepObservation(date: date, steps: 0))
                continue
            }

            let baseline = baseline(atProgress: Double(index) / Double(max(1, dayCount - 1)))
            var steps = baseline * weekdayFactor(for: date) * exp(noise)
            if isStandout { steps *= standoutFactor }
            observations.append(DailyStepObservation(date: date, steps: Int(steps.rounded())))
        }

        return observations
    }

    // MARK: - Shape of the two years

    /// Phases of the story, as (relative duration, step level reached by the end of the phase).
    /// Durations are relative so the shape survives a different `dayCount`.
    private static let phases: [(duration: Double, level: Double)] = [
        (270, 1_900),   // prolonged low-activity baseline
        (60, 3_600),    // lifestyle change: deliberate daily walking
        (60, 3_700),    // new habit holds, progress stalls
        (14, 1_800),    // setback
        (21, 1_800),    // and the flat stretch that follows one
        (40, 4_200),    // back to where they were
        (80, 6_800),    // gradual build
        (60, 6_800),    // plateau
        (10, 5_000),    // a dip: travel, or a bad fortnight
        (45, 7_200),    // recovery
        (70, 8_600),    // continued build
    ]
    private static let initialLevel = 1_900.0

    /// Log-normal multiplier on the baseline; ~18% day-to-day spread.
    private static let dayToDayVariability = 0.18
    private static let standoutDayProbability = 0.025
    /// Days the device recorded nothing at all.
    private static let unrecordedDayProbability = 0.012
    /// Days measured as genuinely zero steps, which must remain distinguishable
    /// from unrecorded days.
    private static let motionlessDayProbability = 0.015

    /// Interpolated step level at `progress` (0 = oldest day, 1 = most recent).
    private func baseline(atProgress progress: Double) -> Double {
        let total = Self.phases.reduce(0) { $0 + $1.duration }
        let position = progress.clamped(to: 0...1) * total
        var consumed = 0.0
        var level = Self.initialLevel

        for phase in Self.phases {
            if position <= consumed + phase.duration {
                let within = (position - consumed) / phase.duration
                return level + (phase.level - level) * within
            }
            consumed += phase.duration
            level = phase.level
        }
        return level
    }

    /// Saturdays run long, Sundays are restful; weekdays sit at the baseline.
    private func weekdayFactor(for date: Date) -> Double {
        switch calendar.component(.weekday, from: date) {
        case 7: 1.20
        case 1: 0.85
        default: 1.0
        }
    }

    /// One deliberate multi-day outage — a dead phone, a watch left in a drawer —
    /// so gap handling is exercised by more than isolated single days.
    private func missingStretch() -> Range<Int> {
        let start = Int(Double(dayCount) * 0.62)
        return start..<min(dayCount, start + 6)
    }
}

nonisolated private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
