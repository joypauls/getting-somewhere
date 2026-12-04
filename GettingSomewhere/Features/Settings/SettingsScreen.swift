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
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CardSection(title: "Data source") {
                    LabeledContent("Current", value: "Generated sample history")
                    Divider()
                    LabeledContent("Apple Health", value: "Not connected")
                    Text("Readings come from a reproducible two-year sample series while HealthKit integration is in progress.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                CardSection(title: "Privacy") {
                    Text("Health data stays on this device. There are no accounts, no servers, and nothing is collected about how you use the app.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                CardSection(title: "About") {
                    LabeledContent("Version", value: version)
                }
            }
            .screenInsets()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Settings")
    }
}

#Preview {
    NavigationStack { SettingsScreen() }
}
