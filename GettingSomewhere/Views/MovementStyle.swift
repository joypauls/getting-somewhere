//
//  MovementStyle.swift
//  GettingSomewhere
//

import SwiftUI
import UIKit

extension Color {
    /// The screen's single accent, reserved for the trailing mean: deep pine on
    /// white, pale sage on black. Nothing else in the chart is coloured, so the
    /// line reads as the one thing worth following.
    static let trailingMean = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.64, green: 0.82, blue: 0.75, alpha: 1)
            : UIColor(red: 0.07, green: 0.32, blue: 0.28, alpha: 1)
    })

    /// Individual days sit well behind the trend line in both appearances. In
    /// quantity these bars form a mass, so they are kept lighter than a single
    /// bar would need to be.
    static let dailyStep = Color.primary.opacity(0.16)
    static let dailyStepHighlighted = Color.primary.opacity(0.55)
    /// A 3pt legend swatch needs more presence than a 2pt bar to register at all.
    static let dailyStepSwatch = Color.primary.opacity(0.3)

    /// Gridlines, deliberately neutral: `.quaternary` renders cool blue-grey and
    /// is the one thing on the screen that falls outside the palette.
    static let chartGridline = Color.primary.opacity(0.08)
    /// The zero line carries slightly more weight than the gridlines above it.
    static let chartBaseline = Color.primary.opacity(0.18)
}

extension View {
    /// Groups a block onto a raised surface above the grouped background.
    func cardSurface() -> some View {
        padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 12))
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

extension Int {
    /// Grouped step count, e.g. "8,412".
    var stepsFormatted: String {
        formatted(.number.grouping(.automatic))
    }

    /// Axis-scale abbreviation, e.g. "8k".
    var stepsAbbreviated: String {
        self >= 1_000 ? "\((self / 1_000).formatted())k" : formatted()
    }
}
