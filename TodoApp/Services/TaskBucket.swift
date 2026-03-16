import Foundation

enum TaskBucket: String {
    case overdue
    case dueSoon
    case today
    case upcoming
}

extension TaskEntity {
    func bucket(now: Date = Date(), dueSoonHours: Int = 24) -> TaskBucket? {
        guard status != .completed, status != .archived, let due = dueDate else { return nil }
        let cal = Calendar.current
        let startOfToday = cal.startOfDay(for: now)
        let endOfToday = cal.date(byAdding: .day, value: 1, to: startOfToday)!
        if due < now { return .overdue }
        if due < now.addingTimeInterval(TimeInterval(dueSoonHours * 3600)) { return .dueSoon }
        if due >= startOfToday && due < endOfToday { return .today }
        if due >= endOfToday { return .upcoming }
        return nil
    }
}
