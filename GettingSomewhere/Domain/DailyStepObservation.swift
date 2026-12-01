//
//  DailyStepObservation.swift
//  GettingSomewhere
//

import Foundation

/// A step count recorded for a single day.
///
/// A series of observations is sparse: a day the device recorded nothing has no
/// observation at all, which is deliberately different from an observation of
/// zero steps. Zero means "we measured, and you did not move"; absence means
/// "we do not know".
nonisolated struct DailyStepObservation: Identifiable, Hashable, Sendable {
    /// Start of the observed day, in the calendar the observation was produced in.
    let date: Date
    /// Steps recorded for that day. Never negative; zero is a real measurement.
    let steps: Int

    var id: Date { date }

    init(date: Date, steps: Int) {
        self.date = date
        self.steps = max(0, steps)
    }
}

nonisolated extension Array where Element == DailyStepObservation {
    /// Observations ordered oldest to newest.
    var chronological: [DailyStepObservation] {
        sorted { $0.date < $1.date }
    }
}
