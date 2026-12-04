//
//  Metric.swift
//  GettingSomewhere
//

import SwiftUI

/// The metrics the app knows about, measured or not.
///
/// Navigation is value-based: a `Hashable` case is pushed, and each stack
/// resolves it through `navigationDestination(for:)`. Destinations as data
/// rather than as inline closures is what later makes deep links and state
/// restoration possible without rewriting the navigation.
nonisolated enum Metric: String, CaseIterable, Identifiable, Sendable {
    case movement
    case restingHeartRate
    case cardiovascularFitness
    case walkingSpeed
    case bodyWeight

    var id: Self { self }

    var title: String {
        switch self {
        case .movement: "Movement"
        case .restingHeartRate: "Resting heart rate"
        case .cardiovascularFitness: "Cardiovascular fitness"
        case .walkingSpeed: "Walking speed"
        case .bodyWeight: "Weight"
        }
    }

    /// What the metric offers, where there is something to offer. Unmeasured
    /// metrics say nothing rather than repeating the section that holds them.
    var subtitle: String? {
        switch self {
//        case .movement: "Daily steps, baselines, and trend"
        default: nil
        }
    }

    var systemImage: String {
        switch self {
        case .movement: "figure.walk"
        case .restingHeartRate: "heart"
        case .cardiovascularFitness: "lungs"
        case .walkingSpeed: "speedometer"
        case .bodyWeight: "scalemass"
        }
    }

    /// Whether the app can show anything for this metric yet.
    var isAvailable: Bool { self == .movement }
}

/// Resolves a pushed `Metric` to its screen.
///
/// Shared by every stack that can reach a metric, so Overview and Explore
/// cannot drift into showing different detail screens for the same thing.
struct MetricDestination: View {
    let metric: Metric
    let movement: MovementStore

    var body: some View {
        switch metric {
        case .movement:
            MovementScreen(store: movement)
        default:
            // Unreachable: unavailable metrics are not presented as links.
            ContentUnavailableView(metric.title, systemImage: metric.systemImage)
        }
    }
}
