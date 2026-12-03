//
//  ChartScale.swift
//  GettingSomewhere
//

import Foundation

/// A value axis: where it stops, and where its gridlines fall.
///
/// Pure arithmetic over the plotted values, deliberately independent of the
/// metric and of Swift Charts, so the rules below can be tested rather than
/// inspected by eye. Expressed in `unit`s — thousands of steps today, beats per
/// minute or kilograms later — so the same rules carry to the next metric.
nonisolated struct ChartScale: Equatable, Sendable {
    /// Upper bound of the plot, always a whole number of `unit`s.
    let top: Double
    /// Gridline positions, ascending from zero.
    let gridlineValues: [Double]

    /// - Parameters:
    ///   - maximumValue: The largest value to be plotted.
    ///   - unit: The granularity the ceiling and gridlines round to.
    ///   - headroom: Clearance above the tallest mark, as a fraction.
    ///   - maximumIntervals: Most gaps between gridlines; fewer, larger steps
    ///     are preferred to a crowded axis.
    init(
        maximumValue: Double,
        unit: Double,
        headroom: Double = 0.05,
        maximumIntervals: Int = 4
    ) {
        let unit = max(unit, .leastNormalMagnitude)
        let clearance = max(0, maximumValue) * (1 + headroom)
        let top = max(unit, (clearance / unit).rounded(.up) * unit)

        // Halving a data-driven ceiling produces arbitrary labels (0 / 7k / 14k).
        // Choosing the step independently keeps them readable, and letting the
        // lines stop below the ceiling avoids a band of dead space at the top.
        let candidates = [1.0, 2, 5, 10].map { $0 * unit }
        let step = candidates.first { top / $0 <= Double(maximumIntervals) } ?? candidates[candidates.count - 1]

        self.top = top
        gridlineValues = Array(stride(from: 0, through: top, by: step))
    }
}
