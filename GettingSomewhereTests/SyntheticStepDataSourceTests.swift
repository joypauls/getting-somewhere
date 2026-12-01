//
//  SyntheticStepDataSourceTests.swift
//  GettingSomewhereTests
//

import Foundation
import Testing
@testable import GettingSomewhere

struct SyntheticStepDataSourceTests {

    /// A fixed end date keeps every expectation stable regardless of when tests run.
    private static let endDate = DateComponents(calendar: .current, year: 2026, month: 11, day: 30).date!

    private func source(
        seed: UInt64 = SyntheticStepDataSource.defaultSeed,
        dayCount: Int = 730
    ) -> SyntheticStepDataSource {
        SyntheticStepDataSource(seed: seed, dayCount: dayCount, endingOn: Self.endDate)
    }

    // MARK: - Reproducibility

    @Test func sameSeedProducesIdenticalSeries() {
        let first = source().allObservations()
        let second = source().allObservations()
        #expect(first == second)
        #expect(first.isEmpty == false)
    }

    @Test func differentSeedProducesDifferentSeries() {
        let first = source().allObservations()
        let second = source(seed: 99).allObservations()
        #expect(first != second)
    }

    // MARK: - Date handling

    @Test func datesAreStartOfDayAscendingAndUnique() {
        let calendar = Calendar.current
        let observations = source().allObservations()

        for observation in observations {
            #expect(observation.date == calendar.startOfDay(for: observation.date))
        }
        #expect(observations == observations.chronological)
        #expect(Set(observations.map(\.date)).count == observations.count)
    }

    @Test func seriesSpansRequestedWindowEndingOnEndDate() throws {
        let calendar = Calendar.current
        let dayCount = 730
        let observations = source(dayCount: dayCount).allObservations()
        let last = try #require(observations.last)
        let first = try #require(observations.first)

        let expectedStart = calendar.date(byAdding: .day, value: -(dayCount - 1), to: Self.endDate)!
        #expect(first.date >= expectedStart)
        #expect(last.date <= calendar.startOfDay(for: Self.endDate))

        let span = calendar.dateComponents([.day], from: first.date, to: last.date).day!
        #expect(span < dayCount)
        // Gaps are rare, so the series should still reach near both ends of the window.
        #expect(span > dayCount - 15)
    }

    @Test func rangeQueryReturnsOnlyRequestedDays() async throws {
        let calendar = Calendar.current
        // Exercised through the protocol, which is how stores will consume it.
        let source: any StepDataSource = source()
        let start = calendar.date(byAdding: .day, value: -29, to: Self.endDate)!
        let observations = try await source.dailyStepObservations(from: start, through: Self.endDate)

        #expect(observations.isEmpty == false)
        #expect(observations.count <= 30)
        #expect(observations.allSatisfy { $0.date >= calendar.startOfDay(for: start) })
        #expect(observations.allSatisfy { $0.date <= calendar.startOfDay(for: Self.endDate) })
        #expect(observations == observations.chronological)
    }

    @Test func boundsAreInterpretedAsWholeDays() async throws {
        let calendar = Calendar.current
        let source: any StepDataSource = source()
        let noon = calendar.date(byAdding: .hour, value: 12, to: calendar.startOfDay(for: Self.endDate))!
        let fromMidnight = try await source.dailyStepObservations(from: Self.endDate, through: Self.endDate)
        let fromNoon = try await source.dailyStepObservations(from: noon, through: noon)

        #expect(fromMidnight == fromNoon)
    }

    @Test func emptyWindowProducesNoObservations() {
        #expect(source(dayCount: 0).allObservations().isEmpty)
    }

    // MARK: - Missing observations

    @Test func someDaysAreUnrecorded() {
        let dayCount = 730
        let observations = source(dayCount: dayCount).allObservations()
        #expect(observations.count < dayCount)
    }

    @Test func seriesContainsAMultiDayGap() {
        let calendar = Calendar.current
        let observations = source().allObservations()
        let gapLengths = zip(observations, observations.dropFirst()).map { previous, next in
            calendar.dateComponents([.day], from: previous.date, to: next.date).day! - 1
        }
        #expect(gapLengths.contains { $0 >= 5 })
    }

    @Test func zeroStepDaysArePresentAndDistinctFromMissingDays() {
        let observations = source().allObservations()
        let motionless = observations.filter { $0.steps == 0 }

        // Recorded zeroes are real observations, not omissions.
        #expect(motionless.isEmpty == false)
        #expect(motionless.count < observations.count / 10)
    }

    // MARK: - Shape of the data

    @Test func stepsAreNeverNegative() {
        #expect(source().allObservations().allSatisfy { $0.steps >= 0 })
    }

    @Test func baselineYearAveragesAroundTwoThousandSteps() {
        let observations = source().allObservations()
        let baselinePeriod = observations.prefix(200)
        let mean = Double(baselinePeriod.reduce(0) { $0 + $1.steps }) / Double(baselinePeriod.count)
        #expect(mean > 1_600)
        #expect(mean < 2_500)
    }

    @Test func activityIsSubstantiallyHigherByTheEnd() {
        let observations = source().allObservations()
        let early = observations.prefix(60)
        let recent = observations.suffix(60)
        let earlyMean = Double(early.reduce(0) { $0 + $1.steps }) / Double(early.count)
        let recentMean = Double(recent.reduce(0) { $0 + $1.steps }) / Double(recent.count)
        #expect(recentMean > earlyMean * 3)
    }

    @Test func weekendsDifferFromWeekdays() {
        let calendar = Calendar.current
        let observations = source().allObservations().suffix(180)
        let saturdays = observations.filter { calendar.component(.weekday, from: $0.date) == 7 }
        let sundays = observations.filter { calendar.component(.weekday, from: $0.date) == 1 }

        let saturdayMean = Double(saturdays.reduce(0) { $0 + $1.steps }) / Double(saturdays.count)
        let sundayMean = Double(sundays.reduce(0) { $0 + $1.steps }) / Double(sundays.count)
        #expect(saturdayMean > sundayMean)
    }
}

struct SeededRandomNumberGeneratorTests {

    @Test func sameSeedProducesSameStream() {
        var first = SeededRandomNumberGenerator(seed: 7)
        var second = SeededRandomNumberGenerator(seed: 7)
        let a = (0..<16).map { _ in first.next() }
        let b = (0..<16).map { _ in second.next() }
        #expect(a == b)
    }

    @Test func differentSeedsDiverge() {
        var first = SeededRandomNumberGenerator(seed: 7)
        var second = SeededRandomNumberGenerator(seed: 8)
        #expect(first.next() != second.next())
    }

    @Test func gaussianDrawsAreCenteredOnTheMean() {
        var rng = SeededRandomNumberGenerator(seed: 1)
        let samples = (0..<5_000).map { _ in rng.nextGaussian(mean: 3, standardDeviation: 2) }
        let mean = samples.reduce(0, +) / Double(samples.count)
        #expect(abs(mean - 3) < 0.15)
    }
}
