//
//  PreviewStepData.swift
//  GettingSomewhere
//

#if DEBUG

import Foundation
import SwiftUI

/// Named series for previews, so the awkward cases — a sparse record, no record
/// at all — are as easy to look at as the healthy one.
nonisolated struct PreviewStepDataSource: StepDataSource {
    enum Coverage {
        /// The full generated two-year history.
        case typical
        /// One day in four recorded; enough to withhold the trailing mean.
        case sparse
        /// A device that has never reported anything.
        case empty
    }

    let coverage: Coverage
    var referenceDate: Date = .now
    var calendar: Calendar = .current

    init(_ coverage: Coverage = .typical, referenceDate: Date = .now, calendar: Calendar = .current) {
        self.coverage = coverage
        self.referenceDate = referenceDate
        self.calendar = calendar
    }

    func dailyStepObservations(from startDate: Date, through endDate: Date) -> [DailyStepObservation] {
        let full = SyntheticStepDataSource(endingOn: referenceDate, calendar: calendar)
            .dailyStepObservations(from: startDate, through: endDate)
        switch coverage {
        case .typical: return full
        case .sparse: return full.enumerated().filter { $0.offset.isMultiple(of: 4) }.map(\.element)
        case .empty: return []
        }
    }
}

extension MovementStore {
    /// An unloaded store over preview data. Pair with `PreviewStoreHost`, which
    /// performs the load.
    @MainActor
    static func preview(
        _ coverage: PreviewStepDataSource.Coverage = .typical,
        period: MovementPeriod = .ninetyDays
    ) -> MovementStore {
        MovementStore(source: PreviewStepDataSource(coverage), period: period)
    }
}

/// Owns a store and loads it, which a `#Preview` body cannot do on its own
/// because loading is asynchronous.
struct PreviewStoreHost<Content: View>: View {
    @State private var store: MovementStore
    private let content: (MovementStore) -> Content

    init(
        _ coverage: PreviewStepDataSource.Coverage = .typical,
        period: MovementPeriod = .ninetyDays,
        @ViewBuilder content: @escaping (MovementStore) -> Content
    ) {
        _store = State(wrappedValue: MovementStore(source: PreviewStepDataSource(coverage), period: period))
        self.content = content
    }

    var body: some View {
        content(store)
            .task(id: store.period) { await store.load() }
    }
}

extension StepSummary {
    /// A plausible 90-day summary, for components that take a summary directly.
    static let preview = StepSummary(
        observations: (0..<87).map {
            DailyStepObservation(
                date: Calendar.current.date(byAdding: .day, value: -$0, to: Date())!,
                steps: 4_000 + ($0 * 137) % 9_000
            )
        },
        periodDayCount: 90
    )
}

#endif
