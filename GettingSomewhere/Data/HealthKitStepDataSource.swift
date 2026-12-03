//
//  HealthKitStepDataSource.swift
//  GettingSomewhere
//

import Foundation

/// The seam HealthKit will fit into, declared and not yet implemented.
///
/// It exists to prove the shape of `StepDataSource` holds for the real source:
/// the query is a date range, the answer is sparse daily observations in the
/// user's calendar, and both the asynchrony and the failure case belong to the
/// protocol rather than to a wrapper around it.
///
/// Deliberately does not `import HealthKit`. Linking the framework commits the
/// target to an entitlement, a usage description, and an authorisation flow —
/// work that belongs to implementing this, not to reserving its place.
nonisolated struct HealthKitStepDataSource: StepDataSource {
    enum Unavailability: Error {
        case notImplemented
    }

    func dailyStepObservations(from startDate: Date, through endDate: Date) async throws -> [DailyStepObservation] {
        throw Unavailability.notImplemented
    }
}
