//
//  MovementSummaryCard.swift
//  GettingSomewhere
//

import SwiftUI

/// Movement as it appears on the Overview: the current figure and nothing else,
/// because the Overview's job is to say which metrics exist and roughly where
/// they stand, not to carry the analysis.
struct MovementSummaryCard: View {
    let store: MovementStore

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            MovementHeadline(
                summary: store.summary,
                period: store.loadedPeriod,
                prominence: .compact
            )
            Spacer(minLength: 12)
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .cardSurface()
        .contentShape(.rect)
    }
}

#Preview {
    PreviewStoreHost { store in
        MovementSummaryCard(store: store)
            .padding()
            .background(Color(.systemGroupedBackground))
    }
}
