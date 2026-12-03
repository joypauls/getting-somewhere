//
//  ChartScaleTests.swift
//  GettingSomewhereTests
//

import Testing
@testable import GettingSomewhere

struct ChartScaleTests {
    @Test func ceilingClearsTheTallestMarkAndLandsOnAWholeUnit() {
        let scale = ChartScale(maximumValue: 12_400, unit: 1_000)
        #expect(scale.top == 14_000)
        #expect(scale.top > 12_400)
    }

    @Test func ceilingRoundsUpEvenWhenTheMaximumIsAlreadyWhole() {
        // A bar exactly on the ceiling would touch the top of the plot.
        let scale = ChartScale(maximumValue: 10_000, unit: 1_000)
        #expect(scale.top == 11_000)
    }

    @Test func emptyOrZeroDataStillProducesAPlot() {
        for maximum in [0.0, -5] {
            let scale = ChartScale(maximumValue: maximum, unit: 1_000)
            #expect(scale.top == 1_000)
            #expect(scale.gridlineValues == [0, 1_000])
        }
    }

    @Test func gridlinesFallOnRoundUnitsRatherThanFractionsOfTheCeiling() {
        // Halving a data-driven ceiling would give 0 / 7k / 14k.
        let scale = ChartScale(maximumValue: 12_400, unit: 1_000)
        #expect(scale.gridlineValues == [0, 5_000, 10_000])
    }

    @Test func gridlineStepGrowsRatherThanCrowdingTheAxis() {
        let steps = [3_000.0, 5_000, 12_400, 25_000].map { maximum in
            let values = ChartScale(maximumValue: maximum, unit: 1_000).gridlineValues
            return values.count >= 2 ? values[1] : 0
        }
        #expect(steps == [1_000, 2_000, 5_000, 10_000])
    }

    @Test func gridlineCountStaysWithinTheIntervalBudget() {
        for maximum in stride(from: 500.0, through: 40_000, by: 500) {
            let scale = ChartScale(maximumValue: maximum, unit: 1_000)
            #expect(scale.gridlineValues.count <= 5)
            #expect(scale.gridlineValues.first == 0)
            #expect(scale.gridlineValues.allSatisfy { $0 <= scale.top })
        }
    }

    @Test func veryLargeValuesFallBackToTheWidestStepRatherThanFailing() {
        let scale = ChartScale(maximumValue: 400_000, unit: 1_000)
        #expect(scale.top == 420_000)
        #expect(scale.gridlineValues[1] == 10_000)
    }

    @Test func theSameRulesApplyAtAnotherMetricsScale() {
        // Resting heart rate, in beats per minute.
        let scale = ChartScale(maximumValue: 72, unit: 10)
        #expect(scale.top == 80)
        #expect(scale.gridlineValues == [0, 20, 40, 60, 80])
    }
}
