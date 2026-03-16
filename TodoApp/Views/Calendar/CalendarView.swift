import SwiftUI
import CoreData

struct CalendarView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedDate = Date()
    @State private var showNewTaskForDate = false
    @State private var taskToMove: TaskEntity?
    @State private var moveTargetDate: Date?

    private let calendar = Calendar.current
    private var weekDates: [Date] {
        let start = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: selectedDate))!
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private var monthTitle: String {
        selectedDate.formatted(.dateTime.month(.wide).year())
    }

    private func tasks(for date: Date) -> [TaskEntity] {
        let req = TaskEntity.fetchRequest()
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start)!
        req.predicate = NSPredicate(format: "dueDate >= %@ AND dueDate < %@ AND statusRaw != %@ AND statusRaw != %@",
            start as NSDate, end as NSDate, TaskStatus.completed.rawValue, TaskStatus.archived.rawValue)
        req.sortDescriptors = [NSSortDescriptor(keyPath: \TaskEntity.dueDate, ascending: true)]
        return (try? viewContext.fetch(req)) ?? []
    }

    private var taskTypes: [TaskTypeEntity] {
        let req = TaskTypeEntity.fetchRequest()
        return (try? viewContext.fetch(req)) ?? []
    }

    private func typeName(for task: TaskEntity) -> String {
        guard let tid = task.taskTypeID else { return "Task" }
        return taskTypes.first(where: { $0.id == tid })?.name ?? "Task"
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text(monthTitle)
                    .font(.title2.bold())
                    .padding(.horizontal)

                HStack(spacing: 0) {
                    ForEach(weekDates, id: \.self) { date in
                        WeekDayColumn(
                            date: date,
                            isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                            tasks: tasks(for: date),
                            typeName: typeName,
                            onTapDate: { selectedDate = date },
                            onTapEmpty: { selectedDate = date; showNewTaskForDate = true },
                            onMoveTask: { task, toDate in
                                task.dueDate = toDate
                                task.updatedAt = Date()
                                PersistenceController.shared.save()
                            }
                        )
                    }
                }
                .padding(.horizontal)

                Text("Tap a date to add task or drag to reschedule")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            }
            .padding(.vertical)
            .navigationTitle("Calendar")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { showNewTaskForDate = true }) {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showNewTaskForDate) {
                NewTaskView()
            }
        }
    }
}

struct WeekDayColumn: View {
    let date: Date
    let isSelected: Bool
    let tasks: [TaskEntity]
    let typeName: (TaskEntity) -> String
    let onTapDate: () -> Void
    let onTapEmpty: () -> Void
    let onMoveTask: (TaskEntity, Date) -> Void

    private let calendar = Calendar.current
    private var dayNumber: String {
        let n = calendar.component(.day, from: date)
        return "\(n)"
    }
    private var dayLabel: String {
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return f.string(from: date)
    }

    var body: some View {
        VStack(spacing: 8) {
            Button(action: onTapDate) {
                VStack(spacing: 2) {
                    Text(dayLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(dayNumber)
                        .font(.headline)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .frame(width: 32, height: 32)
                        .background(isSelected ? Color.blue : Color.clear)
                        .clipShape(Circle())
                }
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                ForEach(tasks.prefix(3), id: \.objectID) { task in
                    Text(typeName(task))
                        .font(.caption2)
                        .lineLimit(1)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.2))
                        .cornerRadius(4)
                }
                if tasks.isEmpty {
                    Color.clear
                        .frame(height: 20)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: onTapEmpty)
                }
            }
            .frame(minWidth: 44, minHeight: 60)
        }
        .frame(maxWidth: .infinity)
    }
}
