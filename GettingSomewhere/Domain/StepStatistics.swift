//
//  StepStatistics.swift
//  GettingSomewhere
//

import Foundation

/// Pure statistics over a sparse series of daily step observations.
///
/// ## How missing observations are treated
///
/// A day absent from the series was never measured; it is not a day of zero
/// steps. Every function here therefore computes over *observed* days only:
/// missing days are excluded from both the numerator and the denominator, and
/// are never substituted with zero, the previous value, or an interpolation.
/// A recorded zero, by contrast, is a real measurement and participates fully.
///
/// The consequence worth stating plainly: a statistic over a period with gaps
/// describes the days that were recorded, not the period. Callers are expected
/// to report coverage alongside the number — see `StepSummary`.
nonisolated enum StepStatistics {

    /// Arithmetic mean of observed days. `nil` when nothing was observed.
    static func mean(of observations: [DailyStepObservation]) -> Double? {
        guard !observations.isEmpty else { return nil }
        let total = observations.reduce(0) { $0 + $1.steps }
        return Double(total) / Double(observations.count)
    }

    /// Median of observed days; the mean of the two middle values for an even
    /// count. `nil` when nothing was observed.
    static func median(of observations: [DailyStepObservation]) -> Double? {
        guard !observations.isEmpty else { return nil }
        let sorted = observations.map(\.steps).sorted()
        let middle = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return Double(sorted[middle - 1] + sorted[middle]) / 2
        }
        return Double(sorted[middle])
    }

    /// The highest observed day. Ties resolve to the earliest such day.
    static func peak(of observations: [DailyStepObservation]) -> DailyStepObservation? {
        observations.chronological.max { $0.steps < $1.steps }
    }

    /// Trailing mean for every calendar day in `startDate...endDate`.
    ///
    /// The window for a day *d* covers the `windowLength` days ending on *d*,
    /// inclusive. Observations from `observations` are used wherever they fall,
    /// **including before `startDate`** — pass history preceding the display
    /// period and the series will be warm at its left edge rather than ramping
    /// up from nothing.
    ///
    /// A point is emitted for every day in the range, including days with no
    /// observation of their own, because a trailing mean remains estimable
    /// across a gap. Its `value` is `nil` when fewer than `minimumCoverage` of
    /// the window's days were observed: with too little data the average says
    /// more about the gap than about the person.
    static func trailingMeanSeries(
        for observations: [DailyStepObservation],
        windowLength: Int = 30,
        from startDate: Date,
        through endDate: Date,
        minimumCoverage: Double = 0.5,
        calendar: Calendar = .current
    ) -> [TrailingMeanPoint] {
        let windowLength = max(1, windowLength)
        let firstDay = calendar.startOfDay(for: startDate)
        let lastDay = calendar.startOfDay(for: endDate)
        guard firstDay <= lastDay else { return [] }

        let stepsByDay = Dictionary(
            observations.map { (calendar.startOfDay(for: $0.date), $0.steps) },
            uniquingKeysWith: { _, latest in latest }
        )
        let requiredDays = Int((Double(windowLength) * minimumCoverage).rounded(.up))

        var points: [TrailingMeanPoint] = []
        var day = firstDay
        while day <= lastDay {
            var total = 0
            var observedDays = 0
            for offset in 0..<windowLength {
                guard let windowDay = calendar.date(byAdding: .day, value: -offset, to: day),
                      let steps = stepsByDay[windowDay] else { continue }
                total += steps
                observedDays += 1
            }

            let value = observedDays >= requiredDays ? Double(total) / Double(observedDays) : nil
            points.append(TrailingMeanPoint(date: day, value: value, observedDays: observedDays))

            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return points
    }
}

/// One day's trailing mean.
nonisolated struct TrailingMeanPoint: Identifiable, Hashable, Sendable {
    /// Start of the day the window ends on.
    let date: Date
    /// Mean steps across observed days in the window, or `nil` when the window
    /// was too sparse to average honestly.
    let value: Double?
    /// How many days in the window carried an observation.
    let observedDays: Int

    var id: Date { date }
}

/// A day with a definite value, for plotting.
nonisolated struct DatedValue: Identifiable, Hashable, Sendable {
    let date: Date
    let value: Double

    var id: Date { date }
}

nonisolated extension Array where Element == TrailingMeanPoint {
    /// Runs of consecutive days that have a value.
    ///
    /// Swift Charts joins a line through whatever points it is given, so a
    /// stretch with no honest average has to be handed over as a separate
    /// series. Splitting here keeps gaps visible as gaps.
    var valueSegments: [[DatedValue]] {
        var segments: [[DatedValue]] = []
        var current: [DatedValue] = []

        for point in self {
            guard let value = point.value else {
                if !current.isEmpty { segments.append(current) }
                current = []
                continue
            }
            current.append(DatedValue(date: point.date, value: value))
        }
        if !current.isEmpty { segments.append(current) }
        return segments
    }
}
