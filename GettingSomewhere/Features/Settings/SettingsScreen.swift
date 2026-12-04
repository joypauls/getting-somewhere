//
//  SettingsScreen.swift
//  GettingSomewhere
//

import SwiftUI

/// What the data is and where it stays.
///
/// The one screen built from `Form` rather than from the app's own cards.
/// Controls belong in a form: it is where toggles, pickers, and keyboard
/// avoidance behave correctly without being rebuilt, where row metrics adapt to
/// Dynamic Type and to iPad width, and where the next system restyle arrives
/// for free. Readers also expect settings to look like settings.
struct SettingsScreen: View {
    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
    }

    var body: some View {
        Form {
            Section {
                LabeledContent("Current", value: "Generated sample history")
                LabeledContent("Apple Health", value: "Not connected")
            } header: {
                Text("Data source")
            } footer: {
                Text("Readings come from a reproducible two-year sample series while HealthKit integration is in progress.")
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
