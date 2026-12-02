//
//  MovementScreen.swift
//  GettingSomewhere
//

import Charts
import SwiftUI

/// Answers one question: how is typical daily movement changing over time?
struct MovementScreen: View {
    @State private var store: MovementStore
    /// Raw x position from the chart, before it is snapped to a day.
    @State private var selection: Date?
    @ScaledMetric(relativeTo: .largeTitle) private var headlineSize: Double = 54

    init(store: MovementStore) {
        _store = State(initialValue: store)
    }

    private var selectedDay: Date? {
        selection.map(store.day(containing:))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    periodControl
                    headline
                    chartSection
                    distribution
                    footnote
                }
                // 16pt matches the leading inset of the navigation bar's large
                // title, so the whole screen shares one left edge.
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .navigationTitle("Movement")
            .task(id: store.period) { await store.load() }
            .onChange(of: store.period) { selection = nil }
        }
    }

    // MARK: - Period

    private var periodControl: some View {
        Picker("Period", selection: $store.period) {
            ForEach(MovementPeriod.allCases) { period in
                Text(period.label).tag(period)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    // MARK: - Headline

    private var headline: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionLabel("Average daily steps")
            Text(store.summary.map { Int($0.average.rounded()).stepsFormatted } ?? "—")
                .font(.system(size: headlineSize, weight: .light))
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.default, value: store.summary?.average)
            Text(coverageDescription)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var coverageDescription: String {
        guard let summary = store.summary else { return store.period.title }
        let coverage = "\(summary.observedDayCount) of \(summary.periodDayCount) days recorded"
        return "\(store.period.title) · \(coverage)"
    }

    // MARK: - Chart

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            readout
            chart
                .frame(height: 280)
                // Room for the last date label, which is centred on the final
                // day and would otherwise run into the edge of the screen.
                .padding(.trailing, 14)
                .accessibilityLabel("Daily step counts with a 30-day trailing average")
        }
    }

    /// Legend when nothing is selected, inspected day when something is.
    ///
    /// Both states are a single line occupying the same slot, so the chart never
    /// shifts underfoot and no empty row is reserved above the legend.
    @ViewBuilder
    private var readout: some View {
        HStack(spacing: 6) {
            if let selectedDay {
                Text(selectedDay.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                    .font(.subheadline.weight(.medium))
                separator
                if let steps = store.steps(on: selectedDay) {
                    Text("\(steps.stepsFormatted) steps")
                        .font(.subheadline.monospacedDigit())
                } else {
                    Text("No data recorded")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let mean = store.trailingMean(on: selectedDay) {
                    separator
                    Text("\(Int(mean.rounded()).stepsFormatted) average")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Color.trailingMean)
                }
            } else {
                // No uppercase label here: it would only repeat the legend.
                legendItem(label: "Daily steps") {
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(Color.dailyStepSwatch)
                        .frame(width: 3, height: 12)
                }
                legendItem(label: "30-day average") {
                    Capsule()
                        .fill(Color.trailingMean)
                        .frame(width: 16, height: 2.5)
                }
                .padding(.leading, 8)
            }
        }
        .frame(minHeight: 22, alignment: .bottomLeading)
        .animation(.none, value: selectedDay)
    }

    private var separator: some View {
        Text("·").foregroundStyle(.tertiary)
    }

    private func legendItem(label: String, @ViewBuilder swatch: () -> some View) -> some View {
        HStack(spacing: 6) {
            swatch()
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    @ChartContentBuilder
    private var dailyBars: some ChartContent {
        ForEach(store.observations) { observation in
            BarMark(
                x: .value("Day", observation.date),
                y: .value("Steps", Double(observation.steps)),
                width: barWidth
            )
            .foregroundStyle(observation.date == selectedDay ? Color.dailyStepHighlighted : Color.dailyStep)
            .accessibilityLabel(observation.date.formatted(.dateTime.day().month(.abbreviated).year()))
            .accessibilityValue("\(observation.steps.stepsFormatted) steps")
        }
    }

    @ChartContentBuilder
    private var trailingMeanLine: some ChartContent {
        // One series per run of consecutive averageable days, so stretches too
        // sparse to average read as gaps rather than as a confident straight
        // segment drawn across them.
        ForEach(Array(store.trailingMeanSegments.enumerated()), id: \.offset) { index, segment in
            ForEach(segment) { point in
                LineMark(
                    x: .value("Day", point.date),
                    y: .value("30-day average", point.value),
                    series: .value("Segment", index)
                )
                .foregroundStyle(Color.trailingMean)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .interpolationMethod(.monotone)
                .accessibilityHidden(true)
            }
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

    private var chart: some View {
        Chart {
            baselineRule
            selectionRule
            dailyBars
            trailingMeanLine
        }
        .chartXSelection(value: $selection)
        .chartXScale(domain: store.plotXDomain)
        .chartYScale(domain: 0...yAxisMaximum)
        .chartXAxis {
            AxisMarks(preset: .aligned, values: .automatic(desiredCount: 4)) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(date, format: store.period.axisLabelFormat)
                            .font(.caption2)
                    }
                }
            }
        }
        // Labelling the ceiling as well as the floor explains the plot's extent;
        // an automatic count leaves the top gridline unlabelled and the
        // headroom above the tallest bar looking arbitrary.
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, yAxisMaximum / 2, yAxisMaximum]) { value in
                AxisGridLine().foregroundStyle(Color.chartGridline)
                AxisValueLabel {
                    if let steps = value.as(Double.self) {
                        Text(Int(steps).stepsAbbreviated)
                            .font(.caption2)
                            // A gutter between the labels and the plot.
                            .padding(.trailing, 6)
                    }
                }
            }
        }
    }

    /// Days should read as individual days. Swift Charts' automatic width fills
    /// the whole slot, which turns 90 bars into one solid block; these widths
    /// keep a hairline of space between days for as long as that is possible.
    private var barWidth: MarkDimension {
        switch store.period {
        case .thirtyDays: .fixed(7)
        case .ninetyDays: .fixed(2.5)
        case .sixMonths: .fixed(1.4)
        case .oneYear: .fixed(1)
        }
    }

    /// Rounded up to the next 2,000 so the gridlines land on readable numbers.
    private var yAxisMaximum: Double {
        let observed = store.observations.map(\.steps).max() ?? 0
        let step = 2_000.0
        return max(step, (Double(observed) / step).rounded(.up) * step)
    }

    // MARK: - Distribution

    private var distribution: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Distribution")
            VStack(spacing: 0) {
                Divider()
                statRow(
                    label: "Median day",
                    value: store.summary.map { Int($0.median.rounded()).stepsFormatted } ?? "—"
                )
                Divider()
                statRow(
                    label: "Highest day",
                    value: store.summary.map { $0.peak.steps.stepsFormatted } ?? "—",
                    detail: store.summary?.peak.date.formatted(.dateTime.day().month(.abbreviated))
                )
                Divider()
            }
        }
    }

    private func statRow(label: String, value: String, detail: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 16)
            if let detail {
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }
            Text(value)
                .font(.subheadline.monospacedDigit())
        }
        .padding(.vertical, 13)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Footnote

    private var footnote: some View {
        Text("Days with no recorded data appear as gaps, never as zeros.")
            .font(.footnote)
            .foregroundStyle(.tertiary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    MovementScreen(store: MovementStore(source: SyntheticStepDataSource()))
}
