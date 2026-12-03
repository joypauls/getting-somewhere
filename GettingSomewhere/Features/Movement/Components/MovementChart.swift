//
//  MovementChart.swift
//  GettingSomewhere
//

import Charts
import SwiftUI

/// Dresses the shared `DailyTrendChart` in step-count specifics: how wide a day
/// should be at this zoom level, and how a step count is written down.
struct MovementChart: View {
    let store: MovementStore
    @Binding var selection: Date?
    let selectedDay: Date?

    var body: some View {
        DailyTrendChart(
            bars: store.dailyValues,
            trendSegments: store.trailingMeanSegments,
            xDomain: store.plotXDomain,
            scale: store.valueScale,
            barWidth: barWidth,
            xAxisFormat: store.loadedPeriod.axisLabelFormat,
            axisValueLabel: { $0.formatted(.stepCount.abbreviated) },
            accessibilityValueLabel: { "\($0.formatted(.stepCount)) steps" },
            valueName: "Steps",
            trendName: "30-day average",
            selection: $selection,
            selectedDay: selectedDay
        )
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
}

#Preview {
    @Previewable @State var selection: Date?
    PreviewStoreHost { store in
        MovementChart(store: store, selection: $selection, selectedDay: nil)
            .frame(height: 280)
            .cardSurface()
            .padding()
            .background(Color(.systemGroupedBackground))
    }
}
