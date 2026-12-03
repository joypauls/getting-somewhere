//
//  MovementStoreTests.swift
//  GettingSomewhereTests
//

import Foundation
import Testing
@testable import GettingSomewhere

/// Returns a fixed series, so what the store asks for and what it does with the
/// answer are both observable.
private struct FixedStepDataSource: StepDataSource {
    let observations: [DailyStepObservation]

    func dailyStepObservations(from startDate: Date, through endDate: Date) -> [DailyStepObservation] {
        observations.filter { $0.date >= startDate && $0.date <= endDate }
    }
}

@MainActor
struct MovementStoreTests {
    private let calendar = Calendar.current
    private let referenceDate = DateComponents(calendar: .current, year: 2026, month: 6, day: 15).date!

    private func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: referenceDate))!
    }

    /// 1,000 steps a day until the visible 30-day period begins, 5,000 after.
    private func steppedSource(period: MovementPeriod = .thirtyDays) -> FixedStepDataSource {
        let firstVisibleDay = period.startDate(endingOn: referenceDate, calendar: calendar)
        let observations = (-400...0).map { offset -> DailyStepObservation in
            let date = day(offset)
            return DailyStepObservation(date: date, steps: date < firstVisibleDay ? 1_000 : 5_000)
        }
        return FixedStepDataSource(observations: observations)
    }

    private func store(
        source: any StepDataSource,
        period: MovementPeriod = .thirtyDays
    ) -> MovementStore {
        MovementStore(source: source, period: period, referenceDate: referenceDate, calendar: calendar)
    }

    @Test func trailingMeanIsWarmAtTheLeftEdgeOfTheChart() async throws {
        let store = store(source: steppedSource())
        await store.load()

        let first = try #require(store.trailingMean.first)
        #expect(first.date == store.firstDay)
        #expect(first.observedDays == 30)

        // 29 days of history at 1,000 plus the first visible day at 5,000. Had
        // the calculation restarted at the chart boundary this would be 5,000.
        let expected = (29 * 1_000 + 5_000) / 30.0
        #expect(abs(try #require(first.value) - expected) < 0.001)
    }

    @Test func trailingMeanCoversEveryDayOfThePeriod() async throws {
        let store = store(source: steppedSource())
        await store.load()

        #expect(store.trailingMean.count == 30)
        #expect(store.trailingMean.first?.date == store.firstDay)
        #expect(store.trailingMean.last?.date == store.lastDay)
        #expect(store.trailingMeanSegments.count == 1)
    }

    @Test func barsAreConfinedToTheVisiblePeriod() async throws {
        let store = store(source: steppedSource())
        await store.load()

        #expect(store.observations.count == 30)
        #expect(store.observations.allSatisfy { $0.date >= store.firstDay })
        #expect(store.observations.allSatisfy { $0.date <= store.lastDay })
        // History fetched for the trailing mean must not leak into the bars or
        // the headline average.
        #expect(store.observations.allSatisfy { $0.steps == 5_000 })
        #expect(store.summary?.average == 5_000)
    }

    @Test func summaryReportsMissingDaysWithinThePeriod() async throws {
        let source = FixedStepDataSource(
            observations: (-400...0).compactMap { offset in
                // Two days inside the visible 30-day window were never recorded.
                guard offset != -3, offset != -7 else { return nil }
                return DailyStepObservation(date: day(offset), steps: 2_000)
            }
        )
        let store = store(source: source)
        await store.load()

        let summary = try #require(store.summary)
        #expect(summary.periodDayCount == 30)
        #expect(summary.observedDayCount == 28)
        #expect(summary.unobservedDayCount == 2)
        #expect(summary.average == 2_000)
    }

    @Test func missingDaysAreAbsentFromTheBarsButKeepTheTrendContinuous() async throws {
        let source = FixedStepDataSource(
            observations: (-400...0).compactMap { offset in
                guard offset != -3 else { return nil }
                return DailyStepObservation(date: day(offset), steps: 2_000)
            }
        )
        let store = store(source: source)
        await store.load()

        #expect(store.steps(on: day(-3)) == nil)
        #expect(store.steps(on: day(-4)) == 2_000)
        // The trend line still has a value on the unobserved day, and does not
        // dip toward zero because of it.
        #expect(store.trailingMean(on: day(-3)) == 2_000)
        #expect(store.trailingMeanSegments.count == 1)
    }

    @Test func changingPeriodReloadsTheVisibleWindow() async throws {
        let store = store(source: steppedSource(period: .thirtyDays))
        await store.load()
        #expect(store.observations.count == 30)

        store.period = .ninetyDays
        await store.load()
        #expect(store.observations.count == 90)
        #expect(store.trailingMean.count == 90)
        #expect(store.summary?.periodDayCount == 90)
    }

    @Test func chartWindowHoldsUntilTheNewPeriodHasLoaded() async throws {
        // Selecting a period must not move the axis before the matching data
        // arrives, or the chart briefly draws one period against another's
        // date range.
        let store = store(source: steppedSource(), period: .thirtyDays)
        await store.load()
        let windowBefore = store.firstDay

        store.period = .ninetyDays
        #expect(store.loadedPeriod == .thirtyDays)
        #expect(store.firstDay == windowBefore)
        #expect(store.observations.count == 30)

        await store.load()
        #expect(store.loadedPeriod == .ninetyDays)
        #expect(store.firstDay < windowBefore)
        #expect(store.observations.count == 90)
    }

    @Test func emptySourceLeavesNoSummaryRatherThanZeroes() async throws {
        let store = store(source: FixedStepDataSource(observations: []))
        await store.load()

        #expect(store.summary == nil)
        #expect(store.observations.isEmpty)
        #expect(store.trailingMeanSegments.isEmpty)
        // Days are still enumerated, they simply have nothing to average.
        #expect(store.trailingMean.count == 30)
        #expect(store.trailingMean.allSatisfy { $0.value == nil })
    }

    @Test func plotDomainSurroundsTheVisiblePeriod() async {
        let store = store(source: steppedSource())
        await store.load()

        #expect(store.plotXDomain.lowerBound < store.firstDay)
        #expect(store.plotXDomain.upperBound > store.lastDay)
    }

    @Test func selectionSnapsToTheContainingDay() async {
        let store = store(source: steppedSource())
        await store.load()

        let afternoon = calendar.date(byAdding: .hour, value: 15, to: day(-5))!
        #expect(store.day(containing: afternoon) == day(-5))
        #expect(store.steps(on: store.day(containing: afternoon)) == 5_000)
    }

    @Test func plottablePointsMirrorTheObservations() async throws {
        let store = store(source: steppedSource())
        await store.load()

        #expect(store.dailyValues.count == store.observations.count)
        #expect(store.dailyValues.map(\.date) == store.observations.map(\.date))
        #expect(store.dailyValues.allSatisfy { $0.value == 5_000 })
    }

    @Test func valueAxisClearsTheTallestBar() async throws {
        let store = store(source: steppedSource())
        await store.load()

        #expect(store.valueScale.top == 6_000)
        #expect(store.valueScale.top > 5_000)
    }

    @Test func valueAxisStillExistsWithNothingToPlot() async throws {
        let store = store(source: FixedStepDataSource(observations: []))
        await store.load()

        #expect(store.valueScale.top == 1_000)
    }

    @Test func syntheticSourceFillsTheScreen() async throws {
        let store = store(source: SyntheticStepDataSource(endingOn: referenceDate, calendar: calendar), period: .oneYear)
        await store.load()

        let summary = try #require(store.summary)
        #expect(summary.observedDayCount > 300)
        #expect(summary.average > 0)
        #expect(store.trailingMean.allSatisfy { $0.value != nil })
    }
}
