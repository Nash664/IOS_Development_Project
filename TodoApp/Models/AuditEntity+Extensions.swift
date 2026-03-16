import Foundation
import CoreData

@objc(AuditEntity)
public class AuditEntity: NSManagedObject {}

extension AuditEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<AuditEntity> {
        NSFetchRequest<AuditEntity>(entityName: "AuditEntity")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var taskID: UUID?
    @NSManaged public var actionRaw: String?
    @NSManaged public var timestamp: Date?
    @NSManaged public var detailsJSON: String?
}
