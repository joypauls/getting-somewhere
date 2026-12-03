//
//  OverviewScreen.swift
//  GettingSomewhere
//

import SwiftUI

/// Where every measured metric currently stands, one card each.
///
/// Deliberately thin: the Overview reports positions, the detail screens carry
/// the analysis. With one metric measured there is one card, and that is the
/// honest state of the app rather than a layout waiting to be filled.
struct OverviewScreen: View {
    let movement: MovementStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                NavigationLink(value: Metric.movement) {
                    MovementSummaryCard(store: movement)
                }
                .buttonStyle(.plain)

                Text("More metrics appear here as they are measured.")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }
            .screenInsets()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Overview")
        .navigationDestination(for: Metric.self) { MetricDestination(metric: $0, movement: movement) }
        .task(id: movement.period) { await movement.load() }
    }
}

#Preview {
    PreviewStoreHost { store in
        NavigationStack { OverviewScreen(movement: store) }
    }
}
