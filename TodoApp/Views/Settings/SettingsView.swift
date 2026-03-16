import SwiftUI

struct SettingsView: View {
    @ObservedObject var prefs = UserPreferences.shared

    var body: some View {
        NavigationStack {
            Form {
                Section("Due Soon") {
                    Stepper("Due soon threshold: \(prefs.dueSoonThresholdHours) hours", value: $prefs.dueSoonThresholdHours, in: 1...168)
                }
                Section("Defaults") {
                    Picker("Default priority for new tasks", selection: $prefs.defaultPriority) {
                        ForEach(TaskPriority.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                }
                Section("Notifications") {
                    Toggle("Enable notifications", isOn: $prefs.notificationsEnabled)
                }
                Section("Display") {
                    Toggle("Sort by due date", isOn: $prefs.sortByDueDate)
                    Toggle("Group by type (in All Tasks)", isOn: $prefs.groupByType)
                }
                Section("Data") {
                    Text("Storage: Local (Core Data + SQLite)")
                        .foregroundStyle(.secondary)
                    Text("CloudKit sync can be added later.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
        }
    }
}
