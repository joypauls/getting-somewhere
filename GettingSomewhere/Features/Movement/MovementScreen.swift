//
//  MovementScreen.swift
//  GettingSomewhere
//

import SwiftUI

/// Answers one question: how is typical daily movement changing over time?
///
/// The store is a plain `let`, not `@State`. `@Observable` tracks the
/// properties this body reads, so updates arrive either way; `@State` on a
/// reference type would additionally claim ownership of its lifetime, and the
/// store outlives this screen — it is shared with the Overview and survives
/// moving between tabs.
struct MovementScreen: View {
    let store: MovementStore
    /// Raw x position from the chart, before it is snapped to a day.
    @State private var selection: Date?

    private var selectedDay: Date? {
        selection.map(store.day(containing:))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PeriodSelector(selection: Bindable(store).period)
                overviewCard
                DistributionCard(summary: store.summary)
                footnote
            }
            .screenInsets()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Movement")
        .task(id: store.period) { await store.load() }
        .onChange(of: store.period) { selection = nil }
    }

    /// The period's figure and its chart belong together: both describe the
    /// same window, so they share one surface.
    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            MovementHeadline(summary: store.summary, period: store.loadedPeriod)
            chartSection
        }
        .cardSurface()
    }

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            MovementReadout(
                selectedDay: selectedDay,
                steps: selectedDay.flatMap(store.steps(on:)),
                trailingMean: selectedDay.flatMap(store.trailingMean(on:))
            )
            MovementChart(store: store, selection: $selection, selectedDay: selectedDay)
                .frame(height: 280)
                // Room for the last date label, which is centred on the final
                // day and would otherwise run into the edge of the card.
                .padding(.trailing, 6)
                .accessibilityLabel("Daily step counts with a 30-day trailing average")
        }
    }

    private var footnote: some View {
        Text("Days with no recorded data appear as gaps, never as zeros.")
            .font(.footnote)
            .foregroundStyle(.tertiary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview("Typical history") {
    PreviewStoreHost { store in
        NavigationStack { MovementScreen(store: store) }
    }
}

#Preview("Sparse record") {
    PreviewStoreHost(.sparse) { store in
        NavigationStack { MovementScreen(store: store) }
    }
}

#Preview("No observations") {
    PreviewStoreHost(.empty) { store in
        NavigationStack { MovementScreen(store: store) }
    }
}
