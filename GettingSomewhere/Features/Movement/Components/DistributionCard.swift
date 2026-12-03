//
//  DistributionCard.swift
//  GettingSomewhere
//

import SwiftUI

/// Where the period's days sat, beyond their average.
struct DistributionCard: View {
    let summary: StepSummary?

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            StatColumn(
                label: "Median day",
                value: summary.map { $0.median.formatted(.stepCount) } ?? "—",
                detail: "steps"
            )
            StatColumn(
                label: "Highest day",
                value: summary.map { $0.peak.steps.formatted(.stepCount) } ?? "—",
                detail: summary?.peak.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
            )
        }
        .cardSurface()
    }
}

#Preview {
    VStack(spacing: 16) {
        DistributionCard(summary: .preview)
        DistributionCard(summary: nil)
    }
    .padding()
    .background(Color(.systemGroupedBackground))
}
