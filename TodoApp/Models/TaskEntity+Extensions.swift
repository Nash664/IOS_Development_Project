import Foundation
import CoreData

@objc(TaskEntity)
public class TaskEntity: NSManagedObject {}

extension TaskEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<TaskEntity> {
        NSFetchRequest<TaskEntity>(entityName: "TaskEntity")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var title: String?
    @NSManaged public var taskDescription: String?
    @NSManaged public var statusRaw: String?
    @NSManaged public var priorityRaw: String?
    @NSManaged public var dueDate: Date?
    @NSManaged public var createdAt: Date?
    @NSManaged public var updatedAt: Date?
    @NSManaged public var tagsData: Data?
    @NSManaged public var remindersData: Data?
    @NSManaged public var recurrenceRule: String?
    @NSManaged public var checklistData: Data?
    @NSManaged public var attachmentsMetadataData: Data?
    @NSManaged public var completedAt: Date?
    @NSManaged public var snoozedUntil: Date?
    @NSManaged public var taskTypeID: UUID?
}

extension TaskEntity {
    var status: TaskStatus {
        get { TaskStatus(rawValue: statusRaw ?? "") ?? .notStarted }
        set { statusRaw = newValue.rawValue }
    }
    var priority: TaskPriority {
        get { TaskPriority(rawValue: priorityRaw ?? "") ?? .medium }
        set { priorityRaw = newValue.rawValue }
    }
    var tags: [String] {
        get {
            guard let d = tagsData, let a = try? JSONDecoder().decode([String].self, from: d) else { return [] }
            return a
        }
        set { tagsData = try? JSONEncoder().encode(newValue) }
    }
    var reminders: [ReminderItem] {
        get {
            guard let d = remindersData, let a = try? JSONDecoder().decode([ReminderItem].self, from: d) else { return [] }
            return a
        }
        set { remindersData = try? JSONEncoder().encode(newValue) }
    }
    var checklist: [ChecklistItem] {
        get {
            guard let d = checklistData, let a = try? JSONDecoder().decode([ChecklistItem].self, from: d) else { return [] }
            return a
        }
        set { checklistData = try? JSONEncoder().encode(newValue) }
    }
    var attachmentsMetadata: [AttachmentMetadata] {
        get {
            guard let d = attachmentsMetadataData, let a = try? JSONDecoder().decode([AttachmentMetadata].self, from: d) else { return [] }
            return a
        }
        set { attachmentsMetadataData = try? JSONEncoder().encode(newValue) }
    }
}
