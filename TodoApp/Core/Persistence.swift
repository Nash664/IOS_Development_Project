import CoreData

/// Core Data stack with programmatic model for Tasks, TaskTypes, and AuditHistory.
final class PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        let model = Self.model
        container = NSPersistentContainer(name: "TodoModel", managedObjectModel: model)
        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Core Data load failed: \(error), \(error.userInfo)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    static var preview: PersistenceController = {
        let c = PersistenceController(inMemory: true)
        let viewContext = c.container.viewContext
        for i in 0..<5 {
            let t = TaskEntity(context: viewContext)
            t.id = UUID()
            t.title = "Sample Task \(i + 1)"
            t.taskDescription = "Description"
            t.statusRaw = TaskStatus.inProgress.rawValue
            t.priorityRaw = TaskPriority.medium.rawValue
            t.dueDate = Date().addingTimeInterval(TimeInterval(i * 3600))
            t.createdAt = Date()
            t.updatedAt = Date()
            t.tagsData = try? JSONEncoder().encode(["work"])
            t.remindersData = try? JSONEncoder().encode([ReminderItem(offset: -3600)])
            t.checklistData = try? JSONEncoder().encode([ChecklistItem(title: "Step 1", isDone: false)])
        }
        try? viewContext.save()
        return c
    }()

    private static var model: NSManagedObjectModel {
        let model = NSManagedObjectModel()

        let taskEntity = NSEntityDescription()
        taskEntity.name = "TaskEntity"
        taskEntity.managedObjectClassName = "TaskEntity"
        taskEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("title", .stringAttributeType),
            attr("taskDescription", .stringAttributeType),
            attr("statusRaw", .stringAttributeType),
            attr("priorityRaw", .stringAttributeType),
            attr("dueDate", .dateAttributeType),
            attr("createdAt", .dateAttributeType),
            attr("updatedAt", .dateAttributeType),
            attr("tagsData", .binaryDataAttributeType),
            attr("remindersData", .binaryDataAttributeType),
            attr("recurrenceRule", .stringAttributeType),
            attr("checklistData", .binaryDataAttributeType),
            attr("attachmentsMetadataData", .binaryDataAttributeType),
            attr("completedAt", .dateAttributeType),
            attr("snoozedUntil", .dateAttributeType),
            attr("taskTypeID", .UUIDAttributeType),
        ]
        model.entities = [taskEntity]

        let typeEntity = NSEntityDescription()
        typeEntity.name = "TaskTypeEntity"
        typeEntity.managedObjectClassName = "TaskTypeEntity"
        typeEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("name", .stringAttributeType),
            attr("colorHex", .stringAttributeType),
            attr("customFieldsJSON", .stringAttributeType),
            attr("defaultPriorityRaw", .stringAttributeType),
            attr("defaultRemindersData", .binaryDataAttributeType),
            attr("defaultSLAHours", .integer32AttributeType),
            attr("createdAt", .dateAttributeType),
        ]
        model.entities.append(typeEntity)

        let auditEntity = NSEntityDescription()
        auditEntity.name = "AuditEntity"
        auditEntity.managedObjectClassName = "AuditEntity"
        auditEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("taskID", .UUIDAttributeType),
            attr("actionRaw", .stringAttributeType),
            attr("timestamp", .dateAttributeType),
            attr("detailsJSON", .stringAttributeType),
        ]
        model.entities.append(auditEntity)

        return model
    }

    private static func attr(_ name: String, _ type: NSAttributeType) -> NSAttributeDescription {
        let a = NSAttributeDescription()
        a.name = name
        a.attributeType = type
        a.isOptional = (type != .stringAttributeType && type != .integer32AttributeType) || name == "taskDescription" || name.hasSuffix("Data") || name.hasSuffix("JSON") || name == "recurrenceRule" || name == "completedAt" || name == "snoozedUntil" || name == "taskTypeID"
        return a
    }

    func save() {
        let ctx = container.viewContext
        guard ctx.hasChanges else { return }
        try? ctx.save()
    }
}
