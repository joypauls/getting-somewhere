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
    @Namespace private var periodNamespace

    init(store: MovementStore) {
        _store = State(initialValue: store)
    }

    private var selectedDay: Date? {
        selection.map(store.day(containing:))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    periodControl
                    overviewCard
                    distributionCard
                    footnote
                }
                // 16pt matches the leading inset of the navigation bar's large
                // title, so the whole screen shares one left edge.
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Movement")
            .task(id: store.period) { await store.load() }
            .onChange(of: store.period) { selection = nil }
        }
    }

    // MARK: - Period

    /// Typographic tabs rather than a segmented control: the stock control is a
    /// heavy grey slab directly beneath the title, and it reads as a form field
    /// rather than as a dimension of the analysis. The underline is neutral so
    /// the accent keeps meaning one thing — the trend line.
    private var periodControl: some View {
        HStack(spacing: 22) {
            ForEach(MovementPeriod.allCases) { period in
                let isSelected = period == store.period
                Button {
                    // Deliberately unanimated: an animated transaction here
                    // reaches the chart too, and Swift Charts responds by
                    // morphing one period's bars into another's.
                    store.period = period
                } label: {
                    Text(period.label)
                        .font(.subheadline.weight(isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                        // The rule is an overlay rather than a stacked sibling:
                        // a Capsule has no intrinsic width, so as a sibling it
                        // stretches and drags the whole row apart.
                        .padding(.bottom, 6)
                        .overlay(alignment: .bottom) {
                            if isSelected {
                                Capsule()
                                    .fill(Color.primary)
                                    .frame(height: 1.5)
                                    .matchedGeometryEffect(id: "selectedPeriod", in: periodNamespace)
                            }
                        }
                        // Outside the overlay, so the tap target can reach 44pt
                        // without pushing the rule away from its label.
                        .padding(.vertical, 9)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(period.title)
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            }
        }
        // Scoped to the selector, so only the rule slides.
        .animation(.snappy(duration: 0.25), value: store.period)
    }

    // MARK: - Headline

    /// The period's figure and its chart belong together: both describe the
    /// same window, so they share one surface.
    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            headline
            chartSection
        }
        .cardSurface()
    }

    private var headline: some View {
        VStack(alignment: .leading, spacing: 4) {
            SectionLabel("Average daily steps")
            Text(store.summary.map { Int($0.average.rounded()).stepsFormatted } ?? "—")
                .font(.system(size: headlineSize, weight: .light))
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.default, value: store.summary?.average)
            Text(coverageDescription)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var coverageDescription: String {
        guard let summary = store.summary else { return store.loadedPeriod.title }
        let coverage = "\(summary.observedDayCount) of \(summary.periodDayCount) days recorded"
        return "\(store.loadedPeriod.title) · \(coverage)"
    }

    // MARK: - Chart

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            readout
            chart
                .frame(height: 280)
                // Room for the last date label, which is centred on the final
                // day and would otherwise run into the edge of the card.
                .padding(.trailing, 6)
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

    /// Marks where the trend stands today, so the line reads as a position and
    /// not just a shape.
    @ChartContentBuilder
    private var trendEndpoint: some ChartContent {
        if let last = store.trailingMeanSegments.last?.last {
            PointMark(
                x: .value("Day", last.date),
                y: .value("30-day average", last.value)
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

    private var chart: some View {
        Chart {
            baselineRule
            selectionRule
            dailyBars
            trailingMeanLine
            trendEndpoint
        }
        .chartXSelection(value: $selection)
        .chartXScale(domain: store.plotXDomain)
        .chartYScale(domain: 0...yAxisTop)
        .chartXAxis {
            AxisMarks(preset: .aligned, values: .automatic(desiredCount: 4)) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(date, format: store.loadedPeriod.axisLabelFormat)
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
            AxisMarks(position: .leading, values: yAxisValues) { value in
                AxisGridLine().foregroundStyle(Color.chartGridline)
                AxisValueLabel {
                    if let steps = value.as(Double.self) {
                        Text(Int(steps).stepsAbbreviated)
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

    /// Days should read as individual days. Swift Charts' automatic width fills
    /// the whole slot, which turns 90 bars into one solid block; these widths
    /// keep a hairline of space between days for as long as that is possible.
    private var barWidth: MarkDimension {
        switch store.loadedPeriod {
        case .thirtyDays: .fixed(7)
        case .ninetyDays: .fixed(2.5)
        case .sixMonths: .fixed(1.4)
        case .oneYear: .fixed(1)
        }
    }

    /// A ceiling just clear of the tallest bar, on a round thousand.
    private var yAxisTop: Double {
        let observed = Double(store.observations.map(\.steps).max() ?? 0)
        return max(1_000, (observed * 1.05 / 1_000).rounded(.up) * 1_000)
    }

    /// Gridlines on round thousands, at most four intervals.
    ///
    /// Halving a data-driven ceiling produces arbitrary labels (0 / 7k / 14k).
    /// Choosing the step independently keeps them readable, and letting the
    /// lines stop below the ceiling avoids a band of dead space at the top.
    private var yAxisValues: [Double] {
        let top = yAxisTop
        let step = [1_000.0, 2_000, 5_000, 10_000].first { top / $0 <= 4 } ?? 10_000
        return Array(stride(from: 0, through: top, by: step))
    }

    // MARK: - Distribution

    /// A pair of figures rather than a list of rows: two numbers side by side
    /// read as analysis, where stacked label-and-value rows read as settings.
    private var distributionCard: some View {
        HStack(alignment: .top, spacing: 16) {
            statColumn(
                label: "Median day",
                value: store.summary.map { Int($0.median.rounded()).stepsFormatted } ?? "—",
                detail: "steps"
            )
            statColumn(
                label: "Highest day",
                value: store.summary.map { $0.peak.steps.stepsFormatted } ?? "—",
                detail: store.summary?.peak.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
            )
        }
        .cardSurface()
    }

    private func statColumn(label: String, value: String, detail: String?) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            SectionLabel(label)
            Text(value)
                .font(.system(.title2, weight: .regular))
                .monospacedDigit()
            if let detail {
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
