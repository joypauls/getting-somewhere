//
//  StepCountFormatTests.swift
//  GettingSomewhereTests
//

import Foundation
import Testing
@testable import GettingSomewhere

struct StepCountFormatTests {
    @Test func exactCountsAreGrouped() {
        #expect(8_412.formatted(.stepCount) == 8_412.formatted(.number.grouping(.automatic)))
        #expect(0.formatted(.stepCount) == "0")
    }

    @Test func abbreviationKicksInAtAThousand() {
        #expect(999.formatted(.stepCount.abbreviated) == "999")
        #expect(1_000.formatted(.stepCount.abbreviated) == "1k")
        #expect(14_000.formatted(.stepCount.abbreviated) == "14k")
    }

    @Test func abbreviationTruncatesRatherThanRoundsUp() {
        // An axis label must never claim a gridline sits higher than it does.
        #expect(8_999.formatted(.stepCount.abbreviated) == "8k")
    }

    @Test func fractionalStatisticsRoundToWholeSteps() {
        #expect((8_411.6 as Double).formatted(.stepCount) == 8_412.formatted(.stepCount))
        #expect((8_411.4 as Double).formatted(.stepCount) == 8_411.formatted(.stepCount))
    }

    @Test func fractionalStatisticsAbbreviateLikeWholeOnes() {
        #expect((6_204.7 as Double).formatted(.stepCount.abbreviated) == "6k")
    }
}
