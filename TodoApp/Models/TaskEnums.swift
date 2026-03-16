import Foundation

enum TaskStatus: String, CaseIterable, Identifiable {
    case notStarted = "Not Started"
    case inProgress = "In Progress"
    case completed = "Completed"
    case archived = "Archived"
    var id: String { rawValue }
}

enum TaskPriority: String, CaseIterable, Identifiable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    var id: String { rawValue }
}

struct ReminderItem: Codable, Identifiable {
    var id: UUID = UUID()
    var offset: Int // seconds before due (negative = before)
}

struct ChecklistItem: Codable, Identifiable {
    var id: UUID = UUID()
    var title: String
    var isDone: Bool
}

struct AttachmentMetadata: Codable {
    var fileName: String
    var localPath: String?
}

enum AuditAction: String, CaseIterable {
    case statusChange
    case completed
    case snoozed
    case created
    case updated
}
