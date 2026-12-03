//
//  MovementHeadline.swift
//  GettingSomewhere
//

import SwiftUI

/// The period's average, with the coverage it rests on.
///
/// A statistic over a period with gaps describes the days that were recorded,
/// not the period, so the two are never shown apart.
struct MovementHeadline: View {
    enum Prominence {
        /// The figure the detail screen is built around.
        case display
        /// A line in a card that leads somewhere else.
        case compact
    }

    let summary: StepSummary?
    let period: MovementPeriod
    var prominence: Prominence = .display

    @ScaledMetric(relativeTo: .largeTitle) private var displaySize: Double = 54

    var body: some View {
        VStack(alignment: .leading, spacing: prominence == .display ? 4 : 2) {
            SectionLabel("Average daily steps")
            figure
            Text(coverageDescription)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var figure: some View {
        let text = Text(summary.map { $0.average.formatted(.stepCount) } ?? "—")
            .monospacedDigit()
            .contentTransition(.numericText())

        switch prominence {
        case .display:
            text
                .font(.system(size: displaySize, weight: .light))
                .animation(.default, value: summary?.average)
        case .compact:
            text.font(.system(.title, weight: .light))
        }
    }

    private var coverageDescription: String {
        guard let summary else { return period.title }
        return "\(period.title) · \(summary.observedDayCount) of \(summary.periodDayCount) days recorded"
    }
}

#Preview("Display") {
    MovementHeadline(summary: .preview, period: .ninetyDays)
        .cardSurface()
        .padding()
        .background(Color(.systemGroupedBackground))
}

#Preview("Compact") {
    MovementHeadline(summary: .preview, period: .ninetyDays, prominence: .compact)
        .cardSurface()
        .padding()
        .background(Color(.systemGroupedBackground))
}

#Preview("No observations") {
    MovementHeadline(summary: nil, period: .ninetyDays)
        .cardSurface()
        .padding()
        .background(Color(.systemGroupedBackground))
}
