import Foundation
import CoreData

@objc(TaskTypeEntity)
public class TaskTypeEntity: NSManagedObject {}

extension TaskTypeEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<TaskTypeEntity> {
        NSFetchRequest<TaskTypeEntity>(entityName: "TaskTypeEntity")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var colorHex: String?
    @NSManaged public var customFieldsJSON: String?
    @NSManaged public var defaultPriorityRaw: String?
    @NSManaged public var defaultRemindersData: Data?
    @NSManaged public var defaultSLAHours: Int32
    @NSManaged public var createdAt: Date?
}
