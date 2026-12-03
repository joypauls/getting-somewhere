//
//  DailyTrendChart.swift
//  GettingSomewhere
//

import Charts
import SwiftUI

/// Daily values as bars with a trailing mean laid over them.
///
/// Parameterised on `DatedValue` rather than on any one metric: the shape of
/// this chart — a sparse daily series, a segmented trend line, a selection rule —
/// is the house style for every metric, not a property of step counts. What
/// remains metric-specific (bar width, number formatting, axis labels) is passed
/// in rather than generalised prematurely.
struct DailyTrendChart: View {
    /// One bar per observed day. Days absent from this array are drawn as gaps.
    let bars: [DatedValue]
    /// Trend line split into runs of consecutive days that have a value, so
    /// stretches too sparse to average read as gaps rather than as a confident
    /// straight segment drawn across them.
    let trendSegments: [[DatedValue]]
    let xDomain: ClosedRange<Date>
    let scale: ChartScale
    let barWidth: MarkDimension
    let xAxisFormat: Date.FormatStyle
    /// Short form for the value axis, e.g. "8k".
    let axisValueLabel: (Double) -> String
    /// Spoken form for an individual bar, e.g. "8,412 steps".
    let accessibilityValueLabel: (Double) -> String
    let valueName: String
    let trendName: String
    /// Raw x position from the chart, before it is snapped to a day.
    @Binding var selection: Date?
    /// The selected day, already snapped by the caller's calendar.
    let selectedDay: Date?

    var body: some View {
        Chart {
            baselineRule
            selectionRule
            dailyBars
            trendLine
            trendEndpoint
        }
        .chartXSelection(value: $selection)
        .chartXScale(domain: xDomain)
        .chartYScale(domain: 0...scale.top)
        .chartXAxis {
            AxisMarks(preset: .aligned, values: .automatic(desiredCount: 4)) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(date, format: xAxisFormat)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        // Labelling the ceiling as well as the floor explains the plot's extent;
        // an automatic count leaves the top gridline unlabelled and the
        // headroom above the tallest bar looking arbitrary.
        .chartYAxis {
            AxisMarks(position: .leading, values: scale.gridlineValues) { value in
                AxisGridLine().foregroundStyle(Color.chartGridline)
                AxisValueLabel {
                    if let amount = value.as(Double.self) {
                        Text(axisValueLabel(amount))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                            // A gutter between the labels and the plot.
                            .padding(.trailing, 6)
                    }
                }
            }
        }
    }

    @ChartContentBuilder
    private var dailyBars: some ChartContent {
        ForEach(bars) { bar in
            BarMark(
                x: .value("Day", bar.date),
                y: .value(valueName, bar.value),
                width: barWidth
            )
            .foregroundStyle(bar.date == selectedDay ? Color.dailyStepHighlighted : Color.dailyStep)
            .accessibilityLabel(bar.date.formatted(.dateTime.day().month(.abbreviated).year()))
            .accessibilityValue(accessibilityValueLabel(bar.value))
        }
    }

    @ChartContentBuilder
    private var trendLine: some ChartContent {
        // One Swift Charts series per segment: the framework joins a line
        // through whatever points share a series, so a gap has to be expressed
        // as a different series rather than as missing data.
        ForEach(Array(trendSegments.enumerated()), id: \.offset) { index, segment in
            ForEach(segment) { point in
                LineMark(
                    x: .value("Day", point.date),
                    y: .value(trendName, point.value),
                    series: .value("Segment", index)
                )
                .foregroundStyle(Color.trailingMean)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .interpolationMethod(.monotone)
                .accessibilityHidden(true)
            }
        }
    }

    /// Marks where the trend stands today, so the line reads as a position and
    /// not just a shape.
    @ChartContentBuilder
    private var trendEndpoint: some ChartContent {
        if let last = trendSegments.last?.last {
            PointMark(
                x: .value("Day", last.date),
                y: .value(trendName, last.value)
            )
            .foregroundStyle(Color.trailingMean)
            .symbolSize(42)
            .accessibilityHidden(true)
        }
    }

    @ChartContentBuilder
    private var selectionRule: some ChartContent {
        if let selectedDay {
            RuleMark(x: .value("Day", selectedDay))
                .foregroundStyle(Color.primary.opacity(0.22))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4]))
                .zIndex(-1)
        }
    }

    /// Grounds the bars, which otherwise float above the date labels.
    @ChartContentBuilder
    private var baselineRule: some ChartContent {
        RuleMark(y: .value("Zero", 0))
            .foregroundStyle(Color.chartBaseline)
            .lineStyle(StrokeStyle(lineWidth: 0.5))
            .zIndex(-2)
    }
}

/// A legend entry, with a swatch drawn to match the mark it describes.
struct ChartLegendItem: View {
    enum Mark {
        case bar
        case trend
    }

    let mark: Mark
    let label: String

    init(_ mark: Mark, label: String) {
        self.mark = mark
        self.label = label
    }

    var body: some View {
        HStack(spacing: 6) {
            swatch
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var swatch: some View {
        switch mark {
        case .bar:
            RoundedRectangle(cornerRadius: 1.5)
                .fill(Color.dailyStepSwatch)
                .frame(width: 3, height: 12)
        case .trend:
            Capsule()
                .fill(Color.trailingMean)
                .frame(width: 16, height: 2.5)
        }
    }
}
