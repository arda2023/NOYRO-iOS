import Foundation

struct WidgetSnapshot: Codable {
    static let group = "group.de.noyro.focus"
    static var sharedFile: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appending(path: "Today.json")
    }

    struct Row: Codable, Identifiable {
        let id: UUID
        let title: String
        let minutes: Int
        let done: Bool
        let time: Date?
    }

    var date: Date
    var rows: [Row]
    private var nextDays: [Date: [Row]]
    var session: FocusSession?
    var focusTitle: String?

    init(plan: Plan = Plan(), date: Date = .now) {
        self.date = date
        rows = []
        nextDays = [:]
        let start = Calendar.current.startOfDay(for: date)
        for i in 0..<7 {
            let day = start.shifted(i)
            let planned = plan.on(day).prefix(3).map {
                Row(id: $0.id, title: String($0.title.prefix(160)), minutes: $0.minutes, done: $0.done, time: $0.eventTime)
            }
            if i == 0 { rows = planned }
            else if !planned.isEmpty { nextDays[day] = planned }
        }
        session = plan.session
        focusTitle = plan.item(plan.session?.itemID).map { String($0.title.prefix(160)) }
    }

    static func read(at date: Date = .now) -> Self {
        guard let url = sharedFile, let data = try? Data(contentsOf: url),
              let snapshot = try? JSONDecoder().decode(Self.self, from: data) else { return Self(date: date) }
        return snapshot.projected(to: date)
    }

    func projected(to day: Date) -> Self {
        var result = self
        if !Calendar.current.isDate(date, inSameDayAs: day) {
            result.rows = nextDays[Calendar.current.startOfDay(for: day)] ?? []
        }
        return result
    }

    func write() {
        // The old release stored task titles in shared preferences.
        UserDefaults(suiteName: Self.group)?.removeObject(forKey: "widget.v1")
        guard let file = Self.sharedFile else { return }
        do { try persist(to: file) }
        catch { try? FileManager.default.removeItem(at: file) }
    }

    func persist(to file: URL) throws {
        var url = file
        try JSONEncoder().encode(self).write(to: url, options: [.atomic, .completeFileProtection])
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try url.setResourceValues(flags)
    }
}
