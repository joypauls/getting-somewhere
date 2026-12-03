//
//  AppDependencies.swift
//  GettingSomewhere
//

import Foundation

/// Everything the app needs from the outside world, resolved once at launch.
///
/// A plain value type rather than a container or a set of singletons: the whole
/// point is that the composition happens in one visible place, `@main`, and
/// that tests and previews can substitute a source by writing one initialiser
/// argument. If this ever grows past a handful of properties, that is a signal
/// about the app, not an argument for a framework.
nonisolated struct AppDependencies: Sendable {
    var stepSource: any StepDataSource

    /// The shipping configuration. HealthKit is not wired up yet, so the
    /// generated history stands in for it.
    static let live = AppDependencies(stepSource: SyntheticStepDataSource())
}
