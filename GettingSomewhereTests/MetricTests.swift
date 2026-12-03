//
//  MetricTests.swift
//  GettingSomewhereTests
//

import Testing
@testable import GettingSomewhere

struct MetricTests {
    @Test func exactlyOneMetricIsMeasuredSoFar() {
        #expect(Metric.allCases.filter(\.isAvailable) == [.movement])
    }

    @Test func everyMetricIsLabelledAndDistinct() {
        let titles = Metric.allCases.map(\.title)
        #expect(Set(titles).count == Metric.allCases.count)
        #expect(titles.allSatisfy { !$0.isEmpty })
        #expect(Metric.allCases.allSatisfy { !$0.systemImage.isEmpty })
    }

    @Test func onlyMeasuredMetricsDescribeWhatTheyShow() {
        for metric in Metric.allCases {
            #expect((metric.subtitle != nil) == metric.isAvailable)
        }
    }
}
