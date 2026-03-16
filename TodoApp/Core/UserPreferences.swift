import Foundation

final class UserPreferences: ObservableObject {
    static let shared = UserPreferences()
    private let defaults = UserDefaults.standard

    @Published var dueSoonThresholdHours: Int {
        didSet { defaults.set(dueSoonThresholdHours, forKey: "dueSoonThresholdHours") }
    }
    @Published var defaultPriority: TaskPriority {
        didSet { defaults.set(defaultPriority.rawValue, forKey: "defaultPriority") }
    }
    @Published var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: "notificationsEnabled") }
    }
    @Published var sortByDueDate: Bool {
        didSet { defaults.set(sortByDueDate, forKey: "sortByDueDate") }
    }
    @Published var groupByType: Bool {
        didSet { defaults.set(groupByType, forKey: "groupByType") }
    }

    init() {
        dueSoonThresholdHours = defaults.object(forKey: "dueSoonThresholdHours") as? Int ?? 24
        let p = defaults.string(forKey: "defaultPriority") ?? TaskPriority.medium.rawValue
        defaultPriority = TaskPriority(rawValue: p) ?? .medium
        notificationsEnabled = defaults.bool(forKey: "notificationsEnabled")
        if defaults.object(forKey: "sortByDueDate") == nil { defaults.set(true, forKey: "sortByDueDate") }
        sortByDueDate = defaults.bool(forKey: "sortByDueDate")
        groupByType = defaults.bool(forKey: "groupByType")
    }
}
