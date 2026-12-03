//
//  SettingsScreen.swift
//  GettingSomewhere
//

import SwiftUI

/// What the data is and where it stays. No preferences yet, because there is
/// nothing to prefer.
struct SettingsScreen: View {
    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
    }

    var body: some View {
        Form {
            Section("Data source") {
                LabeledContent("Current", value: "Generated sample history")
                LabeledContent("Apple Health", value: "Not connected")
                Text("Readings come from a reproducible two-year sample series while HealthKit integration is in progress.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("Privacy") {
                Text("Health data stays on this device. There are no accounts, no servers, and nothing is collected about how you use the app.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("About") {
                LabeledContent("Version", value: version)
            }
        }
        .navigationTitle("Settings")
    }
}

#Preview {
    NavigationStack { SettingsScreen() }
}
