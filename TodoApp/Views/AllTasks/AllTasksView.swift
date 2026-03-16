import SwiftUI
import CoreData

struct AllTasksView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var prefs = UserPreferences.shared
    @State private var searchText = ""
    @State private var filterStatus: TaskStatus?
    @State private var filterPriority: TaskPriority?
    @State private var filterTypeID: UUID?
    @State private var selectedTask: TaskSelection?
    @State private var selectedIDs: Set<UUID> = []
    @State private var showBulkActions = false
    @State private var groupBy: GroupOption = .none

    enum GroupOption: String, CaseIterable {
        case none = "None"
        case type = "Type"
        case status = "Status"
        case priority = "Priority"
    }

    private var taskTypes: [TaskTypeEntity] {
        let req = TaskTypeEntity.fetchRequest()
        req.sortDescriptors = [NSSortDescriptor(keyPath: \TaskTypeEntity.name, ascending: true)]
        return (try? viewContext.fetch(req)) ?? []
    }

    private var allTasks: [TaskEntity] {
        let req = TaskEntity.fetchRequest()
        var preds: [NSPredicate] = []
        if let s = filterStatus {
            preds.append(NSPredicate(format: "statusRaw == %@", s.rawValue))
        }
        if let p = filterPriority {
            preds.append(NSPredicate(format: "priorityRaw == %@", p.rawValue))
        }
        if let tid = filterTypeID {
            preds.append(NSPredicate(format: "taskTypeID == %@", tid as CVarArg))
        }
        if !searchText.isEmpty {
            preds.append(NSPredicate(format: "title CONTAINS[cd] %@", searchText))
        }
        if !preds.isEmpty { req.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: preds) }
        req.sortDescriptors = prefs.sortByDueDate
            ? [NSSortDescriptor(keyPath: \TaskEntity.dueDate, ascending: true)]
            : [NSSortDescriptor(keyPath: \TaskEntity.updatedAt, ascending: false)]
        return (try? viewContext.fetch(req)) ?? []
    }

    private var groupedSections: [(String, [TaskEntity])] {
        switch groupBy {
        case .none:
            return [("All", allTasks)]
        case .type:
            let dict = Dictionary(grouping: allTasks) { t -> String in
                guard let tid = t.taskTypeID else { return "None" }
                return taskTypes.first(where: { $0.id == tid })?.name ?? "Unknown"
            }
            return dict.sorted(by: { $0.key < $1.key }).map { ($0.key, $0.value) }
        case .status:
            let dict = Dictionary(grouping: allTasks) { $0.status.rawValue }
            return dict.sorted(by: { $0.key < $1.key }).map { ($0.key, $0.value) }
        case .priority:
            let dict = Dictionary(grouping: allTasks) { $0.priority.rawValue }
            return dict.sorted(by: { $0.key < $1.key }).map { ($0.key, $0.value) }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                List {
                    ForEach(Array(groupedSections.enumerated()), id: \.offset) { _, section in
                        Section(section.0) {
                            ForEach(section.1, id: \.objectID) { task in
                                AllTaskRow(
                                    task: task,
                                    typeName: typeName(for: task),
                                    isSelected: selectedIDs.contains(task.id ?? UUID()),
                                    onTap: { selectedTask = TaskSelection(task: task) },
                                    onToggleSelect: {
                                        guard let id = task.id else { return }
                                        if selectedIDs.contains(id) { selectedIDs.remove(id) }
                                        else { selectedIDs.insert(id) }
                                    }
                                )
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .searchable(text: $searchText, prompt: "Search tasks")

                HStack {
                    Picker("Group by", selection: $groupBy) {
                        ForEach(GroupOption.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    Spacer()
                    Menu("Filters") {
                        ForEach(TaskStatus.allCases, id: \.self) { s in
                            Button(s.rawValue) { filterStatus = s }
                        }
                        Button("Clear status") { filterStatus = nil }
                        Divider()
                        ForEach(TaskPriority.allCases, id: \.self) { p in
                            Button(p.rawValue) { filterPriority = p }
                        }
                        Button("Clear priority") { filterPriority = nil }
                        Divider()
                        ForEach(taskTypes, id: \.objectID) { t in
                            Button(t.name ?? "") { filterTypeID = t.id }
                        }
                        Button("Clear type") { filterTypeID = nil }
                    }
                    if !selectedIDs.isEmpty {
                        Button("Bulk") { showBulkActions = true }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
            .navigationTitle("All Tasks")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("Select") { /* multi-select mode */ }
                        Button("Clear selection") { selectedIDs.removeAll() }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(item: $selectedTask) { sel in
                TaskDetailView(task: sel.task)
            }
            .confirmationDialog("Bulk Actions", isPresented: $showBulkActions) {
                Button("Complete") { bulkComplete() }
                Button("Archive") { bulkArchive() }
                Button("Delete", role: .destructive) { bulkDelete() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("\(selectedIDs.count) selected")
            }
        }
    }

    private func typeName(for task: TaskEntity) -> String {
        guard let tid = task.taskTypeID else { return "—" }
        return taskTypes.first(where: { $0.id == tid })?.name ?? "—"
    }

    private func bulkComplete() {
        for task in allTasks where task.id != nil && selectedIDs.contains(task.id!) {
            task.status = .completed
            task.completedAt = Date()
            task.updatedAt = Date()
        }
        selectedIDs.removeAll()
        PersistenceController.shared.save()
        showBulkActions = false
    }

    private func bulkArchive() {
        for task in allTasks where task.id != nil && selectedIDs.contains(task.id!) {
            task.status = .archived
            task.updatedAt = Date()
        }
        selectedIDs.removeAll()
        PersistenceController.shared.save()
        showBulkActions = false
    }

    private func bulkDelete() {
        for task in allTasks where task.id != nil && selectedIDs.contains(task.id!) {
            viewContext.delete(task)
        }
        selectedIDs.removeAll()
        PersistenceController.shared.save()
        showBulkActions = false
    }
}

struct AllTaskRow: View {
    let task: TaskEntity
    let typeName: String
    let isSelected: Bool
    let onTap: () -> Void
    let onToggleSelect: () -> Void

    private var dueText: String {
        guard let d = task.dueDate else { return "No date" }
        return d.formatted(date: .abbreviated, time: .omitted)
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? .blue : .secondary)
                    .onTapGesture(perform: onToggleSelect)
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title ?? "")
                        .font(.body)
                        .foregroundStyle(.primary)
                    HStack(spacing: 6) {
                        Text(typeName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Due: \(dueText)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}
