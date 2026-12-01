//
//  StepSummary.swift
//  GettingSomewhere
//

import Foundation

/// Descriptive statistics for one display period, carrying its own coverage so
/// a reader can tell how much of the period the numbers actually rest on.
nonisolated struct StepSummary: Equatable, Sendable {
    let average: Double
    let median: Double
    let peak: DailyStepObservation
    /// Days in the period that carried an observation.
    let observedDayCount: Int
    /// Calendar days in the period.
    let periodDayCount: Int

    /// `nil` when the period contains no observations at all — there is no
    /// defensible average to show, and zero would be a lie.
    init?(observations: [DailyStepObservation], periodDayCount: Int) {
        guard let average = StepStatistics.mean(of: observations),
              let median = StepStatistics.median(of: observations),
              let peak = StepStatistics.peak(of: observations)
        else { return nil }

        self.average = average
        self.median = median
        self.peak = peak
        self.observedDayCount = observations.count
        self.periodDayCount = max(periodDayCount, observations.count)
    }

    var unobservedDayCount: Int { periodDayCount - observedDayCount }
}
