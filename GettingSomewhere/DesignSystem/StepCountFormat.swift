//
//  StepCountFormat.swift
//  GettingSomewhere
//

import Foundation

/// Renders a step count for display.
///
/// A `FormatStyle` rather than a `String`-returning extension on `Int`: it
/// composes with `Text(value, format:)`, it can be stored and passed to a
/// generic chart that knows nothing about steps, and it keeps the word "steps"
/// out of the namespace of every integer in the app.
nonisolated struct StepCountFormatStyle: FormatStyle {
    enum Scale: Codable, Hashable, Sendable {
        /// Grouped and exact, e.g. "8,412".
        case exact
        /// Shortened for an axis, e.g. "8k".
        case abbreviated
    }

    var scale: Scale = .exact

    /// The same style, shortened for axis labels.
    var abbreviated: Self {
        var copy = self
        copy.scale = .abbreviated
        return copy
    }

    func format(_ value: Int) -> String {
        switch scale {
        case .exact: value.formatted(.number.grouping(.automatic))
        case .abbreviated: value >= 1_000 ? "\((value / 1_000).formatted())k" : value.formatted()
        }
    }
}

/// The same rendering for a statistic that happens to be fractional — a mean,
/// say. Rounding belongs here rather than at every call site.
nonisolated struct RoundedStepCountFormatStyle: FormatStyle {
    var base = StepCountFormatStyle()

    var abbreviated: Self {
        Self(base: base.abbreviated)
    }

    func format(_ value: Double) -> String {
        base.format(Int(value.rounded()))
    }
}

nonisolated extension FormatStyle where Self == StepCountFormatStyle {
    /// `8_412.formatted(.stepCount)` → "8,412".
    static var stepCount: Self { Self() }
}

nonisolated extension FormatStyle where Self == RoundedStepCountFormatStyle {
    /// `8_412.4.formatted(.stepCount)` → "8,412".
    static var stepCount: Self { Self() }
}
