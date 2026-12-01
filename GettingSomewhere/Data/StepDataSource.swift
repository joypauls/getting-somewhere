//
//  StepDataSource.swift
//  GettingSomewhere
//

import Foundation

/// Supplies daily step observations, whatever the origin.
///
/// Two conformances are anticipated: the synthetic source used for development
/// and previews, and a HealthKit-backed source. Requirements are `async throws`
/// for HealthKit's benefit; a synchronous, non-throwing source satisfies them.
nonisolated protocol StepDataSource: Sendable {
    /// Observations for days from `startDate` through `endDate`, inclusive, ordered
    /// oldest to newest.
    ///
    /// The result is sparse: days without recorded data are omitted rather than
    /// reported as zero. Both bounds are interpreted as the day they fall within.
    func dailyStepObservations(from startDate: Date, through endDate: Date) async throws -> [DailyStepObservation]
}
