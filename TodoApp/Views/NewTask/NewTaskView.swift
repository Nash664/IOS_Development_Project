import SwiftUI
import CoreData

struct NewTaskView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var prefs = UserPreferences.shared

    @State private var title = ""
    @State private var notes = ""
    @State private var dueDate = Date()
    @State private var hasDueDate = true
    @State private var priority: TaskPriority = .medium
    @State private var selectedTypeID: UUID?
    @State private var tagsText = ""
    @State private var reminder1hr = true
    @State private var reminder1day = false
    @State private var showNewTypeSheet = false

    private var taskTypes: [TaskTypeEntity] {
        let req = TaskTypeEntity.fetchRequest()
        req.sortDescriptors = [NSSortDescriptor(keyPath: \TaskTypeEntity.name, ascending: true)]
        return (try? viewContext.fetch(req)) ?? []
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("Title", text: $title)
                }
                Section("Type") {
                    Picker("Type", selection: $selectedTypeID) {
                        Text("None").tag(nil as UUID?)
                        ForEach(taskTypes, id: \.objectID) { type in
                            Text(type.name ?? "").tag(type.id as UUID?)
                        }
                    }
                    Button("Create New Type") { showNewTypeSheet = true }
                }
                Section("Due & Priority") {
                    Toggle("Has due date", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("Due", selection: $dueDate)
                    }
                    Picker("Priority", selection: $priority) {
                        ForEach(TaskPriority.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                }
                Section("Reminders") {
                    Toggle("1 hour before", isOn: $reminder1hr)
                    Toggle("1 day before", isOn: $reminder1day)
                }
                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(2...6)
                }
                Section("Tags (comma-separated)") {
                    TextField("Tags", text: $tagsText)
                }
            }
            .onAppear {
                priority = prefs.defaultPriority
            }
            .navigationTitle("New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createTask()
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .sheet(isPresented: $showNewTypeSheet) {
                NewTaskTypeView { newType in
                    selectedTypeID = newType?.id
                }
            }
        }
    }

    private func createTask() {
        let task = TaskEntity(context: viewContext)
        task.id = UUID()
        task.title = title.trimmingCharacters(in: .whitespaces)
        task.taskDescription = notes.isEmpty ? nil : notes
        task.dueDate = hasDueDate ? dueDate : nil
        task.priority = priority
        task.status = .notStarted
        task.createdAt = Date()
        task.updatedAt = Date()
        task.tags = tagsText.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        var rems: [ReminderItem] = []
        if reminder1hr { rems.append(ReminderItem(offset: -3600)) }
        if reminder1day { rems.append(ReminderItem(offset: -86400)) }
        task.reminders = rems
        task.taskTypeID = selectedTypeID
        PersistenceController.shared.save()
    }
}

struct NewTaskTypeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    var onDone: (TaskTypeEntity?) -> Void

    @State private var name = ""
    @State private var colorHex = "007AFF"
    @State private var defaultPriority: TaskPriority = .medium
    @State private var defaultSLAHours: Int = 24

    var body: some View {
        NavigationStack {
            Form {
                Section("Type Name") {
                    TextField("Name", text: $name)
                }
                Section("Color") {
                    TextField("Hex (e.g. 007AFF)", text: $colorHex)
                }
                Section("Defaults") {
                    Picker("Default Priority", selection: $defaultPriority) {
                        ForEach(TaskPriority.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    Stepper("Default SLA: \(defaultSLAHours) hours", value: $defaultSLAHours, in: 1...168)
                }
            }
            .navigationTitle("New Task Type")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onDone(nil)
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let type = TaskTypeEntity(context: viewContext)
                        type.id = UUID()
                        type.name = name.trimmingCharacters(in: .whitespaces)
                        type.colorHex = colorHex.isEmpty ? "007AFF" : colorHex
                        type.defaultPriorityRaw = defaultPriority.rawValue
                        type.defaultSLAHours = Int32(defaultSLAHours)
                        type.createdAt = Date()
                        PersistenceController.shared.save()
                        onDone(type)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
