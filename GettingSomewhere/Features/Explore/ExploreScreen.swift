//
//  ExploreScreen.swift
//  GettingSomewhere
//

import SwiftUI

/// The catalogue of metrics, measured and not.
///
/// Unmeasured metrics are listed rather than hidden: knowing what the app does
/// not yet know is itself information, and it keeps the roadmap honest.
struct ExploreScreen: View {
    let movement: MovementStore

    var body: some View {
        List {
            Section {
                ForEach(Metric.allCases.filter(\.isAvailable)) { metric in
                    NavigationLink(value: metric) {
                        MetricRow(metric: metric)
                    }
                }
            }
            Section("Not yet measured") {
                ForEach(Metric.allCases.filter { !$0.isAvailable }) { metric in
                    MetricRow(metric: metric)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Explore")
        .navigationDestination(for: Metric.self) { MetricDestination(metric: $0, movement: movement) }
    }
}

private struct MetricRow: View {
    let metric: Metric

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(metric.title)
                if let subtitle = metric.subtitle {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        } icon: {
            Image(systemName: metric.systemImage)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    PreviewStoreHost { store in
        NavigationStack { ExploreScreen(movement: store) }
    }
}
