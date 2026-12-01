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
                VStack(alignment: .leading, spacing: 40) {
                    periodControl
                    headline
                    chartSection
                    distribution
                    footnote
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 56)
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
        VStack(alignment: .leading, spacing: 18) {
            readout
            chart
                .frame(height: 260)
                .accessibilityLabel("Daily step counts with a 30-day trailing average")
        }
    }

    /// Legend when nothing is selected, inspected day when something is. Both
    /// occupy the same space so the chart never shifts underfoot.
    @ViewBuilder
    private var readout: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let selectedDay {
                SectionLabel(selectedDay.formatted(.dateTime.weekday(.abbreviated).day().month(.wide)))
                HStack(spacing: 6) {
                    if let steps = store.steps(on: selectedDay) {
                        Text("\(steps.stepsFormatted) steps")
                            .font(.subheadline.monospacedDigit())
                    } else {
                        Text("No data recorded")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if let mean = store.trailingMean(on: selectedDay) {
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text("\(Int(mean.rounded()).stepsFormatted) average")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(Color.trailingMean)
                    }
                }
            } else {
                SectionLabel("Daily steps and 30-day average")
                HStack(spacing: 14) {
                    legendItem(label: "Daily") {
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Color.dailyStep)
                            .frame(width: 3, height: 12)
                    }
                    legendItem(label: "30-day average") {
                        Capsule()
                            .fill(Color.trailingMean)
                            .frame(width: 14, height: 2)
                    }
                }
            }
        }
        .frame(minHeight: 44, alignment: .topLeading)
        .animation(.none, value: selectedDay)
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
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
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

    private var chart: some View {
        Chart {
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
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine().foregroundStyle(.quaternary)
                AxisValueLabel {
                    if let steps = value.as(Double.self) {
                        Text(Int(steps).stepsAbbreviated)
                            .font(.caption2)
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
        Text("Days the device recorded nothing appear as gaps and are left out of every figure above. They are not counted as zero steps.")
            .font(.footnote)
            .foregroundStyle(.tertiary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    MovementScreen(store: MovementStore(source: SyntheticStepDataSource()))
}
