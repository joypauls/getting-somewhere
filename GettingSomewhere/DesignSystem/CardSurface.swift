//
//  CardSurface.swift
//  GettingSomewhere
//

import SwiftUI

extension View {
    /// Groups a block onto a raised surface above the grouped background.
    func cardSurface() -> some View {
        padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 12))
    }

    /// The inset shared by every screen: 16pt matches the leading inset of the
    /// navigation bar's large title, so a screen and its title share one left edge.
    func screenInsets() -> some View {
        padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
    }
}

/// Quiet label naming the figure beneath it.
struct SectionLabel: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.secondary)
    }
}

/// A card with a quiet heading, for screens built from grouped rows rather
/// than from figures.
///
/// `List` and `Form` would be the obvious containers, but they impose their own
/// insets and corner radius, and the app's cards are its own. This keeps every
/// surface in the app identical.
struct CardSection<Content: View>: View {
    var title: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title { SectionLabel(title) }
            content
        }
        .cardSurface()
    }
}

/// A labelled figure with an optional qualifier beneath it.
///
/// Columns rather than rows: two numbers side by side read as analysis, where
/// stacked label-and-value rows read as settings.
struct StatColumn: View {
    let label: String
    let value: String
    var detail: String?

    var body: some View {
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
}

#Preview("Stat columns") {
    HStack(alignment: .top, spacing: 16) {
        StatColumn(label: "Median day", value: "4,218", detail: "steps")
        StatColumn(label: "Highest day", value: "17,902", detail: "Sat 4 Apr")
    }
    .cardSurface()
    .padding()
    .background(Color(.systemGroupedBackground))
}
