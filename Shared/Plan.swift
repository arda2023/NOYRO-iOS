import Foundation

struct StepItem: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var title: String
    var done = false
}

enum ItemCategory: String, Codable, CaseIterable, Sendable {
    case idea, work, personal, errands, learning
    var name: String {
        switch self {
        case .idea: "Ideen"
        case .work: "Arbeit"
        case .personal: "Privat"
        case .errands: "Besorgungen"
        case .learning: "Lernen"
        }
    }
}

struct CustomCategory: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var name: String
    var rgb: Int
    var updatedAt = Date()
    var removed = false

    static func clean(_ input: String) -> String {
        input.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    var isValid: Bool {
        (0...0xFFFFFF).contains(rgb) && name.count <= 32 && name == Self.clean(name)
            && removed == name.isEmpty
    }
}

enum CategoryID: Hashable, Sendable {
    case preset(ItemCategory)
    case custom(UUID)
}

struct NoyroItem: Identifiable, Codable, Equatable, Sendable {
    var id = UUID()
    var title: String
    var minutes = 15
    var day: Date?
    var reminderAt: Date?
    var scheduledAt: Date?
    var category: ItemCategory?
    var customCategoryID: UUID?
    var categoryID: CategoryID? {
        get { customCategoryID.map(CategoryID.custom) ?? category.map(CategoryID.preset) }
        set {
            switch newValue {
            case .custom(let id): customCategoryID = id; category = nil
            case .preset(let value): customCategoryID = nil; category = value
            case nil: customCategoryID = nil; category = nil
            }
        }
    }

    // Legacy reminders had only one timestamp. Preserve it until explicitly edited.
    var eventTime: Date? { scheduledAt ?? reminderAt }
    var leadMinutes: Int? {
        guard let eventTime, let reminderAt else { return nil }
        return max(0, Int((eventTime.timeIntervalSince(reminderAt) / 60).rounded()))
    }

    mutating func setTime(_ time: Date?, lead: Int?) {
        guard let time, let day else {
            scheduledAt = nil
            reminderAt = nil
            return
        }
        let cal = Calendar.current
        let parts = cal.dateComponents([.hour, .minute], from: time)
        scheduledAt = cal.date(bySettingHour: parts.hour ?? 0, minute: parts.minute ?? 0,
                               second: 0, of: day, matchingPolicy: .nextTimePreservingSmallerComponents)
        reminderAt = lead.flatMap { offset in scheduledAt?.addingTimeInterval(-60 * Double(offset)) }
    }
    var steps: [StepItem] = []
    var returnedFrom: Date?
    var createdAt = Date()
    var updatedAt = Date()
    var completedAt: Date?
    var deletedAt: Date?

    // Transport only. Older apps see a deletion marker, never a task or reminder.
    var categoryDefinition: CustomCategory?

    var isValid: Bool {
        if let definition = categoryDefinition {
            return definition.isValid && definition.id == id && definition.updatedAt == updatedAt
                && deletedAt == updatedAt && title.isEmpty && categoryID == nil && day == nil && steps.isEmpty
        }
        return (1...180).contains(minutes) && Set(steps.map(\.id)).count == steps.count
            && (category == nil || customCategoryID == nil)
    }

    var done: Bool { completedAt != nil }
    var nextStep: StepItem? { steps.first { !$0.done } }

    mutating func move(to date: Date?) {
        let time = eventTime
        let lead = leadMinutes
        day = date.map { Calendar.current.startOfDay(for: $0) }
        setTime(time, lead: lead)
        returnedFrom = nil
    }
}

struct FocusSession: Codable, Equatable, Sendable {
    var itemID: UUID?
    var duration: TimeInterval
    var end: Date?
    var pausedSeconds: TimeInterval
    var id = UUID()

    init(itemID: UUID?, minutes: Int, now: Date = .now) {
        self.itemID = itemID
        duration = Double(max(1, minutes)) * 60
        pausedSeconds = duration
        end = now.addingTimeInterval(duration)
    }

    func remaining(at now: Date) -> TimeInterval {
        min(duration, max(0, end?.timeIntervalSince(now) ?? pausedSeconds))
    }

    mutating func toggle(at now: Date) {
        guard remaining(at: now) > 0 else { return }
        if end == nil {
            end = now.addingTimeInterval(pausedSeconds)
        } else {
            pausedSeconds = remaining(at: now)
            end = nil
        }
    }

    mutating func extend(at now: Date) {
        let seconds = remaining(at: now) + 300
        duration += 300
        pausedSeconds = seconds
        if end != nil { end = now.addingTimeInterval(seconds) }
    }
}

struct Ritual: Codable, Equatable {
    var enabled = false
    var title = "Wasser trinken"
    var completedDay = ""
}

struct Plan: Codable, Equatable {
    var ritual: Ritual?
    var items: [NoyroItem] = []
    var session: FocusSession?
    private(set) var definitions: [CustomCategory]?
    var categories: [CustomCategory] {
        (definitions ?? []).filter { !$0.removed }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func categoryName(_ id: CategoryID?) -> String? {
        switch id {
        case .preset(let preset): return preset.name
        case .custom(let id): return definitions?.first { $0.id == id && !$0.removed }?.name
        case nil: return nil
        }
    }

    func accepts(_ value: CustomCategory) -> Bool {
        guard value.isValid, !value.removed, !items.contains(where: { $0.id == value.id }) else { return false }
        let names = categories.filter { $0.id != value.id }.map(\.name) + ItemCategory.allCases.map(\.name)
        return !names.contains { $0.localizedCaseInsensitiveCompare(value.name) == .orderedSame }
    }

    @discardableResult
    mutating func updateCategory(_ value: CustomCategory, remove: Bool = false, now: Date = .now) -> Bool {
        var all = definitions ?? []
        var next = value
        next.name = CustomCategory.clean(value.name)
        let old = all.first { $0.id == next.id }
        guard old?.removed != true else { return false }
        if remove {
            guard old != nil else { return false }
            next.removed = true
            next.name = ""
            next.rgb = 0
        } else if !accepts(next) { return false }
        next.updatedAt = max(now, old?.updatedAt.addingTimeInterval(0.001) ?? now)
        all.removeAll { $0.id == next.id }
        all.append(next)
        definitions = all.sorted { $0.id.uuidString < $1.id.uuidString }
        if remove { clearRemovedCategories() }
        return true
    }

    private mutating func clearRemovedCategories() {
        let removed = Set((definitions ?? []).filter(\.removed).map(\.id))
        for index in items.indices {
            if let id = items[index].customCategoryID, removed.contains(id) {
                items[index].customCategoryID = nil
                items[index].updatedAt = items[index].updatedAt.addingTimeInterval(0.001)
            }
        }
    }

    // Keep an independent LWW version per category, even if it has no tasks.
    var syncRows: [NoyroItem] {
        items + (definitions ?? []).map { entry in
            NoyroItem(id: entry.id, title: "", createdAt: entry.updatedAt, updatedAt: entry.updatedAt,
                      deletedAt: entry.updatedAt, categoryDefinition: entry)
        }
    }

    var isValid: Bool {
        let ids = items.map(\.id) + (definitions ?? []).map(\.id)
        guard Set(ids).count == ids.count, items.allSatisfy({ $0.isValid && $0.categoryDefinition == nil }),
              definitions?.allSatisfy(\.isValid) != false else { return false }
        guard let session else { return true }
        return session.duration > 0 && session.duration < Double(Int.max)
            && (0...session.duration).contains(session.pausedSeconds)
    }

    var visible: [NoyroItem] { items.filter { $0.deletedAt == nil } }

    func item(_ id: UUID?) -> NoyroItem? {
        items.first { $0.id == id && $0.deletedAt == nil }
    }

    func on(_ day: Date, calendar: Calendar = .current) -> [NoyroItem] {
        visible.filter { item in
            guard let date = item.day else { return false }
            return calendar.isDate(day, inSameDayAs: date)
        }.sorted(by: Self.precedes)
    }

    private static func precedes(_ lhs: NoyroItem, _ rhs: NoyroItem) -> Bool {
        if lhs.done != rhs.done { return rhs.done }
        let a = lhs.eventTime ?? .distantFuture
        let b = rhs.eventTime ?? .distantFuture
        if a != b { return a < b }
        if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    func hasSpace(on date: Date, excluding id: UUID? = nil) -> Bool {
        on(date).filter { $0.id != id }.count < 3
    }

    // Only the first three slots are reserved. Simultaneous offline edits on
    // different devices can otherwise make an extra item disappear from view.
    mutating func reconcile(at now: Date = .now, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        var groups: [Date: [NoyroItem]] = [:]
        for item in visible {
            guard let date = item.day, date >= today else { continue }
            groups[calendar.startOfDay(for: date), default: []].append(item)
        }
        let overflow = Set(groups.values.flatMap { $0.sorted(by: Self.precedes).dropFirst(3).map(\.id) })
        for i in items.indices where items[i].deletedAt == nil {
            guard let date = items[i].day else { continue }
            if (date < today && !items[i].done) || overflow.contains(items[i].id) {
                items[i].move(to: nil)
                items[i].returnedFrom = date
                items[i].updatedAt = max(now, items[i].updatedAt.addingTimeInterval(0.001))
            }
        }
        if let id = session?.itemID, item(id)?.done != false { session = nil }
    }

    mutating func save(_ item: NoyroItem, at now: Date = .now) {
        var value = item
        // Preserve the deletion marker for other devices without retaining the text.
        if value.deletedAt != nil {
            value.title = ""
            value.steps = []
            value.categoryID = nil
            value.move(to: nil)
        }
        if let index = items.firstIndex(where: { $0.id == value.id }) {
            value.updatedAt = max(now, items[index].updatedAt.addingTimeInterval(0.001))
            items[index] = value
        } else {
            value.updatedAt = now
            items.append(value)
        }
        reconcile(at: now)
    }

    mutating func merge(remote: [NoyroItem]) {
        var byID = [UUID: NoyroItem]()
        for item in remote + syncRows {
            if let current = byID[item.id], current.updatedAt >= item.updatedAt { continue }
            byID[item.id] = item
        }
        let rows = byID.values.sorted { $0.id.uuidString < $1.id.uuidString }
        items = rows.filter { $0.categoryDefinition == nil }
        let labels = rows.compactMap(\.categoryDefinition)
        definitions = labels.isEmpty ? nil : labels
        clearRemovedCategories()
        reconcile()
    }
}
