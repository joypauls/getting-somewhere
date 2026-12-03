//
//  RootView.swift
//  GettingSomewhere
//

import SwiftUI

/// The app's three standing questions: where do I stand, what else can I look
/// at, and where is this data coming from.
///
/// Each tab owns its own `NavigationStack`. A single stack wrapped around the
/// `TabView` would give every tab one shared history and hide the tab bar on
/// push; per-tab stacks are what the platform expects and what keeps each tab's
/// position independent.
struct RootView: View {
    /// Feature stores live here rather than in the screens, so a tab switch —
    /// which tears down and rebuilds a tab's view tree — does not discard the
    /// loaded data or reset the chosen period.
    @State private var movement: MovementStore

    init(dependencies: AppDependencies) {
        _movement = State(wrappedValue: MovementStore(source: dependencies.stepSource))
    }

    var body: some View {
        TabView {
            Tab("Overview", systemImage: "chart.line.uptrend.xyaxis") {
                NavigationStack {
                    OverviewScreen(movement: movement)
                }
            }
            Tab("Explore", systemImage: "square.grid.2x2") {
                NavigationStack {
                    ExploreScreen(movement: movement)
                }
            }
            Tab("Settings", systemImage: "gearshape") {
                NavigationStack {
                    SettingsScreen()
                }
            }
        }
    }
}

#Preview {
    RootView(dependencies: AppDependencies(stepSource: PreviewStepDataSource()))
}
