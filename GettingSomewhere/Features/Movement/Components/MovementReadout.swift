//
//  MovementReadout.swift
//  GettingSomewhere
//

import SwiftUI

/// Legend when nothing is selected, inspected day when something is.
///
/// Both states are a single line occupying the same slot, so the chart never
/// shifts underfoot and no empty row is reserved above the legend.
struct MovementReadout: View {
    let selectedDay: Date?
    /// Steps recorded on the selected day, or `nil` if it was never measured.
    let steps: Int?
    let trailingMean: Double?

    var body: some View {
        HStack(spacing: 6) {
            if let selectedDay {
                inspected(selectedDay)
            } else {
                // No uppercase label here: it would only repeat the legend.
                ChartLegendItem(.bar, label: "Daily steps")
                ChartLegendItem(.trend, label: "30-day average")
                    .padding(.leading, 8)
            }
        }
        .frame(minHeight: 22, alignment: .bottomLeading)
        .animation(.none, value: selectedDay)
    }

    @ViewBuilder
    private func inspected(_ day: Date) -> some View {
        Text(day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
            .font(.subheadline.weight(.medium))
        separator
        if let steps {
            Text("\(steps.formatted(.stepCount)) steps")
                .font(.subheadline.monospacedDigit())
        } else {
            Text("No data recorded")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        if let trailingMean {
            separator
            Text("\(trailingMean.formatted(.stepCount)) average")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(Color.trailingMean)
        }
    }

    private var separator: some View {
        Text("·").foregroundStyle(.tertiary)
    }
}

#Preview("Legend") {
    MovementReadout(selectedDay: nil, steps: nil, trailingMean: nil)
        .padding()
}

#Preview("Day selected") {
    MovementReadout(selectedDay: .now, steps: 8_412, trailingMean: 6_204.7)
        .padding()
}

#Preview("Unrecorded day selected") {
    MovementReadout(selectedDay: .now, steps: nil, trailingMean: 6_204.7)
        .padding()
}
