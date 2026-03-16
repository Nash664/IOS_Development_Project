import SwiftUI
import CoreData

struct DashboardView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @ObservedObject var prefs = UserPreferences.shared
    @State private var selectedTask: TaskSelection?
    @State private var showNewTask = false

    /// Live fetch so the list and counts update when tasks are created or changed.
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \TaskEntity.dueDate, ascending: true)],
        predicate: NSPredicate(format: "statusRaw != %@ AND statusRaw != %@", TaskStatus.completed.rawValue, TaskStatus.archived.rawValue),
        animation: .default
    )
    private var activeTasks: FetchedResults<TaskEntity>

    private var dueSoonHours: Int { prefs.dueSoonThresholdHours }
    private var now: Date { Date() }

    private var overdueCount: Int {
        activeTasks.filter { $0.bucket(now: now, dueSoonHours: dueSoonHours) == .overdue }.count
    }
    private var dueSoonCount: Int {
        activeTasks.filter { $0.bucket(now: now, dueSoonHours: dueSoonHours) == .dueSoon }.count
    }
    private var todayCount: Int {
        activeTasks.filter { $0.bucket(now: now, dueSoonHours: dueSoonHours) == .today }.count
    }
    private var upcomingCount: Int {
        activeTasks.filter { $0.bucket(now: now, dueSoonHours: dueSoonHours) == .upcoming }.count
    }

    private var todayTasks: [TaskEntity] {
        activeTasks.filter { task in
            let b = task.bucket(now: now, dueSoonHours: dueSoonHours)
            return b == .overdue || b == .dueSoon || b == .today
        }
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text(now.formatted(date: .abbreviated, time: .shortened))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 16) {
                    CountBadge(value: overdueCount, label: "Overdue", color: .red)
                    CountBadge(value: dueSoonCount, label: "Due Soon", color: .orange)
                    CountBadge(value: todayCount, label: "Today", color: .blue)
                    CountBadge(value: upcomingCount, label: "Upcoming", color: .green)
                }
                .padding(.vertical, 4)

                Divider()

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(todayTasks, id: \.objectID) { task in
                            TaskRowView(
                                task: task,
                                dueSoonHours: dueSoonHours,
                                onComplete: { complete(task) },
                                onSnooze: { snooze(task) },
                                onTap: { selectedTask = TaskSelection(task: task) }
                            )
                        }
                    }
                }
            }
            .padding()
            .navigationTitle("Todo App")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { showNewTask = true }) {
                        Label("New Task", systemImage: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showNewTask) {
                NewTaskView()
            }
            .sheet(item: $selectedTask) { sel in
                TaskDetailView(task: sel.task)
            }
        }
    }

    private func complete(_ task: TaskEntity) {
        task.status = .completed
        task.completedAt = Date()
        task.updatedAt = Date()
        PersistenceController.shared.save()
    }

    private func snooze(_ task: TaskEntity) {
        task.snoozedUntil = Calendar.current.date(byAdding: .hour, value: 1, to: Date())
        task.updatedAt = Date()
        PersistenceController.shared.save()
    }
}

struct CountBadge: View {
    let value: Int
    let label: String
    let color: Color
    var body: some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.headline)
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct TaskRowView: View {
    let task: TaskEntity
    let dueSoonHours: Int
    let onComplete: () -> Void
    let onSnooze: () -> Void
    let onTap: () -> Void

    private var bucket: TaskBucket? { task.bucket(now: Date(), dueSoonHours: dueSoonHours) }
    private var dueText: String {
        guard let d = task.dueDate else { return "" }
        return d.formatted(date: .omitted, time: .shortened)
    }
    private var badge: String? {
        switch bucket {
        case .overdue: return "OVERDUE"
        case .dueSoon: return "DUE SOON"
        case .today: return "TODAY"
        default: return nil
        }
    }
    private var badgeColor: Color? {
        switch bucket {
        case .overdue: return .red
        case .dueSoon: return .orange
        default: return nil
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .center, spacing: 12) {
                Button(action: onComplete) {
                    Image(systemName: task.status == .completed ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(task.status == .completed ? .green : .primary)
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title ?? "")
                        .font(.body)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 8) {
                        Text(dueText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if let badge = badge, let color = badgeColor {
                            Text(badge)
                                .font(.caption2)
                                .fontWeight(.semibold)
                                .foregroundStyle(color)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Menu {
                    Button("Snooze", action: onSnooze)
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.body)
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 4)
        }
        .buttonStyle(.plain)
    }
}

struct TaskSelection: Identifiable {
    let task: TaskEntity
    var id: UUID { task.id ?? UUID() }
}
