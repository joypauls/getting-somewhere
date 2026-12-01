//
//  MovementPeriodTests.swift
//  GettingSomewhereTests
//

import Foundation
import Testing
@testable import GettingSomewhere

struct MovementPeriodTests {
    private let calendar = Calendar.current
    private let endDate = DateComponents(calendar: .current, year: 2026, month: 6, day: 15).date!

    @Test func dayBasedPeriodsCountInclusively() {
        #expect(MovementPeriod.thirtyDays.dayCount(endingOn: endDate, calendar: calendar) == 30)
        #expect(MovementPeriod.ninetyDays.dayCount(endingOn: endDate, calendar: calendar) == 90)
    }

    @Test func thirtyDayPeriodStartsTwentyNineDaysBack() {
        let expected = calendar.date(byAdding: .day, value: -29, to: calendar.startOfDay(for: endDate))!
        #expect(MovementPeriod.thirtyDays.startDate(endingOn: endDate, calendar: calendar) == expected)
    }

    @Test func calendarBasedPeriodsStartTheDayAfterTheOffset() {
        let lastDay = calendar.startOfDay(for: endDate)
        let sixMonthsBack = calendar.date(byAdding: .month, value: -6, to: lastDay)!
        let yearBack = calendar.date(byAdding: .year, value: -1, to: lastDay)!

        #expect(
            MovementPeriod.sixMonths.startDate(endingOn: endDate, calendar: calendar)
                == calendar.date(byAdding: .day, value: 1, to: sixMonthsBack)!
        )
        #expect(
            MovementPeriod.oneYear.startDate(endingOn: endDate, calendar: calendar)
                == calendar.date(byAdding: .day, value: 1, to: yearBack)!
        )
    }

    @Test func calendarBasedPeriodsVaryInLengthWithTheCalendar() {
        // Month and year lengths are not fixed; the count should reflect that
        // rather than pretending 6 months is 180 days.
        let sixMonths = MovementPeriod.sixMonths.dayCount(endingOn: endDate, calendar: calendar)
        let year = MovementPeriod.oneYear.dayCount(endingOn: endDate, calendar: calendar)
        #expect((180...185).contains(sixMonths))
        #expect((365...366).contains(year))
    }

    @Test func boundsAreNormalizedToStartOfDay() {
        let evening = calendar.date(byAdding: .hour, value: 22, to: calendar.startOfDay(for: endDate))!
        for period in MovementPeriod.allCases {
            let start = period.startDate(endingOn: evening, calendar: calendar)
            #expect(start == calendar.startOfDay(for: start))
            #expect(period.dayCount(endingOn: evening, calendar: calendar)
                == period.dayCount(endingOn: endDate, calendar: calendar))
        }
    }

    @Test func everyPeriodHasDistinctLabels() {
        let labels = MovementPeriod.allCases.map(\.label)
        #expect(Set(labels).count == MovementPeriod.allCases.count)
        #expect(labels == ["30D", "90D", "6M", "1Y"])
    }
}
