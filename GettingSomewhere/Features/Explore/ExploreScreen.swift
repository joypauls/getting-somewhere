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

    private var measured: [Metric] { Metric.allCases.filter(\.isAvailable) }
    private var unmeasured: [Metric] { Metric.allCases.filter { !$0.isAvailable } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CardSection {
                    ForEach(measured) { metric in
                        NavigationLink(value: metric) {
                            MetricRow(metric: metric, isLink: true)
                        }
                        .buttonStyle(.plain)
                        if metric != measured.last { Divider() }
                    }
                }

                CardSection(title: "Not yet measured") {
                    ForEach(unmeasured) { metric in
                        MetricRow(metric: metric)
                            .foregroundStyle(.secondary)
                        if metric != unmeasured.last { Divider() }
                    }
                }
            }
            .screenInsets()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Explore")
        .navigationDestination(for: Metric.self) { MetricDestination(metric: $0, movement: movement) }
    }
}

private struct MetricRow: View {
    let metric: Metric
    var isLink = false

    var body: some View {
        HStack {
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
            Spacer(minLength: 12)
            if isLink {
                // A plain NavigationLink outside a List draws no disclosure
                // indicator of its own.
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    PreviewStoreHost { store in
        NavigationStack { ExploreScreen(movement: store) }
    }
}
