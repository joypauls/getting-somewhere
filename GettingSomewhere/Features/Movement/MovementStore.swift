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

    /// The period the reader has selected.
    var period: MovementPeriod

    /// The period the loaded data actually covers.
    ///
    /// Loading is asynchronous, so for a frame after a tap the selection and
    /// the data disagree. Everything the chart draws from — the date axis, the
    /// bar width — reads this instead, so the plot never renders one period's
    /// observations against another period's axis.
    private(set) var loadedPeriod: MovementPeriod

    private(set) var observations: [DailyStepObservation] = []
    /// `observations` as plottable points, prepared once rather than on every
    /// pass through `body`.
    private(set) var dailyValues: [DatedValue] = []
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
        self.loadedPeriod = period
        self.referenceDate = referenceDate
        self.calendar = calendar
    }

    var lastDay: Date { calendar.startOfDay(for: referenceDate) }
    var firstDay: Date { loadedPeriod.startDate(endingOn: lastDay, calendar: calendar) }

    /// Half a day of slack at each end so the outermost bars are not clipped by
    /// the plot edge.
    var plotXDomain: ClosedRange<Date> {
        let padding = TimeInterval(43_200)
        return firstDay.addingTimeInterval(-padding)...lastDay.addingTimeInterval(padding)
    }

    /// Step counts read in thousands, so the value axis stops and rules on them.
    var valueScale: ChartScale {
        ChartScale(maximumValue: Double(observations.map(\.steps).max() ?? 0), unit: 1_000)
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }

        // The window comes from the selection, not from `loadedPeriod`, which
        // still describes the data currently on screen.
        let period = period
        let lastDay = lastDay
        let firstDay = period.startDate(endingOn: lastDay, calendar: calendar)
        // Reach back a full window before the visible period so the trailing
        // mean is already established at the left edge of the chart.
        let historyStart = calendar.date(
            byAdding: .day,
            value: -(Self.trailingWindowLength - 1),
            to: firstDay
        ) ?? firstDay

        let history = (try? await source.dailyStepObservations(from: historyStart, through: lastDay)) ?? []

        observations = history.filter { $0.date >= firstDay }.chronological
        dailyValues = observations.map { DatedValue(date: $0.date, value: Double($0.steps)) }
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
        loadedPeriod = period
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
