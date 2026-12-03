//
//  ChartPalette.swift
//  GettingSomewhere
//

import SwiftUI
import UIKit

extension Color {
    /// The charts' single accent, reserved for the trailing mean: deep pine on
    /// white, pale sage on black. Nothing else in a chart is coloured, so the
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
