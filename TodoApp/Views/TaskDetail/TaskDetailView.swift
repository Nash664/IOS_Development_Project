import SwiftUI
import CoreData

struct TaskDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var task: TaskEntity
    @State private var isEditing = false
    @State private var showStatusPicker = false
    @State private var showReminderSheet = false

    private var dueText: String {
        guard let d = task.dueDate else { return "No due date" }
        return d.formatted(date: .abbreviated, time: .shortened)
    }
    private var reminderText: String {
        if task.reminders.isEmpty { return "None" }
        return task.reminders.map { r in
            let h = abs(r.offset) / 3600
            return r.offset < 0 ? "\(h) hr before" : "\(h) hr after"
        }.joined(separator: ", ")
    }
    private var typeName: String {
        guard let tid = task.taskTypeID else { return "—" }
        let req = TaskTypeEntity.fetchRequest()
        req.predicate = NSPredicate(format: "id == %@", tid as CVarArg)
        req.fetchLimit = 1
        return (try? task.managedObjectContext?.fetch(req).first?.name) ?? "—"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Task") {
                    Text(task.title ?? "")
                        .font(.headline)
                }
                Section("Status & Priority") {
                    HStack {
                        Text("Status")
                        Spacer()
                        Text(task.status.rawValue)
                            .foregroundStyle(.secondary)
                        Button("Change") { showStatusPicker = true }
                    }
                    HStack {
                        Text("Priority")
                        Spacer()
                        Text(task.priority.rawValue)
                            .foregroundStyle(.secondary)
                    }
                }
                Section("Schedule") {
                    LabeledContent("Due", value: dueText)
                    LabeledContent("Reminder", value: reminderText)
                    if let r = task.recurrenceRule, !r.isEmpty {
                        LabeledContent("Recurrence", value: r)
                    }
                }
                Section("Classification") {
                    LabeledContent("Type", value: typeName)
                    if !task.tags.isEmpty {
                        LabeledContent("Tags", value: task.tags.joined(separator: ", "))
                    }
                }
                if let notes = task.taskDescription, !notes.isEmpty {
                    Section("Notes") {
                        Text(notes)
                            .font(.body)
                    }
                }
                Section("Checklist") {
                    ForEach(task.checklist) { item in
                        HStack {
                            Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(item.isDone ? .green : .secondary)
                            Text(item.title)
                                .strikethrough(item.isDone)
                        }
                    }
                }
                if !task.attachmentsMetadata.isEmpty {
                    Section("Attachments") {
                        ForEach(task.attachmentsMetadata, id: \.fileName) { m in
                            Label(m.fileName, systemImage: "paperclip")
                        }
                    }
                }
            }
            .navigationTitle("Task Detail")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit") { isEditing = true }
                }
            }
            .sheet(isPresented: $isEditing) {
                EditTaskView(task: task) { dismiss() }
            }
            .confirmationDialog("Change Status", isPresented: $showStatusPicker) {
                ForEach(TaskStatus.allCases, id: \.self) { s in
                    Button(s.rawValue) {
                        task.status = s
                        task.updatedAt = Date()
                        if s == .completed { task.completedAt = Date() }
                        PersistenceController.shared.save()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Select new status")
            }
        }
    }
}

struct EditTaskView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var task: TaskEntity
    var onSave: () -> Void

    @State private var title: String = ""
    @State private var notes: String = ""
    @State private var dueDate: Date = Date()
    @State private var hasDueDate: Bool = true
    @State private var priority: TaskPriority = .medium
    @State private var status: TaskStatus = .notStarted
    @State private var tagsText: String = ""
    @State private var checklistItems: [ChecklistItem] = []
    @State private var reminders: [ReminderItem] = []

    var body: some View {
        NavigationStack {
            Form {
                Section("Title") {
                    TextField("Title", text: $title)
                }
                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...8)
                }
                Section("Status & Priority") {
                    Picker("Status", selection: $status) {
                        ForEach(TaskStatus.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    Picker("Priority", selection: $priority) {
                        ForEach(TaskPriority.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                }
                Section("Due") {
                    Toggle("Has due date", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("Due", selection: $dueDate)
                    }
                }
                Section("Tags (comma-separated)") {
                    TextField("Tags", text: $tagsText)
                }
                Section("Checklist") {
                    ForEach(Array(checklistItems.enumerated()), id: \.element.id) { index, item in
                        HStack {
                            Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(item.isDone ? .green : .secondary)
                                .onTapGesture {
                                    var copy = checklistItems
                                    copy[index].isDone.toggle()
                                    checklistItems = copy
                                }
                            TextField("Item", text: Binding(
                                get: { checklistItems[index].title },
                                set: { newVal in
                                    var copy = checklistItems
                                    copy[index].title = newVal
                                    checklistItems = copy
                                }
                            ))
                        }
                    }
                    .onDelete { indexSet in
                        checklistItems.remove(atOffsets: indexSet)
                    }
                    Button("Add item") {
                        checklistItems.append(ChecklistItem(title: "", isDone: false))
                    }
                }
            }
            .navigationTitle("Edit Task")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                title = task.title ?? ""
                notes = task.taskDescription ?? ""
                dueDate = task.dueDate ?? Date()
                hasDueDate = task.dueDate != nil
                priority = task.priority
                status = task.status
                tagsText = task.tags.joined(separator: ", ")
                checklistItems = task.checklist
                reminders = task.reminders
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        task.title = title
                        task.taskDescription = notes.isEmpty ? nil : notes
                        task.dueDate = hasDueDate ? dueDate : nil
                        task.priority = priority
                        task.status = status
                        task.tags = tagsText.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                        task.checklist = checklistItems.filter { !$0.title.isEmpty }
                        task.reminders = reminders
                        task.updatedAt = Date()
                        PersistenceController.shared.save()
                        dismiss()
                        onSave()
                    }
                }
            }
        }
    }
}

extension ChecklistItem {
    var binding: Binding<ChecklistItem> { .constant(self) }
}
