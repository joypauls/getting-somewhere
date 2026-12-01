//
//  MovementStore.swift
//  GettingSomewhere
//

import Foundation
import Observation

/// Loads step observations for the Movement screen and hands the analytics to
/// `StepStatistics`.
@Observable
@MainActor
final class MovementStore {
    /// Length of the overlaid trailing mean, in days.
    static let trailingWindowLength = 30

    var period: MovementPeriod

    private(set) var observations: [DailyStepObservation] = []
    private(set) var trailingMean: [TrailingMeanPoint] = []
    /// `trailingMean` split into runs of consecutive days that have a value.
    private(set) var trailingMeanSegments: [[DatedValue]] = []
    private(set) var summary: StepSummary?
    private(set) var isLoading = false

    private let source: any StepDataSource
    private let calendar: Calendar
    /// The most recent day the screen reports on.
    private let referenceDate: Date
    private var stepsByDay: [Date: Int] = [:]

    init(
        source: any StepDataSource,
        period: MovementPeriod = .ninetyDays,
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) {
        self.source = source
        self.period = period
        self.referenceDate = referenceDate
        self.calendar = calendar
    }

    var lastDay: Date { calendar.startOfDay(for: referenceDate) }
    var firstDay: Date { period.startDate(endingOn: lastDay, calendar: calendar) }

    /// Half a day of slack at each end so the outermost bars are not clipped by
    /// the plot edge.
    var plotXDomain: ClosedRange<Date> {
        let padding = TimeInterval(43_200)
        return firstDay.addingTimeInterval(-padding)...lastDay.addingTimeInterval(padding)
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }

        let firstDay = firstDay
        let lastDay = lastDay
        // Reach back a full window before the visible period so the trailing
        // mean is already established at the left edge of the chart.
        let historyStart = calendar.date(
            byAdding: .day,
            value: -(Self.trailingWindowLength - 1),
            to: firstDay
        ) ?? firstDay

        let history = (try? await source.dailyStepObservations(from: historyStart, through: lastDay)) ?? []

        observations = history.filter { $0.date >= firstDay }.chronological
        trailingMean = StepStatistics.trailingMeanSeries(
            for: history,
            windowLength: Self.trailingWindowLength,
            from: firstDay,
            through: lastDay,
            calendar: calendar
        )
        trailingMeanSegments = trailingMean.valueSegments
        summary = StepSummary(
            observations: observations,
            periodDayCount: period.dayCount(endingOn: lastDay, calendar: calendar)
        )
        stepsByDay = Dictionary(observations.map { ($0.date, $0.steps) }, uniquingKeysWith: { _, latest in latest })
    }

    // MARK: - Chart selection

    /// The day containing `date`, whether or not it was observed.
    func day(containing date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    /// Steps recorded on `day`, or `nil` if that day was never measured.
    func steps(on day: Date) -> Int? {
        stepsByDay[day]
    }

    func trailingMean(on day: Date) -> Double? {
        trailingMean.first { $0.date == day }?.value
    }
}
