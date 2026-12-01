//
//  StepStatisticsTests.swift
//  GettingSomewhereTests
//

import Foundation
import Testing
@testable import GettingSomewhere

/// Shared fixtures: a fixed anchor day and day-offset helpers, so every
/// expectation is readable as "N days before the anchor".
struct StepFixtures {
    static let calendar = Calendar.current
    static let anchor = DateComponents(calendar: .current, year: 2026, month: 6, day: 15).date!

    static func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: anchor))!
    }

    /// Observations at the given day offsets, all with the same step count.
    static func observations(at offsets: [Int], steps: Int) -> [DailyStepObservation] {
        offsets.map { DailyStepObservation(date: day($0), steps: steps) }
    }
}

struct StepStatisticsTests {
    private typealias Fixture = StepFixtures

    // MARK: - Mean, median, peak

    @Test func meanAveragesObservedDays() {
        let observations = [
            DailyStepObservation(date: Fixture.day(-2), steps: 1_000),
            DailyStepObservation(date: Fixture.day(-1), steps: 2_000),
            DailyStepObservation(date: Fixture.day(0), steps: 3_000),
        ]
        #expect(StepStatistics.mean(of: observations) == 2_000)
    }

    @Test func meanIsNilWithoutObservations() {
        #expect(StepStatistics.mean(of: []) == nil)
    }

    @Test func recordedZeroesLowerTheMean() {
        // A measured zero is data: it belongs in the average. Were it treated as
        // missing, this would read 1,500 instead.
        let observations = [
            DailyStepObservation(date: Fixture.day(-2), steps: 0),
            DailyStepObservation(date: Fixture.day(-1), steps: 1_000),
            DailyStepObservation(date: Fixture.day(0), steps: 2_000),
        ]
        #expect(StepStatistics.mean(of: observations) == 1_000)
    }

    @Test func medianOfOddCountIsTheMiddleValue() {
        let observations = [
            DailyStepObservation(date: Fixture.day(-2), steps: 9_000),
            DailyStepObservation(date: Fixture.day(-1), steps: 1_000),
            DailyStepObservation(date: Fixture.day(0), steps: 4_000),
        ]
        #expect(StepStatistics.median(of: observations) == 4_000)
    }

    @Test func medianOfEvenCountAveragesTheMiddlePair() {
        let observations = [
            DailyStepObservation(date: Fixture.day(-3), steps: 1_000),
            DailyStepObservation(date: Fixture.day(-2), steps: 2_000),
            DailyStepObservation(date: Fixture.day(-1), steps: 3_000),
            DailyStepObservation(date: Fixture.day(0), steps: 10_000),
        ]
        #expect(StepStatistics.median(of: observations) == 2_500)
    }

    @Test func medianIsUnmovedByAnExtremeDay() {
        var observations = Fixture.observations(at: Array(-8...0), steps: 2_000)
        observations.append(DailyStepObservation(date: Fixture.day(1), steps: 40_000))
        #expect(StepStatistics.median(of: observations) == 2_000)
        #expect(StepStatistics.mean(of: observations)! > 2_000)
    }

    @Test func medianIsNilWithoutObservations() {
        #expect(StepStatistics.median(of: []) == nil)
    }

    @Test func peakIsTheHighestDay() throws {
        let observations = [
            DailyStepObservation(date: Fixture.day(-2), steps: 1_000),
            DailyStepObservation(date: Fixture.day(-1), steps: 12_000),
            DailyStepObservation(date: Fixture.day(0), steps: 3_000),
        ]
        let peak = try #require(StepStatistics.peak(of: observations))
        #expect(peak.steps == 12_000)
        #expect(peak.date == Fixture.day(-1))
    }

    @Test func peakTieResolvesToTheEarliestDay() throws {
        let observations = Fixture.observations(at: [0, -1, -2], steps: 5_000)
        let peak = try #require(StepStatistics.peak(of: observations))
        #expect(peak.date == Fixture.day(-2))
    }

    @Test func peakIsNilWithoutObservations() {
        #expect(StepStatistics.peak(of: []) == nil)
    }

    // MARK: - Trailing mean: history beyond the visible window

    @Test func trailingMeanDrawsOnObservationsBeforeTheStartDate() throws {
        // 1,000 steps a day for a long while, then 5,000 from the start date on.
        let history = Fixture.observations(at: Array(-60...(-1)), steps: 1_000)
        let visible = Fixture.observations(at: Array(0...9), steps: 5_000)

        let series = StepStatistics.trailingMeanSeries(
            for: history + visible,
            windowLength: 30,
            from: Fixture.day(0),
            through: Fixture.day(9),
            calendar: Fixture.calendar
        )
        let first = try #require(series.first?.value)

        // 29 prior days at 1,000 plus the first visible day at 5,000.
        #expect(abs(first - (29 * 1_000 + 5_000) / 30) < 0.001)
        // A window restarted at the chart's left edge would read 5,000 here.
        #expect(first < 1_500)
    }

    @Test func trailingMeanReachesTheNewLevelOnceTheWindowTurnsOver() throws {
        let history = Fixture.observations(at: Array(-60...(-1)), steps: 1_000)
        let visible = Fixture.observations(at: Array(0...40), steps: 5_000)

        let series = StepStatistics.trailingMeanSeries(
            for: history + visible,
            windowLength: 30,
            from: Fixture.day(0),
            through: Fixture.day(40),
            calendar: Fixture.calendar
        )
        let last = try #require(series.last?.value)
        #expect(abs(last - 5_000) < 0.001)
    }

    // MARK: - Trailing mean: missing observations

    @Test func trailingMeanSkipsMissingDaysRatherThanZeroingThem() throws {
        // Day -1 was never measured. The window averages the two days that were.
        let observations = [
            DailyStepObservation(date: Fixture.day(-2), steps: 1_000),
            DailyStepObservation(date: Fixture.day(0), steps: 2_000),
        ]
        let series = StepStatistics.trailingMeanSeries(
            for: observations,
            windowLength: 3,
            from: Fixture.day(0),
            through: Fixture.day(0),
            calendar: Fixture.calendar
        )
        let value = try #require(series.first?.value)
        #expect(value == 1_500)
        // Treating the gap as a zero would give 1,000.
        #expect(series.first?.observedDays == 2)
    }

    @Test func trailingMeanIsNilWhenTheWindowIsTooSparse() {
        let observations = Fixture.observations(at: [0, -1], steps: 4_000)
        let series = StepStatistics.trailingMeanSeries(
            for: observations,
            windowLength: 10,
            from: Fixture.day(0),
            through: Fixture.day(0),
            minimumCoverage: 0.5,
            calendar: Fixture.calendar
        )
        #expect(series.count == 1)
        #expect(series.first?.value == nil)
        #expect(series.first?.observedDays == 2)
    }

    @Test func trailingMeanAppearsOnceCoverageIsMet() throws {
        let observations = Fixture.observations(at: Array(-4...0), steps: 4_000)
        let series = StepStatistics.trailingMeanSeries(
            for: observations,
            windowLength: 10,
            from: Fixture.day(0),
            through: Fixture.day(0),
            minimumCoverage: 0.5,
            calendar: Fixture.calendar
        )
        #expect(try #require(series.first?.value) == 4_000)
    }

    @Test func unobservedDaysStillCarryATrailingMean() throws {
        // Day 0 has no observation of its own, but the preceding window does, so
        // the trend line continues across the gap.
        let observations = Fixture.observations(at: Array(-5...(-1)), steps: 3_000)
        let series = StepStatistics.trailingMeanSeries(
            for: observations,
            windowLength: 6,
            from: Fixture.day(0),
            through: Fixture.day(0),
            minimumCoverage: 0.5,
            calendar: Fixture.calendar
        )
        #expect(try #require(series.first?.value) == 3_000)
    }

    // MARK: - Trailing mean: dates

    @Test func emitsOnePointPerCalendarDayInRange() {
        let series = StepStatistics.trailingMeanSeries(
            for: Fixture.observations(at: [0], steps: 2_000),
            windowLength: 30,
            from: Fixture.day(-9),
            through: Fixture.day(0),
            calendar: Fixture.calendar
        )
        #expect(series.count == 10)
        #expect(series.map(\.date) == (-9...0).map(Fixture.day))
    }

    @Test func pointDatesAreStartOfDayAndAscending() {
        let noon = Fixture.calendar.date(byAdding: .hour, value: 13, to: Fixture.day(0))!
        let series = StepStatistics.trailingMeanSeries(
            for: Fixture.observations(at: Array(-30...0), steps: 2_000),
            windowLength: 30,
            from: Fixture.calendar.date(byAdding: .day, value: -5, to: noon)!,
            through: noon,
            calendar: Fixture.calendar
        )
        for point in series {
            #expect(point.date == Fixture.calendar.startOfDay(for: point.date))
        }
        #expect(series.map(\.date) == series.map(\.date).sorted())
        #expect(series.last?.date == Fixture.day(0))
    }

    @Test func observationsAreMatchedByDayRegardlessOfTimeOfDay() throws {
        // A source that hands back mid-day timestamps must still line up.
        let midday = Fixture.calendar.date(byAdding: .hour, value: 11, to: Fixture.day(0))!
        let series = StepStatistics.trailingMeanSeries(
            for: [DailyStepObservation(date: midday, steps: 6_000)],
            windowLength: 1,
            from: Fixture.day(0),
            through: Fixture.day(0),
            calendar: Fixture.calendar
        )
        #expect(try #require(series.first?.value) == 6_000)
    }

    @Test func invertedRangeProducesNoPoints() {
        let series = StepStatistics.trailingMeanSeries(
            for: Fixture.observations(at: [0], steps: 1_000),
            from: Fixture.day(0),
            through: Fixture.day(-5),
            calendar: Fixture.calendar
        )
        #expect(series.isEmpty)
    }

    // MARK: - Segmenting for the chart

    @Test func valueSegmentsBreakAtGaps() {
        let points = [
            TrailingMeanPoint(date: Fixture.day(-4), value: 1_000, observedDays: 30),
            TrailingMeanPoint(date: Fixture.day(-3), value: 1_100, observedDays: 30),
            TrailingMeanPoint(date: Fixture.day(-2), value: nil, observedDays: 3),
            TrailingMeanPoint(date: Fixture.day(-1), value: 1_300, observedDays: 30),
            TrailingMeanPoint(date: Fixture.day(0), value: 1_400, observedDays: 30),
        ]
        let segments = points.valueSegments
        #expect(segments.count == 2)
        #expect(segments[0].map(\.value) == [1_000, 1_100])
        #expect(segments[1].map(\.value) == [1_300, 1_400])
    }

    @Test func valueSegmentsAreEmptyWhenNothingIsAverageable() {
        let points = (-2...0).map { TrailingMeanPoint(date: Fixture.day($0), value: nil, observedDays: 1) }
        #expect(points.valueSegments.isEmpty)
        #expect([TrailingMeanPoint]().valueSegments.isEmpty)
    }

    @Test func valueSegmentsKeepASingleRunIntact() {
        let points = (-5...0).map { TrailingMeanPoint(date: Fixture.day($0), value: 2_000, observedDays: 30) }
        #expect(points.valueSegments.count == 1)
        #expect(points.valueSegments.first?.count == 6)
    }
}

struct StepSummaryTests {
    private typealias Fixture = StepFixtures

    @Test func summaryReportsCoverageAlongsideTheStatistics() throws {
        // 28 recorded days inside a 30-day period.
        let observations = Fixture.observations(at: Array(-27...0), steps: 2_000)
        let summary = try #require(StepSummary(observations: observations, periodDayCount: 30))

        #expect(summary.average == 2_000)
        #expect(summary.median == 2_000)
        #expect(summary.peak.steps == 2_000)
        #expect(summary.observedDayCount == 28)
        #expect(summary.periodDayCount == 30)
        #expect(summary.unobservedDayCount == 2)
    }

    @Test func summaryIsNilWhenThePeriodHasNoObservations() {
        #expect(StepSummary(observations: [], periodDayCount: 30) == nil)
    }

    @Test func periodNeverReportsFewerDaysThanWereObserved() throws {
        let observations = Fixture.observations(at: Array(-9...0), steps: 1_000)
        let summary = try #require(StepSummary(observations: observations, periodDayCount: 3))
        #expect(summary.periodDayCount == 10)
        #expect(summary.unobservedDayCount == 0)
    }
}
