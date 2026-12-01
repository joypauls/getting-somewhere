//
//  GettingSomewhereApp.swift
//  GettingSomewhere
//
//  Created by Joy Paulsen on 11/30/26.
//

import SwiftUI

@main
struct GettingSomewhereApp: App {
    var body: some Scene {
        WindowGroup {
            MovementScreen(store: MovementStore(source: SyntheticStepDataSource()))
        }
    }
}
